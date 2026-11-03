import 'package:flutter/material.dart';

import 'core/app_scope.dart';
import 'core/services/analytics_service.dart';
import 'core/theme/app_theme.dart';
import 'data/models/app_user.dart';
import 'data/repositories/auth_repository.dart';
import 'features/auth/login_screen.dart';
import 'features/home/app_shell.dart';

/// Кореневий віджет застосунку.
class EquipShareApp extends StatelessWidget {
  const EquipShareApp({
    super.key,
    required this.authRepository,
    this.analytics = const NoopAnalyticsService(),
  });

  final AuthRepository authRepository;
  final AnalyticsService analytics;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      authRepository: authRepository,
      analytics: analytics,
      child: MaterialApp(
        title: 'EquipShare',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        navigatorObservers: analytics.observers,
        home: const AuthGate(),
      ),
    );
  }
}

/// Вибирає екран за станом автентифікації. Після входу, виходу чи відновлення
/// збереженого сеансу інтерфейс оновлюється автоматично.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = AppScope.of(context).authRepository;
    return StreamBuilder<AppUser?>(
      stream: repository.userChanges,
      initialData: repository.currentUser,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final user = snapshot.data;
        return user == null ? const LoginScreen() : AppShell(user: user);
      },
    );
  }
}
