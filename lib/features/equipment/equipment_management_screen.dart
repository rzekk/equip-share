import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/equipment_csv.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/app_dropdown.dart';
import '../../core/widgets/equipment_thumb.dart';
import '../../core/widgets/page_header.dart';
import '../../core/widgets/search_field.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/mock_data.dart';
import '../../data/models/equipment.dart';
import '../../state/equipment_notifier.dart';
import '../../state/profile_notifier.dart';
import '../../state/safe_notifier.dart';
import 'equipment_detail_screen.dart';
import 'equipment_form_screen.dart';
import 'widgets/delete_equipment_dialog.dart';

enum _SortMode {
  newest('Newest first'),
  nameAsc('Name A–Z');

  const _SortMode(this.label);
  final String label;
}

/// «Equipment Management» (лише для адміністраторів, ФВ-43): статистика інвентарю,
/// перелік обладнання з пошуком, фільтрами й сортуванням та CRUD-діями.
class EquipmentManagementScreen extends StatefulWidget {
  const EquipmentManagementScreen({super.key});

  @override
  State<EquipmentManagementScreen> createState() => _EquipmentManagementScreenState();
}

class _EquipmentManagementScreenState extends State<EquipmentManagementScreen> {
  // Ефемерний стан: пошук і фільтри діють лише на цьому екрані.
  String _query = '';
  EquipmentStatus? _status;
  String _category = MockData.allCategories;
  _SortMode _sort = _SortMode.newest;

  List<Equipment> _filter(List<Equipment> all) {
    final q = _query.trim().toLowerCase();
    final result = all.where((e) {
      final byStatus = _status == null || e.status == _status;
      final byCategory = _category == MockData.allCategories || e.category == _category;
      final byQuery = q.isEmpty ||
          e.title.toLowerCase().contains(q) ||
          e.inventoryNumber.toLowerCase().contains(q) ||
          e.location.toLowerCase().contains(q);
      return byStatus && byCategory && byQuery;
    }).toList();
    if (_sort == _SortMode.nameAsc) {
      result.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else {
      // Запис, який ще не підтвердив сервер (createdAt == null), вважаємо найновішим.
      final now = DateTime.now();
      result.sort((a, b) => (b.createdAt ?? now).compareTo(a.createdAt ?? now));
    }
    return result;
  }

  void _view(Equipment e) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/equipment'),
        builder: (_) => EquipmentDetailScreen(equipmentId: e.id),
      ),
    );
  }

  Future<void> _export(List<Equipment> items) async {
    final messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: equipmentToCsv(items)));
    messenger.showSnackBar(
      SnackBar(content: Text('CSV з ${items.length} записами скопійовано в буфер обміну.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileNotifier>();
    if (!profile.loaded) return const LoadingView();
    if (!profile.isAdmin) {
      return const EmptyView(
        icon: Icons.lock_outline,
        message: 'Розділ «Equipment Management» доступний лише адміністраторам.',
      );
    }

    final equipment = context.watch<EquipmentNotifier>();
    final isWide = MediaQuery.of(context).size.width >= 760;

    Widget list;
    if (equipment.status == LoadStatus.loading || equipment.status == LoadStatus.idle) {
      list = const LoadingView();
    } else if (equipment.status == LoadStatus.error) {
      list = ErrorView(message: equipment.error ?? 'Помилка', onRetry: equipment.load);
    } else {
      final items = _filter(equipment.items);
      list = items.isEmpty
          ? const EmptyView(message: 'Нічого не знайдено. Додайте обладнання кнопкою «Add Equipment».')
          : ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) => _EquipmentRow(
                item: items[i],
                wide: isWide,
                onView: () => _view(items[i]),
                onEdit: () => EquipmentFormScreen.open(context, existing: items[i]),
                onDelete: () => confirmDeleteEquipment(context, items[i]),
              ),
            );
    }

    final shown = equipment.status == LoadStatus.ready ? _filter(equipment.items) : <Equipment>[];
    final categoriesCount = equipment.items.map((e) => e.category).toSet().length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            title: 'Equipment Management',
            subtitle: 'Add, edit, or remove shared equipment available for reservation.',
            trailing: Wrap(
              spacing: AppSpacing.small,
              runSpacing: AppSpacing.small,
              children: [
                OutlinedButton.icon(
                  onPressed: shown.isEmpty ? null : () => _export(shown),
                  icon: const Icon(Icons.file_download_outlined, size: 18),
                  label: const Text('Export inventory'),
                ),
                FilledButton.icon(
                  onPressed: () => EquipmentFormScreen.open(context),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Equipment'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.normal),
          Wrap(
            spacing: AppSpacing.normal,
            runSpacing: AppSpacing.normal,
            children: [
              _StatCard(label: 'Total equipment', value: '${equipment.items.length}'),
              _StatCard(label: 'Available', value: '${equipment.countWhere(EquipmentStatus.available)}'),
              _StatCard(label: 'In Use', value: '${equipment.countWhere(EquipmentStatus.inUse)}'),
              _StatCard(label: 'Categories', value: '$categoriesCount'),
            ],
          ),
          const SizedBox(height: AppSpacing.normal),
          Wrap(
            spacing: AppSpacing.normal,
            runSpacing: AppSpacing.small,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 300,
                child: SearchField(
                  hint: 'Search by name, ID or location...',
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              SizedBox(
                width: 190,
                child: AppDropdown<String>(
                  value: _category,
                  items: MockData.categories,
                  labelOf: (c) => c == MockData.allCategories ? 'All categories' : c,
                  onChanged: (v) => setState(() => _category = v),
                ),
              ),
              SizedBox(
                width: 170,
                child: AppDropdown<EquipmentStatus?>(
                  value: _status,
                  items: const [null, ...EquipmentStatus.values],
                  labelOf: (s) => s == null ? 'All availability' : s.label,
                  onChanged: (v) => setState(() => _status = v),
                ),
              ),
              SizedBox(
                width: 160,
                child: AppDropdown<_SortMode>(
                  value: _sort,
                  items: _SortMode.values,
                  labelOf: (s) => s.label,
                  onChanged: (v) => setState(() => _sort = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.normal),
          AppCard(padding: EdgeInsets.zero, child: list),
          const SizedBox(height: AppSpacing.small),
          Text(
            'Showing ${shown.length} of ${equipment.items.length} items',
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 170,
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.normal),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

class _EquipmentRow extends StatelessWidget {
  const _EquipmentRow({
    required this.item,
    required this.wide,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final Equipment item;
  final bool wide;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final title = Row(
      children: [
        EquipmentThumb(category: item.category, photoUrl: item.photoUrl),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              Text('${item.inventoryNumber} · ${item.category}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
            ],
          ),
        ),
      ],
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(tooltip: 'View', onPressed: onView, icon: const Icon(Icons.visibility_outlined, size: 18)),
        IconButton(tooltip: 'Edit', onPressed: onEdit, icon: const Icon(Icons.edit_outlined, size: 18)),
        IconButton(
          tooltip: 'Delete',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
        ),
      ],
    );

    return InkWell(
      onTap: onView,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: wide
            ? Row(
                children: [
                  Expanded(flex: 4, child: title),
                  Expanded(
                    flex: 3,
                    child: Text(item.location,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  ),
                  SizedBox(
                    width: 130,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: StatusBadge.equipment(item.status, showDot: true),
                    ),
                  ),
                  actions,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  title,
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      StatusBadge.equipment(item.status, showDot: true),
                      const Spacer(),
                      actions,
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
