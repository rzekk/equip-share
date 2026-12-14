import 'dart:typed_data';

import 'package:equipshare/data/repositories/file_storage_repository.dart';
import 'package:equipshare/state/media_notifier.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeStorage implements FileStorageRepository {
  String? lastPath;
  String? lastType;

  @override
  Future<String> uploadImage({
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    lastPath = path;
    lastType = contentType;
    return 'https://cdn.test/$path';
  }
}

void main() {
  group('SupabaseStorageRepository', () {
    test('надсилає POST із ключем і повертає публічне посилання', () async {
      late http.Request captured;
      final client = MockClient((request) async {
        captured = request;
        return http.Response('{"Key":"images/avatars/u1/1.png"}', 200);
      });
      final repo = SupabaseStorageRepository(
        projectUrl: 'https://abc.supabase.co/',
        anonKey: 'anon-key',
        bucket: 'images',
        client: client,
      );
      final url = await repo.uploadImage(
        path: 'avatars/u1/1.png',
        bytes: Uint8List.fromList([1, 2, 3]),
        contentType: 'image/png',
      );
      expect(captured.method, 'POST');
      expect(captured.url.toString(),
          'https://abc.supabase.co/storage/v1/object/images/avatars/u1/1.png');
      expect(captured.headers['apikey'], 'anon-key');
      expect(captured.headers['Content-Type'], startsWith('image/png'));
      expect(url,
          'https://abc.supabase.co/storage/v1/object/public/images/avatars/u1/1.png');
    });

    test('помилка сервера перетворюється на FileStorageException', () async {
      final client = MockClient(
          (_) async => http.Response('{"message":"new row violates RLS"}', 403));
      final repo = SupabaseStorageRepository(
        projectUrl: 'https://abc.supabase.co',
        anonKey: 'k',
        client: client,
      );
      expect(
        () => repo.uploadImage(
          path: 'a/b.png',
          bytes: Uint8List.fromList([1]),
          contentType: 'image/png',
        ),
        throwsA(isA<FileStorageException>()),
      );
    });
  });

  group('MediaNotifier', () {
    late _FakeStorage storage;
    late MediaNotifier notifier;

    setUp(() {
      storage = _FakeStorage();
      notifier = MediaNotifier(
        repository: storage,
        clock: () => DateTime.fromMillisecondsSinceEpoch(1700),
      );
    });

    tearDown(() => notifier.dispose());

    test('формує шлях за типом файлу й повертає посилання', () async {
      final result = await notifier.uploadEquipmentPhoto(
        equipmentId: 'eq1',
        bytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'Photo.JPG',
      );
      expect(result.ok, isTrue);
      expect(storage.lastPath, 'equipment/eq1/1700.jpg');
      expect(storage.lastType, 'image/jpeg');
      expect(result.url, 'https://cdn.test/equipment/eq1/1700.jpg');
      expect(notifier.isUploading, isFalse);
    });

    test('відхиляє невідомий тип, порожній і завеликий файл', () async {
      final bad = await notifier.uploadAvatar(
          uid: 'u1', bytes: Uint8List.fromList([1]), fileName: 'doc.pdf');
      expect(bad.ok, isFalse);
      final empty = await notifier.uploadAvatar(
          uid: 'u1', bytes: Uint8List(0), fileName: 'a.png');
      expect(empty.ok, isFalse);
      final big = await notifier.uploadAvatar(
          uid: 'u1',
          bytes: Uint8List(MediaNotifier.maxBytes + 1),
          fileName: 'a.png');
      expect(big.ok, isFalse);
      expect(storage.lastPath, isNull);
    });

    test('без налаштованого сховища повертає зрозумілу помилку', () async {
      final unconfigured = MediaNotifier(
          repository: const UnconfiguredFileStorageRepository());
      final result = await unconfigured.uploadAvatar(
          uid: 'u1', bytes: Uint8List.fromList([1]), fileName: 'a.png');
      expect(result.ok, isFalse);
      expect(result.error, contains('SUPABASE_URL'));
      unconfigured.dispose();
    });
  });
}
