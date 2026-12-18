import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../core/errors/app_exception.dart';
import '../../data/repositories/quiz_question_repository.dart';
import '../../domain/game_rules.dart';
import '../../domain/game_session.dart';
import 'quiz_config.dart';
import 'quiz_result.dart';

class QuizViewModel extends ChangeNotifier {
  QuizViewModel({required this.config, required this.questions, this.rules = const GameRules()});
  final QuizConfig config;
  final QuizQuestionRepository questions;
  final GameRules rules;
  GameSession? session;
  bool loading = true;
  String? error;
  bool paused = false;
  bool handover = false;
  QuizResult? result;
  Timer? _timer;
  final Stopwatch _clock = Stopwatch();
  Duration _budget = Duration.zero;
  bool _disposed = false;
  int _generation = 0;
  Duration get remaining {
    final ms = (_budget - _clock.elapsed).inMilliseconds;
    return Duration(milliseconds: ms.clamp(0, rules.questionTime.inMilliseconds));
  }
  String get playerName => 'You';
  Future<void> load() async {
    final generation = ++_generation;
    _stopTimer(); loading = true; error = null; notifyListeners();
    try {
      final list = config.questions.isNotEmpty ? config.questions : await questions.load(
        categoryId: config.category.id, difficulty: config.difficulty, amount: config.amount);
      QuizQuestionRepository.validate(list);
      if (_disposed || generation != _generation) return;
      session = GameSession(list, rules: rules)..start();
      result = null; _startTimer();
    } catch (e) {
      if (!_disposed && generation == _generation) {
        error = e is AppException ? e.message : 'The quiz could not be loaded. Please try again.';
      }
    } finally {
      if (!_disposed && generation == _generation) { loading = false; notifyListeners(); }
    }
  }
  void _startTimer() {
    _stopTimer(); _budget = rules.questionTime; _clock.reset();
    if (paused || handover) return;
    _clock.start();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (remaining == Duration.zero) { answer(null, timeout: true); }
      else { notifyListeners(); }
    });
  }
  void _stopTimer() { _timer?.cancel(); _timer = null; _clock.stop(); }
  void answer(int? index, {bool timeout = false}) {
    if (_disposed || loading || paused || handover || session == null) return;
    if (session!.answer(index, remaining, timeout: timeout)) { _stopTimer(); notifyListeners(); }
  }
  void useFiftyFifty() {
    if (paused || handover || session == null || loading) return;
    if (session!.useFiftyFifty()) notifyListeners();
  }
  void skip() {
    if (paused || handover || session == null || loading) return;
    if (session!.skip(remaining)) { _stopTimer(); notifyListeners(); }
  }
  void next() {
    if (session == null || paused || handover || !session!.isAnswered || result != null) return;
    session!.next();
    if (session!.state == GameState.finished) {
      _stopTimer();
      result = QuizResult(config: config, players: [PlayerResult(name: playerName,
        answers: session!.answers, bestStreak: session!.bestStreak)]);
    } else if (!session!.isAnswered) { _startTimer(); }
    notifyListeners();
  }
  void pause() {
    if (paused) return;
    _budget = remaining; _clock.reset(); _stopTimer(); paused = true; notifyListeners();
  }
  void resume() {
    if (!paused) return;
    paused = false;
    if (session != null && !session!.isAnswered && result == null && !handover) {
      _clock.start();
      _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        if (remaining == Duration.zero) { answer(null, timeout: true); } else { notifyListeners(); }
      });
    }
    notifyListeners();
  }
  @override
  void notifyListeners() { if (!_disposed) super.notifyListeners(); }
  @override
  void dispose() { _disposed = true; _generation++; _stopTimer(); super.dispose(); }
}
