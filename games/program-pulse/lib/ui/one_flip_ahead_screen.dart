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
    this.playbackInterval = const Duration(milliseconds: 760),
  });

  final OneFlipAheadSession? session;
  final Duration playbackInterval;

  @override
  State<OneFlipAheadScreen> createState() => _OneFlipAheadScreenState();
}

enum _MotionPhase { idle, moving, failureHold, reversing }

final class _OneFlipAheadScreenState extends State<OneFlipAheadScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final OneFlipAheadSession _session;
  late final OneFlipAheadGame _game;
  late final bool _ownsSession;
  late final AnimationController _cueController;

  Timer? _phaseTimer;
  _MotionPhase _phase = _MotionPhase.idle;
  Duration _phaseRemaining = Duration.zero;
  DateTime? _phaseStartedAt;
  bool _motionPaused = false;

  Duration get _stepDuration => widget.playbackInterval;
  Duration get _failureHold => widget.playbackInterval == Duration.zero
      ? Duration.zero
      : const Duration(milliseconds: 520);

  @override
  void initState() {
    super.initState();
    _ownsSession = widget.session == null;
    _session = widget.session ?? OneFlipAheadSession();
    _game = OneFlipAheadGame(session: _session);
    _cueController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    )..repeat(reverse: true);
    _session.addListener(_rebuild);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _phaseTimer?.cancel();
    _cueController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_rebuild);
    if (_ownsSession) _session.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _advance() {
    if (_motionPaused) {
      _resumeMotion();
      return;
    }
    if (_phase != _MotionPhase.idle) return;
    if (_session.result?.succeeded ?? false) {
      _session.nextNetwork();
      _game.resetVisuals();
      return;
    }
    if (!_session.startStep()) return;
    _game.beginMovement(duration: _stepDuration);
    _beginPhase(_MotionPhase.moving, _stepDuration);
  }

  void _beginPhase(_MotionPhase phase, Duration duration) {
    _phaseTimer?.cancel();
    _phase = phase;
    _phaseRemaining = duration;
    _phaseStartedAt = DateTime.now();
    _phaseTimer = Timer(duration, _completePhase);
    if (mounted) setState(() {});
  }

  void _completePhase() {
    _phaseTimer = null;
    _phaseStartedAt = null;
    switch (_phase) {
      case _MotionPhase.idle:
        return;
      case _MotionPhase.moving:
        _game.completeMovement();
        _session.completeStep();
        if (_session.result?.failure != null) {
          _beginPhase(_MotionPhase.failureHold, _failureHold);
        } else {
          _phase = _MotionPhase.idle;
          if (mounted) setState(() {});
        }
      case _MotionPhase.failureHold:
        _game.beginMovement(duration: _stepDuration, reversed: true);
        _beginPhase(_MotionPhase.reversing, _stepDuration);
      case _MotionPhase.reversing:
        _game.completeMovement();
        _session.rewindFailure();
        _phase = _MotionPhase.idle;
        if (mounted) setState(() {});
    }
  }

  void _rotate(String switchId) {
    if (_motionPaused || _phase != _MotionPhase.idle) return;
    final before = _session.displayedSwitchStates[switchId];
    if (before == null) return;
    _session.toggleTurntable(switchId);
    final after = _session.displayedSwitchStates[switchId];
    if (after != null) _game.animateTurntable(switchId, before, after);
  }

  void _swipe(String switchId, double verticalVelocity) {
    if (_motionPaused || _phase != _MotionPhase.idle) return;
    final node = _session.level.puzzle.nodes[switchId];
    if (node is! SwitchNode || verticalVelocity.abs() < 40) return;
    final leftY = _session.level.nodePositions[node.left]!.y;
    final rightY = _session.level.nodePositions[node.right]!.y;
    final wantsUpper = verticalVelocity < 0;
    final wanted = wantsUpper == (leftY < rightY)
        ? SwitchState.left
        : SwitchState.right;
    final before = _session.displayedSwitchStates[switchId];
    _session.setTurntableState(switchId, wanted);
    final after = _session.displayedSwitchStates[switchId];
    if (before != null && after != null) {
      _game.animateTurntable(switchId, before, after);
    }
  }

  void _pauseMotion() {
    if (_phase == _MotionPhase.idle || _motionPaused) return;
    final started = _phaseStartedAt;
    if (started != null) {
      final elapsed = DateTime.now().difference(started);
      _phaseRemaining = elapsed >= _phaseRemaining
          ? Duration.zero
          : _phaseRemaining - elapsed;
    }
    _phaseTimer?.cancel();
    _phaseTimer = null;
    _phaseStartedAt = null;
    _motionPaused = true;
    _game.pauseVisuals();
    _session.pausePlayback();
    if (mounted) setState(() {});
  }

  void _resumeMotion() {
    if (!_motionPaused) return;
    _motionPaused = false;
    _session.resumePlayback();
    _game.resumeVisuals();
    _phaseStartedAt = DateTime.now();
    _phaseTimer = Timer(_phaseRemaining, _completePhase);
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _pauseMotion();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Semantics(
        container: true,
        label: 'One Flip Ahead game ready',
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final landscape = constraints.maxWidth > constraints.maxHeight;
              final board = _Board(
                session: _session,
                game: _game,
                cueAnimation: _cueController,
                motionPaused: _motionPaused,
                onTurntable: _rotate,
                onSwipe: _swipe,
              );
              final control = _AdvanceControl(
                session: _session,
                phase: _phase,
                paused: _motionPaused,
                cueAnimation: _cueController,
                onPressed: _advance,
              );
              if (landscape) {
                return Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: <Widget>[
                      Expanded(child: board),
                      const SizedBox(width: 8),
                      SizedBox(width: 96, child: control),
                    ],
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  children: <Widget>[
                    Expanded(child: board),
                    const SizedBox(height: 8),
                    SizedBox(height: 88, child: control),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

final class _Board extends StatelessWidget {
  const _Board({
    required this.session,
    required this.game,
    required this.cueAnimation,
    required this.motionPaused,
    required this.onTurntable,
    required this.onSwipe,
  });

  final OneFlipAheadSession session;
  final OneFlipAheadGame game;
  final Animation<double> cueAnimation;
  final bool motionPaused;
  final ValueChanged<String> onTurntable;
  final void Function(String switchId, double verticalVelocity) onSwipe;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: KitchenColors.tile,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: KitchenColors.woodDark, width: 3),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x376A4034),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final boardSize = Size(constraints.maxWidth, constraints.maxHeight);
            final decisionIds = session.decisionSwitchIds;
            final tutorialDecision =
                session.level.difficulty == PulseDifficulty.tutorial &&
                decisionIds.isNotEmpty &&
                !session.hasPendingTurn &&
                !motionPaused;
            return Stack(
              key: const Key('one-flip-ahead-surface'),
              children: <Widget>[
                Positioned.fill(
                  child: Semantics(
                    label: _boardSemantics(session),
                    image: true,
                    child: ExcludeSemantics(
                      child: GameWidget<OneFlipAheadGame>(
                        key: const Key('one-flip-ahead-board'),
                        game: game,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 9,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(child: _ProgressDots(session: session)),
                ),
                if (session.level.difficulty != PulseDifficulty.tutorial)
                  Positioned(
                    top: 8,
                    right: 9,
                    child: IgnorePointer(child: _TurnBudget(session: session)),
                  ),
                for (final switchId in decisionIds)
                  _TurntableTarget(
                    key: Key('turntable-$switchId'),
                    center: oneFlipAheadNodeOffset(
                      turntablePosition(session.level, switchId),
                      boardSize,
                    ),
                    id: switchId,
                    selected: session.hasCommand(switchId, session.nextBeat),
                    onTap: () => onTurntable(switchId),
                    onSwipe: (velocity) => onSwipe(switchId, velocity),
                  ),
                if (tutorialDecision)
                  for (final switchId in decisionIds.take(1))
                    _TurntableCue(
                      center: oneFlipAheadNodeOffset(
                        turntablePosition(session.level, switchId),
                        boardSize,
                      ),
                      animation: cueAnimation,
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

final class _TurntableTarget extends StatelessWidget {
  const _TurntableTarget({
    required this.center,
    required this.id,
    required this.selected,
    required this.onTap,
    required this.onSwipe,
    super.key,
  });

  final Offset center;
  final String id;
  final bool selected;
  final VoidCallback onTap;
  final ValueChanged<double> onSwipe;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: center.dx - 46,
      top: center.dy - 46,
      width: 92,
      height: 92,
      child: Semantics(
        button: true,
        selected: selected,
        label: 'Turntable. Tap to rotate, or swipe toward a table.',
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          onVerticalDragEnd: (details) => onSwipe(details.primaryVelocity ?? 0),
          child: Material(
            color: Colors.transparent,
            child: Ink(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: KitchenColors.mustard.withAlpha(190),
                  width: selected ? 4 : 2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _TurntableCue extends StatelessWidget {
  const _TurntableCue({required this.center, required this.animation});

  final Offset center;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: center.dx - 8,
      top: center.dy + 18,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, 8 * animation.value),
            child: child,
          ),
          child: const Icon(
            Icons.touch_app_rounded,
            key: Key('turntable-cue'),
            color: KitchenColors.ink,
            size: 42,
            shadows: <Shadow>[Shadow(color: Colors.white, blurRadius: 8)],
          ),
        ),
      ),
    );
  }
}

final class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.session});

  final OneFlipAheadSession session;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          '${session.deliveredPulseIds.length} of ${session.level.puzzle.pulses.length} meals delivered',
      child: ExcludeSemantics(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            for (final pulse in session.level.puzzle.pulses)
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 10,
                height: 10,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: session.deliveredPulseIds.contains(pulse.id)
                      ? KitchenColors.mintDark
                      : KitchenColors.paper.withAlpha(205),
                  border: Border.all(color: KitchenColors.woodDark, width: 1.5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

final class _TurnBudget extends StatelessWidget {
  const _TurnBudget({required this.session});

  final OneFlipAheadSession session;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          '${session.commandsRemaining} of ${session.level.puzzle.commandBudget} turns remaining',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: KitchenColors.paper.withAlpha(220),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (
                  var index = 0;
                  index < session.level.puzzle.commandBudget;
                  index += 1
                )
                  Icon(
                    Icons.rotate_right_rounded,
                    size: 15,
                    color: index < session.commandsRemaining
                        ? KitchenColors.tomatoDark
                        : KitchenColors.belt.withAlpha(100),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _AdvanceControl extends StatelessWidget {
  const _AdvanceControl({
    required this.session,
    required this.phase,
    required this.paused,
    required this.cueAnimation,
    required this.onPressed,
  });

  final OneFlipAheadSession session;
  final _MotionPhase phase;
  final bool paused;
  final Animation<double> cueAnimation;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final success = session.result?.succeeded ?? false;
    final failed = session.result?.failure != null;
    final enabled = paused || phase == _MotionPhase.idle;
    final showCue =
        session.level.difficulty == PulseDifficulty.tutorial &&
        enabled &&
        !failed &&
        (!session.decisionSwitchIds.isNotEmpty || session.hasPendingTurn);
    final color = success
        ? KitchenColors.mintDark
        : failed
        ? KitchenColors.tomatoDark
        : KitchenColors.tomato;
    final icon = switch ((paused, phase, success, failed)) {
      (true, _, _, _) => Icons.play_arrow_rounded,
      (_, _, true, _) => Icons.arrow_forward_rounded,
      (_, _MotionPhase.failureHold, _, true) => Icons.close_rounded,
      (_, _MotionPhase.reversing, _, _) => Icons.undo_rounded,
      (_, _MotionPhase.moving, _, _) => Icons.more_horiz_rounded,
      _ => Icons.play_arrow_rounded,
    };
    final semantics = paused
        ? 'Resume moving meals'
        : success
        ? 'Open the next kitchen'
        : phase == _MotionPhase.idle
        ? 'Move meals one step'
        : 'Meals are moving';

    return Center(
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: <Widget>[
          Semantics(
            button: true,
            enabled: enabled,
            label: semantics,
            child: Material(
              color: Colors.transparent,
              child: InkResponse(
                key: const Key('advance-button'),
                onTap: enabled ? onPressed : null,
                radius: 46,
                customBorder: const CircleBorder(),
                splashColor: KitchenColors.mustard.withAlpha(130),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: enabled ? color : color.withAlpha(150),
                    border: Border.all(color: KitchenColors.woodDark, width: 4),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x4D6C4034),
                        blurRadius: 0,
                        offset: Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(
                    icon,
                    key: success ? const Key('next-kitchen') : null,
                    color: Colors.white,
                    size: 45,
                  ),
                ),
              ),
            ),
          ),
          if (showCue)
            Positioned(
              left: 62,
              top: 30,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: cueAnimation,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(-8 * cueAnimation.value, 0),
                    child: child,
                  ),
                  child: const Icon(
                    Icons.touch_app_rounded,
                    key: Key('advance-cue'),
                    color: KitchenColors.ink,
                    size: 38,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

NodePoint turntablePosition(OneFlipAheadLevel level, String id) =>
    level.nodePositions[id]!;

String _boardSemantics(OneFlipAheadSession session) {
  final delivered = session.deliveredPulseIds.length;
  final total = session.level.puzzle.pulses.length;
  if (session.result?.succeeded ?? false) {
    return 'Kitchen complete. All $total meals reached their matching tables.';
  }
  if (session.result?.failure case final failure?) {
    return switch (failure.kind) {
      PulseFailureKind.collision =>
        'Meals collided. They will return so the turntable can be changed.',
      PulseFailureKind.wrongExit => 'A meal reached the wrong table. It will return so the turntable can be changed.',
      PulseFailureKind.deadline =>
        'A meal ran out of steps. It will return so the route can be changed.',
    };
  }
  if (session.decisionSwitchIds.isNotEmpty) {
    return '$delivered of $total meals delivered. The next meal is at a turntable. Tap it or swipe toward its matching table.';
  }
  return '$delivered of $total meals delivered. Move the meals one step.';
}

IconData oneFlipAheadFailureIcon(PulseFailureKind kind) => switch (kind) {
  PulseFailureKind.collision => Icons.breakfast_dining_outlined,
  PulseFailureKind.wrongExit => Icons.table_restaurant_outlined,
  PulseFailureKind.deadline => Icons.timer_off_outlined,
};
