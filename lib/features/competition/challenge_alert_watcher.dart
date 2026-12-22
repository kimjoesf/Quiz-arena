import 'dart:async';

import '../../core/routing/route_names.dart';
import '../../core/services/notification_service.dart';
import '../../data/models/challenge.dart';
import '../../data/repositories/challenge_repository.dart';

/// Watches incoming challenge updates and fires local notifications when:
///  1. A friend sends a new challenge.
///  2. An opponent finishes a challenge so the result is ready.
class ChallengeAlertWatcher {
  ChallengeAlertWatcher({
    required ChallengeRepository challenges,
    required NotificationService notifications,
    required bool Function() isEnabled,
  }) : _challenges = challenges,
       _notifications = notifications,
       _isEnabled = isEnabled;

  final ChallengeRepository _challenges;
  final NotificationService _notifications;
  final bool Function() _isEnabled;

  StreamSubscription<List<Challenge>>? _sub;
  bool _seeded = false;
  final Set<String> _knownIds = {};
  final Set<String> _knownOpponentDone = {};

  /// Starts watching the current player's challenge stream. The first snapshot
  /// seeds known ids so opening the app never re-notifies older challenges.
  void start() {
    stop();
    if (!_challenges.isCloudBacked) return;
    _sub = _challenges.watchAll().listen(
      _onUpdate,
      onError: (_) {
        // Offline or permission errors are handled gracefully by the screens.
      },
    );
  }

  void _onUpdate(List<Challenge> items) {
    if (!_seeded) {
      _seeded = true;
      for (final c in items) {
        _knownIds.add(c.id);
        if (c.opponentScore != null) _knownOpponentDone.add(c.id);
      }
      return;
    }

    final alertsOn = _isEnabled();
    for (final c in items) {
      final isNew = _knownIds.add(c.id);
      final opponentJustFinished =
          c.opponentScore != null && _knownOpponentDone.add(c.id);
      if (!alertsOn) continue;

      final route = RouteNames.challengeDetail(c.id);
      if (isNew &&
          c.direction == ChallengeDirection.received &&
          c.status == ChallengeStatus.pending) {
        _notifications.show(
          id: c.id.hashCode & 0x7fffffff,
          title: 'New challenge from ${c.opponentName}',
          body: '${c.category} (${c.questionCount} questions) — tap to play!',
          payload: route,
        );
      } else if (opponentJustFinished) {
        _notifications.show(
          id: ('result_${c.id}').hashCode & 0x7fffffff,
          title: 'Challenge result ready',
          body: '${c.opponentName} finished your ${c.category} challenge.',
          payload: route,
        );
      }
    }
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
    _seeded = false;
    _knownIds.clear();
    _knownOpponentDone.clear();
  }
}
