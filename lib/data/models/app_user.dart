/// Користувач застосунку (проєкція FirebaseAuth User без залежності від Firebase).
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
  });

  final String uid;
  final String email;
  final String? displayName;
  final String? photoUrl;

  /// Ім'я для відображення: displayName або частина email до «@».
  String get name {
    final n = displayName?.trim();
    if (n != null && n.isNotEmpty) return n;
    return email.contains('@') ? email.split('@').first : email;
  }

  /// Ініціали для аватара-заглушки (до двох літер).
  String get initials {
    final parts = name
        .replaceAll('Dr. ', '')
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) return '?';
    return parts.map((p) => p[0].toUpperCase()).join();
  }
}
