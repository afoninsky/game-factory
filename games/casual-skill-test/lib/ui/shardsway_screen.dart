import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/shardsway_game.dart';
import '../game/shardsway_rules.dart';
import '../platform/game_progress_store.dart';
import '../platform/privacy_policy_launcher.dart';
import 'shardsway_theme.dart';

final class ShardswayScreen extends StatefulWidget {
  const ShardswayScreen({
    super.key,
    this.progressStore = const PlatformGameProgressStore(),
  });

  final GameProgressStore progressStore;

  @override
  State<ShardswayScreen> createState() => _ShardswayScreenState();
}

final class _ShardswayScreenState extends State<ShardswayScreen>
    with RestorationMixin, WidgetsBindingObserver {
  final RestorableInt _bestScore = RestorableInt(0);
  final RestorableInt _runNumber = RestorableInt(0);
  final RestorableBool _tutorialComplete = RestorableBool(false);
  final FocusNode _playFocus = FocusNode(debugLabel: 'Shardsway play surface');

  ShardswaySession? _session;
  ShardswayGame? _game;
  bool _paused = false;
  bool _inputDown = false;
  bool _durableProgressRequested = false;
  bool _durableProgressReady = false;
  Timer? _semanticRelease;

  @override
  String? get restorationId => 'shardsway-screen';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_bestScore, 'best-score');
    registerForRestoration(_runNumber, 'run-number');
    registerForRestoration(_tutorialComplete, 'tutorial-complete');
    _bestScore.value = sanitizeBestScore(_bestScore.value);
    if (!_durableProgressRequested) {
      _durableProgressRequested = true;
      unawaited(_restoreDurableProgress());
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _semanticRelease?.cancel();
    _playFocus.dispose();
    _bestScore.dispose();
    _runNumber.dispose();
    _tutorialComplete.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_session != null && state != AppLifecycleState.resumed) _pause();
  }

  void _startRun() {
    if (!_durableProgressReady) return;
    _semanticRelease?.cancel();
    _runNumber.value += 1;
    _persistProgress();
    final session = ShardswaySession(seed: 4109 + _runNumber.value * 7919)
      ..start();
    final game = ShardswayGame(
      session: session,
      reducedMotion: MediaQuery.disableAnimationsOf(context),
      onEvent: _handleEvent,
    );
    setState(() {
      _session = session;
      _game = game;
      _paused = false;
      _inputDown = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _playFocus.requestFocus();
    });
  }

  void _handleEvent(ShardswayEvent event) {
    if (!mounted) return;
    switch (event.type) {
      case ShardswayEventType.shardCaught:
        unawaited(HapticFeedback.selectionClick());
      case ShardswayEventType.shardsBanked:
        _tutorialComplete.value = true;
        _persistProgress();
        unawaited(HapticFeedback.mediumImpact());
        unawaited(SystemSound.play(SystemSoundType.click));
      case ShardswayEventType.recoveryReady:
        unawaited(HapticFeedback.selectionClick());
      case ShardswayEventType.coreHit:
        final score = _session?.score ?? 0;
        if (score > _bestScore.value) _bestScore.value = score;
        _persistProgress();
        unawaited(HapticFeedback.heavyImpact());
    }
    setState(() {});
  }

  void _press() {
    final session = _session;
    if (_paused || session == null || _inputDown) return;
    _inputDown = true;
    if (session.press()) {
      unawaited(HapticFeedback.selectionClick());
      setState(() {});
    }
  }

  void _release() {
    final session = _session;
    if (session == null || !_inputDown) return;
    _inputDown = false;
    if (!_paused && session.release()) setState(() {});
  }

  void _semanticPulse() {
    if (_paused || !(_session?.canPress ?? false)) return;
    _press();
    _semanticRelease?.cancel();
    _semanticRelease = Timer(const Duration(milliseconds: 760), _release);
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.space &&
        event.logicalKey != LogicalKeyboardKey.enter) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) {
      _press();
    } else if (event is KeyUpEvent) {
      _release();
    }
    return KeyEventResult.handled;
  }

  void _pause() {
    final session = _session;
    if (session == null || _paused) return;
    _semanticRelease?.cancel();
    session.cancelHold();
    _game?.pauseEngine();
    setState(() {
      _paused = true;
      _inputDown = false;
    });
  }

  void _resume() {
    if (_session == null || !_paused) return;
    _game?.resumeEngine();
    setState(() => _paused = false);
    _playFocus.requestFocus();
  }

  void _home() {
    _semanticRelease?.cancel();
    setState(() {
      _session = null;
      _game = null;
      _paused = false;
      _inputDown = false;
    });
  }

  Future<void> _openPrivacyPolicy() async {
    final opened = await const PrivacyPolicyLauncher().open();
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the privacy policy.')),
      );
    }
  }

  Future<void> _restoreDurableProgress() async {
    final progress = await widget.progressStore.load();
    if (!mounted) return;
    setState(() {
      _bestScore.value = math.max(_bestScore.value, progress.bestScore);
      _runNumber.value = math.max(_runNumber.value, progress.runNumber);
      _tutorialComplete.value =
          _tutorialComplete.value || progress.tutorialComplete;
      _durableProgressReady = true;
    });
  }

  void _persistProgress() {
    unawaited(
      widget.progressStore.save(
        GameProgress(
          bestScore: _bestScore.value,
          runNumber: _runNumber.value,
          tutorialComplete: _tutorialComplete.value,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final game = _game;
    if (session == null || game == null) {
      return _StartScreen(
        bestScore: _bestScore.value,
        onBegin: _durableProgressReady ? _startRun : null,
        onPrivacy: _openPrivacyPolicy,
      );
    }
    game.reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      container: true,
      label: 'Shardsway game ready',
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[ShardswayColors.deepBlue, ShardswayColors.ink],
            ),
          ),
          child: SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: <Widget>[
                _GameHud(
                  score: session.score,
                  bestScore: math.max(_bestScore.value, session.score),
                  onPause: _pause,
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        Focus(
                          focusNode: _playFocus,
                          autofocus: true,
                          onKeyEvent: _handleKey,
                          child: Semantics(
                            button: true,
                            label: 'Halo control',
                            value:
                                '${session.capturedCount} of ${session.config.capacity} shards caught',
                            hint: 'Press and hold to expand. Release to bank. Double tap for an assisted pulse.',
                            onTap: _semanticPulse,
                            child: Listener(
                              behavior: HitTestBehavior.opaque,
                              onPointerDown: (_) => _press(),
                              onPointerUp: (_) => _release(),
                              onPointerCancel: (_) => _release(),
                              child: RepaintBoundary(
                                child: GameWidget<ShardswayGame>(game: game),
                              ),
                            ),
                          ),
                        ),
                        if (!_tutorialComplete.value &&
                            session.phase == ShardswayPhase.playing)
                          const IgnorePointer(child: _TeachingCue()),
                        if (_paused)
                          _PauseOverlay(onResume: _resume, onHome: _home),
                        if (session.phase == ShardswayPhase.gameOver)
                          _ResultOverlay(
                            score: session.score,
                            bestScore: _bestScore.value,
                            largestBank: session.largestBank,
                            onAgain: _startRun,
                            onHome: _home,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _StartScreen extends StatelessWidget {
  const _StartScreen({
    required this.bestScore,
    required this.onBegin,
    required this.onPrivacy,
  });

  final int bestScore;
  final VoidCallback? onBegin;
  final VoidCallback onPrivacy;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Shardsway game ready',
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            const CustomPaint(painter: _StartBackdropPainter()),
            SafeArea(
              minimum: const EdgeInsets.all(8),
              child: Align(
                alignment: Alignment.topRight,
                child: TextButton.icon(
                  key: const Key('privacy-policy-link'),
                  onPressed: onPrivacy,
                  icon: const Icon(Icons.privacy_tip_outlined, size: 18),
                  label: const Text('PRIVACY'),
                ),
              ),
            ),
            SafeArea(
              minimum: const EdgeInsets.fromLTRB(24, 14, 24, 22),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxHeight < 620;
                  final heroExtent = compact ? 172.0 : 230.0;
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          SizedBox.square(
                            dimension: heroExtent,
                            child: const CustomPaint(
                              painter: _ShardswayMarkPainter(),
                            ),
                          ),
                          SizedBox(height: compact ? 8 : 18),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'SHARDSWAY',
                              key: const Key('game-title'),
                              style: Theme.of(context).textTheme.displaySmall,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Catch the rush. Bank the glow.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          SizedBox(height: compact ? 18 : 30),
                          if (bestScore > 0) ...<Widget>[
                            _Pill(label: 'BEST', value: '$bestScore'),
                            const SizedBox(height: 16),
                          ],
                          SizedBox(
                            width: double.infinity,
                            height: 58,
                            child: FilledButton.icon(
                              key: const Key('begin-button'),
                              onPressed: onBegin,
                              icon: const Icon(Icons.brightness_7_rounded),
                              label: const Text('BEGIN'),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Hold to catch  ·  Release to bank',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _GameHud extends StatelessWidget {
  const _GameHud({
    required this.score,
    required this.bestScore,
    required this.onPause,
  });

  final int score;
  final int bestScore;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 66,
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              label: 'Score $score',
              liveRegion: true,
              child: Text(
                score.toString().padLeft(4, '0'),
                key: const Key('score-value'),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ),
          ),
          _Pill(label: 'BEST', value: '$bestScore'),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            key: const Key('pause-button'),
            tooltip: 'Pause',
            onPressed: onPause,
            icon: const Icon(Icons.pause_rounded),
          ),
        ],
      ),
    );
  }
}

final class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ShardswayColors.panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x3379F2C7)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: ShardswayColors.quiet,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _TeachingCue extends StatelessWidget {
  const _TeachingCue();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: const Alignment(0, .72),
      child: FractionallySizedBox(
        widthFactor: .94,
        child: Semantics(
          liveRegion: true,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: ShardswayColors.panel,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0x6679F2C7)),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: <Widget>[
                  Icon(Icons.touch_app_rounded, color: ShardswayColors.mint),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'HOLD TO CATCH  ·  RELEASE TO BANK',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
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

final class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({required this.onResume, required this.onHome});

  final VoidCallback onResume;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return _ModalCard(
      semanticsLabel: 'Game paused',
      title: 'PAUSED',
      subtitle: 'The shard field is frozen.',
      primaryLabel: 'RESUME',
      primaryKey: const Key('resume-button'),
      onPrimary: onResume,
      secondaryLabel: 'HOME',
      onSecondary: onHome,
    );
  }
}

final class _ResultOverlay extends StatelessWidget {
  const _ResultOverlay({
    required this.score,
    required this.bestScore,
    required this.largestBank,
    required this.onAgain,
    required this.onHome,
  });

  final int score;
  final int bestScore;
  final int largestBank;
  final VoidCallback onAgain;
  final VoidCallback onHome;

  String get _tip {
    if (score == 0) return 'Grow past the inner guide before a shard arrives.';
    if (largestBank < 2) {
      return 'Hold for a pair, then bank before recovery gets risky.';
    }
    return 'Watch the next path before filling all four notches.';
  }

  @override
  Widget build(BuildContext context) {
    return _ModalCard(
      semanticsLabel: 'Run over. Score $score. Best $bestScore.',
      eyebrow: 'CORE HIT',
      title: '$score',
      subtitle: 'BEST $bestScore  ·  LARGEST BANK $largestBank\n$_tip',
      primaryLabel: 'AGAIN',
      primaryKey: const Key('again-button'),
      onPrimary: onAgain,
      secondaryLabel: 'HOME',
      onSecondary: onHome,
    );
  }
}

final class _ModalCard extends StatelessWidget {
  const _ModalCard({
    required this.semanticsLabel,
    required this.title,
    required this.subtitle,
    required this.primaryLabel,
    required this.primaryKey,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
    this.eyebrow,
  });

  final String semanticsLabel;
  final String? eyebrow;
  final String title;
  final String subtitle;
  final String primaryLabel;
  final Key primaryKey;
  final VoidCallback onPrimary;
  final String secondaryLabel;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) {
    return BlockSemantics(
      key: const Key('modal-semantics-blocker'),
      child: ColoredBox(
        color: const Color(0xB3070A15),
        child: Center(
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: semanticsLabel,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: ShardswayColors.deepBlue,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: const Color(0x6679F2C7)),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x99000000),
                      blurRadius: 40,
                      offset: Offset(0, 18),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (eyebrow != null) ...<Widget>[
                        Text(
                          eyebrow!,
                          style: const TextStyle(
                            color: ShardswayColors.coral,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.8,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.displaySmall,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        subtitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          key: primaryKey,
                          onPressed: onPrimary,
                          child: Text(primaryLabel),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: onSecondary,
                          child: Text(secondaryLabel),
                        ),
                      ),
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

final class _StartBackdropPainter extends CustomPainter {
  const _StartBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFF151F43),
            ShardswayColors.ink,
            Color(0xFF170D2D),
          ],
        ).createShader(bounds),
    );
    final line = Paint()
      ..color = ShardswayColors.lavender.withAlpha(18)
      ..strokeWidth = 1;
    for (var x = -size.height; x < size.width + size.height; x += 44) {
      canvas.drawLine(Offset(x, 0), Offset(x - size.height, size.height), line);
    }
  }

  @override
  bool shouldRepaint(_StartBackdropPainter oldDelegate) => false;
}

final class _ShardswayMarkPainter extends CustomPainter {
  const _ShardswayMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * .38;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..color = ShardswayColors.mint.withAlpha(42),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -.9,
      4.85,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..shader = const SweepGradient(
          colors: <Color>[
            ShardswayColors.mint,
            ShardswayColors.coral,
            ShardswayColors.mint,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.drawCircle(
      center,
      size.shortestSide * .115,
      Paint()..color = ShardswayColors.ivory,
    );
    for (var index = 0; index < 3; index += 1) {
      final angle = -.55 + index * 1.25;
      final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      final diamond = Path()
        ..moveTo(point.dx + 10, point.dy)
        ..lineTo(point.dx, point.dy + 7)
        ..lineTo(point.dx - 10, point.dy)
        ..lineTo(point.dx, point.dy - 7)
        ..close();
      canvas.drawPath(diamond, Paint()..color = ShardswayColors.violet);
    }
  }

  @override
  bool shouldRepaint(_ShardswayMarkPainter oldDelegate) => false;
}
