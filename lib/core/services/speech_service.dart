import 'dart:async';

import 'package:speech_to_text/speech_to_text.dart';

// Speech recognition for voice commands (Member 2 extends it for answers).
class SpeechService {
  final SpeechToText _speech = SpeechToText();

  /// Listens once and returns what the user said,
  /// or null when the microphone is not available.
  Future<String?> listen() async {
    final available = await _speech.initialize();
    if (!available) return null;
    final done = Completer<String?>();
    await _speech.listen(
      onResult: (result) {
        if (result.finalResult && !done.isCompleted) {
          done.complete(result.recognizedWords);
        }
      },
    );
    return done.future.timeout(
      const Duration(seconds: 7),
      onTimeout: () => null,
    );
  }
}
