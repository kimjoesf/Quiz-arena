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
  );
  late final HomeViewModel _home = HomeViewModel(
    widget.deps.matches,
    widget.deps.settings,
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
  late final GoRouter _router = createRouter(_auth);
  bool _playerDataLoaded = false;
  String? _lastPlayerId;

  @override
  void initState() {
    super.initState();
    // Reload data only when the authenticated player actually changes.
    _auth.addListener(_reloadPlayer);
    // Refresh Home's "waiting to upload" count after each sync.
    widget.deps.sync?.addListener(_home.load);
    _packs.retryUploadsWhen(Connectivity().onConnectivityChanged);
  }

  void _reloadPlayer() {
    final playerId = _auth.player?.id;
    if (_playerDataLoaded && playerId == _lastPlayerId) return;

    _playerDataLoaded = true;
    _lastPlayerId = playerId;
    _home.load();
    _profile.load();
    _packs.load();
    widget.deps.sync?.sync(); // a player just signed in: upload their scores
  }

  @override
  void dispose() {
    widget.deps.speech.stop();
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
