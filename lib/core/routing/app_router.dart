import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/home/home_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/quiz/quiz_config.dart';
import '../../features/quiz/quiz_screen.dart';
import '../../features/quiz/results_screen.dart';
import '../../features/quiz/setup_screen.dart';
import '../../features/quiz/preview/sample_results.dart';
import '../theme/app_theme.dart';

GoRouter createRouter() => GoRouter(
  initialLocation: '/home',
  routes: [
    ShellRoute(
      builder: (context, state, child) =>
          _MainShell(location: state.uri.path, child: child),
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
        GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      ],
    ),
    GoRoute(
      path: '/setup',
      builder: (context, _) => _setup(context, QuizMode.solo),
    ),
    GoRoute(
      path: '/setup/daily',
      builder: (context, _) => _setup(context, QuizMode.daily),
    ),
    GoRoute(
      path: '/pass-and-play',
      builder: (context, _) => _setup(context, QuizMode.passPlay),
    ),
    GoRoute(
      path: '/arena',
      builder: (context, _) => _setup(context, QuizMode.challenge),
    ),
    GoRoute(path: '/packs', builder: (_, _) => const _PacksNotice()),
    GoRoute(
      path: '/quiz',
      redirect: (_, state) => state.extra is QuizConfig ? null : '/setup',
      builder: (context, state) {
        final config = state.extra! as QuizConfig;
        return QuizScreen(
          config: config,
          onResults: () => context.pushReplacement(
            '/results',
            extra: QuizResult.sample(config),
          ),
        );
      },
    ),
    GoRoute(
      path: '/results',
      redirect: (_, state) => state.extra is QuizResult ? null : '/setup',
      builder: (context, state) {
        final result = state.extra! as QuizResult;
        return ResultsScreen(
          result: result,
          onReplay: () =>
              context.pushReplacement('/quiz', extra: result.config),
          onSetup: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        );
      },
    ),
  ],
);

Widget _setup(BuildContext context, QuizMode mode) => SetupScreen(
  mode: mode,
  onStart: (config) => context.push('/quiz', extra: config),
);

class _MainShell extends StatelessWidget {
  const _MainShell({required this.location, required this.child});
  final String location;
  final Widget child;
  static const paths = ['/home', '/profile', '/settings'];
  @override
  Widget build(BuildContext context) {
    final index = paths.indexOf(location);
    final selected = index < 0 ? 0 : index;
    void select(int value) => context.go(paths[value]);
    const destinations = [
      NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
      NavigationDestination(
        icon: Icon(Icons.settings_outlined),
        label: 'Settings',
      ),
    ];
    return Scaffold(
      body: context.isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: selected,
                  onDestinationSelected: select,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final d in destinations)
                      NavigationRailDestination(
                        icon: d.icon,
                        label: Text(d.label),
                      ),
                  ],
                ),
                Expanded(child: child),
              ],
            )
          : child,
      bottomNavigationBar: context.isWide
          ? null
          : NavigationBar(
              selectedIndex: selected,
              onDestinationSelected: select,
              destinations: destinations,
            ),
    );
  }
}

// The packs feature has not been supplied in this checkout.
class _PacksNotice extends StatelessWidget {
  const _PacksNotice();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Question packs')),
    body: Padding(
      padding: EdgeInsets.all(context.spacing.md),
      child: Text(
        'Question packs will be connected when that feature is available.',
        style: context.text.bodyLarge,
      ),
    ),
  );
}
