/// Додаткові дані профілю, які зберігаються в Firestore (колекція users).
/// Ім'я та фото лишаються у Firebase Auth, а тут — відділ, телефон і контакти.
class UserProfile {
  const UserProfile({
    this.displayName = '',
    this.email = '',
    this.department = '',
    this.phone = '',
    this.role = 'user',
  });

  /// Ролі користувачів: звичайний користувач та адміністратор.
  static const String roleUser = 'user';
  static const String roleAdmin = 'admin';

  final String displayName;
  final String email;
  final String department;
  final String phone;

  /// Роль призначає адміністратор у консолі Firebase; клієнт змінити її не може
  /// (правила Firestore).
  final String role;

  bool get isAdmin => role == roleAdmin;

  UserProfile copyWith({
    String? displayName,
    String? email,
    String? department,
    String? phone,
  }) {
    return UserProfile(
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      department: department ?? this.department,
      phone: phone ?? this.phone,
    );
  }

  Map<String, dynamic> toMap() => {
        'displayName': displayName,
        'email': email,
        'department': department,
        'phone': phone,
        'role': role,
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        displayName: (map['displayName'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        department: (map['department'] as String?) ?? '',
        phone: (map['phone'] as String?) ?? '',
        role: (map['role'] as String?) ?? roleUser,
      );
}
