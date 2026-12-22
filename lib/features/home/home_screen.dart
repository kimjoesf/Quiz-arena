import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/route_names.dart';
import '../../data/models/match_record.dart';
import 'home_view_model.dart';
import 'replay_match.dart';

/// The dashboard: daily challenge, streak, game modes and recent games.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<HomeViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Quiz Arena')),
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator())
          : vm.player == null
          ? const Center(child: Text('No player yet'))
          : LayoutBuilder(
              builder: (context, constraints) {
                final top = _TopPart(vm: vm);
                final recent = _RecentMatches(matches: vm.recentMatches);
                // Wide screen (tablet or landscape): two columns.
                if (constraints.maxWidth >= 600) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: ListView(children: [top])),
                      Expanded(child: ListView(children: [recent])),
                    ],
                  );
                }
                // Phone: one column.
                return ListView(children: [top, recent]);
              },
            ),
    );
  }
}

/// Daily challenge, streak and the game-mode buttons.
class _TopPart extends StatelessWidget {
  final HomeViewModel vm;

  const _TopPart({required this.vm});

  @override
  Widget build(BuildContext context) {
    // Button text -> (icon, screen to open).
    const modes = {
      'Solo': (Icons.person, RouteNames.setup),
      'Pass & Play': (Icons.groups, RouteNames.passAndPlay),
      'Challenge a friend': (Icons.sports_kabaddi, RouteNames.arena),
      'Custom pack': (Icons.collections_bookmark, RouteNames.packs),
    };

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.today),
              // Today's category comes from Member 4's daily rotation.
              title: const Text('Daily challenge'),
              onTap: () => context.push('/setup/daily'),
              subtitle: Text(
                vm.dailyDone ? 'Done for today' : 'Not played yet',
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.local_fire_department),
              title: Text('${vm.player!.currentStreak} day streak'),
              subtitle: Text('Longest: ${vm.player!.longestStreak} days'),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final mode in modes.entries)
                FilledButton.tonalIcon(
                  icon: Icon(mode.value.$1),
                  label: Text(mode.key),
                  onPressed: () => context.push(mode.value.$2),
                ),
            ],
          ),
          if (vm.pendingUploads > 0)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('${vm.pendingUploads} scores waiting to upload'),
            ),
        ],
      ),
    );
  }
}

/// The last few games, newest first.
class _RecentMatches extends StatelessWidget {
  final List<MatchRecord> matches;

  const _RecentMatches({required this.matches});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Recent games',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (matches.isEmpty) const ListTile(title: Text('No games yet')),
        for (final match in matches)
          ListTile(
            leading: const Icon(Icons.history),
            title: Text(match.category),
            subtitle: Text(
              '${match.correctCount}/${match.questionCount} correct',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${match.score} pts'),
                if (canReplay(match)) ...const [
                  SizedBox(width: 8),
                  Icon(Icons.replay, semanticLabel: 'Play again'),
                ],
              ],
            ),
            onTap: canReplay(match) ? () => replayMatch(context, match) : null,
          ),
      ],
    );
  }
}
