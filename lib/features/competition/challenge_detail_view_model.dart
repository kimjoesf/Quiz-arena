import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../core/rules/competition_rules.dart';
import '../../data/models/challenge.dart';
import '../../data/repositories/challenge_repository.dart';

/// Loads one challenge for the detail screen and works out the winner.
class ChallengeDetailViewModel extends ChangeNotifier {
  ChallengeDetailViewModel(this._repository, this.challengeId);

  final ChallengeRepository _repository;
  final String challengeId;

  Challenge? _challenge;
  bool _isLoading = true;
  String? _errorMessage;
  bool _disposed = false;

  Challenge? get challenge => _challenge;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get notFound => !_isLoading && _errorMessage == null && _challenge == null;

  /// Null while the result is still missing.
  ChallengeWinner? get winner {
    final current = _challenge;
    return current == null ? null : ChallengeRules.winner(current);
  }

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();
    try {
      _challenge = await _repository.findById(challengeId);
    } on AppException catch (e) {
      _errorMessage = e.message;
      _challenge = null;
    } catch (_) {
      _errorMessage = 'Could not load this challenge. Please try again.';
      _challenge = null;
    }
    _isLoading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
