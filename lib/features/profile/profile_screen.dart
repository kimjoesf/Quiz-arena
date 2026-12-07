import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'profile_view_model.dart';

/// Player progress, totals, a score chart and the match history.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ProfileViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator())
          : vm.player == null
          ? const Center(child: Text('No player yet'))
          : LayoutBuilder(
              builder: (context, constraints) {
                final summary = _Summary(vm: vm);
                final history = _History(vm: vm);
                // Wide screen (tablet or landscape): two columns.
                if (constraints.maxWidth >= 600) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: ListView(children: [summary])),
                      Expanded(child: ListView(children: [history])),
                    ],
                  );
                }
                // Phone: one column.
                return ListView(children: [summary, history]);
              },
            ),
    );
  }
}

/// Name, XP, streaks, stat tiles and the chart.
class _Summary extends StatelessWidget {
  final ProfileViewModel vm;

  const _Summary({required this.vm});

  @override
  Widget build(BuildContext context) {
    final player = vm.player!;
    final stats = vm.stats!;
    final colors = Theme.of(context).colorScheme;

    // One small box with a value and a label.
    Widget tile(String label, String value) => Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(value, style: Theme.of(context).textTheme.titleLarge),
            Text(label),
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            player.nickname,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Text('Level ${player.level}  -  ${player.xp} XP'),
          Text(
            'Streak: ${player.currentStreak} days '
            '(longest ${player.longestStreak})',
          ),
          const SizedBox(height: 12),
          Wrap(
            children: [
              tile('Games', '${stats.gamesPlayed}'),
              tile('Accuracy', '${stats.accuracy}%'),
              tile('Best score', '${stats.bestScore}'),
              tile('Favourite', stats.favoriteCategory ?? '-'),
            ],
          ),
          const SizedBox(height: 16),
          Text('Last scores', style: Theme.of(context).textTheme.titleMedium),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                barGroups: [
                  for (var i = 0; i < vm.lastScores.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: vm.lastScores[i].toDouble(),
                          color: colors.primary,
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Category filter chips and the list of past games.
class _History extends StatelessWidget {
  final ProfileViewModel vm;

  const _History({required this.vm});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: vm.selectedCategory == null,
                onSelected: (_) => vm.filterBy(null),
              ),
              for (final category in vm.categories)
                ChoiceChip(
                  label: Text(category),
                  selected: vm.selectedCategory == category,
                  onSelected: (_) => vm.filterBy(category),
                ),
            ],
          ),
        ),
        for (final match in vm.history)
          ListTile(
            title: Text('${match.category} - ${match.score} pts'),
            subtitle: Text(
              '${match.correctCount}/${match.questionCount} correct, '
              '${match.durationSeconds}s, '
              '${match.playedAt.toString().substring(0, 10)}',
            ),
          ),
      ],
    );
  }
}
