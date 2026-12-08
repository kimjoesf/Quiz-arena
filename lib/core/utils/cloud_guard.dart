import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../errors/app_exception.dart';

// Runs a Firebase call and converts Firebase errors into AppException.
Future<T> cloudGuard<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on FirebaseAuthException catch (e) {
    throw AuthException(_authMessage(e.code));
  } on FirebaseException catch (e) {
    if (e.code == 'permission-denied' || e.code == 'unauthenticated') {
      throw const AppException(
        'You do not have permission to use this cloud feature.',
      );
    }
    if (e.code == 'unavailable' ||
        e.code == 'deadline-exceeded' ||
        e.code == 'network-request-failed') {
      throw const NetworkException(
        'Cannot reach the cloud. Check your connection and try again.',
      );
    }
    if (e.code == 'resource-exhausted') {
      throw const RateLimitException(
        'Too many cloud requests. Please wait and try again.',
      );
    }

    debugPrint('Unexpected Firebase exception (${e.code}): ${e.message}');
    throw const AppException(
      'The cloud service could not complete the request. Please try again.',
    );
  }
}

String _authMessage(String code) => switch (code) {
  'invalid-credential' ||
  'wrong-password' ||
  'user-not-found' ||
  'invalid-email' => 'Invalid email or password.',
  'email-already-in-use' => 'An account with this email already exists.',
  'weak-password' => 'The password is too weak.',
  'network-request-failed' =>
    'Unable to connect. Check your internet connection.',
  'too-many-requests' => 'Too many attempts. Try again later.',
  _ => 'Authentication failed. Please try again.',
};
