import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/dispatch_board.dart';
import '../game/dispatch_rules.dart';
import '../game/dispatch_session.dart';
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
    game.guideParcel = session.tutorialParcel;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xfff9f2e3), Color(0xffe9dcc4)],
          ),
        ),
        child: SafeArea(
          child: ListenableBuilder(
            listenable: session,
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
                  builder: (context, constraints) => session.welcomed
                      ? _gameSurface(constraints)
                      : _welcome(constraints),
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
        constraints.maxHeight < 640 ||
        constraints.maxWidth > constraints.maxHeight;
    final surfaceHeight = adaptiveScroll
        ? math.max(720.0, constraints.maxHeight)
        : constraints.maxHeight;
    final size = Size(constraints.maxWidth, surfaceHeight);
    final yardRect = _yardRect(size);
    final surface = SizedBox(
      width: size.width,
      height: size.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned.fill(
            child: ExcludeSemantics(
              child: CustomPaint(painter: _RunwayPainter()),
            ),
          ),
          Positioned.fromRect(rect: yardRect, child: _yard(yardRect.width)),
          Positioned(top: 8, left: 10, right: 10, child: _hud()),
          Positioned(
            top: yardRect.bottom + 8,
            left: 12,
            right: 12,
            child: _guidance(),
          ),
          Positioned(bottom: 10, left: 10, right: 10, child: _dock(largeText)),
        ],
      ),
    );
    if (!adaptiveScroll) return surface;
    return SingleChildScrollView(child: surface);
  }

  Rect _yardRect(Size size) {
    const topLimit = 106.0;
    final bottomLimit = size.height - 190;
    final available = math.max(250.0, bottomLimit - topLimit);
    final side = math.min(size.width, available);
    final breathingRoom = math.max(0.0, available - side);
    return Rect.fromLTWH(
      (size.width - side) / 2,
      topLimit + breathingRoom * .44,
      side,
      side,
    );
  }

  Widget _welcome(BoxConstraints constraints) {
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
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
                const _IntroSuitcase(),
                const SizedBox(height: 16),
                const Text(
                  'Route every suitcase.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 31,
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
                  body: 'The highlighted destination must leave next.',
                ),
                const _IntroRule(
                  number: '3',
                  icon: Icons.luggage_rounded,
                  title: 'Keep a holding slot open',
                  body: 'Early bags wait below. Fill all three and you jam.',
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

  Widget _hud() {
    final remaining = session.puzzle.orders
        .skip(session.state.delivered)
        .toList();
    return Container(
      key: const Key('delivery-ticket'),
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 9),
      decoration: _overlayDecoration(radius: 19),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      const Text(
                        'CASCADE DISPATCH',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: DispatchTheme.ink,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'SHIFT ${session.shift + 1}',
                          style: const TextStyle(
                            color: Color(0xfffff8e9),
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: .6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${session.state.delivered}/${session.puzzle.orders.length}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: DispatchTheme.muted,
                ),
              ),
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton(
                  tooltip: 'How to play',
                  onPressed: _help,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    visualDensity: VisualDensity.standard,
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  icon: const Icon(Icons.help_outline_rounded, size: 21),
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
                  icon: const Icon(Icons.tune_rounded, size: 21),
                ),
              ),
            ],
          ),
          const SizedBox(height: 1),
          Row(
            children: [
              Text(
                remaining.isEmpty ? 'ALL SENT' : 'NEXT',
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                  color: remaining.isEmpty
                      ? DispatchTheme.ink
                      : DispatchTheme.accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: remaining.isEmpty
                    ? const Text(
                        'Every suitcase reached its flight.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : Semantics(
                        label:
                            'Delivery order: ${remaining.map((d) => d.label).join(', ')}',
                        child: ExcludeSemantics(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              children: [
                                for (var i = 0; i < remaining.length; i++) ...[
                                  if (i > 0) const SizedBox(width: 4),
                                  _badge(remaining[i], next: i == 0),
                                ],
                              ],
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

  Widget _badge(Destination destination, {bool next = false}) {
    return Container(
      width: next ? 34 : 22,
      height: next ? 27 : 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: next
            ? DispatchTheme.ink
            : DispatchTheme.parcel(destination).withValues(alpha: .68),
        borderRadius: BorderRadius.circular(next ? 9 : 7),
      ),
      child: Text(
        destination.label,
        style: TextStyle(
          fontSize: next ? 16 : 12,
          fontWeight: FontWeight.w900,
          color: next ? const Color(0xfffff8e9) : DispatchTheme.ink,
        ),
      ),
    );
  }

  void _activate(int id) {
    if (session.tutorialParcel != null && id != session.tutorialParcel) return;
    session.remove(id);
  }

  bool _canActivate(int id) =>
      session.status == DispatchStatus.playing &&
      (session.tutorialParcel == null || session.tutorialParcel == id);

  Widget _yard(double width) {
    final cell = (width - 20) / session.puzzle.size;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        key: const Key('dispatch-yard'),
        children: [
          ExcludeSemantics(
            child: IgnorePointer(child: GameWidget(game: game)),
          ),
          for (final suitcase in session.puzzle.parcels)
            if (session.state.removed & (1 << suitcase.id) == 0)
              Positioned(
                left: 10 + suitcase.column * cell,
                top: 10 + suitcase.row * cell,
                width: cell,
                height: cell,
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
          if (session.status != DispatchStatus.playing)
            Positioned.fill(child: _result()),
        ],
      ),
    );
  }

  Widget _guidance() {
    final tutorial = session.tutorialParcel != null;
    const tutorialMessages = [
      'Tap the glowing A. Its arrow has a clear lane.',
      'A is blocked. Move C into the holding bay.',
      'Now tap A. A and C dispatch together!',
    ];
    final message = tutorial
        ? tutorialMessages[session.tutorialStep]
        : session.message;
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
        decoration: _overlayDecoration(radius: 17),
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
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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

  Widget _dock(bool largeText) {
    final jammed = session.status == DispatchStatus.jammed;
    final cleared = session.status == DispatchStatus.cleared;
    final slots = Semantics(
      label:
          'Holding bay, ${session.state.tray.length} of 3 slots occupied. ${session.state.tray.map((id) => session.puzzle.parcels[id].destination.label).join(', ')}',
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 5),
              Expanded(child: _holdingSlot(i, jammed)),
            ],
          ],
        ),
      ),
    );
    final undo = SizedBox(
      width: 56,
      height: 48,
      child: Semantics(
        label: 'Undo last move',
        button: true,
        enabled: session.canUndo,
        child: ExcludeSemantics(
          child: FilledButton(
            key: const Key('undo'),
            onPressed: session.canUndo ? session.undo : null,
            style: FilledButton.styleFrom(
              backgroundColor: DispatchTheme.ink,
              foregroundColor: DispatchTheme.paper,
              minimumSize: const Size(56, 48),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              elevation: 0,
              visualDensity: VisualDensity.standard,
              tapTargetSize: MaterialTapTargetSize.padded,
            ),
            child: const Icon(Icons.undo_rounded, size: 21),
          ),
        ),
      ),
    );
    final restart = SizedBox(
      width: 48,
      height: 48,
      child: IconButton.filledTonal(
        key: const Key('restart'),
        tooltip: 'Restart shift',
        onPressed: _restart,
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: const Color(0xffe8dfcc),
          visualDensity: VisualDensity.standard,
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
        icon: const Icon(Icons.refresh_rounded, size: 23),
      ),
    );
    return Container(
      key: const Key('holding-dock'),
      padding: const EdgeInsets.fromLTRB(10, 7, 9, 8),
      decoration: _overlayDecoration(radius: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    jammed
                        ? 'BAY JAMMED'
                        : cleared
                        ? 'SHIFT CLEAR'
                        : 'HOLDING BAY',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                      color: jammed
                          ? DispatchTheme.accent
                          : DispatchTheme.muted,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${session.state.tray.length} / 3',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          if (cleared)
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('next-shift'),
                    onPressed: session.next,
                    icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                    label: const Text('Next shift'),
                  ),
                ),
                const SizedBox(width: 7),
                undo,
                const SizedBox(width: 7),
                restart,
              ],
            )
          else if (largeText)
            Column(
              children: [
                slots,
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: undo),
                    const SizedBox(width: 7),
                    restart,
                  ],
                ),
              ],
            )
          else
            Row(
              children: [
                Expanded(child: slots),
                const SizedBox(width: 8),
                undo,
                const SizedBox(width: 7),
                restart,
              ],
            ),
        ],
      ),
    );
  }

  Widget _holdingSlot(int index, bool jammed) {
    final occupied = index < session.state.tray.length;
    final destination = occupied
        ? session.puzzle.parcels[session.state.tray[index]].destination
        : null;
    return AnimatedContainer(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      height: 43,
      decoration: BoxDecoration(
        color: occupied
            ? DispatchTheme.parcel(destination!).withValues(alpha: .22)
            : const Color(0x88e4dcc9),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: jammed ? DispatchTheme.accent : const Color(0xffcfc2aa),
          width: jammed ? 2 : 1,
        ),
      ),
      child: occupied
          ? _MiniSuitcase(destination: destination!)
          : const Icon(
              Icons.more_horiz_rounded,
              color: Color(0xffaa9d86),
              size: 22,
            ),
    );
  }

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

class _IntroSuitcase extends StatelessWidget {
  const _IntroSuitcase();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 132,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 132,
            height: 108,
            decoration: BoxDecoration(
              color: DispatchTheme.parcel(Destination.a),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: DispatchTheme.ink, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x33294b43),
                  offset: Offset(0, 7),
                  blurRadius: 12,
                ),
              ],
            ),
            child: const Icon(
              Icons.luggage_rounded,
              size: 78,
              color: DispatchTheme.ink,
            ),
          ),
          const Positioned(
            right: 52,
            child: Icon(
              Icons.east_rounded,
              size: 44,
              color: DispatchTheme.accent,
            ),
          ),
          Positioned(
            left: 50,
            bottom: 2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xfffff8e9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: DispatchTheme.ink),
              ),
              child: const Text(
                'A',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ],
      ),
    );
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

class _MiniSuitcase extends StatelessWidget {
  const _MiniSuitcase({required this.destination});

  final Destination destination;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(
          Icons.luggage_rounded,
          color: DispatchTheme.parcel(destination),
          size: 34,
          shadows: const [
            Shadow(color: Color(0x55294b43), offset: Offset(0, 2)),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          color: const Color(0xddfff8e9),
          child: Text(
            destination.label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}

class _RunwayPainter extends CustomPainter {
  const _RunwayPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    final center = size.width / 2;
    canvas.drawRect(
      Rect.fromLTWH(
        center - size.width * .19,
        0,
        size.width * .38,
        size.height,
      ),
      paint..color = const Color(0x22ffffff),
    );
    for (double y = 118; y < size.height - 80; y += 42) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(center - 2, y, 4, 22),
          const Radius.circular(2),
        ),
        paint..color = const Color(0x28a89675),
      );
    }
    canvas.drawLine(
      Offset(20, size.height - 31),
      Offset(size.width - 20, size.height - 31),
      paint
        ..color = const Color(0x27928162)
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
