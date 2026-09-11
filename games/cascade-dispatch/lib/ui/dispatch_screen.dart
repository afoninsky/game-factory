import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/dispatch_board.dart';
import '../game/dispatch_rules.dart';
import '../game/dispatch_session.dart';
import '../game/dispatch_scene_layout.dart';
import 'dispatch_theme.dart';

class DispatchScreen extends StatefulWidget {
  const DispatchScreen({super.key, this.session});

  final DispatchSession? session;

  @override
  State<DispatchScreen> createState() => _DispatchScreenState();
}

class _DispatchScreenState extends State<DispatchScreen>
    with WidgetsBindingObserver {
  late final DispatchSession session;
  late final DispatchBoardGame game;
  Timer? _guidanceTimer;
  int _guidanceRevision = -1;
  bool _guidanceExpanded = true;

  bool get reduceMotion => MediaQuery.disableAnimationsOf(context);

  @override
  void initState() {
    super.initState();
    session = widget.session ?? DispatchSession();
    game = DispatchBoardGame(session);
    WidgetsBinding.instance.addObserver(this);
    if (!session.ready) unawaited(session.load());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    session.setActive(active);
    game.pressedParcel = null;
    game.cancelTravel();
    if (active) {
      game.resumeEngine();
    } else {
      game.pauseEngine();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _guidanceTimer?.cancel();
    if (widget.session == null) session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    game.reducedMotion = reduceMotion;
    game.largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
    game.guideParcel = session.tutorialParcel;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xfffff5df), DispatchTheme.apron],
          ),
        ),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([session, game.presentation]),
            builder: (context, _) {
              game.guideParcel = session.tutorialParcel;
              _observeGuidance();
              if (!session.ready) {
                return const Center(child: CircularProgressIndicator());
              }
              return Semantics(
                container: true,
                explicitChildNodes: true,
                label: 'Cascade Dispatch game ready',
                child: LayoutBuilder(
                  builder: (context, constraints) => Stack(
                    children: [
                      ExcludeSemantics(
                        excluding: !session.welcomed,
                        child: IgnorePointer(
                          ignoring: !session.welcomed,
                          child: _gameSurface(constraints),
                        ),
                      ),
                      if (!session.welcomed)
                        Positioned.fill(
                          child: ColoredBox(
                            color: const Color(0xb3243747),
                            child: _welcome(constraints),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _gameSurface(BoxConstraints constraints) {
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
    final adaptiveScroll =
        largeText || constraints.maxWidth > constraints.maxHeight;
    final width = math.min(constraints.maxWidth, 460.0);
    final height = adaptiveScroll
        ? math.max(largeText ? 1100.0 : 760.0, constraints.maxHeight)
        : constraints.maxHeight;
    final layout = DispatchSceneLayout(
      Size(width, height),
      largeText: largeText,
    );
    final surface = SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: IgnorePointer(child: GameWidget(game: game)),
            ),
          ),
          Positioned.fromRect(
            rect: layout.yard,
            child: _yard(layout.yard.size),
          ),
          Positioned(top: layout.hudTop, left: 14, right: 14, child: _hud()),
          Positioned.fromRect(rect: layout.manifest, child: _manifest()),
          Positioned(
            top: layout.guidanceY,
            left: 25,
            right: 25,
            child: AnimatedSwitcher(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              child: _guidance(),
            ),
          ),
          Positioned(
            top: layout.bayY - 26,
            left: width / 2 - 93,
            width: 186,
            height: 52,
            child: Semantics(
              key: const Key('holding-dock'),
              label:
                  'Holding bay, ${session.state.tray.length} of 3 slots occupied. ${session.state.tray.map((id) => session.puzzle.parcels[id].destination.label).join(', ')}',
              child: const SizedBox.expand(),
            ),
          ),
          Positioned(bottom: 9, left: 18, right: 18, child: _dock(largeText)),
        ],
      ),
    );
    return Align(
      alignment: Alignment.topCenter,
      child: adaptiveScroll ? SingleChildScrollView(child: surface) : surface,
    );
  }

  void _observeGuidance() {
    if (_guidanceRevision == session.revision) return;
    _guidanceRevision = session.revision;
    _guidanceTimer?.cancel();
    _guidanceExpanded = true;
    if (session.tutorialParcel == null &&
        session.status == DispatchStatus.playing &&
        !game.largeText) {
      _guidanceTimer = Timer(const Duration(milliseconds: 2800), () {
        if (!mounted || session.tutorialParcel != null) return;
        setState(() => _guidanceExpanded = false);
      });
    }
  }

  Widget _welcome(BoxConstraints constraints) {
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Container(
            margin: const EdgeInsets.all(18),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 19),
            decoration: DispatchTheme.panel(radius: 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: DispatchTheme.sky,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: DispatchTheme.ink,
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.flight_rounded,
                            size: 20,
                            color: DispatchTheme.ink,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      height: 48,
                      child: IconButton(
                        tooltip: 'Settings',
                        onPressed: _settings,
                        style: IconButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          backgroundColor: DispatchTheme.sky,
                          side: const BorderSide(
                            color: DispatchTheme.ink,
                            width: 1.5,
                          ),
                          visualDensity: VisualDensity.standard,
                          tapTargetSize: MaterialTapTargetSize.padded,
                        ),
                        icon: const Icon(Icons.tune_rounded),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pack the planes!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 30,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap, sort, take off.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: DispatchTheme.muted,
                  ),
                ),
                const SizedBox(height: 15),
                const _IntroRule(
                  number: '1',
                  title: 'Follow the suitcase arrow',
                  body: 'Tap only when its lane to the edge is clear.',
                ),
                const _IntroRule(
                  number: '2',
                  title: 'Match the ticket order',
                  body: 'Bags board A, B or C in the order shown above.',
                ),
                const _IntroRule(
                  number: '3',
                  title: 'Keep a holding slot open',
                  body: 'Early bags wait below. Three waiting bags jam.',
                ),
                const SizedBox(height: 11),
                SizedBox(
                  height: 54,
                  child: FilledButton.icon(
                    key: const Key('start-playing'),
                    onPressed: session.startPlaying,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Play first shift'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _hud() => Row(
    children: [
      Expanded(
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: DispatchTheme.paper,
              borderRadius: BorderRadius.circular(21),
              border: Border.all(color: DispatchTheme.ink, width: 2),
              boxShadow: const [
                BoxShadow(color: Color(0x34203749), offset: Offset(0, 4)),
              ],
            ),
            child: game.largeText
                ? Text(
                    'Shift ${session.shift + 1}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.flight_takeoff_rounded, size: 17),
                      const SizedBox(width: 6),
                      Text(
                        'Shift ${session.shift + 1}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
      IconButton(
        tooltip: 'How to play',
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: DispatchTheme.paper,
          side: const BorderSide(color: DispatchTheme.ink, width: 1.5),
          visualDensity: VisualDensity.standard,
        ),
        onPressed: _help,
        icon: const Icon(Icons.help_outline_rounded, size: 23),
      ),
      IconButton(
        tooltip: 'Settings',
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: DispatchTheme.paper,
          side: const BorderSide(color: DispatchTheme.ink, width: 1.5),
          visualDensity: VisualDensity.standard,
        ),
        onPressed: _settings,
        icon: const Icon(Icons.tune_rounded, size: 23),
      ),
    ],
  );

  Widget _manifest() {
    final delivered = game.displayedDelivered;
    final remaining = session.puzzle.orders.skip(delivered).toList();
    return Semantics(
      key: const Key('delivery-ticket'),
      label: 'Delivery order: ${remaining.map((d) => d.label).join(', ')}',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: DispatchTheme.paper,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: DispatchTheme.ink, width: 2),
            boxShadow: const [
              BoxShadow(
                color: Color(0x34203749),
                offset: Offset(0, 5),
                blurRadius: 2,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Boarding order',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: DispatchTheme.ink,
                      ),
                    ),
                  ),
                  Text(
                    '$delivered/${session.puzzle.orders.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: DispatchTheme.muted,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (remaining.isEmpty)
                const Text(
                  'All bags aboard!',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: DispatchTheme.ink,
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = game.largeText ? 7 : 10;
                    return Wrap(
                      spacing: 3,
                      runSpacing: 3,
                      children: [
                        for (var i = 0; i < remaining.length; i++)
                          Container(
                            width:
                                ((constraints.maxWidth - (columns - 1) * 3) /
                                        columns)
                                    .floorToDouble(),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: i == 0
                                  ? DispatchTheme.gold
                                  : DispatchTheme.parcel(remaining[i]),
                              borderRadius: BorderRadius.circular(3),
                              border: Border.all(
                                color: DispatchTheme.ink,
                                width: i == 0 ? 2 : 1,
                              ),
                            ),
                            child: Text(
                              remaining[i].label,
                              style: const TextStyle(
                                fontSize: 14,
                                height: 1.3,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _activate(int id) {
    if (!_canActivate(id)) return;
    if (session.tutorialParcel != null && id != session.tutorialParcel) return;
    session.remove(id);
  }

  bool _canActivate(int id) =>
      session.welcomed &&
      session.status == DispatchStatus.playing &&
      (session.tutorialParcel == null || session.tutorialParcel == id);

  Widget _yard(Size size) {
    final cell = (size.width - 8) / session.puzzle.size;
    final rowHeight = (size.height - 8) / session.puzzle.size;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        key: const Key('dispatch-yard'),
        children: [
          for (final suitcase in session.puzzle.parcels)
            if (session.state.removed & (1 << suitcase.id) == 0)
              Positioned(
                left: 4 + suitcase.column * cell,
                top: 4 + suitcase.row * rowHeight,
                width: cell,
                height: rowHeight,
                child: Semantics(
                  excludeSemantics: true,
                  button: true,
                  enabled: _canActivate(suitcase.id),
                  label:
                      'Suitcase ${suitcase.destination.label}, row ${suitcase.row + 1}, column ${suitcase.column + 1}, arrow ${suitcase.direction.name}',
                  value:
                      session.tutorialParcel != null &&
                          session.tutorialParcel != suitcase.id
                      ? 'Follow the glowing suitcase first'
                      : '${suitcase.destination == game.displayedNextDestination ? 'Next flight, ' : ''}${session.puzzle.canRemove(suitcase.id, session.state.removed) ? 'lane clear' : 'lane blocked'}',
                  onTap: _canActivate(suitcase.id)
                      ? () => _activate(suitcase.id)
                      : null,
                  child: Listener(
                    onPointerDown: (_) => game.pressedParcel =
                        _canActivate(suitcase.id) ? suitcase.id : null,
                    onPointerUp: (_) => game.pressedParcel = null,
                    onPointerCancel: (_) => game.pressedParcel = null,
                    child: TextButton(
                      key: Key('parcel-${suitcase.id}'),
                      onPressed: _canActivate(suitcase.id)
                          ? () => _activate(suitcase.id)
                          : null,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        overlayColor: Colors.transparent,
                        splashFactory: NoSplash.splashFactory,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
          if (session.status != DispatchStatus.playing &&
              !game.travelling &&
              !game.celebrating)
            Positioned.fill(child: _result()),
        ],
      ),
    );
  }

  Widget _guidance() {
    final tutorial = session.tutorialParcel != null;
    if (!tutorial && !_guidanceExpanded && !game.largeText) {
      return Semantics(
        key: const Key('guidance-collapsed'),
        label: 'Airport status ready',
        liveRegion: true,
        child: Align(
          child: Container(
            width: 46,
            height: 34,
            decoration: DispatchTheme.panel(
              color: const Color(0xe6fff4cf),
              radius: 17,
            ),
            child: const Icon(
              Icons.route_rounded,
              size: 18,
              color: DispatchTheme.ink,
            ),
          ),
        ),
      );
    }
    const tutorialMessages = [
      'Tap glowing A — lane clear.',
      'Move C aside. It waits below.',
      'Send A. C boards next.',
    ];
    final message = tutorial
        ? tutorialMessages[session.tutorialStep]
        : game.travelling
        ? session.lastEvent == 'hold'
              ? 'Bag moving to holding — keep sorting.'
              : session.lastDeliveryCount > 1
              ? 'Waiting bags boarding — keep sorting.'
              : 'Bag boarding — keep sorting.'
        : session.lastEvent == 'start'
        ? 'Clear an arrow lane. Save a waiting spot.'
        : session.message;
    if (game.largeText) {
      return Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (tutorial)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Move ${session.tutorialStep + 1} of 3',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: DispatchTheme.accent,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    height: 48,
                    child: TextButton(
                      key: const Key('skip-tips'),
                      onPressed: session.skipTutorial,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(64, 48),
                        padding: EdgeInsets.zero,
                      ),
                      child: const Text('Skip', style: TextStyle(fontSize: 11)),
                    ),
                  ),
                ],
              ),
            Text(
              message,
              key: const Key('dispatch-message'),
              style: const TextStyle(
                fontSize: 12,
                height: 1.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );
    }
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('guidance-card'),
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.fromLTRB(10, 0, 8, 0),
        decoration: DispatchTheme.panel(
          color: const Color(0xfffff4cf),
          radius: 18,
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tutorial
                    ? DispatchTheme.gold.withValues(alpha: .35)
                    : DispatchTheme.ink.withValues(alpha: .10),
                shape: BoxShape.circle,
              ),
              child: Icon(
                tutorial
                    ? Icons.touch_app_rounded
                    : session.lastEvent == 'cascade'
                    ? Icons.auto_awesome_rounded
                    : Icons.luggage_rounded,
                size: 18,
                color: DispatchTheme.ink,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tutorial)
                    Text(
                      'Move ${session.tutorialStep + 1} of 3',
                      style: const TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        color: DispatchTheme.accent,
                      ),
                    ),
                  Text(
                    message,
                    key: const Key('dispatch-message'),

                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            if (tutorial)
              SizedBox(
                width: 56,
                height: 48,
                child: TextButton(
                  key: const Key('skip-tips'),
                  onPressed: session.skipTutorial,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(56, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    visualDensity: VisualDensity.standard,
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  child: const Text('Skip', style: TextStyle(fontSize: 11)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dock(bool largeText) => Row(
    children: [
      SizedBox(
        width: 56,
        height: 48,
        child: FilledButton(
          key: const Key('undo'),
          onPressed: session.canUndo ? session.undo : null,
          style: FilledButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: DispatchTheme.paper,
            disabledBackgroundColor: const Color(0xffeee4cf),
            foregroundColor: DispatchTheme.ink,
            disabledForegroundColor: DispatchTheme.muted,
          ),
          child: const Tooltip(
            message: 'Undo last move',
            child: Icon(Icons.undo_rounded, semanticLabel: 'Undo last move'),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child:
            session.status == DispatchStatus.cleared &&
                !game.travelling &&
                !game.celebrating
            ? Semantics(
                button: true,
                label: 'Next shift',
                child: largeText
                    ? FilledButton(
                        key: const Key('next-shift'),
                        onPressed: session.next,
                        child: const Text('Next'),
                      )
                    : FilledButton.icon(
                        key: const Key('next-shift'),
                        onPressed: session.next,
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text('Next shift'),
                      ),
              )
            : Semantics(
                label: game.celebrating
                    ? 'Aircraft taking off'
                    : '${session.state.tray.length} of 3 holding slots occupied',
                child: ExcludeSemantics(
                  child: game.celebrating
                      ? const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.flight_takeoff_rounded, size: 18),
                              SizedBox(width: 6),
                              Text(
                                'Cleared!',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        )
                      : game.largeText
                      ? Text(
                          '${session.state.tray.length}/3',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.luggage_rounded, size: 17),
                            const SizedBox(width: 5),
                            Text(
                              '${session.state.tray.length} / 3 waiting',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
      ),
      const SizedBox(width: 12),
      IconButton(
        key: const Key('restart'),
        tooltip: 'Restart shift',
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: DispatchTheme.paper,
          side: const BorderSide(color: DispatchTheme.ink, width: 1.5),
          visualDensity: VisualDensity.standard,
        ),
        onPressed: _restart,
        icon: const Icon(Icons.refresh_rounded),
      ),
    ],
  );

  Widget _result() {
    final clear = session.status == DispatchStatus.cleared;
    final achievement = session.lastDeliveryCount > 1
        ? '${session.lastDeliveryCount}-bag cascade finish'
        : session.undos == 0
        ? 'Cleared without Undo'
        : session.state.peakHeld > 0
        ? 'Peak holding: ${session.state.peakHeld} of 3'
        : '${session.undos} ${session.undos == 1 ? 'Undo' : 'Undos'} used';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 276,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              decoration: _overlayDecoration(radius: 24, opaque: true),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: clear
                          ? DispatchTheme.gold.withValues(alpha: .34)
                          : DispatchTheme.accent.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: clear
                            ? DispatchTheme.gold
                            : DispatchTheme.accent,
                        width: 2,
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            clear
                                ? Icons.flight_takeoff_rounded
                                : Icons.luggage_rounded,
                            size: 21,
                            color: clear
                                ? DispatchTheme.ink
                                : DispatchTheme.accent,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            clear ? 'FLIGHT CLEARED' : 'HOLDING FULL',
                            style: TextStyle(
                              fontSize: 10,
                              letterSpacing: .7,
                              fontWeight: FontWeight.w900,
                              color: clear
                                  ? DispatchTheme.ink
                                  : DispatchTheme.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      clear ? 'Ready for\ntakeoff!' : 'Let’s make room.',
                      key: const Key('dispatch-result'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 27,
                        height: 1.04,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.7,
                      ),
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    clear
                        ? '${session.puzzle.orders.length} suitcases made the flight.'
                        : 'All three holding slots are full.\nUndo and open a different lane.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      color: DispatchTheme.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (clear) ...[
                    const SizedBox(height: 11),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: DispatchTheme.sky.withValues(alpha: .7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: DispatchTheme.ink.withValues(alpha: .18),
                        ),
                      ),
                      child: Text(
                        achievement,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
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
  }

  BoxDecoration _overlayDecoration({
    required double radius,
    bool opaque = false,
  }) {
    return DispatchTheme.panel(
      color: opaque ? DispatchTheme.paper : const Color(0xf7fff9e9),
      radius: radius,
    );
  }

  void _restart() {
    if (session.actions.isEmpty || session.status != DispatchStatus.playing) {
      session.restart();
      return;
    }
    _sheet(
      (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _PanelHeader(
            icon: Icons.refresh_rounded,
            eyebrow: 'GROUND CREW',
            title: 'Restart this shift?',
          ),
          const SizedBox(height: 13),
          const Text(
            'Every suitcase returns to its starting lane. Undo only steps back once.',
            style: TextStyle(
              fontSize: 14,
              height: 1.35,
              color: DispatchTheme.muted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Keep playing'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () {
                    Navigator.pop(context);
                    session.restart();
                  },
                  child: const Text('Restart'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _sheet(Widget Function(BuildContext) builder) {
    game.pressedParcel = null;
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close airport panel',
      barrierColor: const Color(0xa6243747),
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, _, _) => SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 430,
                maxHeight: MediaQuery.sizeOf(dialogContext).height * .82,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 22),
                decoration: DispatchTheme.panel(radius: 30),
                child: Material(
                  type: MaterialType.transparency,
                  child: SingleChildScrollView(child: builder(dialogContext)),
                ),
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (context, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, .08),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: child,
        ),
      ),
    );
  }

  void _help() => _sheet(
    (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _PanelHeader(
          icon: Icons.airplane_ticket_rounded,
          eyebrow: 'FLIGHT SCHOOL',
          title: 'Pack every plane.',
        ),
        const SizedBox(height: 20),
        _helpRow(
          Icons.open_with_rounded,
          'Follow its arrow',
          'Tap a suitcase only when the lane from its arrow to the edge is empty.',
        ),
        _helpRow(
          Icons.airplane_ticket_rounded,
          'Read the flight ticket',
          'The highlighted letter is the destination that must dispatch next.',
        ),
        _helpRow(
          Icons.luggage_rounded,
          'Protect the holding bay',
          'Early suitcases wait below and leave automatically when matched. Three waiting suitcases jam the shift.',
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'No timer. Unlimited free Undo and Restart.',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Got it'),
        ),
      ],
    ),
  );

  Widget _helpRow(IconData icon, String title, String body) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: DispatchTheme.gold.withValues(alpha: .25),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, size: 23),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                body,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  color: DispatchTheme.muted,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  void _settings() => _sheet(
    (context) => ListenableBuilder(
      listenable: session,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _PanelHeader(
            icon: Icons.tune_rounded,
            eyebrow: 'CONTROL TOWER',
            title: 'Make it yours.',
          ),
          const SizedBox(height: 15),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.volume_up_rounded),
            title: const Text(
              'Sound effects',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text('Soft luggage taps & dispatch chimes'),
            value: session.sound,
            onChanged: session.setSound,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.music_note_rounded),
            title: const Text(
              'Music',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text('A quiet melody for your shift'),
            value: session.music,
            onChanged: session.setMusic,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.vibration_rounded),
            title: const Text(
              'Haptics',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: const Text('Gentle feedback on supported phones'),
            value: session.haptics,
            onChanged: session.setHaptics,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 15),
            child: Text(
              'Progress stays on this device. No ads. No accounts.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: DispatchTheme.muted,
              ),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    ),
  );
}

class _PanelHeader extends StatelessWidget {
  const _PanelHeader({
    required this.icon,
    required this.eyebrow,
    required this.title,
  });

  final IconData icon;
  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: DispatchTheme.sky,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: DispatchTheme.ink, width: 1.5),
            boxShadow: const [
              BoxShadow(color: Color(0x24243747), offset: Offset(0, 3)),
            ],
          ),
          child: Icon(icon, size: 25),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: const TextStyle(
                  fontSize: 9,
                  letterSpacing: 1,
                  color: DispatchTheme.accent,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 24,
                  height: 1.05,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Close',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    );
  }
}

class _IntroRule extends StatelessWidget {
  const _IntroRule({
    required this.number,
    required this.title,
    required this.body,
  });

  final String number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IntroRuleVisual(number: number),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.25,
                    color: DispatchTheme.muted,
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

class _IntroRuleVisual extends StatelessWidget {
  const _IntroRuleVisual({required this.number});

  final String number;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 70,
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: switch (number) {
          '1' => DispatchTheme.parcel(Destination.a).withValues(alpha: .72),
          '2' => DispatchTheme.sky,
          _ => DispatchTheme.parcel(Destination.c).withValues(alpha: .66),
        },
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: DispatchTheme.ink, width: 1.5),
        boxShadow: const [
          BoxShadow(color: Color(0x24243747), offset: Offset(0, 2)),
        ],
      ),
      child: switch (number) {
        '1' => const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.luggage_rounded, size: 20),
            Icon(Icons.arrow_forward_rounded, size: 23),
          ],
        ),
        '2' => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final label in ['A', 'B', 'C'])
              Container(
                width: 16,
                height: 22,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: label == 'A'
                      ? DispatchTheme.gold
                      : DispatchTheme.paper,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: DispatchTheme.ink),
                ),
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
          ],
        ),
        _ => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: 16,
                height: 23,
                margin: const EdgeInsets.symmetric(horizontal: 1),
                decoration: BoxDecoration(
                  color: i == 2 ? DispatchTheme.accent : DispatchTheme.paper,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: DispatchTheme.ink),
                ),
                child: i == 2
                    ? const Icon(
                        Icons.priority_high_rounded,
                        size: 14,
                        color: DispatchTheme.paper,
                      )
                    : const Icon(Icons.luggage_rounded, size: 12),
              ),
          ],
        ),
      },
    );
  }
}
