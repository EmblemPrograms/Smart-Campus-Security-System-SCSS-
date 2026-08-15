import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Holds the current authentication state and exposes sign-in/register/out.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? service})
      : _service = service ?? AuthService.create() {
    _restore();
  }

  final AuthService _service;

  AuthStatus _status = AuthStatus.unknown;
  AppUser? _user;
  bool _busy = false;
  String? _error;

  /// Restore a persisted session on startup so an app/Activity restart (e.g.
  /// after opening the camera) does not force the user to log in again.
  Future<void> _restore() async {
    try {
      final AppUser? user = await _service.restoreSession();
      _user = user;
      _status =
          user != null ? AuthStatus.authenticated : AuthStatus.unauthenticated;
    } catch (_) {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  AuthStatus get status => _status;
  AppUser? get user => _user;
  bool get isBusy => _busy;
  String? get error => _error;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  Future<bool> signIn(String email, String password) async {
    return _run(() => _service.signIn(email: email, password: password));
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    UserRole role = UserRole.student,
    String? matricOrStaffId,
    String? phone,
  }) async {
    return _run(() => _service.register(
          fullName: fullName,
          email: email,
          password: password,
          role: role,
          matricOrStaffId: matricOrStaffId,
          phone: phone,
        ));
  }

  /// Update editable profile fields (name, phone, photo). Returns true on
  /// success. Does not change auth status.
  Future<bool> updateProfile({
    String? fullName,
    String? phone,
    String? photoUrl,
  }) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _user = await _service.updateProfile(
        fullName: fullName,
        phone: phone,
        photoUrl: photoUrl,
      );
      return true;
    } catch (e) {
      _error = 'Could not update profile. Please try again.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _service.signOut();
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<bool> _run(Future<AppUser> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _user = await action();
      _status = AuthStatus.authenticated;
      return true;
    } catch (e) {
      _error = _humanize(e);
      _status = AuthStatus.unauthenticated;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  String _humanize(Object e) {
    final String msg = e.toString();
    if (msg.contains('wrong-password') || msg.contains('invalid-credential')) {
      return 'Incorrect email or password.';
    }
    if (msg.contains('user-not-found')) return 'No account found for that email.';
    if (msg.contains('email-already-in-use')) {
      return 'An account with that email already exists.';
    }
    if (msg.contains('network')) return 'Network error. Check your connection.';
    return 'Something went wrong. Please try again.';
  }
}
