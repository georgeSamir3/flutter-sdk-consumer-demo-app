import 'dart:async';

import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

import 'ble_adapter.dart';

class ReactiveBLEAdapter implements BLEAdapter {
  ReactiveBLEAdapter({FlutterReactiveBle? ble})
      : _ble = ble ?? FlutterReactiveBle();

  final FlutterReactiveBle _ble;
  final Map<String, StreamSubscription<ConnectionStateUpdate>> _connectionSubs = {};

  @override
  Future<void> connect(String deviceId) async {
    await _connectionSubs[deviceId]?.cancel();
    _connectionSubs.remove(deviceId);

    final completer = Completer<void>();
    late final StreamSubscription<ConnectionStateUpdate> sub;
    var hasConnected = false;

    sub = _ble.connectToDevice(id: deviceId).listen(
      (update) {
        if (update.connectionState == DeviceConnectionState.connected &&
            !completer.isCompleted) {
          hasConnected = true;
          completer.complete();
        } else if (update.connectionState == DeviceConnectionState.disconnected &&
            !hasConnected &&
            !completer.isCompleted) {
          completer.completeError(StateError('Failed to connect to $deviceId'));
        }
      },
      onError: (Object e) {
        if (!completer.isCompleted) {
          completer.completeError(e);
        }
      },
    );
    _connectionSubs[deviceId] = sub;
    await completer.future;
  }

  @override
  Future<void> disconnect(String deviceId) async {
    final sub = _connectionSubs.remove(deviceId);
    await sub?.cancel();
  }

  @override
  Future<void> dispose() async {
    for (final sub in _connectionSubs.values) {
      await sub.cancel();
    }
    _connectionSubs.clear();
    // flutter_reactive_ble has no explicit dispose API.
  }

  @override
  Future<List<BLECharacteristicInfo>> discoverCharacteristics(
    String deviceId,
    String serviceUuid,
  ) async {
    final services = await _ble.discoverServices(deviceId);
    final service = services.firstWhere(
      (s) => s.serviceId.toString().toLowerCase() == serviceUuid.toLowerCase(),
      orElse: () => throw StateError('Service not found: $serviceUuid'),
    );
    return service.characteristics
        .map(
          (c) => BLECharacteristicInfo(
            uuid: c.characteristicId.toString(),
            isReadable: c.isReadable,
            isWritableWithResponse: c.isWritableWithResponse,
            isWritableWithoutResponse: c.isWritableWithoutResponse,
          ),
        )
        .toList();
  }

  @override
  Future<List<String>> discoverServices(String deviceId) async {
    final services = await _ble.discoverServices(deviceId);
    return services.map((e) => e.serviceId.toString()).toList();
  }

  @override
  Stream<String> monitorBluetoothState() {
    return _ble.statusStream.map((status) {
      switch (status) {
        case BleStatus.ready:
          return 'poweredOn';
        case BleStatus.unauthorized:
          return 'unauthorized';
        case BleStatus.unsupported:
          return 'unsupported';
        case BleStatus.poweredOff:
          return 'poweredOff';
        case BleStatus.locationServicesDisabled:
          return 'poweredOff';
        default:
          return 'unknown';
      }
    });
  }

  @override
  Future<String> currentState() async {
    final status = await _ble.statusStream.first;
    switch (status) {
      case BleStatus.ready:
        return 'poweredOn';
      case BleStatus.unauthorized:
        return 'unauthorized';
      case BleStatus.unsupported:
        return 'unsupported';
      case BleStatus.poweredOff:
        return 'poweredOff';
      case BleStatus.locationServicesDisabled:
        return 'poweredOff';
      default:
        return 'unknown';
    }
  }

  @override
  Future<List<int>> readCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  ) {
    return _ble.readCharacteristic(
      QualifiedCharacteristic(
        serviceId: Uuid.parse(serviceUuid),
        characteristicId: Uuid.parse(characteristicUuid),
        deviceId: deviceId,
      ),
    );
  }

  @override
  Stream<BLEScanResult> scanForDevices() {
    return _ble.scanForDevices(withServices: const []).map(
          (d) => BLEScanResult(
            id: d.id,
            name: d.name.isEmpty ? null : d.name,
            localName: d.name.isEmpty ? null : d.name,
          ),
        );
  }

  @override
  Future<void> stopScan() async {
    // scan stream cancellation stops scanning.
  }

  @override
  Future<void> writeCharacteristicWithResponse(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
    List<int> value,
  ) async {
    await _ble.writeCharacteristicWithResponse(
      QualifiedCharacteristic(
        serviceId: Uuid.parse(serviceUuid),
        characteristicId: Uuid.parse(characteristicUuid),
        deviceId: deviceId,
      ),
      value: value,
    );
  }
}
