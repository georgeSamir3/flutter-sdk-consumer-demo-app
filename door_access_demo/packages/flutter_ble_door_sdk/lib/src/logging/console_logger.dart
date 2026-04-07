import 'logger_interface.dart';

class ConsoleLogger implements LoggerInterface {
  ConsoleLogger({this.enabled = true});

  final bool enabled;

  @override
  void debug(String message) {
    if (enabled) {
      // ignore: avoid_print
      print('[DEBUG] $message');
    }
  }

  @override
  void error(String message, [Object? error]) {
    if (enabled) {
      // ignore: avoid_print
      print('[ERROR] $message${error == null ? '' : ': $error'}');
    }
  }

  @override
  void info(String message) {
    if (enabled) {
      // ignore: avoid_print
      print('[INFO] $message');
    }
  }

  @override
  void warn(String message) {
    if (enabled) {
      // ignore: avoid_print
      print('[WARN] $message');
    }
  }
}
