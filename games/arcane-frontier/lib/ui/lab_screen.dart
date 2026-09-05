import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide Form, Intent;
import 'package:flutter/services.dart';

import '../game/fixtures.dart';
import '../game/laboratory.dart';
import '../game/lab_game.dart';
import '../platform/save_store.dart';
import '../session.dart';

class ArcaneFrontierApp extends StatelessWidget {
  const ArcaneFrontierApp({super.key, this.store});
  final SaveStore? store;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Arcane Frontier',
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ink,
      colorScheme: const ColorScheme.dark(
        primary: gold,
        secondary: Color(0xFF9CC6B2),
        surface: Color(0xFF20372C),
        onSurface: parchment,
        error: Color(0xFFFFB49D),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w500,
          letterSpacing: -1.2,
          color: parchment,
        ),
        headlineSmall: TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w500,
          color: parchment,
        ),
        bodyMedium: TextStyle(fontSize: 15, height: 1.4, color: parchment),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
    ),
    home: LaboratoryScreen(store: store ?? const DeviceSaveStore()),
  );
}

class LaboratoryScreen extends StatefulWidget {
  const LaboratoryScreen({super.key, required this.store});
  final SaveStore store;
  @override
  State<LaboratoryScreen> createState() => _LaboratoryScreenState();
}

class _LaboratoryScreenState extends State<LaboratoryScreen> {
  late final LabSession session;
  late final LabGame game;
  final keys = FocusNode();
  final boardKeys = FocusNode();
  bool library = true, loaded = false, inspecting = false;
  Intent? planned;
  Spell? selectedSpell;
  Cell? inspected;
  String? notice;
  String stateKey = '';
  @override
  void initState() {
    super.initState();
    session = LabSession(widget.store)..addListener(_changed);
    game = LabGame(session, _select);
    unawaited(session.load());
  }

  void _changed() {
    if (!mounted) return;
    setState(() {
      if (!loaded && !session.loading) {
        loaded = true;
        library = session.state == null;
      }
      if (session.state == null) library = true;
      final key = session.state == null
          ? ''
          : '${session.state!.runId}:${session.state!.step}';
      if (stateKey != key) {
        stateKey = key;
        planned = null;
        game.preview = null;
        notice = null;
      }
    });
  }

  @override
  void dispose() {
    session.removeListener(_changed);
    session.dispose();
    keys.dispose();
    boardKeys.dispose();
    super.dispose();
  }

  void _select(Cell cell) {
    final s = session.state;
    if (s == null || session.busy) return;
    if (inspecting) {
      setState(() {
        inspected = cell;
        game.inspected = cell;
        notice = null;
      });
      return;
    }
    final dx = cell.x - s.hero.cell.x, dy = cell.y - s.hero.cell.y;
    Direction? d;
    if (dx == 0 && dy != 0) d = dy < 0 ? Direction.north : Direction.south;
    if (dy == 0 && dx != 0) d = dx < 0 ? Direction.west : Direction.east;
    if (d == null ||
        (selectedSpell == null && s.hero.cell.distance(cell) != 1) ||
        (selectedSpell != null &&
            !footprint(s, selectedSpell!, d).contains(cell))) {
      setState(
        () => notice = selectedSpell == null
            ? 'Choose an adjacent cell, then confirm your move.'
            : 'Choose a marked cell in a cardinal direction.',
      );
      return;
    }
    _plan(d);
  }

  void _inspect(Cell cell) {
    if (session.busy) return;
    setState(() {
      inspecting = true;
      inspected = cell;
      game.inspected = cell;
      planned = null;
      game.preview = null;
      notice = null;
    });
  }

  void _plan(Direction d) {
    if (session.busy || session.state?.outcome != Outcome.exploring) return;
    setState(() {
      inspecting = false;
      game.inspected = null;
      notice = null;
      planned = Intent(
        selectedSpell == null ? ActionKind.move : ActionKind.cast,
        direction: d,
        spell: selectedSpell,
      );
      game.preview = planned;
    });
    keys.requestFocus();
  }

  Future<void> _commit(Intent intent) async {
    await session.commit(
      intent,
      animation: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 240),
    );
    if (mounted) keys.requestFocus();
  }

  Future<void> _prepare(Study study) async {
    final spells = List<Spell>.of(study.spells);
    final chosen = await showModalBottomSheet<List<Spell>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    study.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Prepare three spells. Your repertoire stays fixed until you restart this study.',
                  ),
                  const SizedBox(height: 16),
                  for (final spell in Spell.all)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(spell.name),
                      subtitle: Text(
                        '${spell.cost} focus · ${spell.form == Form.touch ? 'one adjacent cell' : 'three cells in a line'}',
                      ),
                      secondary: Icon(
                        _icon(spell.magic),
                        color: magicColor(spell.magic),
                      ),
                      value: spells.contains(spell),
                      onChanged: (value) => update(() {
                        if (value == true && spells.length < 3) {
                          spells.add(spell);
                        } else if (value == false) {
                          spells.remove(spell);
                        }
                      }),
                    ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: spells.length == 3
                          ? () => Navigator.pop(context, spells)
                          : null,
                      child: Text('Begin study · ${spells.length}/3 prepared'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    if (await session.start(study, chosen) && mounted) {
      setState(() {
        library = false;
        selectedSpell = null;
        inspecting = false;
        inspected = null;
        game.inspected = null;
      });
    }
  }

  Future<void> _restart() async {
    final s = session.state!;
    if (await session.start(
          studies.firstWhere((e) => e.id == s.fixture),
          s.prepared,
        ) &&
        mounted) {
      setState(() {
        selectedSpell = null;
        planned = null;
        inspecting = false;
        inspected = null;
        game.inspected = null;
      });
    }
  }

  void _journal() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Field notes',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Choose an action, inspect its reach, then commit. Everyone shares that step. Thinking, inspection, and these notes leave the world still.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'A successful push interrupts. A blocked push does not. Heat and strikes land on marked cells after movement; a dying creature can still finish its committed strike.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Collect the sample while standing on it, then return it to the entrance ring. Fire can destroy it even while carried. In the defender studies, clear the threat instead.',
                ),
                const SizedBox(height: 20),
                Text(
                  'Observed in this study',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (session.state?.observations.isEmpty ?? true)
                  const Text('Your experiments will leave observations here.'),
                for (final note in session.state?.observations ?? <String>{})
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text('• $note'),
                  ),
                const SizedBox(height: 8),
                const Text(
                  'Arrows choose a direction. Enter confirms. Space observes. Escape cancels. This resettable laboratory grants no permanent rewards.',
                  style: TextStyle(color: Color(0xFFB2BEAA)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyRepeatEvent &&
        {
          LogicalKeyboardKey.space,
          LogicalKeyboardKey.enter,
          LogicalKeyboardKey.arrowUp,
          LogicalKeyboardKey.arrowDown,
          LogicalKeyboardKey.arrowLeft,
          LogicalKeyboardKey.arrowRight,
        }.contains(event.logicalKey)) {
      return KeyEventResult.handled;
    }
    if (!keys.hasPrimaryFocus && !boardKeys.hasPrimaryFocus) {
      return KeyEventResult.ignored;
    }
    if (event is! KeyDownEvent || library || session.busy) {
      return KeyEventResult.ignored;
    }
    final map = {
      LogicalKeyboardKey.arrowUp: Direction.north,
      LogicalKeyboardKey.arrowRight: Direction.east,
      LogicalKeyboardKey.arrowDown: Direction.south,
      LogicalKeyboardKey.arrowLeft: Direction.west,
    };
    if (map.containsKey(event.logicalKey)) {
      _plan(map[event.logicalKey]!);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter && planned != null) {
      unawaited(_commit(planned!));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.space) {
      unawaited(_commit(const Intent.wait()));
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      setState(() {
        planned = null;
        game.preview = null;
        inspecting = false;
        game.inspected = null;
      });
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    game.reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: SafeArea(
        child: Semantics(
          label: 'Arcane Frontier game ready',
          container: true,
          child: Focus(
            autofocus: true,
            focusNode: keys,
            onKeyEvent: _key,
            child: session.loading
                ? const Center(child: CircularProgressIndicator())
                : library
                ? _library(context)
                : _play(context),
          ),
        ),
      ),
    );
  }

  Widget _library(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 880),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 12),
          const Text(
            'ARCANE FRONTIER',
            style: TextStyle(
              color: gold,
              letterSpacing: 3,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'A little magic.\nA different possibility.',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: 16),
          const Text(
            'Small field studies in changing the world.\nObserve, experiment, and see what survives.',
            style: TextStyle(color: Color(0xFFBAC8B6), height: 1.6),
          ),
          const SizedBox(height: 18),
          const Text(
            'Start with the briar passage, then compare the two defender studies. Each has an optional experiment hint; you can choose any study immediately.',
          ),
          const SizedBox(height: 18),
          if (session.error != null) _error(),
          if (session.state != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: OutlinedButton.icon(
                onPressed: () => setState(() => library = false),
                icon: const Icon(Icons.history),
                label: const Text('Resume saved study'),
              ),
            ),
          for (var i = 0; i < studies.length; i++) _card(studies[i], i),
          const SizedBox(height: 16),
          const Text(
            'Private prototype · Fixed scenarios\nThe persistent, seed-generated world comes later.',
            style: TextStyle(
              color: Color(0xFFA8B8A5),
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      ),
    ),
  );
  Widget _card(Study study, int i) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Material(
      color: const Color(0xFF20372C),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: session.busy ? null : () => _prepare(study),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: gold.withAlpha(75)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '0${i + 1}',
                  style: const TextStyle(fontSize: 23, color: gold),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      study.subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFFB0C3AA),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      study.title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward_rounded, color: gold),
            ],
          ),
        ),
      ),
    ),
  );
  Widget _play(BuildContext context) {
    final s = session.state!,
        study = studies.firstWhere((e) => e.id == session.state!.fixture);
    return LayoutBuilder(
      builder: (context, constraints) {
        final header = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Field studies',
                  onPressed: session.busy
                      ? null
                      : () => setState(() => library = true),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const Expanded(
                  child: Text(
                    'FIELD STUDIES',
                    style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 2.5,
                      color: gold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Field notes and guidance',
                  onPressed: _journal,
                  icon: const Icon(Icons.auto_stories_outlined),
                ),
                IconButton(
                  tooltip: 'Restart this study',
                  onPressed: session.busy ? null : _restart,
                  icon: const Icon(Icons.restart_alt),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                study.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _stat(
                  Icons.favorite_outline,
                  '${s.hero.hp} health',
                  const Color(0xFFFFB5A4),
                ),
                _stat(
                  Icons.auto_awesome_outlined,
                  '${s.focus} focus',
                  const Color(0xFFAEDCE0),
                ),
                _stat(Icons.hourglass_empty, 'Step ${s.step}', gold),
              ],
            ),
            const SizedBox(height: 12),
          ],
        );
        if (constraints.maxWidth >= 900) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 390,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 16, 24),
                  children: [header, _controls(s, study)],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 24, 24, 24),
                  child: _board(s),
                ),
              ),
            ],
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            header,
            SizedBox(
              height: math.max(250, math.min(420, constraints.maxHeight * .43)),
              child: _board(s),
            ),
            const SizedBox(height: 16),
            _controls(s, study),
          ],
        );
      },
    );
  }

  Widget _board(LabState s) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: LayoutBuilder(
      builder: (context, box) {
        final layout = BoardLayout(s, box.maxWidth, box.maxHeight);
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onLongPressStart: (details) =>
                    _inspect(layout.cellAt(details.localPosition)),
                child: GameWidget<LabGame>(
                  game: game,
                  focusNode: boardKeys,
                  autofocus: false,
                ),
              ),
            ),
            for (final c in s.tiles.keys)
              Positioned.fromRect(
                rect: layout.rect(c),
                child: Semantics(
                  button: true,
                  label: '${_description(s, c)}. Cell ${c.x}, ${c.y}',
                  onTap: session.busy ? null : () => _select(c),
                  child: const IgnorePointer(child: SizedBox.expand()),
                ),
              ),
            Positioned(
              left: 12,
              bottom: 10,
              right: 12,
              child: IgnorePointer(
                child: Text(
                  session.busy
                      ? 'Resolving one shared step…'
                      : 'The world waits for your action',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFDFDFBE),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
  Widget _stat(IconData icon, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xFF20372C),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 13)),
      ],
    ),
  );
  Widget _controls(LabState s, Study study) {
    final active =
        s.outcome == Outcome.exploring &&
        !session.busy &&
        !session.recoveryRequired;
    final invalid = planned == null ? null : invalidReason(s, planned!);
    final interaction =
        invalidReason(s, const Intent(ActionKind.interact)) == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (s.outcome != Outcome.exploring) _outcome(s),
        if (session.error != null) _error(),
        if (session.recoveryRequired)
          TextButton(
            onPressed: session.load,
            child: const Text('Reload saved study'),
          ),
        Text(
          s.clearThreat
              ? study.prompt
              : s.sample == SampleStatus.carried
              ? 'Sample carried · Return to the entrance ring.'
              : 'Find the sample, collect it, and bring it back.',
          style: const TextStyle(color: Color(0xFFC4CFBA), fontSize: 13),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.lightbulb_outline, size: 18),
            label: const Text('Experiment hint'),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('A starting experiment'),
                content: Text(studyHint(study.id)),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Try my own plan'),
                  ),
                ],
              ),
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Move'),
              avatar: const Icon(Icons.near_me_outlined, size: 17),
              selected: selectedSpell == null && !inspecting,
              onSelected: active
                  ? (_) => setState(() {
                      selectedSpell = null;
                      keys.requestFocus();
                      inspecting = false;
                      planned = null;
                      game.preview = null;
                      game.inspected = null;
                    })
                  : null,
            ),
            ChoiceChip(
              label: const Text('Inspect · free'),
              avatar: const Icon(Icons.search, size: 17),
              selected: inspecting,
              onSelected: (_) => setState(() {
                inspecting = true;
                planned = null;
                game.preview = null;
                notice = 'Choose a cell to inspect. No time passes.';
              }),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final spell in s.prepared)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 4,
                      ),
                      backgroundColor: selectedSpell == spell && !inspecting
                          ? magicColor(spell.magic).withAlpha(24)
                          : null,
                      side: BorderSide(
                        color: selectedSpell == spell && !inspecting
                            ? magicColor(spell.magic)
                            : const Color(0xFF52604B),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: active
                        ? () => setState(() {
                            selectedSpell = spell;
                            keys.requestFocus();
                            inspecting = false;
                            planned = null;
                            game.preview = null;
                            game.inspected = null;
                            notice = 'Choose a direction or target cell.';
                          })
                        : null,
                    child: Column(
                      children: [
                        Icon(
                          _icon(spell.magic),
                          color: magicColor(spell.magic),
                          size: 23,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          title(spell.magic.name),
                          style: TextStyle(color: magicColor(spell.magic)),
                        ),
                        Text(
                          '${title(spell.form.name)} · ${spell.cost}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: parchment,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final d in [
              Direction.west,
              Direction.north,
              Direction.south,
              Direction.east,
            ])
              IconButton(
                tooltip: 'Aim ${d.name}',
                onPressed: active ? () => _plan(d) : null,
                icon: Icon(switch (d) {
                  Direction.west => Icons.arrow_back,
                  Direction.north => Icons.arrow_upward,
                  Direction.south => Icons.arrow_downward,
                  Direction.east => Icons.arrow_forward,
                }),
              ),
          ],
        ),
        if (inspecting && inspected != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _description(s, inspected!),
              style: const TextStyle(color: Color(0xFFD0D9C2)),
            ),
          ),
        if (notice != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              notice!,
              style: const TextStyle(fontSize: 13, color: Color(0xFFC7D2BD)),
            ),
          ),
        if (planned != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                invalid ?? _previewDescription(s, planned!),
                style: TextStyle(
                  fontSize: 13,
                  color: invalid == null ? parchment : const Color(0xFFFFBEA6),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: active && invalid == null
                    ? () => _commit(planned!)
                    : null,
                icon: const Icon(Icons.check),
                label: Text(
                  planned!.kind == ActionKind.cast
                      ? 'Commit spell'
                      : 'Confirm move',
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: active ? () => _commit(const Intent.wait()) : null,
                icon: const Icon(Icons.visibility_outlined, size: 19),
                label: const Text('Observe'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: active && interaction
                    ? () => _commit(const Intent(ActionKind.interact))
                    : null,
                icon: const Icon(Icons.inventory_2_outlined, size: 19),
                label: Text(
                  s.sample == SampleStatus.carried ? 'Return' : 'Collect',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1C3228),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              s.events.join('\n'),
              style: const TextStyle(
                fontSize: 13,
                height: 1.5,
                color: Color(0xFFD0D8BF),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Observation advances one step. Inspection and notes are free.',
          style: TextStyle(fontSize: 11, color: Color(0xFFABBAA3)),
        ),
      ],
    );
  }

  Widget _error() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Semantics(
      liveRegion: true,
      child: Text(
        session.error!,
        style: const TextStyle(color: Color(0xFFFFBAA2), height: 1.4),
      ),
    ),
  );
  Widget _outcome(LabState s) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: s.outcome == Outcome.success
            ? const Color(0xFF2E4934)
            : const Color(0xFF493B2E),
        border: Border.all(color: gold.withAlpha(80)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.outcome == Outcome.success
                ? s.clearThreat
                      ? 'Threat cleared'
                      : 'Finding secured'
                : s.outcome == Outcome.defeat
                ? 'A lesson in consequence'
                : 'The finding was lost',
            style: const TextStyle(fontSize: 23, color: parchment),
          ),
          const SizedBox(height: 8),
          Text(
            s.outcome == Outcome.success
                ? 'What would you try differently with another repertoire?'
                : 'Your next attempt can use what you just observed.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: session.busy ? null : _restart,
                child: const Text('Try again'),
              ),
              OutlinedButton(
                onPressed: session.busy
                    ? null
                    : () => setState(() => library = true),
                child: const Text('Choose a study'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
  String _description(LabState s, Cell c) {
    final material = switch (s.at(c)) {
      Terrain.ground => 'Dry ground',
      Terrain.wall => 'Solid stone',
      Terrain.water => 'Floodwater · 1 damage per occupied step',
      Terrain.ice => 'Ice · safe passage',
      Terrain.fuel => 'Dry ground litter · combustible',
      Terrain.roots => 'Rooted overgrowth · blocks movement',
      Terrain.fire => 'Fire · ${s.fire[c]} active phases remaining',
      Terrain.spent => 'Spent fuel · safe passage',
    };
    final a = s.occupant(c);
    final person = a == null
        ? ''
        : a.id == 'hero'
        ? '\nYou · ${a.hp} health'
        : '\n${a.behavior == Behavior.walker ? 'Walker' : 'Defender'} · ${a.hp} health · ${a.intent.kind == ActionKind.strike
              ? 'Strike at ${a.intent.target} next step'
              : a.intent.kind == ActionKind.move
              ? 'Move ${a.intent.direction!.name} next step'
              : 'Wait next step'}';
    return '$material$person${s.sampleCell == c ? '\nFragile sample' : ''}${s.entrance == c ? '\nEntrance and return point' : ''}';
  }

  String _previewDescription(LabState s, Intent intent) {
    final description =
        '${intent.spell?.name ?? 'Move'} ${intent.direction!.name} · One shared step${intent.spell == null ? '' : ' · ${intent.spell!.cost} focus'}';
    if (intent.spell?.magic != Magic.force) return description;
    final cells = footprint(s, intent.spell!, intent.direction!);
    final targets = s.creatures.where((a) => cells.contains(a.cell));
    if (targets.isEmpty) {
      return '$description\nNo creature in the marked cells.';
    }
    return '$description\n${targets.map((a) {
      final dest = a.cell.toward(intent.direction!);
      return walkable(s.at(dest)) && s.occupant(dest) == null ? 'Push from ${a.cell} to $dest; interrupts the committed action.' : 'Push at ${a.cell} is blocked; its committed action continues.';
    }).join('\n')}';
  }

  IconData _icon(Magic m) => switch (m) {
    Magic.heat => Icons.local_fire_department_outlined,
    Magic.cold => Icons.ac_unit,
    Magic.force => Icons.air,
  };
}
