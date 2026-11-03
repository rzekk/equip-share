import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';
import 'core/services/analytics_service.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'firebase_options.dart';

/// DSN Sentry передається під час запуску:
/// flutter run -d chrome --dart-define=SENTRY_DSN=https://...@sentry.io/...
const String _sentryDsn = String.fromEnvironment('SENTRY_DSN');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Ініціалізація Firebase (firebase_options.dart генерує `flutterfire configure`).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Sentry сам перехоплює FlutterError.onError та необроблені помилки зони.
  // Порожній DSN вимикає надсилання звітів.
  await SentryFlutter.init(
    (options) {
      options.dsn = _sentryDsn;
      options.tracesSampleRate = 0;
    },
    appRunner: () => runApp(
      EquipShareApp(
        authRepository: FirebaseAuthRepository(),
        analytics: FirebaseAnalyticsService(),
      ),
    ),
  );
}
