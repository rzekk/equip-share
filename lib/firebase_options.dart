// ЗАГЛУШКА. Цей файл потрібно ЗГЕНЕРУВАТИ командою `flutterfire configure`
// у корені проєкту (вона перезапише його справжніми налаштуваннями вашого
// Firebase-проєкту). Значення нижче лише дозволяють проєкту компілюватися.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => web;

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'YOUR_API_KEY',
    appId: 'YOUR_APP_ID',
    messagingSenderId: 'YOUR_SENDER_ID',
    projectId: 'YOUR_PROJECT_ID',
    authDomain: 'YOUR_PROJECT_ID.firebaseapp.com',
    storageBucket: 'YOUR_PROJECT_ID.appspot.com',
    measurementId: 'G-XXXXXXXXXX',
  );
}
