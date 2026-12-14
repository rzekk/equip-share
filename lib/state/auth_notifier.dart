import 'dart:async';

import '../core/services/analytics_service.dart';
import '../core/utils/app_logger.dart';
import '../core/storage/local_storage.dart';
import '../data/models/app_user.dart';
import '../data/repositories/auth_repository.dart';
import 'safe_notifier.dart';

/// Стан автентифікації (завдання 3.1): поточний користувач, вхід, реєстрація,
/// вихід. Екрани не звертаються до репозиторію напряму — лише до цього класу.
class AuthNotifier extends SafeNotifier {
  AuthNotifier({
    required AuthRepository repository,
    required AnalyticsService analytics,
    required LocalStorage storage,
  })  : _repository = repository,
        _analytics = analytics,
        _storage = storage {
    _user = repository.currentUser;
    _initialized = _user != null;
    _subscription = repository.userChanges.listen((user) {
      _user = user;
      _initialized = true;
      notifyListeners();
    });
  }

  final AuthRepository _repository;
  final AnalyticsService _analytics;
  final LocalStorage _storage;
  StreamSubscription<AppUser?>? _subscription;

  AppUser? _user;
  bool _initialized = false;
  bool _busy = false;
  String? _error;

  AppUser? get user => _user;

  /// true, доки Firebase не повідомив про початковий стан сеансу.
  bool get isInitializing => !_initialized;

  /// true під час виконання входу чи реєстрації (кнопки блокуються).
  bool get isBusy => _busy;

  /// Зрозуміле користувачу повідомлення про останню помилку.
  String? get error => _error;

  /// Збережені прапорець «Remember me» та email (SharedPreferences).
  bool get rememberMe => _storage.getBool(StorageKeys.rememberMe) ?? false;
  String get rememberedEmail =>
      rememberMe ? (_storage.getString(StorageKeys.rememberedEmail) ?? '') : '';

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<bool> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    if (_busy) return false;
    _begin();
    try {
      await _repository.signIn(
        email: email,
        password: password,
        rememberMe: rememberMe,
      );
      await _saveRememberMe(email.trim(), rememberMe);
      _analytics.logLogin();
      AppLogger.info('Вхід виконано');
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _end();
    }
  }

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (_busy) return false;
    _begin();
    try {
      await _repository.signUp(
        fullName: fullName,
        email: email,
        password: password,
      );
      _analytics.logSignUp();
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } finally {
      _end();
    }
  }

  Future<void> signOut() async {
    _analytics.logEvent('logout');
    AppLogger.info('Вихід з облікового запису');
    try {
      await _repository.signOut();
    } on AuthException catch (e) {
      _error = e.message;
      notifyListeners();
    }
  }

  Future<void> _saveRememberMe(String email, bool remember) async {
    await _storage.setBool(StorageKeys.rememberMe, remember);
    if (remember) {
      await _storage.setString(StorageKeys.rememberedEmail, email);
    } else {
      await _storage.remove(StorageKeys.rememberedEmail);
    }
  }

  void _begin() {
    _busy = true;
    _error = null;
    notifyListeners();
  }

  void _end() {
    _busy = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
