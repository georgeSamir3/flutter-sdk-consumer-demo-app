import 'dart:async';

import '../../logging/logger_interface.dart';
import '../ble/ble_adapter.dart';

class DeviceScanner {
  DeviceScanner(
    this._logger,
    this._ble, {
    this.scanTimeoutMs = 10000,
  });

  final LoggerInterface _logger;
  final BLEAdapter _ble;
  final int scanTimeoutMs;

  Future<void> ensureBluetoothReady() async {
    final state = await _ble.currentState();
    _logger.debug('BLE state before scan: $state');
    final resolvedState = await _resolveReadyState(state);
    if (resolvedState == 'poweredOn') {
      return;
    }

    if (resolvedState == 'unauthorized') {
      throw Exception(
        'Bluetooth permission not granted. Allow Bluetooth access for this app in Settings.',
      );
    }
    if (resolvedState == 'unsupported') {
      throw Exception('Bluetooth is not supported on this device.');
    }
    if (resolvedState == 'poweredOff') {
      throw Exception('Bluetooth is off. Turn on Bluetooth and try again.');
    }

    throw Exception('Unknown Bluetooth state: $resolvedState');
  }

  Future<String> _resolveReadyState(String initialState) async {
    if (_isTerminalState(initialState)) {
      return initialState;
    }

    return _ble.monitorBluetoothState().firstWhere(_isTerminalState).timeout(
      const Duration(seconds: 30),
      onTimeout: () => throw Exception(
        'Timed out waiting for Bluetooth. Keep the phone unlocked and ensure Bluetooth is on.',
      ),
    );
  }

  bool _isTerminalState(String state) {
    return state == 'poweredOn' ||
        state == 'unauthorized' ||
        state == 'unsupported' ||
        state == 'poweredOff';
  }

  Future<BLEScanResult> scanForDevice(String targetName) async {
    await ensureBluetoothReady();
    final normalizedTarget = targetName.trim().toLowerCase();
    var devicesScanned = 0;
    late final StreamSubscription<BLEScanResult> sub;
    final completer = Completer<BLEScanResult>();

    sub = _ble.scanForDevices().listen(
      (device) {
        devicesScanned++;
        final n = (device.name ?? '').trim().toLowerCase();
        final ln = (device.localName ?? '').trim().toLowerCase();
        final matched = normalizedTarget.isNotEmpty &&
            (n == normalizedTarget || ln == normalizedTarget);
        if (matched && !completer.isCompleted) {
          completer.complete(device);
        }
      },
      onError: (Object e) {
        if (!completer.isCompleted) {
          completer.completeError(e);
        }
      },
    );

    try {
      return await completer.future.timeout(
        Duration(milliseconds: scanTimeoutMs),
        onTimeout: () {
          _logger.warn(
            'Scan timeout after ${scanTimeoutMs}ms - scanned $devicesScanned devices',
          );
          throw Exception('No $targetName door found nearby');
        },
      );
    } finally {
      await sub.cancel();
      await _ble.stopScan();
    }
  }
}
