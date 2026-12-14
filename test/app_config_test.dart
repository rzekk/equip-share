import 'package:equipshare/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Тести запускаються без --dart-define, тож діють значення за замовчуванням (dev).
  test('за замовчуванням активне середовище dev', () {
    expect(AppConfig.environment, AppEnvironment.dev);
    expect(AppConfig.isProd, isFalse);
    expect(AppConfig.appName, 'EquipShare Dev');
    expect(AppConfig.enableLogging, isTrue);
  });

  test('опис конфігурації містить середовище та назву', () {
    final text = AppConfig.describe();
    expect(text, contains('env=dev'));
    expect(text, contains('EquipShare Dev'));
  });
}
