import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// Просте логування, яке вмикається параметром ENABLE_LOGGING
/// (у dev увімкнене, у prod — вимкнене).
abstract final class AppLogger {
  static void info(String message) {
    if (!AppConfig.enableLogging) return;
    debugPrint('[EquipShare/${AppConfig.environment.name}] $message');
  }
}
