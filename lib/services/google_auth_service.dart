import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../core/firebase_bootstrap.dart';

class GoogleAuthResult {
  const GoogleAuthResult({
    required this.googleId,
    required this.email,
    required this.name,
  });

  final String googleId;
  final String email;
  final String name;
}

class GoogleAuthService {
  GoogleSignIn get _googleSignIn => GoogleSignIn(
        scopes: ['email', 'profile'],
      );

  bool get isAvailable => FirebaseBootstrap.isReady;

  Future<GoogleAuthResult?> signIn() async {
    if (!isAvailable) {
      throw StateError('Firebase не настроен');
    }

    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      final cred = await FirebaseAuth.instance.signInWithPopup(provider);
      final user = cred.user;
      if (user == null) return null;
      return GoogleAuthResult(
        googleId: user.uid,
        email: user.email ?? '',
        name: user.displayName ?? user.email ?? 'Пользователь',
      );
    }

    final account = await _googleSignIn.signIn();
    if (account == null) return null;

    final auth = await account.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: auth.accessToken,
      idToken: auth.idToken,
    );
    final userCred =
        await FirebaseAuth.instance.signInWithCredential(credential);
    final user = userCred.user;
    if (user == null) return null;

    return GoogleAuthResult(
      googleId: user.uid,
      email: user.email ?? account.email,
      name: user.displayName ?? account.displayName ?? 'Пользователь',
    );
  }

  Future<void> signOut() async {
    if (!isAvailable) return;
    try {
      await _googleSignIn.signOut();
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }
}
