import '../../logging/logger_interface.dart';
import '../../models/types.dart';
import '../ble/ble_adapter.dart';

class DoorController {
  DoorController(this._logger);

  final LoggerInterface _logger;

  Future<void> openDoor(
    BLEAdapter ble,
    String deviceId,
    DoorServiceInfo serviceInfo,
  ) async {
    _logger.debug('Sending door open command...');
    await ble.writeCharacteristicWithResponse(
      deviceId,
      serviceInfo.serviceUuid,
      serviceInfo.doorControlCharUuid,
      const [0x01],
    );
  }
}
