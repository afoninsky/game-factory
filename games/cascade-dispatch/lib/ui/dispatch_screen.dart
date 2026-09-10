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
            colors: [DispatchTheme.apron, DispatchTheme.apron],
          ),
        ),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([session, game.presentation]),
            builder: (context, _) {
              game.guideParcel = session.tutorialParcel;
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
                            color: const Color(0xb3203b50),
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
        largeText ||
        constraints.maxHeight < 740 ||
        constraints.maxWidth > constraints.maxHeight;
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
          Positioned(top: 0, left: 14, right: 14, child: _hud()),
          Positioned.fromRect(rect: layout.manifest, child: _manifest()),
          Positioned(
            top: layout.guidanceY,
            left: 25,
            right: 25,
            child: _guidance(),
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

  Widget _welcome(BoxConstraints constraints) {
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Container(
            margin: const EdgeInsets.all(18),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            decoration: BoxDecoration(
              color: const Color(0xfffff8e9),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'CASCADE DISPATCH',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.1,
                          color: DispatchTheme.accent,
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
                          visualDensity: VisualDensity.standard,
                          tapTargetSize: MaterialTapTargetSize.padded,
                        ),
                        icon: const Icon(Icons.tune_rounded),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Icon(
                  Icons.flight_takeoff_rounded,
                  size: 46,
                  color: DispatchTheme.ink,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Get every bag aboard.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 27,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Three rules. No timer. Every move matters.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: DispatchTheme.muted,
                  ),
                ),
                const SizedBox(height: 21),
                const _IntroRule(
                  number: '1',
                  icon: Icons.open_with_rounded,
                  title: 'Follow the suitcase arrow',
                  body: 'Tap only when its lane to the edge is clear.',
                ),
                const _IntroRule(
                  number: '2',
                  icon: Icons.airplane_ticket_rounded,
                  title: 'Match the ticket order',
                  body: 'Bags board A, B or C in the order shown above.',
                ),
                const _IntroRule(
                  number: '3',
                  icon: Icons.luggage_rounded,
                  title: 'Keep a holding slot open',
                  body: 'Early bags park below, then board automatically. Three still waiting? Undo is free.',
                ),
                const SizedBox(height: 17),
                FilledButton.icon(
                  key: const Key('start-playing'),
                  onPressed: session.startPlaying,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Start first shift'),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Your first three moves are guided on the real board.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: DispatchTheme.muted),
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
        child: Text(
          'SHIFT ${session.shift + 1}  /  BAGGAGE CREW',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: .6,
          ),
        ),
      ),
      IconButton(
        tooltip: 'How to play',
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          visualDensity: VisualDensity.standard,
        ),
        onPressed: _help,
        icon: const Icon(Icons.help_outline_rounded, size: 23),
      ),
      IconButton(
        tooltip: 'Settings',
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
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
      label:
          'Delivery order: ${remaining.map((d) => d.accessibleLabel).join(', ')}',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: DispatchTheme.ink,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'LOAD IN ORDER →',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: Color(0xfffff8e9),
                      ),
                    ),
                  ),
                  Text(
                    '$delivered/${session.puzzle.orders.length}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xfffff8e9),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (remaining.isEmpty)
                const Text(
                  'ALL BAGS ABOARD',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: Color(0xfffff8e9),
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
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    remaining[i].label,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      height: 1.3,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  _DestinationMarker(
                                    destination: remaining[i],
                                    size: 7,
                                  ),
                                ],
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
      !game.travelling &&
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
                      'Suitcase ${suitcase.destination.accessibleLabel}, row ${suitcase.row + 1}, column ${suitcase.column + 1}, arrow ${suitcase.direction.name}',
                  value:
                      session.tutorialParcel != null &&
                          session.tutorialParcel != suitcase.id
                      ? 'Follow the glowing suitcase first'
                      : session.puzzle.canRemove(
                          suitcase.id,
                          session.state.removed,
                        )
                      ? 'Lane clear'
                      : 'Lane blocked',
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
          if (session.status != DispatchStatus.playing && !game.travelling)
            Positioned.fill(child: _result()),
        ],
      ),
    );
  }

  Widget _guidance() {
    final tutorial = session.tutorialParcel != null;
    const tutorialMessages = [
      'Tap glowing A. Follow its clear arrow lane to the flight.',
      'Move C aside to free A. C waits below until its turn.',
      'Send A. The waiting C will follow automatically!',
    ];
    final message = game.travelling
        ? session.lastEvent == 'hold'
              ? 'Early bag: watch it park in holding.'
              : session.lastDeliveryCount > 1
              ? 'Watch the waiting bags board in order!'
              : 'Follow your bag to its aircraft.'
        : tutorial
        ? tutorialMessages[session.tutorialStep]
        : session.lastEvent == 'start'
        ? 'No timer. Clear a lane. Keep a holding space free.'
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
                      'GUIDED MOVE ${session.tutorialStep + 1} OF 3',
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
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),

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
                  if (tutorial && !game.travelling)
                    Text(
                      'GUIDED MOVE ${session.tutorialStep + 1} OF 3',
                      style: const TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .9,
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
          style: FilledButton.styleFrom(padding: EdgeInsets.zero),
          child: const Tooltip(
            message: 'Undo last move',
            child: Icon(Icons.undo_rounded, semanticLabel: 'Undo last move'),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: session.status == DispatchStatus.cleared && !game.travelling
            ? FilledButton.icon(
                key: const Key('next-shift'),
                onPressed: session.next,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: const Text('Next shift'),
              )
            : Text(
                game.travelling ? 'BAGS ON THE MOVE' : 'UNDO IS ALWAYS FREE',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
      ),
      const SizedBox(width: 12),
      IconButton(
        key: const Key('restart'),
        tooltip: 'Restart shift',
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          visualDensity: VisualDensity.standard,
        ),
        onPressed: _restart,
        icon: const Icon(Icons.refresh_rounded),
      ),
    ],
  );

  Widget _result() {
    final clear = session.status == DispatchStatus.cleared;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 260,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 21),
              decoration: _overlayDecoration(radius: 24, opaque: true),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    clear
                        ? Icons.flight_takeoff_rounded
                        : Icons.report_problem_rounded,
                    size: 40,
                    color: clear ? DispatchTheme.ink : DispatchTheme.accent,
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      clear ? 'Beautifully\ndispatched!' : 'Let’s make room.',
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
                  const SizedBox(height: 8),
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
                  const SizedBox(height: 8),
                  Text(
                    '${session.state.delivered} delivered · '
                    'Peak held ${session.state.peakHeld} · '
                    '${session.undos == 0 ? 'No undos' : '${session.undos} ${session.undos == 1 ? 'undo' : 'undos'}'}',
                    key: const Key('dispatch-result-metrics'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.25,
                      color: DispatchTheme.ink,
                      fontWeight: FontWeight.w900,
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

  BoxDecoration _overlayDecoration({
    required double radius,
    bool opaque = false,
  }) {
    return BoxDecoration(
      color: opaque ? const Color(0xfffffbf2) : const Color(0xeffffbf2),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0x99d1c5ad)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x221d3e35),
          offset: Offset(0, 5),
          blurRadius: 14,
        ),
      ],
    );
  }

  void _restart() {
    if (session.actions.isEmpty || session.status != DispatchStatus.playing) {
      session.restart();
      return;
    }
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restart this shift?'),
        content: const Text(
          'Reset every suitcase to its starting lane. Undo goes back only one move.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep playing'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              session.restart();
            },
            child: const Text('Restart'),
          ),
        ],
      ),
    );
  }

  void _sheet(Widget Function(BuildContext) builder) {
    game.pressedParcel = null;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: DispatchTheme.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .85,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: builder(context),
          ),
        ),
      ),
    );
  }

  void _help() => _sheet(
    (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Route every\nsuitcase.',
          style: TextStyle(
            fontSize: 28,
            height: 1.1,
            fontWeight: FontWeight.w900,
          ),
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
          'The highlighted letter and shape mark the destination that must dispatch next.',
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
          const Text(
            'Make your shift\ncomfortable.',
            style: TextStyle(
              fontSize: 28,
              height: 1.1,
              fontWeight: FontWeight.w900,
            ),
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

class _DestinationMarker extends StatelessWidget {
  const _DestinationMarker({required this.destination, required this.size});

  final Destination destination;
  final double size;

  @override
  Widget build(BuildContext context) {
    final icon = switch (destination) {
      Destination.a => Icons.circle,
      Destination.b => Icons.change_history_rounded,
      Destination.c => Icons.square_rounded,
    };
    return Icon(icon, size: size, color: DispatchTheme.ink);
  }
}

class _IntroRule extends StatelessWidget {
  const _IntroRule({
    required this.number,
    required this.icon,
    required this.title,
    required this.body,
  });

  final String number;
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: DispatchTheme.ink,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, color: const Color(0xfffff8e9), size: 23),
                Positioned(
                  right: 2,
                  top: 1,
                  child: Text(
                    number,
                    style: const TextStyle(
                      color: DispatchTheme.gold,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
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
