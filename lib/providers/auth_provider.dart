import 'package:flutter/foundation.dart';

import '../core/firebase_bootstrap.dart';
import '../data/models/user.dart';
import '../data/repositories/auth_repository.dart';
import '../services/google_auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repo, [GoogleAuthService? googleAuth])
      : _googleAuth = googleAuth ?? GoogleAuthService();

  final AuthRepository _repo;
  final GoogleAuthService _googleAuth;
  AppUser? _user;
  bool _loading = true;

  AppUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _loading;
  bool get isGoogleSignInAvailable =>
      FirebaseBootstrap.isReady && _googleAuth.isAvailable;

  Future<void> init() async {
    _loading = true;
    notifyListeners();
    _user = await _repo.restoreSession();
    _loading = false;
    notifyListeners();
  }

  Future<String?> login(String login, String password) async {
    try {
      final u = await _repo.login(login, password);
      if (u == null) return 'Неверный логин или пароль';
      _user = u;
      await _repo.saveSession(u);
      notifyListeners();
      return null;
    } catch (e) {
      return 'Ошибка входа: $e';
    }
  }

  Future<String?> loginWithPin(String pin) async {
    try {
      final u = await _repo.loginWithPin(pin);
      if (u == null) return 'Неверный PIN';
      _user = u;
      await _repo.saveSession(u);
      notifyListeners();
      return null;
    } catch (e) {
      return 'Ошибка входа: $e';
    }
  }

  Future<String?> signInWithGoogle() async {
    if (!isGoogleSignInAvailable) {
      return 'Google не настроен.\n'
          '1. Создайте проект Firebase\n'
          '2. Включите Google Sign-In\n'
          '3. flutterfire configure';
    }
    try {
      final google = await _googleAuth.signIn();
      if (google == null) return 'Вход отменён';

      final u = await _repo.loginOrRegisterGoogle(
        googleId: google.googleId,
        email: google.email,
        name: google.name,
      );
      _user = u;
      await _repo.saveSession(u);
      notifyListeners();
      return null;
    } catch (e) {
      return 'Ошибка Google: $e';
    }
  }

  Future<void> logout() async {
    if (_user?.isGoogleAccount == true) {
      await _googleAuth.signOut();
    }
    await _repo.logout();
    _user = null;
    notifyListeners();
  }
}
