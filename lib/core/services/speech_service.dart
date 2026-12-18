import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_tts/flutter_tts.dart';

// Speech recognition for voice commands (Member 2 extends it for answers).
class SpeechService {
  late final SpeechToText _speech = SpeechToText();
  FlutterTts? _tts;
  Future<bool> speak(String text) async {
    await stop();
    final generation = ++_generation;
    try {
      final tts = _tts ??= FlutterTts();
      await tts.stop();
      await tts.awaitSpeakCompletion(true);
      if (generation != _generation) return false;
      await tts.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }

  Completer<String?>? _pending;
  bool _recognitionStarted = false;
  int _generation = 0;
  Future<void> stop() async {
    _generation++;
    final pending = _pending;
    if (pending != null && !pending.isCompleted) pending.complete(null);
    if (_recognitionStarted) {
      try {
        await _speech.cancel();
      } catch (_) {}
    }
    try {
      await _tts?.stop();
    } catch (_) {}
  }

  /// One recognition request at a time. Late results after stop are ignored.
  Future<String?> listen() async {
    if (_pending != null) return null;
    final generation = ++_generation;
    final done = Completer<String?>();
    _pending = done;
    try {
      await _tts?.stop();
      final available = await _speech.initialize(
        onError: (_) {
          if (!done.isCompleted) done.complete(null);
        },
      );
      _recognitionStarted = available;
      if (!available || generation != _generation) return null;
      await _speech.listen(
        onResult: (result) {
          if (generation == _generation &&
              result.finalResult &&
              !done.isCompleted) {
            done.complete(result.recognizedWords);
          }
        },
      );
      return await done.future.timeout(
        const Duration(seconds: 7),
        onTimeout: () => null,
      );
    } catch (_) {
      return null;
    } finally {
      if (_pending == done) {
        _pending = null;
        if (_recognitionStarted) {
          try {
            await _speech.cancel();
          } catch (_) {}
        }
      }
    }
  }
}
