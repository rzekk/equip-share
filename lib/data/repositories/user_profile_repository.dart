import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';

/// Контракт доступу до додаткових даних профілю користувача.
abstract interface class UserProfileRepository {
  /// Повертає профіль або null, якщо документ ще не створено.
  Future<UserProfile?> load(String uid);

  /// Зберігає (створює або оновлює) профіль.
  Future<void> save(String uid, UserProfile profile);
}

/// Реалізація на Cloud Firestore: документ `users/{uid}`.
class FirestoreUserProfileRepository implements UserProfileRepository {
  FirestoreUserProfileRepository(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid);

  @override
  Future<UserProfile?> load(String uid) async {
    final snapshot = await _doc(uid).get();
    final data = snapshot.data();
    return data == null ? null : UserProfile.fromMap(data);
  }

  @override
  Future<void> save(String uid, UserProfile profile) => _doc(uid).set(
        {...profile.toMap(), 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
}

/// Реалізація в пам'яті: для тестів і запуску без Firebase.
class InMemoryUserProfileRepository implements UserProfileRepository {
  final Map<String, UserProfile> _data = {};

  @override
  Future<UserProfile?> load(String uid) async => _data[uid];

  @override
  Future<void> save(String uid, UserProfile profile) async => _data[uid] = profile;
}
