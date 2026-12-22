import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/rules/competition_rules.dart';
import '../../data/models/challenge.dart';
import '../../data/repositories/challenge_repository.dart';

/// State for the Arena challenges screen: the Received/Sent tab, the selected
/// challenge (wide layouts) and the accept, decline and send actions.
class ChallengesViewModel extends ChangeNotifier {
  ChallengesViewModel(this._repository, {this.isGuest = false});

  final ChallengeRepository _repository;
  final bool isGuest;

  StreamSubscription<List<Challenge>>? _sub;
  List<Challenge> _all = const [];
  ChallengeDirection _direction = ChallengeDirection.received;
  String? _selectedId;
  bool _isLoading = true;
  String? _errorMessage;
  bool _disposed = false;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  ChallengeDirection get direction => _direction;
  String? get selectedId => _selectedId;
  bool get isCloudBacked => _repository.isCloudBacked;
  bool get requiresSignIn => isGuest && _repository.isCloudBacked;

  /// Challenges for the tab that is currently open.
  List<Challenge> get visible =>
      _all.where((c) => c.direction == _direction).toList();

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    if (requiresSignIn) {
      _all = const [];
      _isLoading = false;
      _notify();
      return;
    }

    if (_repository.isCloudBacked) {
      await _sub?.cancel();
      final firstLoad = Completer<void>();
      _sub = _repository.watchAll().listen(
        (items) {
          _all = items;
          _errorMessage = null;
          _isLoading = false;
          _notify();
          if (!firstLoad.isCompleted) firstLoad.complete();
        },
        onError: (Object error) {
          _errorMessage = error is AppException
              ? error.message
              : 'Could not load challenges. Please try again.';
          _isLoading = false;
          _notify();
          if (!firstLoad.isCompleted) firstLoad.complete();
        },
      );
      await firstLoad.future;
      return;
    }

    try {
      _all = await _repository.fetchAll();
    } on AppException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Could not load challenges. Please try again.';
    }
    _isLoading = false;
    _notify();
  }

  Future<void> refresh() => load();

  void setDirection(ChallengeDirection direction) {
    if (direction == _direction) return;
    _direction = direction;
    _notify();
  }

  void select(String id) {
    _selectedId = id;
    _notify();
  }

  /// Accepts a received challenge.
  Future<void> accept(String id) => _respond(id, accept: true);

  /// Declines a received challenge.
  Future<void> decline(String id) => _respond(id, accept: false);

  Future<void> _respond(String id, {required bool accept}) async {
    try {
      await _repository.respond(id, accept: accept);
      if (!_repository.isCloudBacked) {
        await load();
      }
    } on AppException catch (e) {
      _errorMessage = e.message;
      _notify();
    }
  }

  /// Sends a challenge. Returns an error message to show the user, or null
  /// when it was sent. A sent challenge opens the Sent tab.
  Future<String?> sendChallenge({
    required String opponentName,
    required String category,
    required String difficulty,
    required int questionCount,
  }) async {
    if (requiresSignIn) {
      return 'Sign in with an account to challenge a friend.';
    }
    final error =
        ChallengeRules.validateNickname(opponentName) ??
        ChallengeRules.validateQuestionCount(questionCount);
    if (error != null) return error;

    try {
      await _repository.sendChallenge(
        opponentName: opponentName,
        category: category,
        difficulty: difficulty,
        questionCount: questionCount,
      );
    } on AppException catch (e) {
      return e.message;
    } on ArgumentError catch (e) {
      return e.message?.toString() ?? 'Invalid challenge input.';
    } catch (_) {
      return 'Could not send the challenge. Please try again.';
    }
    _direction = ChallengeDirection.sent;
    if (!_repository.isCloudBacked) {
      await load();
    } else {
      _notify();
    }
    return null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
