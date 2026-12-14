import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Помилка хмарного файлового сховища з текстом, зрозумілим користувачу.
class FileStorageException implements Exception {
  const FileStorageException(this.message);

  final String message;

  @override
  String toString() => 'FileStorageException: $message';
}

/// Контракт хмарного файлового сховища.
abstract interface class FileStorageRepository {
  /// Завантажує зображення за шляхом [path] (наприклад `avatars/uid/1700.png`)
  /// і повертає публічне посилання на нього.
  Future<String> uploadImage({
    required String path,
    required Uint8List bytes,
    required String contentType,
  });
}

/// Supabase Storage: файли надсилаються HTTP-запитом до REST API сховища,
/// а публічні посилання формуються з назви публічного bucket'а.
///
/// Параметри проєкту передаються під час запуску через --dart-define
/// (див. main.dart), тому ключі не потрапляють у репозиторій.
class SupabaseStorageRepository implements FileStorageRepository {
  SupabaseStorageRepository({
    required String projectUrl,
    required this.anonKey,
    this.bucket = 'images',
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
  })  : projectUrl = projectUrl.endsWith('/')
            ? projectUrl.substring(0, projectUrl.length - 1)
            : projectUrl,
        _client = client ?? http.Client();

  final String projectUrl;
  final String anonKey;
  final String bucket;
  final Duration timeout;
  final http.Client _client;

  static String _encodePath(String path) =>
      path.split('/').map(Uri.encodeComponent).join('/');

  /// Публічне посилання на файл у публічному bucket'і.
  String publicUrl(String path) =>
      '$projectUrl/storage/v1/object/public/$bucket/${_encodePath(path)}';

  @override
  Future<String> uploadImage({
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final uri = Uri.parse('$projectUrl/storage/v1/object/$bucket/${_encodePath(path)}');
    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'apikey': anonKey,
              // Старий ключ anon — це JWT (eyJ...), його передаємо й як Bearer.
              // Новий publishable-ключ (sb_publishable_...) — не JWT, лише в apikey.
              if (anonKey.startsWith('eyJ')) 'Authorization': 'Bearer $anonKey',
              'Content-Type': contentType,
              'Cache-Control': 'max-age=3600',
            },
            body: bytes,
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const FileStorageException('Сховище не відповідає. Спробуйте ще раз.');
    } on http.ClientException {
      throw const FileStorageException('Немає з’єднання зі сховищем файлів.');
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      return publicUrl(path);
    }
    var details = '';
    try {
      final body = jsonDecode(response.body);
      if (body is Map && body['message'] is String) details = ' ${body['message']}';
    } catch (_) {
      // Тіло відповіді не JSON — залишаємо лише код статусу.
    }
    throw FileStorageException('Помилка сховища (${response.statusCode}).$details');
  }
}

/// Використовується, коли Supabase не налаштовано: завантаження недоступне,
/// а решта застосунку працює як раніше.
class UnconfiguredFileStorageRepository implements FileStorageRepository {
  const UnconfiguredFileStorageRepository();

  @override
  Future<String> uploadImage({
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) {
    throw const FileStorageException(
      'Хмарне сховище не налаштовано. Запустіть застосунок з параметрами '
      'SUPABASE_URL і SUPABASE_ANON_KEY.',
    );
  }
}
