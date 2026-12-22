import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/app_dependencies.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_view_model.dart';
import 'features/home/home_view_model.dart';
import 'features/packs/packs_view_model.dart';
import 'features/profile/profile_view_model.dart';
import 'features/settings/settings_view_model.dart';

// One shared root for the current team's Milestone 1 screens.
class QuizArenaApp extends StatefulWidget {
  const QuizArenaApp({super.key, required this.deps});
  final AppDependencies deps;
  @override
  State<QuizArenaApp> createState() => _QuizArenaAppState();
}

class _QuizArenaAppState extends State<QuizArenaApp> {
  late final SettingsViewModel _settings = SettingsViewModel(
    widget.deps.settings,
    reminders: widget.deps.reminders,
  );
  late final HomeViewModel _home = HomeViewModel(
    widget.deps.matches,
    widget.deps.settings,
    reminders: widget.deps.reminders,
  );
  late final ProfileViewModel _profile = ProfileViewModel(
    widget.deps.matches,
    widget.deps.settings,
  );
  late final PacksViewModel _packs = PacksViewModel(
    widget.deps.packs,
    widget.deps.settings,
  );
  late final AuthViewModel _auth = AuthViewModel(widget.deps.auth);
  late final GoRouter _router;
  bool _playerDataLoaded = false;
  String? _lastPlayerId;

  @override
  void initState() {
    super.initState();
    // Keep activePlayer synced before GoRouter reacts to auth state changes.
    _auth.addListener(_reloadPlayer);
    _router = createRouter(_auth);
    widget.deps.notifications.init(onTap: (route) => _router.go(route));
    widget.deps.reminders.restore(); // waits for init, then reschedules
    // Refresh Home's "waiting to upload" count after each sync.
    widget.deps.sync?.addListener(_home.load);
    _packs.retryUploadsWhen(Connectivity().onConnectivityChanged);
  }

  void _reloadPlayer() {
    final player = _auth.player;
    widget.deps.activePlayer.value = player;
    final playerId = player?.id;
    if (_playerDataLoaded && playerId == _lastPlayerId) return;

    _playerDataLoaded = true;
    _lastPlayerId = playerId;
    _home.load();
    _profile.load();
    _packs.load();

    if (player != null && !player.isGuest) {
      widget.deps.challengeAlerts.start();
      widget.deps.sync?.sync();
      widget.deps.leaderboards
          .syncPendingScores(widget.deps.matches, player: player)
          .then((synced) {
            if (synced > 0 && mounted) _home.load();
          });
    } else {
      widget.deps.challengeAlerts.stop();
    }
  }

  @override
  void dispose() {
    widget.deps.speech.stop();
    widget.deps.challengeAlerts.stop();
    _auth.removeListener(_reloadPlayer);
    widget.deps.sync?.removeListener(_home.load);
    _auth.dispose();
    _router.dispose();
    _settings.dispose();
    _home.dispose();
    _profile.dispose();
    _packs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      Provider.value(value: widget.deps.settings),
      Provider.value(value: widget.deps.speech),
      Provider.value(value: widget.deps.notifications),
      Provider.value(value: widget.deps.matches),
      Provider.value(value: widget.deps.categories),
      Provider.value(value: widget.deps.questions),
      Provider.value(value: widget.deps.packs),
      Provider.value(value: widget.deps.challenges),
      Provider.value(value: widget.deps.leaderboards),
      ChangeNotifierProvider.value(value: _auth),
      ChangeNotifierProvider.value(value: _settings),
      ChangeNotifierProvider.value(value: _home),
      ChangeNotifierProvider.value(value: _profile),
      ChangeNotifierProvider.value(value: _packs),
    ],
    child: Consumer<SettingsViewModel>(
      builder: (context, settings, _) => MaterialApp.router(
        title: 'Quiz Arena',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: settings.themeMode,
        routerConfig: _router,
      ),
    ),
  );
}
