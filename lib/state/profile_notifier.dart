import '../core/services/analytics_service.dart';
import '../data/models/app_user.dart';
import '../data/models/user_profile.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/user_profile_repository.dart';
import 'safe_notifier.dart';

/// Стан профілю: збереження імені, фото, зміна пароля. Ім'я й фото зберігаються
/// у Firebase Auth, а відділ і телефон — у документі Cloud Firestore `users/{uid}`
/// (документ створюється автоматично під час першого входу).
class ProfileNotifier extends SafeNotifier {
  ProfileNotifier({
    required AuthRepository repository,
    required AnalyticsService analytics,
    required UserProfileRepository profiles,
  })  : _repository = repository,
        _analytics = analytics,
        _profiles = profiles;

  final AuthRepository _repository;
  final AnalyticsService _analytics;
  final UserProfileRepository _profiles;

  String? _uid;
  String _email = '';
  String _department = '';
  String _phone = '';
  String _role = UserProfile.roleUser;

  /// true, коли дані профілю прочитано з Firestore (екран тоді заповнює поля).
  bool loaded = false;
  String? loadError;

  bool savingProfile = false;
  bool updatingPhoto = false;
  bool changingPassword = false;
  String? profileMessage;
  String? profileError;
  String? passwordMessage;
  String? passwordError;
  bool passwordNeedsRelogin = false;

  String get department => _department;
  String get phone => _phone;
  String get role => _role;

  /// Чи є користувач адміністратором (доступ до розділу «Equipment Management»).
  bool get isAdmin => _role == UserProfile.roleAdmin;

  /// Викликається з ProxyProvider під час build — тому без notifyListeners().
  /// Читання документа з Firestore стартує асинхронно.
  void bindUser(AppUser? user) {
    if (user?.uid == _uid) return;
    _uid = user?.uid;
    _email = user?.email ?? '';
    _department = '';
    _phone = '';
    _role = UserProfile.roleUser;
    loaded = false;
    loadError = null;
    profileMessage = null;
    profileError = null;
    passwordMessage = null;
    passwordError = null;
    passwordNeedsRelogin = false;
    if (user != null) Future<void>.microtask(() => _loadProfile(user));
  }

  Future<void> _loadProfile(AppUser user) async {
    try {
      var profile = await _profiles.load(user.uid);
      if (user.uid != _uid) return; // користувач змінився під час завантаження
      if (profile == null) {
        // Перший вхід: створюємо документ users/{uid}.
        profile = UserProfile(displayName: user.name, email: user.email);
        await _profiles.save(user.uid, profile);
      }
      _department = profile.department;
      _phone = profile.phone;
      _role = profile.role;
    } catch (_) {
      loadError = 'Не вдалося завантажити дані профілю.';
    }
    if (user.uid != _uid) return;
    loaded = true;
    notifyListeners();
  }

  void clearProfileMessages() {
    profileMessage = null;
    profileError = null;
    notifyListeners();
  }

  Future<void> saveProfile({
    required String name,
    required String department,
    required String phone,
  }) async {
    if (savingProfile) return;
    savingProfile = true;
    profileMessage = null;
    profileError = null;
    notifyListeners();
    try {
      await _repository.updateProfile(displayName: name);
      final uid = _uid;
      if (uid != null) {
        await _profiles.save(
          uid,
          UserProfile(
            displayName: name.trim(),
            email: _email,
            department: department.trim(),
            phone: phone.trim(),
            role: _role,
          ),
        );
      }
      _department = department.trim();
      _phone = phone.trim();
      _analytics.logEvent('profile_updated');
      profileMessage = 'Зміни збережено.';
    } on AuthException catch (e) {
      profileError = e.message;
    } catch (_) {
      profileError = 'Не вдалося зберегти дані профілю. Спробуйте ще раз.';
    } finally {
      savingProfile = false;
      notifyListeners();
    }
  }

  Future<void> setPhoto(String url) =>
      _updatePhoto(() => _repository.updateProfile(photoUrl: url), 'avatar_changed');

  Future<void> removePhoto() =>
      _updatePhoto(() => _repository.updateProfile(clearPhoto: true), 'avatar_removed');

  Future<void> _updatePhoto(Future<void> Function() action, String event) async {
    if (updatingPhoto) return;
    updatingPhoto = true;
    profileMessage = null;
    profileError = null;
    notifyListeners();
    try {
      await action();
      _analytics.logEvent(event);
    } on AuthException catch (e) {
      profileError = e.message;
    } finally {
      updatingPhoto = false;
      notifyListeners();
    }
  }

  /// Повертає true, якщо пароль змінено (екран тоді очищає поля).
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (changingPassword) return false;
    changingPassword = true;
    passwordMessage = null;
    passwordError = null;
    passwordNeedsRelogin = false;
    notifyListeners();
    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      _analytics.logEvent('password_changed');
      passwordMessage = 'Пароль успішно оновлено.';
      return true;
    } on AuthException catch (e) {
      final wrongCurrent = e.code == 'wrong-password' || e.code == 'invalid-credential';
      passwordError = wrongCurrent ? 'Поточний пароль введено невірно.' : e.message;
      passwordNeedsRelogin = e.requiresRecentLogin;
      return false;
    } finally {
      changingPassword = false;
      notifyListeners();
    }
  }
}
