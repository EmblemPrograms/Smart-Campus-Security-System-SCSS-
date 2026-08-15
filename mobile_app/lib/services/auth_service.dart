import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../utils/constants.dart';

/// Abstraction over authentication so the UI/providers do not depend directly
/// on Firebase. Swap implementations via [AuthService.create].
abstract class AuthService {
  factory AuthService.create() =>
      AppConfig.useFirebase ? FirebaseAuthService() : DemoAuthService();

  AppUser? get currentUser;

  /// Returns the already-signed-in user if a persisted session exists (e.g.
  /// after an app/Activity restart), otherwise null. Does not sign anyone in.
  Future<AppUser?> restoreSession();

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> register({
    required String fullName,
    required String email,
    required String password,
    UserRole role,
    String? matricOrStaffId,
    String? phone,
  });

  /// Update the current user's editable profile fields and persist them.
  Future<AppUser> updateProfile({
    String? fullName,
    String? phone,
    String? photoUrl,
  });

  Future<void> signOut();
}

/// In-memory implementation used in demo mode. Accepts any credentials so the
/// app can be explored without a backend.
class DemoAuthService implements AuthService {
  AppUser? _current;

  @override
  AppUser? get currentUser => _current;

  @override
  Future<AppUser?> restoreSession() async => _current;

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _current = AppUser(
      uid: 'demo-${email.hashCode}',
      fullName: email.split('@').first,
      email: email,
    );
    return _current!;
  }

  @override
  Future<AppUser> register({
    required String fullName,
    required String email,
    required String password,
    UserRole role = UserRole.student,
    String? matricOrStaffId,
    String? phone,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _current = AppUser(
      uid: 'demo-${email.hashCode}',
      fullName: fullName,
      email: email,
      role: role,
      matricOrStaffId: matricOrStaffId,
      phone: phone,
    );
    return _current!;
  }

  @override
  Future<AppUser> updateProfile({
    String? fullName,
    String? phone,
    String? photoUrl,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _current = _current?.copyWith(
      fullName: fullName,
      phone: phone,
      photoUrl: photoUrl,
    );
    return _current!;
  }

  @override
  Future<void> signOut() async {
    _current = null;
  }
}

/// Real Firebase Authentication + Firestore profile implementation. Activated
/// by setting [AppConfig.useFirebase] to `true`.
class FirebaseAuthService implements AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  AppUser? _current;

  @override
  AppUser? get currentUser => _current;

  @override
  Future<AppUser?> restoreSession() async {
    final User? fb = _auth.currentUser;
    if (fb == null) return null;
    _current = await _loadProfile(fb);
    return _current;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final UserCredential cred = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    _current = await _loadProfile(cred.user!);
    return _current!;
  }

  @override
  Future<AppUser> register({
    required String fullName,
    required String email,
    required String password,
    UserRole role = UserRole.student,
    String? matricOrStaffId,
    String? phone,
  }) async {
    final UserCredential cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final AppUser user = AppUser(
      uid: cred.user!.uid,
      fullName: fullName,
      email: email.trim(),
      role: role,
      matricOrStaffId: matricOrStaffId,
      phone: phone,
    );
    await _db.collection(Collections.users).doc(user.uid).set(user.toMap());
    _current = user;
    return user;
  }

  @override
  Future<AppUser> updateProfile({
    String? fullName,
    String? phone,
    String? photoUrl,
  }) async {
    final AppUser? current = _current;
    if (current == null) {
      throw StateError('No signed-in user to update.');
    }
    final Map<String, dynamic> changes = <String, dynamic>{
      'fullName': ?fullName,
      'phone': ?phone,
      'photoUrl': ?photoUrl,
    };
    if (changes.isNotEmpty) {
      await _db
          .collection(Collections.users)
          .doc(current.uid)
          .set(changes, SetOptions(merge: true));
    }
    _current = current.copyWith(
      fullName: fullName,
      phone: phone,
      photoUrl: photoUrl,
    );
    return _current!;
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    _current = null;
  }

  Future<AppUser> _loadProfile(User fbUser) async {
    final DocumentSnapshot<Map<String, dynamic>> doc =
        await _db.collection(Collections.users).doc(fbUser.uid).get();
    if (doc.exists && doc.data() != null) {
      return AppUser.fromMap(doc.data()!);
    }
    return AppUser(
      uid: fbUser.uid,
      fullName: fbUser.displayName ?? fbUser.email?.split('@').first ?? 'User',
      email: fbUser.email ?? '',
    );
  }
}
