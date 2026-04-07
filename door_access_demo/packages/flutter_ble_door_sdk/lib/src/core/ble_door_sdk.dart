import 'dart:async';

import '../logging/console_logger.dart';
import '../logging/logger_interface.dart';
import '../models/callbacks.dart';
import '../models/types.dart';
import '../services/authentication/ble_authenticator.dart';
import '../services/ble/ble_adapter.dart';
import '../services/ble/reactive_ble_adapter.dart';
import '../services/discovery/ble_service_identifier.dart';
import '../services/discovery/device_scanner.dart';
import '../services/door/door_controller.dart';

class BLEDoorSDK {
  BLEDoorSDK({
    BLESDKConfig config = const BLESDKConfig(),
    BLEAdapter? bleAdapter,
  })  : _config = config,
        _ble = bleAdapter ?? ReactiveBLEAdapter(),
        _logger = (config.logger is LoggerInterface)
            ? config.logger! as LoggerInterface
            : ConsoleLogger(enabled: config.enableLogging) {
    _deviceScanner = DeviceScanner(_logger, _ble, scanTimeoutMs: _config.scanTimeout);
    _serviceIdentifier = BLEServiceIdentifier(
      _logger,
      expectedServicePatterns: _config.servicePatterns,
    );
    _authenticator = BLEAuthenticator(
      _logger,
      authDelayMs: _config.authDelay,
      challengeLength: _config.challengeLength,
    );
    _doorController = DoorController(_logger);
    _stateSub = _ble.monitorBluetoothState().listen((s) {
      _callbacks?.onBluetoothStateChange?.call(_mapBluetoothState(s));
    });
  }

  final BLESDKConfig _config;
  final BLEAdapter _ble;
  final LoggerInterface _logger;

  late final DeviceScanner _deviceScanner;
  late final BLEServiceIdentifier _serviceIdentifier;
  late final BLEAuthenticator _authenticator;
  late final DoorController _doorController;

  AccessCallbacks? _callbacks;
  String? _currentDeviceId;
  bool _isDestroyed = false;
  StreamSubscription<String>? _stateSub;
  int _operationCounter = 0;
  int? _activeOperationId;
  int? _cancelledOperationId;

  void setCallbacks(AccessCallbacks callbacks) {
    _callbacks = callbacks;
  }

  Future<AccessResult> accessDoor(DoorConfig doorConfig) async {
    if (_isDestroyed) {
      throw StateError('SDK instance has been destroyed');
    }

    final operationId = ++_operationCounter;
    _activeOperationId = operationId;
    _cancelledOperationId = null;

    try {
      _updateStatus(AccessStatus.initializing);
      _validateDoorConfig(doorConfig);
      _throwIfCancelled(operationId);

      _updateStatus(AccessStatus.scanning);
      final foundDevice = await _deviceScanner.scanForDevice(doorConfig.bleName);
      _throwIfCancelled(operationId);

      _updateStatus(AccessStatus.connecting);
      _currentDeviceId = foundDevice.id;
      await _ble
          .connect(foundDevice.id)
          .timeout(Duration(milliseconds: _config.connectTimeout));
      _throwIfCancelled(operationId);

      _updateStatus(AccessStatus.authenticating);
      final serviceInfo =
          await _serviceIdentifier
              .identifyDoorService(_ble, foundDevice.id)
              .timeout(Duration(milliseconds: _config.discoveryTimeout));
      _throwIfCancelled(operationId);
      if (serviceInfo == null) {
        throw Exception('No compatible door service found');
      }

      await _authenticator
          .authenticate(
            _ble,
            foundDevice.id,
            serviceInfo,
            doorConfig.bleSecret,
          )
          .timeout(Duration(milliseconds: _config.authenticateTimeout));
      _throwIfCancelled(operationId);

      _updateStatus(AccessStatus.openingDoor);
      await _doorController
          .openDoor(_ble, foundDevice.id, serviceInfo)
          .timeout(Duration(milliseconds: _config.openDoorTimeout));
      _throwIfCancelled(operationId);

      final result = AccessResult(
        success: true,
        doorId: doorConfig.id,
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );

      _updateStatus(AccessStatus.success);
      _callbacks?.onSuccess?.call(result);
      await Future<void>.delayed(Duration(milliseconds: _config.successDelay));
      await _safeDisconnect(foundDevice.id);
      return result;
    } on _OperationCancelled {
      if (_currentDeviceId != null) {
        await _safeDisconnect(_currentDeviceId!);
      }
      return AccessResult(
        success: false,
        doorId: doorConfig.id,
        timestamp: DateTime.now().millisecondsSinceEpoch,
        error: 'Operation cancelled',
      );
    } catch (error) {
      final errorMessage = _extractErrorMessage(error);
      final bleError = BLEError(
        code: 'ACCESS_FAILED',
        message: errorMessage,
        details: error,
      );
      _updateStatus(AccessStatus.error);
      _callbacks?.onError?.call(bleError);
      if (_currentDeviceId != null) {
        await _safeDisconnect(_currentDeviceId!);
      }
      return AccessResult(
        success: false,
        doorId: doorConfig.id,
        timestamp: DateTime.now().millisecondsSinceEpoch,
        error: bleError.message,
      );
    } finally {
      if (_activeOperationId == operationId) {
        _activeOperationId = null;
      }
    }
  }

  Future<void> cancelCurrentOperation() async {
    final operationId = _activeOperationId;
    if (operationId != null) {
      _cancelledOperationId = operationId;
    }

    try {
      await _ble.stopScan();
    } catch (_) {}
    if (_currentDeviceId != null) {
      await _safeDisconnect(_currentDeviceId!);
    }
    _updateStatus(AccessStatus.cancelled);
  }

  Future<void> destroy() async {
    if (_isDestroyed) return;
    await cancelCurrentOperation();
    await _stateSub?.cancel();
    await _ble.dispose();
    _isDestroyed = true;
  }

  void _updateStatus(AccessStatus status) {
    _logger.debug('Status updated: $status');
    _callbacks?.onStatusChange?.call(status);
  }

  Future<void> _safeDisconnect(String deviceId) async {
    try {
      await _ble.disconnect(deviceId);
    } catch (_) {
      // Best-effort cleanup on every exit path.
    } finally {
      _currentDeviceId = null;
    }
  }

  void _validateDoorConfig(DoorConfig config) {
    if (config.bleName.trim().isEmpty) {
      throw Exception('No BLE device name specified');
    }
    if (config.bleSecret.isEmpty) {
      throw Exception('No BLE secret key specified');
    }
  }

  String _extractErrorMessage(Object error) {
    final raw = error.toString();
    const exceptionPrefix = 'Exception: ';
    if (raw.startsWith(exceptionPrefix)) {
      return raw.substring(exceptionPrefix.length);
    }
    return raw;
  }

  void _throwIfCancelled(int operationId) {
    if (_cancelledOperationId == operationId) {
      throw const _OperationCancelled();
    }
  }

  BluetoothState _mapBluetoothState(String state) {
    switch (state) {
      case 'poweredOff':
        return BluetoothState.poweredOff;
      case 'unauthorized':
        return BluetoothState.unauthorized;
      case 'unsupported':
        return BluetoothState.unsupported;
      case 'resetting':
        return BluetoothState.resetting;
      case 'poweredOn':
        return BluetoothState.poweredOn;
      default:
        return BluetoothState.unknown;
    }
  }
}

class _OperationCancelled implements Exception {
  const _OperationCancelled();
}
