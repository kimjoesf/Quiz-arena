import 'package:flutter/material.dart';

import 'features/quiz/preview/quiz_preview_theme.dart';
import 'features/quiz/preview/sample_results.dart';
import 'features/quiz/quiz_config.dart';
import 'features/quiz/quiz_screen.dart';
import 'features/quiz/results_screen.dart';
import 'features/quiz/setup_screen.dart';

// Independent MS1 entry point while other members build app-level dependencies.
void main() => runApp(const Member2PreviewApp());

class Member2PreviewApp extends StatefulWidget {
  const Member2PreviewApp({super.key});
  @override
  State<Member2PreviewApp> createState() => _Member2PreviewAppState();
}

class _Member2PreviewAppState extends State<Member2PreviewApp> {
  ThemeMode mode = ThemeMode.light;

  void _openQuiz(
    BuildContext context,
    QuizConfig config, {
    bool replace = false,
  }) {
    final route = MaterialPageRoute<void>(
      builder: (quizContext) => QuizScreen(
        config: config,
        onResults: () => Navigator.of(quizContext).pushReplacement(
          MaterialPageRoute<void>(
            builder: (resultContext) => ResultsScreen(
              result: QuizResult.sample(config),
              onReplay: () => _openQuiz(resultContext, config, replace: true),
              onSetup: () => Navigator.of(resultContext).popUntil(
                (route) =>
                    route.settings.name == '/member2/setup' || route.isFirst,
              ),
            ),
          ),
        ),
      ),
    );
    if (replace) {
      Navigator.of(context).pushReplacement(route);
    } else {
      Navigator.of(context).push(route);
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Quiz Arena - Member 2 MS1',
    debugShowCheckedModeBanner: false,
    theme: QuizPreviewTheme.light,
    darkTheme: QuizPreviewTheme.dark,
    themeMode: mode,
    home: Builder(
      builder: (context) => Scaffold(
        appBar: AppBar(
          title: const Text('Quiz Arena'),
          actions: [
            IconButton(
              tooltip: 'Switch theme',
              icon: Icon(
                mode == ThemeMode.light ? Icons.dark_mode : Icons.light_mode,
              ),
              onPressed: () => setState(() {
                mode = mode == ThemeMode.light
                    ? ThemeMode.dark
                    : ThemeMode.light;
              }),
            ),
          ],
        ),
        body: QuizContentMenu(
          onOpen: (quizMode) => Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: '/member2/setup'),
              builder: (_) => SetupScreen(
                mode: quizMode,
                onStart: (config) => _openQuiz(context, config),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class QuizContentMenu extends StatelessWidget {
  const QuizContentMenu({super.key, required this.onOpen});
  final ValueChanged<QuizMode> onOpen;
  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.all(context.spacing.md),
    children: [
      Text('Member 2 - Milestone 1', style: context.text.headlineSmall),
      Text(
        'Layout preview with local sample content',
        style: context.text.bodyMedium,
      ),
      for (final entry in const {
        QuizMode.solo: 'Solo Quiz',
        QuizMode.passPlay: 'Pass & Play',
        QuizMode.challenge: 'Challenge a Friend',
      }.entries)
        Padding(
          padding: EdgeInsets.only(top: context.spacing.md),
          child: FilledButton(
            onPressed: () => onOpen(entry.key),
            child: Text(entry.value),
          ),
        ),
    ],
  );
}
