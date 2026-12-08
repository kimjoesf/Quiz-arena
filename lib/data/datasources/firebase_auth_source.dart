import 'package:firebase_auth/firebase_auth.dart';

import '../../core/errors/app_exception.dart';
import '../../core/utils/cloud_guard.dart';

// wrapper over Firebase Authentication.
class FirebaseAuthSource {
  FirebaseAuthSource([FirebaseAuth? auth])
    : _auth = auth ?? FirebaseAuth.instance;
  final FirebaseAuth _auth;

  User? get currentUser => _auth.currentUser;

  Future<User> signIn(String email, String password) async {
    final credential = await cloudGuard(
      () => _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
    );
    return _requireUser(credential);
  }

  Future<User> register(String email, String password) async {
    final credential = await cloudGuard(
      () => _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
    );
    return _requireUser(credential);
  }

  Future<void> sendPasswordReset(String email) =>
      cloudGuard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  Future<void> deleteCurrentUser() {
    final user = _auth.currentUser;
    if (user == null) return Future.value();
    return cloudGuard(user.delete);
  }

  Future<void> signOut() => _auth.signOut();

  User _requireUser(UserCredential credential) {
    final user = credential.user;
    if (user == null) {
      throw const AuthException('Authentication failed. Please try again.');
    }
    return user;
  }

  // Future<T> cloudGuard<T>(Future<T> Function() action) async {
  //   try {
  //     return await action();
  //   } on FirebaseAuthException catch (e) {
  //     throw AuthException(_message(e.code));
  //   }
  // }

  // static String _message(String code) => switch (code) {
  //   'invalid-credential' || 'wrong-password' || 'user-not-found' || 'invalid-email' => 'Invalid email or password.',
  //   'email-already-in-use' => 'An account with this email already exists.',
  //   'weak-password' => 'The password is too weak.',
  //   'network-request-failed' => 'Unable to connect. Check your internet connection.',
  //   'too-many-requests' => 'Too many attempts. Try again later.',
  //   _ => 'Authentication failed. Please try again.',
  // };
}
