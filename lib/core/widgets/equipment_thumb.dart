import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Іконка за категорією обладнання.
IconData categoryIcon(String category) => switch (category) {
      '3D Printers' => Icons.precision_manufacturing_outlined,
      'Lab Microscopes' => Icons.biotech_outlined,
      'Laptops & PCs' => Icons.laptop_mac_outlined,
      _ => Icons.speed_outlined,
    };

/// Квадратна мініатюра обладнання (градієнт + іконка категорії).
class EquipmentThumb extends StatelessWidget {
  const EquipmentThumb({super.key, required this.category, this.size = 48, this.photoUrl});

  final String category;
  final double size;

  /// Фото з хмарного сховища; якщо його немає чи воно не завантажилось — іконка категорії.
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl;
    final icon = Icon(categoryIcon(category), size: size * 0.5, color: AppColors.textHint);
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        gradient: const LinearGradient(
          colors: [Color(0xFFE0E7FF), Color(0xFFF1F5F9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: (url == null || url.isEmpty)
          ? icon
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => icon,
            ),
    );
  }
}
