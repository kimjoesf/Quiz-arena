import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/app_dependencies.dart';
import 'core/routing/app_router.dart';
import 'core/services/sync_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_view_model.dart';
import 'features/settings/theme_view_model.dart';

// Root widget: provides the dependencies, applies the saved theme and reacts
// to sign-in (sync, challenge alerts, reminders).
class QuizArenaApp extends StatefulWidget {
  const QuizArenaApp({super.key, required this.deps});
  final AppDependencies deps;

  @override
  State<QuizArenaApp> createState() => _QuizArenaAppState();
}

class _QuizArenaAppState extends State<QuizArenaApp> {
  //   final vm = AuthViewModel(widget.deps.auth);
  // vm.addListener(_onAuthChanged);
  // _auth = vm;
  late final AuthViewModel _auth = AuthViewModel(widget.deps.auth)..addListener(_onAuthChanged);
  late final ThemeViewModel _theme = ThemeViewModel(widget.deps.settings);
  late final GoRouter _router = createRouter(_auth);
  late final AppLifecycleListener _lifecycle;
  AuthStatus? _lastStatus;

  @override
  void initState() {
    super.initState();
    widget.deps.notifications.init(onTap: (route) => _router.go(route));
    widget.deps.sync.refresh();
    _lifecycle = AppLifecycleListener(onResume: widget.deps.sync.syncNow);
  }

  void _onAuthChanged() {
    if (_auth.status == _lastStatus) return;
    _lastStatus = _auth.status;
    final deps = widget.deps;
    final player = _auth.player;
    if (player == null) {
      deps.challengeWatcher.stop();
      return;
    }
    if (deps.settings.dailyReminder) deps.notifications.scheduleDailyReminder();
    if (!player.isGuest) {
      deps.challengeWatcher.start(player.id);
      deps.sync.syncNow();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _auth.dispose();
    _theme.dispose();
    widget.deps.challengeWatcher.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    return MultiProvider(
      providers: [
        Provider.value(value: deps.settings),
        Provider.value(value: deps.questions),
        Provider.value(value: deps.matches),
        Provider.value(value: deps.packs),
        Provider.value(value: deps.challenges),
        Provider.value(value: deps.leaderboards),
        Provider.value(value: deps.speech),
        Provider.value(value: deps.notifications),
        ChangeNotifierProvider<SyncService>.value(value: deps.sync),
        ChangeNotifierProvider.value(value: _auth),
        ChangeNotifierProvider.value(value: _theme),
      ],
      child: Consumer<ThemeViewModel>(
        builder: (context, theme, _) => MaterialApp.router(
          title: 'Quiz Arena',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: theme.mode,
          routerConfig: _router,
        ),
      ),
    );
  }
}
