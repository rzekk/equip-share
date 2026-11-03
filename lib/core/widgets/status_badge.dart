import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum BadgeKind { success, warning }

/// Кольоровий бейдж стану («Available», «In Use»).
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.kind});

  final String label;
  final BadgeKind kind;

  @override
  Widget build(BuildContext context) {
    final isSuccess = kind == BadgeKind.success;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isSuccess ? AppColors.successBg : AppColors.warningBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isSuccess ? AppColors.successFg : AppColors.warningFg,
        ),
      ),
    );
  }
}
