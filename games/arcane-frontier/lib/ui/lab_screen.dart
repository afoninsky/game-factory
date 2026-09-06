import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide Form, Intent;
import 'package:flutter/services.dart';

import '../game/fixtures.dart';
import '../game/content_catalog.dart';
import '../game/pathfinding.dart';
import '../game/training.dart';
import '../game/laboratory.dart';
import '../game/lab_game.dart';
import '../input/field_controller.dart';
import '../input/semantic_input.dart';
import '../platform/device_presentation.dart';
import '../platform/presentation.dart';
import '../platform/save_store.dart';
import '../session.dart';
import 'atlas_theme.dart';

enum AtlasPage { landing, studies, play }

class LaboratoryScreen extends StatefulWidget {
  const LaboratoryScreen({
    super.key,
    required this.store,
    required this.platform,
    this.training = false,
    this.onOpenArchive,
  });
  final SaveStore store;
  final PresentationPlatform platform;
  final bool training;
  final Future<void> Function()? onOpenArchive;
  @override
  State<LaboratoryScreen> createState() => _LaboratoryScreenState();
}

class _LaboratoryScreenState extends State<LaboratoryScreen>
    with WidgetsBindingObserver {
  late final LabSession session;
  late final AtlasPreferences preferences;
  late final FieldController field;
  late final LabGame game;
  final keys = FocusNode(debugLabel: 'Field actions');
  final boardKeys = FocusNode(debugLabel: 'Battlefield');
  final recoveryKeys = FocusNode(debugLabel: 'Retry saved study');
  final artworkKeys = FocusNode(debugLabel: 'Retry artwork');
  bool _showedRecovery = false;
  final padMapper = PadMapper();
  Timer? _padTimer;
  AtlasPage page = AtlasPage.landing;
  int _modalDepth = 0;
  bool _moreStudies = false;
  String? _controllerId;
  bool _usingController = false;
  String _soundStep = '';
  bool _consumeWorldTap = false;
  bool _activatingTrainingSound = false;
  final _pointers = <int>{};
  bool _gestureConsumed = false;
  double _gestureZoom = 1;
  double _gestureScale = 1;
  int _scalePointers = 0;
  int _followedJourney = 0;
  String _recordedEvents = '';
  final _eventHistory = <String>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    session = LabSession(widget.store, training: widget.training);
    if (widget.training) page = AtlasPage.play;
    preferences = AtlasPreferences(widget.platform)..addListener(_rebuild);
    field = FieldController(session, preferences)
      ..presentationReady = false
      ..addListener(_changed);
    game = LabGame(session, _selectTile);
    game.onPresentationChanged = _rebuild;
    game.onAssetsChanged = () {
      field.presentationReady = game.assetsReady;
      padMapper.requireNeutral();
      _rebuild();
      if (game.assetError != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && game.assetError != null) artworkKeys.requestFocus();
        });
      }
    };
    unawaited(_loadSession());
    unawaited(preferences.load());
    _padTimer = Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _pollPad(),
    );
  }

  Future<void> _loadSession() async {
    await session.load();
    if (widget.training && !session.recoveryRequired && session.state == null) {
      await session.startTraining();
    }
    if (mounted) setState(() {});
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _changed() {
    if (!mounted) return;
    if (session.recoveryRequired && !_showedRecovery) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && session.recoveryRequired) recoveryKeys.requestFocus();
      });
    }
    _showedRecovery = session.recoveryRequired;
    game.preview = field.preview;
    game.inspected = field.inspected;
    game.facing = field.facing;
    game.targetSpell = field.mode == FieldMode.aim ? field.spell : null;
    game.route = field.route;
    if (_followedJourney != field.journeyRevision) {
      _followedJourney = field.journeyRevision;
      game.followHero();
    }
    final s = session.state;
    if (s != null) {
      final key = '${s.runId}:${s.revision}';
      if (_recordedEvents != key) {
        _recordedEvents = key;
        for (final event in s.events) {
          _eventHistory.add(
            '${widget.training ? 'Cycle' : 'Step'} ${s.step} · $event',
          );
        }
        if (_eventHistory.length > 80) {
          _eventHistory.removeRange(0, _eventHistory.length - 80);
        }
      }
      if (_soundStep != key) {
        _soundStep = key;
        if (session.performed != null && !session.suspended) {
          final action = session.performed!;
          preferences.cue(
            s.outcome == Outcome.defeat || s.outcome == Outcome.sampleLost
                ? 'failure'
                : s.outcome == Outcome.success
                ? 'return'
                : action.kind == ActionKind.cast
                ? action.spell!.magic.name
                : action.kind == ActionKind.move
                ? 'step'
                : action.kind == ActionKind.interact
                ? 'pickup'
                : 'ui',
          );
          if (session.previous != null &&
              s.hero.hp < session.previous!.hero.hp) {
            preferences.cue('impact');
          }
        }
      }
    }
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    field.stopWalking();
    padMapper.requireNeutral();
    if (state == AppLifecycleState.resumed) {
      unawaited(session.resume());
    } else {
      unawaited(session.suspend());
    }
  }

  void _pollPad() {
    if (!mounted) return;
    final pad = widget.platform.readPad();
    final disconnected = _controllerId != null && pad == null;
    _controllerId = pad?.id;
    if (disconnected) {
      padMapper.requireNeutral();
      setState(() => _usingController = false);
    }
    final actions = padMapper.sample(pad);
    if (actions.isEmpty || session.suspended) return;
    if (!_usingController) setState(() => _usingController = true);
    // A simultaneous menu/back press owns this poll before any world action.
    final action = actions.contains(AtlasAction.menu)
        ? AtlasAction.menu
        : actions.contains(AtlasAction.cancel)
        ? AtlasAction.cancel
        : actions.first;
    _action(action);
  }

  void _activateTrainingSound() {
    if (!widget.training ||
        _activatingTrainingSound ||
        preferences.soundReady ||
        preferences.muted) {
      return;
    }
    _activatingTrainingSound = true;
    unawaited(
      preferences.activateSound().whenComplete(() {
        _activatingTrainingSound = false;
      }),
    );
  }

  void _action(AtlasAction action) {
    _activateTrainingSound();
    final uiMode =
        _modalDepth > 0 ||
        page != AtlasPage.play ||
        session.recoveryRequired ||
        !game.assetsReady ||
        session.state?.outcome != Outcome.exploring;
    if (uiMode) {
      if (action.index < 4) {
        FocusManager.instance.primaryFocus?.focusInDirection(
          [
            TraversalDirection.up,
            TraversalDirection.right,
            TraversalDirection.down,
            TraversalDirection.left,
          ][action.index],
        );
      } else if (action == AtlasAction.confirm) {
        final focusContext = FocusManager.instance.primaryFocus?.context;
        if (focusContext != null) {
          Actions.maybeInvoke(focusContext, const ActivateIntent());
        }
      } else if (action == AtlasAction.cancel || action == AtlasAction.menu) {
        if (_modalDepth > 0) {
          Navigator.of(context).maybePop();
        } else if (widget.training) {
          unawaited(_returnToMenu());
        } else if (page != AtlasPage.landing) {
          setState(() => page = AtlasPage.landing);
        }
      }
      return;
    }
    if (field.walking) {
      field.stopWalking(message: 'Walking stopped.');
      if (![
        AtlasAction.menu,
        AtlasAction.journal,
        AtlasAction.palette,
        AtlasAction.cancel,
      ].contains(action)) {
        return;
      }
    }
    if (session.busy &&
        ![
          AtlasAction.menu,
          AtlasAction.journal,
          AtlasAction.palette,
          AtlasAction.cancel,
        ].contains(action)) {
      return;
    }
    switch (action) {
      case AtlasAction.journal:
        unawaited(_journal());
      case AtlasAction.menu:
        unawaited(_fieldGuide());
      case AtlasAction.palette:
        unawaited(_palette());
      case AtlasAction.confirm
          when widget.training &&
              (field.mode == FieldMode.explore ||
                  field.mode == FieldMode.interact) &&
              _nearbyDevices.isNotEmpty &&
              invalidReason(
                    session.state!,
                    const Intent(ActionKind.interact),
                  ) !=
                  null:
        unawaited(_useNearbyDevice());
      case AtlasAction.confirm when field.mode == FieldMode.inspect:
        unawaited(_inspectionDetail());
      default:
        field.handle(action);
    }
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (_usingController && event is KeyDownEvent) {
      setState(() => _usingController = false);
    }
    if (event is KeyRepeatEvent) return KeyEventResult.handled;
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (!keys.hasPrimaryFocus && !boardKeys.hasPrimaryFocus) {
      return KeyEventResult.ignored;
    }
    final map = <LogicalKeyboardKey, AtlasAction>{
      LogicalKeyboardKey.arrowUp: AtlasAction.north,
      LogicalKeyboardKey.keyW: AtlasAction.north,
      LogicalKeyboardKey.arrowRight: AtlasAction.east,
      LogicalKeyboardKey.keyD: AtlasAction.east,
      LogicalKeyboardKey.arrowDown: AtlasAction.south,
      LogicalKeyboardKey.keyS: AtlasAction.south,
      LogicalKeyboardKey.arrowLeft: AtlasAction.west,
      LogicalKeyboardKey.keyA: AtlasAction.west,
      LogicalKeyboardKey.enter: AtlasAction.confirm,
      LogicalKeyboardKey.keyE: AtlasAction.confirm,
      LogicalKeyboardKey.escape:
          field.mode == FieldMode.explore && field.preview == null
          ? AtlasAction.menu
          : AtlasAction.cancel,
      LogicalKeyboardKey.space: field.mode == FieldMode.aim
          ? AtlasAction.confirm
          : AtlasAction.wait,
      LogicalKeyboardKey.keyR: AtlasAction.cast,
      LogicalKeyboardKey.keyI: AtlasAction.inspect,
      LogicalKeyboardKey.keyJ: AtlasAction.journal,
      LogicalKeyboardKey.keyQ: AtlasAction.palette,
    };
    final digit = [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit2,
      LogicalKeyboardKey.digit3,
    ].indexOf(event.logicalKey);
    if (digit >= 0 && page == AtlasPage.play && _modalDepth == 0) {
      _activateTrainingSound();
      field.selectSpell(digit);
      return KeyEventResult.handled;
    }
    final action = map[event.logicalKey];
    if (action == null) return KeyEventResult.ignored;
    _action(action);
    return KeyEventResult.handled;
  }

  void _touch(VoidCallback action) {
    _activateTrainingSound();
    if (_usingController) setState(() => _usingController = false);
    action();
    keys.requestFocus();
  }

  Future<T?> _sheet<T>(
    String title,
    Widget Function(BuildContext) content,
  ) async {
    field.stopWalking();
    _modalDepth++;
    padMapper.requireNeutral();
    preferences.cue('ui');
    try {
      return await showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        enableDrag: false,
        constraints: const BoxConstraints(maxWidth: 660),
        anchorPoint: _playPane(MediaQuery.sizeOf(context)).center,
        backgroundColor: instrumentBase,
        builder: (sheetContext) => FocusTraversalGroup(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * .92,
            child: Column(
              children: [
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: instrumentRaised,
                    border: Border(bottom: BorderSide(color: instrumentBrass)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 18, 8, 18),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ),
                        AtlasIconButton(
                          autofocus: true,
                          tooltip: 'Close $title',
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(child: content(sheetContext)),
              ],
            ),
          ),
        ),
      );
    } finally {
      _modalDepth--;
      padMapper.requireNeutral();
      if (mounted) keys.requestFocus();
    }
  }

  Future<bool> _confirmReplace(String title) async {
    field.stopWalking();
    _modalDepth++;
    padMapper.requireNeutral();
    try {
      return await showDialog<bool>(
            context: context,
            builder: (c) => AlertDialog(
              title: Text(title),
              content: Text(
                widget.training
                    ? 'This replaces the saved annex. All room changes, exercises and observations will be reset.'
                    : 'Your current study will restart. Its resources and observations will be reset.',
              ),
              actions: [
                TextButton(
                  autofocus: true,
                  onPressed: () => Navigator.pop(c, false),
                  child: Text(
                    widget.training ? 'Keep saved annex' : 'Keep study',
                  ),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(
                    widget.training ? 'Replace annex' : 'Replace study',
                  ),
                ),
              ],
            ),
          ) ??
          false;
    } finally {
      _modalDepth--;
      padMapper.requireNeutral();
    }
  }

  Future<void> _prepare(Study study) async {
    final selected = List<Spell>.of(study.spells);
    final chosen = await _sheet<List<Spell>>(
      'Prepare your repertoire',
      (c) => StatefulBuilder(
        builder: (c, update) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Eyebrow(study.subtitle),
            const SizedBox(height: 8),
            Text(
              study.title,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            Text(study.prompt),
            const SizedBox(height: 12),
            Text(
              'Start with ${createStudy(study.id, runId: 'preview').hero.hp} health · 12 focus',
              style: const TextStyle(color: instrumentBrass),
            ),
            const SizedBox(height: 16),
            const Text(
              'Prepare three different spells. Your repertoire stays fixed during this study.',
            ),
            const SizedBox(height: 16),
            for (final spell in Spell.all)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AtlasPanel(
                  padding: EdgeInsets.zero,
                  raised: selected.contains(spell),
                  child: CheckboxListTile(
                    key: ValueKey('prepare-${spell.key}'),
                    value: selected.contains(spell),
                    controlAffinity: ListTileControlAffinity.trailing,
                    secondary: ElementGlyph(spell.magic),
                    title: Text(spell.name),
                    subtitle: Text(
                      '${spell.cost} focus · ${spell.form == Form.touch ? 'one adjacent cell' : 'three cells in a line'}',
                    ),
                    onChanged: (checked) => update(() {
                      if (checked == true && selected.length < 3) {
                        selected.add(spell);
                      } else if (checked == false) {
                        selected.remove(spell);
                      }
                    }),
                  ),
                ),
              ),
            TextButton(
              onPressed: () => update(() {
                selected
                  ..clear()
                  ..addAll(study.spells);
              }),
              child: const Text('Use recommended repertoire'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: selected.length == 3
                  ? () => Navigator.pop(c, selected)
                  : null,
              child: Text('Begin study · ${selected.length}/3 prepared'),
            ),
            if (selected.length != 3)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Select exactly three spells to begin.'),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    if ((session.state?.outcome == Outcome.exploring ||
            session.recoveryRequired) &&
        !await _confirmReplace('Replace the saved study?')) {
      return;
    }
    unawaited(preferences.activateSound());
    if (await session.start(study, chosen) && mounted) {
      field.cancel();
      setState(() => page = AtlasPage.play);
      keys.requestFocus();
      if (!preferences.onboardingSeen) await _onboarding();
    }
  }

  Future<void> _onboarding() async {
    await _sheet<void>(
      'A world that waits',
      (c) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.explore_outlined, size: 64, color: instrumentBrass),
          const SizedBox(height: 24),
          Text(
            'Think freely.\nAct deliberately.',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 18),
          Text(
            widget.training
                ? 'Tap a destination to walk. Select a spell, then its target. Drag to explore the map; pinch to zoom. Magic moves objects. Each action starts an ordered cycle; opening instruments and reading are free.'
                : 'Tap a tile to walk there, including diagonally. Select a spell, then tap a marked tile to cast. Inspect is free; Interact acts on the tile beneath you. Every movement step, cast, interaction and Wait advances the world together. Tap again or Stop to interrupt walking.',
          ),
          const SizedBox(height: 18),
          Text(
            widget.training
                ? 'Use a nearby instrument to prepare spells, materialize creatures or arrange the workshop. The field guide contains your journal and room guide.'
                : session.state == null
                ? 'Choose a field study and follow your curiosity.'
                : studies
                      .firstWhere((study) => study.id == session.state!.fixture)
                      .prompt,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Explore the glasshouse'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Skip introduction'),
          ),
        ],
      ),
    );
    preferences.onboardingSeen = true;
    unawaited(preferences.save());
  }

  Future<void> _restart() async {
    final s = session.state;
    if (s == null) return;
    if (widget.training) {
      final room = s.activeRoom.isNotEmpty
          ? s.activeRoom
          : (roomAt(s.hero.cell)?.id ?? 'hub');
      if (await session.resetTraining(room) && mounted) {
        field.cancel();
        game.recenter();
        setState(() => page = AtlasPage.play);
      }
      return;
    }
    if (s.outcome == Outcome.exploring &&
        !await _confirmReplace('Restart this study?')) {
      return;
    }
    await session.start(
      studies.firstWhere((e) => e.id == s.fixture),
      s.prepared,
    );
    field.cancel();
    if (mounted) {
      setState(() => page = AtlasPage.play);
      keys.requestFocus();
    }
  }

  String _courseStatus(LabState s) => switch (s.sample) {
    SampleStatus.ground => 'Bring the fragile specimen from the far chamber to the Hearth. Find a dry route, or use magic to change the crossing.',
    SampleStatus.carried => 'Specimen collected. Return it at the Hearth entrance. Keep it away from fire.',
    SampleStatus.destroyed => 'Specimen lost to fire. Your annex remains open; reset the Field course to try another solution.',
    SampleStatus.returned => 'Specimen returned safely. Reset the Field course to compare a different solution.',
  };

  Future<void> _journal() => _sheet<void>(
    'Field journal',
    (c) => ListView(
      padding: const EdgeInsets.all(22),
      children: [
        if (widget.training && session.state != null) ...[
          const Eyebrow('Field course'),
          const SizedBox(height: 10),
          AtlasPanel(raised: true, child: Text(_courseStatus(session.state!))),
          const SizedBox(height: 24),
        ],
        const Eyebrow('Observations'),
        const SizedBox(height: 10),
        Text(
          'What the world taught you',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        if (session.state?.observations.isEmpty ?? true)
          const AtlasPanel(
            raised: true,
            child: Text(
              'No observations yet. Try a spell, watch what changes, and compare another possibility.',
            ),
          ),
        for (final observation in session.state?.observations ?? <String>{})
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AtlasPanel(
              raised: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.eco_outlined, color: instrumentBrass),
                  const SizedBox(width: 12),
                  Expanded(child: Text(observation)),
                ],
              ),
            ),
          ),
        const SizedBox(height: 24),
        const Eyebrow('Prepared spells'),
        const SizedBox(height: 10),
        for (final spell in session.state?.prepared ?? <Spell>[])
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: ElementGlyph(spell.magic),
            title: Text(spell.name),
            subtitle: Text('${spell.cost} focus · prepared repertoire'),
          ),
        Text(
          widget.training
              ? 'Change your repertoire at a spell lectern. Observations remain in this annex; experiments create no campaign rewards.'
              : 'Change your repertoire when preparing a new study. Your current observations belong to this attempt.',
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: _history,
          icon: const Icon(Icons.history),
          label: const Text('Recent events'),
        ),
        if (session.state != null) ...[
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => _hint(),
            icon: const Icon(Icons.lightbulb_outline),
            label: const Text('Optional experiment hint'),
          ),
        ],
      ],
    ),
  ).then((_) {});

  Future<void> _hint() => _sheet<void>(
    'A starting experiment',
    (c) => ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          widget.training
              ? 'Matter workshop: Force moves a crate; Heat turns it into fire. Waterworks: move a stone onto the heavy plate to hold the gate. Materialize a pursuer and compare a burning approach with a frozen crossing. Field course: bring the fragile specimen back to the Hearth; protect it from fire.'
              : studyHint(session.state!.fixture).replaceAll('Observe', 'Wait'),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Try my own plan'),
        ),
      ],
    ),
  ).then((_) {});

  Future<void> _palette() async {
    if (session.state == null) return;
    final selected = await _sheet<int>(
      'Prepared spells',
      (c) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Select from the three spells you brought into this study.',
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OutlinedButton(
                onPressed: () => Navigator.pop(c, i),
                child: ListTile(
                  leading: ElementGlyph(session.state!.prepared[i].magic),
                  title: Text(session.state!.prepared[i].name),
                  subtitle: Text('${session.state!.prepared[i].cost} focus'),
                ),
              ),
            ),
        ],
      ),
    );
    if (selected != null) field.selectSpell(selected);
  }

  Future<void> _inspectionDetail() => _sheet<void>(
    'Field inspection',
    (c) => ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Text(
          describeCell(
            session.state!,
            field.inspected ?? session.state!.hero.cell,
          ),
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 20),
        const Text(
          'Inspection is free. Published intentions describe the next action.',
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Return to the field'),
        ),
      ],
    ),
  ).then((_) {});

  Future<void> _fieldGuide() => _sheet<void>(
    'Field guide',
    (c) => ListView(
      padding: const EdgeInsets.all(22),
      children: [
        FilledButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Resume'),
        ),
        const SizedBox(height: 18),
        _guideEntry(c, 'The researcher', Icons.person_outline, _character),
        _guideEntry(c, 'Field journal', Icons.auto_stories_outlined, _journal),
        _guideEntry(c, 'Recent events', Icons.history, _history),
        if (widget.training)
          _guideEntry(
            c,
            'Connected room guide',
            Icons.door_front_door_outlined,
            _roomGuide,
          ),
        _guideEntry(c, 'Preferences', Icons.tune, _settings),
        const Divider(height: 28),
        if (session.state != null) ...[
          _guideEntry(
            c,
            widget.training ? 'Reset current room & recover' : 'Restart study',
            Icons.restart_alt,
            _restart,
          ),
          Text(
            widget.training
                ? 'Ends this exercise and restores the room, health and focus.'
                : 'Begins this study again.',
            style: Theme.of(c).textTheme.bodySmall,
          ),
        ],
        if (widget.training)
          _guideEntry(
            c,
            'Main menu · keep this experiment',
            Icons.logout,
            _returnToMenu,
          ),
        if (!widget.training)
          _guideEntry(
            c,
            'Choose another study',
            Icons.menu_book,
            () async => setState(() => page = AtlasPage.studies),
          ),
        const Divider(height: 28),
        Text(
          widget.training
              ? 'You act, creatures respond, then the environment changes. Each completed cycle is saved.'
              : 'Player, creatures and environment resolve together. Each completed step is saved.',
        ),
        if (widget.training) ...[
          const SizedBox(height: 12),
          Text(
            'Earlier training saves remain available in version 0.1.3.',
            style: Theme.of(c).textTheme.bodySmall,
          ),
        ],
      ],
    ),
  ).then((_) {});

  Widget _guideEntry(
    BuildContext c,
    String label,
    IconData icon,
    Future<void> Function() open,
  ) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 6),
    leading: Icon(icon, color: instrumentBrass),
    title: Text(label),
    onTap: () {
      Navigator.pop(c);
      unawaited(open());
    },
  );

  Future<void> _history() => _sheet<void>(
    'Recent events',
    (c) => ListView(
      padding: const EdgeInsets.all(22),
      children: [
        if (session.error != null) ...[
          Text(session.error!),
          const Divider(height: 28),
        ],
        if (field.notice != null) ...[
          Text(field.notice!),
          const Divider(height: 28),
        ],
        if (_eventHistory.isEmpty) const Text('No events in this visit yet.'),
        for (final event in _eventHistory.reversed)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(event),
          ),
        const SizedBox(height: 16),
        Text(
          'Recent events from this visit. Discoveries remain in the journal.',
          style: Theme.of(c).textTheme.bodySmall,
        ),
      ],
    ),
  ).then((_) {});

  List<String> _conditions(LabState s) => [
    if (s.at(s.hero.cell) == Terrain.water) 'In water',
    if (s.at(s.hero.cell) == Terrain.fire) 'In fire',
    if (s.sample == SampleStatus.carried) 'Specimen carried',
  ];

  Future<void> _character() => _sheet<void>('The researcher', (c) {
    final s = session.state!;
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        Row(
          children: [
            Image.asset(
              'assets/images/researcher_south.png',
              height: 170,
              width: 90,
              fit: BoxFit.contain,
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _resourceBar('Health', s.hero.hp, 6, const Color(0xffd69873)),
                  const SizedBox(height: 15),
                  _resourceBar('Focus', s.focus, 12, const Color(0xffa0cccb)),
                ],
              ),
            ),
          ],
        ),
        const Divider(height: 36),
        const Eyebrow('Current conditions'),
        const SizedBox(height: 12),
        if (_conditions(s).isEmpty) const Text('No current conditions.'),
        if (s.at(s.hero.cell) == Terrain.water)
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.water_drop_outlined),
            title: Text('In water'),
            subtitle: Text(
              'Lose 1 health each action cycle while you remain in water.',
            ),
          ),
        if (s.at(s.hero.cell) == Terrain.fire)
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.local_fire_department_outlined),
            title: Text('In fire'),
            subtitle: Text(
              'Lose 1 health each action cycle while you remain in fire.',
            ),
          ),
        if (s.sample == SampleStatus.carried)
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.eco_outlined),
            title: Text('Specimen carried'),
            subtitle: Text(
              'Keep it away from fire. Return it at the entrance.',
            ),
          ),
        const Divider(height: 36),
        const Eyebrow('Prepared magic'),
        for (final spell in s.prepared)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: ElementGlyph(spell.magic),
            title: Text(spell.name),
            subtitle: Text('${spell.cost} focus'),
          ),
        if (widget.training)
          const Text('Change your prepared spells at a lectern.'),
        const SizedBox(height: 20),
        if (!game.isHeroVisible)
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(c);
              field.stopWalking();
              game.recenter();
              setState(() {});
            },
            icon: const Icon(Icons.center_focus_strong),
            label: const Text('Recenter view'),
          ),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  game.zoomAt(
                    (game.zoom - .15).clamp(.75, 1.75),
                    game.viewRegion!.center,
                  );
                  setState(() {});
                },
                icon: const Icon(Icons.remove),
                label: const Text('Zoom out'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  game.zoomAt(
                    (game.zoom + .15).clamp(.75, 1.75),
                    game.viewRegion!.center,
                  );
                  setState(() {});
                },
                icon: const Icon(Icons.add),
                label: const Text('Zoom in'),
              ),
            ),
          ],
        ),
      ],
    );
  }).then((_) {});

  Future<void> _settings() => _sheet<void>(
    'Preferences',
    (c) => AnimatedBuilder(
      animation: preferences,
      builder: (c, _) => ListView(
        padding: const EdgeInsets.all(22),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sound'),
            subtitle: const Text('Spells, footsteps and interface'),
            value: !preferences.muted,
            onChanged: (v) {
              preferences.muted = !v;
              unawaited(preferences.activateSound());
              unawaited(preferences.save());
            },
          ),
          Slider(
            value: preferences.volume,
            label: '${(preferences.volume * 100).round()}%',
            semanticFormatterCallback: (v) => '${(v * 100).round()} percent',
            onChanged: (v) {
              preferences.volume = v;
              unawaited(preferences.save());
            },
          ),
          Row(
            children: [
              AtlasIconButton.outlined(
                tooltip: 'Decrease volume',
                onPressed: preferences.volume > 0
                    ? () {
                        preferences.volume = (preferences.volume - .1).clamp(
                          0,
                          1,
                        );
                        unawaited(preferences.save());
                      }
                    : null,
                icon: const Icon(Icons.remove),
              ),
              Expanded(
                child: Text(
                  '${(preferences.volume * 100).round()}%',
                  textAlign: TextAlign.center,
                ),
              ),
              AtlasIconButton.outlined(
                tooltip: 'Increase volume',
                onPressed: preferences.volume < 1
                    ? () {
                        preferences.volume = (preferences.volume + .1).clamp(
                          0,
                          1,
                        );
                        unawaited(preferences.save());
                      }
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          if (!preferences.soundReady && !preferences.muted)
            OutlinedButton(
              onPressed: preferences.activateSound,
              child: const Text('Enable sound'),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Reduced motion'),
            subtitle: const Text('Calmer movement; clear state changes'),
            value: preferences.reducedMotion,
            onChanged: (v) {
              preferences.reducedMotion = v;
              unawaited(preferences.save());
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Confirm destination'),
            subtitle: const Text('Tap a destination again to walk'),
            value: preferences.confirmMovement,
            onChanged: (v) {
              preferences.confirmMovement = v;
              field.cancel();
              unawaited(preferences.save());
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Left-handed layout'),
            subtitle: const Text('Exchange Inspect and Wait positions'),
            value: preferences.leftHanded,
            onChanged: (v) {
              preferences.leftHanded = v;
              unawaited(preferences.save());
            },
          ),
          const SizedBox(height: 16),
          const Text('Controller prompts'),
          DropdownButton<String>(
            value: preferences.glyphs,
            isExpanded: true,
            items: [
              for (final label in ['Auto', 'Xbox', 'PlayStation', 'Positions'])
                DropdownMenuItem(value: label, child: Text(label)),
            ],
            onChanged: (v) {
              if (v != null) {
                preferences.glyphs = v;
                unawaited(preferences.save());
              }
            },
          ),
          if (preferences.notice != null) Text(preferences.notice!),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Done'),
          ),
          TextButton(
            onPressed: () =>
                showLicensePage(context: c, applicationName: 'Arcane Frontier'),
            child: const Text('Licenses'),
          ),
        ],
      ),
    ),
  ).then((_) {});

  List<MapEntry<Cell, Feature>> get _nearbyDevices {
    final s = session.state;
    if (s == null || !widget.training) return const [];
    return s.features.entries
        .where(
          (entry) =>
              entry.value.device && gridRange(entry.key, s.hero.cell) <= 1,
        )
        .toList();
  }

  Future<void> _returnToMenu() async {
    field.stopWalking();
    await session.suspend();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _archive() async {
    field.cancel();
    await session.suspend();
    if (!mounted) return;
    _modalDepth++;
    try {
      if (widget.onOpenArchive != null) {
        await widget.onOpenArchive!();
      } else {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => LaboratoryScreen(
              store: const DeviceSaveStore(),
              platform: DevicePresentation(),
            ),
          ),
        );
      }
    } finally {
      _modalDepth--;
      if (mounted) {
        await session.resume();
        padMapper.requireNeutral();
        keys.requestFocus();
      }
    }
  }

  void _afterSetup(bool accepted) {
    if (!accepted || !mounted) return;
    field.cancel();
    game.recenter();
    preferences.cue('ui');
    setState(() {});
  }

  Future<void> _useNearbyDevice() async {
    if (!field.active) return;
    final nearby = _nearbyDevices;
    if (nearby.isEmpty ||
        invalidReason(session.state!, const Intent(ActionKind.interact)) ==
            null) {
      if (invalidReason(session.state!, const Intent(ActionKind.interact)) ==
          null) {
        unawaited(field.submit(const Intent(ActionKind.interact)));
      }
      return;
    }
    final chosen = nearby.length == 1
        ? nearby.first
        : await _sheet<MapEntry<Cell, Feature>>(
            'Nearby instruments',
            (c) => ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Using an instrument is free. Preparing or materializing ends a live exercise.',
                ),
                const SizedBox(height: 16),
                for (final entry in nearby)
                  ListTile(
                    leading: Icon(
                      _featureIcon(entry.value.kind),
                      color: instrumentBrass,
                    ),
                    title: Text(entry.value.kind.label),
                    subtitle: Text(entry.value.kind.description),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pop(c, entry),
                  ),
              ],
            ),
          );
    if (chosen != null && mounted) await _openDevice(chosen.key, chosen.value);
  }

  IconData _featureIcon(FeatureKind kind) => switch (kind) {
    FeatureKind.spellDevice => Icons.auto_stories_outlined,
    FeatureKind.summonDevice => Icons.diamond_outlined,
    FeatureKind.materialDevice => Icons.inventory_2_outlined,
    FeatureKind.studyDevice => Icons.history_edu_outlined,
    FeatureKind.crate => Icons.inventory_2_outlined,
    FeatureKind.stone => Icons.landscape_outlined,
    FeatureKind.plate => Icons.radio_button_checked,
    FeatureKind.gate => Icons.door_sliding_outlined,
  };

  Future<void> _openDevice(Cell cell, Feature device) async {
    if (!field.active) return;
    final s = session.state!;
    if (gridRange(cell, s.hero.cell) > 1) {
      final paths = <List<Cell>>[];
      for (final d in Direction.values) {
        final candidate = cell.toward(d);
        final path = findPath(s, candidate);
        if (path != null && path.isNotEmpty) paths.add(path);
      }
      paths.sort((a, b) => a.length.compareTo(b.length));
      if (paths.isEmpty) {
        field.stopWalking(
          message:
              'No clear route to ${device.kind.label}. Change the nearby terrain first.',
        );
      } else {
        await field.selectCell(paths.first.last);
        if (mounted && !field.walking) {
          field.stopWalking(
            message: 'Tap ${device.kind.label} again when beside it.',
          );
        }
      }
      return;
    }
    field.cancel();
    switch (device.kind) {
      case FeatureKind.spellDevice:
        await _prepareTraining();
      case FeatureKind.summonDevice:
        await _summonTraining(device.room);
      case FeatureKind.materialDevice:
        await _materialTraining();
      case FeatureKind.studyDevice:
        await _archive();
      default:
        break;
    }
  }

  Future<void> _prepareTraining() async {
    final selected = List<Spell>.of(session.state!.prepared);
    final chosen = await _sheet<List<Spell>>(
      'Spell lectern',
      (c) => StatefulBuilder(
        builder: (c, update) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Spell repertoire · ${GameContent.spells.length}',
              style: Theme.of(c).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Prepare three different spells. Preparing ends this exercise and restores your health and focus at the Hearth.',
            ),
            const SizedBox(height: 16),
            for (final spell in GameContent.spells)
              CheckboxListTile(
                key: ValueKey('training-prepare-${spell.key}'),
                contentPadding: EdgeInsets.zero,
                secondary: ElementGlyph(spell.magic),
                title: Text(spell.name),
                subtitle: Text(
                  '${spell.cost} focus · ${spell.form == Form.touch ? 'one adjacent cell' : 'three cells in a line'}',
                ),
                value: selected.contains(spell),
                onChanged: selected.contains(spell) || selected.length < 3
                    ? (checked) => update(() {
                        if (checked == true) {
                          selected.add(spell);
                        } else {
                          selected.remove(spell);
                        }
                      })
                    : null,
              ),
            const SizedBox(height: 16),
            FilledButton(
              key: const ValueKey('training-prepare-confirm'),
              onPressed: selected.length == 3
                  ? () => Navigator.pop(c, selected)
                  : null,
              child: Text('Prepare spells · ${selected.length}/3'),
            ),
            const SizedBox(height: 8),
            const Text('Uncheck a prepared spell to make room for another.'),
          ],
        ),
      ),
    );
    if (chosen != null && mounted) {
      _afterSetup(await session.prepareTrainingKit(chosen));
    }
  }

  Future<void> _summonTraining(String initialRoom) async {
    final rooms = trainingRooms.where((r) => r.id != 'hub').toList();
    var roomId = rooms.any((r) => r.id == initialRoom) ? initialRoom : 'arena';
    final selected = <Behavior>[];
    final chosen = await _sheet<List<Behavior>>(
      'Materialization prism',
      (c) => StatefulBuilder(
        builder: (c, update) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Creature catalogue · ${GameContent.monsters.length}',
              style: Theme.of(c).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose one to three creatures. Materializing ends the previous exercise, resets the chosen room, and places you at its safe starting mark with full resources.',
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: roomId,
              decoration: const InputDecoration(labelText: 'Exercise room'),
              items: [
                for (final room in rooms)
                  DropdownMenuItem(value: room.id, child: Text(room.name)),
              ],
              onChanged: (value) {
                if (value != null) update(() => roomId = value);
              },
            ),
            const SizedBox(height: 16),
            for (final monster in GameContent.monsters)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AtlasPanel(
                  raised: selected.contains(monster.kind),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        monster.name,
                        style: Theme.of(c).textTheme.headlineSmall,
                      ),
                      Text('${monster.health} health · ${monster.description}'),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          AtlasIconButton(
                            tooltip: 'Remove ${monster.name}',
                            onPressed: selected.contains(monster.kind)
                                ? () => update(
                                    () => selected.remove(monster.kind),
                                  )
                                : null,
                            icon: const Icon(Icons.remove),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              '${selected.where((kind) => kind == monster.kind).length}',
                              semanticsLabel:
                                  '${selected.where((kind) => kind == monster.kind).length} ${monster.name} selected',
                            ),
                          ),
                          AtlasIconButton(
                            tooltip: 'Add ${monster.name}',
                            onPressed: selected.length < 3
                                ? () => update(() => selected.add(monster.kind))
                                : null,
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            FilledButton(
              key: const ValueKey('training-summon-confirm'),
              onPressed: selected.isNotEmpty
                  ? () => Navigator.pop(c, selected)
                  : null,
              child: Text('Materialize · ${selected.length}/3'),
            ),
          ],
        ),
      ),
    );
    if (chosen != null && mounted) {
      _afterSetup(await session.summonTraining(chosen, roomId: roomId));
    }
  }

  Future<void> _materialTraining() async {
    final material = await _sheet<MaterialDefinition>(
      'Matter cabinet',
      (c) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Material catalogue · ${GameContent.materials.length}',
            style: Theme.of(c).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose a material, then a marked workshop tile. Placing ends the active exercise and brings you to the workshop with full resources.',
          ),
          const SizedBox(height: 16),
          for (final material in GameContent.materials)
            ListTile(
              key: ValueKey('training-material-${material.id}'),
              leading: Icon(
                material.feature == null
                    ? _terrainIcon(material.terrain!)
                    : _featureIcon(material.feature!),
                color: instrumentBrass,
              ),
              title: Text(material.name),
              subtitle: Text(material.description),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.pop(c, material),
            ),
        ],
      ),
    );
    if (material == null || !mounted) return;
    String? notice;
    Cell? proposed;
    final chosen = await _sheet<Cell>(
      'Place ${material.name}',
      (c) => StatefulBuilder(
        builder: (c, update) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Eyebrow('Matter workshop · placement plan'),
            const SizedBox(height: 8),
            Text(
              'Select a marked tile for ${material.name}.',
              style: Theme.of(c).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Choose a marked tile, then place the material. Occupied and protected tiles stay closed.',
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(
                children: [
                  for (var y = 3; y < 10; y++)
                    Row(
                      children: [
                        for (var x = 1; x < 10; x++)
                          _placementTile(Cell(x, y), material, (cell) {
                            final invalid = invalidPlacement(
                              session.state!,
                              cell,
                              material,
                            );
                            if (invalid == null) {
                              update(() {
                                proposed = cell;
                                notice =
                                    '${material.name} selected for tile $cell.';
                              });
                            } else {
                              update(() => notice = invalid);
                            }
                          }, selected: proposed == Cell(x, y)),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                notice ?? 'Choose a tile. Nothing changes until you place the material.',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              key: const ValueKey('training-material-confirm'),
              onPressed: proposed == null
                  ? null
                  : () => Navigator.pop(c, proposed),
              child: const Text('Place material'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel placement'),
            ),
          ],
        ),
      ),
    );
    if (chosen != null && mounted) {
      _afterSetup(await session.placeTraining(material.id, chosen));
    }
  }

  IconData _terrainIcon(Terrain terrain) => switch (terrain) {
    Terrain.ground => Icons.crop_square,
    Terrain.wall => Icons.grid_view,
    Terrain.water => Icons.water,
    Terrain.ice => Icons.ac_unit,
    Terrain.fuel => Icons.grass,
    Terrain.roots => Icons.park_outlined,
    Terrain.fire => Icons.local_fire_department_outlined,
    Terrain.spent => Icons.scatter_plot_outlined,
  };

  Widget _placementTile(
    Cell cell,
    MaterialDefinition material,
    ValueChanged<Cell> select, {
    bool selected = false,
  }) {
    final s = session.state!;
    final invalid = invalidPlacement(s, cell, material);
    final feature = s.features[cell];
    final color = selected
        ? instrumentBrass
        : invalid == null
        ? instrumentRaised
        : instrumentBase;
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Semantics(
        label:
            '${describeCell(s, cell)}. Workshop tile $cell. ${invalid ?? 'Available for placement'}',
        button: true,
        selected: selected,
        onTap: () => select(cell),
        child: ExcludeSemantics(
          child: SizedBox(
            width: 48,
            height: 48,
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: color,
                foregroundColor: selected
                    ? instrumentBase
                    : invalid == null
                    ? instrumentBrass
                    : instrumentMuted,
                side: BorderSide(
                  color: invalid == null ? instrumentBrass : instrumentLine,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              onPressed: () => select(cell),
              child: Icon(
                s.occupant(cell) != null
                    ? Icons.person_outline
                    : feature != null
                    ? _featureIcon(feature.kind)
                    : _terrainIcon(s.at(cell)),
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _roomGuide() async {
    final selected = await _sheet<TrainingRoom>(
      'The connected annex',
      (c) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(c);
              unawaited(_journal());
            },
            icon: const Icon(Icons.auto_stories_outlined),
            label: const Text('Field journal'),
          ),
          const SizedBox(height: 12),
          Text(
            'The training annex',
            style: Theme.of(c).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose a room to walk there. You stop when a new threat is seen.',
          ),
          const SizedBox(height: 16),
          for (final room in trainingRooms)
            ListTile(
              key: ValueKey('training-room-${room.id}'),
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              leading: Icon(
                room.id == roomAt(session.state!.hero.cell)?.id
                    ? Icons.my_location
                    : Icons.explore_outlined,
                color: instrumentBrass,
              ),
              title: Text(room.name),
              subtitle: Text(room.subtitle),
              trailing: const Icon(Icons.door_front_door_outlined),
              onTap: () => Navigator.pop(c, room),
            ),
          const SizedBox(height: 16),
          const Text(
            'Spell lecterns prepare your kit. Prisms materialize creatures. The cabinet arranges the workshop. The study archive in the Hearth opens the eight original studies.',
          ),
          const SizedBox(height: 16),
          if (session.state!.activeRoom.isNotEmpty)
            Text(
              'Active exercise: ${trainingRooms.firstWhere((r) => r.id == session.state!.activeRoom).name}. Resets and preparation end this exercise.',
            ),
          const SizedBox(height: 12),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              Navigator.pop(c);
              unawaited(_restart());
            },
            child: const Text('Reset current room & recover'),
          ),
        ],
      ),
    );
    if (selected != null && mounted && field.active) {
      field.cancel();
      game.recenter();
      await field.selectCell(selected.start);
    }
  }

  @override
  Widget build(BuildContext context) {
    game.reducedMotion =
        preferences.reducedMotion || MediaQuery.disableAnimationsOf(context);
    final playing = page == AtlasPage.play && session.state != null;
    final content = session.loading
        ? const Center(child: CircularProgressIndicator())
        : playing
        ? _play()
        : page == AtlasPage.studies
        ? _studies()
        : widget.training
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: _recovery(),
            ),
          )
        : _landing();
    return Scaffold(
      body: Semantics(
        label: 'Arcane Frontier game ready',
        container: true,
        child: Focus(
          autofocus: true,
          focusNode: keys,
          onKeyEvent: _key,
          child: playing
              ? content
              : SafeArea(child: DisplayFeatureSubScreen(child: content)),
        ),
      ),
    );
  }

  Widget _landing() => LayoutBuilder(
    builder: (context, box) {
      final wide = box.maxWidth >= 750;
      final cover = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (Navigator.of(context).canPop())
            TextButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Return to the annex'),
            ),
          const Eyebrow('Arcane Frontier · volume I'),
          const SizedBox(height: 18),
          Text(
            'The Field\nAtlas',
            style: Theme.of(context).textTheme.displayLarge
                ?.copyWith(fontSize: wide ? 76 : 48),
          ),
          const SizedBox(height: 14),
          Container(width: 62, height: 2, color: instrumentBrass),
          const SizedBox(height: 20),
          Text(
            'A little magic.\nA different possibility.',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 14),
          const Text(
            'Enter the glasshouse. Observe its inhabitants, change its materials, and discover what your magic can do.',
          ),
          const SizedBox(height: 28),
          if (session.error != null) _recovery(),
          if (session.state != null && !session.recoveryRequired) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  unawaited(preferences.activateSound());
                  setState(() => page = AtlasPage.play);
                  keys.requestFocus();
                },
                icon: const Icon(Icons.history),
                label: const Text('Continue study'),
              ),
            ),
            const SizedBox(height: 10),
          ],
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              autofocus: true,
              onPressed: () {
                unawaited(preferences.activateSound());
                setState(() => page = AtlasPage.studies);
              },
              icon: const Icon(Icons.explore_outlined),
              label: const Text('Start a field study'),
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _settings,
            icon: const Icon(Icons.tune),
            label: const Text('Settings & field guide'),
          ),
        ],
      );
      final illustration = SizedBox(
        height: wide ? 470 : 150,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: wide ? 310 : 230,
              height: wide ? 390 : 140,
              decoration: BoxDecoration(
                color: instrumentRaised,
                border: Border.all(color: instrumentLine),
                borderRadius: BorderRadius.circular(160),
              ),
            ),
            Positioned(
              left: wide ? 15 : 30,
              bottom: 6,
              child: Image.asset(
                'assets/images/guardian_south.png',
                width: wide ? 200 : 112,
                height: wide ? 220 : 128,
                fit: BoxFit.contain,
              ),
            ),
            Positioned(
              right: wide ? 20 : 28,
              bottom: 0,
              child: Image.asset(
                'assets/images/researcher_south.png',
                width: wide ? 190 : 100,
                height: wide ? 370 : 145,
                fit: BoxFit.contain,
              ),
            ),
          ],
        ),
      );
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: ListView(
            padding: EdgeInsets.all(wide ? 48 : 20),
            children: [
              if (wide)
                Row(
                  children: [
                    Expanded(child: cover),
                    const SizedBox(width: 48),
                    Expanded(child: illustration),
                  ],
                )
              else ...[
                illustration,
                const SizedBox(height: 22),
                cover,
              ],
              const SizedBox(height: 28),
              const Divider(),
              const SizedBox(height: 8),
              const Text(
                'Observe. Experiment. Leave a note for your next attempt.',
                textAlign: TextAlign.center,
                style: TextStyle(color: instrumentMuted),
              ),
            ],
          ),
        ),
      );
    },
  );

  Widget _studies() => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1100),
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  AtlasIconButton(
                    tooltip: 'Atlas cover',
                    onPressed: () => setState(() => page = AtlasPage.landing),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const Expanded(child: Eyebrow('The Glasshouse')),
                  AtlasIconButton(
                    tooltip: 'Settings',
                    onPressed: _settings,
                    icon: const Icon(Icons.tune),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose a field study',
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Small places. Different possibilities. Begin with the briar passage, or follow your curiosity.',
                  ),
                  if (session.error != null) ...[
                    const SizedBox(height: 16),
                    _recovery(),
                  ],
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            sliver: SliverLayoutBuilder(
              builder: (context, constraints) => SliverGrid(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _studyCard(studies[index], index),
                  childCount: 5,
                ),
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 520,
                  mainAxisExtent:
                      MediaQuery.textScalerOf(context).scale(16) > 24
                      ? 305
                      : 220,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  OutlinedButton.icon(
                    onPressed: () =>
                        setState(() => _moreStudies = !_moreStudies),
                    icon: Icon(
                      _moreStudies ? Icons.expand_less : Icons.expand_more,
                    ),
                    label: const Text('Further studies · motion & timing'),
                  ),
                  if (_moreStudies) ...[
                    const SizedBox(height: 16),
                    for (var i = 5; i < 8; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SizedBox(
                          height:
                              MediaQuery.textScalerOf(context).scale(16) > 24
                              ? 305
                              : 220,
                          child: _studyCard(studies[i], i),
                        ),
                      ),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    'Fixed field studies · no completion locks',
                    style: TextStyle(color: instrumentMuted),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _studyCard(Study study, int i) => Material(
    color: instrumentRaised,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: instrumentLine),
      borderRadius: BorderRadius.circular(3),
    ),
    child: InkWell(
      onTap: session.busy ? null : () => _prepare(study),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'STUDY ${'${i + 1}'.padLeft(2, '0')}',
                  style: const TextStyle(
                    letterSpacing: 1.8,
                    color: instrumentBrass,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                ElementGlyph(study.spells.first.magic, size: 30),
              ],
            ),
            const SizedBox(height: 8),
            Text(study.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                study.subtitle,
                style: const TextStyle(color: instrumentMuted),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    i == 0
                        ? 'Begin here'
                        : i >= 3
                        ? 'Compare the consequence'
                        : 'Open study',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const Icon(Icons.arrow_forward, size: 20),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  void _selectTile(Cell cell) {
    if (_consumeWorldTap) {
      _consumeWorldTap = false;
      return;
    }
    if (_modalDepth > 0) return;
    if (field.walking) {
      field.stopWalking(message: 'Walking stopped.');
      return;
    }
    _touch(() {
      final s = session.state;
      final feature = s?.features[cell];
      if (widget.training &&
          field.active &&
          (field.mode == FieldMode.explore ||
              field.mode == FieldMode.interact) &&
          feature != null &&
          feature.device) {
        unawaited(_openDevice(cell, feature));
      } else {
        unawaited(field.selectCell(cell));
      }
    });
  }

  Rect _playPane(Size size) {
    final media = MediaQuery.of(context), padding = media.padding;
    var pane = Rect.fromLTRB(
      padding.left,
      padding.top,
      size.width - padding.right,
      size.height - padding.bottom,
    );
    for (final feature in media.displayFeatures) {
      final hinge = feature.bounds;
      List<Rect> parts = [];
      if (hinge.width > 0 && hinge.height >= size.height * .7) {
        parts = [
          Rect.fromLTRB(pane.left, pane.top, hinge.left, pane.bottom),
          Rect.fromLTRB(hinge.right, pane.top, pane.right, pane.bottom),
        ];
      } else if (hinge.height > 0 && hinge.width >= size.width * .7) {
        parts = [
          Rect.fromLTRB(pane.left, pane.top, pane.right, hinge.top),
          Rect.fromLTRB(pane.left, hinge.bottom, pane.right, pane.bottom),
        ];
      }
      if (parts.isNotEmpty) {
        parts.sort(
          (a, b) => (b.width * b.height).compareTo(a.width * a.height),
        );
        pane = parts.first;
      }
    }
    return pane;
  }

  Widget _play() => LayoutBuilder(
    builder: (context, box) {
      final s = game.presentedState ?? session.state!,
          pane = _playPane(box.biggest);
      final compact = pane.height < 520 && pane.width >= 520;
      final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
      final kitHeight = compact
          ? 144.0
          : largeText
          ? 290.0
          : 235.0;
      game.viewRegion = Rect.fromLTRB(
        pane.left + 8,
        pane.top + (largeText ? 132 : 116),
        pane.right - 8,
        math.max(pane.top + 160, pane.bottom - kitHeight),
      );
      final playing =
          s.outcome == Outcome.exploring &&
          !session.recoveryRequired &&
          game.assetError == null;
      return Stack(
        children: [
          Positioned.fill(child: _board(s)),
          if (playing) ...[
            Positioned(
              top: pane.top + 12,
              left: pane.left + 12,
              right: box.maxWidth - pane.right + 12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 340),
                      child: _characterBadge(
                        s,
                        compact: largeText || pane.width < 360,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _hudIcon(
                    'Field guide',
                    Icons.auto_stories_outlined,
                    _fieldGuide,
                  ),
                ],
              ),
            ),
            Positioned(
              left: pane.left + 16,
              top: pane.top + (largeText ? 116 : 99),
              right: box.maxWidth - pane.right + 16,
              child: IgnorePointer(
                child: Text(
                  session.temporary
                      ? 'UNSAVED PRACTICE'
                      : widget.training
                      ? (roomAt(s.hero.cell)?.name.toUpperCase() ??
                            'CONNECTING GALLERY')
                      : 'THE GLASSHOUSE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    letterSpacing: .6,
                    color: instrumentText,
                    shadows: [
                      Shadow(color: Color(0xff183829), blurRadius: 5),
                      Shadow(color: Color(0xff183829), blurRadius: 3),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: pane.left,
              right: box.maxWidth - pane.right,
              bottom: box.maxHeight - pane.bottom,
              child: _fieldKit(s, compact: compact, largeText: largeText),
            ),
          ],
        ],
      );
    },
  );

  Widget _hudSurface({required Widget child, bool dark = false}) => Material(
    color: (dark ? instrumentBase : instrumentRaised).withAlpha(246),
    elevation: 2,
    shadowColor: Colors.black.withAlpha(80),
    shape: const RoundedRectangleBorder(
      side: BorderSide(color: instrumentLine, width: .8),
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );

  Widget _hudIcon(String label, IconData icon, VoidCallback? action) =>
      _hudSurface(
        child: AtlasIconButton(
          tooltip: label,
          onPressed: action,
          icon: Icon(icon, size: 24),
          style: IconButton.styleFrom(side: BorderSide.none),
        ),
      );

  Widget _portrait() => Container(
    width: 56,
    height: 56,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: instrumentBrass, width: 2),
    ),
    padding: const EdgeInsets.all(3),
    child: ClipOval(
      child: ColoredBox(
        color: const Color(0xff536b54),
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: 160,
          maxWidth: 69,
          child: Image.asset(
            'assets/images/researcher_south.png',
            width: 69,
            height: 160,
            fit: BoxFit.fitWidth,
            alignment: Alignment.topCenter,
          ),
        ),
      ),
    ),
  );

  Widget _characterBadge(LabState s, {required bool compact}) => _hudSurface(
    child: Tooltip(
      message: 'Character and conditions',
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label:
            'The researcher. Health ${s.hero.hp} of 6. Focus ${s.focus} of 12.${_conditions(s).isEmpty ? '' : ' ${_conditions(s).join('. ')}.'}',
        child: InkWell(
          onTap: _character,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
              child: Row(
                children: [
                  _portrait(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: compact
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _resourceCount(
                                Icons.favorite_outline,
                                '${s.hero.hp} / 6',
                                const Color(0xffd69873),
                              ),
                              _resourceCount(
                                Icons.diamond_outlined,
                                '${s.focus} / 12',
                                const Color(0xffa0cccb),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _resourceBar(
                                'Health',
                                s.hero.hp,
                                6,
                                const Color(0xffd69873),
                              ),
                              const SizedBox(height: 7),
                              _resourceBar(
                                'Focus',
                                s.focus,
                                12,
                                const Color(0xffa0cccb),
                              ),
                            ],
                          ),
                  ),
                  if (_conditions(s).isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (s.at(s.hero.cell) == Terrain.water)
                          const Icon(
                            Icons.water_drop_outlined,
                            size: 20,
                            color: Color(0xffa0cccb),
                          ),
                        if (s.at(s.hero.cell) == Terrain.fire)
                          const Icon(
                            Icons.local_fire_department_outlined,
                            size: 20,
                            color: Color(0xffdea175),
                          ),
                        if (s.sample == SampleStatus.carried)
                          const Icon(
                            Icons.eco_outlined,
                            size: 20,
                            color: instrumentText,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _resourceCount(IconData icon, String value, Color color) => Row(
    children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(width: 6),
      Flexible(
        child: Text(value, style: const TextStyle(fontSize: 16, height: 1.15)),
      ),
    ],
  );

  Widget _resourceBar(String label, int value, int max, Color color) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, height: 1.1),
            ),
          ),
          Text(
            '$value / $max',
            style: const TextStyle(fontSize: 16, height: 1.1),
          ),
        ],
      ),
      const SizedBox(height: 5),
      LinearProgressIndicator(
        value: (value / max).clamp(0, 1),
        minHeight: 3,
        color: color,
        backgroundColor: Colors.black26,
      ),
    ],
  );

  String? _contextLabel(LabState s) {
    if (invalidReason(s, const Intent(ActionKind.interact)) == null) {
      return s.sample == SampleStatus.carried ? 'Return' : 'Take';
    }
    if (widget.training && _nearbyDevices.isNotEmpty) return 'Use';
    return null;
  }

  Widget _utility(
    String label,
    IconData icon,
    VoidCallback? action, {
    String? tooltip,
  }) => MediaQuery.textScalerOf(context).scale(16) > 24
      ? AtlasIconButton(
          tooltip: tooltip ?? label,
          onPressed: action,
          icon: Icon(icon, size: 24),
          style: IconButton.styleFrom(side: BorderSide.none),
        )
      : Tooltip(
          message: tooltip ?? label,
          excludeFromSemantics: true,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: const Size(48, 48),
            ),
            onPressed: action,
            icon: Icon(icon, size: 21),
            label: Semantics(
              label: tooltip ?? label,
              child: ExcludeSemantics(
                child: Text(label, style: const TextStyle(fontSize: 16)),
              ),
            ),
          ),
        );

  Widget _fieldKit(
    LabState s, {
    required bool compact,
    required bool largeText,
  }) {
    final contextLabel = _contextLabel(s);
    final event = s.events
        .where(
          (event) =>
              !event.startsWith('Welcome to ') &&
              !event.startsWith('New ordered-cycle ') &&
              event != 'You move.' &&
              !event.startsWith('You move ') &&
              !event.startsWith('You wait'),
        )
        .lastOrNull;
    final status = session.error ?? field.notice ?? event;
    final critical = session.error != null || field.notice != null;
    final spells = Row(
      children: [
        for (var i = 0; i < 3; i++)
          Expanded(child: _spellButton(s.prepared[i], i, compact: compact)),
      ],
    );
    final inspect = _utility(
      field.mode == FieldMode.inspect ? 'Read' : 'Inspect',
      field.mode == FieldMode.inspect ? Icons.notes : Icons.search,
      field.available
          ? () => _touch(() {
              if (field.mode == FieldMode.inspect) {
                unawaited(_inspectionDetail());
              } else {
                field.inspect(s.hero.cell);
              }
            })
          : null,
      tooltip: field.mode == FieldMode.inspect ? 'Read tile detail' : 'Inspect',
    );
    final wait = _utility(
      field.walking ? 'Stop' : 'Wait',
      field.walking ? Icons.stop_rounded : Icons.hourglass_bottom,
      field.walking
          ? () => _touch(() => field.stopWalking(message: 'Walking stopped.'))
          : field.active
          ? () => _touch(() {
              field.cancel();
              field.handle(AtlasAction.wait);
            })
          : null,
      tooltip: field.walking ? 'Stop walking' : 'Wait one step',
    );
    final utilityChildren = [
      if (preferences.leftHanded) wait else inspect,
      if (contextLabel != null)
        _utility(
          contextLabel,
          contextLabel == 'Use' ? Icons.diamond_outlined : Icons.eco_outlined,
          field.available
              ? () => _touch(() {
                  if (contextLabel == 'Use') {
                    unawaited(_useNearbyDevice());
                  } else {
                    field.cancel();
                    unawaited(field.submit(const Intent(ActionKind.interact)));
                  }
                })
              : null,
        ),
      if (field.mode != FieldMode.explore)
        _utility('Cancel', Icons.close, () => _touch(field.cancel)),
      if (preferences.leftHanded) inspect else wait,
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (status != null && status.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: _hudSurface(
              dark: true,
              child: Semantics(
                liveRegion: true,
                child: InkWell(
                  onTap: _history,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: critical
                              ? ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxHeight: largeText ? 96 : 76,
                                  ),
                                  child: SingleChildScrollView(
                                    child: Text(
                                      status,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        height: 1.2,
                                      ),
                                    ),
                                  ),
                                )
                              : Text(
                                  status,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.2,
                                  ),
                                ),
                        ),
                        if (field.spottedCell != null)
                          AtlasIconButton(
                            tooltip: 'Reveal threat',
                            onPressed: () {
                              game.revealCell(field.spottedCell!);
                              setState(() {});
                            },
                            icon: const Icon(Icons.visibility_outlined),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: instrumentBase,
            border: Border(top: BorderSide(color: instrumentBrass)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: compact
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 3, child: spells),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          children: utilityChildren,
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      spells,
                      const Divider(height: 18),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 4,
                        children: utilityChildren,
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _spellButton(Spell spell, int index, {required bool compact}) {
    final selected = field.mode == FieldMode.aim && field.spellIndex == index;
    return Semantics(
      selected: selected,
      child: TextButton(
        key: ValueKey('spell-$index'),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          foregroundColor: instrumentText,
          minimumSize: const Size(48, 48),
        ),
        onPressed: field.available
            ? () => _touch(() {
                if (selected) {
                  field.cancel();
                } else {
                  field.selectSpell(index);
                }
              })
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: compact ? 42 : 50,
              height: compact ? 42 : 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? instrumentElementColor(spell.magic)
                      : instrumentLine,
                  width: selected ? 2 : 1,
                ),
                color: selected ? instrumentRaised : Colors.transparent,
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: instrumentElementColor(spell.magic)
                              .withAlpha(30),
                          spreadRadius: 3,
                        ),
                      ]
                    : null,
              ),
              padding: const EdgeInsets.all(5),
              child: ElementGlyph(spell.magic, size: compact ? 27 : 36),
            ),
            const SizedBox(height: 4),
            Text(
              title(spell.magic.name),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Alegreya',
                fontSize: 20,
                height: 1.05,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '${title(spell.form.name)} · ${spell.cost}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                height: 1.15,
                color: instrumentMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _board(LabState s) => ClipRect(
    child: LayoutBuilder(
      builder: (context, box) {
        final layout = game.layoutFor(box.maxWidth, box.maxHeight);
        return Stack(
          children: [
            Positioned.fill(
              child: Listener(
                onPointerDown: (event) {
                  _pointers.add(event.pointer);
                  if (_pointers.length == 1) {
                    _consumeWorldTap = field.walking;
                    _gestureConsumed = false;
                  } else {
                    _gestureConsumed = true;
                    _consumeWorldTap = true;
                    field.stopWalking();
                  }
                  if (field.walking) {
                    field.stopWalking(message: 'Walking stopped.');
                  }
                },
                onPointerUp: (event) => _pointers.remove(event.pointer),
                onPointerCancel: (event) {
                  _pointers.remove(event.pointer);
                  _gestureConsumed = true;
                  _consumeWorldTap = true;
                  field.stopWalking();
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) {
                    if (_gestureConsumed) return;
                    _selectTile(
                      game
                          .layoutFor(box.maxWidth, box.maxHeight)
                          .cellAt(details.localPosition),
                    );
                  },
                  onLongPressStart: (details) {
                    if (_gestureConsumed) return;
                    _consumeWorldTap = true;
                    field.stopWalking();
                    field.inspect(
                      game
                          .layoutFor(box.maxWidth, box.maxHeight)
                          .cellAt(details.localPosition),
                    );
                  },
                  onScaleStart: (details) {
                    _gestureZoom = game.zoom;
                    _gestureScale = 1;
                    _scalePointers = details.pointerCount;
                  },
                  onScaleUpdate: (details) {
                    if (details.focalPointDelta.distanceSquared == 0 &&
                        details.scale == 1) {
                      return;
                    }
                    _gestureConsumed = true;
                    _consumeWorldTap = true;
                    field.stopWalking();
                    game.panBy(details.focalPointDelta);
                    if (_scalePointers != details.pointerCount) {
                      _scalePointers = details.pointerCount;
                      _gestureZoom = game.zoom;
                      _gestureScale = details.scale;
                    }
                    game.zoomAt(
                      (_gestureZoom * details.scale / _gestureScale).clamp(
                        .75,
                        1.75,
                      ),
                      details.localFocalPoint,
                    );
                    setState(() {});
                  },
                  child: GameWidget<LabGame>(
                    game: game,
                    focusNode: boardKeys,
                    autofocus: false,
                    loadingBuilder: (_) =>
                        const Center(child: CircularProgressIndicator()),
                    errorBuilder: (_, error) => Center(
                      child: _hudSurface(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: FilledButton(
                            onPressed: game.retryAssets,
                            child: const Text('Retry artwork'),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            for (final cell in s.tiles.keys)
              if ((game.viewRegion ?? Offset.zero & box.biggest).contains(
                layout.rect(cell).center,
              ))
                Positioned.fromRect(
                  rect: layout.rect(cell),
                  child: Semantics(
                    button: true,
                    label: '${describeCell(s, cell)}. Cell $cell',
                    onTap: () => _selectTile(cell),
                    child: const IgnorePointer(child: SizedBox.expand()),
                  ),
                ),
            if (game.assetError != null)
              Positioned.fill(
                child: ColoredBox(
                  color: instrumentBase,
                  child: SafeArea(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'The field artwork could not be loaded.',
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              autofocus: true,
                              focusNode: artworkKeys,
                              onPressed: game.retryAssets,
                              child: const Text('Retry artwork'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (s.outcome != Outcome.exploring && !session.busy)
              Positioned.fill(
                child: ColoredBox(
                  color: instrumentBase.withAlpha(220),
                  child: SafeArea(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: _result(s),
                      ),
                    ),
                  ),
                ),
              ),
            if (session.recoveryRequired)
              Positioned.fill(
                child: ColoredBox(
                  color: instrumentBase.withAlpha(245),
                  child: SafeArea(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: _recovery(),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );

  Widget _result(LabState s) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 420),
    child: AtlasPanel(
      raised: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            s.outcome == Outcome.success
                ? Icons.eco_outlined
                : Icons.history_edu_outlined,
            size: 42,
            color: instrumentBrass,
          ),
          const SizedBox(height: 12),
          Text(
            s.outcome == Outcome.success
                ? (s.clearThreat ? 'Threat cleared' : 'Finding secured')
                : s.outcome == Outcome.defeat
                ? 'Defeat'
                : 'Specimen lost',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 10),
          Text(
            s.events.isEmpty ? 'Try another possibility.' : s.events.last,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Text(
            '${s.observations.length} observations · ${s.step} ${widget.training ? 'action cycles' : 'shared steps'}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: instrumentMuted),
          ),
          const SizedBox(height: 18),
          FilledButton(
            autofocus: true,
            onPressed: _restart,
            child: const Text('Try again'),
          ),
          TextButton(
            onPressed: widget.training
                ? _returnToMenu
                : () => setState(() => page = AtlasPage.studies),
            child: Text(widget.training ? 'Main menu' : 'Choose a study'),
          ),
          TextButton(
            onPressed: _journal,
            child: const Text('Read observations'),
          ),
        ],
      ),
    ),
  );

  Widget _recovery() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        session.error ??
            (widget.training
                ? 'The saved annex needs attention.'
                : 'The saved study needs attention.'),
        style: const TextStyle(color: instrumentBrass),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        autofocus: true,
        focusNode: recoveryKeys,
        onPressed: session.busy ? null : _loadSession,
        child: Text(
          widget.training ? 'Retry saved annex' : 'Retry saved study',
        ),
      ),
      if (widget.training)
        OutlinedButton(
          onPressed: session.busy
              ? null
              : () async {
                  if (!await _confirmReplace('Replace the saved annex?') ||
                      !mounted) {
                    return;
                  }
                  _afterSetup(await session.startTraining());
                },
          child: const Text('Start a new annex'),
        ),
      TextButton(
        onPressed: session.busy
            ? null
            : () async {
                await session.practiceWithoutSaving();
                if (widget.training && session.state == null) {
                  await session.startTraining();
                }
                if (mounted) {
                  setState(
                    () => page = widget.training
                        ? AtlasPage.play
                        : AtlasPage.studies,
                  );
                }
              },
        child: const Text('Use temporary unsaved practice'),
      ),
    ],
  );

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _padTimer?.cancel();
    field.removeListener(_changed);
    field.dispose();
    session.dispose();
    preferences.removeListener(_rebuild);
    preferences.dispose();
    widget.platform.dispose();
    keys.dispose();
    boardKeys.dispose();
    recoveryKeys.dispose();
    artworkKeys.dispose();
    super.dispose();
  }
}
