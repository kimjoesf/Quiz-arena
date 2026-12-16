import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/leaderboard_entry.dart';
import 'leaderboard_view_model.dart';
import 'widgets/leaderboard_widgets.dart';

/// Global and weekly rankings: podium, the rest of the list and the player's
/// own rank pinned at the bottom.
class LeaderboardsScreen extends StatelessWidget {
  const LeaderboardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LeaderboardViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboards')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<LeaderboardPeriod>(
              segments: const [
                ButtonSegment(
                  value: LeaderboardPeriod.global,
                  label: Text('Global'),
                  icon: Icon(Icons.public),
                ),
                ButtonSegment(
                  value: LeaderboardPeriod.weekly,
                  label: Text('Weekly'),
                  icon: Icon(Icons.date_range),
                ),
              ],
              selected: {vm.period},
              onSelectionChanged: (selection) => vm.setPeriod(selection.first),
            ),
          ),
          Expanded(child: _Body(vm: vm)),
          if (vm.myEntry != null) YourRankCard(row: vm.myEntry!),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  final LeaderboardViewModel vm;

  const _Body({required this.vm});

  @override
  Widget build(BuildContext context) {
    if (vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.errorMessage != null) {
      return Center(child: Text(vm.errorMessage!));
    }
    if (vm.ranked.isEmpty) {
      return const Center(
        child: Text('No scores yet. Play a game to get on the board.'),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        bool isMe(RankedEntry row) => row.entry.playerId == vm.currentPlayerId;

        // Wide screen (tablet or landscape): podium on the left, list on the
        // right.
        if (constraints.maxWidth >= 600) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 4,
                child: ListView(children: [LeaderboardPodium(top: vm.podium)]),
              ),
              Expanded(
                flex: 6,
                child: ListView(
                  children: [
                    for (final row in vm.others)
                      LeaderboardRankTile(row: row, isMe: isMe(row)),
                  ],
                ),
              ),
            ],
          );
        }

        // Phone: podium on top, then the list.
        return ListView(
          children: [
            LeaderboardPodium(top: vm.podium),
            for (final row in vm.others)
              LeaderboardRankTile(row: row, isMe: isMe(row)),
          ],
        );
      },
    );
  }
}
