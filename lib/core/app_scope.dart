import 'package:flutter/widgets.dart';

import '../data/repositories/auth_repository.dart';
import 'services/analytics_service.dart';

class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.authRepository,
    required this.analytics,
    required super.child,
  });

  final AuthRepository authRepository;
  final AnalyticsService analytics;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope не знайдено у дереві віджетів');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      authRepository != oldWidget.authRepository ||
      analytics != oldWidget.analytics;
}
