import 'package:equipshare/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes/fake_auth_repository.dart';

void main() {
  void useDesktopSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
  }

  testWidgets('порожня форма входу показує помилки валідації', (tester) async {
    useDesktopSize(tester);
    await tester.pumpWidget(EquipShareApp(authRepository: FakeAuthRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Введіть електронну пошту'), findsOneWidget);
    expect(find.text('Введіть пароль'), findsOneWidget);
  });

  testWidgets('невірні облікові дані показують повідомлення про помилку', (tester) async {
    useDesktopSize(tester);
    await tester.pumpWidget(
      EquipShareApp(authRepository: FakeAuthRepository(signInFails: true)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'user@lab-ops.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong-password');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Не вдалося увійти. Перевірте email і пароль.'), findsOneWidget);
  });

  testWidgets('успішний вхід відкриває каталог', (tester) async {
    useDesktopSize(tester);
    await tester.pumpWidget(EquipShareApp(authRepository: FakeAuthRepository()));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'user@lab-ops.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'Secret!123');
    await tester.tap(find.text('Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back to Lab Operations'), findsOneWidget);
  });
}
