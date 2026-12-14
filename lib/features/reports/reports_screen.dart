import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/mock_data.dart';
import '../../data/models/booking.dart';
import '../../data/models/equipment.dart';
import '../../state/bookings_notifier.dart';
import '../../state/equipment_notifier.dart';
import '../../state/safe_notifier.dart';

/// «Reports»: підсумки, виведені зі стану каталогу та бронювань. Екран зібрано
/// з кількох слівер-блоків у CustomScrollView (SliverGrid + SliverList).
class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final equipment = context.watch<EquipmentNotifier>();
    final bookings = context.watch<BookingsNotifier>();

    if (equipment.status != LoadStatus.ready || bookings.status != LoadStatus.ready) {
      if (equipment.status == LoadStatus.error || bookings.status == LoadStatus.error) {
        return ErrorView(
          message: 'Не вдалося завантажити дані для звітів.',
          onRetry: () {
            equipment.load();
            bookings.load();
          },
        );
      }
      return const LoadingView();
    }

    final items = equipment.items;
    final hoursBooked = bookings.all
        .where((b) => b.status != BookingStatus.cancelled)
        .fold<double>(0, (sum, b) => sum + b.duration.inMinutes / 60);
    final stats = <_Stat>[
      _Stat('Total equipment', '${items.length}', Icons.inventory_2_outlined),
      _Stat('Available now', '${equipment.countWhere(EquipmentStatus.available)}', Icons.check_circle_outline),
      _Stat('My active bookings', '${bookings.activeCount}', Icons.event_available_outlined),
      _Stat('Hours booked', hoursBooked.toStringAsFixed(1), Icons.schedule_outlined),
    ];

    final categories = MockData.formCategories;
    final recent = [...bookings.all]..sort((a, b) => b.start.compareTo(a.start));
    final recentTop = recent.take(5).toList();

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.medium),
          sliver: SliverToBoxAdapter(
            child: const PageHeader(
              title: 'Reports',
              subtitle: 'Equipment utilisation and your booking activity.',
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 280,
              mainAxisExtent: 96,
              crossAxisSpacing: AppSpacing.normal,
              mainAxisSpacing: AppSpacing.normal,
            ),
            delegate: SliverChildBuilderDelegate(
              (_, i) => _StatCard(stat: stats[i]),
              childCount: stats.length,
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium, AppSpacing.medium, AppSpacing.medium, AppSpacing.small),
          sliver: SliverToBoxAdapter(
            child: Text('Utilisation by category',
                style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
          sliver: SliverToBoxAdapter(
            child: AppCard(
              child: Column(
                children: [
                  for (final c in categories)
                    _UtilisationBar(
                      category: c,
                      total: items.where((e) => e.category == c).length,
                      inUse: items
                          .where((e) => e.category == c && e.status == EquipmentStatus.inUse)
                          .length,
                    ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium, AppSpacing.medium, AppSpacing.medium, AppSpacing.small),
          sliver: SliverToBoxAdapter(
            child: Text('Recent booking activity',
                style: Theme.of(context).textTheme.titleMedium),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium, 0, AppSpacing.medium, AppSpacing.medium),
          sliver: recentTop.isEmpty
              ? const SliverToBoxAdapter(child: EmptyView(message: 'Активності поки немає'))
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.small),
                      child: AppCard(
                        padding: const EdgeInsets.all(AppSpacing.normal),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(recentTop[i].equipmentTitle,
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                  Text('${recentTop[i].dateLabel} · ${recentTop[i].timeLabel}',
                                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                ],
                              ),
                            ),
                            StatusBadge.booking(recentTop[i].status),
                          ],
                        ),
                      ),
                    ),
                    childCount: recentTop.length,
                  ),
                ),
        ),
      ],
    );
  }
}

class _Stat {
  const _Stat(this.label, this.value, this.icon);
  final String label;
  final String value;
  final IconData icon;
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.stat});

  final _Stat stat;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.normal),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(stat.icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stat.value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                Text(stat.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UtilisationBar extends StatelessWidget {
  const _UtilisationBar({required this.category, required this.total, required this.inUse});

  final String category;
  final int total;
  final int inUse;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : inUse / total;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(category, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
              Text('$inUse / $total in use',
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppColors.background,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
