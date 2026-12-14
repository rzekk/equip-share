import 'dart:typed_data';

import '../core/services/analytics_service.dart';
import '../data/repositories/file_storage_repository.dart';
import 'safe_notifier.dart';

/// Результат завантаження: або посилання на файл, або текст помилки.
class UploadResult {
  const UploadResult.ok(String this.url) : error = null;
  const UploadResult.failed(String this.error) : url = null;

  final String? url;
  final String? error;

  bool get ok => url != null;
}

/// Завантаження зображень у хмарне сховище: перевіряє тип і розмір файлу,
/// формує шлях, викликає репозиторій і зберігає стан «йде завантаження».
class MediaNotifier extends SafeNotifier {
  MediaNotifier({
    required FileStorageRepository repository,
    AnalyticsService? analytics,
    DateTime Function()? clock,
  })  : _repository = repository,
        _analytics = analytics,
        _clock = clock ?? DateTime.now;

  /// Максимальний розмір файлу — 5 МБ (ФВ-48).
  static const int maxBytes = 5 * 1024 * 1024;

  /// Дозволені розширення та відповідні MIME-типи.
  static const Map<String, String> allowedTypes = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
  };

  final FileStorageRepository _repository;
  final AnalyticsService? _analytics;
  final DateTime Function() _clock;

  bool _uploading = false;

  bool get isUploading => _uploading;

  Future<UploadResult> uploadAvatar({
    required String uid,
    required Uint8List bytes,
    required String fileName,
  }) =>
      _upload('avatars/$uid', bytes, fileName);

  Future<UploadResult> uploadEquipmentPhoto({
    required String equipmentId,
    required Uint8List bytes,
    required String fileName,
  }) =>
      _upload('equipment/$equipmentId', bytes, fileName);

  static String extensionOf(String fileName) {
    final dot = fileName.lastIndexOf('.');
    return dot < 0 ? '' : fileName.substring(dot + 1).toLowerCase();
  }

  Future<UploadResult> _upload(String folder, Uint8List bytes, String fileName) async {
    final ext = extensionOf(fileName);
    final contentType = allowedTypes[ext];
    if (contentType == null) {
      return const UploadResult.failed('Підтримуються лише зображення JPG, PNG та WebP.');
    }
    if (bytes.isEmpty) return const UploadResult.failed('Файл порожній.');
    if (bytes.length > maxBytes) {
      return const UploadResult.failed('Файл завеликий. Максимальний розмір — 5 МБ.');
    }
    if (_uploading) return const UploadResult.failed('Завантаження вже триває.');

    _uploading = true;
    notifyListeners();
    try {
      // Позначка часу в назві робить шлях унікальним, тож перезапис не потрібен.
      final path = '$folder/${_clock().millisecondsSinceEpoch}.$ext';
      final url = await _repository.uploadImage(
        path: path,
        bytes: bytes,
        contentType: contentType,
      );
      _analytics?.logEvent('file_uploaded', {'folder': folder.split('/').first});
      return UploadResult.ok(url);
    } on FileStorageException catch (e) {
      return UploadResult.failed(e.message);
    } catch (_) {
      return const UploadResult.failed('Не вдалося завантажити файл. Спробуйте ще раз.');
    } finally {
      _uploading = false;
      notifyListeners();
    }
  }
}
