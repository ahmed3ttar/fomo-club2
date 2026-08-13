import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_user.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(ref.watch(firestoreProvider));
});

final userProfileProvider = StreamProvider.autoDispose
    .family<AppUserProfile?, String>((ref, uid) {
      return ref.watch(userRepositoryProvider).watchProfile(uid);
    });

final allUsersProvider = StreamProvider<List<AppUserProfile>>((ref) {
  return ref.watch(userRepositoryProvider).watchAll();
});

class UserRepository {
  UserRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  Stream<AppUserProfile?> watchProfile(String uid) {
    return _users.doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      return AppUserProfile.fromFirestore(snapshot);
    });
  }

  Stream<List<AppUserProfile>> watchAll() {
    return _users.snapshots().map((snapshot) {
      final users = snapshot.docs
          .map(AppUserProfile.fromFirestore)
          .toList(growable: false);
      return [...users]..sort(
        (a, b) =>
            a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
      );
    });
  }

  Future<void> ensureProfile(User user) async {
    final profileRef = _users.doc(user.uid);
    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(profileRef);
      if (snapshot.exists) return;

      final email = (user.email ?? '').trim();
      final suggestedName = (user.displayName ?? '').trim().isNotEmpty
          ? user.displayName!.trim()
          : _nameFromEmail(email);

      transaction.set(profileRef, {
        'uid': user.uid,
        'email': email,
        'display_name': suggestedName,
        'role': AppRole.employee.wireName,
        'active': false,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> updateRole(String uid, AppRole role) {
    return _users.doc(uid).update({
      'role': role.wireName,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateActive(String uid, bool isActive) {
    return _users.doc(uid).update({
      'active': isActive,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  static String _nameFromEmail(String email) {
    if (email.isEmpty) return 'FOMO Member';
    final value = email.split('@').first.replaceAll(RegExp(r'[._-]+'), ' ');
    return value
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }
}
