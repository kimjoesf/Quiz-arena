// TEMPORARY wiring so Member 5's screens can run.
// Member 1 owns this file (startup, login/guest mode, themes, router,
// navigation shell) and will replace it. Keep the Provider lines when merging.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/database/app_database.dart';
import 'data/datasources/match_local_data_source.dart';
import 'data/models/player.dart';
import 'data/repositories/match_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'features/home/home_screen.dart';
import 'features/home/home_view_model.dart';
import 'features/profile/profile_screen.dart';
import 'features/profile/profile_view_model.dart';
import 'features/settings/settings_screen.dart';
import 'features/settings/settings_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await AppDatabase.open();
  final settings = SettingsRepository(await SharedPreferences.getInstance());
  final matches = MatchRepository(MatchLocalDataSource(db));

  // TEMPORARY: acts like Member 1's "Continue as guest" button.
  if (settings.currentPlayerId == null) {
    await matches.savePlayer(
      const Player(
        id: 'guest',
        nickname: 'Guest',
        xp: 0,
        level: 1,
        currentStreak: 0,
        longestStreak: 0,
        lastPlayedDate: null,
      ),
    );
    await settings.setCurrentPlayerId('guest');
    await settings.setGuest(true);
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsViewModel(settings)),
        ChangeNotifierProvider(
          create: (_) => HomeViewModel(matches, settings)..load(),
        ),
        ChangeNotifierProvider(
          create: (_) => ProfileViewModel(matches, settings)..load(),
        ),
      ],
      child: const QuizArenaApp(),
    ),
  );
}

/// TEMPORARY router: only the main shell. Any other path shows "Coming soon"
/// until Member 1 adds the real screens.
final router = GoRouter(
  routes: [GoRoute(path: '/', builder: (_, _) => const MainShell())],
  errorBuilder: (_, _) => Scaffold(
    appBar: AppBar(),
    body: const Center(child: Text('Coming soon')),
  ),
);

/// The app with Material 3 light and dark themes.
class QuizArenaApp extends StatelessWidget {
  const QuizArenaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Quiz Arena',
      theme: ThemeData(colorSchemeSeed: Colors.deepPurple),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.deepPurple,
        brightness: Brightness.dark,
      ),
      themeMode: context.watch<SettingsViewModel>().themeMode,
      routerConfig: router,
    );
  }
}

/// Switches between Home, Profile and Settings.
/// Bottom bar on phones, side rail on wide screens.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int index = 0;
  final screens = const [HomeScreen(), ProfileScreen(), SettingsScreen()];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 600;

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: index,
              onDestinationSelected: (i) => setState(() => index = i),
              labelType: NavigationRailLabelType.all,
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home),
                  label: Text('Home'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.person),
                  label: Text('Profile'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.settings),
                  label: Text('Settings'),
                ),
              ],
            ),
            Expanded(child: screens[index]),
          ],
        ),
      );
    }

    return Scaffold(
      body: screens[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}
