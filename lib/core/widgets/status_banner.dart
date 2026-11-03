import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum BannerKind { error, success }

/// Повідомлення про помилку або успіх у формі (замість технічного тексту винятку).
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.message,
    this.kind = BannerKind.error,
    this.action,
  });

  final String message;
  final BannerKind kind;

  /// Додаткова дія (наприклад, «Увійти повторно»).
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final isError = kind == BannerKind.error;
    final fg = isError ? AppColors.danger : AppColors.successFg;
    final bg = isError ? const Color(0xFFFEE2E2) : AppColors.successBg;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(isError ? Icons.error_outline : Icons.check_circle_outline, size: 18, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(message, style: TextStyle(fontSize: 12, color: fg)),
                if (action != null) action!,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
