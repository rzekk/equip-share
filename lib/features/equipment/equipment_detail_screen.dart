import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/equipment_thumb.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/equipment.dart';
import '../../state/bookings_notifier.dart';
import '../../state/equipment_notifier.dart';
import '../../state/profile_notifier.dart';
import '../bookings/widgets/booking_dialog.dart';
import 'equipment_form_screen.dart';
import 'widgets/delete_equipment_dialog.dart';

/// Екран перегляду обладнання: характеристики, найближчі бронювання,
/// кнопки «Book Now», «Edit», «Delete».
class EquipmentDetailScreen extends StatelessWidget {
  const EquipmentDetailScreen({super.key, required this.equipmentId});

  final String equipmentId;

  @override
  Widget build(BuildContext context) {
    final equipment = context.watch<EquipmentNotifier>();
    final item = equipment.byId(equipmentId);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(item?.title ?? 'Equipment'),
        actions: [
          // Змінювати й видаляти обладнання можуть лише адміністратори (правила Firestore).
          if (item != null && context.watch<ProfileNotifier>().isAdmin) ...[
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => EquipmentFormScreen.open(context, existing: item),
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              onPressed: () async {
                final navigator = Navigator.of(context);
                final deleted = await confirmDeleteEquipment(context, item);
                if (deleted) navigator.pop();
              },
            ),
          ],
        ],
      ),
      body: item == null
          ? const Center(child: Text('Обладнання не знайдено (можливо, видалено).'))
          : _Body(item: item),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.item});

  final Equipment item;

  @override
  Widget build(BuildContext context) {
    final upcoming = context.watch<BookingsNotifier>().upcomingFor(item.id);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.medium),
          children: [
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 180,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFE0E7FF), Color(0xFFF1F5F9)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: (item.photoUrl != null && item.photoUrl!.isNotEmpty)
                        ? Image.network(
                            item.photoUrl!,
                            width: double.infinity,
                            height: 180,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                Icon(categoryIcon(item.category), size: 72, color: AppColors.textHint),
                          )
                        : Icon(categoryIcon(item.category), size: 72, color: AppColors.textHint),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.medium),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(item.title, style: Theme.of(context).textTheme.headlineSmall),
                            ),
                            StatusBadge.equipment(item.status, showDot: true),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.small),
                        Text(
                          item.description.isEmpty ? 'Опис відсутній.' : item.description,
                          style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: AppSpacing.normal),
                          child: Divider(height: 1),
                        ),
                        Wrap(
                          spacing: AppSpacing.large,
                          runSpacing: AppSpacing.normal,
                          children: [
                            _Fact(label: 'Inventory number', value: item.inventoryNumber),
                            _Fact(label: 'Category', value: item.category),
                            _Fact(label: 'Location', value: item.location),
                            _Fact(label: 'Standard hold', value: item.maxHoldLabel),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.medium),
                        FilledButton.icon(
                          onPressed: item.isAvailable
                              ? () => BookingDialog.showForEquipment(context, item)
                              : null,
                          icon: const Icon(Icons.event_available_outlined, size: 18),
                          label: Text(item.isAvailable ? 'Book Now' : 'Currently unavailable'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.normal),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your upcoming reservations', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.small),
                  if (upcoming.isEmpty)
                    const Text('У вас немає бронювань цього обладнання.',
                        style: TextStyle(fontSize: 12, color: AppColors.textMuted))
                  else
                    for (final b in upcoming)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text('${b.dateLabel} · ${b.timeLabel}'),
                        subtitle: Text(b.id),
                        trailing: StatusBadge.booking(b.status),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      ],
    );
  }
}
