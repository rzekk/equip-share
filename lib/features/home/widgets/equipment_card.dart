import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/equipment_thumb.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../data/models/equipment.dart';

/// Картка одиниці обладнання в каталозі (ФВ-3). Натискання відкриває деталі,
/// кнопка «Book Now» — форму бронювання.
class EquipmentCard extends StatelessWidget {
  const EquipmentCard({
    super.key,
    required this.item,
    required this.onBook,
    required this.onOpen,
  });

  final Equipment item;
  final VoidCallback onBook;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 140,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFE0E7FF), Color(0xFFF1F5F9)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                  if (item.photoUrl != null && item.photoUrl!.isNotEmpty)
                    Image.network(
                      item.photoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Center(
                        child: Icon(categoryIcon(item.category), size: 56, color: AppColors.textHint),
                      ),
                    )
                  else
                    Center(child: Icon(categoryIcon(item.category), size: 56, color: AppColors.textHint)),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: StatusBadge.equipment(item.status),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      _Tag(text: item.category, background: AppColors.background, color: AppColors.textMuted),
                      _Tag(text: item.inventoryNumber, background: AppColors.primarySoft, color: AppColors.primary, mono: true),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1),
                  ),
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Standard Hold', style: TextStyle(fontSize: 11, color: AppColors.textMuted)),
                          Text(item.maxHoldLabel, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const Spacer(),
                      FilledButton(
                        onPressed: item.isAvailable ? onBook : null,
                        child: const Text('Book Now'),
                      ),
                    ],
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

class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.background, required this.color, this.mono = false});

  final String text;
  final Color background;
  final Color color;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(4)),
      child: Text(
        text,
        style: TextStyle(fontSize: 10, color: color, fontFamily: mono ? 'monospace' : null),
      ),
    );
  }
}
