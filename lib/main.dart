import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app.dart';
import 'core/services/analytics_service.dart';
import 'core/storage/local_storage.dart';
import 'data/repositories/booking_repository.dart';
import 'data/repositories/equipment_repository.dart';
import 'data/repositories/file_storage_repository.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'data/repositories/user_profile_repository.dart';
import 'firebase_options.dart';

/// DSN Sentry передається під час запуску:
/// flutter run -d chrome --dart-define=SENTRY_DSN=https://...@sentry.io/...
const String _sentryDsn = String.fromEnvironment('SENTRY_DSN');

/// Параметри Supabase Storage (Project Settings → API):
/// flutter run -d chrome --dart-define=SUPABASE_URL=https://xxxx.supabase.co
///   --dart-define=SUPABASE_ANON_KEY=eyJ... --dart-define=SUPABASE_BUCKET=images
const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
const String _supabaseBucket = String.fromEnvironment('SUPABASE_BUCKET', defaultValue: 'images');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Ініціалізація Firebase (firebase_options.dart генерує `flutterfire configure`).
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Локальне сховище відкривається один раз; далі читання синхронні.
  final storage = await SharedPrefsStorage.create();
  final db = FirebaseFirestore.instance;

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
        storage: storage,
        // Дані зберігаються в Cloud Firestore.
        equipmentRepository: FirestoreEquipmentRepository(db),
        bookingRepository: FirestoreBookingRepository(db),
        profileRepository: FirestoreUserProfileRepository(db),
        fileStorage: _supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty
            ? const UnconfiguredFileStorageRepository()
            : SupabaseStorageRepository(
                projectUrl: _supabaseUrl,
                anonKey: _supabaseAnonKey,
                bucket: _supabaseBucket,
              ),
      ),
    ),
  );
}
