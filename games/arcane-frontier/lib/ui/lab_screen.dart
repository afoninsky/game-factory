import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide Form, Intent;
import 'package:flutter/services.dart';

import '../game/fixtures.dart';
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

class ArcaneFrontierApp extends StatelessWidget {
  const ArcaneFrontierApp({super.key, this.store, this.platform});
  final SaveStore? store;
  final PresentationPlatform? platform;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Arcane Frontier · Field Atlas',
    theme: atlasTheme(),
    home: LaboratoryScreen(
      store: store ?? const DeviceSaveStore(),
      platform:
          platform ?? (store == null ? DevicePresentation() : SilentPlatform()),
    ),
  );
}

class LaboratoryScreen extends StatefulWidget {
  const LaboratoryScreen({
    super.key,
    required this.store,
    required this.platform,
  });
  final SaveStore store;
  final PresentationPlatform platform;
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    session = LabSession(widget.store);
    preferences = AtlasPreferences(widget.platform)..addListener(_rebuild);
    field = FieldController(session, preferences)
      ..presentationReady = false
      ..addListener(_changed);
    game = LabGame(session, _selectTile);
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
    unawaited(session.load());
    unawaited(preferences.load());
    _padTimer = Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _pollPad(),
    );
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
    final s = session.state;
    if (s != null) {
      final key = '${s.runId}:${s.step}';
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

  void _action(AtlasAction action) {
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
        } else if (page != AtlasPage.landing) {
          setState(() => page = AtlasPage.landing);
        }
      }
      return;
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
        unawaited(_settings());
      case AtlasAction.palette:
        unawaited(_palette());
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
      field.selectSpell(digit);
      return KeyEventResult.handled;
    }
    final action = map[event.logicalKey];
    if (action == null) return KeyEventResult.ignored;
    _action(action);
    return KeyEventResult.handled;
  }

  void _touch(VoidCallback action) {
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
        builder: (sheetContext) => FocusTraversalGroup(
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * .92,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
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
                const Divider(height: 1),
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
              content: const Text(
                'Your current study will restart. Its resources and observations will be reset.',
              ),
              actions: [
                TextButton(
                  autofocus: true,
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('Keep study'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Replace study'),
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
              style: const TextStyle(color: atlasCopper),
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
          const Icon(Icons.explore_outlined, size: 64, color: atlasCopper),
          const SizedBox(height: 24),
          Text(
            'Think freely.\nAct deliberately.',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 18),
          const Text(
            'Tap a tile to walk there, including diagonally. Select a spell, then tap a marked tile to cast. Inspect is free; Interact acts on the tile beneath you. Every movement step, cast, interaction and Wait advances the world together. Tap again or Stop to interrupt walking.',
          ),
          const SizedBox(height: 18),
          Text(
            session.state == null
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

  Future<void> _journal() => _sheet<void>(
    'Field journal',
    (c) => ListView(
      padding: const EdgeInsets.all(22),
      children: [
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
                  const Icon(Icons.eco_outlined, color: atlasCopper),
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
            subtitle: Text('${spell.cost} focus · prepared for this study'),
          ),
        const Text(
          'Change your repertoire when preparing a new study. Your current observations belong to this attempt.',
        ),
        const SizedBox(height: 24),
        const Eyebrow('Basic directions'),
        const SizedBox(height: 10),
        const Text(
          'Walk onto the specimen, select Interact, then tap your tile to collect it. Carry it to the entrance and repeat to return it. Thinking, aiming and inspection do not advance time.',
        ),
        const SizedBox(height: 12),
        Text(
          _usingController
              ? '${_glyph('A', '×', 'South')} confirms · ${_glyph('B', '○', 'East')} cancels · X inspects · Y waits. RT enters aim and casts on a fresh press.'
              : 'Tap a tile to walk in any of eight directions. Select a spell, then tap a marked tile to cast. Inspect and Interact also select a tile. Tap again or Stop to interrupt walking. Keyboard: WASD/arrows, R aim, Enter confirm, E interact, Space wait, I inspect, J journal.',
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
        Text(studyHint(session.state!.fixture).replaceAll('Observe', 'Wait')),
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
          'Inspection is free. Published intentions describe the next shared step.',
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Return to the field'),
        ),
      ],
    ),
  ).then((_) {});

  Future<void> _settings() => _sheet<void>(
    'Settings & field guide',
    (c) => AnimatedBuilder(
      animation: preferences,
      builder: (c, _) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sound'),
            subtitle: const Text('Spell, movement and interface sounds'),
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
            subtitle: const Text('Clear state highlights with calmer movement'),
            value: preferences.reducedMotion,
            onChanged: (v) {
              preferences.reducedMotion = v;
              unawaited(preferences.save());
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Confirm movement'),
            subtitle: const Text(
              'Preview the route; tap its destination again to walk',
            ),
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
            subtitle: const Text('Exchange movement and action positions'),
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
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Return to the atlas'),
          ),
          if (session.state != null) ...[
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(c);
                unawaited(_restart());
              },
              child: const Text('Restart study'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(c);
                setState(() => page = AtlasPage.studies);
              },
              child: const Text('Choose another study'),
            ),
          ],
          TextButton(
            onPressed: () => _onboarding(),
            child: const Text('Read the introduction'),
          ),
          const SizedBox(height: 18),
          const Text(
            'Arcane Frontier · Field Atlas\nA collection of fixed field studies.',
            style: TextStyle(color: atlasMuted),
          ),
          TextButton(
            onPressed: () {
              showLicensePage(context: c, applicationName: 'Arcane Frontier');
            },
            child: const Text('Licenses'),
          ),
        ],
      ),
    ),
  ).then((_) {});

  String _glyph(String xbox, String playStation, String generic) {
    final family = preferences.glyphs == 'Auto'
        ? ((_controllerId?.toLowerCase().contains('playstation') ?? false) ||
                  (_controllerId?.toLowerCase().contains('sony') ?? false) ||
                  (_controllerId?.toLowerCase().contains('dualsense') ?? false)
              ? 'PlayStation'
              : 'Xbox')
        : preferences.glyphs;
    return family == 'PlayStation'
        ? playStation
        : family == 'Positions'
        ? generic
        : xbox;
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
          const Eyebrow('Arcane Frontier · volume I'),
          const SizedBox(height: 18),
          Text(
            'The Field\nAtlas',
            style: Theme.of(context).textTheme.displayLarge
                ?.copyWith(fontSize: wide ? 76 : 48),
          ),
          const SizedBox(height: 14),
          Container(width: 62, height: 2, color: atlasCopper),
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
                color: const Color(0xffe0ddc2),
                border: Border.all(color: atlasLine),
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
                style: TextStyle(color: atlasMuted),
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
                    style: TextStyle(color: atlasMuted),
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
    color: atlasRaised,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: atlasLine),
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
                    color: atlasCopper,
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
                style: const TextStyle(color: atlasMuted),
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
    _touch(() => unawaited(field.selectCell(cell)));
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
      final s = session.state!, pane = _playPane(box.biggest);
      final compact = pane.height < 520 && pane.width >= 520;
      final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
      final kitHeight = compact ? 116.0 : 178.0;
      game.viewRegion = Rect.fromLTRB(
        pane.left + 10,
        pane.top + 82,
        pane.right - 10,
        math.max(pane.top + 180, pane.bottom - kitHeight),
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
              top: pane.top + 10,
              left: pane.left + 12,
              right: box.maxWidth - pane.right + 12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _hudSurface(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _resource(
                            Icons.favorite,
                            '${s.hero.hp}',
                            atlasCopper,
                            'Health ${s.hero.hp}',
                          ),
                          const SizedBox(width: 12),
                          _resource(
                            Icons.diamond_outlined,
                            '${s.focus}',
                            elementColor(Magic.cold),
                            'Focus ${s.focus}',
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  _hudIcon(
                    'Field journal',
                    Icons.auto_stories_outlined,
                    _journal,
                  ),
                  const SizedBox(width: 6),
                  _hudIcon('Pause and settings', Icons.menu, _settings),
                ],
              ),
            ),
            Positioned(
              left: pane.left + 12,
              top: pane.top + (largeText ? 66 : 58),
              child: IgnorePointer(
                child: Text(
                  session.temporary ? 'UNSAVED PRACTICE' : 'THE GLASSHOUSE',
                  style: const TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.6,
                    color: atlasRaised,
                    shadows: [Shadow(color: atlasInk, blurRadius: 5)],
                  ),
                ),
              ),
            ),
            Positioned(
              left: pane.left + 12,
              right: box.maxWidth - pane.right + 12,
              bottom: box.maxHeight - pane.bottom + 10,
              child: Align(
                alignment: preferences.leftHanded
                    ? Alignment.bottomLeft
                    : Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: compact ? 620 : 370),
                  child: _fieldKit(s, compact: compact, largeText: largeText),
                ),
              ),
            ),
          ],
        ],
      );
    },
  );

  Widget _hudSurface({required Widget child, bool dark = false}) => Material(
    color: dark ? atlasInk.withAlpha(240) : atlasRaised.withAlpha(245),
    elevation: 4,
    shadowColor: Colors.black.withAlpha(90),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: dark ? atlasMuted : atlasLine, width: .8),
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );

  Widget _hudIcon(String label, IconData icon, VoidCallback? action) =>
      _hudSurface(
        child: AtlasIconButton(
          tooltip: label,
          onPressed: action,
          icon: Icon(icon, size: 22),
          style: IconButton.styleFrom(
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      );

  Widget _resource(IconData icon, String value, Color color, String label) =>
      Semantics(
        label: label,
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 5),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );

  Widget _fieldKit(
    LabState s, {
    required bool compact,
    required bool largeText,
  }) {
    final enabled = field.available;
    final status =
        session.error ??
        field.notice ??
        (field.walking
            ? 'Walking · tap the world or Stop to interrupt'
            : field.mode == FieldMode.aim
            ? '${field.spell!.name} · ${field.spell!.cost} focus · tap a marked tile'
            : field.mode == FieldMode.inspect
            ? 'Inspect · tap a tile, or read its detail'
            : field.mode == FieldMode.interact
            ? 'Interact · tap the tile beneath you'
            : s.step == 0
            ? 'Tap a tile to walk · select a spell to experiment'
            : 'Tap a tile to walk');
    final spells = Row(
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _spellButton(
              s.prepared[i],
              i,
              compact: compact || largeText,
            ),
          ),
        ],
      ],
    );
    final tools = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _hudIcon(
          field.mode == FieldMode.explore ? 'Inspect' : 'Cancel selection',
          field.mode == FieldMode.explore ? Icons.search : Icons.close,
          enabled
              ? () => _touch(() {
                  if (field.mode == FieldMode.explore) {
                    field.inspect(s.hero.cell);
                  } else {
                    field.cancel();
                  }
                })
              : null,
        ),
        const SizedBox(width: 6),
        if (field.walking)
          _hudIcon(
            'Stop walking',
            Icons.stop_rounded,
            () => _touch(() => field.stopWalking(message: 'Walking stopped.')),
          )
        else
          _hudIcon(
            'Interact',
            Icons.front_hand_outlined,
            enabled ? () => _touch(field.selectInteract) : null,
          ),
        const SizedBox(width: 6),
        _hudIcon(
          'Wait one step',
          Icons.hourglass_bottom,
          field.active && field.mode == FieldMode.explore
              ? () => _touch(() => field.handle(AtlasAction.wait))
              : null,
        ),
        const SizedBox(width: 6),
        _hudIcon('Recenter view', Icons.center_focus_strong, () {
          field.stopWalking();
          game.recenter();
          setState(() {});
        }),
        if (field.mode == FieldMode.inspect) ...[
          const SizedBox(width: 6),
          _hudIcon('Read tile detail', Icons.notes, _inspectionDetail),
        ],
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: _hudSurface(
            dark: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                status,
                textAlign: TextAlign.center,
                maxLines: largeText ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.2,
                  color: atlasRaised,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (compact)
          Row(
            children: [
              Expanded(child: spells),
              const SizedBox(width: 10),
              tools,
            ],
          )
        else ...[
          spells,
          const SizedBox(height: 8),
          tools,
        ],
      ],
    );
  }

  Widget _spellButton(Spell spell, int index, {required bool compact}) {
    final selected = field.mode == FieldMode.aim && field.spellIndex == index;
    final color = elementColor(spell.magic);
    return Semantics(
      selected: selected,
      child: _hudSurface(
        child: OutlinedButton(
          key: ValueKey('spell-$index'),
          style: OutlinedButton.styleFrom(
            minimumSize: Size(48, compact ? 52 : 64),
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
            backgroundColor: selected
                ? color.withAlpha(30)
                : Colors.transparent,
            side: BorderSide(
              color: selected ? color : Colors.transparent,
              width: 2,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: field.available
              ? () => _touch(() {
                  if (selected) {
                    field.cancel();
                  } else {
                    game.recenter();
                    field.selectSpell(index);
                  }
                })
              : null,
          child: compact
              ? AtlasTooltip(
                  message: '${spell.name} · ${spell.cost} focus',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ElementGlyph(spell.magic, size: 24),
                      const SizedBox(width: 4),
                      Text(
                        spell.form == Form.touch ? 'I' : 'III',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ElementGlyph(spell.magic, size: 24),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            title(spell.magic.name),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${title(spell.form.name)} · ${spell.cost}',
                      style: const TextStyle(fontSize: 12, color: atlasMuted),
                    ),
                  ],
                ),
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
                onPointerDown: (_) {
                  _consumeWorldTap = field.walking;
                  if (field.walking) {
                    field.stopWalking(message: 'Walking stopped.');
                  }
                },
                onPointerCancel: (_) => field.stopWalking(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) => _selectTile(
                    game
                        .layoutFor(box.maxWidth, box.maxHeight)
                        .cellAt(details.localPosition),
                  ),
                  onLongPressStart: (details) {
                    _consumeWorldTap = true;
                    field.inspect(
                      game
                          .layoutFor(box.maxWidth, box.maxHeight)
                          .cellAt(details.localPosition),
                    );
                  },
                  onPanStart: (_) => field.stopWalking(),
                  onPanUpdate: (details) {
                    game.panBy(details.delta);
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
                  color: atlasPaper,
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
                  color: atlasPaper.withAlpha(220),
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
                  color: atlasPaper.withAlpha(245),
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
            color: atlasCopper,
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
            '${s.observations.length} observations · ${s.step} shared steps',
            textAlign: TextAlign.center,
            style: const TextStyle(color: atlasMuted),
          ),
          const SizedBox(height: 18),
          FilledButton(
            autofocus: true,
            onPressed: _restart,
            child: const Text('Try again'),
          ),
          TextButton(
            onPressed: () => setState(() => page = AtlasPage.studies),
            child: const Text('Choose a study'),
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
        session.error ?? 'The saved study needs attention.',
        style: const TextStyle(color: atlasCopper),
      ),
      const SizedBox(height: 12),
      OutlinedButton(
        autofocus: true,
        focusNode: recoveryKeys,
        onPressed: session.busy ? null : session.load,
        child: const Text('Retry saved study'),
      ),
      TextButton(
        onPressed: session.busy
            ? null
            : () async {
                await session.practiceWithoutSaving();
                if (mounted && session.state == null) {
                  setState(() => page = AtlasPage.studies);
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
