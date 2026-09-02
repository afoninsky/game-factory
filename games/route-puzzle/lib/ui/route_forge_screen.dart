import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/route_forge.dart';
import '../game/route_forge_game.dart';
import '../game/route_forge_session.dart';
import '../platform/privacy_policy_launcher.dart';
import 'route_forge_theme.dart';

class RouteForgeScreen extends StatefulWidget {
  const RouteForgeScreen({
    super.key,
    required this.seedSource,
    required this.feedback,
    required this.privacyPolicyLauncher,
    this.initialSession,
  });

  final ForgeSeedSource seedSource;
  final ForgeFeedback feedback;
  final PrivacyPolicyLauncher privacyPolicyLauncher;
  final String? initialSession;

  @override
  State<RouteForgeScreen> createState() => _RouteForgeScreenState();
}

class _RouteForgeScreenState extends State<RouteForgeScreen>
    with RestorationMixin, WidgetsBindingObserver {
  final RestorableStringN _restoredSession = RestorableStringN(null);
  RouteForgeSession? _session;
  RouteForgeGame? _game;
  bool _showSettings = false;
  bool _showHelp = false;
  bool _resumeAfterOverlay = false;

  @override
  String get restorationId => 'route_forge_screen';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_restoredSession, 'saved_session');
    _session?.removeListener(_saveAndRebuild);
    _session?.dispose();
    final session = RouteForgeSession.restore(
      seedSource: widget.seedSource,
      feedback: widget.feedback,
      encoded: _restoredSession.value ?? widget.initialSession,
    );
    session.addListener(_saveAndRebuild);
    _session = session;
    _game = RouteForgeGame(session: session);
    _restoredSession.value = session.encode();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _session?.pause();
    }
  }

  void _saveAndRebuild() {
    final session = _session;
    if (session == null) {
      return;
    }
    _restoredSession.value = session.encode();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session?.removeListener(_saveAndRebuild);
    _session?.dispose();
    _restoredSession.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final game = _game;
    if (session == null || game == null) {
      return const ColoredBox(color: ForgeColors.night);
    }
    return Scaffold(
      body: Semantics(
        container: true,
        label: 'Route Forge game ready',
        child: Stack(
          fit: StackFit.expand,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final wide =
                    constraints.maxWidth >= 820 && constraints.maxHeight >= 560;
                return wide
                    ? _WideLayout(
                        key: const Key('wide-layout'),
                        session: session,
                        game: game,
                        onPause: session.pause,
                        onSettings: _openSettings,
                        onHelp: _openHelp,
                      )
                    : _CompactLayout(
                        key: const Key('compact-layout'),
                        session: session,
                        game: game,
                        onPause: session.pause,
                        onSettings: _openSettings,
                        onHelp: _openHelp,
                      );
              },
            ),
            if (!session.tutorialIntroDismissed)
              _TutorialIntro(onStart: session.beginTutorial)
            else if (_showHelp)
              _HelpOverlay(onClose: _closeHelp)
            else if (_showSettings)
              _SettingsOverlay(
                session: session,
                onClose: _closeSettings,
                onPrivacyPolicy: _openPrivacyPolicy,
              )
            else if (session.awaitingTutorialFinish)
              _TutorialResult(
                onFinish: session.finishTutorial,
                onReplay: session.replayTutorial,
              )
            else if (session.tutorialSeen && session.engine.isSolved)
              _ResultOverlay(
                session: session,
                onNext: session.nextPuzzle,
                onReplay: session.replayPuzzle,
              )
            else if (session.isPaused)
              _PauseOverlay(
                onResume: session.resume,
                onRestart: session.restartPuzzle,
                onSettings: _openSettings,
              ),
          ],
        ),
      ),
    );
  }

  void _openSettings() {
    final session = _session!;
    _resumeAfterOverlay = !session.isPaused;
    session.pause();
    setState(() => _showSettings = true);
  }

  void _closeSettings() {
    setState(() => _showSettings = false);
    if (_resumeAfterOverlay) {
      _session!.resume();
    }
    _resumeAfterOverlay = false;
  }

  void _openHelp() {
    final session = _session!;
    _resumeAfterOverlay = !session.isPaused;
    session.pause();
    setState(() => _showHelp = true);
  }

  void _closeHelp() {
    setState(() => _showHelp = false);
    if (_resumeAfterOverlay) {
      _session!.resume();
    }
    _resumeAfterOverlay = false;
  }

  Future<void> _openPrivacyPolicy() async {
    var opened = false;
    try {
      opened = await widget.privacyPolicyLauncher.open();
    } on PlatformException {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the privacy policy.')),
      );
    }
  }
}

class _CompactLayout extends StatelessWidget {
  const _CompactLayout({
    super.key,
    required this.session,
    required this.game,
    required this.onPause,
    required this.onSettings,
    required this.onHelp,
  });

  final RouteForgeSession session;
  final RouteForgeGame game;
  final VoidCallback onPause;
  final VoidCallback onSettings;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          _TopBar(
            session: session,
            compact: true,
            onPause: onPause,
            onSettings: onSettings,
            onHelp: onHelp,
          ),
          _Prompt(session: session, compact: true),
          Expanded(child: _GameStage(game: game)),
          _Rack(session: session, horizontal: true),
          _ActionBar(session: session, compact: true),
        ],
      ),
    );
  }
}

class _WideLayout extends StatelessWidget {
  const _WideLayout({
    super.key,
    required this.session,
    required this.game,
    required this.onPause,
    required this.onSettings,
    required this.onHelp,
  });

  final RouteForgeSession session;
  final RouteForgeGame game;
  final VoidCallback onPause;
  final VoidCallback onSettings;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final panelWidth = math.min(390.0, constraints.maxWidth * 0.38);
          return Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: _GameStage(game: game),
                ),
              ),
              SizedBox(
                width: panelWidth,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: ForgeColors.board,
                    border: Border(
                      left: BorderSide(color: ForgeColors.passage),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _TopBar(
                          session: session,
                          compact: false,
                          onPause: onPause,
                          onSettings: onSettings,
                          onHelp: onHelp,
                        ),
                        const SizedBox(height: 22),
                        _Prompt(session: session, compact: false),
                        const SizedBox(height: 22),
                        Text(
                          'ROUTE PIECES',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 10),
                        _Rack(session: session, horizontal: false),
                        const SizedBox(height: 18),
                        _ActionBar(session: session, compact: false),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _GameStage extends StatelessWidget {
  const _GameStage({required this.game});

  final RouteForgeGame game;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660, maxHeight: 660),
        child: GameWidget<RouteForgeGame>(
          key: const Key('route-forge-game'),
          game: game,
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.session,
    required this.compact,
    required this.onPause,
    required this.onSettings,
    required this.onHelp,
  });

  final RouteForgeSession session;
  final bool compact;
  final VoidCallback onPause;
  final VoidCallback onSettings;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final narrowCompact = compact && MediaQuery.sizeOf(context).width < 360;
    final brand = Semantics(
      header: true,
      child: Text(
        compact ? (narrowCompact ? 'R / F' : 'ROUTE / FORGE') : 'ROUTE\nFORGE',
        maxLines: compact ? 1 : 2,
        softWrap: false,
        overflow: TextOverflow.fade,
        style: compact
            ? Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: ForgeColors.ivory, letterSpacing: 1.2)
            : Theme.of(context).textTheme.displaySmall,
      ),
    );
    final controls = <Widget>[
      IconButton(
        tooltip: 'Help',
        onPressed: onHelp,
        icon: const Icon(Icons.help_outline_rounded),
      ),
      IconButton(
        tooltip: 'Pause',
        onPressed: onPause,
        icon: const Icon(Icons.pause_rounded),
      ),
      IconButton(
        tooltip: 'Settings',
        onPressed: onSettings,
        icon: const Icon(Icons.tune_rounded),
      ),
    ];
    if (!compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          brand,
          const SizedBox(height: 16),
          _Stats(session: session),
          const SizedBox(height: 8),
          Row(children: controls),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 6, 2),
      child: Row(
        children: [
          Expanded(child: brand),
          _Stats(session: session, compact: true),
          ...controls,
        ],
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.session, this.compact = false});

  final RouteForgeSession session;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final engine = session.engine;
    final label =
        '${engine.piecesRemaining}/${engine.puzzle.placementBudget} PIECES';
    if (compact) {
      return Semantics(
        label: '$label remaining, elapsed ${session.elapsedLabel}',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: engine.isBudgetExhausted
                    ? ForgeColors.vermilion
                    : ForgeColors.amber,
                fontSize: 10,
              ),
            ),
            Text(
              session.elapsedLabel,
              key: const Key('puzzle-timer'),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: ForgeColors.ivory,
                fontSize: 11,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _StatChip(label: session.difficulty.label),
        _StatChip(label: label),
        _StatChip(
          key: const Key('puzzle-timer'),
          label: 'TIME ${session.elapsedLabel}',
        ),
        _StatChip(label: '${session.puzzlesSolved} SOLVED'),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ForgeColors.panel,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: ForgeColors.passage),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Text(label, style: Theme.of(context).textTheme.labelLarge),
      ),
    );
  }
}

class _Prompt extends StatelessWidget {
  const _Prompt({required this.session, required this.compact});

  final RouteForgeSession session;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final danger = session.engine.isBudgetExhausted;
    final color = danger ? ForgeColors.vermilion : ForgeColors.cyan;
    return Semantics(
      liveRegion: true,
      label: session.prompt,
      child: Container(
        key: const Key('route-prompt'),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 18 : 14,
          vertical: compact ? 7 : 12,
        ),
        decoration: BoxDecoration(
          color: color.withAlpha(18),
          border: Border(
            left: compact
                ? BorderSide.none
                : BorderSide(color: color, width: 2),
            bottom: compact
                ? BorderSide(color: color.withAlpha(85))
                : BorderSide.none,
          ),
        ),
        child: Row(
          children: [
            Icon(
              danger ? Icons.route_rounded : Icons.alt_route_rounded,
              color: color,
              size: compact ? 18 : 21,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                session.prompt,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: color, fontSize: compact ? 11 : 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Rack extends StatelessWidget {
  const _Rack({required this.session, required this.horizontal});

  final RouteForgeSession session;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final rack = session.engine.puzzle.rack;
    if (horizontal) {
      return SizedBox(
        height: 82,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 7),
          scrollDirection: Axis.horizontal,
          itemCount: rack.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) =>
              _RackToken(session: session, index: index),
        ),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var index = 0; index < rack.length; index += 1)
          _RackToken(session: session, index: index),
      ],
    );
  }
}

class _RackToken extends StatelessWidget {
  const _RackToken({required this.session, required this.index});

  final RouteForgeSession session;
  final int index;

  @override
  Widget build(BuildContext context) {
    final engine = session.engine;
    final used = engine.isTokenUsed(index);
    final selected = engine.selectedToken == index;
    final piece = engine.pieceForToken(index);
    final kindLabel = piece.kind == ForgePieceKind.straight
        ? 'Straight'
        : 'Bend';
    return Semantics(
      button: true,
      selected: selected,
      enabled: !used,
      label: '$kindLabel route piece ${index + 1}${used ? ', used' : ''}',
      child: Material(
        color: selected ? ForgeColors.cyan.withAlpha(34) : ForgeColors.panel,
        shape: RoundedRectangleBorder(
          side: BorderSide(
            color: selected ? ForgeColors.cyan : ForgeColors.passage,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: InkWell(
          key: Key('rack-token-$index'),
          borderRadius: BorderRadius.circular(14),
          onTap: used ? null : () => session.selectToken(index),
          child: SizedBox(
            width: 58,
            height: 64,
            child: Opacity(
              opacity: used ? 0.28 : 1,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CustomPaint(
                    size: const Size.square(34),
                    painter: _PieceGlyphPainter(
                      piece,
                      selected ? ForgeColors.cyan : ForgeColors.ivory,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    piece.kind == ForgePieceKind.straight ? 'LINE' : 'BEND',
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(fontSize: 8, color: ForgeColors.muted),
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

class _PieceGlyphPainter extends CustomPainter {
  const _PieceGlyphPainter(this.piece, this.color);

  final ForgePiece piece;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 6;
    for (final port in piece.ports) {
      canvas.drawLine(
        center,
        Offset(
          center.dx + port.columnDelta * size.width * 0.38,
          center.dy + port.rowDelta * size.height * 0.38,
        ),
        paint,
      );
    }
    canvas.drawCircle(center, 4, Paint()..color = ForgeColors.night);
  }

  @override
  bool shouldRepaint(_PieceGlyphPainter oldDelegate) =>
      oldDelegate.piece.kind != piece.kind ||
      oldDelegate.piece.normalizedRotation != piece.normalizedRotation ||
      oldDelegate.color != color;
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.session, required this.compact});

  final RouteForgeSession session;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final engine = session.engine;
    final buttons = <Widget>[
      OutlinedButton.icon(
        key: const Key('rotate-piece'),
        onPressed: engine.selectedToken == null ? null : session.rotateSelected,
        icon: const Icon(Icons.rotate_right_rounded),
        label: const Text('Rotate'),
      ),
      OutlinedButton.icon(
        key: const Key('undo-route'),
        onPressed: engine.placements.isEmpty ? null : session.undo,
        icon: const Icon(Icons.undo_rounded),
        label: const Text('Undo'),
      ),
      OutlinedButton.icon(
        key: const Key('restart-route'),
        onPressed: session.restartPuzzle,
        icon: const Icon(Icons.replay_rounded),
        label: const Text('Restart'),
      ),
    ];
    if (compact) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(10, 3, 10, 8),
        child: Row(
          children: [
            for (var index = 0; index < buttons.length; index += 1) ...[
              if (index > 0) const SizedBox(width: 7),
              Expanded(child: buttons[index]),
            ],
          ],
        ),
      );
    }
    return Wrap(spacing: 8, runSpacing: 8, children: buttons);
  }
}

class _TutorialIntro extends StatelessWidget {
  const _TutorialIntro({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return _OverlayScrim(
      child: _OverlayCard(
        eyebrow: 'PICTURE GUIDE',
        title: 'Connect both knots.',
        icon: Icons.alt_route_rounded,
        bodyWidget: const _TutorialDiagram(showSteps: true),
        action: FilledButton.icon(
          key: const Key('tutorial-start'),
          onPressed: onStart,
          icon: const Icon(Icons.touch_app_rounded),
          label: const Text('Try the route'),
        ),
      ),
    );
  }
}

class _TutorialResult extends StatelessWidget {
  const _TutorialResult({required this.onFinish, required this.onReplay});

  final VoidCallback onFinish;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    return _OverlayScrim(
      child: _OverlayCard(
        eyebrow: 'SIGNAL DELIVERED',
        title: 'Route complete',
        icon: Icons.bolt_rounded,
        bodyWidget: const _TutorialDiagram(showSteps: false),
        action: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton.icon(
              key: const Key('tutorial-finish'),
              onPressed: onFinish,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text('Start Route Forge'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('tutorial-replay'),
              onPressed: onReplay,
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Replay tutorial'),
            ),
          ],
        ),
      ),
    );
  }
}

class _TutorialDiagram extends StatelessWidget {
  const _TutorialDiagram({required this.showSteps});

  final bool showSteps;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: showSteps
          ? 'Picture guide: choose a route piece, rotate it, then place it to connect the two equal amber knots.'
          : 'Picture: a completed route carries a signal between two equal amber knots.',
      child: SizedBox(
        key: showSteps
            ? const Key('tutorial-diagram')
            : const Key('tutorial-result-diagram'),
        height: showSteps ? 230 : 118,
        child: CustomPaint(
          painter: _TutorialDiagramPainter(showSteps: showSteps),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _TutorialDiagramPainter extends CustomPainter {
  const _TutorialDiagramPainter({required this.showSteps});

  final bool showSteps;

  @override
  void paint(Canvas canvas, Size size) {
    final panelPaint = Paint()..color = ForgeColors.board;
    final borderPaint = Paint()
      ..color = ForgeColors.passage
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final mainPanel = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, 104),
      const Radius.circular(18),
    );
    canvas
      ..drawRRect(mainPanel, panelPaint)
      ..drawRRect(mainPanel, borderPaint);

    final routeY = 52.0;
    final first = Offset(size.width * 0.16, routeY);
    final second = Offset(size.width * 0.84, routeY);
    canvas.drawLine(
      first,
      second,
      Paint()
        ..color = ForgeColors.passage
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 18,
    );
    canvas.drawLine(
      first,
      second,
      Paint()
        ..color = ForgeColors.ivory
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 9,
    );
    canvas.drawLine(
      first,
      second,
      Paint()
        ..color = ForgeColors.cyan
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3,
    );
    _drawKnot(canvas, first);
    _drawKnot(canvas, second);
    canvas.drawCircle(
      Offset.lerp(first, second, showSteps ? 0.48 : 0.72)!,
      8,
      Paint()..color = ForgeColors.cyan,
    );

    if (!showSteps) {
      return;
    }

    final gap = 8.0;
    final stepWidth = (size.width - gap * 2) / 3;
    for (var index = 0; index < 3; index += 1) {
      final rect = Rect.fromLTWH(
        index * (stepWidth + gap),
        120,
        stepWidth,
        102,
      );
      final panel = RRect.fromRectAndRadius(rect, const Radius.circular(15));
      canvas
        ..drawRRect(panel, panelPaint)
        ..drawRRect(panel, borderPaint);
      switch (index) {
        case 0:
          _drawChooseStep(canvas, rect);
        case 1:
          _drawRotateStep(canvas, rect);
        case 2:
          _drawPlaceStep(canvas, rect);
      }
    }
  }

  void _drawChooseStep(Canvas canvas, Rect rect) {
    final token = RRect.fromRectAndRadius(
      Rect.fromCenter(center: rect.center, width: 54, height: 68),
      const Radius.circular(13),
    );
    canvas
      ..drawRRect(token, Paint()..color = ForgeColors.cyan.withAlpha(30))
      ..drawRRect(
        token,
        Paint()
          ..color = ForgeColors.cyan
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      )
      ..drawLine(
        rect.center - const Offset(18, 0),
        rect.center + const Offset(18, 0),
        Paint()
          ..color = ForgeColors.ivory
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 8,
      )
      ..drawCircle(rect.center, 5, Paint()..color = ForgeColors.night);
  }

  void _drawRotateStep(Canvas canvas, Rect rect) {
    final center = rect.center;
    final routePaint = Paint()
      ..color = ForgeColors.ivory
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 8;
    canvas
      ..drawLine(center, center - const Offset(0, 20), routePaint)
      ..drawLine(center, center + const Offset(20, 0), routePaint)
      ..drawCircle(center, 5, Paint()..color = ForgeColors.night)
      ..drawArc(
        Rect.fromCircle(center: center, radius: 36),
        math.pi * 0.12,
        math.pi * 1.22,
        false,
        Paint()
          ..color = ForgeColors.cyan
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3,
      );
    final arrow = Path()
      ..moveTo(center.dx - 28, center.dy - 22)
      ..lineTo(center.dx - 17, center.dy - 22)
      ..lineTo(center.dx - 24, center.dy - 12)
      ..close();
    canvas.drawPath(arrow, Paint()..color = ForgeColors.cyan);
  }

  void _drawPlaceStep(Canvas canvas, Rect rect) {
    final center = rect.center - const Offset(0, 7);
    final gridPaint = Paint()
      ..color = ForgeColors.passage
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (var offset = -1; offset <= 1; offset += 1) {
      final delta = offset * 20.0;
      canvas
        ..drawLine(
          Offset(center.dx - 30, center.dy + delta),
          Offset(center.dx + 30, center.dy + delta),
          gridPaint,
        )
        ..drawLine(
          Offset(center.dx + delta, center.dy - 30),
          Offset(center.dx + delta, center.dy + 30),
          gridPaint,
        );
    }
    canvas
      ..drawCircle(center, 12, Paint()..color = ForgeColors.cyan.withAlpha(70))
      ..drawCircle(center, 5, Paint()..color = ForgeColors.cyan)
      ..drawCircle(
        center + const Offset(17, 30),
        10,
        Paint()..color = ForgeColors.ivory,
      );
  }

  void _drawKnot(Canvas canvas, Offset center) {
    canvas
      ..drawCircle(center, 18, Paint()..color = ForgeColors.amber)
      ..drawCircle(center, 11, Paint()..color = ForgeColors.night)
      ..drawCircle(center, 4, Paint()..color = ForgeColors.amber);
  }

  @override
  bool shouldRepaint(_TutorialDiagramPainter oldDelegate) =>
      oldDelegate.showSteps != showSteps;
}

class _ResultOverlay extends StatelessWidget {
  const _ResultOverlay({
    required this.session,
    required this.onNext,
    required this.onReplay,
  });

  final RouteForgeSession session;
  final VoidCallback onNext;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    return _OverlayScrim(
      child: _OverlayCard(
        title: 'Done',
        icon: Icons.check_rounded,
        bodyWidget: _ResultStatsTable(session: session),
        action: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('replay-puzzle'),
                onPressed: onReplay,
                child: const Text('Replay'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                key: const Key('next-puzzle'),
                onPressed: onNext,
                child: const Text('Next route'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultStatsTable extends StatelessWidget {
  const _ResultStatsTable({required this.session});

  final RouteForgeSession session;

  @override
  Widget build(BuildContext context) {
    return Table(
      key: const Key('result-stats-table'),
      columnWidths: const <int, TableColumnWidth>{
        0: FlexColumnWidth(),
        1: FlexColumnWidth(),
      },
      border: const TableBorder(
        horizontalInside: BorderSide(color: ForgeColors.passage),
      ),
      children: <TableRow>[
        _row(context, 'Time', session.elapsedLabel),
        _row(context, 'Difficulty', session.difficulty.label),
        _row(context, 'Correction', '${session.engine.corrections}'),
      ],
    );
  }

  TableRow _row(BuildContext context, String label, String value) {
    return TableRow(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: ForgeColors.ivory,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({
    required this.onResume,
    required this.onRestart,
    required this.onSettings,
  });

  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    return _OverlayScrim(
      child: _OverlayCard(
        eyebrow: 'PAUSED',
        title: 'Route held',
        icon: Icons.pause_rounded,
        body: const ['Your placements and generated puzzle are saved locally.'],
        action: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FilledButton(
              key: const Key('resume-game'),
              onPressed: onResume,
              child: const Text('Resume route'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onRestart,
                    child: const Text('Restart'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: onSettings,
                    child: const Text('Settings'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpOverlay extends StatelessWidget {
  const _HelpOverlay({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return _OverlayScrim(
      child: _OverlayCard(
        eyebrow: 'HOW TO READ THE BOARD',
        title: 'Plan before you spend',
        icon: Icons.map_outlined,
        body: const [
          'Goal: build one continuous connector between both amber knots.',
          'Dim corridors are legal passages. A piece cannot point through a wall or conflict with a neighboring connector.',
          'The rack contains decoys. Running out of budget is not permanent—undo, rotate, and try another branch.',
        ],
        action: FilledButton(
          key: const Key('close-help'),
          onPressed: onClose,
          child: const Text('Return to route'),
        ),
      ),
    );
  }
}

class _SettingsOverlay extends StatelessWidget {
  const _SettingsOverlay({
    required this.session,
    required this.onClose,
    required this.onPrivacyPolicy,
  });

  final RouteForgeSession session;
  final VoidCallback onClose;
  final VoidCallback onPrivacyPolicy;

  @override
  Widget build(BuildContext context) {
    return _OverlayScrim(
      child: _OverlayCard(
        eyebrow: 'SETTINGS',
        title: 'Field controls',
        icon: Icons.tune_rounded,
        bodyWidget: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              key: const Key('sound-setting'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Game audio'),
              subtitle: const Text('Uses the Android media volume.'),
              value: session.soundEnabled,
              onChanged: session.setSoundEnabled,
            ),
            SwitchListTile(
              key: const Key('haptics-setting'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Haptics'),
              subtitle: const Text('Uses a short game vibration pattern.'),
              value: session.hapticsEnabled,
              onChanged: session.setHapticsEnabled,
            ),
            const SizedBox(height: 8),
            Text('DIFFICULTY', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final difficulty in ForgeDifficulty.values)
                  ChoiceChip(
                    key: Key('difficulty-${difficulty.name}'),
                    label: Text(difficulty.label),
                    selected: session.difficulty == difficulty,
                    onSelected: (_) => session.setDifficulty(difficulty),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'BEST ${session.difficulty.label.toUpperCase()}  '
              '${session.bestElapsedLabelFor(session.difficulty)}',
              key: const Key('best-performance'),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: ForgeColors.amber,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              key: const Key('privacy-policy-link'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacy policy'),
              subtitle: const Text('Opens in your browser.'),
              trailing: const Icon(Icons.open_in_new_rounded),
              onTap: onPrivacyPolicy,
            ),
          ],
        ),
        action: FilledButton(
          key: const Key('close-settings'),
          onPressed: onClose,
          child: const Text('Done'),
        ),
      ),
    );
  }
}

class _OverlayScrim extends StatelessWidget {
  const _OverlayScrim({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: ForgeColors.night.withAlpha(238),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _OverlayCard extends StatelessWidget {
  const _OverlayCard({
    this.eyebrow,
    required this.title,
    required this.icon,
    this.body = const <String>[],
    this.bodyWidget,
    required this.action,
  });

  final String? eyebrow;
  final String title;
  final IconData icon;
  final List<String> body;
  final Widget? bodyWidget;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 500),
      child: Material(
        color: ForgeColors.panel,
        elevation: 18,
        shadowColor: Colors.black87,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: ForgeColors.passage),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    color: ForgeColors.amber,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(11),
                    child: Icon(icon, color: ForgeColors.night, size: 25),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (eyebrow != null) ...[
                Text(
                  eyebrow!,
                  style: Theme.of(context).textTheme.labelLarge
                      ?.copyWith(color: ForgeColors.amber),
                ),
                const SizedBox(height: 7),
              ],
              Text(title, style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 14),
              ?bodyWidget,
              for (final paragraph in body) ...[
                Text(paragraph, style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 12),
              action,
            ],
          ),
        ),
      ),
    );
  }
}
