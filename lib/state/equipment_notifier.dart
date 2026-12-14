import 'dart:async';

import '../core/services/analytics_service.dart';
import '../core/storage/local_storage.dart';
import '../data/mock_data.dart';
import '../data/models/equipment.dart';
import '../data/repositories/equipment_repository.dart';
import 'safe_notifier.dart';

enum EquipmentSort {
  nameAsc('Name A–Z'),
  nameDesc('Name Z–A'),
  availableFirst('Available first');

  const EquipmentSort(this.label);
  final String label;
}

/// Каталог обладнання. Список приходить із Cloud Firestore потоком, тому зміни
/// інших користувачів з'являються без перезавантаження. Тут же — пошук, фільтр
/// за категорією, сортування та створення/редагування/видалення записів.
/// Обрані категорія й сортування запам'ятовуються локально (SharedPreferences).
class EquipmentNotifier extends SafeNotifier {
  EquipmentNotifier({
    required EquipmentRepository repository,
    required LocalStorage storage,
    AnalyticsService? analytics,
  })  : _repository = repository,
        _storage = storage,
        _analytics = analytics {
    final savedCategory = storage.getString(StorageKeys.catalogCategory);
    if (savedCategory != null && MockData.categories.contains(savedCategory)) {
      _category = savedCategory;
    }
    final savedSort = storage.getString(StorageKeys.catalogSort);
    _sort = EquipmentSort.values.firstWhere(
      (s) => s.name == savedSort,
      orElse: () => EquipmentSort.nameAsc,
    );
  }

  final EquipmentRepository _repository;
  final LocalStorage _storage;
  final AnalyticsService? _analytics;
  StreamSubscription<List<Equipment>>? _subscription;

  String? _uid;
  LoadStatus _status = LoadStatus.idle;
  String? _error;
  List<Equipment> _items = const [];
  String _category = MockData.allCategories;
  String _query = '';
  EquipmentSort _sort = EquipmentSort.nameAsc;

  LoadStatus get status => _status;
  String? get error => _error;
  List<Equipment> get items => _items;
  String get category => _category;
  String get query => _query;
  EquipmentSort get sort => _sort;

  /// Прив'язує потік Firestore до користувача (правила доступу вимагають входу).
  /// Викликається з ProxyProvider під час build — тому без notifyListeners().
  void bindUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _subscribe();
  }

  /// Повторне підключення до потоку (кнопка «Спробувати ще раз»).
  Future<void> load() async {
    _subscribe();
    notifyListeners();
  }

  void _subscribe() {
    _subscription?.cancel();
    _subscription = null;
    _items = const [];
    _error = null;
    if (_uid == null) {
      _status = LoadStatus.idle;
      return;
    }
    _status = LoadStatus.loading;
    _subscription = _repository.watchAll().listen(
      (data) {
        _items = List.unmodifiable(data);
        _status = LoadStatus.ready;
        _error = null;
        notifyListeners();
      },
      onError: (Object _) {
        _status = LoadStatus.error;
        _error = 'Не вдалося завантажити каталог обладнання. Перевірте з’єднання та права доступу.';
        notifyListeners();
      },
    );
  }

  /// Список після застосування пошуку, фільтра та сортування.
  List<Equipment> get visible {
    final q = _query.trim().toLowerCase();
    final result = _items.where((e) {
      final byCategory = _category == MockData.allCategories || e.category == _category;
      final byQuery = q.isEmpty ||
          e.title.toLowerCase().contains(q) ||
          e.inventoryNumber.toLowerCase().contains(q);
      return byCategory && byQuery;
    }).toList();
    result.sort(_comparator);
    return result;
  }

  int _comparator(Equipment a, Equipment b) {
    int byName() => a.title.toLowerCase().compareTo(b.title.toLowerCase());
    switch (_sort) {
      case EquipmentSort.nameAsc:
        return byName();
      case EquipmentSort.nameDesc:
        return -byName();
      case EquipmentSort.availableFirst:
        final c = a.status.index.compareTo(b.status.index);
        return c != 0 ? c : byName();
    }
  }

  int countWhere(EquipmentStatus status) =>
      _items.where((e) => e.status == status).length;

  Equipment? byId(String id) {
    for (final e in _items) {
      if (e.id == id) return e;
    }
    return null;
  }

  bool inventoryNumberTaken(String number, {String? excludeId}) {
    final n = number.trim().toLowerCase();
    return _items.any((e) => e.id != excludeId && e.inventoryNumber.toLowerCase() == n);
  }

  String newId() => _repository.newId();

  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
    notifyListeners();
  }

  void setCategory(String value) {
    if (value == _category) return;
    _category = value;
    _storage.setString(StorageKeys.catalogCategory, value);
    notifyListeners();
  }

  void setSort(EquipmentSort value) {
    if (value == _sort) return;
    _sort = value;
    _storage.setString(StorageKeys.catalogSort, value.name);
    notifyListeners();
  }

  /// Створює запис; автором стає поточний користувач. Помилки (наприклад,
  /// відмова правил доступу) перекидаються екрану. Список оновить потік.
  Future<void> add(Equipment item) async {
    final uid = _uid;
    if (uid == null) throw StateError('Користувач не авторизований');
    await _repository.add(item.copyWith(ownerId: uid));
    _analytics?.logEvent('equipment_created', {'category': item.category});
  }

  Future<void> update(Equipment item) async {
    await _repository.update(item);
    _analytics?.logEvent('equipment_updated', {'equipment_id': item.id});
  }

  Future<void> remove(String id) async {
    await _repository.delete(id);
    _analytics?.logEvent('equipment_deleted', {'equipment_id': id});
  }

  /// Додає демонстраційне обладнання з [MockData] (для порожнього каталогу).
  Future<void> seedDemoData() async {
    final uid = _uid;
    if (uid == null) return;
    await _repository.addAll([
      for (final e in MockData.equipment)
        e.copyWith(id: _repository.newId(), ownerId: uid),
    ]);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
