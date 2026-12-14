import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/equipment.dart';

/// Контракт доступу до каталогу обладнання. Каталог спільний для всіх
/// користувачів, тому зміни одного клієнта одразу з'являються в інших (Stream).
abstract interface class EquipmentRepository {
  /// Потік актуального списку обладнання (оновлюється в реальному часі).
  Stream<List<Equipment>> watchAll();

  Future<List<Equipment>> getAll();

  /// Створює новий ідентифікатор документа (без звернення до мережі).
  String newId();

  Future<void> add(Equipment item);
  Future<void> addAll(List<Equipment> items);
  Future<void> update(Equipment item);
  Future<void> delete(String id);
}

/// Реалізація на Cloud Firestore: колекція `equipment`, документ на кожну одиницю.
class FirestoreEquipmentRepository implements EquipmentRepository {
  FirestoreEquipmentRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('equipment');

  static Map<String, dynamic> _toMap(Equipment e) => {
        'title': e.title,
        'category': e.category,
        'inventoryNumber': e.inventoryNumber,
        'status': e.status.name,
        'location': e.location,
        'description': e.description,
        'maxHoldHours': e.maxHoldHours,
        'ownerId': e.ownerId,
        'photoUrl': e.photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  static Equipment _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    final created = m['createdAt'];
    return Equipment.fromJson({
      ...m,
      'id': doc.id,
      'createdAt': created is Timestamp ? created.toDate().toIso8601String() : null,
    });
  }

  @override
  Stream<List<Equipment>> watchAll() =>
      _col.snapshots().map((s) => s.docs.map(_fromDoc).toList());

  @override
  Future<List<Equipment>> getAll() async {
    final snapshot = await _col.get();
    return snapshot.docs.map(_fromDoc).toList();
  }

  @override
  String newId() => _col.doc().id;

  @override
  Future<void> add(Equipment item) =>
      _col.doc(item.id).set({..._toMap(item), 'createdAt': FieldValue.serverTimestamp()});

  @override
  Future<void> addAll(List<Equipment> items) {
    final batch = _db.batch();
    for (final item in items) {
      batch.set(_col.doc(item.id), {..._toMap(item), 'createdAt': FieldValue.serverTimestamp()});
    }
    return batch.commit();
  }

  @override
  Future<void> update(Equipment item) => _col.doc(item.id).update(_toMap(item));

  @override
  Future<void> delete(String id) => _col.doc(id).delete();
}

/// Реалізація в пам'яті: для тестів і запуску без Firebase.
class InMemoryEquipmentRepository implements EquipmentRepository {
  InMemoryEquipmentRepository([List<Equipment> initial = const []])
      : _items = [...initial];

  final List<Equipment> _items;
  final StreamController<List<Equipment>> _controller =
      StreamController<List<Equipment>>.broadcast();
  int _counter = 0;

  void _emit() => _controller.add(List.unmodifiable(_items));

  @override
  Stream<List<Equipment>> watchAll() async* {
    yield List.unmodifiable(_items);
    yield* _controller.stream;
  }

  @override
  Future<List<Equipment>> getAll() async => List.unmodifiable(_items);

  @override
  String newId() => 'mem-${_counter++}';

  @override
  Future<void> add(Equipment item) async {
    _items.add(item);
    _emit();
  }

  @override
  Future<void> addAll(List<Equipment> items) async {
    _items.addAll(items);
    _emit();
  }

  @override
  Future<void> update(Equipment item) async {
    final i = _items.indexWhere((e) => e.id == item.id);
    if (i >= 0) _items[i] = item;
    _emit();
  }

  @override
  Future<void> delete(String id) async {
    _items.removeWhere((e) => e.id == id);
    _emit();
  }
}
