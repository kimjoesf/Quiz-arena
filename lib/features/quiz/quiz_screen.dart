import 'package:flutter/material.dart';

import 'preview/answer_widgets.dart';
import 'preview/preview_widgets.dart';
import '../../core/theme/app_theme.dart';
import 'quiz_config.dart';

// MS1 presentation state only. The real timer/scoring engine is added later.
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.config, required this.onResults});
  final QuizConfig config;
  final VoidCallback onResults;
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int? selected;
  bool fiftyFifty = false;
  bool skipped = false;
  bool paused = false;
  bool handover = false;
  static const options = ['Mars', 'Venus', 'Jupiter', 'Saturn'];

  @override
  void initState() {
    super.initState();
    handover = widget.config.mode == QuizMode.passPlay;
  }

  Future<bool> _confirmQuit() async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Leave quiz?'),
          content: const Text(
            'Return to setup and leave this question preview?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep playing'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Leave'),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _leave() async {
    if (await _confirmQuit() && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.spacing;
    final answered = selected != null || skipped;
    final blocked = answered || paused;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Quiz'),
          leading: IconButton(
            tooltip: 'Leave quiz',
            onPressed: _leave,
            icon: const Icon(Icons.close),
          ),
          actions: [
            IconButton(
              tooltip: paused ? 'Resume' : 'Pause',
              onPressed: () => setState(() => paused = !paused),
              icon: Icon(paused ? Icons.play_arrow : Icons.pause),
            ),
          ],
        ),
        body: SingleChildScrollView(
          child: QuizContent(
            child: handover
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.people_alt_outlined,
                        size: 64,
                        color: context.colors.primary,
                      ),
                      SizedBox(height: s.md),
                      Text(
                        'Pass the device to ${widget.config.playerNames.first}',
                        style: context.text.headlineSmall,
                      ),
                      SizedBox(height: s.md),
                      FilledButton(
                        onPressed: () => setState(() => handover = false),
                        child: const Text('I am ready'),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LinearProgressIndicator(value: 1 / widget.config.amount),
                      SizedBox(height: s.md),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: s.md,
                        runSpacing: s.sm,
                        children: [
                          Text(
                            'Question 1/${widget.config.amount}',
                            style: context.text.titleMedium,
                          ),
                          Text('0 pts', style: context.text.titleLarge),
                          const QuizCountdown(fraction: 0.7, seconds: 14),
                        ],
                      ),
                      SizedBox(height: s.sm),
                      Wrap(
                        spacing: s.sm,
                        children: [
                          Chip(label: Text(widget.config.categoryName)),
                          Chip(label: Text(widget.config.difficulty)),
                        ],
                      ),
                      SizedBox(height: s.md),
                      Card(
                        child: Padding(
                          padding: EdgeInsets.all(s.lg),
                          child: Text(
                            paused
                                ? 'Quiz paused'
                                : 'Which planet is known as the Red Planet?',
                            style: context.text.headlineSmall,
                          ),
                        ),
                      ),
                      SizedBox(height: s.md),
                      if (!paused) ...[
                        if (answered)
                          Padding(
                            padding: EdgeInsets.only(bottom: s.sm),
                            child: Text(
                              skipped
                                  ? 'Skipped'
                                  : selected == 0
                                  ? 'Correct!'
                                  : 'Incorrect. The answer is Mars.',
                              style: context.text.titleMedium?.copyWith(
                                color: selected == 0
                                    ? context.quizColors.success
                                    : context.colors.error,
                              ),
                            ),
                          ),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final width = context.isWide
                                ? (constraints.maxWidth - s.sm) / 2
                                : constraints.maxWidth;
                            return Wrap(
                              spacing: s.sm,
                              runSpacing: s.sm,
                              children: [
                                for (var i = 0; i < options.length; i++)
                                  SizedBox(
                                    width: width,
                                    child: AnswerOption(
                                      letter: String.fromCharCode(65 + i),
                                      text: options[i],
                                      state: answered && i == 0
                                          ? AnswerState.correct
                                          : selected == i
                                          ? AnswerState.incorrect
                                          : answered || (fiftyFifty && i > 1)
                                          ? AnswerState.disabled
                                          : AnswerState.idle,
                                      onTap: blocked || (fiftyFifty && i > 1)
                                          ? null
                                          : () => setState(() => selected = i),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                      SizedBox(height: s.md),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: s.sm,
                        runSpacing: s.sm,
                        children: [
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(120, 48),
                            ),
                            onPressed: blocked || fiftyFifty
                                ? null
                                : () => setState(() => fiftyFifty = true),
                            icon: const Icon(Icons.filter_2_rounded),
                            label: const Text('50/50'),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(120, 48),
                            ),
                            onPressed: blocked
                                ? null
                                : () => setState(() => skipped = true),
                            icon: const Icon(Icons.skip_next_rounded),
                            label: const Text('Skip'),
                          ),
                          const PreviewVoiceButton(readAloud: true),
                          const PreviewVoiceButton(),
                        ],
                      ),
                      SizedBox(height: s.lg),
                      FilledButton(
                        onPressed: widget.onResults,
                        child: const Text('View sample results'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
