import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/app_scope.dart';
import 'core/config/app_config.dart';
import 'core/services/analytics_service.dart';
import 'core/storage/local_storage.dart';
import 'core/theme/app_theme.dart';
import 'data/mock_data.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/booking_repository.dart';
import 'data/repositories/equipment_repository.dart';
import 'data/repositories/file_storage_repository.dart';
import 'data/repositories/user_profile_repository.dart';
import 'features/auth/login_screen.dart';
import 'features/home/app_shell.dart';
import 'state/auth_notifier.dart';
import 'state/bookings_notifier.dart';
import 'state/equipment_notifier.dart';
import 'state/media_notifier.dart';
import 'state/profile_notifier.dart';

/// Кореневий віджет застосунку.
///
/// Керування станом (Provider) підняте над MaterialApp, тому моделі доступні
/// на всіх екранах і в діалогах, що відкриваються через Navigator.
class EquipShareApp extends StatelessWidget {
  EquipShareApp({
    super.key,
    required this.authRepository,
    this.analytics = const NoopAnalyticsService(),
    LocalStorage? storage,
    EquipmentRepository? equipmentRepository,
    BookingRepository? bookingRepository,
    UserProfileRepository? profileRepository,
    FileStorageRepository? fileStorage,
  })  : storage = storage ?? InMemoryStorage(),
        equipmentRepository =
            equipmentRepository ?? InMemoryEquipmentRepository(MockData.equipment),
        bookingRepository = bookingRepository ?? InMemoryBookingRepository(),
        profileRepository = profileRepository ?? InMemoryUserProfileRepository(),
        fileStorage = fileStorage ?? const UnconfiguredFileStorageRepository();

  final AuthRepository authRepository;
  final AnalyticsService analytics;
  final LocalStorage storage;

  /// Репозиторії даних. У застосунку це Cloud Firestore (див. main.dart),
  /// а за замовчуванням — реалізації в пам'яті (тести, запуск без Firebase).
  final EquipmentRepository equipmentRepository;
  final BookingRepository bookingRepository;
  final UserProfileRepository profileRepository;

  /// Хмарне сховище файлів (Supabase Storage, див. main.dart).
  final FileStorageRepository fileStorage;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      authRepository: authRepository,
      analytics: analytics,
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthNotifier>(
            create: (_) => AuthNotifier(
              repository: authRepository,
              analytics: analytics,
              storage: storage,
            ),
          ),
          ChangeNotifierProvider<MediaNotifier>(
            create: (_) => MediaNotifier(repository: fileStorage, analytics: analytics),
          ),
          // Моделі, що залежать від користувача, підписуються на потоки Firestore
          // після входу й відписуються після виходу (разом із AuthNotifier).
          ChangeNotifierProxyProvider<AuthNotifier, EquipmentNotifier>(
            create: (_) => EquipmentNotifier(
              repository: equipmentRepository,
              storage: storage,
              analytics: analytics,
            ),
            update: (_, auth, equipment) => equipment!..bindUser(auth.user?.uid),
          ),
          ChangeNotifierProxyProvider<AuthNotifier, BookingsNotifier>(
            create: (_) => BookingsNotifier(
              repository: bookingRepository,
              analytics: analytics,
            ),
            update: (_, auth, bookings) => bookings!..bindUser(auth.user?.uid),
          ),
          ChangeNotifierProxyProvider<AuthNotifier, ProfileNotifier>(
            create: (_) => ProfileNotifier(
              repository: authRepository,
              analytics: analytics,
              profiles: profileRepository,
            ),
            update: (_, auth, profile) => profile!..bindUser(auth.user),
          ),
        ],
        child: MaterialApp(
          // Назва залежить від середовища; на вебі вона стає заголовком вкладки.
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          // У dev-збірці в куті екрана відображається стрічка «DEV».
          builder: (context, child) {
            final app = child ?? const SizedBox.shrink();
            if (AppConfig.isProd) return app;
            return Banner(
              message: 'DEV',
              location: BannerLocation.bottomEnd,
              color: Colors.deepOrange,
              child: app,
            );
          },
          navigatorObservers: analytics.observers,
          home: const AuthGate(),
        ),
      ),
    );
  }
}

/// Вибирає екран за станом автентифікації (AuthNotifier). Після входу, виходу
/// чи відновлення збереженого сеансу інтерфейс оновлюється автоматично.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    if (auth.isInitializing) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = auth.user;
    return user == null ? const LoginScreen() : AppShell(user: user);
  }
}
