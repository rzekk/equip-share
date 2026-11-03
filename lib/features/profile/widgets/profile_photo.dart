import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/user_avatar.dart';

/// Блок фото профілю: аватар із значком камери, кнопки «Change Photo» та «Remove».
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({
    super.key,
    required this.initials,
    this.imageUrl,
    this.busy = false,
    required this.onChange,
    required this.onRemove,
  });

  final String initials;
  final String? imageUrl;
  final bool busy;
  final VoidCallback onChange;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            UserAvatar(initials: initials, imageUrl: imageUrl, radius: 30),
            Positioned(
              right: -2,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(Icons.photo_camera, size: 11, color: Colors.white),
              ),
            ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: busy ? null : onChange,
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
                    child: const Text('Change Photo'),
                  ),
                  TextButton(
                    onPressed: busy || imageUrl == null ? null : onRemove,
                    style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                    child: const Text('Remove'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Choose a preset or paste an HTTPS image link.',
                style: TextStyle(fontSize: 11, color: AppColors.textHint),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
