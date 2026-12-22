import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'preview/preview_widgets.dart';
import 'quiz_result.dart';
import 'quiz_config.dart';

// Results layout adapted from the complete project. No saving or XP writes.
class ResultsScreen extends StatefulWidget {
  const ResultsScreen({
    super.key,
    required this.result,
    required this.onReplay,
    required this.onSetup,
  });
  final VoidCallback onReplay;
  final VoidCallback onSetup;
  final QuizResult result;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  int reviewIndex = 0;
  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final s = context.spacing;
    final best = result.players[reviewIndex];
    final canReplay =
        result.config.mode != QuizMode.challenge &&
        result.config.mode != QuizMode.daily;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onSetup();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Results'),
          automaticallyImplyLeading: false,
        ),
        body: SingleChildScrollView(
          child: QuizContent(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (result.isMultiplayer)
                  DropdownButton<int>(
                    value: reviewIndex,
                    isExpanded: true,
                    items: [
                      for (var i = 0; i < result.players.length; i++)
                        DropdownMenuItem(
                          value: i,
                          child: Text('Review: ${result.players[i].name}'),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => reviewIndex = value);
                    },
                  ),
                if (result.isMultiplayer) _Ranking(result: result),
                if (result.isMultiplayer)
                  Text(
                    'Best streak: ${best.bestStreak}  |  Skipped: ${best.skipped}',
                  )
                else
                  _Summary(player: best, xp: null),
                SizedBox(height: s.lg),
                Text(
                  result.isMultiplayer ? 'Review: ${best.name}' : 'Review',
                  style: context.text.titleLarge,
                ),
                SizedBox(height: s.sm),
                for (final a in best.answers)
                  Card(
                    key: ValueKey('${best.name}-${best.answers.indexOf(a)}'),
                    child: ExpansionTile(
                      shape: const Border(),
                      leading: Icon(
                        a.isCorrect
                            ? Icons.check_circle
                            : (a.isSkipped
                                  ? Icons.remove_circle_outline
                                  : Icons.cancel),
                        color: a.isCorrect
                            ? context.quizColors.success
                            : (a.isSkipped
                                  ? context.colors.onSurfaceVariant
                                  : context.colors.error),
                      ),
                      title: Text(
                        a.questionText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${(a.timeTakenMs / 1000).toStringAsFixed(1)} s  -  ${a.points} pts',
                      ),
                      childrenPadding: EdgeInsets.all(s.md),
                      expandedAlignment: Alignment.centerLeft,
                      children: [
                        Text(
                          'Your answer: ${a.chosenAnswer ?? 'No answer'}',
                          style: context.text.bodyMedium,
                        ),
                        Text(
                          'Correct answer: ${a.correctAnswer}',
                          style: context.text.bodyMedium?.copyWith(
                            color: context.quizColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                SizedBox(height: s.lg),
                if (canReplay)
                  FilledButton.icon(
                    onPressed: () => widget.onReplay(),
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('Play again'),
                  ),
                SizedBox(height: s.sm),
                OutlinedButton.icon(
                  onPressed: () => widget.onSetup(),
                  icon: const Icon(Icons.home_rounded),
                  label: const Text('Back'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.player, required this.xp});
  final PlayerResult player;
  final int? xp;

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    final tiles = [
      QuizStatTile(
        icon: Icons.track_changes_rounded,
        value: '${(player.accuracy * 100).round()}%',
        label: 'Accuracy',
      ),
      QuizStatTile(
        icon: Icons.check_circle_outline,
        value: '${player.correct}',
        label: 'Correct',
      ),
      QuizStatTile(
        icon: Icons.cancel_outlined,
        value: '${player.incorrect}',
        label: 'Incorrect',
      ),
      QuizStatTile(
        icon: Icons.skip_next_outlined,
        value: '${player.skipped}',
        label: 'Skipped',
      ),
      QuizStatTile(
        icon: Icons.timer_outlined,
        value: '${(player.durationMs / 1000).round()} s',
        label: 'Time',
      ),
      QuizStatTile(
        icon: Icons.bolt_rounded,
        value: xp == null ? '-' : '+$xp',
        label: 'XP earned',
      ),
    ];
    return Column(
      children: [
        Text('Final score', style: context.text.titleMedium),
        TweenAnimationBuilder<int>(
          tween: IntTween(begin: 0, end: player.score),
          duration: const Duration(milliseconds: 1200),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => Text(
            '$value',
            style: context.text.displayLarge?.copyWith(
              color: context.colors.primary,
            ),
          ),
        ),
        Text(
          'Best streak: ${player.bestStreak}',
          style: context.text.bodyMedium,
        ),
        SizedBox(height: s.md),
        GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 170,
            mainAxisExtent: 128,
            mainAxisSpacing: s.sm,
            crossAxisSpacing: s.sm,
          ),
          children: tiles,
        ),
      ],
    );
  }
}

class _Ranking extends StatelessWidget {
  const _Ranking({required this.result});
  final QuizResult result;
  List<PlayerResult> get players => result.players;

  String _winnerText() {
    final first = players.first;
    final tied = players.where((p) => result.rankOf(p) == 1).toList();
    if (tied.length > 1) return 'Draw: ${tied.map((p) => p.name).join(', ')}';
    return 'Winner: ${first.name}';
  }

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _winnerText(),
          textAlign: TextAlign.center,
          style: context.text.headlineMedium,
        ),
        SizedBox(height: s.md),
        for (var i = 0; i < players.length; i++)
          Padding(
            padding: EdgeInsets.only(bottom: s.sm),
            child: Card(
              color: result.rankOf(players[i]) == 1
                  ? context.colors.primary.withValues(alpha: 0.12)
                  : null,
              child: ListTile(
                leading: result.rankOf(players[i]) == 1
                    ? Icon(
                        Icons.emoji_events_rounded,
                        color: context.quizColors.warning,
                      )
                    : CircleAvatar(child: Text('${result.rankOf(players[i])}')),
                title: Text(players[i].name, style: context.text.titleMedium),
                subtitle: Text(
                  '${players[i].correct}/${players[i].total} correct  -  ${(players[i].durationMs / 1000).round()} s',
                ),
                trailing: Text(
                  '${players[i].score}',
                  style: context.text.headlineSmall,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
