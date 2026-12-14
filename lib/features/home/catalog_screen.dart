import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_dropdown.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/search_field.dart';
import '../../data/mock_data.dart';
import '../../data/models/equipment.dart';
import '../../state/bookings_notifier.dart';
import '../../state/equipment_notifier.dart';
import '../../state/profile_notifier.dart';
import '../../state/safe_notifier.dart';
import '../bookings/widgets/booking_dialog.dart';
import '../equipment/equipment_detail_screen.dart';
import 'widgets/equipment_card.dart';

/// Головний екран — каталог обладнання (ФВ-3).
/// Дані та фільтри беруться з EquipmentNotifier; сітка побудована на слівері
/// (SliverGrid) усередині CustomScrollView разом із банером і фільтрами.
class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  void _book(BuildContext context, Equipment item) {
    AppScope.of(context).analytics.logEvent('book_now_clicked', {
      'equipment_id': item.inventoryNumber,
      'category': item.category,
    });
    BookingDialog.showForEquipment(context, item);
  }

  void _open(BuildContext context, Equipment item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/equipment'),
        builder: (_) => EquipmentDetailScreen(equipmentId: item.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final equipment = context.watch<EquipmentNotifier>();
    final isWide = MediaQuery.of(context).size.width >= kWideBreakpoint;

    if (equipment.status == LoadStatus.loading || equipment.status == LoadStatus.idle) {
      return const LoadingView();
    }
    if (equipment.status == LoadStatus.error) {
      return ErrorView(
        message: equipment.error ?? 'Помилка завантаження.',
        onRetry: equipment.load,
      );
    }

    final items = equipment.visible;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium, AppSpacing.medium, AppSpacing.medium, 0),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              if (!isWide) ...[
                SearchField(
                  initialText: equipment.query,
                  onChanged: equipment.setQuery,
                ),
                const SizedBox(height: AppSpacing.normal),
              ],
              const _WelcomeBanner(),
              const SizedBox(height: AppSpacing.medium),
              PageHeader(
                title: 'Equipment Catalog',
                subtitle: 'Showing ${items.length} of ${equipment.items.length} items',
              ),
              const SizedBox(height: AppSpacing.normal),
              _Filters(equipment: equipment),
              const SizedBox(height: AppSpacing.normal),
            ]),
          ),
        ),
        if (equipment.items.isEmpty)
          SliverToBoxAdapter(
            child: EmptyView(
              message: context.watch<ProfileNotifier>().isAdmin
                  ? 'Каталог порожній. Додайте обладнання в розділі Equipment '
                      'Management або завантажте демонстраційні дані.'
                  : 'Каталог порожній. Обладнання додають адміністратори.',
              action: context.watch<ProfileNotifier>().isAdmin
                  ? FilledButton(
                      onPressed: equipment.seedDemoData,
                      child: const Text('Load demo equipment'),
                    )
                  : null,
            ),
          )
        else if (items.isEmpty)
          const SliverToBoxAdapter(child: EmptyView(message: 'Нічого не знайдено'))
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.medium, 0, AppSpacing.medium, AppSpacing.medium),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 360,
                mainAxisExtent: 316,
                crossAxisSpacing: AppSpacing.normal,
                mainAxisSpacing: AppSpacing.normal,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, i) => EquipmentCard(
                  item: items[i],
                  onBook: () => _book(context, items[i]),
                  onOpen: () => _open(context, items[i]),
                ),
                childCount: items.length,
              ),
            ),
          ),
      ],
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.equipment});

  final EquipmentNotifier equipment;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.normal,
      runSpacing: AppSpacing.small,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final c in MockData.categories)
          ChoiceChip(
            label: Text(c),
            selected: equipment.category == c,
            showCheckmark: false,
            selectedColor: AppColors.primary,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(
              fontSize: 12,
              color: equipment.category == c ? Colors.white : AppColors.text,
            ),
            onSelected: (_) => equipment.setCategory(c),
          ),
        SizedBox(
          width: 180,
          child: AppDropdown<EquipmentSort>(
            value: equipment.sort,
            items: EquipmentSort.values,
            labelOf: (s) => s.label,
            onChanged: equipment.setSort,
          ),
        ),
      ],
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner();

  @override
  Widget build(BuildContext context) {
    final bookings = context.watch<BookingsNotifier>();
    final active = bookings.activeCount;
    final pending = bookings.pendingCount;
    String two(int n) => n.toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.all(AppSpacing.medium),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: AppSpacing.normal,
        spacing: AppSpacing.normal,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome back to Lab Operations',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                const SizedBox(height: AppSpacing.small),
                Text(
                  'You currently have $active active booking${active == 1 ? '' : 's'}. '
                  'All requested localized calibration certificates are ready for download.',
                  style: const TextStyle(fontSize: 12, color: Color(0xFFDBEAFE)),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Counter(label: 'ACTIVE HOLDS', value: two(active)),
              const SizedBox(width: AppSpacing.normal),
              _Counter(label: 'PENDING AUTH', value: two(pending)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      padding: const EdgeInsets.all(AppSpacing.normal),
      decoration: BoxDecoration(
        color: const Color(0xFF3B74EE),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFFDBEAFE))),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white)),
        ],
      ),
    );
  }
}
