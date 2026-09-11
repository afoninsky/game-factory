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
import 'kitchen_food.dart';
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

  void _play(OneFlipAheadMode mode) {
    final preferences = _preferences.copyWith(mode: mode);
    _savePreferences(preferences);
    final injected = widget.session;
    final session = injected != null && !_usedInjectedSession
        ? injected
        : OneFlipAheadSession(
            preferredDifficulty: preferences.difficulty,
            initialDifficulty: PulseDifficulty.tutorial,
            mode: mode,
            initialSeed: 101,
          );
    session.setMode(mode);
    _usedInjectedSession = injected != null;
    setState(() {
      _activeSession = session;
      _activeMode = mode;
    });
    widget.platform.play(
      KitchenFeedbackEvent.ui,
      soundEnabled: preferences.soundEnabled,
      hapticsEnabled: false,
    );
  }

  Future<void> _chooseModeAndPlay() async {
    final mode = await Navigator.of(context).push<OneFlipAheadMode>(
      _gameMenuRoute<OneFlipAheadMode>(
        _ModeScreen(selected: _preferences.mode),
      ),
    );
    if (mounted && mode != null) _play(mode);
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
    await Navigator.of(context).push<void>(
      _gameMenuRoute<void>(
        _DifficultyScreen(
          selected: _preferences.difficulty,
          onSelected: (difficulty) {
            _savePreferences(_preferences.copyWith(difficulty: difficulty));
          },
        ),
      ),
    );
  }

  Future<void> _showSettings() async {
    await Navigator.of(context).push<void>(
      _gameMenuRoute<void>(
        _SettingsScreen(preferences: _preferences, onChanged: _savePreferences),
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
              onPlay: _chooseModeAndPlay,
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
      VoidCallback action, {
      bool primary = false,
    }) {
      return SizedBox(
        width: 300,
        height: 60,
        child: FilledButton(
          key: key,
          onPressed: action,
          style: primary
              ? null
              : FilledButton.styleFrom(
                  backgroundColor: KitchenColors.paper,
                  foregroundColor: KitchenColors.woodDark,
                  side: const BorderSide(color: KitchenColors.wood, width: 1.5),
                ),
          child: Text(label),
        ),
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
                final content = Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _BurgerMark(compact: compact),
                      SizedBox(height: compact ? 8 : 14),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'ONE FLIP AHEAD',
                          key: const Key('game-title'),
                          style: Theme.of(context).textTheme.headlineLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -.6,
                                color: KitchenColors.ink,
                              ),
                        ),
                      ),
                      SizedBox(height: compact ? 4 : 7),
                      Text(
                        'Flip the route. Serve the rush.',
                        textAlign: TextAlign.center,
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
                        primary: true,
                      ),
                      const SizedBox(height: 12),
                      menuButton(
                        const Key('difficulty-button'),
                        'DIFFICULTY',
                        onDifficulty,
                      ),
                      const SizedBox(height: 12),
                      menuButton(
                        const Key('settings-button'),
                        'SETTINGS',
                        onSettings,
                      ),
                    ],
                  ),
                );
                if (constraints.maxHeight < 440 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.5) {
                  return SingleChildScrollView(child: content);
                }
                return content;
              },
            ),
          ),
        ],
      ),
    );
  }
}

final class _BurgerMark extends StatelessWidget {
  const _BurgerMark({required this.compact});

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
          padding: const EdgeInsets.all(7),
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              const Positioned.fill(
                child: CustomPaint(painter: _LogoRoutePainter()),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: KitchenColors.enamel,
                  border: Border.all(color: KitchenColors.tealBlue, width: 4),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x35613A32),
                      blurRadius: 7,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: KitchenFoodSprite(
                    dish: KitchenDish.burger,
                    size: extent * .53,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _LogoRoutePainter extends CustomPainter {
  const _LogoRoutePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final route = Paint()
      ..color = KitchenColors.mustard
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * .095
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(size.width * .05, center.dy)
        ..lineTo(center.dx, center.dy)
        ..lineTo(size.width * .9, size.height * .16),
      route,
    );
    canvas.drawPath(
      Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(size.width * .9, size.height * .84),
      route..color = KitchenColors.tomato,
    );
    for (final point in <Offset>[
      Offset(size.width * .9, size.height * .16),
      Offset(size.width * .9, size.height * .84),
    ]) {
      canvas.drawCircle(
        point,
        size.shortestSide * .075,
        Paint()..color = KitchenColors.paper,
      );
      canvas.drawCircle(
        point,
        size.shortestSide * .075,
        Paint()
          ..color = KitchenColors.tealBlue
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(_LogoRoutePainter oldDelegate) => false;
}

final class _MenuPainter extends CustomPainter {
  const _MenuPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = KitchenColors.tile);
    final tile = Paint()
      ..color = KitchenColors.grout
      ..strokeWidth = 1;
    for (var row = 0, y = 0.0; y < size.height; row += 1, y += 44) {
      for (var column = 0, x = 0.0; x < size.width; column += 1, x += 44) {
        if ((row + column).isEven) {
          canvas.drawRect(
            Rect.fromLTWH(x, y, 44, 44),
            Paint()..color = KitchenColors.tileLight.withAlpha(88),
          );
        }
      }
    }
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
    canvas
      ..drawRect(
        Rect.fromLTWH(0, 34, size.width, 8),
        Paint()..color = KitchenColors.walnut,
      )
      ..drawRect(
        Rect.fromLTWH(0, size.height - 18, size.width, 18),
        Paint()..color = KitchenColors.walnut,
      );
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
  late final KitchenMenuSequence _menus;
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
  bool _scoresLoaded = false;
  bool _paused = false;

  OneFlipAheadCadence get _timing => OneFlipAheadCadence.forDifficulty(
    widget.session.level.difficulty,
    overrideCycle: widget.cycleInterval,
    speedFactor:
        _isStepMode ||
            widget.session.level.difficulty == PulseDifficulty.tutorial
        ? 1
        : oneFlipAheadArcadeSpeedFactor(widget.session.arcadeDeliveries),
  );

  bool get _isStepMode => widget.preferences.mode == OneFlipAheadMode.step;

  bool get _acceptsInput => !_paused && _phase == _RunPhase.decision;

  @override
  void initState() {
    super.initState();
    _menus = KitchenMenuSequence(seed: widget.session.menuSeed);
    _game = OneFlipAheadGame(session: widget.session, menus: _menus);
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

  void _tapStepBackground(Offset position, Size size, double topInset) {
    if (!_isStepMode || !_acceptsInput) return;
    if (position.dy < topInset + 74) return;
    for (final switchId in widget.session.decisionSwitchIds) {
      final center = oneFlipAheadNodeOffset(
        turntablePosition(widget.session.level, switchId),
        size,
        topInset: _game.safeTopInset,
      );
      if ((position - center).distance <= 66) return;
    }
    _ringServiceBell();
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
      widget.platform.setMusic(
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
    _scoresLoaded = false;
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
      setState(() {
        _topScores = scores;
        _scoresLoaded = true;
      });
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
    _game.safeTopInset = MediaQuery.paddingOf(context).top;
    final failureKind = _phase == _RunPhase.returning
        ? widget.session.result?.failure?.kind
        : null;
    return Scaffold(
      extendBody: true,
      body: Stack(
        key: const Key('one-flip-ahead-surface'),
        children: <Widget>[
          Positioned.fill(
            child: Semantics(
              image: true,
              label: oneFlipAheadBoardSemantics(
                widget.session,
                widget.preferences.mode,
                menu: _menu,
              ),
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
                    if (_isStepMode)
                      Positioned.fill(
                        child: GestureDetector(
                          key: const Key('step-background-action'),
                          behavior: HitTestBehavior.opaque,
                          excludeFromSemantics: true,
                          onTapUp: (details) => _tapStepBackground(
                            details.localPosition,
                            size,
                            MediaQuery.paddingOf(context).top,
                          ),
                        ),
                      ),
                    for (final switchId in widget.session.interactiveSwitchIds)
                      _TurntableTarget(
                        key: Key('turntable-$switchId'),
                        center: oneFlipAheadNodeOffset(
                          turntablePosition(widget.session.level, switchId),
                          size,
                          topInset: _game.safeTopInset,
                        ),
                        id: switchId,
                        semanticLabel: oneFlipAheadTurntableSemantics(
                          widget.session,
                          switchId,
                          menu: _menu,
                        ),
                        selected: widget.session.hasCommand(
                          switchId,
                          widget.session.nextBeat,
                        ),
                        enabled: _acceptsInput,
                        progress: _serviceController,
                        actionPulse: _cueController,
                        timed: !_isStepMode,
                        urgent: widget.session.decisionSwitchIds.contains(
                          switchId,
                        ),
                        onPressChanged: (pressed) => _game.setTurntablePressed(
                          switchId,
                          pressed: pressed,
                        ),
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
                            topInset: _game.safeTopInset,
                          ),
                          animation: _cueController,
                        ),
                    if (_isStepMode)
                      Positioned(
                        right: 10,
                        bottom: math.max(
                          14,
                          MediaQuery.paddingOf(context).bottom + 8,
                        ),
                        child: _ServiceBell(
                          pulse: _cueController,
                          enabled: _acceptsInput && widget.session.canAdvance,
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
          if (_showTutorialCoach)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 66,
              left: 74,
              right: 12,
              child: _TutorialCoach(message: _tutorialCoachMessage),
            ),
          if (widget.session.level.difficulty != PulseDifficulty.tutorial)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 66,
              left: 12,
              child: _ShiftTag(
                shift: widget.session.kitchensCleared + 1,
                route: widget.session.level.templateName,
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
          if (failureKind != null)
            Positioned(
              top: 72,
              left: 10,
              right: 10,
              child: _FailureToast(kind: failureKind),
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
                mode: widget.preferences.mode,
                difficulty: widget.session.preferredDifficulty,
                newBest:
                    _scoresLoaded &&
                    _topScores.isNotEmpty &&
                    _topScores.first == widget.session.score &&
                    (_topScores.length == 1 ||
                        _topScores[1] < widget.session.score),
                achievement: oneFlipAheadRunAchievement(widget.session),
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
      !_isStepMode &&
      _acceptsInput &&
      widget.session.level.difficulty == PulseDifficulty.tutorial &&
      widget.session.decisionSwitchIds.isNotEmpty &&
      !widget.session.hasPendingTurn;

  bool get _showTutorialCoach =>
      _acceptsInput &&
      widget.session.level.difficulty == PulseDifficulty.tutorial;

  String get _tutorialCoachMessage {
    if (widget.session.decisionSwitchIds.isNotEmpty) {
      final activePulse = widget.session.level.puzzle.pulses
          .where((pulse) => widget.session.activePulseIds.contains(pulse.id))
          .firstOrNull;
      if (activePulse != null) {
        final dish = _menu.dishFor(activePulse.id).label;
        final table = _tablePositionLabel(
          widget.session.level,
          activePulse.targetExitId,
        );
        return 'FLIP NOW  •  Send $dish to the $table';
      }
      return 'FLIP NOW  •  Tap or swipe the glowing turntable';
    }
    return _isStepMode
        ? 'FIRST PLATE  •  Ring the bell to move the route'
        : 'FIRST PLATE  •  Watch the route move on the beat';
  }

  KitchenMenu get _menu => _menus.forKitchen(
    widget.session.level,
    kitchenSerial: widget.session.kitchenSerial,
    runSeed: widget.session.menuSeed,
  );
}

final class _TutorialCoach extends StatelessWidget {
  const _TutorialCoach({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: message.replaceAll('•', '.'),
      child: ExcludeSemantics(
        child: DecoratedBox(
          key: const Key('tutorial-coach'),
          decoration: BoxDecoration(
            color: KitchenColors.enamel.withAlpha(245),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: KitchenColors.mustardDark, width: 2),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x38613A32),
                blurRadius: 8,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: KitchenColors.walnut,
                fontWeight: FontWeight.w900,
                letterSpacing: .25,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _ShiftTag extends StatelessWidget {
  const _ShiftTag({required this.shift, required this.route});

  final int shift;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Shift $shift. $route route.',
      child: ExcludeSemantics(
        child: DecoratedBox(
          key: const Key('shift-route-tag'),
          decoration: BoxDecoration(
            color: KitchenColors.walnut.withAlpha(226),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: KitchenColors.mustard, width: 1.5),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 206),
              child: Text(
                'SHIFT $shift  •  ${route.toUpperCase()}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: KitchenColors.enamel,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .65,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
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

final class _FailureToast extends StatelessWidget {
  const _FailureToast({required this.kind});

  final PulseFailureKind kind;

  @override
  Widget build(BuildContext context) {
    final title = oneFlipAheadFailureTitle(kind);
    final detail = oneFlipAheadFailureDetail(kind);
    return Semantics(
      container: true,
      liveRegion: true,
      label: '$title. $detail',
      child: Center(
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 310),
            child: DecoratedBox(
              key: Key('failure-${kind.name}'),
              decoration: _hudDecoration,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      oneFlipAheadFailureIcon(kind),
                      key: Key('failure-icon-${kind.name}'),
                      color: KitchenColors.tomato,
                      size: 30,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            title.toUpperCase(),
                            key: Key('failure-title-${kind.name}'),
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: KitchenColors.ink,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                          Text(
                            detail,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: KitchenColors.woodDark),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
        const SizedBox(width: 8),
        Expanded(
          child: Align(
            alignment: Alignment.topRight,
            child: Semantics(
              label: '${session.score} points',
              child: ExcludeSemantics(
                child: DecoratedBox(
                  decoration: _hudDecoration,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${session.score}',
                        key: const Key('score'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: KitchenColors.ink,
                        ),
                      ),
                    ),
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
              excludeSemantics: true,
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
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      for (
                        var index = 0;
                        index < session.maximumPlates;
                        index += 1
                      )
                        SizedBox.square(
                          dimension: 20,
                          child: CustomPaint(
                            painter: _PlatePainter(
                              intact: index < session.platesRemaining,
                            ),
                          ),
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

final class _PlatePainter extends CustomPainter {
  const _PlatePainter({required this.intact});

  final bool intact;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .4;
    final outline = Paint()
      ..color = intact ? KitchenColors.mintDark : KitchenColors.muted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = intact ? KitchenColors.paper : KitchenColors.cream,
    );
    canvas.drawCircle(center, radius, outline);
    if (intact) {
      canvas.drawCircle(center, radius * .62, outline..strokeWidth = 1);
    } else {
      canvas.drawPath(
        Path()
          ..moveTo(center.dx + 1, center.dy - radius)
          ..lineTo(center.dx - 3, center.dy - 1)
          ..lineTo(center.dx + 3, center.dy + 1)
          ..lineTo(center.dx - 1, center.dy + radius),
        outline,
      );
    }
  }

  @override
  bool shouldRepaint(_PlatePainter oldDelegate) => intact != oldDelegate.intact;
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
    required this.semanticLabel,
    required this.selected,
    required this.enabled,
    required this.progress,
    required this.actionPulse,
    required this.timed,
    required this.urgent,
    required this.onPressChanged,
    required this.onTap,
    required this.onSwipe,
    super.key,
  });

  final Offset center;
  final String id;
  final String semanticLabel;
  final bool selected;
  final bool enabled;
  final Animation<double> progress;
  final Animation<double> actionPulse;
  final bool timed;
  final bool urgent;
  final ValueChanged<bool> onPressChanged;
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
        excludeSemantics: true,
        button: true,
        enabled: enabled,
        selected: selected,
        label: semanticLabel,
        onTap: enabled ? onTap : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => onPressChanged(true) : null,
          onTapUp: enabled ? (_) => onPressChanged(false) : null,
          onTapCancel: enabled ? () => onPressChanged(false) : null,
          onVerticalDragStart: enabled ? (_) => onPressChanged(true) : null,
          onVerticalDragCancel: enabled ? () => onPressChanged(false) : null,
          onTap: enabled ? onTap : null,
          onVerticalDragEnd: enabled
              ? (details) {
                  onPressChanged(false);
                  onSwipe(details.primaryVelocity ?? 0);
                }
              : null,
          child: AnimatedBuilder(
            animation: Listenable.merge(<Listenable>[progress, actionPulse]),
            builder: (context, _) => Padding(
              padding: const EdgeInsets.all(3),
              child: timed && urgent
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
                              urgent
                                  ? (75 + actionPulse.value * 95).round()
                                  : 45,
                            ),
                            blurRadius: urgent
                                ? 10 + actionPulse.value * 12
                                : 6,
                            spreadRadius: urgent
                                ? 1 + actionPulse.value * 3
                                : 0,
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
    required this.onTap,
  });

  final Animation<double> pulse;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      excludeSemantics: true,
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
                child: ExcludeSemantics(
                  child: CustomPaint(
                    painter: _ServiceBellPainter(
                      enabled: enabled,
                      pulse: pulseValue,
                    ),
                  ),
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

const BoxDecoration _menuPanelDecoration = BoxDecoration(
  color: KitchenColors.paper,
  borderRadius: BorderRadius.all(Radius.circular(28)),
  boxShadow: <BoxShadow>[
    BoxShadow(color: Color(0x286C4034), blurRadius: 16, offset: Offset(0, 6)),
  ],
);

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
    final compact = MediaQuery.sizeOf(context).height < 640;
    return BlockSemantics(
      child: ColoredBox(
        color: KitchenColors.ink.withAlpha(205),
        child: SafeArea(
          minimum: EdgeInsets.all(compact ? 12 : 20),
          child: Center(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 352),
                child: DecoratedBox(
                  decoration: _menuPanelDecoration,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'KITCHEN PAUSED',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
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
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            key: const Key('restart-button'),
                            onPressed: onRestart,
                            child: const Text('RESTART'),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            onPressed: onSettings,
                            child: const Text('SETTINGS'),
                          ),
                        ),
                        TextButton(
                          key: const Key('home-button'),
                          onPressed: onHome,
                          child: const Text('HOME'),
                        ),
                      ],
                    ),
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

final class _GameOverOverlay extends StatelessWidget {
  const _GameOverOverlay({
    required this.score,
    required this.mode,
    required this.difficulty,
    required this.newBest,
    required this.achievement,
    required this.topScores,
    required this.onAgain,
    required this.onHome,
  });

  final int score;
  final OneFlipAheadMode mode;
  final PulseDifficulty difficulty;
  final bool newBest;
  final String? achievement;
  final List<int> topScores;
  final VoidCallback onAgain;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 640;
    return BlockSemantics(
      child: ColoredBox(
        color: KitchenColors.ink.withAlpha(222),
        child: SafeArea(
          minimum: EdgeInsets.all(compact ? 12 : 20),
          child: Center(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: KitchenColors.enamel,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: KitchenColors.woodDark.withAlpha(90),
                    ),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x58613A32),
                        blurRadius: 18,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(compact ? 16 : 26),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          'ONE FLIP DINER',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                letterSpacing: 1.8,
                                color: KitchenColors.tomatoDark,
                              ),
                        ),
                        SizedBox(height: compact ? 2 : 4),
                        Text(
                          '${oneFlipAheadModeName(mode)} · ${difficultyName(difficulty)}',
                          key: const Key('score-scope'),
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(color: KitchenColors.mintDark),
                        ),
                        SizedBox(height: compact ? 5 : 10),
                        const _ReceiptRule(),
                        SizedBox(height: compact ? 6 : 12),
                        Text(
                          'SHIFT TOTAL',
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: KitchenColors.muted,
                                letterSpacing: 1.3,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        Semantics(
                          label: '$score points',
                          child: ExcludeSemantics(
                            child: Column(
                              children: <Widget>[
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '$score',
                                    key: const Key('final-score'),
                                    style: TextStyle(
                                      fontSize: compact ? 40 : 48,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1,
                                      color: KitchenColors.ink,
                                      height: 1.1,
                                    ),
                                  ),
                                ),
                                Text(
                                  'POINTS',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (newBest) ...<Widget>[
                          SizedBox(height: compact ? 3 : 6),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: KitchenColors.mustard,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: KitchenColors.mustardDark,
                                width: 2,
                              ),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              child: Text(
                                'NEW BEST',
                                key: Key('new-best'),
                                style: TextStyle(
                                  color: KitchenColors.walnut,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (achievement != null) ...<Widget>[
                          SizedBox(height: compact ? 5 : 9),
                          Text(
                            achievement!,
                            key: const Key('run-achievement'),
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: KitchenColors.tealBlue),
                          ),
                        ],
                        SizedBox(height: compact ? 6 : 12),
                        const _ReceiptRule(),
                        SizedBox(height: compact ? 6 : 12),
                        Semantics(
                          label: 'Top scores: ${topScores.join(', ')}',
                          child: ExcludeSemantics(
                            child: Column(
                              key: const Key('top-scores'),
                              children: <Widget>[
                                Text(
                                  'LOCAL TOP FIVE',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w900),
                                ),
                                SizedBox(height: compact ? 2 : 5),
                                for (
                                  var index = 0;
                                  index < topScores.length;
                                  index++
                                )
                                  SizedBox(
                                    width: double.infinity,
                                    child: Row(
                                      children: <Widget>[
                                        Text('${index + 1}.'),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerRight,
                                            child: Text(
                                              '${topScores[index]}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: compact ? 7 : 14),
                        const _ReceiptRule(),
                        SizedBox(height: compact ? 7 : 14),
                        SizedBox(
                          width: 230,
                          child: FilledButton(
                            key: const Key('again-button'),
                            onPressed: onAgain,
                            child: const Text('PLAY AGAIN'),
                          ),
                        ),
                        TextButton(
                          key: const Key('game-over-home-button'),
                          onPressed: onHome,
                          child: const Text('HOME'),
                        ),
                      ],
                    ),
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

final class _ReceiptRule extends StatelessWidget {
  const _ReceiptRule();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        for (var index = 0; index < 15; index += 1)
          Expanded(
            child: Container(
              height: 1.5,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              color: KitchenColors.woodDark.withAlpha(70),
            ),
          ),
      ],
    );
  }
}

PageRouteBuilder<T> _gameMenuRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
    pageBuilder: (_, animation, secondaryAnimation) => page,
  );
}

final class _ModeScreen extends StatelessWidget {
  const _ModeScreen({required this.selected});

  final OneFlipAheadMode selected;

  @override
  Widget build(BuildContext context) {
    return _GameMenuScreen(
      screenKey: const Key('mode-screen'),
      title: 'CHOOSE MODE',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _ModeButton(
            key: const Key('mode-arcade'),
            label: 'Arcade — timed',
            hint: 'DISHES MOVE TO THE BEAT',
            mode: OneFlipAheadMode.arcade,
            color: KitchenColors.tomatoDark,
            selected: selected == OneFlipAheadMode.arcade,
            onTap: () => Navigator.pop(context, OneFlipAheadMode.arcade),
          ),
          const SizedBox(height: 18),
          _ModeButton(
            key: const Key('mode-step'),
            label: 'Step — relaxed',
            hint: 'RING WHEN YOUR ROUTE IS READY',
            mode: OneFlipAheadMode.step,
            color: KitchenColors.mintDark,
            selected: selected == OneFlipAheadMode.step,
            onTap: () => Navigator.pop(context, OneFlipAheadMode.step),
          ),
        ],
      ),
    );
  }
}

final class _DifficultyScreen extends StatelessWidget {
  const _DifficultyScreen({required this.selected, required this.onSelected});

  final PulseDifficulty selected;
  final ValueChanged<PulseDifficulty> onSelected;

  @override
  Widget build(BuildContext context) {
    return _GameMenuScreen(
      screenKey: const Key('difficulty-screen'),
      title: 'DIFFICULTY',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final difficulty in <PulseDifficulty>[
            PulseDifficulty.easy,
            PulseDifficulty.normal,
            PulseDifficulty.hard,
          ]) ...<Widget>[
            _MenuChoiceButton(
              key: Key('difficulty-${difficulty.name}'),
              label: difficultyName(difficulty),
              selected: selected == difficulty,
              onTap: () {
                onSelected(difficulty);
                Navigator.pop(context);
              },
            ),
            if (difficulty != PulseDifficulty.hard) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

final class _SettingsScreen extends StatefulWidget {
  const _SettingsScreen({required this.preferences, required this.onChanged});

  final OneFlipAheadPreferences preferences;
  final ValueChanged<OneFlipAheadPreferences> onChanged;

  @override
  State<_SettingsScreen> createState() => _SettingsScreenState();
}

final class _SettingsScreenState extends State<_SettingsScreen> {
  late OneFlipAheadPreferences _preferences = widget.preferences;

  void _set(OneFlipAheadPreferences value) {
    setState(() => _preferences = value);
    widget.onChanged(value);
  }

  @override
  Widget build(BuildContext context) {
    return _GameMenuScreen(
      screenKey: const Key('settings-screen'),
      title: 'SETTINGS',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _SettingsButton(
            key: const Key('music-setting'),
            label: 'MUSIC',
            enabled: _preferences.musicEnabled,
            onTap: () => _set(
              _preferences.copyWith(musicEnabled: !_preferences.musicEnabled),
            ),
          ),
          const SizedBox(height: 14),
          _SettingsButton(
            key: const Key('sound-setting'),
            label: 'SOUNDS',
            enabled: _preferences.soundEnabled,
            onTap: () => _set(
              _preferences.copyWith(soundEnabled: !_preferences.soundEnabled),
            ),
          ),
          const SizedBox(height: 14),
          _SettingsButton(
            key: const Key('haptics-setting'),
            label: 'HAPTICS',
            enabled: _preferences.hapticsEnabled,
            onTap: () => _set(
              _preferences.copyWith(
                hapticsEnabled: !_preferences.hapticsEnabled,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _GameMenuScreen extends StatelessWidget {
  const _GameMenuScreen({
    required this.screenKey,
    required this.title,
    required this.child,
  });

  final Key screenKey;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: screenKey,
      body: Stack(
        children: <Widget>[
          const Positioned.fill(child: CustomPaint(painter: _MenuPainter())),
          SafeArea(
            minimum: const EdgeInsets.fromLTRB(18, 46, 18, 18),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    _GameBackButton(onTap: () => Navigator.pop(context)),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(width: 52),
                  ],
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final content = Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 300),
                          child: child,
                        ),
                      );
                      if (constraints.maxHeight <
                          280 * MediaQuery.textScalerOf(context).scale(1)) {
                        return SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: content,
                        );
                      }
                      return content;
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _GameBackButton extends StatelessWidget {
  const _GameBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Back',
      child: Material(
        color: KitchenColors.paper,
        shape: const CircleBorder(),
        child: InkResponse(
          key: const Key('menu-back-button'),
          onTap: onTap,
          radius: 28,
          child: const SizedBox.square(
            dimension: 52,
            child: Icon(Icons.arrow_back_rounded, color: KitchenColors.ink),
          ),
        ),
      ),
    );
  }
}

final class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.hint,
    required this.mode,
    required this.color,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final String hint;
  final OneFlipAheadMode mode;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label. $hint',
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: color,
          elevation: 5,
          shadowColor: KitchenColors.woodDark.withAlpha(95),
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(22),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: double.infinity,
              height: math.max(
                124,
                88 * MediaQuery.textScalerOf(context).scale(1),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: selected ? KitchenColors.mustard : Colors.white,
                  width: selected ? 5 : 3,
                ),
              ),
              child: Row(
                children: <Widget>[
                  _ModeRouteDemo(mode: mode),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            label,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(color: Colors.white, fontSize: 20),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          hint,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Colors.white,
                                fontSize: 11,
                                letterSpacing: .3,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _ModeRouteDemo extends StatefulWidget {
  const _ModeRouteDemo({required this.mode});

  final OneFlipAheadMode mode;

  @override
  State<_ModeRouteDemo> createState() => _ModeRouteDemoState();
}

final class _ModeRouteDemoState extends State<_ModeRouteDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.mode == OneFlipAheadMode.arcade
        ? const Duration(milliseconds: 1250)
        : const Duration(milliseconds: 2200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 43,
      width: 102,
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _ModeRoutePainter(
              progress: _controller.value,
              stepMode: widget.mode == OneFlipAheadMode.step,
            ),
          ),
        ),
      ),
    );
  }
}

final class _ModeRoutePainter extends CustomPainter {
  const _ModeRoutePainter({required this.progress, required this.stepMode});

  final double progress;
  final bool stepMode;

  @override
  void paint(Canvas canvas, Size size) {
    final route = Paint()
      ..color = Colors.white.withAlpha(205)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final start = Offset(8, size.height / 2);
    final junction = Offset(size.width * .48, size.height / 2);
    final top = Offset(size.width - 9, 7);
    final bottom = Offset(size.width - 9, size.height - 7);
    canvas
      ..drawLine(start, junction, route)
      ..drawLine(junction, top, route)
      ..drawLine(junction, bottom, route..color = Colors.white.withAlpha(95));
    canvas
      ..drawCircle(junction, 11, Paint()..color = KitchenColors.enamel)
      ..drawCircle(
        junction,
        9,
        Paint()
          ..color = KitchenColors.mustard
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    final routedProgress = stepMode
        ? Curves.easeInOut.transform((progress * 1.45).clamp(0, 1))
        : progress;
    final plate = routedProgress < .48
        ? Offset.lerp(start, junction, routedProgress / .48)!
        : Offset.lerp(junction, top, (routedProgress - .48) / .52)!;
    canvas
      ..drawCircle(plate, 9, Paint()..color = KitchenColors.enamel)
      ..drawCircle(plate, 5, Paint()..color = KitchenColors.tomato);
    if (stepMode && progress > .72) {
      final bell = Offset(size.width * .1, 8);
      canvas
        ..drawCircle(bell, 7, Paint()..color = KitchenColors.mustard)
        ..drawLine(
          bell.translate(-8, 6),
          bell.translate(8, 6),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round,
        );
    }
  }

  @override
  bool shouldRepaint(_ModeRoutePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.stepMode != stepMode;
}

final class _MenuChoiceButton extends StatelessWidget {
  const _MenuChoiceButton({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label difficulty',
      child: SizedBox(
        width: double.infinity,
        height: math.max(68, 46 * MediaQuery.textScalerOf(context).scale(1)),
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: selected
                ? KitchenColors.mintDark
                : KitchenColors.tomatoDark,
            side: BorderSide(
              color: selected ? KitchenColors.mustard : Colors.white,
              width: selected ? 4 : 2,
            ),
          ),
          child: Text(label),
        ),
      ),
    );
  }
}

final class _SettingsButton extends StatelessWidget {
  const _SettingsButton({
    required this.label,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.5;
    final stateBadge = DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(40),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: SizedBox(
          width: MediaQuery.textScalerOf(context).scale(38),
          child: Text(enabled ? 'ON' : 'OFF', textAlign: TextAlign.center),
        ),
      ),
    );
    return Semantics(
      button: true,
      toggled: enabled,
      label: '$label ${enabled ? 'on' : 'off'}',
      child: SizedBox(
        width: double.infinity,
        height: largeText ? 78 * MediaQuery.textScalerOf(context).scale(1) : 68,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: enabled
                ? KitchenColors.mintDark
                : KitchenColors.woodDark,
          ),
          child: largeText
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(label),
                    const SizedBox(height: 8),
                    stateBadge,
                  ],
                )
              : Row(
                  children: <Widget>[Text(label), const Spacer(), stateBadge],
                ),
        ),
      ),
    );
  }
}

NodePoint turntablePosition(OneFlipAheadLevel level, String id) =>
    level.nodePositions[id]!;

String difficultyName(PulseDifficulty difficulty) => switch (difficulty) {
  PulseDifficulty.tutorial || PulseDifficulty.easy => 'EASY',
  PulseDifficulty.normal => 'MEDIUM',
  PulseDifficulty.hard => 'HARD',
};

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

String? oneFlipAheadRunAchievement(OneFlipAheadSession session) {
  if (session.kitchensCleared >= 5) {
    return 'COUNTER COMMANDER  •  ${session.kitchensCleared} kitchens cleared';
  }
  if (session.mealsDelivered >= 10) {
    return 'RUSH HOUR HERO  •  ${session.mealsDelivered} plates served';
  }
  if (session.kitchensCleared >= 2) {
    return 'CLEAN COUNTER  •  ${session.kitchensCleared} kitchens cleared';
  }
  return null;
}

String oneFlipAheadBoardSemantics(
  OneFlipAheadSession session,
  OneFlipAheadMode mode, {
  KitchenMenu? menu,
}) {
  final delivered = session.deliveredPulseIds.length;
  final total = session.level.puzzle.pulses.length;
  final waiting = oneFlipAheadQueuedPulseIds(session).length;
  if (session.isGameOver) return 'Shift over. Every plate is broken.';
  if (session.result?.succeeded ?? false) {
    return 'Kitchen complete. All $total meals reached their matching tables.';
  }
  if (session.result?.failure case final failure?) {
    return '${oneFlipAheadFailureTitle(failure.kind)}. '
        '${oneFlipAheadFailureDetail(failure.kind)}';
  }
  final routes = _activeMealRouteSemantics(
    session,
    menu ?? KitchenMenu.forLevel(session.level),
  );
  if (session.interactiveSwitchIds.isNotEmpty) {
    if (mode == OneFlipAheadMode.step) {
      return '$delivered of $total meals delivered. $waiting waiting on the delivery conveyor. $routes Tap or swipe every glowing turntable, then tap the open kitchen floor or ring the service bell.';
    }
    return '$delivered of $total meals delivered. $waiting waiting on the delivery conveyor. $routes Tap or swipe any turntable toward the matching table before the ring closes.';
  }
  if (mode == OneFlipAheadMode.step) {
    return '$delivered of $total meals delivered. $waiting waiting on the delivery conveyor. $routes Tap the open kitchen floor or ring the service bell to move every active dish one segment.';
  }
  return '$delivered of $total meals delivered. $waiting waiting on the delivery conveyor. $routes The next movement happens when the ring closes.';
}

String oneFlipAheadTurntableSemantics(
  OneFlipAheadSession session,
  String switchId, {
  KitchenMenu? menu,
}) {
  final node = session.level.puzzle.nodes[switchId];
  final state = session.displayedSwitchStates[switchId];
  if (node is! SwitchNode || state == null) {
    return 'Turntable $switchId. Tap to rotate, or swipe toward a table.';
  }
  final selectedTarget = state == SwitchState.left ? node.left : node.right;
  final otherTarget = state == SwitchState.left ? node.right : node.left;
  final selectedY = session.level.nodePositions[selectedTarget]!.y;
  final otherY = session.level.nodePositions[otherTarget]!.y;
  final direction = selectedY < otherY ? 'upper' : 'lower';
  PulseDefinition? pulse;
  for (final candidate in session.level.puzzle.pulses) {
    if (session.activePulseIds.contains(candidate.id) &&
        session.visibleSnapshot?.pulsePositions[candidate.id] == switchId) {
      pulse = candidate;
      break;
    }
  }
  final meal = pulse == null
      ? ''
      : ' It holds ${(menu ?? KitchenMenu.forLevel(session.level)).dishFor(pulse.id).label}, which needs the ${_tablePositionLabel(session.level, pulse.targetExitId)}.';
  return 'Turntable $switchId points to the $direction route.$meal Tap to rotate, or swipe toward a table.';
}

String _activeMealRouteSemantics(
  OneFlipAheadSession session,
  KitchenMenu menu,
) {
  final active = session.level.puzzle.pulses
      .where((pulse) => session.activePulseIds.contains(pulse.id))
      .map(
        (pulse) =>
            '${menu.dishFor(pulse.id).label} needs the ${_tablePositionLabel(session.level, pulse.targetExitId)}',
      )
      .toList(growable: false);
  if (active.isEmpty) return '';
  return 'Active ${active.length == 1 ? 'dish' : 'dishes'}: ${active.join('; ')}.';
}

String _tablePositionLabel(OneFlipAheadLevel level, String exitId) {
  final exits = level.puzzle.nodes.values.whereType<ExitNode>().toList()
    ..sort(
      (a, b) =>
          level.nodePositions[a.id]!.y.compareTo(level.nodePositions[b.id]!.y),
    );
  final index = exits.indexWhere((exit) => exit.id == exitId);
  if (index < 0) return 'matching table';
  final positions = switch (exits.length) {
    1 => const <String>['only table'],
    2 => const <String>['upper table', 'lower table'],
    3 => const <String>['top table', 'middle table', 'bottom table'],
    4 => const <String>[
      'top table',
      'upper-middle table',
      'lower-middle table',
      'bottom table',
    ],
    _ => <String>[
      for (var position = 1; position <= exits.length; position += 1)
        'table $position from the top',
    ],
  };
  return positions[index];
}

IconData oneFlipAheadFailureIcon(PulseFailureKind kind) => switch (kind) {
  PulseFailureKind.collision => Icons.breakfast_dining_outlined,
  PulseFailureKind.wrongExit => Icons.table_restaurant_outlined,
  PulseFailureKind.deadline => Icons.timer_off_outlined,
};

String oneFlipAheadFailureTitle(PulseFailureKind kind) => switch (kind) {
  PulseFailureKind.collision => 'Dish collision',
  PulseFailureKind.wrongExit => 'Wrong table',
  PulseFailureKind.deadline => 'Route ended',
};

String oneFlipAheadFailureDetail(PulseFailureKind kind) => switch (kind) {
  PulseFailureKind.collision => 'Meals collided and are going to the trash.',
  PulseFailureKind.wrongExit => 'A meal reached a different table.',
  PulseFailureKind.deadline => 'A meal ran out of conveyor route.',
};
