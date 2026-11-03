/// Валідатори для TextFormField.validator: повертають текст помилки або null.
abstract final class Validators {
  static final RegExp _email =
      RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$');
  static final RegExp _symbol = RegExp(r'[^A-Za-z0-9\s]');

  static String? required(String? value, {String message = 'Обов’язкове поле'}) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Введіть електронну пошту';
    if (!_email.hasMatch(v)) return 'Некоректний формат email';
    return null;
  }

  /// Пароль для входу: лише не порожній.
  static String? passwordRequired(String? value) {
    if (value == null || value.isEmpty) return 'Введіть пароль';
    return null;
  }

  /// Новий пароль: щонайменше 8 символів і 1 спеціальний символ.
  static String? newPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Введіть пароль';
    if (v.length < 8) return 'Щонайменше 8 символів';
    if (!_symbol.hasMatch(v)) return 'Додайте щонайменше 1 спеціальний символ';
    return null;
  }

  static String? Function(String?) matches(
    String Function() other, {
    String message = 'Паролі не збігаються',
  }) {
    return (value) {
      if (value == null || value.isEmpty) return 'Повторіть пароль';
      if (value != other()) return message;
      return null;
    };
  }

  /// Користувацьке HTTPS-посилання на зображення (необов'язкове → null, якщо порожнє).
  static String? httpsUrl(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Введіть посилання';
    final uri = Uri.tryParse(v);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return 'Посилання має починатися з https://';
    }
    return null;
  }
}
