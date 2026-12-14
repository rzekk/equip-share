import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/image_picking.dart';
import '../../../core/validators/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../state/media_notifier.dart';

/// Готові зображення з HTTPS-посиланнями.
const List<String> kPresetAvatars = [
  'https://api.dicebear.com/9.x/avataaars/png?seed=Felix&size=256',
  'https://api.dicebear.com/9.x/avataaars/png?seed=Aneka&size=256',
  'https://api.dicebear.com/9.x/avataaars/png?seed=Mia&size=256',
  'https://api.dicebear.com/9.x/avataaars/png?seed=Leo&size=256',
  'https://api.dicebear.com/9.x/avataaars/png?seed=Nora&size=256',
  'https://api.dicebear.com/9.x/avataaars/png?seed=Max&size=256',
];

/// Діалог вибору фото профілю: файл з пристрою (завантажується в хмарне сховище),
/// набір готових зображень або власне HTTPS-посилання. Повертає посилання або null.
class AvatarPickerDialog extends StatefulWidget {
  const AvatarPickerDialog({super.key, required this.uid, this.currentUrl});

  final String uid;
  final String? currentUrl;

  @override
  State<AvatarPickerDialog> createState() => _AvatarPickerDialogState();
}

class _AvatarPickerDialogState extends State<AvatarPickerDialog> {
  final _formKey = GlobalKey<FormState>();
  final _urlController = TextEditingController();
  String? _selected;
  String? _previewUrl;
  String? _uploadError;

  @override
  void initState() {
    super.initState();
    _selected = widget.currentUrl;
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _uploadFromDevice() async {
    final media = context.read<MediaNotifier>();
    final picked = await pickImageFromGallery();
    if (picked == null || !mounted) return;
    setState(() => _uploadError = null);
    final result = await media.uploadAvatar(
      uid: widget.uid,
      bytes: picked.bytes,
      fileName: picked.name,
    );
    if (!mounted) return;
    setState(() {
      if (result.ok) {
        _selected = result.url;
        _previewUrl = result.url;
      } else {
        _uploadError = result.error;
      }
    });
  }

  void _previewCustom() {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _previewUrl = _urlController.text.trim();
        _selected = _previewUrl;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final uploading = context.watch<MediaNotifier>().isUploading;
    return AlertDialog(
      title: const Text('Change photo'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OutlinedButton.icon(
                onPressed: uploading ? null : _uploadFromDevice,
                icon: uploading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_outlined, size: 16),
                label: const Text('Upload from device'),
              ),
              if (_uploadError != null) ...[
                const SizedBox(height: 8),
                Text(_uploadError!, style: const TextStyle(fontSize: 12, color: AppColors.danger)),
              ],
              const Divider(height: 32),
              const Text('або оберіть зображення зі списку:', style: TextStyle(fontSize: 13)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final url in kPresetAvatars)
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() {
                        _selected = url;
                        _previewUrl = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            width: 2,
                            color: _selected == url ? AppColors.primary : Colors.transparent,
                          ),
                        ),
                        child: CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColors.primaryBorder,
                          foregroundImage: NetworkImage(url),
                          onForegroundImageError: (_, __) {},
                          child: const Icon(Icons.person, color: AppColors.primary),
                        ),
                      ),
                    ),
                ],
              ),
              const Divider(height: 32),
              const Text('або вкажіть власне HTTPS-посилання:', style: TextStyle(fontSize: 13)),
              const SizedBox(height: 12),
              Form(
                key: _formKey,
                child: AppTextField(
                  label: 'Image URL',
                  hint: 'https://example.com/photo.png',
                  controller: _urlController,
                  keyboardType: TextInputType.url,
                  validator: Validators.httpsUrl,
                  onSubmitted: (_) => _previewCustom(),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: _previewCustom, child: const Text('Preview')),
              if (_previewUrl != null) ...[
                const SizedBox(height: 12),
                Center(
                  child: ClipOval(
                    child: Image.network(
                      _previewUrl!,
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox(
                        height: 96,
                        child: Center(child: Text('Не вдалося завантажити зображення')),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _selected == null ? null : () => Navigator.of(context).pop(_selected),
          child: const Text('Save photo'),
        ),
      ],
    );
  }
}
