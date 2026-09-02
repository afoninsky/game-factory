import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/one_flip_ahead_game.dart';
import '../game/one_flip_ahead_puzzles.dart';
import '../game/one_flip_ahead_rules.dart';
import '../game/one_flip_ahead_session.dart';
import 'kitchen_food.dart';
import 'one_flip_ahead_theme.dart';

final class OneFlipAheadScreen extends StatefulWidget {
  const OneFlipAheadScreen({
    super.key,
    this.session,
    this.playbackInterval = const Duration(milliseconds: 620),
  });

  final OneFlipAheadSession? session;
  final Duration playbackInterval;

  @override
  State<OneFlipAheadScreen> createState() => _OneFlipAheadScreenState();
}

final class _OneFlipAheadScreenState extends State<OneFlipAheadScreen>
    with WidgetsBindingObserver {
  late final OneFlipAheadSession _session;
  late final OneFlipAheadGame _game;
  late final bool _ownsSession;
  Timer? _playbackTimer;
  int? _selectedBell;
  String? _interactionHint;

  @override
  void initState() {
    super.initState();
    _ownsSession = widget.session == null;
    _session = widget.session ?? OneFlipAheadSession();
    _game = OneFlipAheadGame(session: _session);
    _session.addListener(_rebuild);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _playbackTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _session.removeListener(_rebuild);
    if (_ownsSession) _session.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (!mounted) return;
    if (_selectedBell != null &&
        _selectedBell! > _session.level.puzzle.horizon) {
      _selectedBell = null;
    }
    if (_session.canEdit) {
      _game.showPlanningBeat(_selectedBell);
    }
    setState(() {});
  }

  void _selectBell(int bell) {
    if (!_session.canEdit) return;
    setState(() {
      _selectedBell = bell;
      _interactionHint = 'Now tap a round TURN table in the kitchen.';
      _game.showPlanningBeat(bell);
    });
  }

  void _tapTurntable(String switchId) {
    if (!_session.canEdit) return;
    final bell = _selectedBell;
    if (bell == null) {
      setState(() {
        _interactionHint = 'Choose a bell first, then tap this turntable.';
      });
      return;
    }
    _session.toggleCommand(switchId, bell);
    _game.showPlanningBeat(bell);
    setState(() {
      _interactionHint = _session.hasCommand(switchId, bell)
          ? 'TURN $switchId is set before meals move on bell $bell.'
          : 'TURN $switchId was removed from bell $bell.';
    });
  }

  void _run() {
    _playbackTimer?.cancel();
    _game.showPlanningBeat(null);
    _session.runPlan();
    _startPlaybackTimer();
  }

  void _resume() {
    if (_session.resumePlayback()) _startPlaybackTimer();
  }

  void _startPlaybackTimer() {
    if (widget.playbackInterval == Duration.zero) {
      while (_session.advancePlayback()) {}
      return;
    }
    _playbackTimer = Timer.periodic(widget.playbackInterval, (timer) {
      if (!_session.advancePlayback()) timer.cancel();
    });
  }

  void _clearPlan() {
    _session.clearPlan();
    _game.showPlanningBeat(_selectedBell);
  }

  void _editPlan() {
    _session.editPlan();
    _game.showPlanningBeat(_selectedBell);
  }

  void _nextKitchen() {
    _selectedBell = null;
    _interactionHint = null;
    _session.nextNetwork();
    _game.showPlanningBeat(null);
  }

  void _chooseDifficulty(PulseDifficulty difficulty) {
    _selectedBell = null;
    _interactionHint = null;
    _session.chooseDifficulty(difficulty);
    _game.showPlanningBeat(null);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _playbackTimer?.cancel();
      _session.pausePlayback();
    }
  }

  @override
  Widget build(BuildContext context) {
    final level = _session.level;
    final menu = KitchenMenu.forLevel(level);
    return Scaffold(
      body: Semantics(
        container: true,
        label: 'One Flip Ahead game ready',
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final contentWidth = constraints.maxWidth
                  .clamp(0, 720)
                  .toDouble();
              final boardHeight = (contentWidth * .78).clamp(265.0, 440.0);
              return ListView(
                key: const Key('prototype-scroll'),
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
                children: <Widget>[
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _Header(
                            session: _session,
                            onDifficulty: _chooseDifficulty,
                          ),
                          const SizedBox(height: 10),
                          _OrderRail(level: level, menu: menu),
                          const SizedBox(height: 10),
                          _KitchenHint(
                            session: _session,
                            selectedBell: _selectedBell,
                            interactionHint: _interactionHint,
                          ),
                          const SizedBox(height: 10),
                          _Board(
                            session: _session,
                            game: _game,
                            height: boardHeight,
                            selectedBell: _selectedBell,
                            onTurntable: _tapTurntable,
                          ),
                          const SizedBox(height: 9),
                          _ExecutionStrip(
                            session: _session,
                            selectedBell: _selectedBell,
                          ),
                          const SizedBox(height: 11),
                          _BellSchedule(
                            session: _session,
                            selectedBell: _selectedBell,
                            onBell: _selectBell,
                          ),
                          const SizedBox(height: 13),
                          if (_session.isPlaybackPaused)
                            _PausedPlayback(onResume: _resume)
                          else if (_session.result != null &&
                              !_session.isPlaying)
                            _ResultPanel(
                              session: _session,
                              menu: menu,
                              onEdit: _editPlan,
                              onClear: _clearPlan,
                              onNext: _nextKitchen,
                            )
                          else
                            _PlanningActions(
                              session: _session,
                              onClear: _clearPlan,
                              onRun: _run,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

final class _Header extends StatelessWidget {
  const _Header({required this.session, required this.onDifficulty});

  final OneFlipAheadSession session;
  final ValueChanged<PulseDifficulty> onDifficulty;

  @override
  Widget build(BuildContext context) {
    final title = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'ONE FLIP AHEAD',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 2),
        Text(
          _kitchenComplexity(session.level),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
    final difficultyMenu = PopupMenuButton<PulseDifficulty>(
      key: const Key('difficulty-menu'),
      tooltip: 'Choose kitchen complexity',
      enabled: !session.isPlaying && !session.isPlaybackPaused,
      initialValue: session.level.difficulty,
      onSelected: onDifficulty,
      itemBuilder: (context) => PulseDifficulty.values
          .map(
            (difficulty) => PopupMenuItem<PulseDifficulty>(
              key: Key('difficulty-${difficulty.name}'),
              value: difficulty,
              child: Text(_difficultyLabel(difficulty)),
            ),
          )
          .toList(),
      child: Chip(
        avatar: const Icon(Icons.restaurant_menu_rounded, size: 18),
        label: Text(_difficultyLabel(session.level.difficulty).toUpperCase()),
        backgroundColor: KitchenColors.mustard,
        side: const BorderSide(color: KitchenColors.woodDark, width: 2),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 360) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              title,
              const SizedBox(height: 4),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: difficultyMenu,
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(child: title),
            difficultyMenu,
          ],
        );
      },
    );
  }
}

final class _OrderRail extends StatelessWidget {
  const _OrderRail({required this.level, required this.menu});

  final OneFlipAheadLevel level;
  final KitchenMenu menu;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: KitchenColors.mint,
        border: Border(
          top: BorderSide(color: KitchenColors.mintDark, width: 4),
          bottom: BorderSide(color: KitchenColors.mintDark, width: 4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              for (final pulse in level.puzzle.pulses)
                SizedBox(
                  width: 138,
                  child: _OrderItem(
                    dish: menu.dishFor(pulse.id),
                    tableNumber: _tableNumber(level, pulse.targetExitId),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _OrderItem extends StatelessWidget {
  const _OrderItem({required this.dish, required this.tableNumber});

  final KitchenDish dish;
  final int tableNumber;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${dish.label} goes to table $tableNumber',
      child: Row(
        children: <Widget>[
          KitchenFoodSprite(dish: dish, size: 52),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  dish.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                Text(
                  '→ Table $tableNumber',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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

final class _KitchenHint extends StatelessWidget {
  const _KitchenHint({
    required this.session,
    required this.selectedBell,
    required this.interactionHint,
  });

  final OneFlipAheadSession session;
  final int? selectedBell;
  final String? interactionHint;

  @override
  Widget build(BuildContext context) {
    final tutorial = session.level.difficulty == PulseDifficulty.tutorial;
    final text =
        interactionHint ??
        (tutorial
            ? 'Tap Bell 3 below. Then tap the round TURN table when the second meal reaches it.'
            : 'Choose a bell, then tap each round TURN table that should rotate before meals move.');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: KitchenColors.paper,
        border: Border.all(color: KitchenColors.wood, width: 2),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: Color(0x269C5A3D), offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: <Widget>[
          const CircleAvatar(
            backgroundColor: KitchenColors.mustard,
            foregroundColor: KitchenColors.ink,
            child: Icon(Icons.soup_kitchen_rounded),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              key: const Key('kitchen-hint'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

final class _Board extends StatelessWidget {
  const _Board({
    required this.session,
    required this.game,
    required this.height,
    required this.selectedBell,
    required this.onTurntable,
  });

  final OneFlipAheadSession session;
  final OneFlipAheadGame game;
  final double height;
  final int? selectedBell;
  final ValueChanged<String> onTurntable;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: KitchenColors.tile,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: KitchenColors.woodDark, width: 4),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x376A4034),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: Semantics(
                  label: _boardSemantics(session),
                  image: true,
                  child: ExcludeSemantics(
                    child: GameWidget<OneFlipAheadGame>(
                      key: const Key('one-flip-ahead-board'),
                      game: game,
                    ),
                  ),
                ),
              ),
              for (final turntable in session.level.puzzle.switches)
                _TurntableTarget(
                  key: Key('turntable-${turntable.id}'),
                  id: turntable.id,
                  selectedBell: selectedBell,
                  hasTurn:
                      selectedBell != null &&
                      session.hasCommand(turntable.id, selectedBell!),
                  left:
                      28 +
                      turntablePosition(session.level, turntable.id).x *
                          (constraints.maxWidth - 56) -
                      38,
                  top:
                      34 +
                      turntablePosition(session.level, turntable.id).y *
                          (constraints.maxHeight - 68) -
                      38,
                  onTap: () => onTurntable(turntable.id),
                ),
            ],
          );
        },
      ),
    );
  }
}

final class _TurntableTarget extends StatelessWidget {
  const _TurntableTarget({
    required this.id,
    required this.selectedBell,
    required this.hasTurn,
    required this.left,
    required this.top,
    required this.onTap,
    super.key,
  });

  final String id;
  final int? selectedBell;
  final bool hasTurn;
  final double left;
  final double top;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top,
      width: 76,
      height: 76,
      child: Semantics(
        button: true,
        selected: hasTurn,
        label: selectedBell == null
            ? 'Turntable $id. Choose a bell first.'
            : 'Turntable $id at bell $selectedBell${hasTurn ? ', turn scheduled' : ', no turn scheduled'}',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            splashColor: KitchenColors.mustard.withAlpha(110),
          ),
        ),
      ),
    );
  }
}

final class _ExecutionStrip extends StatelessWidget {
  const _ExecutionStrip({required this.session, required this.selectedBell});

  final OneFlipAheadSession session;
  final int? selectedBell;

  @override
  Widget build(BuildContext context) {
    final snapshot = session.visibleSnapshot;
    final failure = snapshot?.failure;
    final text = snapshot != null
        ? 'BELL ${snapshot.beat}  ·  ${snapshot.flippedSwitchIds.isEmpty ? 'NO TURN' : 'TURN ${snapshot.flippedSwitchIds.join(' + ')}'}  →  MEALS MOVE'
        : selectedBell == null
        ? 'PLAN  ·  choose a bell, then touch a turntable'
        : 'PREVIEW BELL $selectedBell  ·  touch a turntable to add TURN';
    return AnimatedContainer(
      key: const Key('execution-strip'),
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: failure == null
            ? KitchenColors.mintDark
            : KitchenColors.tomatoDark,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            failure == null
                ? Icons.notifications_active_rounded
                : oneFlipAheadFailureIcon(failure.kind),
            color: Colors.white,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _BellSchedule extends StatelessWidget {
  const _BellSchedule({
    required this.session,
    required this.selectedBell,
    required this.onBell,
  });

  final OneFlipAheadSession session;
  final int? selectedBell;
  final ValueChanged<int> onBell;

  @override
  Widget build(BuildContext context) {
    final puzzle = session.level.puzzle;
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 12),
      decoration: BoxDecoration(
        color: KitchenColors.paper,
        border: Border.all(color: KitchenColors.wood, width: 2),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Icon(
                Icons.notifications_rounded,
                color: KitchenColors.tomatoDark,
                size: 19,
              ),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'BELL SCHEDULE',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              '${session.commandsRemaining}/${puzzle.commandBudget} TURNS LEFT',
              key: const Key('command-budget'),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (var bell = 1; bell <= puzzle.horizon; bell += 1)
                  Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: _BellButton(
                      bell: bell,
                      selected: selectedBell == bell,
                      subtitle: _bellSubtitle(session.level, bell),
                      turns: puzzle.switches
                          .where((node) => session.hasCommand(node.id, bell))
                          .map((node) => node.id)
                          .toList(growable: false),
                      onTap: session.canEdit ? () => onBell(bell) : null,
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

final class _BellButton extends StatelessWidget {
  const _BellButton({
    required this.bell,
    required this.selected,
    required this.subtitle,
    required this.turns,
    required this.onTap,
  });

  final int bell;
  final bool selected;
  final String subtitle;
  final List<String> turns;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label:
          'Bell $bell, $subtitle${turns.isEmpty ? '' : ', turn ${turns.join(' and ')} scheduled'}',
      child: InkWell(
        key: Key('bell-$bell'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 78,
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? KitchenColors.tomato : KitchenColors.cream,
            border: Border.all(
              color: selected
                  ? KitchenColors.tomatoDark
                  : KitchenColors.mustard,
              width: 3,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: const <BoxShadow>[
              BoxShadow(color: Color(0x339B673B), offset: Offset(0, 3)),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                '$bell',
                style: TextStyle(
                  color: selected ? Colors.white : KitchenColors.ink,
                  fontSize: 20,
                  height: 1,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? Colors.white : KitchenColors.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (turns.isNotEmpty)
                Text(
                  '↻ ${turns.join('+')}',
                  style: TextStyle(
                    color: selected
                        ? KitchenColors.mustard
                        : KitchenColors.tomatoDark,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _PlanningActions extends StatelessWidget {
  const _PlanningActions({
    required this.session,
    required this.onClear,
    required this.onRun,
  });

  final OneFlipAheadSession session;
  final VoidCallback onClear;
  final VoidCallback onRun;

  @override
  Widget build(BuildContext context) {
    final clear = OutlinedButton.icon(
      key: const Key('clear-plan'),
      onPressed: session.isPlaying ? null : onClear,
      icon: const Icon(Icons.undo_rounded),
      label: const Text('CLEAR TURNS'),
    );
    final serve = FilledButton.icon(
      key: const Key('run-plan'),
      onPressed: session.isPlaying ? null : onRun,
      icon: const Icon(Icons.play_arrow_rounded),
      label: Text(session.isPlaying ? 'SERVING' : 'SERVE ORDERS'),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 340) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[serve, const SizedBox(height: 8), clear],
          );
        }
        return Row(
          children: <Widget>[
            Expanded(child: clear),
            const SizedBox(width: 9),
            Expanded(flex: 2, child: serve),
          ],
        );
      },
    );
  }
}

final class _PausedPlayback extends StatelessWidget {
  const _PausedPlayback({required this.onResume});

  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('playback-paused'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: KitchenColors.paper,
        border: Border.all(color: KitchenColors.mustard, width: 3),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: <Widget>[
          const Expanded(
            child: Text(
              'SERVICE PAUSED · continue from the same bell',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.icon(
            key: const Key('resume-playback'),
            onPressed: onResume,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Text('RESUME'),
          ),
        ],
      ),
    );
  }
}

final class _ResultPanel extends StatelessWidget {
  const _ResultPanel({
    required this.session,
    required this.menu,
    required this.onEdit,
    required this.onClear,
    required this.onNext,
  });

  final OneFlipAheadSession session;
  final KitchenMenu menu;
  final VoidCallback onEdit;
  final VoidCallback onClear;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final result = session.result!;
    final success = result.succeeded;
    final perfect = result.optimalProgram == true;
    final title = success
        ? (perfect ? 'PERFECT SERVICE' : 'ORDERS SERVED')
        : _failureTitle(result.failure!);
    return Container(
      key: const Key('result-panel'),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: success
            ? KitchenColors.mint.withAlpha(45)
            : KitchenColors.tomato.withAlpha(35),
        border: Border.all(
          color: success ? KitchenColors.mintDark : KitchenColors.tomatoDark,
          width: 3,
        ),
        borderRadius: BorderRadius.circular(19),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                success
                    ? Icons.room_service_rounded
                    : oneFlipAheadFailureIcon(result.failure!.kind),
                color: success
                    ? KitchenColors.mintDark
                    : KitchenColors.tomatoDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                'BELL ${result.resultBeat}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            success
                ? '${result.commandsUsed} TURN${result.commandsUsed == 1 ? '' : 'S'} used${perfect ? ' · solver-proven minimum' : ' · try the same kitchen with fewer'}.'
                : _failureDetail(session.level, menu, result.failure!),
            key: const Key('result-detail'),
          ),
          if (session.visibleSnapshot case final snapshot?) ...<Widget>[
            const SizedBox(height: 5),
            Text(
              _turntableStateDetail(snapshot),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          if (result.snapshots.length > 1) ...<Widget>[
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                const Icon(Icons.manage_search_rounded, size: 20),
                const SizedBox(width: 7),
                const Text(
                  'REVIEW EACH BELL',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                Text('${session.visibleBeat}/${result.snapshots.length}'),
              ],
            ),
            Slider(
              key: const Key('beat-scrubber'),
              value: session.visibleBeat.toDouble(),
              min: 1,
              max: result.snapshots.length.toDouble(),
              divisions: result.snapshots.length - 1,
              label: 'Bell ${session.visibleBeat}',
              onChanged: (value) => session.scrubTo(value.round()),
            ),
          ],
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              OutlinedButton.icon(
                key: const Key('edit-plan'),
                onPressed: onEdit,
                icon: const Icon(Icons.replay_rounded),
                label: Text(
                  success && !perfect ? 'TRY FOR PERFECT' : 'REPLAY KITCHEN',
                ),
              ),
              OutlinedButton.icon(
                key: const Key('clear-result-plan'),
                onPressed: onClear,
                icon: const Icon(Icons.delete_sweep_outlined),
                label: const Text('CLEAR TURNS'),
              ),
              FilledButton.icon(
                key: const Key('new-network'),
                onPressed: onNext,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(
                  session.level.difficulty == PulseDifficulty.tutorial
                      ? 'STARTER KITCHEN'
                      : 'NEW KITCHEN',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _difficultyLabel(PulseDifficulty difficulty) => switch (difficulty) {
  PulseDifficulty.tutorial => 'Tutorial',
  PulseDifficulty.easy => 'Starter',
  PulseDifficulty.normal => 'Rush',
  PulseDifficulty.hard => 'Chef',
};

String _kitchenComplexity(OneFlipAheadLevel level) {
  final dishes = level.puzzle.pulses.length;
  final tables = level.puzzle.switches.length;
  return '${_difficultyLabel(level.difficulty)} kitchen · $dishes meals · $tables turntable${tables == 1 ? '' : 's'}${level.usedFallback ? ' · safe menu' : ''}';
}

NodePoint turntablePosition(OneFlipAheadLevel level, String id) =>
    level.nodePositions[id]!;

int _tableNumber(OneFlipAheadLevel level, String exitId) {
  final exits = level.puzzle.nodes.values.whereType<ExitNode>().toList();
  return exits.indexWhere((exit) => exit.id == exitId) + 1;
}

String _bellSubtitle(OneFlipAheadLevel level, int bell) {
  if (level.difficulty == PulseDifficulty.tutorial) {
    return switch (bell) {
      1 => 'meal enters',
      2 => 'first passes',
      3 => 'second passes',
      _ => 'meals move',
    };
  }
  final entering = level.puzzle.pulses
      .where((pulse) => pulse.launchBeat == bell)
      .length;
  return entering == 0
      ? 'meals move'
      : entering == 1
      ? '1 enters'
      : '$entering enter';
}

String _boardSemantics(OneFlipAheadSession session) {
  final menu = KitchenMenu.forLevel(session.level);
  final snapshot = session.visibleSnapshot;
  if (snapshot == null) {
    final orders = session.level.puzzle.pulses
        .map(
          (pulse) =>
              '${menu.dishFor(pulse.id).label} to table ${_tableNumber(session.level, pulse.targetExitId)}',
        )
        .join(', ');
    return '${_difficultyLabel(session.level.difficulty)} kitchen. $orders.';
  }
  final meals = snapshot.pulsePositions.entries
      .map(
        (entry) =>
            '${menu.dishFor(entry.key).label} at ${session.level.nodeLabels[entry.value] ?? entry.value}',
      )
      .join(', ');
  return 'Bell ${snapshot.beat}. ${snapshot.flippedSwitchIds.isEmpty ? 'No turntables rotated' : 'Turned ${snapshot.flippedSwitchIds.join(' and ')}'}, then meals moved. $meals';
}

String _failureTitle(PulseFailure failure) => switch (failure.kind) {
  PulseFailureKind.collision => 'MEALS COLLIDED',
  PulseFailureKind.wrongExit => 'WRONG TABLE',
  PulseFailureKind.deadline => 'SERVICE INCOMPLETE',
};

IconData oneFlipAheadFailureIcon(PulseFailureKind kind) => switch (kind) {
  PulseFailureKind.collision => Icons.breakfast_dining_outlined,
  PulseFailureKind.wrongExit => Icons.table_restaurant_outlined,
  PulseFailureKind.deadline => Icons.timer_off_outlined,
};

String _failureDetail(
  OneFlipAheadLevel level,
  KitchenMenu menu,
  PulseFailure failure,
) {
  final meals = failure.pulseIds
      .map((id) => menu.dishFor(id).label)
      .join(' + ');
  return switch (failure.kind) {
    PulseFailureKind.collision =>
      '$meals reached the same serving spot together on bell ${failure.beat}. Move one TURN.',
    PulseFailureKind.wrongExit =>
      '$meals reached Table ${_tableNumber(level, failure.nodeId!)}; it belongs at Table ${_tableNumber(level, failure.expectedExitId!)}. Review the last turntable.',
    PulseFailureKind.deadline =>
      '$meals did not reach a dining table before service ended.',
  };
}

String _turntableStateDetail(BeatSnapshot snapshot) {
  final states = snapshot.switchStates.entries.toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  return states
      .map(
        (entry) =>
            'Turntable ${entry.key}: lane ${entry.value == SwitchState.left ? '1' : '2'}',
      )
      .join('  ·  ');
}
