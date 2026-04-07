class DoorServiceInfo {
  const DoorServiceInfo({
    required this.serviceUuid,
    required this.challengeCharUuid,
    required this.responseCharUuid,
    required this.doorControlCharUuid,
  });

  final String serviceUuid;
  final String challengeCharUuid;
  final String responseCharUuid;
  final String doorControlCharUuid;
}

class DoorConfig {
  const DoorConfig({
    required this.id,
    required this.name,
    required this.bleName,
    required this.bleSecret,
  });

  final String id;
  final String name;
  final String bleName;
  final String bleSecret;
}

class AccessResult {
  const AccessResult({
    required this.success,
    required this.doorId,
    required this.timestamp,
    this.error,
  });

  final bool success;
  final String doorId;
  final int timestamp;
  final String? error;
}

enum AccessStatus {
  initializing,
  checkingPermissions,
  scanning,
  connecting,
  authenticating,
  openingDoor,
  success,
  error,
  cancelled,
}

enum BluetoothState {
  poweredOff,
  unauthorized,
  unsupported,
  resetting,
  poweredOn,
  unknown,
}

class Permission {
  const Permission({
    required this.type,
    required this.granted,
    required this.canRequest,
  });

  final String type;
  final bool granted;
  final bool canRequest;
}

class BLEError {
  const BLEError({
    required this.code,
    required this.message,
    this.details,
  });

  final String code;
  final String message;
  final Object? details;
}

class BLESDKConfig {
  const BLESDKConfig({
    this.logger,
    this.scanTimeout = 10000,
    this.connectTimeout = 10000,
    this.discoveryTimeout = 10000,
    this.authenticateTimeout = 10000,
    this.openDoorTimeout = 10000,
    this.authDelay = 500,
    this.successDelay = 500,
    this.challengeLength = 16,
    this.servicePatterns = const ['e37625cd-c16b-fbaa-1e45-0311fbdce1b0'],
    this.enableLogging = true,
  });

  final Object? logger;
  final int scanTimeout;
  final int connectTimeout;
  final int discoveryTimeout;
  final int authenticateTimeout;
  final int openDoorTimeout;
  final int authDelay;
  final int successDelay;
  final int challengeLength;
  final List<String> servicePatterns;
  final bool enableLogging;
}
