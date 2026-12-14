import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Вибране користувачем зображення: байти та назва з розширенням.
class PickedImage {
  const PickedImage(this.bytes, this.name);

  final Uint8List bytes;
  final String name;
}

/// Відкриває галерею (на вебі — діалог вибору файлу) і зменшує зображення.
/// Повертає null, якщо користувач нічого не вибрав.
Future<PickedImage?> pickImageFromGallery() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1280,
    imageQuality: 85,
  );
  if (file == null) return null;
  var name = file.name;
  // На вебі назва іноді не містить розширення — беремо його з MIME-типу.
  final mime = file.mimeType;
  if (!name.contains('.') && mime != null && mime.contains('/')) {
    name = '$name.${mime.split('/').last}';
  }
  return PickedImage(await file.readAsBytes(), name);
}
