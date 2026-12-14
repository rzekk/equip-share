import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/booking.dart';
import '../../../state/bookings_notifier.dart';
import 'booking_dialog.dart';

/// Спільні дії над бронюванням (використовуються у списку та на екрані деталей).
abstract final class BookingActions {
  static Future<void> edit(BuildContext context, Booking booking) =>
      BookingDialog.showEdit(context, booking);

  /// Підтвердження → скасування. Повертає true, якщо бронювання скасовано.
  static Future<bool> cancel(BuildContext context, Booking booking) async {
    final notifier = context.read<BookingsNotifier>();
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel booking?'),
        content: Text(
          'Бронювання ${booking.id} «${booking.equipmentTitle}» '
          '(${booking.dateLabel}, ${booking.timeLabel}) буде скасовано.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Cancel booking'),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
    final error = await notifier.cancel(booking.id);
    messenger.showSnackBar(
      SnackBar(content: Text(error ?? 'Бронювання ${booking.id} скасовано.')),
    );
    return error == null;
  }
}
