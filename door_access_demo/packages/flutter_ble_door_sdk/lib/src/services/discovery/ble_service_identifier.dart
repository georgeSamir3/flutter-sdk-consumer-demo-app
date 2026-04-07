// import '../../logging/logger_interface.dart';
// import '../../models/types.dart';
// import '../ble/ble_adapter.dart';

// class BLEServiceIdentifier {
//   BLEServiceIdentifier(
//     this._logger, {
//     this.expectedServicePatterns = const ['e37625cd-c16b-fbaa-1e45-0311fbdce1b0'],
//   });

//   final LoggerInterface _logger;
//   final List<String> expectedServicePatterns;

//   Future<DoorServiceInfo?> identifyDoorService(
//     BLEAdapter ble,
//     String deviceId,
//   ) async {
//     try {
//       final services = await ble.discoverServices(deviceId);
//       for (final serviceUuid in services) {
//         final serviceInfo = await _analyzeService(ble, deviceId, serviceUuid);
//         if (serviceInfo != null) {
//           return serviceInfo;
//         }
//       }
//       _logger.warn('No compatible door service found');
//       return null;
//     } catch (e) {
//       _logger.error('Service identification error', e);
//       return null;
//     }
//   }

//   Future<DoorServiceInfo?> _analyzeService(
//     BLEAdapter ble,
//     String deviceId,
//     String serviceUuid,
//   ) async {
//     final isKnownService = expectedServicePatterns.any(
//       (p) => p.toLowerCase() == serviceUuid.toLowerCase(),
//     );
//     final chars = await ble.discoverCharacteristics(deviceId, serviceUuid);
//     if (!isKnownService && chars.length < 3) {
//       return null;
//     }

//     String? challengeChar;
//     String? responseChar;
//     String? doorControlChar;
//     for (final c in chars) {
//       if (c.isReadable && !c.isWritableWithResponse && !c.isWritableWithoutResponse) {
//         challengeChar ??= c.uuid;
//       } else if (c.isWritableWithResponse || c.isWritableWithoutResponse) {
//         responseChar ??= c.uuid;
//         if (responseChar != null && responseChar != c.uuid) {
//           doorControlChar ??= c.uuid;
//         }
//       }
//     }

//     if (challengeChar != null && responseChar != null && doorControlChar != null) {
//       return DoorServiceInfo(
//         serviceUuid: serviceUuid,
//         challengeCharUuid: challengeChar,
//         responseCharUuid: responseChar,
//         doorControlCharUuid: doorControlChar,
//       );
//     }
//     return null;
//   }
// }
import '../../logging/logger_interface.dart';
import '../../models/types.dart';
import '../ble/ble_adapter.dart';
 
class BLEServiceIdentifier {
  BLEServiceIdentifier(
    this._logger, {
    this.expectedServicePatterns = const ['e37625cd-c16b-fbaa-1e45-0311fbdce1b0'],
  });
 
  final LoggerInterface _logger;
  final List<String> expectedServicePatterns;
 
  Future<DoorServiceInfo?> identifyDoorService(
    BLEAdapter ble,
    String deviceId,
  ) async {
    try {
      final services = await ble.discoverServices(deviceId);
      for (final serviceUuid in services) {
        final serviceInfo = await _analyzeService(ble, deviceId, serviceUuid);
        if (serviceInfo != null) {
          return serviceInfo;
        }
      }
      _logger.warn('No compatible door service found');
      return null;
    } catch (e) {
      _logger.error('Service identification error', e);
      return null;
    }
  }
 
  Future<DoorServiceInfo?> _analyzeService(
    BLEAdapter ble,
    String deviceId,
    String serviceUuid,
  ) async {
    final isKnownService = expectedServicePatterns.any(
      (p) => p.toLowerCase() == serviceUuid.toLowerCase(),
    );
    final chars = await ble.discoverCharacteristics(deviceId, serviceUuid);
    if (!isKnownService && chars.length < 3) {
      return null;
    }
 
    String? challengeChar;
    String? responseChar;
    String? doorControlChar;
    for (final c in chars) {
      if (c.isReadable && !c.isWritableWithResponse && !c.isWritableWithoutResponse) {
        challengeChar ??= c.uuid;
      } else if (c.isWritableWithResponse || c.isWritableWithoutResponse) {
        if (responseChar == null) {
          responseChar = c.uuid;
        } else if (c.uuid != responseChar) {
          doorControlChar ??= c.uuid;
        }
      }
    }
 
    if (challengeChar != null && responseChar != null && doorControlChar != null) {
      return DoorServiceInfo(
        serviceUuid: serviceUuid,
        challengeCharUuid: challengeChar,
        responseCharUuid: responseChar,
        doorControlCharUuid: doorControlChar,
      );
    }
    return null;
  }
}
