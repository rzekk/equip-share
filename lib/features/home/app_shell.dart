import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/widgets/brand_logo.dart';
import '../../data/models/app_user.dart';
import '../../state/auth_notifier.dart';
import '../bookings/bookings_screen.dart';
import '../equipment/equipment_management_screen.dart';
import '../profile/profile_screen.dart';
import '../reports/reports_screen.dart';
import 'catalog_screen.dart';
import 'widgets/app_sidebar.dart';
import 'widgets/shell_top_bar.dart';

/// Каркас застосунку після входу: бічна панель + верхня панель + поточний розділ.
/// На вузьких екранах бічна панель стає висувним меню (Drawer).
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.user});

  final AppUser user;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const List<String> _sectionNames = [
    'catalog',
    'my_bookings',
    'equipment_management',
    'reports',
    'profile',
  ];

  static const List<String> _sectionTitles = [
    'Catalog',
    'My Bookings',
    'Equipment Management',
    'Reports',
    'Profile',
  ];

  int _index = 0;

  @override
  void initState() {
    super.initState();
    // Розділи — не маршрути Navigator, тому screen_view логуються вручну.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.of(context).analytics.logScreen(_sectionNames[_index]);
    });
  }

  void _select(int i) {
    if (i == _index) return;
    setState(() => _index = i);
    AppScope.of(context).analytics.logScreen(_sectionNames[i]);
  }

  void _openProfile() => _select(AppSidebar.profileIndex);

  Future<void> _logout() => context.read<AuthNotifier>().signOut();

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= kWideBreakpoint;
    final body = IndexedStack(
      index: _index,
      children: [
        const CatalogScreen(),
        const BookingsScreen(),
        const EquipmentManagementScreen(),
        const ReportsScreen(),
        ProfileScreen(user: widget.user),
      ],
    );

    if (isWide) {
      return Scaffold(
        body: Row(
          children: [
            AppSidebar(
              user: widget.user,
              selectedIndex: _index,
              onSelected: _select,
              onLogout: _logout,
            ),
            Expanded(
              child: Column(
                children: [
                  ShellTopBar(
                    user: widget.user,
                    sectionTitle: _sectionTitles[_index],
                    showSearch: _index == 0,
                    showNewBooking: _index == 1,
                    onProfile: _openProfile,
                    onNewBooking: () => _select(0),
                  ),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const BrandLogo(),
        actions: [
          const NotificationsButton(),
          UserChip(user: widget.user, showName: false, onTap: _openProfile),
          const SizedBox(width: AppSpacing.small),
        ],
      ),
      drawer: Drawer(
        child: AppSidebar(
          user: widget.user,
          selectedIndex: _index,
          onSelected: (i) {
            Navigator.of(context).pop(); // закрити Drawer
            _select(i);
          },
          onLogout: _logout,
        ),
      ),
      body: body,
    );
  }
}
