import 'package:flutter/foundation.dart';

import '../../core/services/speech_service.dart';
import '../../domain/voice_parser.dart';

/// State for the voice buttons on "My packs": listening for a command and
/// reading the pack titles aloud.
class PackVoiceViewModel extends ChangeNotifier {
  final SpeechService speech;

  PackVoiceViewModel(this.speech);

  bool listening = false;
  bool reading = false;
  int _request = 0; // a newer request makes older results stale
  bool _disposed = false;

  /// Listens once. Gives the command that was said, or the problem to show.
  /// Returns null when the request was cancelled, so nothing should happen.
  Future<({PackCommand? command, String? problem})?> listen(
    List<String> titles,
  ) async {
    if (listening) return null;
    final request = ++_request;
    reading = false; // listening stops the reading
    listening = true;
    notifyListeners();

    final spoken = await speech.listen();
    if (_disposed || request != _request) return null;
    // listen() gives nothing both for silence and for a denied microphone.
    final allowed = spoken != null || await speech.hasMicrophonePermission;
    if (_disposed || request != _request) return null;
    listening = false;
    notifyListeners();

    if (spoken == null) {
      return (
        command: null,
        problem: allowed
            ? 'I did not hear anything. Voice input may not be available.'
            : 'The microphone is blocked. Allow it in your phone settings.',
      );
    }
    final command = VoiceParser.matchPackCommand(spoken, titles);
    if (command == null) {
      return (command: null, problem: 'Sorry, I did not understand "$spoken".');
    }
    if (command.action == PackAction.open && command.index == null) {
      return (command: null, problem: 'No single pack matches "$spoken".');
    }
    return (command: command, problem: null);
  }

  /// Reads the titles with the quiz's text-to-speech.
  /// Returns why it could not, or null.
  Future<String?> readTitles(List<String> titles) async {
    final request = ++_request;
    reading = true;
    notifyListeners();

    final spoken = await speech.speak('Your packs. ${titles.join('. ')}.');
    if (_disposed || request != _request) return null;
    reading = false;
    notifyListeners();
    return spoken ? null : 'Read aloud is not available on this device.';
  }

  /// Stops listening or reading. Does nothing when neither is happening, so
  /// it never cuts off the quiz's own speech.
  void stop() {
    if (!listening && !reading) return;
    _request++;
    listening = false;
    reading = false;
    speech.stop();
    notifyListeners();
  }

  @override
  void dispose() {
    if (listening || reading) speech.stop();
    _disposed = true;
    super.dispose();
  }
}
