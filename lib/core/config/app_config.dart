/// Середовище виконання застосунку.
enum AppEnvironment { dev, prod }

/// Конфігурація застосунку, яка залежить від середовища (dev / prod).
///
/// Значення передаються під час запуску чи збирання, без редагування коду:
///   flutter run -d chrome --dart-define-from-file=config/dev.json
///   flutter build web --dart-define-from-file=config/prod.json
///
/// Увага: усе, що потрапляє у клієнтську збірку, не є секретом. Тому тут немає
/// приватних ключів, лише публічні параметри (URL, ключ anon/publishable).
abstract final class AppConfig {
  static const String _envName = String.fromEnvironment('APP_ENV', defaultValue: 'dev');

  /// Назва застосунку: у dev — «EquipShare Dev», у prod — «EquipShare».
  static const String appName =
      String.fromEnvironment('APP_NAME', defaultValue: 'EquipShare Dev');

  /// Розширене логування у консоль (у prod вимкнене).
  static const bool enableLogging =
      bool.fromEnvironment('ENABLE_LOGGING', defaultValue: true);

  // Supabase Storage (див. лабораторну №6).
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String supabaseBucket =
      String.fromEnvironment('SUPABASE_BUCKET', defaultValue: 'images');

  /// DSN Sentry; порожній рядок вимикає надсилання звітів.
  static const String sentryDsn = String.fromEnvironment('SENTRY_DSN');

  static AppEnvironment get environment =>
      _envName == 'prod' ? AppEnvironment.prod : AppEnvironment.dev;

  static bool get isProd => environment == AppEnvironment.prod;

  static bool get hasSupabase => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Короткий опис активної конфігурації (для логів і звіту).
  static String describe() =>
      'env=${environment.name}, name="$appName", logging=$enableLogging, '
      'supabase=${hasSupabase ? 'on' : 'off'}';
}
