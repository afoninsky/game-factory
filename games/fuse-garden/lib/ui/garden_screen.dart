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
  bool _artReady = false;

  @override
  void initState() {
    super.initState();
    session =
        widget.session ??
        GardenSession(seed: DateTime.now().millisecondsSinceEpoch);
    game = GardenBoardGame(session);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      game.pauseEngine();
      game.stepEngine();
      setState(() => _artReady = true);
    });
    if (widget.autoAdvance) {
      _lastTick = DateTime.now();
      _timer = Timer.periodic(const Duration(milliseconds: 33), (_) {
        final now = DateTime.now();
        final previous = _lastTick ?? now;
        _lastTick = now;
        final elapsed = now.difference(previous);
        session.elapse(elapsed);
        if (session.active) {
          game.stepEngine(
            stepTime: elapsed.inMicroseconds / Duration.microsecondsPerSecond,
          );
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    session.setActive(active);
    _lastTick = active ? DateTime.now() : null;
    if (active) {
      game.pauseEngine();
      game.stepEngine();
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
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _pressed = position;
      game.preview = session.preview(position);
    });
    game.stepEngine();
  }

  void _cancelPreview() {
    if (_pressed == null && game.preview.isEmpty) return;
    setState(() {
      _pressed = null;
      game.preview = const <GardenPosition>{};
    });
    game.stepEngine();
  }

  void _commitBurn(GardenPosition position) {
    if (_pressed != null && _pressed != position) {
      _cancelPreview();
      return;
    }
    final changed = session.burn(position);
    if (changed) {
      unawaited(HapticFeedback.mediumImpact());
      unawaited(SystemSound.play(SystemSoundType.click));
    }
    _cancelPreview();
  }

  @override
  Widget build(BuildContext context) {
    game.reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: _artReady
                ? Image.asset(
                    'assets/images/sunlit-garden-backdrop.png',
                    key: const Key('garden-backdrop'),
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    filterQuality: FilterQuality.medium,
                  )
                : const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: <Color>[
                          GardenTheme.leafLight,
                          GardenTheme.grass,
                          GardenTheme.forest,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    GardenTheme.cream.withValues(alpha: .08),
                    Colors.transparent,
                    GardenTheme.forestDark.withValues(alpha: .13),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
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
        ],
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
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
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
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: GardenTheme.woodSign(radius: 20),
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
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              children: const <Widget>[
                                Icon(
                                  Icons.local_florist_rounded,
                                  color: GardenTheme.flowerPink,
                                  size: 29,
                                ),
                                SizedBox(width: 7),
                                Text(
                                  'FUSE\nGARDEN',
                                  style: TextStyle(
                                    color: GardenTheme.forestDark,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    height: .9,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        _metric(
                          'HARVEST',
                          '${state.score}',
                          color: GardenTheme.danger,
                        ),
                        const SizedBox(width: 8),
                        _metric(
                          'GROWTH',
                          '${state.step}/$seasonSteps',
                          color: GardenTheme.forest,
                        ),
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
                backgroundColor: GardenTheme.woodDark.withValues(alpha: .23),
                color: GardenTheme.leaf,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, {required Color color}) =>
      SizedBox(
        width: 50,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .9,
                ),
              ),
              AnimatedSwitcher(
                duration: game.reducedMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                transitionBuilder: (child, animation) => ScaleTransition(
                  scale: Tween<double>(begin: .72, end: 1).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutBack,
                    ),
                  ),
                  child: FadeTransition(opacity: animation, child: child),
                ),
                child: Text(
                  value,
                  key: ValueKey<String>('$label-$value'),
                  style: const TextStyle(
                    color: GardenTheme.forestDark,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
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
          child: Container(
            key: const Key('garden-board'),
            width: width,
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: Color(0x730C2F1B),
                  blurRadius: 18,
                  spreadRadius: 2,
                  offset: Offset(0, 9),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: Image.asset(
                      'assets/images/garden-bed-texture.png',
                      fit: BoxFit.cover,
                      filterQuality: FilterQuality.medium,
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          radius: 1.05,
                          colors: <Color>[
                            Colors.transparent,
                            GardenTheme.forestDark.withValues(alpha: .17),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: IgnorePointer(
                        child: GameWidget<GardenBoardGame>(game: game),
                      ),
                    ),
                  ),
                  Positioned.fill(child: _plantLayer()),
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
                              gradient: const LinearGradient(
                                colors: <Color>[
                                  GardenTheme.flowerYellow,
                                  GardenTheme.parchment,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: GardenTheme.woodDark,
                                width: 2,
                              ),
                              boxShadow: const <BoxShadow>[
                                BoxShadow(
                                  color: Color(0x550c2f1b),
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Text(
                              '${session.previewPoints(_pressed!)} POINT PRUNE',
                              style: const TextStyle(
                                color: GardenTheme.forestDark,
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

  Widget _plantLayer() => IgnorePointer(
    child: Column(
      children: <Widget>[
        for (var row = 0; row < gardenRows; row++)
          Expanded(
            child: Row(
              children: <Widget>[
                for (var column = 0; column < gardenColumns; column++)
                  Expanded(child: _plantVisual(GardenPosition(row, column))),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _plantVisual(GardenPosition position) {
    final stage = session.state.stageAt(position);
    final flowerKind = session.state.flowerKindAt(position);
    final asset = switch (stage) {
      CellStage.empty => null,
      CellStage.young => _youngPlantAsset(flowerKind),
      CellStage.mature => _maturePlantAsset(flowerKind),
      CellStage.ash => 'assets/images/ash-mound.png',
    };
    final isPreview = game.preview.contains(position);
    final visualScale = switch (stage) {
      CellStage.empty => 1.0,
      CellStage.young => 1.32,
      CellStage.mature => 1.58,
      CellStage.ash => 1.2,
    };
    final duration = game.reducedMotion
        ? Duration.zero
        : const Duration(milliseconds: 360);

    return LayoutBuilder(
      builder: (context, constraints) => OverflowBox(
        minWidth: 0,
        minHeight: 0,
        maxWidth: constraints.maxWidth * 1.8,
        maxHeight: constraints.maxHeight * 1.8,
        alignment: Alignment.bottomCenter,
        child: AnimatedScale(
          scale: isPreview ? 1.12 : 1,
          duration: duration,
          curve: Curves.easeOutBack,
          child: AnimatedSlide(
            offset: isPreview ? const Offset(0, -.08) : Offset.zero,
            duration: duration,
            curve: Curves.easeOut,
            child: AnimatedSwitcher(
              duration: duration,
              switchInCurve: Curves.easeOutBack,
              switchOutCurve: Curves.easeIn,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: .35, end: 1).animate(animation),
                  alignment: Alignment.bottomCenter,
                  child: child,
                ),
              ),
              child: asset == null
                  ? SizedBox(
                      key: ValueKey<String>('empty-${position.index}'),
                      width: constraints.maxWidth,
                      height: constraints.maxHeight,
                    )
                  : SizedBox(
                      key: ValueKey<String>('$asset-${position.index}'),
                      width: constraints.maxWidth * visualScale,
                      height: constraints.maxHeight * visualScale,
                      child: Image.asset(
                        asset,
                        fit: BoxFit.contain,
                        alignment: Alignment.bottomCenter,
                        filterQuality: FilterQuality.high,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  String _youngPlantAsset(FlowerKind? kind) => switch (kind) {
    FlowerKind.pink => 'assets/images/plant-young-pink.png',
    FlowerKind.coral => 'assets/images/plant-young.png',
    FlowerKind.purple => 'assets/images/plant-young-purple.png',
    FlowerKind.blue => 'assets/images/plant-young-blue.png',
    FlowerKind.yellow => 'assets/images/plant-young-yellow.png',
    null => 'assets/images/plant-young.png',
  };

  String _maturePlantAsset(FlowerKind? kind) => switch (kind) {
    FlowerKind.pink => 'assets/images/plant-mature-pink.png',
    FlowerKind.coral => 'assets/images/plant-mature-coral.png',
    FlowerKind.purple => 'assets/images/plant-mature-purple.png',
    FlowerKind.blue => 'assets/images/plant-mature-blue.png',
    FlowerKind.yellow => 'assets/images/plant-mature-yellow.png',
    null => 'assets/images/plant-mature-coral.png',
  };

  Widget _cellAction(GardenPosition position) {
    final stage = session.state.stageAt(position);
    final enabled = session.state.isActive && stage == CellStage.mature;
    final previewPoints = enabled ? session.previewPoints(position) : 0;
    final flowerKind = session.state.flowerKindAt(position);
    final flowerLabel = flowerKind == null ? '' : ', ${flowerKind.name} flower';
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
          'Row ${position.row + 1}, column ${position.column + 1}, ${stage.name}$flowerLabel$root$forecastLabel${enabled ? ', prune for $previewPoints points' : ''}',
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
        ? 'Hold a flower to preview its vine.'
        : state.score == 0
        ? 'Release to prune before growth reaches the border.'
        : 'Bigger flower clusters score more. Ash stays.';
    final forecast = state.forecast;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
      decoration: GardenTheme.paper(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            liveRegion: true,
            child: Text(
              text,
              key: const Key('guidance'),
              style: const TextStyle(
                color: GardenTheme.forestDark,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: <Widget>[
              const Icon(Icons.auto_awesome_rounded, color: GardenTheme.wood),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  label: forecast == null
                      ? 'No open growth lane this step.'
                      : 'Next growth from row ${forecast.source.row + 1}, column ${forecast.source.column + 1}, to row ${forecast.target.row + 1}, column ${forecast.target.column + 1}.',
                  child: const ExcludeSemantics(
                    child: Text(
                      'Golden pollen shows the next growth.',
                      style: TextStyle(
                        color: GardenTheme.woodDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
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
        color: GardenTheme.forestDark.withValues(alpha: .62),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              label: '$title. Final score ${state.score}.',
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 390),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: GardenTheme.woodDark, width: 3),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x6b0c2f1b),
                        blurRadius: 20,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: <Widget>[
                      Positioned.fill(
                        child: Image.asset(
                          'assets/images/season-result-card.png',
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(52, 68, 52, 48),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineLarge,
                            ),
                            const SizedBox(height: 14),
                            Text(
                              '${state.score}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 64,
                                height: 1,
                                color: GardenTheme.danger,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const Text(
                              'PETALS GATHERED',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: GardenTheme.forest,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 18),
                            _resultRow('Best prune', '${state.bestBurn}'),
                            _resultRow('Ash beds', '${state.ashCount}'),
                            _resultRow('Growth', '${state.step}/$seasonSteps'),
                            _resultRow(
                              'Garden best',
                              '${math.max(session.localBest, state.score)}',
                            ),
                            const SizedBox(height: 18),
                            SizedBox(
                              height: 56,
                              child: FilledButton.icon(
                                onPressed: () => session.restart(),
                                icon: const Icon(Icons.local_florist_rounded),
                                label: const Text('PLANT AGAIN'),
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
        ),
      ),
    );
  }

  Widget _resultRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: <Widget>[
        Expanded(
          child: Text(label, style: const TextStyle(color: GardenTheme.ink)),
        ),
        Text(
          value,
          style: const TextStyle(
            color: GardenTheme.forestDark,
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
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 430,
            maxHeight: math.min(640, MediaQuery.sizeOf(context).height - 40),
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
            decoration: GardenTheme.paper(radius: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Row(
                  children: <Widget>[
                    Icon(
                      Icons.local_florist_rounded,
                      color: GardenTheme.flowerPink,
                      size: 32,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Tend the forecast',
                        style: TextStyle(
                          color: GardenTheme.forestDark,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: <Widget>[
                        _helpStep(
                          Icons.auto_awesome_rounded,
                          GardenTheme.forecast,
                          'FOLLOW THE POLLEN',
                          'The golden trail shows where the garden grows next.',
                        ),
                        _helpStep(
                          Icons.touch_app_rounded,
                          GardenTheme.flowerPink,
                          'HOLD, THEN RELEASE',
                          'Hold any open flower to preview its whole vine. Release to prune it.',
                        ),
                        _helpStep(
                          Icons.spa_rounded,
                          GardenTheme.leaf,
                          'GROW OR GATHER',
                          'Large flower clusters score 1, 4, 9, 16… but mature plants leave permanent ash.',
                        ),
                        _helpStep(
                          Icons.warning_amber_rounded,
                          GardenTheme.danger,
                          'PROTECT THE BORDER',
                          'Prune the forecast source to cancel that growth. Survive 30 steps without reaching the thorn edge.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.check_rounded),
                    label: const Text('BACK TO THE GARDEN'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted) {
      _lastTick = DateTime.now();
      session.setActive(true);
    }
  }

  Widget _helpStep(
    IconData icon,
    Color color,
    String title,
    String description,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .22),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
          ),
          child: Icon(icon, color: GardenTheme.forestDark),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  color: GardenTheme.forest,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .7,
                ),
              ),
              const SizedBox(height: 2),
              Text(description),
            ],
          ),
        ),
      ],
    ),
  );
}
