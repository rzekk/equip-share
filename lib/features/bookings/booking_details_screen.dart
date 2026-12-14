import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/equipment_thumb.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/booking.dart';
import '../../state/bookings_notifier.dart';
import 'widgets/booking_actions.dart';

/// Екран перегляду одного бронювання. Дані беруться зі стану за id, тому після
/// зміни часу чи скасування екран оновлюється автоматично.
class BookingDetailsScreen extends StatelessWidget {
  const BookingDetailsScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context) {
    final booking = context.watch<BookingsNotifier>().byId(bookingId);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(booking == null ? 'Booking' : 'Booking ${booking.id}'),
      ),
      body: booking == null
          ? const Center(child: Text('Бронювання не знайдено.'))
          : _Body(booking: booking),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final canModify = booking.canModify(DateTime.now());
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.medium),
          children: [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      EquipmentThumb(category: booking.category, size: 56),
                      const SizedBox(width: AppSpacing.normal),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(booking.equipmentTitle,
                                style: Theme.of(context).textTheme.titleMedium),
                            Text(booking.location, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      StatusBadge.booking(booking.status),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.normal),
                    child: Divider(height: 1),
                  ),
                  _Info(label: 'Booking ID', value: booking.id),
                  _Info(label: 'Date', value: booking.dateLabel),
                  _Info(label: 'Time', value: booking.timeLabel),
                  _Info(label: 'Duration', value: _duration(booking.duration)),
                  _Info(
                    label: 'Notes / purpose',
                    value: booking.notes.isEmpty ? '—' : booking.notes,
                  ),
                ],
              ),
            ),
            if (booking.isActive) ...[
              const SizedBox(height: AppSpacing.normal),
              Row(
                children: [
                  FilledButton.icon(
                    onPressed: canModify ? () => BookingActions.edit(context, booking) : null,
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit Time'),
                  ),
                  const SizedBox(width: AppSpacing.small),
                  OutlinedButton.icon(
                    onPressed: canModify
                        ? () async {
                            final navigator = Navigator.of(context);
                            final cancelled = await BookingActions.cancel(context, booking);
                            if (cancelled) navigator.pop();
                          }
                        : null,
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Cancel'),
                  ),
                ],
              ),
              if (!canModify)
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.small),
                  child: Text(
                    'До початку лишилось менше 2 годин — зміни недоступні.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  static String _duration(Duration d) {
    final h = d.inMinutes / 60;
    final text = h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1);
    return '$text ${h == 1 ? 'hour' : 'hours'}';
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}
