import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../data/models/player_profile.dart';
import '../../data/repositories/auth_repository.dart';

enum AuthStatus { unknown, signedOut, signedIn }

// Holds the current player and runs the sign-in / registration use cases.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel(this._repository);
  final AuthRepository _repository;

  AuthStatus status = AuthStatus.unknown;
  PlayerProfile? player;
  bool busy = false;
  String? error;

  bool get cloudAvailable => _repository.cloudAvailable;
  bool get isGuest => player?.isGuest ?? true;

  Future<void> restore() async {
    try {
      _setPlayer(await _repository.restoreSession());
    } on AppException catch (e) {
      debugPrint('Session restore failed: ${e.message}');
      _setPlayer(null);
    } on Exception catch (e) {
      debugPrint('Unexpected session restore failure: $e');
      error = 'Your saved session could not be restored.';
      _setPlayer(null);
    }
  }

  Future<bool> signIn(String email, String password) =>
      _run(() async => _setPlayer(await _repository.signIn(email, password)));

  Future<bool> register(String nickname, String email, String password) => _run(
    () async => _setPlayer(
      await _repository.register(
        nickname: nickname,
        email: email,
        password: password,
      ),
    ),
  );

  Future<bool> continueAsGuest() =>
      _run(() async => _setPlayer(await _repository.continueAsGuest()));

  Future<bool> sendPasswordReset(String email) =>
      _run(() => _repository.sendPasswordReset(email));

  Future<void> signOut() async {
    await _repository.signOut();
    _setPlayer(null);
  }

  // Replaces the cached player after a match changed XP or streak, i know it is a bit strange
  // to add it there but it is better than creating another view model to handle this task
  // just treat the auth_view_model as a session view model not just for authentication.
  void updatePlayer(PlayerProfile updated) {
    player = updated;
    notifyListeners();
  }

  void clearError() {
    error = null;
    notifyListeners();
  }

  void _setPlayer(PlayerProfile? value) {
    player = value;
    status = value == null ? AuthStatus.signedOut : AuthStatus.signedIn;
    notifyListeners();
  }

  Future<bool> _run(Future<void> Function() action) async {
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AppException catch (e) {
      error = e.message;
      return false;
    } on Exception catch (e) {
      debugPrint('Authentication action failed: $e');
      error = 'Something went wrong. Please try again.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
