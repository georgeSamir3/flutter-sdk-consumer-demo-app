import 'types.dart';

typedef StatusCallback = void Function(AccessStatus status);
typedef BluetoothStateCallback = void Function(BluetoothState state);
typedef PermissionRequiredCallback = void Function(List<Permission> permissions);
typedef ErrorCallback = void Function(BLEError error);
typedef SuccessCallback = void Function(AccessResult result);
typedef LogCallback = void Function(String message, String level);

class AccessCallbacks {
  const AccessCallbacks({
    this.onStatusChange,
    this.onBluetoothStateChange,
    this.onPermissionRequired,
    this.onError,
    this.onSuccess,
    this.onLog,
  });

  final StatusCallback? onStatusChange;
  final BluetoothStateCallback? onBluetoothStateChange;
  final PermissionRequiredCallback? onPermissionRequired;
  final ErrorCallback? onError;
  final SuccessCallback? onSuccess;
  final LogCallback? onLog;
}
