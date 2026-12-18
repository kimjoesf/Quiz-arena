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
import '../../domain/voice_parser.dart';
import '../../data/repositories/settings_repository.dart';
import '../auth/auth_view_model.dart';
import '../home/home_view_model.dart';
import '../profile/profile_view_model.dart';
import '../../data/repositories/match_repository.dart';
import '../../data/repositories/challenge_repository.dart';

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
  late final SpeechService speech;
  String? voiceMessage;
  bool listening = false;
  int _speechGeneration = 0;
  bool _resumeAfterLifecycle = false;
  bool _leaving = false;
  bool _confirmingQuit = false;
  bool completing = false;
  String? completionError;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    speech = context.read<SpeechService>();
    saver = QuizMatchSaver(
      context.read<MatchRepository>(),
      context.read<AuthViewModel>().player!,
      challenges: context.read<ChallengeRepository>(),
    );
    vm = QuizViewModel(
      config: widget.config,
      saver: saver,
      questions: context.read<QuizQuestionRepository>(),
    );
    load();
  }

  Future<void> load() async {
    await vm.load();
    if (mounted) autoRead();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_resumeAfterLifecycle) {
        _resumeAfterLifecycle = false;
        vm.resume();
      }
    } else if (!vm.paused) {
      _speechGeneration++;
      speech.stop();
      _resumeAfterLifecycle = true;
      vm.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _speechGeneration++;
    speech.stop();
    vm.dispose();
    super.dispose();
  }

  Future<void> leave() async {
    if (_confirmingQuit || completing) return;
    _confirmingQuit = true;
    _speechGeneration++;
    speech.stop();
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
    if (completing) return;
    setState(() {
      completing = true;
      voiceMessage = null;
    });
    _speechGeneration++;
    await speech.stop();
    if (!mounted) return;
    vm.next();
    if (vm.result == null) {
      setState(() => completing = false);
      autoRead();
      return;
    }
    setState(() => completing = true);
    try {
      await vm.saveResult();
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

  void autoRead() {
    if (context.read<SettingsRepository>().getSwitch(
          SettingKeys.readQuestionsAloud,
        ) &&
        !vm.handover) {
      readQuestion();
    }
  }

  Future<void> readQuestion() async {
    if (vm.session == null ||
        vm.loading ||
        vm.paused ||
        vm.handover ||
        vm.session!.isAnswered) {
      return;
    }
    final generation = ++_speechGeneration;
    final question = vm.session!.current;
    final text = StringBuffer(question.text);
    for (var i = 0; i < question.options.length; i++) {
      if (!vm.session!.hiddenOptions.contains(i)) {
        text.write('. ${String.fromCharCode(65 + i)}. ${question.options[i]}');
      }
    }
    final available = await speech.speak(text.toString());
    if (mounted && generation == _speechGeneration && !available) {
      setState(
        () => voiceMessage = 'Read aloud is not available on this device.',
      );
    }
  }

  Future<void> answerByVoice() async {
    final session = vm.session;
    if (listening ||
        session == null ||
        session.isAnswered ||
        vm.paused ||
        vm.handover ||
        vm.loading) {
      return;
    }
    final generation = ++_speechGeneration;
    final index = session.index;
    setState(() {
      listening = true;
      voiceMessage = 'Listening...';
    });
    final spoken = await speech.listen();
    if (!mounted) return;
    setState(() => listening = false);
    if (generation != _speechGeneration ||
        vm.session != session ||
        session.index != index ||
        session.isAnswered ||
        vm.paused) {
      return;
    }
    final answer = spoken == null
        ? null
        : VoiceParser.matchAnswer(
            spoken,
            session.current.options,
            hidden: session.hiddenOptions,
          );
    if (answer == null) {
      setState(
        () =>
            voiceMessage = 'No clear answer heard. Try again or tap an option.',
      );
    } else {
      setState(() => voiceMessage = spoken);
      vm.answer(answer);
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
                onPressed: () {
                  _speechGeneration++;
                  speech.stop();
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
                      TextButton(onPressed: load, child: const Text('Retry')),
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
                          onPressed: vm.paused
                              ? null
                              : () {
                                  vm.ready();
                                  autoRead();
                                },
                          child: const Text('I am ready'),
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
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
                                              _speechGeneration++;
                                              speech.stop();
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
                                    : () {
                                        _speechGeneration++;
                                        speech.stop();
                                        vm.useFiftyFifty();
                                      },
                                child: const Text('50/50'),
                              ),
                              OutlinedButton(
                                onPressed:
                                    session.isAnswered || session.skipUsed
                                    ? null
                                    : () {
                                        _speechGeneration++;
                                        speech.stop();
                                        vm.skip();
                                      },
                                child: const Text('Skip'),
                              ),
                            ],
                          ),
                          SizedBox(height: s.md),
                          IconButton(
                            tooltip: 'Read question aloud',
                            onPressed: listening ? null : readQuestion,
                            icon: const Icon(Icons.volume_up),
                          ),
                          if (context.read<SettingsRepository>().getSwitch(
                            SettingKeys.voiceAnswers,
                          ))
                            IconButton(
                              tooltip: 'Answer by voice',
                              onPressed: listening || session.isAnswered
                                  ? null
                                  : answerByVoice,
                              icon: Icon(listening ? Icons.hearing : Icons.mic),
                            ),
                          if (voiceMessage != null) Text(voiceMessage!),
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
                                session.index == session.questions.length - 1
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
