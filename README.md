# EquipShare (Flutter Web) — лабораторні роботи №4–7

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

## Лабораторна робота №5: локальні дані та керування станом
- **Керування станом — Provider** (`lib/state/`): `AuthNotifier` (вхід/реєстрація/сеанс),
  `ProfileNotifier` (профіль, пароль), `EquipmentNotifier` (каталог: пошук, фільтр, сортування, CRUD),
  `BookingsNotifier` (бронювання: створення, зміна часу, скасування, перевірка перетинів).
  Моделі, що залежать від користувача, підключені через `ChangeNotifierProxyProvider`.
- **Локальне сховище — SharedPreferences** (`lib/core/storage/local_storage.dart`): «Remember me» і email,
  обрані категорія й сортування каталогу, відділ і телефон профілю, обладнання та бронювання (JSON).
- **Шар даних:** `lib/data/repositories/*` (інтерфейс + локальна реалізація, легко замінити на Firestore).
- **Екрани:** Catalog (SliverGrid), My Bookings (ListView.separated), Equipment Management (CRUD),
  Reports (CustomScrollView зі слівера­ми), Profile; форми створення/редагування та екрани перегляду.

```bash
flutter pub get      # підтягне provider та shared_preferences
flutter test
```

## Лабораторна робота №6: Cloud Firestore
- **Колекції:** `equipment/{id}` (спільний каталог, поле `ownerId`), `users/{uid}` (профіль: відділ, телефон)
  та підколекція `users/{uid}/bookings/{код}` (бронювання користувача).
- **Ролі:** поле `role` (`user`/`admin`) у `users/{uid}`; адміністратора призначають у консолі Firebase.
  Каталог змінюють лише адміністратори, переглядають усі авторизовані.
- **Правила доступу:** файл `firestore.rules` (вставити в Firebase Console → Firestore → Rules → Publish).
- **Репозиторії:** `lib/data/repositories/` — інтерфейс + реалізація на Firestore (`Firestore*Repository`)
  та в пам'яті (`InMemory*Repository`, для тестів). Списки приходять потоками (`Stream`), тому
  зміни синхронізуються в реальному часі.
- **Стан:** `EquipmentNotifier`, `BookingsNotifier`, `ProfileNotifier` підписуються на потоки
  після входу (`ChangeNotifierProxyProvider`) і відписуються після виходу.
- Для запуску потрібно створити базу Firestore у консолі Firebase (Build → Firestore Database → Create database),
  виконати `flutter pub get` і опублікувати правила з `firestore.rules`.
- **Файли й медіа:** Supabase Storage (публічний bucket `images`), завантаження через REST (`http`) у
  `SupabaseStorageRepository`; `MediaNotifier` перевіряє тип (JPG/PNG/WebP) і розмір (до 2 МБ).
  Фото використовуються для обладнання (форма) та аватара профілю. Політики — `supabase_policies.sql`.
  Запуск: `flutter run -d chrome --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=...`

## Лабораторна робота №7: середовища та CI/CD
**Два середовища (Flutter Web, `--dart-define-from-file`).** Параметри лежать у `config/dev.json` та
`config/prod.json`, читає їх `lib/core/config/app_config.dart`.

| Параметр | dev | prod |
|---|---|---|
| `APP_ENV` | dev | prod |
| `APP_NAME` | EquipShare Dev | EquipShare |
| `ENABLE_LOGGING` | true | false |
| `SUPABASE_BUCKET` | images | images |

Запуск без редагування коду:
```bash
flutter run -d chrome --dart-define-from-file=config/dev.json  --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
flutter run -d chrome --dart-define-from-file=config/prod.json --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```
Відмінності видно під час запуску: у dev є стрічка «DEV» у куті екрана, заголовок вкладки «EquipShare Dev»
і логи `[EquipShare/dev]` у консолі; у prod їх немає.

**CI/CD (GitHub Actions)**, файл `.github/workflows/ci-cd.yml`:
`checkout → Flutter → pub get → analyze → test → build web (config/<env>.json) → artifact → Firebase Hosting`.
- push у `develop` → dev (preview-канал `dev`), push у `main` → prod (`live`), pull request → лише перевірка,
  ручний запуск → вибір середовища.
- Secrets репозиторію: `FIREBASE_SERVICE_ACCOUNT`, `FIREBASE_PROJECT_ID`, `SUPABASE_URL`, `SUPABASE_ANON_KEY`.
- `firebase.json` налаштовує Hosting (`build/web`, перенаправлення на `index.html`).
