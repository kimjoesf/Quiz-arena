import 'package:flutter/material.dart';

import '../../../core/rules/competition_rules.dart';
import '../../../data/models/challenge.dart';

/// One challenge in the list, with the buttons that match its state.
class ChallengeCard extends StatelessWidget {
  final Challenge challenge;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback? onAccept;
  final VoidCallback? onDecline;

  const ChallengeCard({
    super.key,
    required this.challenge,
    required this.isSelected,
    required this.onTap,
    this.onAccept,
    this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isReceivedAndWaiting =
        challenge.direction == ChallengeDirection.received &&
        challenge.status == ChallengeStatus.pending;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: isSelected
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 2,
              ),
            )
          : null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      challenge.direction == ChallengeDirection.received
                          ? 'From ${challenge.opponentName}'
                          : 'To ${challenge.opponentName}',
                      style: textTheme.titleMedium,
                    ),
                  ),
                  ChallengeStatusChip(
                    status: challenge.status,
                    direction: challenge.direction,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${challenge.category} - ${challenge.difficulty} - '
                '${challenge.questionCount} questions',
                style: textTheme.bodySmall,
              ),
              if (challenge.hasMyResult) ...[
                const SizedBox(height: 4),
                Text(
                  'Your score: ${challenge.myScore}'
                  '${challenge.opponentScore == null ? '' : '  -  Their score: ${challenge.opponentScore}'}',
                  style: textTheme.bodyMedium,
                ),
              ],
              if (isReceivedAndWaiting &&
                  (onAccept != null || onDecline != null)) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (onDecline != null)
                      TextButton(
                        onPressed: onDecline,
                        child: const Text('Decline'),
                      ),
                    if (onAccept != null)
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 40),
                        ),
                        onPressed: onAccept,
                        child: const Text('Accept'),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Short label for the challenge state, coloured from the theme.
class ChallengeStatusChip extends StatelessWidget {
  final ChallengeStatus status;
  final ChallengeDirection direction;

  const ChallengeStatusChip({
    super.key,
    required this.status,
    required this.direction,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (String label, Color background, Color foreground) = switch (status) {
      ChallengeStatus.completed => (
        'Completed',
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      ChallengeStatus.declined => (
        'Declined',
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      ChallengeStatus.accepted => (
        'Accepted',
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
      ),
      ChallengeStatus.pending when direction == ChallengeDirection.received => (
        'Your turn',
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      ChallengeStatus.pending => (
        'Waiting',
        scheme.surfaceContainerHighest,
        scheme.onSurface,
      ),
    };

    return Chip(
      label: Text(label),
      backgroundColor: background,
      labelStyle: TextStyle(color: foreground),
      visualDensity: VisualDensity.compact,
    );
  }
}

/// Head-to-head summary: scores, times and the winner.
class HeadToHeadCard extends StatelessWidget {
  final Challenge challenge;
  final ChallengeWinner? winner;

  const HeadToHeadCard({
    super.key,
    required this.challenge,
    required this.winner,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final hasResult = challenge.hasMyResult && challenge.opponentScore != null;

    final banner = switch (winner) {
      ChallengeWinner.me => 'You win!',
      ChallengeWinner.opponent => '${challenge.opponentName} wins',
      ChallengeWinner.draw => 'It is a draw',
      null => 'Result not in yet',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(banner, style: textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'First completed attempt counts',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _Side(
                    name: 'You',
                    score: challenge.myScore,
                    timeMs: challenge.myTimeMs,
                    highlight: winner == ChallengeWinner.me,
                  ),
                ),
                Text('VS', style: textTheme.titleMedium),
                Expanded(
                  child: _Side(
                    name: challenge.opponentName,
                    score: challenge.opponentScore,
                    timeMs: challenge.opponentTimeMs,
                    highlight: winner == ChallengeWinner.opponent,
                  ),
                ),
              ],
            ),
            if (!hasResult)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  challenge.direction == ChallengeDirection.sent
                      ? 'Waiting for ${challenge.opponentName} to play.'
                      : 'Play this challenge to see the result.',
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Side extends StatelessWidget {
  final String name;
  final int? score;
  final int? timeMs;
  final bool highlight;

  const _Side({
    required this.name,
    required this.score,
    required this.timeMs,
    required this.highlight,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleSmall?.copyWith(
            fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          score == null ? '-' : '$score pts',
          style: textTheme.headlineSmall,
        ),
        Text(
          timeMs == null ? '' : formatMs(timeMs!),
          style: textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Formats milliseconds as seconds with one decimal, e.g. 21400 -> "21.4s".
String formatMs(int ms) => '${(ms / 1000).toStringAsFixed(1)}s';
