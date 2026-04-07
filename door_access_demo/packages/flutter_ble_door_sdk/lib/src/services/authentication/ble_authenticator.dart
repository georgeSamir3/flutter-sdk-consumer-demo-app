import '../../logging/logger_interface.dart';
import '../../models/types.dart';
import '../../utils/crypto_utils.dart';
import '../ble/ble_adapter.dart';

class BLEAuthenticator {
  BLEAuthenticator(
    this._logger, {
    this.authDelayMs = 500,
    this.challengeLength = 16,
  });

  final LoggerInterface _logger;
  final int authDelayMs;
  final int challengeLength;

  Future<void> authenticate(
    BLEAdapter ble,
    String deviceId,
    DoorServiceInfo serviceInfo,
    String secret,
  ) async {
    final challengeData = await _readChallenge(ble, deviceId, serviceInfo);
    _validateChallenge(challengeData);
    final hmacBytes = calculateHmacSha256(secret, challengeData);
    await _sendResponse(ble, deviceId, serviceInfo, hmacBytes);
    await Future<void>.delayed(Duration(milliseconds: authDelayMs));
  }

  Future<List<int>> _readChallenge(
    BLEAdapter ble,
    String deviceId,
    DoorServiceInfo serviceInfo,
  ) async {
    _logger.debug('Reading challenge from device...');
    final raw = await ble.readCharacteristic(
      deviceId,
      serviceInfo.serviceUuid,
      serviceInfo.challengeCharUuid,
    );
    _logger.debug('Challenge received: ${raw.length} bytes');
    return raw;
  }

  void _validateChallenge(List<int> challengeData) {
    if (challengeData.length != challengeLength) {
      throw Exception('Invalid challenge length: ${challengeData.length}');
    }
  }

  Future<void> _sendResponse(
    BLEAdapter ble,
    String deviceId,
    DoorServiceInfo serviceInfo,
    List<int> hmacBytes,
  ) async {
    _logger.debug('Sending authentication response...');
    await ble.writeCharacteristicWithResponse(
      deviceId,
      serviceInfo.serviceUuid,
      serviceInfo.responseCharUuid,
      hmacBytes,
    );
  }
}
