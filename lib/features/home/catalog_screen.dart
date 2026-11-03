import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/user_avatar.dart';
import '../../data/mock_data.dart';
import '../../data/models/app_user.dart';
import 'widgets/equipment_card.dart';

/// Головний екран — каталог обладнання (ФВ-3).
/// Пошук і фільтр за категорією працюють лише над hardcoded-списком.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  String _category = 'All';
  String _query = '';

  List<EquipmentItem> get _filtered => MockData.equipment.where((e) {
        final byCategory = _category == 'All' || e.category == _category;
        final q = _query.trim().toLowerCase();
        final byQuery = q.isEmpty ||
            e.title.toLowerCase().contains(q) ||
            e.inventoryNumber.toLowerCase().contains(q);
        return byCategory && byQuery;
      }).toList();

  void _onBook(EquipmentItem item) {
    AppScope.of(context).analytics.logEvent('book_now_clicked', {
      'equipment_id': item.inventoryNumber,
      'category': item.category,
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Форму бронювання «${item.title}» буде додано пізніше.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;
    return Column(
      children: [
        _TopBar(user: widget.user, onSearch: (v) => setState(() => _query = v)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.medium),
            children: [
              const _WelcomeBanner(),
              const SizedBox(height: AppSpacing.medium),
              Text('Equipment Catalog', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 18)),
              const SizedBox(height: AppSpacing.normal),
              Wrap(
                spacing: AppSpacing.small,
                runSpacing: AppSpacing.small,
                children: [
                  for (final c in MockData.categories)
                    ChoiceChip(
                      label: Text(c),
                      selected: _category == c,
                      showCheckmark: false,
                      selectedColor: AppColors.primary,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        color: _category == c ? Colors.white : AppColors.text,
                      ),
                      onSelected: (_) => setState(() => _category = c),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.normal),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.large),
                  child: Center(child: Text('Нічого не знайдено')),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 360,
                    mainAxisExtent: 316,
                    crossAxisSpacing: AppSpacing.normal,
                    mainAxisSpacing: AppSpacing.normal,
                  ),
                  itemBuilder: (_, i) => EquipmentCard(item: items[i], onBook: () => _onBook(items[i])),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.user, required this.onSearch});

  final AppUser user;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    final showName = MediaQuery.of(context).size.width >= 700;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: TextField(
                onChanged: onSearch,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search equipment by name or ID...',
                  hintStyle: const TextStyle(color: AppColors.textHint),
                  prefixIcon: const Icon(Icons.search, size: 18),
                  filled: true,
                  fillColor: AppColors.background,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: AppColors.primary),
                  ),
                ),
              ),
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {},
            icon: const Icon(Icons.notifications_none, color: AppColors.textMuted),
          ),
          const SizedBox(width: AppSpacing.small),
          if (showName)
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(user.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                Text(user.email, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
              ],
            ),
          const SizedBox(width: AppSpacing.small),
          UserAvatar(initials: user.initials, imageUrl: user.photoUrl, radius: 16),
        ],
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner();

  @override
  Widget build(BuildContext context) {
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
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back to Lab Operations',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white),
                ),
                SizedBox(height: AppSpacing.small),
                Text(
                  'You currently have 2 active bookings for today. All requested '
                  'localized calibration certificates are ready for download.',
                  style: TextStyle(fontSize: 12, color: Color(0xFFDBEAFE)),
                ),
              ],
            ),
          ),
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Counter(label: 'ACTIVE HOLDS', value: '02'),
              SizedBox(width: AppSpacing.normal),
              _Counter(label: 'PENDING AUTH', value: '01'),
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
