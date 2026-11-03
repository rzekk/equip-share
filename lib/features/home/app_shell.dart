import 'package:flutter/material.dart';

import '../../core/app_scope.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/widgets/brand_logo.dart';
import '../../data/models/app_user.dart';
import '../profile/profile_screen.dart';
import 'catalog_screen.dart';
import 'widgets/app_sidebar.dart';
import 'widgets/placeholder_screen.dart';

/// Каркас застосунку після входу: бічна панель + поточний розділ.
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

  Future<void> _logout() async {
    final scope = AppScope.of(context);
    scope.analytics.logEvent('logout');
    // Після виходу AuthGate автоматично показує екран входу.
    await scope.authRepository.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= kWideBreakpoint;
    final pages = <Widget>[
      CatalogScreen(user: widget.user),
      const PlaceholderScreen(title: 'My Bookings'),
      const PlaceholderScreen(title: 'Equipment Management'),
      const PlaceholderScreen(title: 'Reports'),
      ProfileScreen(user: widget.user),
    ];
    final body = IndexedStack(index: _index, children: pages);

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
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const BrandLogo(),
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
