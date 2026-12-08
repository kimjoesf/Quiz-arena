import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class QuizCountdown extends StatelessWidget {
  const QuizCountdown({
    super.key,
    required this.fraction,
    required this.seconds,
  });
  final double fraction;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    final urgent = fraction < 0.25;
    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: fraction,
            strokeWidth: 5,
            color: urgent ? context.colors.error : context.colors.primary,
            backgroundColor: context.colors.outlineVariant,
          ),
          Text('$seconds', style: context.text.titleMedium),
        ],
      ),
    );
  }
}

enum AnswerState { idle, correct, incorrect, disabled }

class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.letter,
    required this.text,
    required this.state,
    required this.onTap,
  });
  final String letter;
  final String text;
  final AnswerState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final quiz = context.quizColors;
    final s = context.spacing;
    final accent = switch (state) {
      AnswerState.correct => quiz.success,
      AnswerState.incorrect => colors.error,
      _ => colors.outlineVariant,
    };
    final icon = switch (state) {
      AnswerState.correct => Icon(Icons.check_circle, color: quiz.success),
      AnswerState.incorrect => Icon(Icons.cancel, color: colors.error),
      _ => null,
    };
    return Opacity(
      opacity: state == AnswerState.disabled ? 0.45 : 1,
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(s.radius),
          side: BorderSide(
            color: accent,
            width: state == AnswerState.idle || state == AnswerState.disabled
                ? 1
                : 2,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: s.md, vertical: s.sm),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: colors.primary.withValues(alpha: 0.15),
                    child: Text(letter, style: context.text.labelLarge),
                  ),
                  SizedBox(width: s.md),
                  Expanded(child: Text(text, style: context.text.bodyLarge)),
                  ?icon,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
