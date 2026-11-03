// ЗАГЛУШКА. Цей файл потрібно ЗГЕНЕРУВАТИ командою `flutterfire configure`
// у корені проєкту (вона перезапише його справжніми налаштуваннями вашого
// Firebase-проєкту). Значення нижче лише дозволяють проєкту компілюватися.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => web;

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyC3ObbUTYRo3uQEywuhofiFVu2M30e7svo',
    appId: '1:352081231764:web:ad294247b8e94f22129981',
    messagingSenderId: '352081231764',
    projectId: 'equipshare-aba0b',
    authDomain: 'equipshare-aba0b.firebaseapp.com',
    storageBucket: 'equipshare-aba0b.firebasestorage.app',
    measurementId: 'G-T6YJ9DCH7F',
  );
}
