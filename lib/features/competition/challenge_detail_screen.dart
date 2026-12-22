import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/category.dart';
import '../quiz/quiz_config.dart';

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
                onPressed: vm.load,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }
    final challenge = vm.challenge;
    if (challenge == null) {
      return const Center(child: Text('This challenge could not be found.'));
    }

    final expired =
        challenge.createdAt != null &&
        DateTime.now().isAfter(
          challenge.createdAt!.add(const Duration(days: 7)),
        );
    if (!challenge.hasMyResult &&
        challenge.status != ChallengeStatus.declined) {
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: expired || challenge.playableQuestions.isEmpty
                  ? null
                  : () async {
                      await context.push(
                        '/quiz',
                        extra: QuizConfig(
                          mode: QuizMode.challenge,
                          category: Category(
                            id: 'challenge',
                            name: challenge.category,
                          ),
                          difficulty: challenge.difficulty,
                          amount: challenge.playableQuestions.length,
                          challengeId: challenge.id,
                          questions: challenge.playableQuestions,
                        ),
                      );
                      if (!context.mounted) return;
                      await vm.load();
                    },
              child: Text(
                expired
                    ? 'Challenge expired'
                    : challenge.playableQuestions.isEmpty
                    ? 'No playable questions supplied'
                    : 'Play challenge',
              ),
            ),
          ),
          Expanded(child: _detail(context, vm, challenge)),
        ],
      );
    }
    return _detail(context, vm, challenge);
  }

  Widget _detail(
    BuildContext context,
    ChallengeDetailViewModel vm,
    Challenge challenge,
  ) {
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
