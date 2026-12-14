import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/page_header.dart';
import '../../data/models/booking.dart';
import '../../state/bookings_notifier.dart';
import '../../state/safe_notifier.dart';
import 'booking_details_screen.dart';
import 'widgets/booking_actions.dart';
import 'widgets/booking_row.dart';

enum _BookingTab { active, history, cancelled }

/// «My Bookings»: три вкладки (активні / історія / скасовані) над одним списком
/// бронювань із BookingsNotifier. Рядки будуються лінивим ListView.separated.
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key});

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  // Ефемерний стан: вибрана вкладка потрібна лише цьому віджету.
  _BookingTab _tab = _BookingTab.active;

  List<Booking> _listFor(BookingsNotifier n) => switch (_tab) {
        _BookingTab.active => n.active,
        _BookingTab.history => n.history,
        _BookingTab.cancelled => n.cancelled,
      };

  String get _emptyText => switch (_tab) {
        _BookingTab.active => 'У вас немає активних бронювань.',
        _BookingTab.history => 'Історія бронювань порожня.',
        _BookingTab.cancelled => 'Скасованих бронювань немає.',
      };

  void _open(Booking b) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/booking'),
        builder: (_) => BookingDetailsScreen(bookingId: b.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bookings = context.watch<BookingsNotifier>();
    final isWide = MediaQuery.of(context).size.width >= 760;

    Widget content;
    if (bookings.status == LoadStatus.loading || bookings.status == LoadStatus.idle) {
      content = const LoadingView();
    } else if (bookings.status == LoadStatus.error) {
      content = ErrorView(message: bookings.error ?? 'Помилка', onRetry: bookings.load);
    } else {
      final list = _listFor(bookings);
      content = list.isEmpty
          ? EmptyView(message: _emptyText, icon: Icons.event_busy_outlined)
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) => BookingRow(
                booking: list[i],
                wide: isWide,
                onOpen: () => _open(list[i]),
                onEdit: () => BookingActions.edit(context, list[i]),
                onCancel: () => BookingActions.cancel(context, list[i]),
              ),
            );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(
            title: 'My Bookings',
            subtitle: 'Track, modify, or cancel your current shared equipment reservations.',
          ),
          const SizedBox(height: AppSpacing.normal),
          Wrap(
            spacing: AppSpacing.medium,
            children: [
              _TabButton(
                label: 'Active Bookings',
                count: bookings.activeCount,
                selected: _tab == _BookingTab.active,
                onTap: () => setState(() => _tab = _BookingTab.active),
              ),
              _TabButton(
                label: 'Past History',
                count: bookings.history.length,
                selected: _tab == _BookingTab.history,
                onTap: () => setState(() => _tab = _BookingTab.history),
              ),
              _TabButton(
                label: 'Cancelled',
                count: bookings.cancelled.length,
                selected: _tab == _BookingTab.cancelled,
                onTap: () => setState(() => _tab = _BookingTab.cancelled),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.normal),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isWide) const BookingHeaderRow(),
                content,
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.normal),
          Container(
            padding: const EdgeInsets.all(AppSpacing.normal),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 16, color: AppColors.primary),
                SizedBox(width: AppSpacing.small),
                Expanded(
                  child: Text(
                    'Reservations can be edited or cancelled up to 2 hours prior to '
                    'scheduled runtime. For urgent modifications, contact Lab Operations.',
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.textMuted;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: color)),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selected ? AppColors.primarySoft : AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$count', style: TextStyle(fontSize: 11, color: color)),
            ),
          ],
        ),
      ),
    );
  }
}
