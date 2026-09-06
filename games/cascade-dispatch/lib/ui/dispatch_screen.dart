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
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xfffbf7ed), DispatchTheme.paper, Color(0xffeee5d3)],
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
                  builder: (context, c) {
                    if (!session.welcomed) return _welcome(c);
                    final bigText =
                        MediaQuery.textScalerOf(context).scale(14) > 19;
                    final width = math.min(480.0, c.maxWidth) - 32;
                    final scroll = bigText || c.maxHeight < 700;
                    final content = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _header(bigText),
                        const SizedBox(height: 10),
                        _ticket(),
                        const SizedBox(height: 12),
                        if (scroll)
                          SizedBox(
                            height: math.max(
                              width,
                              session.puzzle.size * 52.0 + 20,
                            ),
                            child: _yard(
                              math.max(width, session.puzzle.size * 52.0 + 20),
                              showResult: !bigText,
                            ),
                          )
                        else
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, space) {
                                final side = math.max(
                                  session.puzzle.size * 52.0 + 20,
                                  math.min(width, space.maxHeight),
                                );
                                return Center(
                                  child: SizedBox(
                                    width: side,
                                    height: side,
                                    child: _yard(side),
                                  ),
                                );
                              },
                            ),
                          ),
                        if (bigText && session.status != DispatchStatus.playing)
                          _result(),
                        _guidance(),
                        _dock(bigText),
                        if (session.storageNotice != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              session.storageNotice!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                color: DispatchTheme.accent,
                              ),
                            ),
                          ),
                      ],
                    );
                    return Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: math.min(480.0, c.maxWidth),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          child: scroll
                              ? SingleChildScrollView(child: content)
                              : content,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _welcome(BoxConstraints constraints) {
    final artSize = math.min(
      360.0,
      math.min(constraints.maxWidth - 32, constraints.maxHeight * .43),
    );
    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(26, 12, 26, 24),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Settings',
                    onPressed: _settings,
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ),
                const Text(
                  'A LITTLE POCKET OF CALM',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                    color: DispatchTheme.accent,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Cascade\nDispatch',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 43,
                    height: .95,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.5,
                  ),
                ),
                SizedBox(
                  width: artSize,
                  height: artSize,
                  child: Image.asset(
                    'assets/art/post-office.png',
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.inventory_2_rounded,
                      size: 120,
                      color: DispatchTheme.accent,
                    ),
                  ),
                ),
                const Text(
                  'Little parcels. Clever moves.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Make room, follow the order,\nand let the deliveries flow.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: DispatchTheme.muted,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('start-playing'),
                    onPressed: session.startPlaying,
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('Let’s dispatch'),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'No timer. A fresh little puzzle, whenever you like.',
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

  Widget _header(bool bigText) => bigText
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Cascade Dispatch",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Shift ${session.shift + 1}",
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                IconButton(
                  tooltip: "How to play",
                  onPressed: _help,
                  icon: const Icon(Icons.help_outline_rounded),
                ),
                IconButton(
                  tooltip: "Settings",
                  onPressed: _settings,
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
          ],
        )
      : Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CASCADE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2.5,
                      color: DispatchTheme.accent,
                    ),
                  ),
                  Text(
                    'Dispatch',
                    style: TextStyle(
                      fontSize: 26,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.8,
                    ),
                  ),
                ],
              ),
            ),
            Semantics(
              label:
                  'Shift ${session.shift + 1}. ${session.completed} completed.',
              child: ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xffede7d7),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'SHIFT',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.8,
                        ),
                      ),
                      Text(
                        '${session.shift + 1}'.padLeft(2, '0'),
                        style: const TextStyle(
                          fontSize: 21,
                          height: 1.05,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 5),
            IconButton(
              tooltip: 'How to play',
              onPressed: _help,
              icon: const Icon(Icons.help_outline_rounded, size: 22),
            ),
            IconButton(
              tooltip: 'Settings',
              onPressed: _settings,
              icon: const Icon(Icons.tune_rounded, size: 22),
            ),
          ],
        );
  Widget _ticket() {
    final remaining = session.puzzle.orders
        .skip(session.state.delivered)
        .toList();
    return Container(
      key: const Key('delivery-ticket'),
      padding: const EdgeInsets.fromLTRB(13, 10, 13, 10),
      decoration: DispatchTheme.panel(radius: 19),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'DELIVER IN ORDER',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              Text(
                '${session.state.delivered}/${session.puzzle.orders.length} sent',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: DispatchTheme.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          if (remaining.isEmpty)
            const Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: DispatchTheme.ink,
                  size: 24,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Every parcel, right where it belongs.',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ],
            )
          else
            Semantics(
              label:
                  'Delivery order: ${remaining.map((d) => d.label).join(', ')}',
              child: ExcludeSemantics(
                child: Wrap(
                  spacing: 5,
                  runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (var i = 0; i < remaining.length; i++)
                      _badge(remaining[i], next: i == 0),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: TweenAnimationBuilder<double>(
              tween: Tween(
                end: session.state.delivered / session.puzzle.orders.length,
              ),
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 300),
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 3,
                color: DispatchTheme.ink,
                backgroundColor: const Color(0xffe9e2d3),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(Destination d, {bool next = false}) {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Container(
      width: (next ? 38 : 23) * scale,
      height: (next ? 31 : 26) * scale,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: next
            ? DispatchTheme.ink
            : DispatchTheme.parcel(d).withValues(alpha: .55),
        borderRadius: BorderRadius.circular(next ? 10 : 7),
        boxShadow: next
            ? const [BoxShadow(color: Color(0x25294b43), offset: Offset(0, 2))]
            : null,
      ),
      child: Text(
        d.label,
        style: TextStyle(
          fontSize: next ? 19 : 14,
          fontWeight: FontWeight.w900,
          color: next ? const Color(0xfffff9e9) : DispatchTheme.ink,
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

  Widget _yard(double width, {bool showResult = true}) {
    final cell = (width - 20) / session.puzzle.size;
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        key: const Key('dispatch-yard'),
        children: [
          ExcludeSemantics(
            child: IgnorePointer(child: GameWidget(game: game)),
          ),
          for (final p in session.puzzle.parcels)
            if (session.state.removed & (1 << p.id) == 0)
              Positioned(
                left: 10 + p.column * cell,
                top: 10 + p.row * cell,
                width: cell,
                height: cell,
                child: Semantics(
                  excludeSemantics: true,
                  button: true,
                  enabled: _canActivate(p.id),
                  label:
                      'Parcel ${p.destination.label}, row ${p.row + 1}, column ${p.column + 1}, arrow ${p.direction.name}',
                  value:
                      session.tutorialParcel != null &&
                          session.tutorialParcel != p.id
                      ? 'Follow the glowing parcel first'
                      : session.puzzle.canRemove(p.id, session.state.removed)
                      ? 'Path clear'
                      : 'Path blocked',
                  onTap: _canActivate(p.id) ? () => _activate(p.id) : null,
                  child: Listener(
                    onPointerDown: (_) =>
                        game.pressedParcel = _canActivate(p.id) ? p.id : null,
                    onPointerUp: (_) => game.pressedParcel = null,
                    onPointerCancel: (_) => game.pressedParcel = null,
                    child: TextButton(
                      key: Key('parcel-${p.id}'),
                      onPressed: _canActivate(p.id)
                          ? () => _activate(p.id)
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
          if (showResult && session.status != DispatchStatus.playing)
            Positioned.fill(child: _result()),
        ],
      ),
    );
  }

  Widget _guidance() {
    final tutorial = session.tutorialParcel != null;
    final messages = [
      'Tap the glowing A. Its arrow has a clear path.',
      'The next A is blocked. Let C wait in the bay.',
      'Now tap A. Watch A and C deliver together!',
    ];
    final message = tutorial ? messages[session.tutorialStep] : session.message;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Semantics(
        liveRegion: true,
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: tutorial
                    ? DispatchTheme.gold.withValues(alpha: .32)
                    : const Color(0xffe4e9dd),
                shape: BoxShape.circle,
              ),
              child: Icon(
                tutorial
                    ? Icons.touch_app_rounded
                    : session.lastEvent == 'cascade'
                    ? Icons.auto_awesome_rounded
                    : Icons.local_shipping_outlined,
                size: 17,
                color: DispatchTheme.ink,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tutorial)
                    Text(
                      'YOUR FIRST CASCADE · ${session.tutorialStep + 1}/3',
                      style: const TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .8,
                        color: DispatchTheme.accent,
                      ),
                    ),
                  Text(
                    message,
                    key: const Key('dispatch-message'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                      color: DispatchTheme.ink,
                    ),
                  ),
                ],
              ),
            ),
            if (tutorial)
              TextButton(
                key: const Key('skip-tips'),
                onPressed: session.skipTutorial,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text('Skip', style: TextStyle(fontSize: 11)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _dock(bool bigText) {
    final jam = session.status == DispatchStatus.jammed,
        clear = session.status == DispatchStatus.cleared;
    final slots = Semantics(
      label:
          'Holding tray, ${session.state.tray.length} of 3 slots occupied. ${session.state.tray.map((id) => session.puzzle.parcels[id].destination.label).join(', ')}',
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (var i = 0; i < 3; i++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i < 2 ? 6 : 0),
                  child: AnimatedContainer(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    height:
                        45 * MediaQuery.textScalerOf(context).scale(14) / 14,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i < session.state.tray.length
                          ? DispatchTheme.parcel(
                              session
                                  .puzzle
                                  .parcels[session.state.tray[i]]
                                  .destination,
                            )
                          : const Color(0xfff2eddf),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: jam
                            ? DispatchTheme.accent
                            : const Color(0xffd5cdbb),
                        width: jam ? 2 : 1,
                      ),
                    ),
                    child: AnimatedSwitcher(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 230),
                      transitionBuilder: (child, animation) =>
                          ScaleTransition(scale: animation, child: child),
                      child: Text(
                        i < session.state.tray.length
                            ? session
                                  .puzzle
                                  .parcels[session.state.tray[i]]
                                  .destination
                                  .label
                            : '·',
                        key: ValueKey(
                          i < session.state.tray.length
                              ? session.state.tray[i]
                              : -1,
                        ),
                        style: TextStyle(
                          fontSize: i < session.state.tray.length ? 23 : 27,
                          fontWeight: FontWeight.w900,
                          color: i < session.state.tray.length
                              ? DispatchTheme.ink
                              : const Color(0xffb8b29f),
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
    final undo = FilledButton(
      key: const Key('undo'),
      onPressed: session.canUndo ? session.undo : null,
      style: FilledButton.styleFrom(
        backgroundColor: DispatchTheme.ink,
        foregroundColor: DispatchTheme.paper,
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        elevation: 0,
      ),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.undo_rounded, size: 18),
          Text(
            'Undo',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
    final restart = IconButton.filledTonal(
      key: const Key('restart'),
      tooltip: 'Restart shift',
      onPressed: _restart,
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        backgroundColor: const Color(0xffece6d7),
      ),
      icon: const Icon(Icons.refresh_rounded, size: 23),
    );
    return Container(
      key: const Key('holding-dock'),
      padding: const EdgeInsets.all(12),
      decoration: DispatchTheme.panel(radius: 23),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!clear) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    jam ? 'A LITTLE ROOM TO RETHINK' : 'HOLDING BAY',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                      color: jam ? DispatchTheme.accent : DispatchTheme.muted,
                    ),
                  ),
                ),
                Text(
                  '${session.state.tray.length} / 3',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          if (clear) ...[
            FilledButton.icon(
              key: const Key('next-shift'),
              onPressed: session.next,
              icon: const Icon(Icons.arrow_forward_rounded, size: 21),
              label: const Text('Next shift'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: undo),
                const SizedBox(width: 8),
                restart,
              ],
            ),
          ] else if (bigText) ...[
            slots,
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(child: undo),
                const SizedBox(width: 8),
                restart,
              ],
            ),
          ] else
            Row(
              children: [
                Expanded(child: slots),
                const SizedBox(width: 10),
                undo,
                const SizedBox(width: 7),
                restart,
              ],
            ),
        ],
      ),
    );
  }

  Widget _result() {
    final clear = session.status == DispatchStatus.cleared;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 23),
          decoration: DispatchTheme.panel(
            color: const Color(0xfffffaf0),
            radius: 25,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: clear
                      ? DispatchTheme.gold.withValues(alpha: .3)
                      : DispatchTheme.parcel(Destination.a)
                            .withValues(alpha: .25),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  clear
                      ? Icons.mark_email_read_rounded
                      : Icons.inventory_2_outlined,
                  size: 32,
                  color: clear ? DispatchTheme.ink : DispatchTheme.accent,
                ),
              ),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  clear ? 'Beautifully\ndispatched!' : 'Let’s make room.',
                  key: const Key('dispatch-result'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 27,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.6,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                clear
                    ? '${session.puzzle.orders.length} parcels. One tidy little victory.'
                    : 'The bay is full. Undo a move\nand try another path.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.3,
                  color: DispatchTheme.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (clear)
                Padding(
                  padding: const EdgeInsets.only(top: 13),
                  child: Text(
                    'Peak bay ${session.state.peakHeld}/3 · ${session.undos} ${session.undos == 1 ? 'undo' : 'undos'}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .3,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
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
        title: const Text('A fresh start?'),
        content: const Text(
          'Reset this shift. You can also use Undo to go back just one move.',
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
          'A little order\ngoes a long way.',
          style: TextStyle(
            fontSize: 28,
            height: 1.1,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 22),
        _helpRow(
          Icons.north_east_rounded,
          'Follow the arrow',
          'Tap a parcel when its arrow has an empty path to the edge.',
        ),
        _helpRow(
          Icons.receipt_long_rounded,
          'Read the ticket',
          'The dark letter is needed next. All the upcoming deliveries stay visible.',
        ),
        _helpRow(
          Icons.inventory_2_outlined,
          'Keep a little room',
          'Early parcels wait in the bay. Matches ship automatically. Three left waiting means a jam.',
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 14),
          child: Text(
            'No timer. Unlimited free Undo. There’s always another way to try.',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: DispatchTheme.ink,
            ),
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
    padding: const EdgeInsets.only(bottom: 17),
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
          child: Icon(icon, size: 24),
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
            'Make yourself\ncomfortable.',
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
            subtitle: const Text('Soft pops & delivery chimes'),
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
              'Your progress stays on this device.\nNo ads. No accounts. Just a little sorting.',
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
