import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../data/models/app_user.dart';
import '../../../state/bookings_notifier.dart';
import '../../../state/equipment_notifier.dart';

/// Кнопка-дзвіночок: показує сповіщення, виведені зі стану бронювань.
class NotificationsButton extends StatelessWidget {
  const NotificationsButton({super.key});

  @override
  Widget build(BuildContext context) {
    final bookings = context.watch<BookingsNotifier>();
    final pending = bookings.pendingCount;
    final next = bookings.active.isEmpty ? null : bookings.active.first;
    final messages = <String>[
      if (pending > 0)
        'Очікують погодження бронювань: $pending',
      if (next != null)
        'Найближче бронювання: ${next.equipmentTitle} — ${next.dateLabel}, ${next.timeLabel}',
    ];
    return PopupMenuButton<int>(
      tooltip: 'Notifications',
      offset: const Offset(0, 44),
      icon: Badge(
        isLabelVisible: messages.isNotEmpty,
        smallSize: 8,
        child: const Icon(Icons.notifications_none, color: AppColors.textMuted),
      ),
      itemBuilder: (_) => [
        if (messages.isEmpty)
          const PopupMenuItem<int>(enabled: false, child: Text('Немає нових сповіщень'))
        else
          for (var i = 0; i < messages.length; i++)
            PopupMenuItem<int>(
              enabled: false,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Text(messages[i], style: const TextStyle(fontSize: 13)),
              ),
            ),
      ],
    );
  }
}

/// Блок «аватар + ім'я» у верхньому правому куті. Натискання відкриває профіль.
class UserChip extends StatelessWidget {
  const UserChip({super.key, required this.user, required this.onTap, this.showName = true});

  final AppUser user;
  final VoidCallback onTap;
  final bool showName;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Open profile',
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showName)
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(user.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    Text(user.email, style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                  ],
                ),
              if (showName) const SizedBox(width: AppSpacing.small),
              UserAvatar(initials: user.initials, imageUrl: user.photoUrl, radius: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// Верхня панель широкого макета: пошук (Catalog) або «хлібні крихти» (інші розділи),
/// сповіщення та користувач.
class ShellTopBar extends StatelessWidget {
  const ShellTopBar({
    super.key,
    required this.user,
    required this.sectionTitle,
    required this.showSearch,
    required this.onProfile,
    required this.onNewBooking,
    required this.showNewBooking,
  });

  final AppUser user;
  final String sectionTitle;
  final bool showSearch;
  final bool showNewBooking;
  final VoidCallback onProfile;
  final VoidCallback onNewBooking;

  @override
  Widget build(BuildContext context) {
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
            child: Align(
              alignment: Alignment.centerLeft,
              child: showSearch
                  ? ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: SearchField(
                        initialText: context.read<EquipmentNotifier>().query,
                        onChanged: context.read<EquipmentNotifier>().setQuery,
                      ),
                    )
                  : Text.rich(
                      TextSpan(
                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                        children: [
                          const TextSpan(text: 'EquipShare Portal  /  '),
                          TextSpan(
                            text: sectionTitle,
                            style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          const NotificationsButton(),
          const SizedBox(width: AppSpacing.small),
          UserChip(user: user, onTap: onProfile),
          if (showNewBooking) ...[
            const SizedBox(width: AppSpacing.small),
            FilledButton.icon(
              onPressed: onNewBooking,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('New Booking'),
            ),
          ],
        ],
      ),
    );
  }
}
