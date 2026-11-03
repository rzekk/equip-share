import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Звіти про помилки через Sentry (Firebase Crashlytics не підтримує Web,
/// тому за методичними вказівками використовується аналог).
///
/// DSN передається під час запуску: `--dart-define=SENTRY_DSN=https://...`.
/// Якщо DSN порожній, Sentry вимкнено, а виклики нічого не роблять.
abstract final class CrashReporter {
  /// Реєструє помилку, яку застосунок обробив самостійно (non-fatal).
  static Future<void> report(
    Object error,
    StackTrace stackTrace, {
    String? reason,
  }) async {
    if (reason != null) {
      await Sentry.addBreadcrumb(Breadcrumb(message: reason, category: 'app'));
    }
    await Sentry.captureException(error, stackTrace: stackTrace);
  }

  /// Генерує тестову помилку для перевірки інтеграції (завдання №2).
  static Future<void> sendTestError() async {
    try {
      throw StateError('EquipShare: тестова помилка для перевірки Sentry');
    } catch (error, stackTrace) {
      debugPrint('Sending test error to Sentry');
      await report(error, stackTrace, reason: 'manual_test_error');
    }
  }
}
