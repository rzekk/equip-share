import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../data/models/equipment.dart';
import '../../../state/equipment_notifier.dart';

/// Підтвердження й видалення обладнання. Повертає true, якщо запис видалено.
Future<bool> confirmDeleteEquipment(BuildContext context, Equipment item) async {
  final notifier = context.read<EquipmentNotifier>();
  final messenger = ScaffoldMessenger.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete equipment?'),
      content: Text('«${item.title}» (${item.inventoryNumber}) буде видалено з каталогу.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  try {
    await notifier.remove(item.id);
    messenger.showSnackBar(SnackBar(content: Text('«${item.title}» видалено.')));
    return true;
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Не вдалося видалити. Спробуйте ще раз.')),
    );
    return false;
  }
}
