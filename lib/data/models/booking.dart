import '../../core/utils/formatters.dart';

enum BookingStatus {
  confirmed('Confirmed'),
  pending('Pending Approval'),
  completed('Completed'),
  cancelled('Cancelled');

  const BookingStatus(this.label);
  final String label;
}

/// Бронювання обладнання. Назва, локація й категорія — знімок на момент
/// створення, тому бронювання лишається зрозумілим, навіть якщо обладнання видалено.
class Booking {
  const Booking({
    required this.id,
    required this.equipmentId,
    required this.equipmentTitle,
    required this.location,
    required this.category,
    required this.start,
    required this.end,
    required this.status,
    this.notes = '',
  });

  /// Мінімальний інтервал до початку, за який ще можна змінити чи скасувати бронь.
  static const Duration modifyWindow = Duration(hours: 2);

  final String id;
  final String equipmentId;
  final String equipmentTitle;
  final String location;
  final String category;
  final DateTime start;
  final DateTime end;
  final BookingStatus status;
  final String notes;

  bool get isActive =>
      status == BookingStatus.confirmed || status == BookingStatus.pending;

  Duration get duration => end.difference(start);

  String get dateLabel => Fmt.date(start);
  String get timeLabel => Fmt.timeRange(start, end);

  /// Чи можна змінити/скасувати бронь (активна й до початку лишилось ≥ 2 год).
  bool canModify(DateTime now) =>
      isActive && start.difference(now) >= modifyWindow;

  Booking copyWith({
    DateTime? start,
    DateTime? end,
    BookingStatus? status,
    String? notes,
  }) {
    return Booking(
      id: id,
      equipmentId: equipmentId,
      equipmentTitle: equipmentTitle,
      location: location,
      category: category,
      start: start ?? this.start,
      end: end ?? this.end,
      status: status ?? this.status,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'equipmentId': equipmentId,
        'equipmentTitle': equipmentTitle,
        'location': location,
        'category': category,
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
        'status': status.name,
        'notes': notes,
      };

  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'] as String,
      equipmentId: json['equipmentId'] as String,
      equipmentTitle: json['equipmentTitle'] as String,
      location: (json['location'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      start: DateTime.parse(json['start'] as String),
      end: DateTime.parse(json['end'] as String),
      status: BookingStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => BookingStatus.pending,
      ),
      notes: (json['notes'] as String?) ?? '',
    );
  }
}
