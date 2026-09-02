import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/one_flip_ahead_game.dart';
import '../game/one_flip_ahead_puzzles.dart';
import '../game/one_flip_ahead_rules.dart';
import '../game/one_flip_ahead_session.dart';
import 'one_flip_ahead_theme.dart';

final class OneFlipAheadScreen extends StatefulWidget {
  const OneFlipAheadScreen({
    super.key,
    this.session,
    this.playbackInterval = const Duration(milliseconds: 620),
  });

  final OneFlipAheadSession? session;
  final Duration playbackInterval;

  @override
  State<OneFlipAheadScreen> createState() => _OneFlipAheadScreenState();
}

final class _OneFlipAheadScreenState extends State<OneFlipAheadScreen>
    with WidgetsBindingObserver {
  late final OneFlipAheadSession _session;
  late final OneFlipAheadGame _game;
  late final bool _ownsSession;
  Timer? _playbackTimer;

  @override
  void initState() {
    super.initState();
    _ownsSession = widget.session == null;
    _session = widget.session ?? OneFlipAheadSession();
    _game = OneFlipAheadGame(session: _session);
    _session.addListener(_rebuild);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _playbackTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_rebuild);
    if (_ownsSession) {
      _session.dispose();
    }
    super.dispose();
  }

  void _rebuild() {
    if (mounted) {
      setState(() {});
    }
  }

  void _run() {
    _playbackTimer?.cancel();
    _session.runPlan();
    _startPlaybackTimer();
  }

  void _resume() {
    if (_session.resumePlayback()) {
      _startPlaybackTimer();
    }
  }

  void _startPlaybackTimer() {
    if (widget.playbackInterval == Duration.zero) {
      while (_session.advancePlayback()) {}
      return;
    }
    _playbackTimer = Timer.periodic(widget.playbackInterval, (timer) {
      if (!_session.advancePlayback()) {
        timer.cancel();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _playbackTimer?.cancel();
      _session.pausePlayback();
    }
  }

  @override
  Widget build(BuildContext context) {
    final level = _session.level;
    return Scaffold(
      body: Semantics(
        container: true,
        label: 'One Flip Ahead game ready',
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final boardHeight = (constraints.maxWidth * .72)
                  .clamp(210.0, 330.0)
                  .toDouble();
              return ListView(
                key: const Key('prototype-scroll'),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: <Widget>[
                  _Header(session: _session),
                  const SizedBox(height: 12),
                  _Objective(level: level),
                  const SizedBox(height: 12),
                  _Board(session: _session, game: _game, height: boardHeight),
                  const SizedBox(height: 10),
                  _ExecutionStrip(session: _session),
                  const SizedBox(height: 12),
                  _Timeline(session: _session),
                  const SizedBox(height: 14),
                  if (_session.isPlaybackPaused)
                    _PausedPlayback(onResume: _resume)
                  else if (_session.result != null && !_session.isPlaying)
                    _ResultPanel(session: _session)
                  else
                    _PlanningActions(session: _session, onRun: _run),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

final class _PausedPlayback extends StatelessWidget {
  const _PausedPlayback({required this.onResume});

  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('playback-paused'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PulseColors.panel,
        border: Border.all(color: PulseColors.amber),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: <Widget>[
          const Expanded(
            child: Text('PLAYBACK HELD · resume from the same beat'),
          ),
          const SizedBox(width: 12),
          FilledButton.icon(
            key: const Key('resume-playback'),
            onPressed: onResume,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('RESUME'),
          ),
        ],
      ),
    );
  }
}

final class _Header extends StatelessWidget {
  const _Header({required this.session});

  final OneFlipAheadSession session;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'ONE FLIP AHEAD',
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 3),
              Text(
                '${session.level.title}  /  seed ${session.level.seed}${session.level.usedFallback ? ' · safe fallback' : ''}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        PopupMenuButton<PulseDifficulty>(
          key: const Key('difficulty-menu'),
          tooltip: 'Choose difficulty',
          enabled: !session.isPlaying && !session.isPlaybackPaused,
          initialValue: session.level.difficulty,
          onSelected: session.chooseDifficulty,
          itemBuilder: (context) => PulseDifficulty.values
              .map(
                (difficulty) => PopupMenuItem<PulseDifficulty>(
                  key: Key('difficulty-${difficulty.name}'),
                  value: difficulty,
                  child: Text(_difficultyLabel(difficulty)),
                ),
              )
              .toList(),
          child: Chip(
            avatar: const Icon(Icons.tune_rounded, size: 18),
            label: Text(session.level.difficultyLabel.toUpperCase()),
          ),
        ),
      ],
    );
  }
}

final class _Objective extends StatelessWidget {
  const _Objective({required this.level});

  final OneFlipAheadLevel level;

  @override
  Widget build(BuildContext context) {
    final tutorial = level.difficulty == PulseDifficulty.tutorial;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: PulseColors.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: tutorial ? PulseColors.amber : PulseColors.rail,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            tutorial ? Icons.school_outlined : Icons.route_outlined,
            color: tutorial ? PulseColors.amber : PulseColors.electric,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(level.objective),
                const SizedBox(height: 4),
                Text(
                  tutorial
                      ? 'Tap A on beat 3. Every flip executes before that beat moves.'
                      : 'Schedule the switches, then inspect the first causal beat.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _Board extends StatelessWidget {
  const _Board({
    required this.session,
    required this.game,
    required this.height,
  });

  final OneFlipAheadSession session;
  final OneFlipAheadGame game;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _boardSemantics(session),
      image: true,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: PulseColors.deep,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: PulseColors.rail),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Colors.black38,
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: GameWidget<OneFlipAheadGame>(
          key: const Key('one-flip-ahead-board'),
          game: game,
        ),
      ),
    );
  }
}

final class _ExecutionStrip extends StatelessWidget {
  const _ExecutionStrip({required this.session});

  final OneFlipAheadSession session;

  @override
  Widget build(BuildContext context) {
    final snapshot = session.visibleSnapshot;
    final failure = snapshot?.failure;
    final text = snapshot == null
        ? 'PLAN  ·  commands wait on the timeline'
        : 'BEAT ${snapshot.beat}  ·  ${snapshot.flippedSwitchIds.isEmpty ? 'NO FLIP' : 'FLIP ${snapshot.flippedSwitchIds.join(' + ')}'}  →  MOVE';
    return AnimatedContainer(
      key: const Key('execution-strip'),
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: failure == null
            ? PulseColors.panel
            : PulseColors.coral.withAlpha(38),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            failure == null
                ? Icons.play_arrow_rounded
                : oneFlipAheadFailureIcon(failure.kind),
            color: failure == null ? PulseColors.electric : PulseColors.coral,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.labelLarge),
          ),
        ],
      ),
    );
  }
}

final class _Timeline extends StatelessWidget {
  const _Timeline({required this.session});

  final OneFlipAheadSession session;

  @override
  Widget build(BuildContext context) {
    final puzzle = session.level.puzzle;
    final switches = puzzle.switches.toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: PulseColors.panel,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text('PROGRAM', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${session.commandsRemaining}/${puzzle.commandBudget} COMMANDS LEFT',
                  key: const Key('command-budget'),
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  textAlign: TextAlign.right,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const SizedBox(width: 54),
                    for (var beat = 1; beat <= puzzle.horizon; beat += 1)
                      SizedBox(
                        width: 54,
                        child: Text(
                          'B$beat',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                  ],
                ),
                for (final switchNode in switches)
                  _SwitchTimelineRow(session: session, switchNode: switchNode),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _SwitchTimelineRow extends StatelessWidget {
  const _SwitchTimelineRow({required this.session, required this.switchNode});

  final OneFlipAheadSession session;
  final SwitchNode switchNode;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        SizedBox(
          width: 54,
          child: Text(
            switchNode.id,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        for (var beat = 1; beat <= session.level.puzzle.horizon; beat += 1)
          SizedBox(
            width: 54,
            height: 52,
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Semantics(
                button: true,
                selected: session.hasCommand(switchNode.id, beat),
                label:
                    'Switch ${switchNode.id}, beat $beat${session.hasCommand(switchNode.id, beat) ? ', flip scheduled' : ', no flip'}',
                child: FilterChip(
                  key: Key('flip-${switchNode.id}-$beat'),
                  showCheckmark: false,
                  selected: session.hasCommand(switchNode.id, beat),
                  onSelected: session.canEdit
                      ? (_) => session.toggleCommand(switchNode.id, beat)
                      : null,
                  label: Text(
                    session.hasCommand(switchNode.id, beat) ? '↺' : '·',
                  ),
                  selectedColor: PulseColors.amber,
                  backgroundColor: PulseColors.deep,
                  disabledColor: PulseColors.deep.withAlpha(120),
                  labelStyle: TextStyle(
                    color: session.hasCommand(switchNode.id, beat)
                        ? PulseColors.ink
                        : PulseColors.mist,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

final class _PlanningActions extends StatelessWidget {
  const _PlanningActions({required this.session, required this.onRun});

  final OneFlipAheadSession session;
  final VoidCallback onRun;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: OutlinedButton.icon(
            key: const Key('clear-plan'),
            onPressed: session.isPlaying ? null : session.clearPlan,
            icon: const Icon(Icons.delete_sweep_outlined),
            label: const Text('CLEAR'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            key: const Key('run-plan'),
            onPressed: session.isPlaying ? null : onRun,
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(session.isPlaying ? 'RUNNING' : 'RUN PROGRAM'),
          ),
        ),
      ],
    );
  }
}

final class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.session});

  final OneFlipAheadSession session;

  @override
  Widget build(BuildContext context) {
    final result = session.result!;
    final success = result.succeeded;
    final title = success
        ? (result.optimalProgram == true
              ? 'OPTIMAL PROGRAM'
              : 'NETWORK CLEARED')
        : _failureTitle(result.failure!);
    return Container(
      key: const Key('result-panel'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: success
            ? PulseColors.electric.withAlpha(24)
            : PulseColors.coral.withAlpha(28),
        border: Border.all(
          color: success ? PulseColors.electric : PulseColors.coral,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                success
                    ? Icons.check_circle_outline
                    : oneFlipAheadFailureIcon(result.failure!.kind),
                color: success ? PulseColors.electric : PulseColors.coral,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                'BEAT ${result.resultBeat}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            success
                ? '${result.commandsUsed} commands used · ${result.commandsRemaining} spare.'
                : _failureDetail(session.level, result.failure!),
            key: const Key('result-detail'),
          ),
          if (session.visibleSnapshot case final snapshot?) ...<Widget>[
            const SizedBox(height: 5),
            Text(
              _switchStateDetail(snapshot),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          if (result.snapshots.length > 1) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                const Icon(Icons.manage_search_rounded, size: 20),
                const SizedBox(width: 8),
                const Text('SCRUB CAUSAL BEAT'),
                const Spacer(),
                Text('${session.visibleBeat}/${result.snapshots.length}'),
              ],
            ),
            Slider(
              key: const Key('beat-scrubber'),
              value: session.visibleBeat.toDouble(),
              min: 1,
              max: result.snapshots.length.toDouble(),
              divisions: result.snapshots.length - 1,
              label: 'Beat ${session.visibleBeat}',
              onChanged: (value) => session.scrubTo(value.round()),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton.icon(
                key: const Key('edit-plan'),
                onPressed: session.editPlan,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('EDIT PLAN'),
              ),
              OutlinedButton.icon(
                key: const Key('clear-result-plan'),
                onPressed: session.clearPlan,
                icon: const Icon(Icons.delete_sweep_outlined),
                label: const Text('CLEAR'),
              ),
              FilledButton.icon(
                key: const Key('new-network'),
                onPressed: session.nextNetwork,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(
                  session.level.difficulty == PulseDifficulty.tutorial
                      ? 'NEXT NETWORK'
                      : 'NEW NETWORK',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _difficultyLabel(PulseDifficulty difficulty) => switch (difficulty) {
  PulseDifficulty.tutorial => 'Tutorial',
  PulseDifficulty.easy => 'Easy',
  PulseDifficulty.normal => 'Normal',
  PulseDifficulty.hard => 'Hard',
};

String _boardSemantics(OneFlipAheadSession session) {
  final snapshot = session.visibleSnapshot;
  if (snapshot == null) {
    return '${session.level.difficultyLabel} signal network. ${session.level.objective}';
  }
  final pulses = snapshot.pulsePositions.entries
      .map(
        (entry) =>
            '${session.level.pulseLabels[entry.key] ?? entry.key} at ${session.level.nodeLabels[entry.value] ?? entry.value}',
      )
      .join(', ');
  return 'Beat ${snapshot.beat}. ${snapshot.flippedSwitchIds.isEmpty ? 'No switches flipped' : 'Flipped ${snapshot.flippedSwitchIds.join(' and ')}'}, then moved. $pulses';
}

String _failureTitle(PulseFailure failure) => switch (failure.kind) {
  PulseFailureKind.collision => 'SIGNAL COLLISION',
  PulseFailureKind.wrongExit => 'WRONG EXIT',
  PulseFailureKind.deadline => 'DEADLINE MISSED',
};

IconData oneFlipAheadFailureIcon(PulseFailureKind kind) => switch (kind) {
  PulseFailureKind.collision => Icons.hub_outlined,
  PulseFailureKind.wrongExit => Icons.wrong_location_outlined,
  PulseFailureKind.deadline => Icons.timer_off_outlined,
};

String _failureDetail(OneFlipAheadLevel level, PulseFailure failure) {
  final pulses = failure.pulseIds
      .map((id) => level.pulseLabels[id] ?? id)
      .join(' + ');
  return switch (failure.kind) {
    PulseFailureKind.collision =>
      '$pulses reached ${level.nodeLabels[failure.nodeId] ?? failure.nodeId} together.',
    PulseFailureKind.wrongExit =>
      '$pulses entered ${level.nodeLabels[failure.nodeId] ?? failure.nodeId}; expected ${level.nodeLabels[failure.expectedExitId] ?? failure.expectedExitId}.',
    PulseFailureKind.deadline => '$pulses remained in the network.',
  };
}

String _switchStateDetail(BeatSnapshot snapshot) {
  final states = snapshot.switchStates.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  return states
      .map((entry) => '${entry.key} ${entry.value.name.toUpperCase()}')
      .join('  ·  ');
}
