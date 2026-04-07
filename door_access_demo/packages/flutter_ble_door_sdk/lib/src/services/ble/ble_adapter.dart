class BLEScanResult {
  const BLEScanResult({
    required this.id,
    this.name,
    this.localName,
  });

  final String id;
  final String? name;
  final String? localName;
}

class BLECharacteristicInfo {
  const BLECharacteristicInfo({
    required this.uuid,
    required this.isReadable,
    required this.isWritableWithResponse,
    required this.isWritableWithoutResponse,
  });

  final String uuid;
  final bool isReadable;
  final bool isWritableWithResponse;
  final bool isWritableWithoutResponse;
}

abstract class BLEAdapter {
  Stream<String> monitorBluetoothState();
  Future<String> currentState();
  Stream<BLEScanResult> scanForDevices();
  Future<void> stopScan();
  Future<void> connect(String deviceId);
  Future<void> disconnect(String deviceId);
  Future<List<String>> discoverServices(String deviceId);
  Future<List<BLECharacteristicInfo>> discoverCharacteristics(
    String deviceId,
    String serviceUuid,
  );
  Future<List<int>> readCharacteristic(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
  );
  Future<void> writeCharacteristicWithResponse(
    String deviceId,
    String serviceUuid,
    String characteristicUuid,
    List<int> value,
  );
  Future<void> dispose();
}
