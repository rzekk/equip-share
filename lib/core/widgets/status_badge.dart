import 'package:flutter/material.dart';

import '../../data/models/booking.dart';
import '../../data/models/equipment.dart';
import '../theme/app_colors.dart';

enum BadgeKind { success, warning, neutral, danger }

/// Кольоровий бейдж стану («Available», «Confirmed», «Pending Approval»…).
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.kind,
    this.showDot = false,
  });

  /// Бейдж для статусу обладнання.
  factory StatusBadge.equipment(EquipmentStatus status, {bool showDot = false}) {
    return StatusBadge(
      label: status.label,
      showDot: showDot,
      kind: switch (status) {
        EquipmentStatus.available => BadgeKind.success,
        EquipmentStatus.inUse => BadgeKind.warning,
        EquipmentStatus.maintenance => BadgeKind.neutral,
      },
    );
  }

  /// Бейдж для статусу бронювання.
  factory StatusBadge.booking(BookingStatus status) {
    return StatusBadge(
      label: status.label,
      showDot: true,
      kind: switch (status) {
        BookingStatus.confirmed => BadgeKind.success,
        BookingStatus.pending => BadgeKind.warning,
        BookingStatus.completed => BadgeKind.neutral,
        BookingStatus.cancelled => BadgeKind.danger,
      },
    );
  }

  final String label;
  final BadgeKind kind;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (kind) {
      BadgeKind.success => (AppColors.successBg, AppColors.successFg),
      BadgeKind.warning => (AppColors.warningBg, AppColors.warningFg),
      BadgeKind.neutral => (const Color(0xFFE2E8F0), AppColors.textMuted),
      BadgeKind.danger => (const Color(0xFFFEE2E2), AppColors.danger),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
          ),
        ],
      ),
    );
  }
}
