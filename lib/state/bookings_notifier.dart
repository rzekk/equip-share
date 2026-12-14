import 'dart:async';
import 'dart:math';

import '../core/services/analytics_service.dart';
import '../data/models/booking.dart';
import '../data/repositories/booking_repository.dart';
import 'safe_notifier.dart';

/// Бронювання поточного користувача. Список приходить із Cloud Firestore потоком
/// (users/{uid}/bookings); створення, зміна часу та скасування перевіряють
/// перетини й правило «2 години» і записують зміни в хмару.
class BookingsNotifier extends SafeNotifier {
  BookingsNotifier({
    required BookingRepository repository,
    AnalyticsService? analytics,
    DateTime Function()? clock,
  })  : _repository = repository,
        _analytics = analytics,
        _clock = clock ?? DateTime.now;

  /// Бронювання довше за цей час потребують погодження (статус Pending).
  static const Duration approvalThreshold = Duration(hours: 2);

  final BookingRepository _repository;
  final AnalyticsService? _analytics;
  final DateTime Function() _clock;
  final Random _random = Random();
  StreamSubscription<List<Booking>>? _subscription;

  String? _uid;
  LoadStatus _status = LoadStatus.idle;
  String? _error;
  List<Booking> _items = const [];

  LoadStatus get status => _status;
  String? get error => _error;
  DateTime get now => _clock();

  /// Прив'язує потік Firestore до користувача. Викликається з ProxyProvider
  /// під час build, тому тут немає notifyListeners().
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
    final uid = _uid;
    if (uid == null) {
      _status = LoadStatus.idle;
      return;
    }
    _status = LoadStatus.loading;
    _subscription = _repository.watch(uid).listen(
      (data) {
        _items = List.unmodifiable(data);
        _status = LoadStatus.ready;
        _error = null;
        notifyListeners();
      },
      onError: (Object _) {
        _status = LoadStatus.error;
        _error = 'Не вдалося завантажити бронювання. Перевірте з’єднання та права доступу.';
        notifyListeners();
      },
    );
  }

  List<Booking> get all => _items;

  List<Booking> get active =>
      _items.where((b) => b.isActive).toList()..sort((a, b) => a.start.compareTo(b.start));

  List<Booking> get history => _items
      .where((b) => b.status == BookingStatus.completed)
      .toList()
    ..sort((a, b) => b.start.compareTo(a.start));

  List<Booking> get cancelled => _items
      .where((b) => b.status == BookingStatus.cancelled)
      .toList()
    ..sort((a, b) => b.start.compareTo(a.start));

  int get activeCount => active.length;
  int get pendingCount =>
      _items.where((b) => b.status == BookingStatus.pending).length;

  Booking? byId(String id) {
    for (final b in _items) {
      if (b.id == id) return b;
    }
    return null;
  }

  /// Активні майбутні бронювання конкретного обладнання.
  List<Booking> upcomingFor(String equipmentId) => active
      .where((b) => b.equipmentId == equipmentId && b.end.isAfter(now))
      .toList();

  Booking? conflictFor(String equipmentId, DateTime start, DateTime end, {String? excludeId}) {
    for (final b in _items) {
      if (!b.isActive || b.id == excludeId || b.equipmentId != equipmentId) continue;
      if (start.isBefore(b.end) && end.isAfter(b.start)) return b;
    }
    return null;
  }

  /// Текст помилки для вибраного слота або null, якщо слот вільний.
  String? validateSlot({
    required String equipmentId,
    required DateTime start,
    required DateTime end,
    String? excludeId,
  }) {
    if (!end.isAfter(start)) return 'Час завершення має бути пізніше за початок.';
    if (start.isBefore(now)) return 'Не можна бронювати час, що вже минув.';
    final conflict = conflictFor(equipmentId, start, end, excludeId: excludeId);
    if (conflict != null) {
      return 'Слот перетинається з бронюванням ${conflict.id} (${conflict.timeLabel}).';
    }
    return null;
  }

  BookingStatus _statusFor(DateTime start, DateTime end) =>
      end.difference(start) > approvalThreshold
          ? BookingStatus.pending
          : BookingStatus.confirmed;

  String _newId() {
    const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    while (true) {
      final id = 'EQ-${100 + _random.nextInt(900)}-${letters[_random.nextInt(letters.length)]}';
      if (byId(id) == null) return id;
    }
  }

  /// Повертає текст помилки або null за успіху.
  Future<String?> create({
    required String equipmentId,
    required String equipmentTitle,
    required String location,
    required String category,
    required DateTime start,
    required DateTime end,
    String notes = '',
  }) async {
    final uid = _uid;
    if (uid == null) return 'Сеанс завершено. Увійдіть знову.';
    final error = validateSlot(equipmentId: equipmentId, start: start, end: end);
    if (error != null) return error;
    final booking = Booking(
      id: _newId(),
      equipmentId: equipmentId,
      equipmentTitle: equipmentTitle,
      location: location,
      category: category,
      start: start,
      end: end,
      status: _statusFor(start, end),
      notes: notes.trim(),
    );
    final result = await _save(uid, booking);
    if (result == null) {
      _analytics?.logEvent('booking_created', {'equipment_id': equipmentId});
    }
    return result;
  }

  Future<String?> reschedule(
    String id, {
    required DateTime start,
    required DateTime end,
    String? notes,
  }) async {
    final uid = _uid;
    final existing = byId(id);
    if (uid == null || existing == null) return 'Бронювання не знайдено.';
    if (!existing.canModify(now)) {
      return 'Бронювання можна змінити не пізніше ніж за 2 години до початку.';
    }
    final error = validateSlot(
      equipmentId: existing.equipmentId,
      start: start,
      end: end,
      excludeId: id,
    );
    if (error != null) return error;
    final updated = existing.copyWith(
      start: start,
      end: end,
      notes: notes?.trim(),
      status: _statusFor(start, end),
    );
    final result = await _save(uid, updated);
    if (result == null) _analytics?.logEvent('booking_rescheduled', {'booking_id': id});
    return result;
  }

  Future<String?> cancel(String id) async {
    final uid = _uid;
    final existing = byId(id);
    if (uid == null || existing == null) return 'Бронювання не знайдено.';
    if (!existing.canModify(now)) {
      return 'Скасувати можна не пізніше ніж за 2 години до початку.';
    }
    final updated = existing.copyWith(status: BookingStatus.cancelled);
    final result = await _save(uid, updated);
    if (result == null) _analytics?.logEvent('booking_cancelled', {'booking_id': id});
    return result;
  }

  /// Записує бронювання в Firestore. Список оновиться сам, коли потік
  /// віддасть новий знімок (локально — одразу, ще до підтвердження сервером).
  Future<String?> _save(String uid, Booking booking) async {
    try {
      await _repository.save(uid, booking);
      return null;
    } catch (_) {
      return 'Не вдалося зберегти зміни. Перевірте з’єднання та спробуйте ще раз.';
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
