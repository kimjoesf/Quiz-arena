import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/challenge.dart';
import 'challenge_detail_view_model.dart';
import 'widgets/challenge_widgets.dart';

/// Full-screen challenge detail (phones). Wide screens use
/// [ChallengeDetailBody] inside the Challenges screen instead.
class ChallengeDetailScreen extends StatelessWidget {
  const ChallengeDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Challenge')),
      body: const ChallengeDetailBody(),
    );
  }
}

/// Head-to-head summary and the question-by-question breakdown.
/// Reads [ChallengeDetailViewModel] from the context.
class ChallengeDetailBody extends StatelessWidget {
  const ChallengeDetailBody({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChallengeDetailViewModel>();

    if (vm.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final challenge = vm.challenge;
    if (challenge == null) {
      return const Center(child: Text('This challenge could not be found.'));
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final header = HeadToHeadCard(challenge: challenge, winner: vm.winner);
        final breakdown = _QuestionBreakdown(challenge: challenge);

        // Wide screen: summary on the left, breakdown on the right.
        if (constraints.maxWidth >= 600) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 4,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [header],
                ),
              ),
              Expanded(
                flex: 6,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [breakdown],
                ),
              ),
            ],
          );
        }

        // Phone: summary first, then the breakdown.
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [header, const SizedBox(height: 16), breakdown],
        );
      },
    );
  }
}

/// Each question with its correct answer and how both players did.
class _QuestionBreakdown extends StatelessWidget {
  final Challenge challenge;

  const _QuestionBreakdown({required this.challenge});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (challenge.questions.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('Questions will appear here after the game is played.'),
      );
    }

    Widget mark(bool correct) => Icon(
      correct ? Icons.check_circle : Icons.cancel,
      color: correct ? scheme.primary : scheme.error,
      size: 18,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Question breakdown', style: textTheme.titleMedium),
        const SizedBox(height: 8),
        for (var i = 0; i < challenge.questions.length; i++)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${i + 1}. ${challenge.questions[i].text}'),
                  const SizedBox(height: 4),
                  Text(
                    'Correct answer: ${challenge.questions[i].correctAnswer}',
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      mark(challenge.questions[i].myCorrect),
                      const SizedBox(width: 4),
                      Text('You  ${formatMs(challenge.questions[i].myTimeMs)}'),
                      const Spacer(),
                      mark(challenge.questions[i].opponentCorrect),
                      const SizedBox(width: 4),
                      Text(
                        '${challenge.opponentName}  '
                        '${formatMs(challenge.questions[i].opponentTimeMs)}',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
