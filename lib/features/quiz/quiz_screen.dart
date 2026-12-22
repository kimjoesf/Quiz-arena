import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/quiz_question_repository.dart';
import 'preview/answer_widgets.dart';
import 'preview/preview_widgets.dart';
import 'quiz_config.dart';
import 'quiz_result.dart';
import 'quiz_view_model.dart';
import 'quiz_match_saver.dart';
import '../../core/errors/app_exception.dart';
import '../../core/services/speech_service.dart';
import '../../domain/progression.dart';

import '../../data/repositories/settings_repository.dart';
import '../auth/auth_view_model.dart';
import '../home/home_view_model.dart';
import '../profile/profile_view_model.dart';
import '../../data/repositories/match_repository.dart';
import '../../data/repositories/challenge_repository.dart';
import '../../data/repositories/leaderboard_repository.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.config, required this.onResults});
  final QuizConfig config;
  final ValueChanged<QuizResult> onResults;
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> with WidgetsBindingObserver {
  late final QuizViewModel vm;
  late final QuizMatchSaver saver;
  bool _resumeAfterLifecycle = false;
  bool _leaving = false;
  bool _confirmingQuit = false;
  bool completing = false;
  String? completionError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    saver = QuizMatchSaver(
      context.read<MatchRepository>(),
      context.read<AuthViewModel>().player!,
      challenges: context.read<ChallengeRepository>(),
      applyProgress: Progression.applyQuizResult,
    );
    vm = QuizViewModel(
      config: widget.config,
      saver: saver,
      onFeedbackEnd: next,
      speech: context.read<SpeechService>(),
      readAloud: context.read<SettingsRepository>().getSwitch(
        SettingKeys.readQuestionsAloud,
      ),
      questions: context.read<QuizQuestionRepository>(),
    );
    vm.load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_resumeAfterLifecycle) {
        _resumeAfterLifecycle = false;
        vm.resume();
      }
    } else if (!vm.paused) {
      _resumeAfterLifecycle = true;
      vm.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    vm.dispose();
    super.dispose();
  }

  Future<void> leave() async {
    if (_confirmingQuit || completing) return;
    _confirmingQuit = true;
    final alreadyPaused = vm.paused;
    vm.pause();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Leave quiz?'),
        content: const Text('Your unfinished game will not be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep playing'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    _confirmingQuit = false;
    if (confirmed == true) {
      setState(() => _leaving = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    } else if (!alreadyPaused) {
      vm.resume();
    }
  }

  Future<void> next() async {
    if (completing || vm.paused || _leaving) return;
    vm.next();
    if (vm.result == null) return;
    setState(() {
      completing = true;
      completionError = null;
    });
    try {
      await vm.saveResult();
      if (!mounted) return;
      try {
        final leaderboards = Provider.of<LeaderboardRepository>(
          context,
          listen: false,
        );
        final player = context.read<AuthViewModel>().player;
        if (player != null && !player.isGuest) {
          await leaderboards.syncPendingScores(
            context.read<MatchRepository>(),
            player: player,
          );
        }
      } on ProviderNotFoundException {
        // Standalone quiz widget tests omit LeaderboardRepository.
      } catch (_) {
        // Offline scores stay safely queued in pending_scores for later sync.
      }
      if (!mounted) return;
      await Future.wait([
        context.read<HomeViewModel>().load(),
        context.read<ProfileViewModel>().load(),
      ]);
      if (mounted) widget.onResults(vm.result!);
    } catch (e) {
      if (mounted) {
        setState(() {
          completing = false;
          completionError = e is AppException
              ? e.message
              : e is StateError
              ? e.message.toString()
              : 'Could not save your result. Tap Finish to retry.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: vm,
    builder: (context, _) {
      final s = context.spacing;
      final session = vm.session;
      return PopScope(
        canPop: _leaving,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !completing) leave();
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Quiz'),
            leading: IconButton(
              tooltip: 'Leave quiz',
              onPressed: completing ? null : leave,
              icon: const Icon(Icons.close),
            ),
            actions: [
              IconButton(
                tooltip: vm.paused ? 'Resume' : 'Pause',
                onPressed: completing
                    ? null
                    : () {
                        if (vm.paused) {
                          vm.resume();
                        } else {
                          vm.pause();
                        }
                      },
                icon: Icon(vm.paused ? Icons.play_arrow : Icons.pause),
              ),
            ],
          ),
          body: vm.loading
              ? const Center(child: CircularProgressIndicator())
              : vm.error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(vm.error!),
                      TextButton(
                        onPressed: vm.load,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : session == null
              ? const Center(child: Text('No questions available'))
              : vm.handover
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(s.lg),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Pass the device to ${vm.playerName}',
                          style: context.text.headlineSmall,
                        ),
                        SizedBox(height: s.md),
                        FilledButton(
                          onPressed: vm.paused ? null : vm.ready,
                          child: const Text('I am ready'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  key: ValueKey((vm.playerName, session.index)),
                  child: QuizContent(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LinearProgressIndicator(
                          value:
                              (session.index + (session.isAnswered ? 1 : 0)) /
                              session.questions.length,
                        ),
                        SizedBox(height: s.md),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: s.sm,
                          children: [
                            Text(
                              '${widget.config.mode == QuizMode.passPlay ? '${vm.playerName} - ' : ''}Question ${session.index + 1}/${session.questions.length}',
                              style: context.text.titleMedium,
                            ),
                            Text(
                              '${session.score} pts',
                              style: context.text.titleLarge,
                            ),
                            QuizCountdown(
                              fraction:
                                  vm.remaining.inMilliseconds /
                                  vm.rules.questionTime.inMilliseconds,
                              seconds: (vm.remaining.inMilliseconds / 1000)
                                  .ceil(),
                            ),
                          ],
                        ),
                        SizedBox(height: s.md),
                        Text(
                          '${widget.config.categoryName} - ${widget.config.difficulty}',
                          style: context.text.bodyMedium,
                        ),
                        SizedBox(height: s.md),
                        Card(
                          child: Padding(
                            padding: EdgeInsets.all(s.lg),
                            child: Text(
                              vm.paused ? 'Quiz paused' : session.current.text,
                              style: context.text.headlineSmall,
                            ),
                          ),
                        ),
                        SizedBox(height: s.md),
                        if (!vm.paused) ...[
                          if (session.isAnswered)
                            Text(
                              session.answers.last.isTimeout
                                  ? "Time's up!"
                                  : session.answers.last.isSkipped
                                  ? 'Skipped'
                                  : session.answers.last.isCorrect
                                  ? 'Correct! +${session.answers.last.points}'
                                  : 'Incorrect',
                              style: context.text.titleMedium,
                            ),
                          LayoutBuilder(
                            builder: (context, constraints) => Wrap(
                              spacing: s.sm,
                              runSpacing: s.sm,
                              children: [
                                for (
                                  var i = 0;
                                  i < session.current.options.length;
                                  i++
                                )
                                  SizedBox(
                                    width: context.isWide
                                        ? (constraints.maxWidth - s.sm) / 2
                                        : constraints.maxWidth,
                                    child: AnswerOption(
                                      letter: String.fromCharCode(65 + i),
                                      text: session.hiddenOptions.contains(i)
                                          ? 'Removed by 50/50'
                                          : session.current.options[i],
                                      state: session.isAnswered
                                          ? i == session.current.correctIndex
                                                ? AnswerState.correct
                                                : i ==
                                                      session
                                                          .answers
                                                          .last
                                                          .selectedIndex
                                                ? AnswerState.incorrect
                                                : AnswerState.disabled
                                          : session.hiddenOptions.contains(i)
                                          ? AnswerState.disabled
                                          : AnswerState.idle,
                                      onTap:
                                          session.isAnswered ||
                                              session.hiddenOptions.contains(i)
                                          ? null
                                          : () {
                                              vm.answer(i);
                                            },
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          SizedBox(height: s.md),
                          Wrap(
                            spacing: s.sm,
                            runSpacing: s.sm,
                            children: [
                              OutlinedButton(
                                onPressed:
                                    session.isAnswered || session.fiftyFiftyUsed
                                    ? null
                                    : vm.useFiftyFifty,
                                child: const Text('50/50'),
                              ),
                              OutlinedButton(
                                onPressed:
                                    session.isAnswered || session.skipUsed
                                    ? null
                                    : vm.skip,
                                child: const Text('Skip'),
                              ),
                            ],
                          ),
                          SizedBox(height: s.md),
                          IconButton(
                            tooltip: 'Read question aloud',
                            onPressed: vm.listening || session.isAnswered
                                ? null
                                : vm.readQuestion,
                            icon: const Icon(Icons.volume_up),
                          ),
                          if (context.read<SettingsRepository>().getSwitch(
                            SettingKeys.voiceAnswers,
                          ))
                            IconButton(
                              tooltip: 'Answer by voice',
                              onPressed: vm.listening || session.isAnswered
                                  ? null
                                  : vm.answerByVoice,
                              icon: Icon(
                                vm.listening ? Icons.hearing : Icons.mic,
                              ),
                            ),
                          if (vm.voiceMessage != null) Text(vm.voiceMessage!),
                          if (completionError != null)
                            Text(
                              completionError!,
                              style: context.text.bodyMedium?.copyWith(
                                color: context.colors.error,
                              ),
                            ),
                          if (session.isAnswered)
                            FilledButton(
                              onPressed: completing ? null : next,
                              child: Text(
                                completing
                                    ? 'Saving...'
                                    : session.index ==
                                          session.questions.length - 1
                                    ? 'Finish'
                                    : 'Next question',
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
        ),
      );
    },
  );
}
