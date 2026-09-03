import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/one_flip_ahead_cadence.dart';
import '../game/one_flip_ahead_game.dart';
import '../game/one_flip_ahead_mode.dart';
import '../game/one_flip_ahead_puzzles.dart';
import '../game/one_flip_ahead_rules.dart';
import '../game/one_flip_ahead_session.dart';
import '../platform/one_flip_ahead_platform.dart';
import 'one_flip_ahead_theme.dart';

final class OneFlipAheadScreen extends StatefulWidget {
  const OneFlipAheadScreen({
    super.key,
    this.session,
    this.cycleInterval,
    this.platform = const SystemOneFlipAheadPlatform(),
  });

  final OneFlipAheadSession? session;
  final Duration? cycleInterval;
  final OneFlipAheadPlatform platform;

  @override
  State<OneFlipAheadScreen> createState() => _OneFlipAheadScreenState();
}

final class _OneFlipAheadScreenState extends State<OneFlipAheadScreen> {
  OneFlipAheadPreferences _preferences = const OneFlipAheadPreferences();
  OneFlipAheadSession? _activeSession;
  OneFlipAheadMode? _activeMode;
  bool _usedInjectedSession = false;
  int _preferenceRevision = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPreferences());
  }

  @override
  void dispose() {
    if (_activeSession != widget.session) {
      _activeSession?.dispose();
    }
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    final requestedAtRevision = _preferenceRevision;
    final preferences = await widget.platform.loadPreferences();
    if (mounted && requestedAtRevision == _preferenceRevision) {
      setState(() => _preferences = preferences);
    }
  }

  void _savePreferences(OneFlipAheadPreferences preferences) {
    _preferenceRevision += 1;
    setState(() => _preferences = preferences);
    unawaited(widget.platform.savePreferences(preferences));
  }

  void _play() {
    final injected = widget.session;
    final session = injected != null && !_usedInjectedSession
        ? injected
        : OneFlipAheadSession(
            preferredDifficulty: _preferences.difficulty,
            initialDifficulty: PulseDifficulty.tutorial,
            initialSeed: 101,
          );
    _usedInjectedSession = injected != null;
    setState(() {
      _activeSession = session;
      _activeMode = _preferences.mode;
    });
    widget.platform.play(
      KitchenFeedbackEvent.ui,
      soundEnabled: _preferences.soundEnabled,
      hapticsEnabled: false,
    );
  }

  void _home() {
    final session = _activeSession;
    setState(() {
      _activeSession = null;
      _activeMode = null;
    });
    if (session != null && session != widget.session) session.dispose();
  }

  Future<void> _showDifficulty() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: KitchenColors.paper,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _DifficultySheet(
        selected: _preferences.difficulty,
        selectedMode: _preferences.mode,
        onSelected: (difficulty) {
          _savePreferences(_preferences.copyWith(difficulty: difficulty));
        },
        onModeSelected: (mode) {
          _savePreferences(_preferences.copyWith(mode: mode));
        },
      ),
    );
  }

  Future<void> _showSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: KitchenColors.paper,
      showDragHandle: true,
      builder: (context) => _SettingsSheet(
        preferences: _preferences,
        onChanged: _savePreferences,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = _activeSession;
    return Semantics(
      container: true,
      label: 'One Flip Ahead game ready',
      child: session == null
          ? _StartScreen(
              onPlay: _play,
              onDifficulty: _showDifficulty,
              onSettings: _showSettings,
            )
          : _TimedKitchen(
              key: ObjectKey(session),
              session: session,
              preferences: _preferences.copyWith(mode: _activeMode),
              platform: widget.platform,
              cycleInterval: widget.cycleInterval,
              onSettings: _showSettings,
              onHome: _home,
            ),
    );
  }
}

final class _StartScreen extends StatelessWidget {
  const _StartScreen({
    required this.onPlay,
    required this.onDifficulty,
    required this.onSettings,
  });

  final VoidCallback onPlay;
  final VoidCallback onDifficulty;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    Widget menuButton(
      Key key,
      String label,
      VoidCallback action,
      bool compact,
    ) {
      return SizedBox(
        width: 250,
        height: compact ? 50 : 56,
        child: FilledButton(key: key, onPressed: action, child: Text(label)),
      );
    }

    return Scaffold(
      body: Stack(
        children: <Widget>[
          const Positioned.fill(child: CustomPaint(painter: _MenuPainter())),
          SafeArea(
            minimum: const EdgeInsets.fromLTRB(24, 14, 24, 20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 610;
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _PlateMark(compact: compact),
                      SizedBox(height: compact ? 8 : 14),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'ONE FLIP AHEAD',
                          key: const Key('game-title'),
                          style: Theme.of(context).textTheme.headlineLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.8,
                                color: KitchenColors.ink,
                              ),
                        ),
                      ),
                      SizedBox(height: compact ? 4 : 7),
                      Text(
                        'Turn the kitchen. Catch the beat.',
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        softWrap: false,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: KitchenColors.woodDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: compact ? 20 : 30),
                      menuButton(
                        const Key('play-button'),
                        'PLAY',
                        onPlay,
                        compact,
                      ),
                      const SizedBox(height: 12),
                      menuButton(
                        const Key('difficulty-button'),
                        'DIFFICULTY',
                        onDifficulty,
                        compact,
                      ),
                      const SizedBox(height: 12),
                      menuButton(
                        const Key('settings-button'),
                        'SETTINGS',
                        onSettings,
                        compact,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

final class _PlateMark extends StatelessWidget {
  const _PlateMark({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final extent = compact ? 98.0 : 126.0;
    return SizedBox.square(
      dimension: extent,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: KitchenColors.paper,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Color(0x356C4034),
              blurRadius: 18,
              offset: Offset(0, 9),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: KitchenColors.mint, width: 7),
            ),
            child: const Icon(
              Icons.sync_rounded,
              size: 56,
              color: KitchenColors.tomato,
            ),
          ),
        ),
      ),
    );
  }
}

final class _MenuPainter extends CustomPainter {
  const _MenuPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = KitchenColors.tile);
    final tile = Paint()
      ..color = Colors.white.withAlpha(55)
      ..strokeWidth = 1.2;
    for (var x = 0.0; x < size.width; x += 44) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), tile);
    }
    for (var y = 0.0; y < size.height; y += 44) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), tile);
    }
    const stripeWidth = 54.0;
    for (var x = -stripeWidth; x < size.width + stripeWidth; x += stripeWidth) {
      canvas.drawRect(
        Rect.fromLTWH(x, 0, stripeWidth, 34),
        Paint()
          ..color = ((x / stripeWidth).round()).isEven
              ? KitchenColors.tomato
              : KitchenColors.paper,
      );
    }
  }

  @override
  bool shouldRepaint(_MenuPainter oldDelegate) => false;
}

enum _RunPhase { decision, moving, returning, celebrating, gameOver }

final class _TimedKitchen extends StatefulWidget {
  const _TimedKitchen({
    required this.session,
    required this.preferences,
    required this.platform,
    required this.onSettings,
    required this.onHome,
    this.cycleInterval,
    super.key,
  });

  final OneFlipAheadSession session;
  final OneFlipAheadPreferences preferences;
  final OneFlipAheadPlatform platform;
  final Duration? cycleInterval;
  final Future<void> Function() onSettings;
  final VoidCallback onHome;

  @override
  State<_TimedKitchen> createState() => _TimedKitchenState();
}

final class _TimedKitchenState extends State<_TimedKitchen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late final OneFlipAheadGame _game;
  late final AnimationController _serviceController;
  late final AnimationController _cueController;
  Timer? _phaseTimer;
  final List<Timer> _prepTimers = <Timer>[];
  final Stopwatch _phaseStopwatch = Stopwatch();
  _RunPhase _phase = _RunPhase.decision;
  Duration _phaseDuration = Duration.zero;
  Duration _pausedRemaining = Duration.zero;
  List<int> _topScores = const <int>[];
  bool _scoreRecorded = false;
  bool _paused = false;

  OneFlipAheadCadence get _timing => OneFlipAheadCadence.forDifficulty(
    widget.session.level.difficulty,
    overrideCycle: widget.cycleInterval,
  );

  bool get _isStepMode => widget.preferences.mode == OneFlipAheadMode.step;

  bool get _acceptsInput => !_paused && _phase == _RunPhase.decision;

  @override
  void initState() {
    super.initState();
    _game = OneFlipAheadGame(session: widget.session);
    _serviceController = AnimationController(vsync: this)
      ..addListener(() {
        _game.setServiceProgress(_serviceController.value);
      });
    _cueController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    )..repeat(reverse: true);
    widget.session.addListener(_rebuild);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startService();
    });
  }

  @override
  void didUpdateWidget(covariant _TimedKitchen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preferences.musicEnabled != widget.preferences.musicEnabled) {
      unawaited(
        widget.platform.setMusic(
          enabled: widget.preferences.musicEnabled && !_paused,
          intensity: _musicIntensity,
        ),
      );
    }
  }

  @override
  void dispose() {
    _cancelTimers();
    unawaited(widget.platform.stopMusic());
    _serviceController.dispose();
    _cueController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    widget.session.removeListener(_rebuild);
    super.dispose();
  }

  double get _musicIntensity {
    if (_isStepMode) {
      return math.min(.42, .12 + widget.session.streak * .025);
    }
    final base = switch (widget.session.preferredDifficulty) {
      PulseDifficulty.tutorial || PulseDifficulty.easy => .12,
      PulseDifficulty.normal => .45,
      PulseDifficulty.hard => .72,
    };
    return math.min(1, base + widget.session.streak * .045);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _startService() {
    unawaited(
      widget.platform.startMusic(
        enabled: widget.preferences.musicEnabled,
        intensity: _musicIntensity,
      ),
    );
    _beginDecision();
  }

  void _beginDecision({Duration? duration}) {
    if (!mounted || _paused || widget.session.isGameOver) return;
    _phase = _RunPhase.decision;
    if (_isStepMode) {
      _phaseTimer?.cancel();
      _phaseTimer = null;
      _phaseStopwatch
        ..stop()
        ..reset();
      for (final timer in _prepTimers) {
        timer.cancel();
      }
      _prepTimers.clear();
      _serviceController
        ..stop()
        ..value = 0;
      if (mounted) setState(() {});
      return;
    }
    final decisionDuration = duration ?? _timing.decision;
    _serviceController.duration = decisionDuration;
    _serviceController.forward(from: 0);
    _schedulePrepCues(decisionDuration);
    _schedulePhase(decisionDuration);
    if (mounted) setState(() {});
  }

  void _schedulePrepCues(Duration duration) {
    for (final timer in _prepTimers) {
      timer.cancel();
    }
    _prepTimers.clear();
    const spacing = Duration(milliseconds: 500);
    var offset = Duration.zero;
    var variation = 0;
    while (offset < duration) {
      final cueVariation = variation;
      if (offset == Duration.zero) {
        _play(
          KitchenFeedbackEvent.prep,
          haptics: false,
          variation: cueVariation,
        );
      } else {
        _prepTimers.add(
          Timer(offset, () {
            if (_acceptsInput) {
              _play(
                KitchenFeedbackEvent.prep,
                haptics: false,
                variation: cueVariation,
              );
            }
          }),
        );
      }
      offset += spacing;
      variation += 1;
    }
  }

  void _schedulePhase(Duration duration) {
    _phaseTimer?.cancel();
    _phaseDuration = duration;
    _phaseStopwatch
      ..reset()
      ..start();
    _phaseTimer = Timer(duration, _completePhase);
  }

  void _completePhase() {
    _phaseTimer = null;
    _phaseStopwatch
      ..stop()
      ..reset();
    switch (_phase) {
      case _RunPhase.decision:
        _commitMovement();
      case _RunPhase.moving:
        _finishMovement();
      case _RunPhase.returning:
        _finishReturn();
      case _RunPhase.celebrating:
        _nextKitchen();
      case _RunPhase.gameOver:
        return;
    }
  }

  void _commitMovement() {
    for (final timer in _prepTimers) {
      timer.cancel();
    }
    _prepTimers.clear();
    _serviceController.stop();
    _serviceController.value = 1;
    if (!widget.session.startStep()) return;
    _phase = _RunPhase.moving;
    _play(KitchenFeedbackEvent.move, haptics: false);
    _game.beginMovement(duration: _timing.movement);
    _schedulePhase(_timing.movement);
    if (mounted) setState(() {});
  }

  void _ringServiceBell() {
    if (!_isStepMode || !_acceptsInput || !widget.session.canAdvance) return;
    _play(KitchenFeedbackEvent.bell);
    _commitMovement();
  }

  void _finishMovement() {
    _game.completeMovement();
    widget.session.completeStep();
    if (widget.session.result?.failure != null) {
      _phase = _RunPhase.returning;
      _play(KitchenFeedbackEvent.failure);
      _game.beginFailureReturn(duration: _timing.failureReturn);
      _schedulePhase(_timing.failureReturn);
      if (mounted) setState(() {});
      return;
    }
    if (widget.session.result?.succeeded ?? false) {
      _phase = _RunPhase.celebrating;
      _play(KitchenFeedbackEvent.success);
      unawaited(
        widget.platform.setMusic(
          enabled: widget.preferences.musicEnabled,
          intensity: math.min(1, _musicIntensity + .18),
        ),
      );
      _schedulePhase(_timing.successHold);
      if (mounted) setState(() {});
      return;
    }
    if (widget.session.lastDeliveryCount > 0) {
      _play(KitchenFeedbackEvent.delivery);
    }
    unawaited(
      widget.platform.setMusic(
        enabled: widget.preferences.musicEnabled,
        intensity: _musicIntensity,
      ),
    );
    _beginDecision();
  }

  void _finishReturn() {
    _game.completeFailureReturn();
    if (widget.session.isGameOver) {
      _phase = _RunPhase.gameOver;
      unawaited(widget.platform.stopMusic());
      unawaited(_recordFinalScore());
      if (mounted) setState(() {});
      return;
    }
    widget.session.recoverFailure();
    _beginDecision(duration: _timing.recoveryDecision);
  }

  void _nextKitchen() {
    widget.session.nextNetwork();
    _game.resetVisuals();
    unawaited(
      widget.platform.startMusic(
        enabled: widget.preferences.musicEnabled,
        intensity: _musicIntensity,
      ),
    );
    _beginDecision();
  }

  void _rotate(String switchId) {
    if (!_acceptsInput) return;
    final before = widget.session.displayedSwitchStates[switchId];
    if (before == null) return;
    widget.session.toggleTurntable(switchId);
    final after = widget.session.displayedSwitchStates[switchId];
    if (after != null && after != before) {
      _game.animateTurntable(switchId, before, after);
      _play(KitchenFeedbackEvent.rotate);
    }
  }

  void _swipe(String switchId, double verticalVelocity) {
    if (!_acceptsInput || verticalVelocity.abs() < 40) return;
    final node = widget.session.level.puzzle.nodes[switchId];
    if (node is! SwitchNode) return;
    final leftY = widget.session.level.nodePositions[node.left]!.y;
    final rightY = widget.session.level.nodePositions[node.right]!.y;
    final wantsUpper = verticalVelocity < 0;
    final wanted = wantsUpper == (leftY < rightY)
        ? SwitchState.left
        : SwitchState.right;
    final before = widget.session.displayedSwitchStates[switchId];
    widget.session.setTurntableState(switchId, wanted);
    final after = widget.session.displayedSwitchStates[switchId];
    if (before != null && after != null && before != after) {
      _game.animateTurntable(switchId, before, after);
      _play(KitchenFeedbackEvent.rotate);
    }
  }

  void _play(
    KitchenFeedbackEvent event, {
    bool haptics = true,
    int variation = 0,
  }) {
    widget.platform.play(
      event,
      soundEnabled: widget.preferences.soundEnabled,
      hapticsEnabled: haptics && widget.preferences.hapticsEnabled,
      variation: variation,
    );
  }

  void _pause() {
    if (_paused || _phase == _RunPhase.gameOver) return;
    final elapsed = _phaseStopwatch.elapsed;
    _pausedRemaining = elapsed >= _phaseDuration
        ? Duration.zero
        : _phaseDuration - elapsed;
    _phaseTimer?.cancel();
    _phaseTimer = null;
    _phaseStopwatch.stop();
    for (final timer in _prepTimers) {
      timer.cancel();
    }
    _prepTimers.clear();
    _serviceController.stop();
    _cueController.stop();
    _game.pauseVisuals();
    widget.session.pausePlayback();
    _paused = true;
    unawaited(widget.platform.pauseMusic());
    if (mounted) setState(() {});
  }

  void _resume() {
    if (!_paused) return;
    _paused = false;
    _game.resumeVisuals();
    widget.session.resumePlayback();
    _cueController.repeat(reverse: true);
    if (_isStepMode && _phase == _RunPhase.decision) {
      unawaited(
        widget.platform.setMusic(
          enabled: widget.preferences.musicEnabled,
          intensity: _musicIntensity,
        ),
      );
      if (mounted) setState(() {});
      return;
    }
    if (_phase == _RunPhase.decision) {
      _serviceController.forward();
      _schedulePrepCues(_pausedRemaining);
    }
    unawaited(
      widget.platform.setMusic(
        enabled: widget.preferences.musicEnabled,
        intensity: _musicIntensity,
      ),
    );
    _schedulePhase(_pausedRemaining);
    if (mounted) setState(() {});
  }

  void _restart() {
    _cancelTimers();
    _paused = false;
    _topScores = const <int>[];
    _scoreRecorded = false;
    widget.session.restartShift();
    _game.resetVisuals();
    _cueController.repeat(reverse: true);
    unawaited(
      widget.platform.startMusic(
        enabled: widget.preferences.musicEnabled,
        intensity: _musicIntensity,
      ),
    );
    _beginDecision();
  }

  Future<void> _recordFinalScore() async {
    if (_scoreRecorded) return;
    _scoreRecorded = true;
    final scores = await widget.platform.recordScore(
      score: widget.session.score,
      mode: widget.preferences.mode,
      difficulty: widget.session.preferredDifficulty,
    );
    if (mounted && _phase == _RunPhase.gameOver) {
      setState(() => _topScores = scores);
    }
  }

  void _goHome() {
    _cancelTimers();
    unawaited(widget.platform.stopMusic());
    widget.onHome();
  }

  void _cancelTimers() {
    _phaseTimer?.cancel();
    _phaseTimer = null;
    for (final timer in _prepTimers) {
      timer.cancel();
    }
    _prepTimers.clear();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _pause();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        key: const Key('one-flip-ahead-surface'),
        children: <Widget>[
          Positioned.fill(
            child: Semantics(
              image: true,
              label: _boardSemantics(widget.session, widget.preferences.mode),
              child: ExcludeSemantics(
                child: GameWidget<OneFlipAheadGame>(
                  key: const Key('one-flip-ahead-board'),
                  game: _game,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final size = Size(constraints.maxWidth, constraints.maxHeight);
                return Stack(
                  children: <Widget>[
                    for (final switchId in widget.session.decisionSwitchIds)
                      _TurntableTarget(
                        key: Key('turntable-$switchId'),
                        center: oneFlipAheadNodeOffset(
                          turntablePosition(widget.session.level, switchId),
                          size,
                        ),
                        id: switchId,
                        selected: widget.session.hasCommand(
                          switchId,
                          widget.session.nextBeat,
                        ),
                        enabled: _acceptsInput,
                        progress: _serviceController,
                        actionPulse: _cueController,
                        timed: !_isStepMode,
                        onTap: () => _rotate(switchId),
                        onSwipe: (velocity) => _swipe(switchId, velocity),
                      ),
                    if (_showTutorialCue)
                      for (final switchId
                          in widget.session.decisionSwitchIds.take(1))
                        _TurntableCue(
                          center: oneFlipAheadNodeOffset(
                            turntablePosition(widget.session.level, switchId),
                            size,
                          ),
                          animation: _cueController,
                        ),
                    if (_isStepMode)
                      Positioned(
                        right: 72,
                        bottom: math.max(
                          14,
                          MediaQuery.paddingOf(context).bottom + 8,
                        ),
                        child: _ServiceBell(
                          pulse: _cueController,
                          enabled: _acceptsInput && widget.session.canAdvance,
                          showCue:
                              widget.session.level.difficulty ==
                                  PulseDifficulty.tutorial &&
                              widget.session.visibleBeat < 2,
                          onTap: _ringServiceBell,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          SafeArea(
            minimum: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: Align(
              alignment: Alignment.topCenter,
              child: _GameHud(
                session: widget.session,
                progress: _serviceController,
                showBeat: !_isStepMode,
                paused: _paused,
                onPause: _pause,
              ),
            ),
          ),
          if (_phase == _RunPhase.celebrating &&
              widget.session.lastEfficiencyBonus > 0)
            Positioned(
              top: 78,
              left: 0,
              right: 0,
              child: _EfficiencyToast(
                bonus: widget.session.lastEfficiencyBonus,
              ),
            ),
          if (_paused)
            Positioned.fill(
              child: _PauseOverlay(
                onResume: _resume,
                onRestart: _restart,
                onSettings: widget.onSettings,
                onHome: _goHome,
              ),
            ),
          if (_phase == _RunPhase.gameOver)
            Positioned.fill(
              child: _GameOverOverlay(
                score: widget.session.score,
                meals: widget.session.mealsDelivered,
                mode: widget.preferences.mode,
                difficulty: widget.session.preferredDifficulty,
                topScores: _topScores.isEmpty
                    ? <int>[widget.session.score]
                    : _topScores,
                onAgain: _restart,
                onHome: _goHome,
              ),
            ),
        ],
      ),
    );
  }

  bool get _showTutorialCue =>
      _acceptsInput &&
      widget.session.level.difficulty == PulseDifficulty.tutorial &&
      widget.session.decisionSwitchIds.isNotEmpty &&
      !widget.session.hasPendingTurn;
}

final class _EfficiencyToast extends StatelessWidget {
  const _EfficiencyToast({required this.bonus});

  final int bonus;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: '$bonus point efficiency bonus',
      child: Center(
        child: ExcludeSemantics(
          child: DecoratedBox(
            key: const Key('efficiency-bonus'),
            decoration: _hudDecoration,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 8),
              child: Text(
                '+$bonus EFFICIENCY',
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: KitchenColors.mintDark),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _GameHud extends StatelessWidget {
  const _GameHud({
    required this.session,
    required this.progress,
    required this.showBeat,
    required this.paused,
    required this.onPause,
  });

  final OneFlipAheadSession session;
  final Animation<double> progress;
  final bool showBeat;
  final bool paused;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _HudButton(
          key: const Key('pause-button'),
          label: 'Pause kitchen',
          onTap: onPause,
        ),
        const Spacer(),
        Semantics(
          label: '${session.score} points',
          child: ExcludeSemantics(
            child: DecoratedBox(
              decoration: _hudDecoration,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Text(
                  '${session.score}',
                  key: const Key('score'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: KitchenColors.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (showBeat) ...<Widget>[
          const SizedBox(width: 8),
          AnimatedBuilder(
            animation: progress,
            builder: (context, _) => Semantics(
              label: paused
                  ? 'Service beat paused'
                  : 'Next movement approaching',
              child: SizedBox.square(
                dimension: 48,
                child: DecoratedBox(
                  decoration: _hudDecoration,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: CircularProgressIndicator(
                      key: const Key('service-beat'),
                      value: progress.value,
                      strokeWidth: 5,
                      strokeCap: StrokeCap.round,
                      backgroundColor: KitchenColors.mint.withAlpha(95),
                      color: Color.lerp(
                        KitchenColors.mintDark,
                        KitchenColors.tomato,
                        progress.value,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(width: 8),
        Semantics(
          label:
              '${session.platesRemaining} of ${session.maximumPlates} plates remaining',
          child: ExcludeSemantics(
            child: DecoratedBox(
              decoration: _hudDecoration,
              child: SizedBox(
                height: 48,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (
                        var index = 0;
                        index < session.maximumPlates;
                        index += 1
                      )
                        Icon(
                          index < session.platesRemaining
                              ? Icons.dinner_dining_rounded
                              : Icons.heart_broken_rounded,
                          size: session.maximumPlates > 3 ? 17 : 22,
                          color: index < session.platesRemaining
                              ? KitchenColors.tomato
                              : KitchenColors.beltDark.withAlpha(100),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

const BoxDecoration _hudDecoration = BoxDecoration(
  color: Color(0xEDFFFDF4),
  borderRadius: BorderRadius.all(Radius.circular(99)),
  boxShadow: <BoxShadow>[
    BoxShadow(color: Color(0x286C4034), blurRadius: 8, offset: Offset(0, 3)),
  ],
);

final class _HudButton extends StatelessWidget {
  const _HudButton({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          child: const SizedBox.square(
            dimension: 48,
            child: DecoratedBox(
              decoration: _hudDecoration,
              child: Icon(Icons.pause_rounded, color: KitchenColors.ink),
            ),
          ),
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
    required this.enabled,
    required this.progress,
    required this.actionPulse,
    required this.timed,
    required this.onTap,
    required this.onSwipe,
    super.key,
  });

  final Offset center;
  final String id;
  final bool selected;
  final bool enabled;
  final Animation<double> progress;
  final Animation<double> actionPulse;
  final bool timed;
  final VoidCallback onTap;
  final ValueChanged<double> onSwipe;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: center.dx - 48,
      top: center.dy - 48,
      width: 96,
      height: 96,
      child: Semantics(
        button: true,
        enabled: enabled,
        selected: selected,
        label: 'Turntable. Tap to rotate, or swipe toward a table.',
        onTap: enabled ? onTap : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? onTap : null,
          onVerticalDragEnd: enabled
              ? (details) => onSwipe(details.primaryVelocity ?? 0)
              : null,
          child: AnimatedBuilder(
            animation: Listenable.merge(<Listenable>[progress, actionPulse]),
            builder: (context, _) => Padding(
              padding: const EdgeInsets.all(3),
              child: timed
                  ? CircularProgressIndicator(
                      value: progress.value,
                      strokeWidth: selected ? 6 : 4,
                      strokeCap: StrokeCap.round,
                      backgroundColor: Colors.white.withAlpha(70),
                      color: Color.lerp(
                        KitchenColors.mintDark,
                        KitchenColors.tomato,
                        progress.value,
                      ),
                    )
                  : DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? KitchenColors.tomato
                              : KitchenColors.mintDark,
                          width: selected ? 6 : 4,
                        ),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: KitchenColors.mustard.withAlpha(
                              (75 + actionPulse.value * 95).round(),
                            ),
                            blurRadius: 10 + actionPulse.value * 12,
                            spreadRadius: 1 + actionPulse.value * 3,
                          ),
                        ],
                      ),
                      child: const SizedBox.expand(),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _ServiceBell extends StatelessWidget {
  const _ServiceBell({
    required this.pulse,
    required this.enabled,
    required this.showCue,
    required this.onTap,
  });

  final Animation<double> pulse;
  final bool enabled;
  final bool showCue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: enabled
          ? 'Service bell. Tap to move every active dish one route segment.'
          : 'Service bell unavailable while dishes are moving.',
      onTap: enabled ? onTap : null,
      child: GestureDetector(
        key: const Key('service-bell'),
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: AnimatedBuilder(
          animation: pulse,
          builder: (context, child) {
            final pulseValue = enabled ? pulse.value : 0.0;
            return Transform.scale(
              scale: 1 + pulseValue * .055,
              child: SizedBox.square(
                dimension: 82,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: <Widget>[
                    Positioned.fill(
                      child: ExcludeSemantics(
                        child: CustomPaint(
                          painter: _ServiceBellPainter(
                            enabled: enabled,
                            pulse: pulseValue,
                          ),
                        ),
                      ),
                    ),
                    if (showCue && enabled)
                      const Positioned(
                        right: -5,
                        top: -9,
                        child: IgnorePointer(
                          child: Icon(
                            Icons.touch_app_rounded,
                            key: Key('service-bell-cue'),
                            color: KitchenColors.ink,
                            size: 35,
                            shadows: <Shadow>[
                              Shadow(color: Colors.white, blurRadius: 9),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

final class _ServiceBellPainter extends CustomPainter {
  const _ServiceBellPainter({required this.enabled, required this.pulse});

  final bool enabled;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 7);
    if (enabled) {
      canvas.drawCircle(
        center,
        35 + pulse * 4,
        Paint()
          ..color = KitchenColors.mustard.withAlpha((55 + pulse * 80).round()),
      );
    }
    final shadow = Paint()..color = KitchenColors.woodDark.withAlpha(95);
    canvas.drawOval(
      Rect.fromCenter(center: center.translate(0, 19), width: 67, height: 17),
      shadow,
    );
    final dome = Path()
      ..moveTo(center.dx - 27, center.dy + 11)
      ..quadraticBezierTo(
        center.dx - 24,
        center.dy - 17,
        center.dx,
        center.dy - 21,
      )
      ..quadraticBezierTo(
        center.dx + 24,
        center.dy - 17,
        center.dx + 27,
        center.dy + 11,
      )
      ..close();
    canvas
      ..drawPath(
        dome,
        Paint()..color = enabled ? const Color(0xFFE4D6A8) : KitchenColors.belt,
      )
      ..drawPath(
        dome,
        Paint()
          ..color = enabled ? KitchenColors.mustard : KitchenColors.beltDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: center.translate(0, 14),
            width: 66,
            height: 11,
          ),
          const Radius.circular(5),
        ),
        Paint()..color = KitchenColors.woodDark,
      )
      ..drawLine(
        center.translate(0, -21),
        center.translate(0, -31),
        Paint()
          ..color = KitchenColors.woodDark
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      )
      ..drawCircle(
        center.translate(0, -34),
        6,
        Paint()
          ..color = enabled ? KitchenColors.tomato : KitchenColors.beltDark,
      )
      ..drawArc(
        Rect.fromCenter(
          center: center.translate(-7, -6),
          width: 21,
          height: 25,
        ),
        math.pi * 1.1,
        math.pi * .65,
        false,
        Paint()
          ..color = Colors.white.withAlpha(150)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(_ServiceBellPainter oldDelegate) =>
      oldDelegate.enabled != enabled || oldDelegate.pulse != pulse;
}

final class _TurntableCue extends StatelessWidget {
  const _TurntableCue({required this.center, required this.animation});

  final Offset center;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: center.dx - 8,
      top: center.dy + 19,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: animation,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, 9 * animation.value),
            child: child,
          ),
          child: const Icon(
            Icons.touch_app_rounded,
            key: Key('turntable-cue'),
            color: KitchenColors.ink,
            size: 43,
            shadows: <Shadow>[Shadow(color: Colors.white, blurRadius: 9)],
          ),
        ),
      ),
    );
  }
}

final class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({
    required this.onResume,
    required this.onRestart,
    required this.onSettings,
    required this.onHome,
  });

  final VoidCallback onResume;
  final VoidCallback onRestart;
  final Future<void> Function() onSettings;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: KitchenColors.ink.withAlpha(205),
      child: SafeArea(
        minimum: const EdgeInsets.all(28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'KITCHEN PAUSED',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('resume-button'),
                    onPressed: onResume,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('RESUME'),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        key: const Key('restart-button'),
                        onPressed: onRestart,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                        ),
                        child: const Text('RESTART'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onSettings,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                        ),
                        child: const Text('SETTINGS'),
                      ),
                    ),
                  ],
                ),
                TextButton(
                  key: const Key('home-button'),
                  onPressed: onHome,
                  style: TextButton.styleFrom(foregroundColor: Colors.white70),
                  child: const Text('HOME'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _GameOverOverlay extends StatelessWidget {
  const _GameOverOverlay({
    required this.score,
    required this.meals,
    required this.mode,
    required this.difficulty,
    required this.topScores,
    required this.onAgain,
    required this.onHome,
  });

  final int score;
  final int meals;
  final OneFlipAheadMode mode;
  final PulseDifficulty difficulty;
  final List<int> topScores;
  final VoidCallback onAgain;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: KitchenColors.ink.withAlpha(222),
      child: SafeArea(
        minimum: const EdgeInsets.all(20),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: 300,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: KitchenColors.paper,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(26),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const Icon(
                        Icons.dinner_dining_rounded,
                        size: 58,
                        color: KitchenColors.tomato,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'SHIFT OVER',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${oneFlipAheadModeName(mode)} · ${difficultyName(difficulty)}',
                        key: const Key('score-scope'),
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(color: KitchenColors.mintDark),
                      ),
                      const SizedBox(height: 8),
                      Text('$score points · $meals dishes'),
                      const SizedBox(height: 16),
                      Semantics(
                        label: 'Top scores: ${topScores.join(', ')}',
                        child: ExcludeSemantics(
                          child: Column(
                            key: const Key('top-scores'),
                            children: <Widget>[
                              Text(
                                'TOP SCORES',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(height: 5),
                              for (
                                var index = 0;
                                index < topScores.length;
                                index++
                              )
                                SizedBox(
                                  width: 170,
                                  child: Row(
                                    children: <Widget>[
                                      Text('${index + 1}.'),
                                      const Spacer(),
                                      Text(
                                        '${topScores[index]}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: 230,
                        child: FilledButton(
                          key: const Key('again-button'),
                          onPressed: onAgain,
                          child: const Text('PLAY AGAIN'),
                        ),
                      ),
                      TextButton(onPressed: onHome, child: const Text('HOME')),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _DifficultySheet extends StatefulWidget {
  const _DifficultySheet({
    required this.selected,
    required this.selectedMode,
    required this.onSelected,
    required this.onModeSelected,
  });

  final PulseDifficulty selected;
  final OneFlipAheadMode selectedMode;
  final ValueChanged<PulseDifficulty> onSelected;
  final ValueChanged<OneFlipAheadMode> onModeSelected;

  @override
  State<_DifficultySheet> createState() => _DifficultySheetState();
}

final class _DifficultySheetState extends State<_DifficultySheet> {
  late PulseDifficulty _selected = widget.selected;
  late OneFlipAheadMode _selectedMode = widget.selectedMode;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: SizedBox(
        height: math.min(650, MediaQuery.sizeOf(context).height * .82),
        child: ListView(
          children: <Widget>[
            Text('MODE', style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            RadioGroup<OneFlipAheadMode>(
              groupValue: _selectedMode,
              onChanged: (value) {
                if (value == null) return;
                setState(() => _selectedMode = value);
                widget.onModeSelected(value);
              },
              child: Column(
                children: <Widget>[
                  for (final mode in OneFlipAheadMode.values)
                    RadioListTile<OneFlipAheadMode>(
                      key: Key('mode-${mode.name}'),
                      value: mode,
                      title: Text(oneFlipAheadModeName(mode)),
                      subtitle: Text(oneFlipAheadModeDescription(mode)),
                      contentPadding: EdgeInsets.zero,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'DIFFICULTY',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 6),
            RadioGroup<PulseDifficulty>(
              groupValue: _selected,
              onChanged: (value) {
                if (value == null) return;
                setState(() => _selected = value);
                widget.onSelected(value);
              },
              child: Column(
                children: <Widget>[
                  for (final difficulty in <PulseDifficulty>[
                    PulseDifficulty.easy,
                    PulseDifficulty.normal,
                    PulseDifficulty.hard,
                  ])
                    RadioListTile<PulseDifficulty>(
                      key: Key('difficulty-${difficulty.name}'),
                      value: difficulty,
                      title: Text(difficultyName(difficulty)),
                      subtitle: Text(
                        difficultyDescription(difficulty, mode: _selectedMode),
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _SettingsSheet extends StatefulWidget {
  const _SettingsSheet({required this.preferences, required this.onChanged});

  final OneFlipAheadPreferences preferences;
  final ValueChanged<OneFlipAheadPreferences> onChanged;

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

final class _SettingsSheetState extends State<_SettingsSheet> {
  late OneFlipAheadPreferences _preferences = widget.preferences;

  void _set(OneFlipAheadPreferences value) {
    setState(() => _preferences = value);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('SETTINGS', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          SwitchListTile(
            key: const Key('music-setting'),
            value: _preferences.musicEnabled,
            onChanged: (value) =>
                _set(_preferences.copyWith(musicEnabled: value)),
            secondary: const Icon(Icons.music_note_rounded),
            title: const Text('Music'),
          ),
          SwitchListTile(
            key: const Key('sound-setting'),
            value: _preferences.soundEnabled,
            onChanged: (value) =>
                _set(_preferences.copyWith(soundEnabled: value)),
            secondary: const Icon(Icons.volume_up_rounded),
            title: const Text('Sounds'),
          ),
          SwitchListTile(
            key: const Key('haptics-setting'),
            value: _preferences.hapticsEnabled,
            onChanged: (value) =>
                _set(_preferences.copyWith(hapticsEnabled: value)),
            secondary: const Icon(Icons.vibration_rounded),
            title: const Text('Haptics'),
          ),
        ],
      ),
    );
  }
}

NodePoint turntablePosition(OneFlipAheadLevel level, String id) =>
    level.nodePositions[id]!;

String difficultyName(PulseDifficulty difficulty) => switch (difficulty) {
  PulseDifficulty.tutorial || PulseDifficulty.easy => 'RELAXED',
  PulseDifficulty.normal => 'RUSH',
  PulseDifficulty.hard => 'CHEF',
};

String difficultyDescription(
  PulseDifficulty difficulty, {
  OneFlipAheadMode mode = OneFlipAheadMode.arcade,
}) {
  if (mode == OneFlipAheadMode.step) {
    return switch (difficulty) {
      PulseDifficulty.tutorial ||
      PulseDifficulty.easy => 'Two dishes and five plates.',
      PulseDifficulty.normal =>
        'Three dishes, shared routes, and three plates.',
      PulseDifficulty.hard =>
        'Four dishes, persistent routes, and three plates.',
    };
  }
  return switch (difficulty) {
    PulseDifficulty.tutorial ||
    PulseDifficulty.easy => 'A generous beat and five plates.',
    PulseDifficulty.normal => 'A quicker beat and three plates.',
    PulseDifficulty.hard => 'Fast decisions and four active dishes.',
  };
}

String oneFlipAheadModeName(OneFlipAheadMode mode) => switch (mode) {
  OneFlipAheadMode.arcade => 'ARCADE',
  OneFlipAheadMode.step => 'STEP',
};

String oneFlipAheadModeDescription(OneFlipAheadMode mode) => switch (mode) {
  OneFlipAheadMode.arcade =>
    'Dishes advance automatically with the musical beat.',
  OneFlipAheadMode.step =>
    'Prepare the turntables, then ring the service bell to move.',
};

String _boardSemantics(OneFlipAheadSession session, OneFlipAheadMode mode) {
  final delivered = session.deliveredPulseIds.length;
  final total = session.level.puzzle.pulses.length;
  final waiting = oneFlipAheadQueuedPulseIds(session).length;
  if (session.isGameOver) return 'Shift over. Every plate is broken.';
  if (session.result?.succeeded ?? false) {
    return 'Kitchen complete. All $total meals reached their matching tables.';
  }
  if (session.result?.failure case final failure?) {
    return switch (failure.kind) {
      PulseFailureKind.collision =>
        'Meals collided and are moving to the trash bin.',
      PulseFailureKind.wrongExit =>
        'A meal reached the wrong table and is moving to the trash bin.',
      PulseFailureKind.deadline =>
        'A meal ran out of route and is moving to the trash bin.',
    };
  }
  if (session.decisionSwitchIds.isNotEmpty) {
    if (mode == OneFlipAheadMode.step) {
      return '$delivered of $total meals delivered. $waiting waiting on the delivery conveyor. Tap or swipe every glowing turntable, then ring the service bell.';
    }
    return '$delivered of $total meals delivered. $waiting waiting on the delivery conveyor. Tap the glowing turntable or swipe it toward the matching table before the ring closes.';
  }
  if (mode == OneFlipAheadMode.step) {
    return '$delivered of $total meals delivered. $waiting waiting on the delivery conveyor. Ring the service bell to move every active dish one segment.';
  }
  return '$delivered of $total meals delivered. $waiting waiting on the delivery conveyor. The next movement happens when the ring closes.';
}

IconData oneFlipAheadFailureIcon(PulseFailureKind kind) => switch (kind) {
  PulseFailureKind.collision => Icons.breakfast_dining_outlined,
  PulseFailureKind.wrongExit => Icons.table_restaurant_outlined,
  PulseFailureKind.deadline => Icons.timer_off_outlined,
};
