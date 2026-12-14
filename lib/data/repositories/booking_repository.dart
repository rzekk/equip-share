import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/booking.dart';

/// Контракт доступу до бронювань користувача.
abstract interface class BookingRepository {
  /// Потік бронювань користувача [uid] (оновлюється в реальному часі).
  Stream<List<Booking>> watch(String uid);

  /// Створює бронювання або перезаписує існуюче (зміна часу, статусу).
  Future<void> save(String uid, Booking booking);
}

/// Реалізація на Cloud Firestore: підколекція `users/{uid}/bookings`.
/// Документ кожного бронювання має ідентифікатор виду EQ-849-Z.
class FirestoreBookingRepository implements BookingRepository {
  FirestoreBookingRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('users').doc(uid).collection('bookings');

  static Map<String, dynamic> _toMap(String uid, Booking b) => {
        'userId': uid,
        'equipmentId': b.equipmentId,
        'equipmentTitle': b.equipmentTitle,
        'location': b.location,
        'category': b.category,
        'start': Timestamp.fromDate(b.start),
        'end': Timestamp.fromDate(b.end),
        'status': b.status.name,
        'notes': b.notes,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  static Booking _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final m = doc.data() ?? const <String, dynamic>{};
    return Booking(
      id: doc.id,
      equipmentId: (m['equipmentId'] as String?) ?? '',
      equipmentTitle: (m['equipmentTitle'] as String?) ?? '',
      location: (m['location'] as String?) ?? '',
      category: (m['category'] as String?) ?? '',
      start: (m['start'] as Timestamp).toDate(),
      end: (m['end'] as Timestamp).toDate(),
      status: BookingStatus.values.firstWhere(
        (s) => s.name == m['status'],
        orElse: () => BookingStatus.pending,
      ),
      notes: (m['notes'] as String?) ?? '',
    );
  }

  @override
  Stream<List<Booking>> watch(String uid) =>
      _col(uid).snapshots().map((s) => s.docs.map(_fromDoc).toList());

  @override
  Future<void> save(String uid, Booking booking) =>
      _col(uid).doc(booking.id).set(_toMap(uid, booking));
}

/// Реалізація в пам'яті: для тестів і запуску без Firebase.
class InMemoryBookingRepository implements BookingRepository {
  InMemoryBookingRepository([Map<String, List<Booking>> initial = const {}])
      : _data = {for (final e in initial.entries) e.key: [...e.value]};

  final Map<String, List<Booking>> _data;
  final StreamController<(String, List<Booking>)> _controller =
      StreamController<(String, List<Booking>)>.broadcast();

  @override
  Stream<List<Booking>> watch(String uid) async* {
    yield List.unmodifiable(_data[uid] ?? const <Booking>[]);
    yield* _controller.stream.where((e) => e.$1 == uid).map((e) => e.$2);
  }

  @override
  Future<void> save(String uid, Booking booking) async {
    final list = _data.putIfAbsent(uid, () => []);
    final i = list.indexWhere((b) => b.id == booking.id);
    if (i >= 0) {
      list[i] = booking;
    } else {
      list.add(booking);
    }
    _controller.add((uid, List.unmodifiable(list)));
  }
}
