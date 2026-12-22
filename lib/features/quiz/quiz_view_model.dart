import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/errors/app_exception.dart';
import '../../data/repositories/quiz_question_repository.dart';
import '../../domain/game_rules.dart';
import '../../core/services/speech_service.dart';
import '../../domain/voice_parser.dart';
import '../../domain/game_session.dart';
import 'quiz_config.dart';
import 'quiz_result.dart';
import 'quiz_match_saver.dart';
import '../../domain/validators.dart';

class QuizViewModel extends ChangeNotifier {
  QuizViewModel({
    required this.config,
    required this.questions,
    this.rules = const GameRules(),
    this.saver,
    this.onFeedbackEnd,
    this.speech,
    this.readAloud = false,
  });
  final QuizConfig config;
  final QuizQuestionRepository questions;
  final GameRules rules;
  final QuizMatchSaver? saver;
  Future<void> saveResult() async {
    if (result != null) await saver?.save(result!);
  }

  final SpeechService? speech;
  final bool readAloud;
  String? voiceMessage;
  bool listening = false;
  int _speechGeneration = 0;

  void _stopSpeech() {
    _speechGeneration++;
    listening = false;
    voiceMessage = null;
    speech?.stop();
  }

  Future<void> readQuestion() async {
    if (speech == null ||
        listening ||
        session == null ||
        loading ||
        paused ||
        handover ||
        session!.isAnswered) {
      return;
    }
    final generation = ++_speechGeneration;
    final question = session!.current;
    final text = StringBuffer(question.text);
    for (var i = 0; i < question.options.length; i++) {
      if (!session!.hiddenOptions.contains(i)) {
        text.write('. ${String.fromCharCode(65 + i)}. ${question.options[i]}');
      }
    }
    final available = await speech!.speak(text.toString());
    if (!_disposed && generation == _speechGeneration && !available) {
      voiceMessage = 'Read aloud is not available on this device.';
      notifyListeners();
    }
  }

  Future<void> answerByVoice() async {
    final session = this.session;
    if (speech == null ||
        listening ||
        session == null ||
        session.isAnswered ||
        paused ||
        handover ||
        loading) {
      return;
    }
    final generation = ++_speechGeneration;
    final index = session.index;
    listening = true;
    voiceMessage = 'Listening...';
    notifyListeners();
    final spoken = await speech!.listen();
    if (_disposed || generation != _speechGeneration) return;
    listening = false;
    if (generation != _speechGeneration ||
        this.session != session ||
        session.index != index ||
        session.isAnswered ||
        paused) {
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
      voiceMessage = 'No clear answer heard. Try again or tap an option.';
      notifyListeners();
    } else {
      this.answer(answer);
    }
  }

  GameSession? session;
  bool loading = true;
  String? error;
  bool paused = false;
  bool handover = false;
  QuizResult? result;
  final VoidCallback? onFeedbackEnd;
  Timer? _timer;

  void _showFeedback() {
    _stopTimer();
    _stopSpeech();
    _timer = Timer(rules.feedbackDelay, onFeedbackEnd ?? next);
    notifyListeners();
  }

  final Stopwatch _clock = Stopwatch();
  Duration _budget = Duration.zero;
  bool _disposed = false;
  int _generation = 0;
  Duration get remaining {
    final ms = (_budget - _clock.elapsed).inMilliseconds;
    return Duration(
      milliseconds: ms.clamp(0, rules.questionTime.inMilliseconds),
    );
  }

  int _playerIndex = 0;
  final List<PlayerResult> _players = [];
  String get playerName => config.mode == QuizMode.passPlay
      ? config.playerNames[_playerIndex]
      : 'You';
  void ready() {
    if (!handover) return;
    handover = false;
    _startTimer();
    notifyListeners();
  }

  Future<void> load() async {
    final generation = ++_generation;
    _stopTimer();
    loading = true;
    error = null;
    notifyListeners();
    try {
      await saver?.checkCanPlay(config);
      final list = config.questions.isNotEmpty
          ? config.questions
          : await questions.load(
              categoryId: config.category.id,
              difficulty: config.difficulty,
              amount: config.amount,
            );
      QuizQuestionRepository.validate(list);
      if (_disposed || generation != _generation) return;
      if (config.mode == QuizMode.passPlay &&
          (config.playerNames.length < 2 || config.playerNames.length > 4)) {
        throw const AppException('Pass & Play needs 2-4 players.');
      }
      if (config.mode == QuizMode.passPlay &&
          Validators.playerNames(config.playerNames) != null) {
        throw const AppException('Enter 2-4 different player names.');
      }
      _players.clear();
      _playerIndex = 0;
      handover = config.mode == QuizMode.passPlay;
      session = GameSession(list, rules: rules)..start();
      result = null;
      _startTimer();
    } catch (e) {
      if (!_disposed && generation == _generation) {
        error = e is AppException
            ? e.message
            : 'The quiz could not be loaded. Please try again.';
      }
    } finally {
      if (!_disposed && generation == _generation) {
        loading = false;
        if (readAloud && error == null) readQuestion();
        notifyListeners();
      }
    }
  }

  void _startTimer() {
    _stopTimer();
    _budget = rules.questionTime;
    _clock.reset();
    if (paused || handover) return;
    _runCountdown();
  }

  void _runCountdown() {
    if (readAloud && !loading) readQuestion();
    _clock.start();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (remaining == Duration.zero) {
        answer(null, timeout: true);
      } else {
        notifyListeners();
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
    _clock.stop();
  }

  void answer(int? index, {bool timeout = false}) {
    if (_disposed || loading || paused || handover || session == null) return;
    final left = remaining;
    final expired = left == Duration.zero;
    if (session!.answer(
      expired ? null : index,
      left,
      timeout: timeout || expired,
    )) {
      _showFeedback();
    }
  }

  void useFiftyFifty() {
    if (paused || handover || session == null || loading) return;
    if (remaining == Duration.zero) {
      answer(null, timeout: true);
      return;
    }
    if (session!.useFiftyFifty()) {
      _stopSpeech();
      notifyListeners();
    }
  }

  void skip() {
    if (paused || handover || session == null || loading) return;
    if (remaining == Duration.zero) {
      answer(null, timeout: true);
      return;
    }
    if (session!.skip(remaining)) {
      _showFeedback();
    }
  }

  void next() {
    if (session == null ||
        paused ||
        handover ||
        !session!.isAnswered ||
        result != null) {
      return;
    }
    _stopTimer();
    session!.next();
    if (session!.state == GameState.finished) {
      _stopTimer();
      _players.add(
        PlayerResult(
          name: playerName,
          answers: session!.answers,
          bestStreak: session!.bestStreak,
        ),
      );
      if (config.mode == QuizMode.passPlay &&
          _playerIndex + 1 < config.playerNames.length) {
        _playerIndex++;
        handover = true;
        session = GameSession(session!.questions, rules: rules)..start();
        _startTimer();
      } else {
        _players.sort((a, b) {
          final score = b.score.compareTo(a.score);
          if (score != 0) return score;
          final correct = b.correct.compareTo(a.correct);
          if (correct != 0) return correct;
          return a.durationMs.compareTo(b.durationMs);
        });
        result = QuizResult(config: config, players: _players);
      }
    } else if (!session!.isAnswered) {
      _startTimer();
    }
    notifyListeners();
  }

  void pause() {
    if (paused) return;
    _budget = remaining;
    _clock.reset();
    _stopTimer();
    _stopSpeech();
    paused = true;
    notifyListeners();
  }

  void resume() {
    if (!paused) return;
    paused = false;
    if (session != null && result == null && !handover && !loading) {
      if (session!.isAnswered) {
        _showFeedback();
        return;
      }
      _runCountdown();
    }
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _stopSpeech();
    _generation++;
    _stopTimer();
    super.dispose();
  }
}
