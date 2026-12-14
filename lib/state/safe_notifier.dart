import 'package:flutter/foundation.dart';

/// Стан завантаження даних для спискових екранів.
enum LoadStatus { idle, loading, ready, error }

/// ChangeNotifier, який ігнорує notifyListeners() після dispose().
/// Асинхронні операції (запит, що завершився після закриття екрана)
/// не призводять до помилки «used after being disposed».
abstract class SafeNotifier extends ChangeNotifier {
  bool _disposed = false;

  bool get isDisposed => _disposed;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
