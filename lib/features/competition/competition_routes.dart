import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/route_names.dart';
import '../../data/repositories/challenge_repository.dart';
import '../../data/repositories/leaderboard_repository.dart';
import '../../data/repositories/settings_repository.dart';
import 'challenge_detail_screen.dart';
import 'challenge_detail_view_model.dart';
import 'challenges_screen.dart';
import 'challenges_view_model.dart';
import 'leaderboard_view_model.dart';
import 'leaderboards_screen.dart';

/// Routes for the Competition screens: leaderboards, Arena challenges and the
/// challenge detail. Member 1 adds these to the app router. The repositories
/// come from the app-level Provider setup in app.dart.
List<RouteBase> competitionRoutes() => [
  GoRoute(
    path: RouteNames.leaderboards,
    builder: (context, state) => ChangeNotifierProvider(
      create: (context) => LeaderboardViewModel(
        context.read<LeaderboardRepository>(),
        currentPlayerId:
            context.read<SettingsRepository>().currentPlayerId ?? 'guest',
      )..load(),
      child: const LeaderboardsScreen(),
    ),
  ),
  GoRoute(
    path: RouteNames.arena,
    builder: (context, state) => ChangeNotifierProvider(
      create: (context) =>
          ChallengesViewModel(context.read<ChallengeRepository>())..load(),
      child: const ChallengesScreen(),
    ),
    routes: [
      GoRoute(
        path: 'challenge/:id',
        builder: (context, state) => ChangeNotifierProvider(
          create: (context) => ChallengeDetailViewModel(
            context.read<ChallengeRepository>(),
            state.pathParameters['id'] ?? '',
          )..load(),
          child: const ChallengeDetailScreen(),
        ),
      ),
    ],
  ),
];
