import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/services/analytics_service.dart';
import 'core/storage/local_storage.dart';
import 'core/utils/app_logger.dart';
import 'data/repositories/booking_repository.dart';
import 'data/repositories/equipment_repository.dart';
import 'data/repositories/file_storage_repository.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'data/repositories/user_profile_repository.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Середовище визначається параметрами --dart-define-from-file (див. config/*.json).
  AppLogger.info('Запуск: ${AppConfig.describe()}');

  // Ініціалізація Firebase (firebase_options.dart генерує `flutterfire configure`).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Локальне сховище відкривається один раз; далі читання синхронні.
  final storage = await SharedPrefsStorage.create();
  final db = FirebaseFirestore.instance;

  // Sentry сам перехоплює FlutterError.onError та необроблені помилки зони.
  // Порожній DSN вимикає надсилання звітів.
  await SentryFlutter.init(
    (options) {
      options.dsn = AppConfig.sentryDsn;
      options.environment = AppConfig.environment.name;
      options.tracesSampleRate = 0;
    },
    appRunner: () => runApp(
      EquipShareApp(
        authRepository: FirebaseAuthRepository(),
        analytics: FirebaseAnalyticsService(),
        storage: storage,
        // Дані зберігаються в Cloud Firestore.
        equipmentRepository: FirestoreEquipmentRepository(db),
        bookingRepository: FirestoreBookingRepository(db),
        profileRepository: FirestoreUserProfileRepository(db),
        fileStorage: AppConfig.hasSupabase
            ? SupabaseStorageRepository(
                projectUrl: AppConfig.supabaseUrl,
                anonKey: AppConfig.supabaseAnonKey,
                bucket: AppConfig.supabaseBucket,
              )
            : const UnconfiguredFileStorageRepository(),
      ),
    ),
  );
}
