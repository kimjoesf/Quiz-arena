import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/route_names.dart';
import '../../data/repositories/challenge_repository.dart';
import '../../data/repositories/leaderboard_repository.dart';
import '../../data/repositories/match_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../auth/auth_view_model.dart';
import 'challenge_detail_screen.dart';
import 'challenge_detail_view_model.dart';
import 'challenges_screen.dart';
import 'challenges_view_model.dart';
import 'leaderboard_view_model.dart';
import 'leaderboards_screen.dart';

AuthViewModel? _maybeAuth(BuildContext context) {
  try {
    return context.watch<AuthViewModel>();
  } on ProviderNotFoundException {
    return null;
  }
}

MatchRepository? _maybeMatches(BuildContext context) {
  try {
    return context.read<MatchRepository>();
  } on ProviderNotFoundException {
    return null;
  }
}

/// Routes for the Competition screens: leaderboards, Arena challenges and the
/// challenge detail. Each route keys its view model by the signed-in player id
/// so switching accounts resets active Firestore streams cleanly.
List<RouteBase> competitionRoutes() => [
  GoRoute(
    path: RouteNames.leaderboards,
    builder: (context, state) {
      final auth = _maybeAuth(context);
      final settings = context.read<SettingsRepository>();
      final playerId =
          auth?.player?.id ?? settings.currentPlayerId ?? 'guest';
      final isGuest = auth?.isGuest ?? settings.isGuest;
      final matches = _maybeMatches(context);

      return ChangeNotifierProvider(
        key: ValueKey('lb-$playerId'),
        create: (context) => LeaderboardViewModel(
          context.read<LeaderboardRepository>(),
          currentPlayerId: playerId,
          isGuest: isGuest,
          onSyncPending: matches == null
              ? null
              : () async {
                  await context.read<LeaderboardRepository>().syncPendingScores(
                    matches,
                    player: auth?.player,
                  );
                },
        )..load(),
        child: const LeaderboardsScreen(),
      );
    },
  ),
  GoRoute(
    path: RouteNames.arena,
    builder: (context, state) {
      final auth = _maybeAuth(context);
      final settings = context.read<SettingsRepository>();
      final playerId =
          auth?.player?.id ?? settings.currentPlayerId ?? 'guest';
      final isGuest = auth?.isGuest ?? settings.isGuest;

      return ChangeNotifierProvider(
        key: ValueKey('arena-$playerId'),
        create: (context) => ChallengesViewModel(
          context.read<ChallengeRepository>(),
          isGuest: isGuest,
        )..load(),
        child: const ChallengesScreen(),
      );
    },
    routes: [
      GoRoute(
        path: 'challenge/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return ChangeNotifierProvider(
            key: ValueKey('challenge-$id'),
            create: (context) => ChallengeDetailViewModel(
              context.read<ChallengeRepository>(),
              id,
            )..load(),
            child: const ChallengeDetailScreen(),
          );
        },
      ),
    ],
  ),
];
