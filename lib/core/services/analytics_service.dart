import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/widgets.dart';

/// Контракт аналітики. У тестах використовується [NoopAnalyticsService].
abstract class AnalyticsService {
  /// Спостерігачі для Navigator (автоматичні screen_view для маршрутів).
  List<NavigatorObserver> get observers;

  Future<void> logLogin();
  Future<void> logSignUp();
  Future<void> logScreen(String name);
  Future<void> logEvent(String name, [Map<String, Object>? parameters]);
}

/// Реалізація на Firebase Analytics (Web, Android, iOS).
class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService([FirebaseAnalytics? analytics])
      : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  @override
  List<NavigatorObserver> get observers =>
      [FirebaseAnalyticsObserver(analytics: _analytics)];

  @override
  Future<void> logLogin() => _analytics.logLogin(loginMethod: 'email');

  @override
  Future<void> logSignUp() => _analytics.logSignUp(signUpMethod: 'email');

  @override
  Future<void> logScreen(String name) =>
      _analytics.logScreenView(screenName: name);

  @override
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) =>
      _analytics.logEvent(name: name, parameters: parameters);
}

/// Порожня реалізація (тести, запуск без Firebase).
class NoopAnalyticsService implements AnalyticsService {
  const NoopAnalyticsService();

  @override
  List<NavigatorObserver> get observers => const [];

  @override
  Future<void> logLogin() async {}

  @override
  Future<void> logSignUp() async {}

  @override
  Future<void> logScreen(String name) async {}

  @override
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) async {}
}
