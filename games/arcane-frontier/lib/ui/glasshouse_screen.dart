import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../campaign/campaign_content.dart';
import '../campaign/campaign_model.dart';
import '../campaign/campaign_session.dart';
import '../campaign/glasshouse_game.dart';
import '../game/laboratory.dart' show Cell, Direction;
import '../input/semantic_input.dart';
import '../platform/presentation.dart';
import 'atlas_theme.dart';

/// Shared RPG-scale presentation for every campaign location. Every paid
/// control uses the same campaign preview/commit boundary.
class CampaignLocationScreen extends StatefulWidget {
  const CampaignLocationScreen({
    super.key,
    required this.session,
    required this.preferences,
    required this.platform,
    required this.onSettings,
  });
  final CampaignSession session;
  final AtlasPreferences preferences;
  final PresentationPlatform platform;
  final Future<void> Function() onSettings;
  @override
  State<CampaignLocationScreen> createState() => _CampaignLocationScreenState();
}

class _CampaignLocationScreenState extends State<CampaignLocationScreen> {
  late final CampaignLocationGame game;
  final FocusNode focus = FocusNode(debugLabel: 'campaign-location-input');
  final PadMapper pad = PadMapper();
  Timer? padTimer;
  CampaignCommand? staged;
  CampaignPreview? preview;
  String? selectedSpell;
  Cell? inspected;
  bool modal = false, inspectMode = false;
  double gestureZoom = 1;
  int pointerCount = 0;
  bool gestureConsumed = false;
  Offset? pointerStart;
  CampaignState get state => widget.session.state!;
  CampaignPack get pack => widget.session.pack!;
  bool get locked =>
      game.diagnosticEnvironment ||
      modal ||
      widget.session.busy ||
      widget.session.suspended;

  @override
  void initState() {
    super.initState();
    game = CampaignLocationGame(widget.session)..onReady = refresh;
    widget.session.addListener(changed);
    padTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      for (final action in pad.sample(widget.platform.readPad())) {
        if (locked) continue;
        switch (action) {
          case AtlasAction.north:
            step(Direction.north);
          case AtlasAction.south:
            step(Direction.south);
          case AtlasAction.east:
            step(Direction.east);
          case AtlasAction.west:
            step(Direction.west);
          case AtlasAction.confirm || AtlasAction.cast:
            unawaited(commit());
          case AtlasAction.cancel:
            cancel();
          case AtlasAction.wait:
            stage('wait');
          case AtlasAction.journal:
            unawaited(journal());
          default:
            break;
        }
      }
    });
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  void changed() {
    if (widget.session.suspended) {
      staged = null;
      preview = null;
      selectedSpell = null;
    }
    refresh();
  }

  @override
  void dispose() {
    padTimer?.cancel();
    widget.session.removeListener(changed);
    game.onReady = null;
    game.release();
    focus.dispose();
    super.dispose();
  }

  void cancel() {
    setState(() {
      staged = null;
      preview = null;
      selectedSpell = null;
      inspected = null;
      inspectMode = false;
    });
  }

  void stage(String kind, {Cell? target, String? detail}) {
    if (locked) return;
    final command = widget.session.command(
      kind,
      target: target,
      detail: detail,
    );
    setState(() {
      staged = command;
      preview = widget.session.preview(command);
      inspected = null;
    });
  }

  void select(Cell cell) {
    if (locked || state.defeated) return;
    final visible = CampaignRules.visibleCells(state, pack);
    if (!visible.contains(cell)) return;
    if (inspectMode) {
      inspect(cell);
      return;
    }
    if (selectedSpell != null) {
      stage('cast', target: cell, detail: selectedSpell);
      return;
    }
    final actor = livingActor(cell);
    final points = pack.locations[state.site]!.points.values.where(
      (p) => p.cell == cell && CampaignLocationGame.pointPresent(state, p),
    );
    if (actor != null || points.isNotEmpty) {
      inspect(cell);
      return;
    }
    game.view.follow();
    stage('move', target: cell);
  }

  void inspect(Cell cell) {
    if (locked || !CampaignRules.visibleCells(state, pack).contains(cell)) {
      return;
    }
    setState(() {
      inspected = cell;
      staged = null;
      preview = null;
      selectedSpell = null;
      inspectMode = false;
    });
  }

  void step(Direction d) {
    if (locked) return;
    game.view.follow();
    stage('move', target: state.player.toward(d));
  }

  Future<void> commit() async {
    final command = staged;
    if (locked || command == null || preview?.valid != true) return;
    final leaving = command.kind == 'menu';
    if (await widget.session.commit(command)) {
      if (!mounted) return;
      cancel();
      if (leaving) Navigator.of(context).pop();
    }
  }

  KeyEventResult key(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent || locked) return KeyEventResult.ignored;
    final d = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.keyW => Direction.north,
      LogicalKeyboardKey.arrowDown ||
      LogicalKeyboardKey.keyS => Direction.south,
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.keyA => Direction.west,
      LogicalKeyboardKey.arrowRight ||
      LogicalKeyboardKey.keyD => Direction.east,
      _ => null,
    };
    if (d != null) {
      step(d);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      unawaited(commit());
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      cancel();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyC) {
      stage('channel');
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    game
      ..preview = preview
      ..command = staged
      ..inspected = inspected
      ..reducedMotion = widget.preferences.reducedMotion;
    // Owner-requested environment isolation; normal production UI is unchanged.
    if (game.diagnosticEnvironment) {
      return Scaffold(
        body: Semantics(
          label:
              game.assetError ??
              (game.assetsReady
                  ? 'Glasshouse environment diagnostic ready'
                  : 'Loading Glasshouse environment'),
          child: GameWidget(game: game),
        ),
      );
    }
    final scaled = MediaQuery.textScalerOf(context).scale(16) > 22;
    final short = MediaQuery.sizeOf(context).height < 550;
    return Focus(
      focusNode: focus,
      autofocus: true,
      onKeyEvent: key,
      child: Scaffold(
        body: Stack(
          key: const ValueKey('campaign-location-scene'),
          children: [
            Positioned.fill(child: world()),
            SafeArea(
              child: Stack(
                children: [
                  Positioned(top: 10, left: 12, right: 12, child: header()),
                  Positioned(
                    top: scaled ? 116 : 98,
                    left: 16,
                    child: IgnorePointer(
                      child: Text(
                        state.site.label.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.6,
                          color: const Color(0xffefead2),
                          shadows: const [
                            Shadow(blurRadius: 4, color: Colors.black),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: scaled ? 146 : 124,
                    right: 12,
                    child: surface(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          icon('Recenter on researcher', Icons.my_location, () {
                            cameraInput();
                            game.view.follow();
                            refresh();
                          }),
                          icon('Zoom in', Icons.add, () {
                            cameraInput();
                            game.view.zoomAt(
                              game.view.zoom + .15,
                              game.view.anchor,
                            );
                            refresh();
                          }),
                          icon('Zoom out', Icons.remove, () {
                            cameraInput();
                            game.view.zoomAt(
                              game.view.zoom - .15,
                              game.view.anchor,
                            );
                            refresh();
                          }),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: short ? 90 : 12,
                    right: short ? 90 : 12,
                    bottom: 8,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight:
                            MediaQuery.sizeOf(context).height *
                            ((scaled || short) ? .52 : .43),
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.session.error case final error?)
                              notice(error, critical: true),
                            if (state.defeated) ...[
                              notice(
                                'The expedition has overwhelmed you. Recover at the refuge.',
                                critical: true,
                              ),
                              FilledButton(
                                onPressed: () => stage('recover'),
                                child: const Text('Review recovery'),
                              ),
                            ],
                            if (preview != null)
                              previewPanel()
                            else if (inspected != null)
                              inspectionPanel()
                            else if (!short)
                              eventStrip(),
                            const SizedBox(height: 8),
                            state.site == CampaignSiteId.refuge
                                ? refugeRail(compact: short)
                                : spellRail(compact: short),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (!game.assetsReady)
              Positioned.fill(
                child: ColoredBox(
                  key: const ValueKey('campaign-location-art-loading'),
                  color: instrumentBase,
                  child: Center(
                    child: game.assetError == null
                        ? const CircularProgressIndicator(
                            semanticsLabel: 'Loading field artwork',
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(game.assetError!),
                              ),
                              FilledButton(
                                onPressed: game.loadArt,
                                child: const Text('Retry artwork'),
                              ),
                              TextButton(
                                onPressed: journal,
                                child: const Text('Open journal'),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void cameraInput() {
    staged = null;
    preview = null;
    inspected = null;
  }

  Widget world() => Listener(
    onPointerDown: (e) {
      pointerCount++;
      if (pointerCount > 1) {
        gestureConsumed = true;
        cameraInput();
      } else {
        pointerStart = e.localPosition;
        gestureConsumed = false;
      }
    },
    onPointerUp: (_) {
      pointerCount = (pointerCount - 1).clamp(0, 10);
    },
    onPointerCancel: (_) {
      pointerCount = 0;
      gestureConsumed = true;
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTapUp: (d) {
        if (!gestureConsumed) select(game.hitCell(d.localPosition));
      },
      onLongPressStart: (d) {
        gestureConsumed = true;
        inspect(game.hitCell(d.localPosition));
      },
      onScaleStart: (_) {
        gestureZoom = game.view.zoom;
      },
      onScaleUpdate: (d) {
        if (locked) return;
        if (d.pointerCount > 1) {
          gestureConsumed = true;
          cameraInput();
          game.view.zoomAt(gestureZoom * d.scale, d.localFocalPoint);
          refresh();
        } else if (gestureConsumed ||
            (pointerStart != null &&
                (d.localFocalPoint - pointerStart!).distance > 8)) {
          gestureConsumed = true;
          cameraInput();
          game.view.pan(d.focalPointDelta);
          refresh();
        }
      },
      child: GameWidget<CampaignLocationGame>(game: game),
    ),
  );

  Widget surface({required Widget child}) => Material(
    color: const Color(0xf21c3a30),
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: instrumentLine),
      borderRadius: BorderRadius.circular(3),
    ),
    child: child,
  );
  Widget icon(String label, IconData glyph, VoidCallback action) => IconButton(
    tooltip: label,
    onPressed: locked ? null : action,
    icon: Icon(glyph, size: 21),
    style: IconButton.styleFrom(
      minimumSize: const Size(48, 48),
      padding: EdgeInsets.zero,
    ),
  );
  Widget header() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: surface(
          child: InkWell(
            onTap: () => unawaited(character()),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: instrumentBrass, width: 2),
                    ),
                    padding: const EdgeInsets.all(2),
                    child: ClipOval(
                      child: ColoredBox(
                        color: const Color(0xff536b54),
                        child: OverflowBox(
                          alignment: Alignment.topCenter,
                          maxHeight: 140,
                          maxWidth: 60,
                          child: Image.asset(
                            'assets/images/researcher_south.png',
                            width: 60,
                            height: 140,
                            fit: BoxFit.fitWidth,
                            alignment: Alignment.topCenter,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        meter(
                          'Health',
                          state.hp,
                          state.maxHp,
                          const Color(0xffcc8f77),
                        ),
                        const SizedBox(height: 7),
                        meter(
                          'Focus',
                          state.focus,
                          state.maxFocus,
                          const Color(0xff85beb4),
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
      const SizedBox(width: 8),
      surface(
        child: icon(
          'Field journal',
          Icons.menu_book_outlined,
          () => unawaited(journal()),
        ),
      ),
    ],
  );
  Widget meter(String label, int value, int max, Color color) => Column(
    children: [
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.fade,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              '$value / $max',
              maxLines: 1,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
      const SizedBox(height: 3),
      LinearProgressIndicator(
        value: value / max,
        minHeight: 3,
        color: color,
        backgroundColor: const Color(0xff456054),
      ),
    ],
  );
  Widget notice(String text, {bool critical = false}) => surface(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Text(
        text,
        style: TextStyle(
          color: critical ? const Color(0xffffbd91) : instrumentText,
          fontSize: 14,
        ),
      ),
    ),
  );
  Widget eventStrip() {
    final threats = CampaignRules.perceivedIntentions(
      state,
      pack,
    ).where((s) => !s.contains('inspect or guard'));
    if (threats.isNotEmpty) {
      return notice(friendly(threats.first), critical: true);
    }
    if (state.recentEvents.isEmpty) return const SizedBox.shrink();
    return surface(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Text(
          friendly(state.recentEvents.last),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14),
        ),
      ),
    );
  }

  String friendly(String text) {
    final labels = <String, String>{
      for (final location in pack.locations.values)
        for (final point in location.points.values) point.id: point.label,
      'custodian-sentinel': 'Custodian sentinel',
      'mera': 'Mera',
      'warden': 'Ash-bark warden',
    };
    // Already-readable names are identity matches, never recursively rewritten.
    for (final label in labels.values.toList()) {
      labels[label] = label;
    }
    final ids = labels.keys.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    return text.replaceAllMapped(
      RegExp(ids.map(RegExp.escape).join('|')),
      (match) => labels[match[0]]!,
    );
  }

  Widget spellRail({required bool compact}) => surface(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (final id in state.prepared)
                Expanded(child: spellButton(id, compact)),
            ],
          ),
          const Divider(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton.icon(
                onPressed: locked
                    ? null
                    : () {
                        setState(() {
                          inspectMode = !inspectMode;
                          selectedSpell = null;
                          staged = null;
                          preview = null;
                        });
                      },
                icon: const Icon(Icons.search, size: 18),
                label: Text(inspectMode ? 'Choose object' : 'Inspect'),
              ),
              TextButton.icon(
                key: const ValueKey('campaign-channel'),
                onPressed: locked ? null : () => stage('channel'),
                icon: const Icon(Icons.hourglass_bottom, size: 17),
                label: const Text('Channel'),
              ),
              TextButton(
                key: const ValueKey('campaign-wait'),
                onPressed: locked ? null : () => stage('wait'),
                child: const Text('Wait'),
              ),
            ],
          ),
          if (state.player == pack.locations[state.site]!.construction.exit)
            TextButton.icon(
              key: const ValueKey('campaign-return'),
              onPressed: () => stage('return'),
              icon: const Icon(Icons.logout),
              label: const Text('Return to refuge'),
            ),
        ],
      ),
    ),
  );

  Widget refugeRail({required bool compact}) => surface(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!compact)
            const Text(
              'Choose the next expedition. Wounds and Focus carry with you.',
              style: TextStyle(fontSize: 13, color: instrumentMuted),
            ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              FilledButton.icon(
                key: const ValueKey('depart-glasshouse'),
                onPressed: locked
                    ? null
                    : () => stage('depart', detail: 'glasshouse'),
                icon: const Icon(Icons.park_outlined, size: 18),
                label: const Text('Glasshouse'),
              ),
              FilledButton.icon(
                key: const ValueKey('depart-service-court'),
                onPressed: locked
                    ? null
                    : () => stage('depart', detail: 'serviceCourt'),
                icon: const Icon(
                  Icons.precision_manufacturing_outlined,
                  size: 18,
                ),
                label: const Text('Service court'),
              ),
              TextButton.icon(
                onPressed: locked ? null : () => unawaited(preparation()),
                icon: const Icon(Icons.auto_stories_outlined, size: 18),
                label: const Text('Prepare'),
              ),
              TextButton.icon(
                onPressed: locked ? null : () => unawaited(refugeActions()),
                icon: const Icon(Icons.inventory_2_outlined, size: 18),
                label: const Text('Refuge actions'),
              ),
              TextButton.icon(
                onPressed: locked
                    ? null
                    : () {
                        setState(() {
                          inspectMode = !inspectMode;
                          staged = null;
                          preview = null;
                        });
                      },
                icon: const Icon(Icons.search, size: 18),
                label: Text(inspectMode ? 'Choose object' : 'Inspect'),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget spellButton(String id, bool compact) {
    final recipe = campaignRecipes[id]!;
    final color = CampaignLocationGame.effectColor(recipe.effect);
    final selected = selectedSpell == id;
    final glyph = switch (recipe.effect) {
      'heat' || 'gentleHeat' => Icons.local_fire_department_outlined,
      'cold' => Icons.ac_unit,
      'guard' => Icons.shield_outlined,
      _ => Icons.blur_circular,
    };
    final name = recipe.label.split(' · ').first;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Prepare ${recipe.label}, ${recipe.cost} Focus',
      child: InkWell(
        key: ValueKey('spell-$id'),
        onTap: locked
            ? null
            : () {
                setState(() {
                  selectedSpell = selected ? null : id;
                  staged = null;
                  preview = null;
                  inspected = null;
                });
              },
        child: Container(
          constraints: const BoxConstraints(minHeight: 78),
          padding: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            color: selected ? const Color(0xff3b5445) : Colors.transparent,
            border: Border(
              bottom: BorderSide(
                color: selected ? color : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: ExcludeSemantics(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!compact)
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: color.withAlpha(160)),
                    ),
                    child: Icon(glyph, color: color, size: 24),
                  ),
                const SizedBox(height: 3),
                Text(
                  name,
                  style: TextStyle(
                    fontFamily: 'Alegreya',
                    fontSize: 19,
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${recipe.form} · ${recipe.cost}',
                  style: const TextStyle(fontSize: 12, color: instrumentMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget previewPanel() {
    final p = preview!;
    final move = staged!.kind == 'move';
    final cast = staged!.kind == 'cast';
    final summary = move
        ? 'One step toward the destination. The world responds.'
        : friendly(p.detail);
    return KeyedSubtree(
      key: const ValueKey('campaign-preview'),
      child: surface(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                p.valid ? (move ? 'Move one step' : p.title) : 'Cannot act',
                style: const TextStyle(fontFamily: 'Alegreya', fontSize: 21),
              ),
              const SizedBox(height: 4),
              Text(summary, style: const TextStyle(fontSize: 14)),
              if (p.recipients.isNotEmpty)
                Text(
                  'Affects ${friendly(p.recipients.join(', '))}',
                  style: const TextStyle(fontSize: 14, color: instrumentMuted),
                ),
              if (cast && p.valid)
                Text(
                  consequence(),
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xffb6e3d4),
                  ),
                ),
              if (p.losses.isNotEmpty)
                Text(
                  'At risk: ${p.losses.join(', ')}',
                  style: const TextStyle(color: Color(0xffffb18c)),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('campaign-commit'),
                      onPressed: p.valid && !locked ? commit : null,
                      child: Text(
                        cast
                            ? 'Cast · ${p.cost} Focus'
                            : move
                            ? 'Step'
                            : 'Confirm',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(onPressed: cancel, child: const Text('Cancel')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String consequence() {
    // The forecast is obtained by running the authoritative reducer on its copy.
    // It is never persisted or published as the current world.
    final result = CampaignRules.apply(state, staged!, pack);
    final before = state.frozenWater.length,
        after = result.state.frozenWater.length;
    if (after > before) return 'Water will freeze into ice.';
    if (after < before) return 'Ice will melt into water.';
    final visible = CampaignRules.visibleCells(state, pack);
    if (result.state.nurseryHp < state.nurseryHp &&
        visible.contains(
          pack.locations[state.site]!.points['nursery-specimen']!.cell,
        )) {
      return 'The living specimen will be harmed.';
    }
    for (final actor in state.actors.values) {
      final next = result.state.actors[actor.id];
      if (next != null &&
          next.hp < actor.hp &&
          actor.site == state.site &&
          visible.contains(actor.cell) &&
          preview!.cells.contains(actor.cell)) {
        return '${friendly(actor.id)}: ${actor.hp} → ${next.hp} Health.';
      }
    }
    return 'The outlined cells receive the spell before the world responds.';
  }

  CampaignActorState? livingActor(Cell cell) {
    final actor = CampaignRules.actorAt(state, cell);
    return actor?.alive == true ? actor : null;
  }

  String cellName(Cell cell) {
    final actor = livingActor(cell);
    if (cell == state.player) return 'Researcher';
    if (actor != null && actor.alive) return friendly(actor.id);
    final points = pack.locations[state.site]!.points.values.where(
      (p) => p.cell == cell,
    );
    return points.isEmpty ? '${state.site.label} ground' : points.first.label;
  }

  Widget inspectionPanel() {
    final cell = inspected!;
    final actor = livingActor(cell);
    final points = pack.locations[state.site]!.points.values.where(
      (p) => p.cell == cell && CampaignLocationGame.pointPresent(state, p),
    );
    final near = cell.distance(state.player) <= 1;
    final intent = actor == null ? null : state.intentions[actor.id];
    return surface(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    cellName(cell),
                    style: const TextStyle(
                      fontFamily: 'Alegreya',
                      fontSize: 22,
                    ),
                  ),
                ),
                icon('Close inspection', Icons.close, cancel),
              ],
            ),
            if (actor != null)
              Text(
                '${actor.hp} / ${actor.maxHp} Health · ${actor.disposition}',
                style: const TextStyle(fontSize: 14),
              ),
            if (intent != null)
              Text(
                intent.kind == 'wait'
                    ? 'Watching the surroundings.'
                    : friendly(intent.label),
                style: const TextStyle(fontSize: 14, color: instrumentMuted),
              ),
            if (!near)
              const Text(
                'Move within reach to interact.',
                style: TextStyle(fontSize: 14),
              ),
            Wrap(
              spacing: 8,
              children: [
                if (actor != null && near)
                  FilledButton(
                    onPressed: () => stage('talk', detail: actor.id),
                    child: const Text('Speak'),
                  ),
                if (actor != null && near)
                  TextButton(
                    onPressed: () => stage('contact', target: cell),
                    child: const Text('Contact'),
                  ),
                for (final p in points.where(
                  (p) => ![
                    'researcher',
                    'inhabitant',
                    'sentinel',
                  ].contains(p.kind),
                ))
                  if (near && p.id == 'spring-valve')
                    TextButton(
                      onPressed: () => unawaited(valve()),
                      child: const Text('Operate valve'),
                    )
                  else if (near && p.id == 'service-gate')
                    TextButton(
                      onPressed: () => stage(
                        'interact',
                        detail:
                            'service-gate:${state.gateOpen ? 'close' : 'open'}',
                      ),
                      child: Text(state.gateOpen ? 'Close gate' : 'Open gate'),
                    )
                  else if (near &&
                      p.id == 'workbench' &&
                      state.site == CampaignSiteId.refuge)
                    TextButton(
                      onPressed: () => unawaited(preparation()),
                      child: const Text('Prepare spells'),
                    )
                  else if (near)
                    TextButton(
                      onPressed: () => stage('interact', detail: p.id),
                      child: const Text('Examine'),
                    ),
                TextButton(
                  onPressed: () => unawaited(targetMagic(cell)),
                  child: const Text('Magic…'),
                ),
                if (!near)
                  TextButton(
                    onPressed: () {
                      game.view.follow();
                      stage('move', target: cell);
                    },
                    child: const Text('Choose destination'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> targetMagic(Cell cell) async {
    String? selection;
    await sheet(
      (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Magic · ${cellName(cell)}',
            style: const TextStyle(fontFamily: 'Alegreya', fontSize: 24),
          ),
          for (final recipe in state.prepared)
            ListTile(
              title: Text(campaignRecipes[recipe]!.label),
              subtitle: const Text(
                'Preview the affected cells and consequence',
              ),
              onTap: () {
                selection = recipe;
                Navigator.pop(context);
              },
            ),
        ],
      ),
    );
    if (!mounted || selection == null) return;
    selectedSpell = selection;
    stage('cast', target: cell, detail: selection);
  }

  Future<void> sheet(Widget Function(BuildContext) builder) async {
    cancel();
    setState(() => modal = true);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .8,
          ),
          child: builder(context),
        ),
      ),
    );
    if (mounted) {
      setState(() => modal = false);
      focus.requestFocus();
    }
  }

  Future<void> valve() async {
    String? selection;
    String? settlement;
    await sheet(
      (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Spring valve',
            style: TextStyle(fontFamily: 'Alegreya', fontSize: 26),
          ),
          const Text(
            'Two conserved units. Review an allocation before applying it.',
          ),
          if (!state.completedQuests.contains('spring'))
            Wrap(
              children: [
                for (final outcome in [
                  'preserve',
                  'restore',
                  if (state.manifest.history != HistoryFamily.brokenSharing)
                    'share',
                ])
                  TextButton(
                    onPressed: () {
                      settlement = outcome;
                      Navigator.pop(context);
                    },
                    child: Text('Declare $outcome'),
                  ),
              ],
            ),

          for (final mode in [
            ('leftOnly', 'Nursery · 2 / Hearth · 0'),
            ('split', 'Nursery · 1 / Hearth · 1'),
            ('rightOnly', 'Nursery · 0 / Hearth · 2'),
          ])
            if (mode.$1 != 'split' ||
                state.manifest.history != HistoryFamily.brokenSharing)
              ListTile(
                title: Text(mode.$2),
                trailing: mode.$1 == state.waterAllocation
                    ? const Icon(Icons.check)
                    : null,
                onTap: () {
                  selection = mode.$1;
                  Navigator.pop(context);
                },
              ),
        ],
      ),
    );
    if (selection != null) stage('interact', detail: 'spring-valve:$selection');
    if (settlement != null) stage('settle', detail: 'spring:$settlement');
  }

  Future<void> preparation() async {
    String? recipe;
    final known = campaignRecipes.keys.where(
      (id) => state.knowledge.contains('recipe:$id'),
    );
    await sheet(
      (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Preparation bench',
            style: TextStyle(fontFamily: 'Alegreya', fontSize: 26),
          ),
          const Text(
            'Exactly three recipes remain prepared. A change costs no cycle and is saved.',
          ),
          for (final id in known)
            CheckboxListTile(
              value: state.prepared.contains(id),
              title: Text(campaignRecipes[id]!.label),
              subtitle: Text('${campaignRecipes[id]!.cost} Focus'),
              onChanged: (_) {
                recipe = id;
                Navigator.pop(context);
              },
            ),
        ],
      ),
    );
    if (recipe != null) stage('prepare', detail: recipe);
  }

  Future<void> refugeActions() async {
    (String, String?)? choice;
    await sheet(
      (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Refuge actions',
            style: TextStyle(fontFamily: 'Alegreya', fontSize: 26),
          ),
          if (state.cargo == 'fragile-paper' ||
              state.fragilePaperStatus == 'secured')
            ListTile(
              leading: const Icon(Icons.inventory_2_outlined),
              title: Text(
                state.fragilePaperStatus == 'secured'
                    ? 'Retrieve secured paper'
                    : 'Secure fragile paper',
              ),
              onTap: () {
                choice = ('interact', 'archive');
                Navigator.pop(context);
              },
            ),
          if (!state.completedQuests.contains('atlas')) ...[
            const Eyebrow('Settle the field atlas'),
            for (final outcome in const [
              ('private', 'Keep the atlas private'),
              ('practical', 'Publish practical guidance'),
              ('custodians', 'Entrust the Custodians'),
              ('rootbound', 'Entrust the Rootbound'),
              ('hearth', 'Entrust the Hearth'),
            ])
              ListTile(
                title: Text(outcome.$2),
                onTap: () {
                  choice = ('settle', 'atlas:${outcome.$1}');
                  Navigator.pop(context);
                },
              ),
          ],
          if (state.level >= 3 &&
              state.vitalityPoints + state.focusPoints < 2) ...[
            const Eyebrow('Research development'),
            ListTile(
              title: const Text('Develop Vitality'),
              onTap: () {
                choice = ('develop', 'vitality');
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('Develop Focus'),
              onTap: () {
                choice = ('develop', 'focus');
                Navigator.pop(context);
              },
            ),
          ],
          if (state.cargo != 'fragile-paper' &&
              state.fragilePaperStatus != 'secured' &&
              state.completedQuests.contains('atlas') &&
              !(state.level >= 3 &&
                  state.vitalityPoints + state.focusPoints < 2))
            const Text('No unresolved refuge action is available.'),
        ],
      ),
    );
    if (choice case final selected?) {
      stage(selected.$1, detail: selected.$2);
    }
  }

  Future<void> character() async {
    var settings = false;
    var leave = false;
    await sheet(
      (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'The researcher',
            style: TextStyle(fontFamily: 'Alegreya', fontSize: 27),
          ),
          Text('Research level ${state.level} · ${state.xp} XP'),
          Text(
            'Health ${state.hp}/${state.maxHp} · Focus ${state.focus}/${state.maxFocus}',
          ),
          if (state.wetDryRemaining > 0)
            const Text('Wet · next Heat event reduced by one'),
          if (state.shield > 0) Text('Aegis · ${state.shield} protection'),
          if (state.cargo != null) Text('Carrying ${state.cargo}'),
          ListTile(
            leading: const Icon(Icons.tune),
            title: const Text('Presentation settings'),
            onTap: () {
              Navigator.pop(context);
              settings = true;
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Save and return to menu'),
            onTap: () {
              Navigator.pop(context);
              leave = true;
            },
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (settings) {
      setState(() => modal = true);
      await widget.onSettings();
      if (mounted) setState(() => modal = false);
    } else if (leave) {
      stage('menu');
    }
  }

  Future<void> journal() async {
    Cell? chosen;
    Direction? movement;
    await sheet(
      (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Field journal',
            style: TextStyle(fontFamily: 'Alegreya', fontSize: 28),
          ),
          const SizedBox(height: 16),
          const Eyebrow('Investigations'),
          Text(
            '${state.completedQuests.contains('spring') ? '✓' : '○'} Divided spring',
          ),
          const Text(
            'Understand the allocation, choose who the water supports, and hear Mera.',
          ),
          Text(
            '${state.completedQuests.contains('atlas') ? '✓' : '○'} Field atlas',
          ),
          if (state.springOutcome != null)
            Text('Spring: ${state.springOutcome}'),
          const SizedBox(height: 20),
          const Eyebrow('Movement'),
          Wrap(
            children: [
              for (final direction in Direction.cardinals)
                TextButton(
                  onPressed: () {
                    movement = direction;
                    Navigator.pop(context);
                  },
                  child: Text('Step ${direction.name}'),
                ),
            ],
          ),
          if (state.site != CampaignSiteId.refuge) ...[
            const Eyebrow('Magic targets'),
            ListTile(
              title: const Text('Researcher · self'),
              trailing: const Icon(Icons.search),
              onTap: () {
                chosen = state.player;
                Navigator.pop(context);
              },
            ),
            for (final direction in Direction.cardinals)
              if (CampaignRules.visibleCells(
                state,
                pack,
              ).contains(state.player.toward(direction)))
                ListTile(
                  title: Text('Ground to the ${direction.name}'),
                  onTap: () {
                    chosen = state.player.toward(direction);
                    Navigator.pop(context);
                  },
                ),
          ],
          const Eyebrow('Visible inhabitants and objects'),
          for (final actor in state.actors.values.where(
            (a) =>
                a.alive &&
                a.site == state.site &&
                CampaignRules.visibleCells(state, pack).contains(a.cell),
          ))
            ListTile(
              title: Text(friendly(actor.id)),
              trailing: const Icon(Icons.search),
              onTap: () {
                chosen = actor.cell;
                Navigator.pop(context);
              },
            ),
          for (final p in pack.locations[state.site]!.points.values.where(
            (p) =>
                CampaignRules.visibleCells(state, pack).contains(p.cell) &&
                CampaignLocationGame.pointPresent(state, p) &&
                !['researcher', 'inhabitant', 'sentinel'].contains(p.kind),
          ))
            ListTile(
              title: Text(p.label),
              trailing: const Icon(Icons.search),
              onTap: () {
                chosen = p.cell;
                Navigator.pop(context);
              },
            ),
          const SizedBox(height: 20),
          const Eyebrow('Chronicle'),
          for (final line in state.journal.reversed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Text(friendly(line)),
            ),
        ],
      ),
    );
    if (movement != null) step(movement!);
    if (chosen != null) {
      game.view.manualCenter = CampaignLocationGame.point(chosen!);
      inspect(chosen!);
    }
  }
}
