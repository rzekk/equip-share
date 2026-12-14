import 'package:shared_preferences/shared_preferences.dart';

/// Ключі, під якими застосунок зберігає дані на пристрої.
abstract final class StorageKeys {
  static const String rememberMe = 'remember_me';
  static const String rememberedEmail = 'remembered_email';
  static const String catalogCategory = 'catalog_category';
  static const String catalogSort = 'catalog_sort';
}

/// Контракт локального key–value сховища. Решта коду залежить лише від нього,
/// тому в тестах SharedPreferences підміняється [InMemoryStorage].
abstract interface class LocalStorage {
  String? getString(String key);
  bool? getBool(String key);
  Future<void> setString(String key, String value);
  Future<void> setBool(String key, bool value);
  Future<void> remove(String key);
}

/// Реалізація на пакеті shared_preferences (localStorage у вебі,
/// SharedPreferences/NSUserDefaults на мобільних платформах).
class SharedPrefsStorage implements LocalStorage {
  SharedPrefsStorage(this._prefs);

  final SharedPreferences _prefs;

  /// Асинхронно відкриває сховище один раз під час запуску,
  /// після чого читання виконуються синхронно.
  static Future<SharedPrefsStorage> create() async =>
      SharedPrefsStorage(await SharedPreferences.getInstance());

  @override
  String? getString(String key) => _prefs.getString(key);

  @override
  bool? getBool(String key) => _prefs.getBool(key);

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  @override
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);
}

/// Сховище в пам'яті (тести та запуск без SharedPreferences).
class InMemoryStorage implements LocalStorage {
  final Map<String, Object> _data = {};

  @override
  String? getString(String key) {
    final v = _data[key];
    return v is String ? v : null;
  }

  @override
  bool? getBool(String key) {
    final v = _data[key];
    return v is bool ? v : null;
  }

  @override
  Future<void> setString(String key, String value) async => _data[key] = value;

  @override
  Future<void> setBool(String key, bool value) async => _data[key] = value;

  @override
  Future<void> remove(String key) async => _data.remove(key);
}
