import '../models/app_user.dart';

/// Помилка автентифікації із зрозумілим користувачу повідомленням.
class AuthException implements Exception {
  const AuthException(this.code, this.message);

  /// Код помилки Firebase (наприклад, `wrong-password`, `requires-recent-login`).
  final String code;

  /// Повідомлення, яке показується користувачу.
  final String message;

  bool get requiresRecentLogin => code == 'requires-recent-login';

  @override
  String toString() => 'AuthException($code): $message';
}

/// Контракт роботи з автентифікацією. UI залежить лише від нього,
/// тому Firebase можна підмінити заглушкою у тестах.
abstract class AuthRepository {
  /// Поточний користувач (null, якщо не авторизований).
  AppUser? get currentUser;

  /// Потік змін користувача: вхід, вихід, відновлення сеансу, оновлення профілю.
  Stream<AppUser?> get userChanges;

  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  });

  Future<void> signIn({
    required String email,
    required String password,
    bool rememberMe = false,
  });

  Future<void> sendPasswordResetEmail({required String email});

  Future<void> signOut();

  /// Оновлює ім'я та/або фото профілю. [clearPhoto] = true видаляє фото.
  Future<void> updateProfile({
    String? displayName,
    String? photoUrl,
    bool clearPhoto = false,
  });

  /// Змінює пароль (з повторною автентифікацією поточним паролем).
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });
}
