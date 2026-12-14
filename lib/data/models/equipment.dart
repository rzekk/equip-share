enum EquipmentStatus {
  available('Available'),
  inUse('In Use'),
  maintenance('Maintenance');

  const EquipmentStatus(this.label);
  final String label;
}

/// Одиниця обладнання, яку можна забронювати.
class Equipment {
  const Equipment({
    required this.id,
    required this.title,
    required this.category,
    required this.inventoryNumber,
    required this.status,
    this.location = 'Main Lab',
    this.description = '',
    this.maxHoldHours = 24,
    this.ownerId = '',
    this.photoUrl,
    this.createdAt,
  });

  final String id;
  final String title;
  final String category;
  final String inventoryNumber;
  final EquipmentStatus status;
  final String location;
  final String description;
  final int maxHoldHours;

  /// uid користувача, який створив запис (лише він може змінювати й видаляти).
  final String ownerId;

  /// Посилання на фото у хмарному сховищі (необов'язкове).
  final String? photoUrl;

  /// Час створення запису (null, доки сервер не підтвердив запис).
  final DateTime? createdAt;

  bool get isAvailable => status == EquipmentStatus.available;

  String get maxHoldLabel => '$maxHoldHours Hours Max';

  Equipment copyWith({
    String? title,
    String? category,
    String? inventoryNumber,
    EquipmentStatus? status,
    String? location,
    String? description,
    int? maxHoldHours,
    String? ownerId,
    String? photoUrl,
    bool clearPhoto = false,
    String? id,
  }) {
    return Equipment(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      inventoryNumber: inventoryNumber ?? this.inventoryNumber,
      status: status ?? this.status,
      location: location ?? this.location,
      description: description ?? this.description,
      maxHoldHours: maxHoldHours ?? this.maxHoldHours,
      ownerId: ownerId ?? this.ownerId,
      photoUrl: clearPhoto ? null : (photoUrl ?? this.photoUrl),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'inventoryNumber': inventoryNumber,
        'status': status.name,
        'location': location,
        'description': description,
        'maxHoldHours': maxHoldHours,
        'ownerId': ownerId,
        'photoUrl': photoUrl,
        'createdAt': createdAt?.toIso8601String(),
      };

  factory Equipment.fromJson(Map<String, dynamic> json) {
    return Equipment(
      id: json['id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      inventoryNumber: json['inventoryNumber'] as String,
      status: EquipmentStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => EquipmentStatus.available,
      ),
      location: (json['location'] as String?) ?? 'Main Lab',
      description: (json['description'] as String?) ?? '',
      maxHoldHours: (json['maxHoldHours'] as num?)?.toInt() ?? 24,
      ownerId: (json['ownerId'] as String?) ?? '',
      photoUrl: json['photoUrl'] as String?,
      createdAt: json['createdAt'] is String
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }
}
