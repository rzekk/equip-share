import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../../core/services/crash_reporter.dart';
import '../models/app_user.dart';
import 'auth_repository.dart';

/// Реалізація [AuthRepository] поверх Firebase Authentication.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  AppUser? _map(User? user) {
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }

  @override
  AppUser? get currentUser => _map(_auth.currentUser);

  @override
  Stream<AppUser?> get userChanges => _auth.userChanges().map(_map);

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) {
    return _guard(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user != null) {
        await user.updateDisplayName(fullName.trim());
        await user.reload();
      }
    });
  }

  @override
  Future<void> signIn({
    required String email,
    required String password,
    bool rememberMe = false,
  }) {
    return _guard(() async {
      // «Remember me»: на вебі керуємо збереженням сеансу (LOCAL — між запусками, SESSION — до закриття вкладки).
      if (kIsWeb) {
        await _auth
            .setPersistence(rememberMe ? Persistence.LOCAL : Persistence.SESSION);
      }
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    });
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) {
    return _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));
  }

  @override
  Future<void> signOut() => _guard(() => _auth.signOut());

  @override
  Future<void> updateProfile({
    String? displayName,
    String? photoUrl,
    bool clearPhoto = false,
  }) {
    return _guard(() async {
      final user = _auth.currentUser;
      if (user == null) {
        throw const AuthException('no-current-user', 'Сеанс завершено. Увійдіть знову.');
      }
      if (displayName != null) await user.updateDisplayName(displayName.trim());
      if (clearPhoto) {
        await user.updatePhotoURL(null);
      } else if (photoUrl != null) {
        await user.updatePhotoURL(photoUrl);
      }
      // reload() змушує userChanges() віддати оновленого користувача.
      await user.reload();
    });
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _guard(() async {
      final user = _auth.currentUser;
      final email = user?.email;
      if (user == null || email == null) {
        throw const AuthException('no-current-user', 'Сеанс завершено. Увійдіть знову.');
      }
      // Повторна автентифікація поточним паролем (захист від requires-recent-login).
      final credential =
          EmailAuthProvider.credential(email: email, password: currentPassword);
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
    });
  }

  /// Виконує дію та перетворює помилки Firebase на [AuthException].
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthException(e.code, _messageFor(e.code));
    } catch (e, st) {
      // Непередбачена (не пов'язана з обліковими даними) помилка — у звіт Sentry.
      CrashReporter.report(e, st, reason: 'auth_unexpected_error');
      throw const AuthException('unknown', 'Сталася неочікувана помилка. Спробуйте ще раз.');
    }
  }

  static String _messageFor(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Некоректна адреса електронної пошти.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return 'Не вдалося увійти. Перевірте email і пароль.';
      case 'user-disabled':
        return 'Обліковий запис заблоковано адміністратором.';
      case 'email-already-in-use':
        return 'Обліковий запис із такою електронною поштою вже існує.';
      case 'weak-password':
        return 'Занадто простий пароль. Використайте щонайменше 8 символів.';
      case 'too-many-requests':
        return 'Забагато спроб. Спробуйте пізніше.';
      case 'network-request-failed':
        return 'Проблеми з мережею. Перевірте інтернет-з’єднання.';
      case 'operation-not-allowed':
        return 'Цей спосіб входу вимкнено у Firebase Console.';
      case 'requires-recent-login':
        return 'Для цієї дії потрібен повторний вхід. Увійдіть знову і повторіть спробу.';
      default:
        return 'Сталася помилка автентифікації ($code).';
    }
  }
}
