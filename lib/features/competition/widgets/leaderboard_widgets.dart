import 'package:flutter/material.dart';

import '../../../data/models/leaderboard_entry.dart';

/// The top three players, standing side by side: 2nd, 1st, 3rd.
class LeaderboardPodium extends StatelessWidget {
  final List<RankedEntry> top;

  const LeaderboardPodium({super.key, required this.top});

  @override
  Widget build(BuildContext context) {
    RankedEntry? place(int rank) {
      for (final row in top) {
        if (row.rank == rank) return row;
      }
      return null;
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(child: _PodiumPlace(row: place(2), height: 88)),
          Expanded(child: _PodiumPlace(row: place(1), height: 120)),
          Expanded(child: _PodiumPlace(row: place(3), height: 72)),
        ],
      ),
    );
  }
}

class _PodiumPlace extends StatelessWidget {
  final RankedEntry? row;
  final double height;

  const _PodiumPlace({required this.row, required this.height});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final entry = row?.entry;
    if (row == null || entry == null) return const SizedBox.shrink();

    // Gold, silver and bronze colours come from the theme, not hard-coded.
    final (Color medal, Color onMedal) = switch (row!.rank) {
      1 => (scheme.primary, scheme.onPrimary),
      2 => (scheme.secondary, scheme.onSecondary),
      _ => (scheme.tertiary, scheme.onTertiary),
    };

    final trimmed = entry.nickname.trim();
    final initial = trimmed.isEmpty
        ? '?'
        : trimmed.characters.first.toUpperCase();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircleAvatar(
          radius: row!.rank == 1 ? 30 : 24,
          backgroundColor: medal,
          child: Text(
            initial,
            style: textTheme.titleLarge?.copyWith(color: onMedal),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          entry.nickname,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleSmall,
        ),
        Text('${entry.points} pts', style: textTheme.bodySmall),
        const SizedBox(height: 6),
        Container(
          height: height,
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.only(top: 8),
          decoration: BoxDecoration(
            color: medal,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          ),
          child: Text(
            '#${row!.rank}',
            style: textTheme.titleLarge?.copyWith(color: onMedal),
          ),
        ),
      ],
    );
  }
}

/// One row below the podium: position, nickname, accuracy and points.
class LeaderboardRankTile extends StatelessWidget {
  final RankedEntry row;
  final bool isMe;

  const LeaderboardRankTile({super.key, required this.row, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final entry = row.entry;
    return ListTile(
      selected: isMe,
      leading: CircleAvatar(child: Text('${row.rank}')),
      title: Text(isMe ? '${entry.nickname} (you)' : entry.nickname),
      subtitle: Text(
        '${entry.accuracy}% accuracy - ${entry.gamesPlayed} games',
      ),
      trailing: Text(
        '${entry.points} pts',
        style: Theme.of(context).textTheme.titleSmall,
      ),
    );
  }
}

/// Pinned at the bottom: where the current player stands.
class YourRankCard extends StatelessWidget {
  final RankedEntry row;

  const YourRankCard({super.key, required this.row});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primaryContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.emoji_events, color: scheme.onPrimaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Your rank: #${row.rank}',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: scheme.onPrimaryContainer),
                ),
              ),
              Text(
                '${row.entry.points} pts',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: scheme.onPrimaryContainer),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
