import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/equipment_thumb.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/booking.dart';

const double _kEquipmentCol = 260;
const double _kIdCol = 110;
const double _kStatusCol = 150;

/// Заголовок таблиці (лише широкий макет).
class BookingHeaderRow extends StatelessWidget {
  const BookingHeaderRow({super.key});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.textMuted);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: const Row(
        children: [
          SizedBox(width: _kEquipmentCol, child: Text('EQUIPMENT NAME', style: style)),
          SizedBox(width: _kIdCol, child: Text('BOOKING ID', style: style)),
          Expanded(child: Text('DATE & TIME RANGE', style: style)),
          SizedBox(width: _kStatusCol, child: Text('STATUS', style: style)),
          Text('ACTIONS', style: style),
        ],
      ),
    );
  }
}

/// Рядок бронювання: таблична версія (wide) або картка (вузький екран).
class BookingRow extends StatelessWidget {
  const BookingRow({
    super.key,
    required this.booking,
    required this.wide,
    required this.onOpen,
    required this.onEdit,
    required this.onCancel,
  });

  final Booking booking;
  final bool wide;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final canModify = booking.canModify(DateTime.now());
    final actions = _Actions(
      booking: booking,
      canModify: canModify,
      onOpen: onOpen,
      onEdit: onEdit,
      onCancel: onCancel,
    );
    final name = Row(
      children: [
        EquipmentThumb(category: booking.category),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(booking.equipmentTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              Text(booking.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ],
          ),
        ),
      ],
    );
    final when = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(booking.dateLabel, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        Text('${booking.timeLabel} (${_hours(booking.duration)})',
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ],
    );

    return InkWell(
      onTap: onOpen,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(width: _kEquipmentCol, child: name),
                  SizedBox(
                    width: _kIdCol,
                    child: Text(booking.id,
                        style: const TextStyle(fontSize: 12, fontFamily: 'monospace')),
                  ),
                  Expanded(child: when),
                  SizedBox(
                    width: _kStatusCol,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: StatusBadge.booking(booking.status),
                    ),
                  ),
                  actions,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  name,
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: when),
                      StatusBadge.booking(booking.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(booking.id,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMuted, fontFamily: 'monospace')),
                  const SizedBox(height: 12),
                  actions,
                ],
              ),
      ),
    );
  }

  static String _hours(Duration d) {
    final h = d.inMinutes / 60;
    final text = h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);
    return '$text ${h == 1 ? 'Hour' : 'Hours'}';
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.booking,
    required this.canModify,
    required this.onOpen,
    required this.onEdit,
    required this.onCancel,
  });

  final Booking booking;
  final bool canModify;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    if (!booking.isActive) {
      return OutlinedButton(
        onPressed: onOpen,
        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
        child: const Text('View Details'),
      );
    }
    final tip = canModify
        ? null
        : 'Змінити чи скасувати можна не пізніше ніж за '
            '${Booking.modifyWindow.inHours} год до початку';
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Tooltip(
          message: tip ?? 'Edit Time',
          child: OutlinedButton.icon(
            onPressed: canModify ? onEdit : null,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 36)),
            icon: const Icon(Icons.edit_outlined, size: 14),
            label: const Text('Edit Time'),
          ),
        ),
        Tooltip(
          message: tip ?? 'Cancel',
          child: OutlinedButton.icon(
            onPressed: canModify ? onCancel : null,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 36),
              foregroundColor: AppColors.danger,
            ),
            icon: const Icon(Icons.delete_outline, size: 14),
            label: const Text('Cancel'),
          ),
        ),
      ],
    );
  }
}
