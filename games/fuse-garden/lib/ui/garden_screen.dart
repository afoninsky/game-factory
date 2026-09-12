import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../game/garden_board.dart';
import '../game/garden_rules.dart';
import '../game/garden_session.dart';
import '../game/garden_storage.dart';
import 'garden_feedback.dart';
import 'garden_theme.dart';

class GardenScreen extends StatefulWidget {
  const GardenScreen({
    super.key,
    this.session,
    this.storage,
    this.autoAdvance = true,
    this.showStartSign = true,
  });

  final GardenSession? session;
  final GardenStorage? storage;
  final bool autoAdvance;
  final bool showStartSign;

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
  GardenStorage? _storage;
  Timer? _persistTimer;
  bool _restoring = false;
  bool _pausedForResume = false;
  String? _recoveryMessage;
  late bool _ruleSignVisible;
  late bool _hasStarted;
  bool _resumeAfterRuleSign = false;
  late SeasonOutcome _lastOutcome;
  String? _lastDangerSignature;

  @override
  void initState() {
    super.initState();
    session =
        widget.session ??
        GardenSession(seed: DateTime.now().millisecondsSinceEpoch);
    _ruleSignVisible = widget.showStartSign;
    _hasStarted = !widget.showStartSign;
    _lastOutcome = session.state.outcome;
    _storage =
        widget.storage ??
        (widget.session == null ? createGardenStorage() : null);
    if (widget.session == null) {
      _restoring = true;
      session.setActive(false);
    } else if (_ruleSignVisible) {
      session.setActive(false);
    }
    session.addListener(_schedulePersist);
    session.addListener(_handleSessionFeedback);
    if (widget.session == null) unawaited(_restoreSavedGarden());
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
    if (state == AppLifecycleState.resumed) {
      _lastTick = null;
      game.pauseEngine();
      game.stepEngine();
    } else {
      _pausedForResume = true;
      session.setActive(false);
      _lastTick = null;
      game.pauseEngine();
      _cancelPreview();
      unawaited(_persistNow());
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _persistTimer?.cancel();
    session.removeListener(_schedulePersist);
    session.removeListener(_handleSessionFeedback);
    unawaited(_persistNow());
    WidgetsBinding.instance.removeObserver(this);
    if (widget.session == null) session.dispose();
    super.dispose();
  }

  void _preview(GardenPosition position) {
    if (!session.canBurn ||
        session.state.stageAt(position) != CellStage.mature) {
      return;
    }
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
      playGardenSound(GardenSoundCue.gather);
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
              _boardRegion(math.min(620, constraints.maxHeight * .78)),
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
        if (_ruleSignVisible) Positioned.fill(child: _ruleSign()),
        if (!_ruleSignVisible &&
            session.state.isActive &&
            (_restoring || _pausedForResume))
          Positioned.fill(child: _pauseOverlay()),
      ],
    );
  }

  Widget _sideRail() => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[_hud()],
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
                      'Harvest ${state.score} of $seasonTargetScore petals. Step ${state.step} of $seasonSteps. ${state.stepsRemaining} growth steps remain.',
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
                          '${state.score}/$seasonTargetScore',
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
              IconButton(
                tooltip: session.active ? 'Pause garden' : 'Resume garden',
                onPressed: session.active ? _pauseGarden : _resumeGarden,
                icon: Icon(
                  session.active
                      ? Icons.pause_rounded
                      : Icons.play_arrow_rounded,
                ),
              ),
            ],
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
                  if (_hasStarted && session.outlook.waitEndsRun)
                    Positioned(
                      left: 12,
                      right: 12,
                      top: 12,
                      child: IgnorePointer(child: _urgentWarning()),
                    ),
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
                              _previewLabel(_pressed!),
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

  String _previewLabel(GardenPosition position) {
    final preview = session.previewHarvest(position);
    final petals = preview.points == 1 ? 'PETAL' : 'PETALS';
    return 'GATHER ${preview.points} $petals • ${preview.growthRoutesAfterStep} ROUTES NEXT';
  }

  Widget _urgentWarning() {
    final outlook = session.outlook;
    final danger = outlook.waitCausesBreach
        ? 'RED EDGE NEXT'
        : outlook.waitCausesChoke
        ? 'ROOTS BLOCK NEXT'
        : 'NEED ${seasonTargetScore - session.state.score} PETALS NOW';
    final rescue = outlook.rescueKind?.name.toUpperCase();
    final action = session.canBurn && rescue != null
        ? 'GATHER $rescue'
        : session.canBurn
        ? 'NO SAFE GATHER'
        : 'GATHER ALREADY USED';
    return Semantics(
      liveRegion: true,
      label: 'Danger. $danger. $action.',
      child: Container(
        key: const Key('urgent-warning'),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: GardenTheme.parchment.withValues(alpha: .96),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: GardenTheme.danger, width: 3),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x660C2F1B),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.warning_amber_rounded,
                color: GardenTheme.danger,
                size: 20,
              ),
              const SizedBox(width: 7),
              Text(
                '$action  •  $danger',
                style: const TextStyle(
                  color: GardenTheme.danger,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .4,
                ),
              ),
            ],
          ),
        ),
      ),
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
    final growthProgress = game.reducedMotion
        ? 0.0
        : Curves.easeInOut.transform(session.stepProgress.clamp(0.0, 1.0));
    final visualScale = switch (stage) {
      CellStage.empty => 1.0,
      CellStage.young => 1.22 + (growthProgress * .18),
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
            offset: isPreview
                ? const Offset(0, -.08)
                : stage == CellStage.young
                ? Offset(0, -.035 * growthProgress)
                : Offset.zero,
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
    final enabled = session.canBurn && stage == CellStage.mature;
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
          'Row ${position.row + 1}, column ${position.column + 1}, ${stage.name}$flowerLabel$root$forecastLabel${enabled ? ', gather for $previewPoints points' : ''}',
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

  Widget _ruleSign() {
    final size = MediaQuery.sizeOf(context);
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    final horizontal = size.width >= 700 && size.height < 700;
    return BlockSemantics(
      child: ColoredBox(
        color: GardenTheme.forestDark.withValues(alpha: .66),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              label:
                  'How to grow. Tap a mature flower to gather all touching flowers of its color. Groups score count squared: one scores one, two score four, three score nine, and four score sixteen petals. Reach $seasonTargetScore petals before growth $seasonSteps. You lose if golden pollen reaches the red edge, no open soil route remains, or the target is missed at growth $seasonSteps. Time is frozen until you start.',
              child: SizedBox(
                width: horizontal ? 720 : math.min(410, size.width - 36),
                height: horizontal
                    ? math.min(430, size.height - 24)
                    : math.min(textScale > 1.3 ? 580 : 500, size.height - 36),
                child: Container(
                  key: const Key('rule-sign'),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: GardenTheme.woodDark, width: 3),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x780C2F1B),
                        blurRadius: 24,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Positioned.fill(
                        child: Image.asset(
                          'assets/images/season-result-card.png',
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontal ? 34 : 26,
                          horizontal ? 24 : 32,
                          horizontal ? 34 : 26,
                          horizontal ? 24 : 26,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Icon(
                              Icons.local_florist_rounded,
                              color: GardenTheme.flowerPink,
                              size: horizontal ? 30 : 34,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'HOW TO GROW',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineLarge,
                            ),
                            const SizedBox(height: 5),
                            const Text(
                              'MAKE A 100-PETAL GARDEN',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: GardenTheme.forest,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 14),
                            if (horizontal)
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Expanded(
                                    child: _ruleCard(
                                      Icons.touch_app_rounded,
                                      GardenTheme.flowerPink,
                                      'MATCH & GATHER',
                                      'Tap a mature flower. Touching flowers of its color gather together: 1→1, 2→4, 3→9, 4→16 petals.',
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _ruleCard(
                                      Icons.hourglass_top_rounded,
                                      GardenTheme.leaf,
                                      'WAIT FOR BIGGER MATCHES',
                                      'Buds grow every 2 seconds. Waiting can join more flowers—but also pushes growth outward.',
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _ruleCard(
                                      Icons.warning_amber_rounded,
                                      GardenTheme.danger,
                                      '100 BEFORE GROWTH 18',
                                      'You lose at the red edge, with no open soil route, or below 100 petals at growth 18.',
                                    ),
                                  ),
                                ],
                              )
                            else
                              Expanded(
                                child: SingleChildScrollView(
                                  child: Column(
                                    children: <Widget>[
                                      _ruleLine(
                                        Icons.touch_app_rounded,
                                        GardenTheme.flowerPink,
                                        'MATCH & GATHER',
                                        'Tap a mature flower. Touching flowers of its color gather together: 1→1, 2→4, 3→9, 4→16 petals.',
                                      ),
                                      _ruleLine(
                                        Icons.hourglass_top_rounded,
                                        GardenTheme.leaf,
                                        'WAIT TO GROW A BIGGER MATCH',
                                        'Buds grow automatically every 2 seconds. Waiting can join more flowers—but also pushes growth outward.',
                                      ),
                                      _ruleLine(
                                        Icons.warning_amber_rounded,
                                        GardenTheme.danger,
                                        'REACH 100 BEFORE GROWTH 18',
                                        'You lose at the red edge, with no open soil route, or below 100 petals when growth 18 arrives.',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            const SizedBox(height: 6),
                            SizedBox(
                              height: 56,
                              child: FilledButton.icon(
                                key: const Key('start-season'),
                                onPressed: _closeRuleSign,
                                icon: Icon(
                                  _hasStarted
                                      ? Icons.arrow_back_rounded
                                      : Icons.play_arrow_rounded,
                                ),
                                label: Text(
                                  _hasStarted
                                      ? 'BACK TO GARDEN'
                                      : 'START THE SEASON',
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
            ),
          ),
        ),
      ),
    );
  }

  Widget _ruleCard(
    IconData icon,
    Color color,
    String title,
    String description,
  ) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: GardenTheme.cream.withValues(alpha: .58),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: color.withValues(alpha: .7), width: 2),
    ),
    child: Column(
      children: <Widget>[
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 6),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: color == GardenTheme.danger
                ? GardenTheme.danger
                : GardenTheme.forest,
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: .35,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          description,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: GardenTheme.ink,
            fontSize: 11,
            height: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget _ruleLine(
    IconData icon,
    Color color,
    String title,
    String description,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: GardenTheme.cream.withValues(alpha: .72),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .20),
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
            ),
            child: Icon(icon, color: GardenTheme.forestDark, size: 23),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    color: color == GardenTheme.danger
                        ? GardenTheme.danger
                        : GardenTheme.forest,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .45,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    color: GardenTheme.ink,
                    fontSize: 12,
                    height: 1.24,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _result() {
    final state = session.state;
    final title = switch (state.outcome) {
      SeasonOutcome.breach => 'THE VINE BROKE OUT',
      SeasonOutcome.choked => 'THE ROOTS CHOKED',
      SeasonOutcome.shortfall => 'HARVEST FELL SHORT',
      SeasonOutcome.complete => 'SEASON COMPLETE',
      SeasonOutcome.active => 'GARDEN PAUSED',
    };
    final reason = switch (state.outcome) {
      SeasonOutcome.breach => 'Golden pollen reached the red edge. Gather its glowing color before it grows out.',
      SeasonOutcome.choked => 'No open soil route remained. Gather earlier to reopen a path for new buds.',
      SeasonOutcome.shortfall =>
        'Growth 18 arrived at ${state.score} petals. Build touching color groups for bigger scores.',
      SeasonOutcome.complete =>
        'You reached $seasonTargetScore petals and kept the garden growing.',
      SeasonOutcome.active => 'Time is frozen until you resume.',
    };
    return BlockSemantics(
      child: ColoredBox(
        color: GardenTheme.forestDark.withValues(alpha: .62),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              label:
                  'Fuse Garden game ready. $title. $reason Final score ${state.score}.',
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
                              reason,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: GardenTheme.ink,
                                fontWeight: FontWeight.w700,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 12),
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
                            _resultRow('Best harvest', '${state.bestBurn}'),
                            _resultRow(
                              'Season target',
                              '$seasonTargetScore petals',
                            ),
                            _resultRow('Ash beds', '${state.ashCount}'),
                            _resultRow('Growth', '${state.step}/$seasonSteps'),
                            _resultRow('Seed', '${state.seed}'),
                            _resultRow(
                              'Garden best',
                              '${math.max(session.localBest, state.score)}',
                            ),
                            const SizedBox(height: 18),
                            SizedBox(
                              height: 56,
                              child: FilledButton.icon(
                                onPressed: _restartSeason,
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

  Widget _pauseOverlay() => BlockSemantics(
    child: ColoredBox(
      color: GardenTheme.forestDark.withValues(alpha: .68),
      child: Center(
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          label: _restoring
              ? 'Fuse Garden game ready. Restoring garden'
              : 'Fuse Garden game ready. Garden paused before the next growth',
          child: Container(
            key: const Key('pause-overlay'),
            width: 330,
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(24),
            decoration: GardenTheme.paper(radius: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.spa_rounded,
                  color: GardenTheme.leaf,
                  size: 46,
                ),
                const SizedBox(height: 10),
                Text(
                  _restoring ? 'OPENING THE GARDEN' : 'GARDEN PAUSED',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  _recoveryMessage ?? 'Time is frozen. Resume when you are ready for the next automatic growth.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: GardenTheme.ink, height: 1.35),
                ),
                if (!_restoring) ...<Widget>[
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton.icon(
                      key: const Key('resume-garden'),
                      onPressed: _resumeGarden,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('RESUME GARDEN'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
  );

  void _pauseGarden() {
    _pausedForResume = true;
    session.setActive(false);
    _lastTick = null;
    _cancelPreview();
    unawaited(_persistNow());
  }

  void _resumeGarden() {
    if (_restoring || !session.state.isActive) return;
    setState(() {
      _pausedForResume = false;
      _recoveryMessage = null;
    });
    _lastTick = DateTime.now();
    session.setActive(true);
  }

  Future<void> _restoreSavedGarden() async {
    var restored = false;
    var corrupt = false;
    try {
      final encoded = await _storage?.read();
      if (encoded != null) {
        restored = session.restore(encoded);
        if (!restored) {
          corrupt = true;
          await _storage?.clear();
        }
      }
    } on MissingPluginException {
      // A platform without the optional native bridge starts a fresh garden.
    } on PlatformException {
      // Storage failure must never prevent offline play.
    }
    if (!mounted) return;
    setState(() {
      _restoring = false;
      _pausedForResume = restored || corrupt;
      if (restored || corrupt) {
        _ruleSignVisible = false;
        _hasStarted = true;
      }
      _recoveryMessage = corrupt
          ? 'A damaged save was cleared. A fresh garden is ready.'
          : restored
          ? 'Your completed growth step was restored. Time is still frozen.'
          : null;
    });
    if (!restored && !corrupt && !_ruleSignVisible) {
      _lastTick = DateTime.now();
      session.setActive(true);
    }
  }

  void _schedulePersist() {
    if (_storage == null || _restoring || _persistTimer != null) return;
    _persistTimer = Timer(const Duration(milliseconds: 750), () {
      _persistTimer = null;
      unawaited(_persistNow());
    });
  }

  Future<void> _persistNow() async {
    final storage = _storage;
    if (storage == null || _restoring) return;
    try {
      await storage.write(session.snapshot());
    } on MissingPluginException {
      // Storage is an offline resilience enhancement, never a play blocker.
    } on PlatformException {
      // Keep the in-memory garden playable if the platform store is unavailable.
    }
  }

  void _showHelp() {
    _resumeAfterRuleSign = session.active;
    session.setActive(false);
    _lastTick = null;
    _cancelPreview();
    setState(() => _ruleSignVisible = true);
  }

  void _closeRuleSign() {
    final shouldResume =
        !_restoring &&
        !_pausedForResume &&
        session.state.isActive &&
        (!_hasStarted || _resumeAfterRuleSign);
    final firstStart = !_hasStarted;
    setState(() {
      _ruleSignVisible = false;
      _hasStarted = true;
    });
    _resumeAfterRuleSign = false;
    if (shouldResume) {
      _lastTick = DateTime.now();
      session.setActive(true);
    }
    if (firstStart) {
      unawaited(HapticFeedback.lightImpact());
      playGardenSound(GardenSoundCue.start);
    }
  }

  void _restartSeason() {
    _lastDangerSignature = null;
    session.restart();
    unawaited(HapticFeedback.lightImpact());
    playGardenSound(GardenSoundCue.start);
  }

  void _handleSessionFeedback() {
    final outcome = session.state.outcome;
    if (_hasStarted && outcome != _lastOutcome) {
      if (outcome == SeasonOutcome.complete) {
        unawaited(HapticFeedback.heavyImpact());
        playGardenSound(GardenSoundCue.success);
      } else if (outcome != SeasonOutcome.active) {
        unawaited(HapticFeedback.vibrate());
        playGardenSound(GardenSoundCue.loss);
      }
    }
    _lastOutcome = outcome;
    if (!_hasStarted || _ruleSignVisible || outcome != SeasonOutcome.active) {
      return;
    }
    final outlook = session.outlook;
    if (!outlook.waitEndsRun) {
      _lastDangerSignature = null;
      return;
    }
    final cause = outlook.waitCausesBreach
        ? 'breach'
        : outlook.waitCausesChoke
        ? 'choke'
        : 'shortfall';
    final signature = '${session.state.step}:$cause';
    if (signature == _lastDangerSignature) return;
    _lastDangerSignature = signature;
    unawaited(HapticFeedback.heavyImpact());
    playGardenSound(GardenSoundCue.danger);
  }
}
