import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/route_names.dart';
import '../../core/services/speech_service.dart';
import '../../data/models/challenge.dart';
import '../../data/repositories/challenge_repository.dart';
import '../shared/widgets.dart';
import 'challenge_detail_screen.dart';
import 'challenge_detail_view_model.dart';
import 'challenges_view_model.dart';
import 'widgets/challenge_widgets.dart';
import 'widgets/create_challenge_sheet.dart';

bool _hasSpeech(BuildContext context) {
  try {
    Provider.of<SpeechService>(context, listen: false);
    return true;
  } on ProviderNotFoundException {
    return false;
  }
}

/// Received and sent challenges, plus the "Challenge a friend" action.
/// Phones open a challenge on its own screen. Wide screens show the selected
/// challenge next to the list.
class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChallengesViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Arena challenges'),
        actions: [
          if (_hasSpeech(context)) const VoiceCommandButton(),
          IconButton(
            tooltip: 'Refresh challenges',
            icon: const Icon(Icons.refresh),
            onPressed: vm.isLoading ? null : vm.refresh,
          ),
        ],
      ),
      floatingActionButton: vm.requiresSignIn
          ? null
          : FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('Challenge a friend'),
              onPressed: () => showCreateChallengeSheet(
                context,
                onSend:
                    ({
                      required opponentName,
                      required category,
                      required difficulty,
                      required questionCount,
                    }) => vm.sendChallenge(
                      opponentName: opponentName,
                      category: category,
                      difficulty: difficulty,
                      questionCount: questionCount,
                    ),
              ),
            ),
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator())
          : vm.requiresSignIn
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline, size: 48),
                    SizedBox(height: 12),
                    Text(
                      'Sign in to send and receive friend challenges.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          : vm.errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(vm.errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(160, 48),
                      ),
                      onPressed: vm.refresh,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 600) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 4,
                        child: _ChallengeList(vm: vm, wide: true),
                      ),
                      const VerticalDivider(width: 1),
                      Expanded(flex: 6, child: _SelectedDetail(vm: vm)),
                    ],
                  );
                }
                return _ChallengeList(vm: vm, wide: false);
              },
            ),
    );
  }
}

/// The Received/Sent switch and the list of challenges for the chosen tab.
class _ChallengeList extends StatelessWidget {
  final ChallengesViewModel vm;
  final bool wide;

  const _ChallengeList({required this.vm, required this.wide});

  @override
  Widget build(BuildContext context) {
    final items = vm.visible;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SegmentedButton<ChallengeDirection>(
            segments: const [
              ButtonSegment(
                value: ChallengeDirection.received,
                label: Text('Received'),
                icon: Icon(Icons.inbox),
              ),
              ButtonSegment(
                value: ChallengeDirection.sent,
                label: Text('Sent'),
                icon: Icon(Icons.send),
              ),
            ],
            selected: {vm.direction},
            onSelectionChanged: (selection) => vm.setDirection(selection.first),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: vm.refresh,
            child: items.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 100),
                      Center(
                        child: Text(
                          vm.direction == ChallengeDirection.received
                              ? 'No challenges received yet.'
                              : 'You have not sent any challenges yet.',
                        ),
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    children: [
                      for (final challenge in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ChallengeCard(
                            challenge: challenge,
                            isSelected: wide && vm.selectedId == challenge.id,
                            onTap: () => _open(context, challenge.id),
                            onAccept:
                                challenge.direction ==
                                        ChallengeDirection.received &&
                                    challenge.status == ChallengeStatus.pending
                                ? () => vm.accept(challenge.id)
                                : null,
                            onDecline:
                                challenge.direction ==
                                        ChallengeDirection.received &&
                                    challenge.status == ChallengeStatus.pending
                                ? () => vm.decline(challenge.id)
                                : null,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  void _open(BuildContext context, String id) {
    if (wide) {
      vm.select(id);
    } else {
      context.push(RouteNames.challengeDetail(id));
    }
  }
}

/// Right-hand pane on wide screens. Recreated per selection so each
/// challenge loads its own detail.
class _SelectedDetail extends StatelessWidget {
  final ChallengesViewModel vm;

  const _SelectedDetail({required this.vm});

  @override
  Widget build(BuildContext context) {
    final id = vm.selectedId;
    if (id == null) {
      return const Center(
        child: Text('Select a challenge to see the details.'),
      );
    }
    return ChangeNotifierProvider(
      key: ValueKey(id),
      create: (context) =>
          ChallengeDetailViewModel(context.read<ChallengeRepository>(), id)
            ..load(),
      child: const ChallengeDetailBody(),
    );
  }
}
