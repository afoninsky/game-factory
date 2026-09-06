import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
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

  @override
  void initState() {
    super.initState();
    session = widget.session ?? DispatchSession();
    game = DispatchBoardGame(session);
    WidgetsBinding.instance.addObserver(this);
    if (!session.ready) {
      unawaited(session.load());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    session.setActive(active);
    if (active) {
      game.resumeEngine();
    } else {
      game.pauseEngine();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (widget.session == null) {
      session.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    game.reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: session,
          builder: (context, _) => Semantics(
            container: true,
            label: 'Cascade Dispatch game ready',
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = math.min(440.0, constraints.maxWidth);
                return SingleChildScrollView(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: width,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _header(),
                            const SizedBox(height: 17),
                            if (!session.ready)
                              const Padding(
                                padding: EdgeInsets.all(60),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              )
                            else ...[
                              _order(),
                              const SizedBox(height: 12),
                              _tray(),
                              const SizedBox(height: 15),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 12,
                                runSpacing: 6,
                                children: [
                                  const Text(
                                    'DISPATCH YARD',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.6,
                                    ),
                                  ),
                                  Text(
                                    '${session.state.delivered}/${session.puzzle.orders.length} sent',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              _yard(width - 40),
                              const SizedBox(height: 10),
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  session.message,
                                  key: const Key('dispatch-message'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.35,
                                    color: DispatchTheme.muted,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 15),
                              if (session.status != DispatchStatus.playing)
                                _result(),
                              _controls(),
                              if (session.shift == 0 &&
                                  session.status == DispatchStatus.playing)
                                const Padding(
                                  padding: EdgeInsets.only(top: 14),
                                  child: Text(
                                    'Clear arrow paths. Follow the ticket.\nKeep one holding slot free.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.5,
                                      color: DispatchTheme.muted,
                                    ),
                                  ),
                                ),
                              if (session.storageNotice != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      session.storageNotice!,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: DispatchTheme.accent,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _header() {
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          session.shiftLabel,
          style: const TextStyle(
            fontSize: 10,
            letterSpacing: 1.8,
            fontWeight: FontWeight.w800,
            color: DispatchTheme.accent,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Cascade\nDispatch',
          style: TextStyle(
            fontSize: 31,
            height: .98,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.1,
          ),
        ),
      ],
    );
    final actions = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'How to play',
              onPressed: _help,
              icon: const Icon(Icons.help_outline_rounded),
            ),
            IconButton(
              tooltip: 'Settings',
              onPressed: _settings,
              icon: const Icon(Icons.tune_rounded),
            ),
          ],
        ),
        Text(
          '${session.completed} ${session.completed == 1 ? 'shift' : 'shifts'} cleared',
          style: const TextStyle(fontSize: 11, color: DispatchTheme.muted),
        ),
      ],
    );
    if (MediaQuery.textScalerOf(context).scale(14) > 19) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [title, actions],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: title),
        actions,
      ],
    );
  }

  Widget _order() {
    final remaining = session.puzzle.orders
        .skip(session.state.delivered)
        .toList();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xfffffdf7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DispatchTheme.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 6,
            children: [
              const Text(
                'DELIVERY TICKET',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.3,
                ),
              ),
              Text(
                remaining.isEmpty ? 'COMPLETE' : 'IN THIS ORDER',
                style: const TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: DispatchTheme.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (remaining.isEmpty)
            const Row(
              children: [
                Icon(Icons.task_alt_rounded),
                SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Every parcel accounted for.',
                    style: TextStyle(fontWeight: FontWeight.w700),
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
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (var i = 0; i < remaining.length; i++)
                      _badge(remaining[i], next: i == 0),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _badge(Destination destination, {bool next = false}) => Container(
    width: (next ? 42 : 27) * MediaQuery.textScalerOf(context).scale(14) / 14,
    height: (next ? 35 : 28) * MediaQuery.textScalerOf(context).scale(14) / 14,
    decoration: BoxDecoration(
      color: DispatchTheme.parcel(destination),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color: next ? DispatchTheme.ink : Colors.transparent,
        width: 2,
      ),
    ),
    alignment: Alignment.center,
    child: Text(
      destination.label,
      style: TextStyle(fontWeight: FontWeight.w900, fontSize: next ? 19 : 14),
    ),
  );

  Widget _tray() => Container(
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
    decoration: BoxDecoration(
      color: DispatchTheme.ink,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'HOLDING FOR LATER',
                style: TextStyle(
                  color: Color(0xfff6f1e7),
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            Text(
              '${session.state.tray.length} / 3',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          label:
              'Holding tray, ${session.state.tray.length} of 3 slots occupied. ${session.state.tray.map((id) => session.puzzle.parcels[id].destination.label).join(', ')}',
          child: ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < 3; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                      child: Container(
                        height:
                            42 *
                            MediaQuery.textScalerOf(context).scale(21) /
                            21,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: i < session.state.tray.length
                              ? DispatchTheme.parcel(
                                  session
                                      .puzzle
                                      .parcels[session.state.tray[i]]
                                      .destination,
                                )
                              : const Color(0xff38514d),
                          border: Border.all(color: const Color(0xff789187)),
                        ),
                        child: Text(
                          i < session.state.tray.length
                              ? session
                                    .puzzle
                                    .parcels[session.state.tray[i]]
                                    .destination
                                    .label
                              : '—',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            color: i < session.state.tray.length
                                ? DispatchTheme.ink
                                : const Color(0xff94aaa1),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _yard(double width) {
    final boardWidth = math.max(width, session.puzzle.size * 52.0);
    final cell = boardWidth / session.puzzle.size;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: boardWidth,
        height: boardWidth,
        child: Stack(
          children: [
            ExcludeSemantics(
              child: IgnorePointer(child: GameWidget(game: game)),
            ),
            for (final parcel in session.puzzle.parcels)
              if (session.state.removed & (1 << parcel.id) == 0)
                Positioned(
                  left: parcel.column * cell,
                  top: parcel.row * cell,
                  width: cell,
                  height: cell,
                  child: Semantics(
                    excludeSemantics: true,
                    onTap: session.status == DispatchStatus.playing
                        ? () => session.remove(parcel.id)
                        : null,
                    button: true,
                    enabled: session.status == DispatchStatus.playing,
                    label:
                        'Parcel ${parcel.destination.label}, row ${parcel.row + 1}, column ${parcel.column + 1}, arrow ${parcel.direction.name}',
                    value:
                        session.puzzle.canRemove(
                          parcel.id,
                          session.state.removed,
                        )
                        ? 'Path clear'
                        : 'Path blocked',
                    child: Tooltip(
                      message:
                          '${parcel.destination.label} · ${parcel.direction.name}',
                      child: TextButton(
                        key: Key('parcel-${parcel.id}'),
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: session.status == DispatchStatus.playing
                            ? () => session.remove(parcel.id)
                            : null,
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _result() {
    final clear = session.status == DispatchStatus.cleared;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              clear ? 'Dispatch complete!' : 'Tray jammed',
              key: const Key('dispatch-result'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w900,
                letterSpacing: -.6,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            clear
                ? '${session.puzzle.orders.length} deliveries · peak hold ${session.state.peakHeld}/3 · ${session.undos} undo'
                : 'Nothing is lost. Undo is always free.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: DispatchTheme.muted),
          ),
          if (clear)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('next-shift'),
                  onPressed: session.next,
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Next shift'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _controls() => Row(
    children: [
      Expanded(
        child: FilledButton.icon(
          key: const Key('undo'),
          onPressed: session.canUndo ? session.undo : null,
          icon: const Icon(Icons.undo_rounded, size: 19),
          label: const Text('Undo'),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: OutlinedButton.icon(
          key: const Key('restart'),
          onPressed: session.restart,
          icon: const Icon(Icons.refresh_rounded, size: 19),
          label: const Text('Restart'),
        ),
      ),
    ],
  );

  void _help() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('A little order\ngoes a long way.'),
        content: const SingleChildScrollView(
          child: Text(
            '1. Follow the arrows\nTap a parcel when its arrow points along empty cells to the edge. Parcels never turn.\n\n'
            '2. Read the ticket\nThe outlined letter is needed next. The whole order stays visible.\n\n'
            '3. Mind the holding tray\nEarly parcels wait in three slots. Matches ship automatically, sometimes in a cascade. '
            'Three parcels left waiting means a jam.\n\n'
            'Undo any move, even after a jam. Restart is free. There is no timer.',
            style: TextStyle(height: 1.5),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  void _settings() {
    showDialog<void>(
      context: context,
      builder: (context) => ListenableBuilder(
        listenable: session,
        builder: (context, _) => AlertDialog(
          title: const Text('Desk settings'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sound'),
                  subtitle: kIsWeb
                      ? const Text('Available in the Android app')
                      : null,
                  value: session.sound,
                  onChanged: kIsWeb ? null : session.setSound,
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Haptics'),
                  subtitle: kIsWeb
                      ? const Text('Available in the Android app')
                      : null,
                  value: session.haptics,
                  onChanged: kIsWeb ? null : session.setHaptics,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Offline play. Progress stays on this device.\nNo ads, accounts, or purchases.',
                  style: TextStyle(fontSize: 12, height: 1.5),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}
