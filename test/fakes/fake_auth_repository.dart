import 'dart:async';

import 'package:equipshare/data/models/app_user.dart';
import 'package:equipshare/data/repositories/auth_repository.dart';

/// Заглушка [AuthRepository] для тестів (без Firebase).
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.signInFails = false});

  /// Якщо true, signIn() завершується помилкою невірних облікових даних.
  bool signInFails;

  final _controller = StreamController<AppUser?>.broadcast();
  AppUser? _user;

  @override
  AppUser? get currentUser => _user;

  // Як і Firebase, одразу віддає поточний стан, а потім усі зміни.
  @override
  Stream<AppUser?> get userChanges async* {
    yield _user;
    yield* _controller.stream;
  }

  void _emit(AppUser? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  Future<void> signIn({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    if (signInFails) {
      throw const AuthException(
        'invalid-credential',
        'Не вдалося увійти. Перевірте email і пароль.',
      );
    }
    _emit(AppUser(uid: 'u1', email: email, displayName: 'Test User'));
  }

  @override
  Future<void> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _emit(AppUser(uid: 'u2', email: email, displayName: fullName));
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<void> signOut() async => _emit(null);

  @override
  Future<void> updateProfile({
    String? displayName,
    String? photoUrl,
    bool clearPhoto = false,
  }) async {
    final u = _user;
    if (u == null) return;
    _emit(AppUser(
      uid: u.uid,
      email: u.email,
      displayName: displayName ?? u.displayName,
      photoUrl: clearPhoto ? null : (photoUrl ?? u.photoUrl),
    ));
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {}
}
