import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/speech_service.dart';
import '../../data/models/leaderboard_entry.dart';
import '../shared/widgets.dart';
import 'leaderboard_view_model.dart';
import 'widgets/leaderboard_widgets.dart';

SpeechService? _maybeSpeech(BuildContext context) {
  try {
    return Provider.of<SpeechService>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}

/// Global and weekly rankings: podium, the rest of the list and the player's
/// own rank pinned at the bottom.
class LeaderboardsScreen extends StatelessWidget {
  const LeaderboardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LeaderboardViewModel>();
    final speech = _maybeSpeech(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboards'),
        actions: [
          if (speech != null) ...[
            IconButton(
              tooltip: 'Read rank aloud',
              icon: const Icon(Icons.volume_up_outlined),
              onPressed: () => speech.speak(vm.speechSummary()),
            ),
            const VoiceCommandButton(),
          ],
          IconButton(
            tooltip: 'Refresh leaderboard',
            icon: const Icon(Icons.refresh),
            onPressed: vm.isLoading ? null : vm.refresh,
          ),
        ],
      ),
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
    if (vm.requiresSignIn) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 48),
              SizedBox(height: 12),
              Text(
                'Sign in to view global and weekly leaderboards.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }
    if (vm.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(vm.errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(160, 48),
                ),
                onPressed: vm.refresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }
    if (vm.ranked.isEmpty) {
      return RefreshIndicator(
        onRefresh: vm.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            Center(
              child: Text('No scores yet. Play a game to get on the board.'),
            ),
          ],
        ),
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
                child: RefreshIndicator(
                  onRefresh: vm.refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      for (final row in vm.others)
                        LeaderboardRankTile(row: row, isMe: isMe(row)),
                    ],
                  ),
                ),
              ),
            ],
          );
        }

        // Phone: podium on top, then the list.
        return RefreshIndicator(
          onRefresh: vm.refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              LeaderboardPodium(top: vm.podium),
              for (final row in vm.others)
                LeaderboardRankTile(row: row, isMe: isMe(row)),
            ],
          ),
        );
      },
    );
  }
}
