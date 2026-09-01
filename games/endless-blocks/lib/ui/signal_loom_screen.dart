import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/endless_blocks_game.dart';
import '../game/signal_loom_session.dart';
import 'loom_theme.dart';

class SignalLoomScreen extends StatefulWidget {
  const SignalLoomScreen({
    super.key,
    required this.seedSource,
    required this.feedback,
    this.initialSession,
  });

  final RunSeedSource seedSource;
  final LoomFeedback feedback;
  final String? initialSession;

  @override
  State<SignalLoomScreen> createState() => _SignalLoomScreenState();
}

class _SignalLoomScreenState extends State<SignalLoomScreen>
    with RestorationMixin, WidgetsBindingObserver {
  final RestorableStringN _restoredSession = RestorableStringN(null);
  SignalLoomSession? _session;
  EndlessBlocksGame? _game;
  bool _showSettings = false;
  bool _showHelp = false;
  bool _resumeAfterOverlay = false;

  @override
  String get restorationId => 'signal_loom_screen';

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
    final session = SignalLoomSession.restore(
      seedSource: widget.seedSource,
      feedback: widget.feedback,
      encoded: _restoredSession.value ?? widget.initialSession,
    );
    session.addListener(_saveAndRebuild);
    _session = session;
    _game = EndlessBlocksGame(session: session);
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
      return const ColoredBox(color: LoomColors.night);
    }
    return Scaffold(
      body: Semantics(
        container: true,
        label: 'Signal Loom game ready',
        child: Stack(
          fit: StackFit.expand,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final useWideLayout =
                    constraints.maxWidth >= 780 && constraints.maxHeight >= 560;
                return useWideLayout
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
            if (!session.tutorialSeen || _showHelp)
              _TutorialOverlay(
                returningPlayer: session.tutorialSeen,
                onDone: _closeTutorial,
              )
            else if (_showSettings)
              _SettingsOverlay(session: session, onClose: _closeSettings)
            else if (session.engine.gameOver)
              _ResultOverlay(
                score: session.engine.score,
                bestScore: session.engine.bestScore,
                onReplay: session.restart,
              )
            else if (session.isPaused)
              _PauseOverlay(
                onResume: session.resume,
                onRestart: session.restart,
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

  void _closeTutorial() {
    final session = _session!;
    if (!session.tutorialSeen) {
      session.markTutorialSeen();
    } else {
      setState(() => _showHelp = false);
      if (_resumeAfterOverlay) {
        session.resume();
      }
    }
    _showHelp = false;
    _resumeAfterOverlay = false;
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

  final SignalLoomSession session;
  final EndlessBlocksGame game;
  final VoidCallback onPause;
  final VoidCallback onSettings;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 8, 4),
            child: Row(
              children: [
                const Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _BrandMark(compact: true),
                  ),
                ),
                _ScoreBlock(session: session, compact: true),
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
              ],
            ),
          ),
          _PlayPrompt(session: session, compact: true),
          Expanded(
            child: _GameStage(session: session, game: game),
          ),
          _ContractStrip(session: session, onHelp: onHelp),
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

  final SignalLoomSession session;
  final EndlessBlocksGame game;
  final VoidCallback onPause;
  final VoidCallback onSettings;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _GameStage(session: session, game: game),
            ),
          ),
          Container(
            width: 330,
            decoration: const BoxDecoration(
              color: LoomColors.deepTeal,
              border: Border(left: BorderSide(color: LoomColors.grid)),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 32, 28, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _BrandMark(),
                  const SizedBox(height: 30),
                  _ScoreBlock(session: session),
                  const SizedBox(height: 28),
                  _ContractPanel(session: session),
                  const SizedBox(height: 22),
                  _PlayPrompt(session: session),
                  const SizedBox(height: 28),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: onPause,
                        icon: const Icon(Icons.pause_rounded),
                        label: const Text('Pause'),
                      ),
                      OutlinedButton.icon(
                        onPressed: onSettings,
                        icon: const Icon(Icons.tune_rounded),
                        label: const Text('Settings'),
                      ),
                      IconButton(
                        tooltip: 'How to play',
                        onPressed: onHelp,
                        icon: const Icon(Icons.question_mark_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GameStage extends StatelessWidget {
  const _GameStage({required this.session, required this.game});

  final SignalLoomSession session;
  final EndlessBlocksGame game;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          'Signal Loom board. Score ${session.engine.score}. '
          '${session.contractDescription}. '
          '${session.engine.contractHandsRemaining} hands remaining.',
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 820),
          child: RepaintBoundary(
            key: const Key('signal-loom-game'),
            child: GameWidget<EndlessBlocksGame>(game: game),
          ),
        ),
      ),
    );
  }
}

class _PlayPrompt extends StatelessWidget {
  const _PlayPrompt({required this.session, this.compact = false});

  final SignalLoomSession session;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final (message, color, icon) = switch ((
      session.placementRejected,
      session.engine.moves == 0,
      session.selectedPieceIndex != null,
    )) {
      (true, _, _) => (
        'That shape does not fit there — try another square',
        LoomColors.coral,
        Icons.close_rounded,
      ),
      (false, true, false) => (
        'Choose a shape below',
        LoomColors.cyan,
        Icons.touch_app_rounded,
      ),
      (false, true, true) => (
        'Tap an empty square on the board',
        LoomColors.cyan,
        Icons.ads_click_rounded,
      ),
      _ => (
        'Tap shape → tap board · or drag',
        LoomColors.muted,
        Icons.swipe_rounded,
      ),
    };
    return Semantics(
      liveRegion: true,
      label: message,
      child: Container(
        key: const Key('first-move-guide'),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 18 : 12,
          vertical: compact ? 7 : 12,
        ),
        decoration: BoxDecoration(
          color: color.withAlpha(compact ? 12 : 18),
          border: Border(
            left: compact
                ? BorderSide.none
                : BorderSide(color: color, width: 2),
            bottom: compact
                ? BorderSide(color: color.withAlpha(80))
                : BorderSide.none,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: compact ? 18 : 20),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: color,
                  fontSize: compact ? 11 : 12,
                  letterSpacing: compact ? 0.3 : 0.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final style = compact
        ? Theme.of(context).textTheme.labelLarge
        : Theme.of(context).textTheme.headlineMedium;
    return Semantics(
      header: true,
      child: Text(
        compact ? 'SIGNAL / LOOM' : 'SIGNAL\nLOOM',
        style: style?.copyWith(
          color: LoomColors.ivory,
          height: compact ? 1 : 0.88,
          letterSpacing: compact ? 1.2 : -0.8,
        ),
      ),
    );
  }
}

class _ScoreBlock extends StatelessWidget {
  const _ScoreBlock({required this.session, this.compact = false});

  final SignalLoomSession session;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final score = session.engine.score.toString().padLeft(4, '0');
    if (compact) {
      return Padding(
        padding: const EdgeInsets.only(right: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              score,
              key: const Key('score-value'),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontFamily: 'monospace'),
            ),
            Text(
              'BEST ${session.engine.bestScore}',
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: LoomColors.muted, fontFamily: 'monospace'),
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('SCORE', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(
          score,
          key: const Key('score-value'),
          style: Theme.of(context).textTheme.displayLarge,
        ),
        Text(
          'PERSONAL BEST  ${session.engine.bestScore}',
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: LoomColors.muted, fontFamily: 'monospace'),
        ),
      ],
    );
  }
}

class _ContractStrip extends StatelessWidget {
  const _ContractStrip({required this.session, required this.onHelp});

  final SignalLoomSession session;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 10, 10, 12),
      decoration: const BoxDecoration(
        color: LoomColors.deepTeal,
        border: Border(top: BorderSide(color: LoomColors.grid)),
      ),
      child: Row(
        children: [
          const _ContractGlyph(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.contractDescription,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${session.engine.contractHandsRemaining} hands · '
                  'chain ${session.engine.contractChain}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'How contracts work',
            onPressed: onHelp,
            icon: const Icon(Icons.question_mark_rounded),
          ),
        ],
      ),
    );
  }
}

class _ContractPanel extends StatelessWidget {
  const _ContractPanel({required this.session});

  final SignalLoomSession session;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: LoomColors.amber, width: 2),
          bottom: BorderSide(color: LoomColors.grid),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _ContractGlyph(),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ACTIVE ROUTE',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    session.contractDescription,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${session.engine.contractHandsRemaining} hands remain\n'
                    'Contract chain: ${session.engine.contractChain}',
                    style: Theme.of(context).textTheme.bodyMedium,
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

class _ContractGlyph extends StatelessWidget {
  const _ContractGlyph();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Two connected contract knots',
      child: SizedBox(
        width: 58,
        height: 28,
        child: CustomPaint(painter: _ContractGlyphPainter()),
      ),
    );
  }
}

class _ContractGlyphPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    canvas.drawLine(
      Offset(12, centerY),
      Offset(size.width - 12, centerY),
      Paint()
        ..color = LoomColors.cyan
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(12, centerY),
      Offset(size.width - 12, centerY),
      Paint()
        ..color = LoomColors.deepTeal
        ..strokeWidth = 1.5,
    );
    final ring = Paint()
      ..color = LoomColors.amber
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas
      ..drawCircle(Offset(10, centerY), 8, ring)
      ..drawCircle(Offset(size.width - 10, centerY), 8, ring);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TutorialOverlay extends StatelessWidget {
  const _TutorialOverlay({required this.returningPlayer, required this.onDone});

  final bool returningPlayer;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return _OverlayFrame(
      semanticLabel: 'How to play Signal Loom',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FIRST MOVE',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: LoomColors.amber),
          ),
          const SizedBox(height: 8),
          Text(
            'Place shapes. Clear lines.',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 14),
          const _ControlRail(),
          const SizedBox(height: 14),
          Text(
            'Tap a shape below, then tap an empty square on the board.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 4),
          Text(
            'You can also drag a shape onto the board.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 18),
          const _Instruction(
            marker: '3',
            text:
                'Fill every square in a row or column. A full line disappears.',
          ),
          const _Instruction(
            marker: '★',
            text: 'Bonus: clear a line through both numbered knots before the 2-hand counter runs out.',
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: const Key('tutorial-done'),
              onPressed: onDone,
              child: Text(
                returningPlayer ? 'Back to board' : 'Show me the board',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ControlRail extends StatelessWidget {
  const _ControlRail();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'First tap a shape. Then tap the board.',
      child: Container(
        height: 104,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: LoomColors.night.withAlpha(150),
          border: Border.all(color: LoomColors.grid),
        ),
        child: const Row(
          children: [
            Expanded(
              child: _ControlNode(
                label: '1 · TAP SHAPE',
                painter: _GuidePiecePainter(),
              ),
            ),
            SizedBox(
              width: 54,
              child: CustomPaint(painter: _ThreadArrowPainter()),
            ),
            Expanded(
              child: _ControlNode(
                label: '2 · TAP BOARD',
                painter: _GuideBoardPainter(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ControlNode extends StatelessWidget {
  const _ControlNode({required this.label, required this.painter});

  final String label;
  final CustomPainter painter;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          maxLines: 1,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: LoomColors.ivory,
            fontFamily: 'monospace',
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: CustomPaint(painter: painter, size: Size.infinite),
        ),
      ],
    );
  }
}

class _GuidePiecePainter extends CustomPainter {
  const _GuidePiecePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.shortestSide / 3.2;
    final origin = Offset(
      (size.width - (cell * 2)) / 2,
      (size.height - (cell * 2)) / 2,
    );
    final paint = Paint()..color = LoomColors.ivory;
    for (final offset in const <Offset>[
      Offset(0, 0),
      Offset(0, 1),
      Offset(1, 1),
    ]) {
      final rect = Rect.fromLTWH(
        origin.dx + (offset.dx * cell) + 1,
        origin.dy + (offset.dy * cell) + 1,
        cell - 2,
        cell - 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(cell * 0.18)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GuideBoardPainter extends CustomPainter {
  const _GuideBoardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final origin = Offset((size.width - side) / 2, 0);
    final cell = side / 3;
    final grid = Paint()
      ..color = LoomColors.grid
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final placed = Paint()..color = LoomColors.cyan.withAlpha(190);
    for (var row = 0; row < 3; row += 1) {
      for (var column = 0; column < 3; column += 1) {
        final rect = Rect.fromLTWH(
          origin.dx + (column * cell),
          origin.dy + (row * cell),
          cell,
          cell,
        );
        canvas.drawRect(rect, grid);
        if ((row == 1 && column == 1) ||
            (row == 2 && (column == 1 || column == 2))) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              rect.deflate(2),
              Radius.circular(cell * 0.14),
            ),
            placed,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ThreadArrowPainter extends CustomPainter {
  const _ThreadArrowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final start = Offset(5, size.height / 2);
    final end = Offset(size.width - 10, size.height / 2);
    final thread = Paint()
      ..color = LoomColors.cyan
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final split = Paint()
      ..color = LoomColors.deepTeal
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(start, end, thread)
      ..drawLine(start, end, split)
      ..drawLine(end, end.translate(-9, -8), thread)
      ..drawLine(end, end.translate(-9, 8), thread);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Instruction extends StatelessWidget {
  const _Instruction({required this.marker, required this.text});

  final String marker;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: LoomColors.amber, width: 2),
            ),
            child: Text(marker, style: Theme.of(context).textTheme.labelLarge),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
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
    return _OverlayFrame(
      semanticLabel: 'Game paused',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Thread held',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Your board is saved exactly as it is.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 22),
          FilledButton(
            key: const Key('resume-game'),
            onPressed: onResume,
            child: const Text('Resume'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: onSettings, child: const Text('Settings')),
          TextButton(onPressed: onRestart, child: const Text('Restart run')),
        ],
      ),
    );
  }
}

class _SettingsOverlay extends StatelessWidget {
  const _SettingsOverlay({required this.session, required this.onClose});

  final SignalLoomSession session;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return _OverlayFrame(
      semanticLabel: 'Signal Loom settings',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Loom settings',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            key: const Key('sound-setting'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Sound'),
            subtitle: const Text('Placement and clear cues'),
            value: session.soundEnabled,
            onChanged: session.setSoundEnabled,
          ),
          SwitchListTile(
            key: const Key('haptics-setting'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Haptics'),
            subtitle: const Text('Touch feedback for placements'),
            value: session.hapticsEnabled,
            onChanged: session.setHapticsEnabled,
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('close-settings'),
            onPressed: onClose,
            child: const Text('Back to board'),
          ),
        ],
      ),
    );
  }
}

class _ResultOverlay extends StatelessWidget {
  const _ResultOverlay({
    required this.score,
    required this.bestScore,
    required this.onReplay,
  });

  final int score;
  final int bestScore;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    return _OverlayFrame(
      semanticLabel: 'Run complete',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'The loom is full',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          Text(
            score.toString().padLeft(4, '0'),
            style: Theme.of(context).textTheme.displayLarge,
          ),
          Text(
            'PERSONAL BEST  $bestScore',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 22),
          FilledButton(
            key: const Key('replay-game'),
            onPressed: onReplay,
            child: const Text('Weave again'),
          ),
        ],
      ),
    );
  }
}

class _OverlayFrame extends StatelessWidget {
  const _OverlayFrame({required this.semanticLabel, required this.child});

  final String semanticLabel;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: LoomColors.night.withAlpha(224),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Semantics(
              namesRoute: true,
              label: semanticLabel,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: LoomColors.grid),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black54,
                        blurRadius: 28,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Material(
                    color: LoomColors.deepTeal,
                    child: Padding(
                      padding: const EdgeInsets.all(26),
                      child: child,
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
