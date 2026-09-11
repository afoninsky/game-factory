import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/garden_board.dart';
import '../game/garden_rules.dart';
import '../game/garden_session.dart';
import 'garden_theme.dart';

class GardenScreen extends StatefulWidget {
  const GardenScreen({super.key, this.session, this.autoAdvance = true});

  final GardenSession? session;
  final bool autoAdvance;

  @override
  State<GardenScreen> createState() => _GardenScreenState();
}

class _GardenScreenState extends State<GardenScreen>
    with WidgetsBindingObserver {
  late final GardenSession session;
  late final GardenBoardGame game;
  Timer? _timer;
  DateTime? _lastTick;
  GardenPosition? _pressed;
  GardenPosition? _focused;

  @override
  void initState() {
    super.initState();
    session =
        widget.session ??
        GardenSession(seed: DateTime.now().millisecondsSinceEpoch);
    game = GardenBoardGame(session);
    WidgetsBinding.instance.addObserver(this);
    if (widget.autoAdvance) {
      _lastTick = DateTime.now();
      _timer = Timer.periodic(const Duration(milliseconds: 80), (_) {
        final now = DateTime.now();
        final previous = _lastTick ?? now;
        _lastTick = now;
        session.elapse(now.difference(previous));
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    session.setActive(active);
    _lastTick = active ? DateTime.now() : null;
    if (active) {
      game.resumeEngine();
    } else {
      game.pauseEngine();
      _cancelPreview();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    if (widget.session == null) session.dispose();
    super.dispose();
  }

  void _preview(GardenPosition position) {
    if (session.state.stageAt(position) != CellStage.mature) return;
    setState(() {
      _pressed = position;
      game.preview = session.preview(position);
    });
  }

  void _cancelPreview() {
    if (_pressed == null && game.preview.isEmpty) return;
    setState(() {
      _pressed = null;
      game.preview = const <GardenPosition>{};
    });
  }

  void _commitBurn(GardenPosition position) {
    if (_pressed != null && _pressed != position) {
      _cancelPreview();
      return;
    }
    session.burn(position);
    _cancelPreview();
  }

  @override
  Widget build(BuildContext context) {
    game.reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter,
            radius: 1.25,
            colors: <Color>[GardenTheme.glass, GardenTheme.midnight],
          ),
        ),
        child: SafeArea(
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: 'Fuse Garden game ready',
            child: ListenableBuilder(
              listenable: session,
              builder: (context, _) => LayoutBuilder(
                builder: (context, constraints) => _adaptive(constraints),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _adaptive(BoxConstraints constraints) {
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final wide = constraints.maxWidth >= 760 && textScale < 1.55;
    final content = wide
        ? Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Flexible(child: _boardRegion(constraints.maxHeight - 28)),
              const SizedBox(width: 24),
              SizedBox(width: 290, child: _sideRail()),
            ],
          )
        : Column(
            children: <Widget>[
              _hud(),
              const SizedBox(height: 10),
              _boardRegion(math.min(560, constraints.maxHeight * .68)),
              const SizedBox(height: 12),
              _guidance(),
            ],
          );
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: math.min(288, constraints.maxWidth - 32),
                minHeight: constraints.maxHeight - 32,
              ),
              child: content,
            ),
          ),
        ),
        if (!session.state.isActive) Positioned.fill(child: _result()),
      ],
    );
  }

  Widget _sideRail() => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[_hud(), const SizedBox(height: 20), _guidance()],
  );

  Widget _hud() {
    final state = session.state;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: GardenTheme.panel(radius: 20),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Semantics(
                  container: true,
                  label:
                      'Score ${state.score}. Step ${state.step} of $seasonSteps. ${state.stepsRemaining} growth steps remain.',
                  child: ExcludeSemantics(
                    child: Row(
                      children: <Widget>[
                        const Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'FUSE\nGARDEN',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                height: .92,
                                letterSpacing: 1.5,
                              ),
                            ),
                          ),
                        ),
                        _metric('SCORE', '${state.score}'),
                        const SizedBox(width: 8),
                        _metric('STEP', '${state.step}/$seasonSteps'),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'How to play',
                onPressed: _showHelp,
                icon: const Icon(Icons.help_outline_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                minHeight: 6,
                value: session.stepProgress.clamp(0.0, 1.0),
                backgroundColor: GardenTheme.midnight,
                color: GardenTheme.mint,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value) => SizedBox(
    width: 46,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              color: GardenTheme.mint,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: GardenTheme.ivory,
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _boardRegion(double availableHeight) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 480.0;
        final width = math.min(
          480.0,
          math.max(
            math.min(288.0, availableWidth),
            math.min(
              availableWidth,
              availableHeight * gardenColumns / gardenRows,
            ),
          ),
        );
        final height = width * gardenRows / gardenColumns;
        return Center(
          child: SizedBox(
            key: const Key('garden-board'),
            width: width,
            height: height,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: IgnorePointer(
                      child: GameWidget<GardenBoardGame>(game: game),
                    ),
                  ),
                ),
                Positioned.fill(child: _cellActions()),
                if (_pressed != null)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: IgnorePointer(
                      child: Center(
                        child: Container(
                          key: const Key('burn-preview'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: GardenTheme.midnight.withValues(alpha: .92),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: GardenTheme.forecast),
                          ),
                          child: Text(
                            '${session.previewPoints(_pressed!)} POINT BURN',
                            style: const TextStyle(
                              color: GardenTheme.forecast,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _cellActions() => Column(
    children: <Widget>[
      for (var row = 0; row < gardenRows; row++)
        Expanded(
          child: Row(
            children: <Widget>[
              for (var column = 0; column < gardenColumns; column++)
                Expanded(child: _cellAction(GardenPosition(row, column))),
            ],
          ),
        ),
    ],
  );

  Widget _cellAction(GardenPosition position) {
    final stage = session.state.stageAt(position);
    final enabled = session.state.isActive && stage == CellStage.mature;
    final previewPoints = enabled ? session.previewPoints(position) : 0;
    final root = rootBeds.contains(position) ? ', root bed' : '';
    final forecast = session.state.forecast;
    final forecastLabel = forecast?.source == position
        ? ', source of next growth'
        : forecast?.target == position
        ? ', next growth target'
        : '';
    return Semantics(
      button: enabled,
      enabled: enabled,
      label:
          'Row ${position.row + 1}, column ${position.column + 1}, ${stage.name}$root$forecastLabel${enabled ? ', burn for $previewPoints points' : ''}',
      onTap: enabled ? () => _commitBurn(position) : null,
      child: ExcludeSemantics(
        child: FocusableActionDetector(
          enabled: enabled,
          shortcuts: const <ShortcutActivator, Intent>{
            SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
            SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          },
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                _commitBurn(position);
                return null;
              },
            ),
          },
          onShowFocusHighlight: (focused) {
            setState(() {
              _focused = focused
                  ? position
                  : (_focused == position ? null : _focused);
              game.focused = _focused;
            });
          },
          child: MouseRegion(
            cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
            child: GestureDetector(
              key: Key('cell-${position.row}-${position.column}'),
              behavior: HitTestBehavior.opaque,
              onTapDown: enabled ? (_) => _preview(position) : null,
              onTapUp: enabled ? (_) => _commitBurn(position) : null,
              onTapCancel: enabled ? _cancelPreview : null,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _guidance() {
    final state = session.state;
    final text = state.step == 0 && state.score == 0
        ? 'The dotted stem shows the next growth.'
        : state.score == 0
        ? 'Tap a glowing bud to burn its connected vine.'
        : 'Bigger mature burns score more. Ash stays.';
    final forecast = state.forecast;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: GardenTheme.panel(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              text,
              key: const Key('guidance'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              const Icon(Icons.route_rounded, color: GardenTheme.forecast),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  forecast == null
                      ? 'No open growth lane this step.'
                      : 'Next: row ${forecast.source.row + 1}, column ${forecast.source.column + 1} → row ${forecast.target.row + 1}, column ${forecast.target.column + 1}',
                  style: const TextStyle(color: GardenTheme.forecast),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _result() {
    final state = session.state;
    final title = state.outcome == SeasonOutcome.breach
        ? 'THE VINE BROKE OUT'
        : 'SEASON COMPLETE';
    return BlockSemantics(
      child: ColoredBox(
        color: GardenTheme.midnight.withValues(alpha: .88),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              label: '$title. Final score ${state.score}.',
              child: Container(
                constraints: const BoxConstraints(maxWidth: 390),
                padding: const EdgeInsets.all(24),
                decoration: GardenTheme.panel(radius: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '${state.score}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 64,
                        height: 1,
                        color: GardenTheme.amber,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text(
                      'TOTAL SCORE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: GardenTheme.mint,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _resultRow('Best burn', '${state.bestBurn}'),
                    _resultRow('Ash tiles', '${state.ashCount}'),
                    _resultRow('Steps', '${state.step}/$seasonSteps'),
                    _resultRow(
                      'Local best',
                      '${math.max(session.localBest, state.score)}',
                    ),
                    _resultRow('Seed', '${state.seed}'),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 56,
                      child: FilledButton.icon(
                        onPressed: () => session.restart(),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('NEW GARDEN'),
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

  Widget _resultRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: <Widget>[
        Expanded(
          child: Text(label, style: const TextStyle(color: GardenTheme.ivory)),
        ),
        Text(
          value,
          style: const TextStyle(
            color: GardenTheme.ivory,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    ),
  );

  Future<void> _showHelp() async {
    session.setActive(false);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tend the forecast'),
        content: const Text(
          'Every two seconds, the dotted stem grows one tile. If it reaches the red outer beds, the garden breaches.\n\nPress a mature amber bud to preview its whole connected vine. Release to burn it. Only mature buds score: 1, 4, 9, 16… Young mint leaves clear safely; mature growth becomes permanent ash.\n\nBurn the forecast source to cancel that one growth step. If ash seals every lane, a root bed forecasts a fresh interior shoot. Survive 30 steps.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: const Text('GOT IT'),
          ),
        ],
      ),
    );
    if (mounted) {
      _lastTick = DateTime.now();
      session.setActive(true);
    }
  }
}
