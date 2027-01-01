import 'package:flutter/foundation.dart';

/// Production-safe debug logger that suppresses output in release builds.
/// Use instead of raw `debugPrint()` so internal state is never leaked in production.
class AppLogger {
  AppLogger._();

  static void log(String message, {String tag = 'JUGAAD'}) {
    if (kDebugMode) {
      debugPrint('[$tag] $message');
    }
  }

  static void warn(String message, {String tag = 'JUGAAD'}) {
    if (kDebugMode) {
      debugPrint('[$tag][WARN] $message');
    }
  }

  static void error(String message, {Object? error, String tag = 'JUGAAD'}) {
    if (kDebugMode) {
      debugPrint('[$tag][ERROR] $message${error != null ? ' -> $error' : ''}');
    }
  }
}
