import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/services/speech_service.dart';
import '../../data/repositories/settings_repository.dart';
import '../../domain/voice_parser.dart';
import 'pack_voice_view_model.dart';
import 'packs_view_model.dart';

/// The app bar buttons for voice on "My packs". Each one is shown only when
/// its switch is on in Settings.
class PackVoiceButtons extends StatelessWidget {
  const PackVoiceButtons({super.key});

  @override
  Widget build(BuildContext context) {
    final packs = context.watch<PacksViewModel>();
    final canListen = packs.settings.getSwitch(SettingKeys.voiceAnswers);
    final canRead = packs.settings.getSwitch(SettingKeys.readQuestionsAloud);
    if ((!canListen && !canRead) ||
        packs.isLoading ||
        packs.errorMessage != null) {
      return const SizedBox.shrink();
    }
    return ChangeNotifierProvider(
      create: (context) => PackVoiceViewModel(context.read<SpeechService>()),
      child: _Buttons(canListen: canListen, canRead: canRead),
    );
  }
}

/// The two buttons. Stateful so it can react to the screen being covered.
class _Buttons extends StatefulWidget {
  final bool canListen;
  final bool canRead;

  const _Buttons({required this.canListen, required this.canRead});

  @override
  State<_Buttons> createState() => _ButtonsState();
}

class _ButtonsState extends State<_Buttons> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Stop talking or listening when another screen covers this one.
    if (ModalRoute.of(context)?.isCurrent == false) {
      final voice = context.read<PackVoiceViewModel>();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) voice.stop();
      });
    }
  }

  /// Listens for one command and does what it asks.
  Future<void> _listen() async {
    final voice = context.read<PackVoiceViewModel>();
    final packs = context.read<PacksViewModel>().packs;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    final listening = messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Listening... say "new pack", "shared packs" or "open" and a name',
        ),
      ),
    );
    final result = await voice.listen([for (final pack in packs) pack.title]);
    listening.close();
    if (result == null || !mounted) return;

    final command = result.command;
    if (command == null) {
      messenger.showSnackBar(SnackBar(content: Text(result.problem!)));
      return;
    }
    switch (command.action) {
      case PackAction.newPack:
        router.push('/packs/edit');
      case PackAction.sharedPacks:
        router.push('/packs/shared');
      case PackAction.open:
        router.push('/packs/edit', extra: packs[command.index!]);
    }
  }

  /// Reads the titles aloud and reports it if the device cannot.
  Future<void> _read() async {
    final voice = context.read<PackVoiceViewModel>();
    final packs = context.read<PacksViewModel>().packs;
    final messenger = ScaffoldMessenger.of(context);

    final problem = await voice.readTitles([
      for (final pack in packs) pack.title,
    ]);
    if (problem != null && mounted) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<PackVoiceViewModel>();
    final hasPacks = !context.watch<PacksViewModel>().isEmpty;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.canListen)
          IconButton(
            tooltip: 'Voice command',
            icon: Icon(voice.listening ? Icons.hearing : Icons.mic),
            onPressed: voice.listening ? null : _listen,
          ),
        if (widget.canRead && hasPacks)
          IconButton(
            tooltip: voice.reading ? 'Stop reading' : 'Read pack titles aloud',
            icon: Icon(voice.reading ? Icons.stop : Icons.volume_up),
            onPressed: voice.listening
                ? null
                : voice.reading
                ? voice.stop
                : _read,
          ),
      ],
    );
  }
}
