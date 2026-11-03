# EquipShare (Flutter Web) — лабораторна робота №4

Автентифікація через Firebase Auth, аналітика Firebase Analytics,
звіти про помилки Sentry (Firebase Crashlytics не підтримує Web), валідація форм.

## Налаштування Firebase (один раз)
1. Створіть проєкт у https://console.firebase.google.com
2. Authentication → Sign-in method → увімкніть **Email/Password**
3. Analytics: у проєкті має бути ввімкнено Google Analytics
4. У терміналі (у корені Flutter-проєкту):
   ```bash
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure        # оберіть проєкт і платформу Web → перезапише lib/firebase_options.dart
   flutter pub add firebase_core firebase_auth firebase_analytics sentry_flutter
   ```
5. Sentry: створіть проєкт Flutter на https://sentry.io й скопіюйте DSN.

## Запуск
```bash
flutter pub get
flutter run -d chrome --dart-define=SENTRY_DSN=https://<key>@<org>.ingest.sentry.io/<id>
flutter test
```
Без `SENTRY_DSN` застосунок працює, але звіти не надсилаються.

## Перевірка інтеграцій (для скриншотів у звіті)
- **Auth:** зареєструйтесь у застосунку → Firebase Console → Authentication → Users.
- **Analytics:** користуйтесь застосунком (вхід, перемикання розділів, «Book Now») →
  Console → Analytics → DebugView / Events (дані з'являються із затримкою).
- **Sentry:** Профіль → блок «Developer tools» (лише debug) → «Send handled test error» → sentry.io → Issues.
