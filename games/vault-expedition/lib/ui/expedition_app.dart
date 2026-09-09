import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart' hide Ink;
import 'package:flutter/services.dart';

import '../model/knellburrow_game.dart';
import '../platform/game_services.dart';
import '../rendering/dungeon_scene.dart';
import 'palette.dart';

class VaultExpeditionApp extends StatelessWidget {
  const VaultExpeditionApp({super.key, this.services, this.initialSeed});
  final GameServices? services;
  final int? initialSeed;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Knellburrow',
    debugShowCheckedModeBanner: false,
    theme: Ink.theme,
    home: ExpeditionHome(services: services, initialSeed: initialSeed),
  );
}

class ExpeditionHome extends StatefulWidget {
  const ExpeditionHome({super.key, this.services, this.initialSeed});
  final GameServices? services;
  final int? initialSeed;
  @override
  State<ExpeditionHome> createState() => _ExpeditionHomeState();
}

enum _Screen { home, playing, paused }

class _ExpeditionHomeState extends State<ExpeditionHome>
    with WidgetsBindingObserver {
  late final GameServices services = widget.services ?? createGameServices();
  final FocusNode _keys = FocusNode(debugLabel: 'Expedition controls');
  KnellburrowGame? _run;
  DungeonScene? _scene;
  _Screen _screen = _Screen.home;
  bool _loaded = false,
      _sound = true,
      _music = true,
      _haptics = true,
      _reduced = false;
  bool _taught = false, _recorded = false, _saveFailed = false;
  int _best = 0, _runs = 0, _wins = 0;
  String? _notice;
  String _inspection = '';
  Future<void> _writes = Future<void>.value();
  bool get _active =>
      _run != null &&
      (_run!.status == RunStatus.playing ||
          _run!.status == RunStatus.choosingUpgrade);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final raw = await services.load();
      if (raw != null) {
        final data = jsonDecode(raw) as Map<String, dynamic>;
        if (data['schema'] != 1) throw const FormatException('Unknown save');
        final settings = data['settings'] as Map<String, dynamic>;
        _sound = settings['sound'] as bool;
        _music = settings['music'] as bool;
        _haptics = settings['haptics'] as bool;
        _reduced = settings['reduced'] as bool;
        _taught = data['taught'] as bool;
        _best = data['best'] as int;
        _runs = data['runs'] as int;
        _wins = data['wins'] as int;
        _recorded = data['recorded'] as bool;
        if (data['run'] != null) {
          _run = KnellburrowGame.fromJson(
            Map<String, Object?>.from(data['run'] as Map),
          );
        }
      }
    } on Object {
      _notice = 'The previous chart could not be restored. A new expedition is ready.';
      _run = null;
    }
    if (!mounted) {
      return;
    }
    setState(() => _loaded = true);
  }

  Future<void> _save() {
    final data = jsonEncode(<String, Object?>{
      'schema': 1,
      'settings': {
        'sound': _sound,
        'music': _music,
        'haptics': _haptics,
        'reduced': _reduced,
      },
      'taught': _taught,
      'best': _best,
      'runs': _runs,
      'wins': _wins,
      'recorded': _recorded,
      'run': _run?.toJson(),
    });
    _writes = _writes
        .then((_) async {
          final ok = await services.save(data);
          if (mounted && _saveFailed == ok) setState(() => _saveFailed = !ok);
        })
        .catchError((Object error) {
          if (mounted) setState(() => _saveFailed = true);
        });
    return _writes;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      if (_screen == _Screen.playing && _active) {
        setState(() => _screen = _Screen.paused);
      }
      _scene?.pauseEngine();
      unawaited(services.suspend());
      unawaited(_save());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _keys.dispose();
    _scene?.pauseEngine();
    unawaited(services.dispose());
    super.dispose();
  }

  void _playCue(String cue) {
    if (_sound) {
      unawaited(services.sound(cue));
    }
    if (_haptics && ['hurt', 'pulse', 'seal', 'win', 'loss'].contains(cue)) {
      unawaited(services.haptic());
    }
  }

  void _mix() => unawaited(
    services.music(
      _music,
      intensity: _run == null
          ? 0
          : (_run!.pressure / _run!.pressureThreshold).clamp(0, 1),
    ),
  );
  Future<void> _newRun([int? seed]) async {
    if (_active &&
        !await _confirm(
          'Leave this expedition?',
          'Your current survey will end. Its chart cannot be resumed.',
          'Leave and begin',
        )) {
      return;
    }
    if (!mounted) return;
    final selected =
        seed ?? widget.initialSeed ?? math.Random().nextInt(999999) + 1;
    _scene?.pauseEngine();
    setState(() {
      _run = KnellburrowGame.newRun(selected);
      _scene = DungeonScene(_run!)..reducedMotion = _reduced;
      _screen = _Screen.playing;
      _recorded = false;
      _inspection = '';
    });
    _mix();
    _playCue('seal');
    _focusControls();
    unawaited(_save());
    if (!_taught) {
      await _guide();
      _taught = true;
      unawaited(_save());
    }
  }

  void _focusControls() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _screen == _Screen.playing) _keys.requestFocus();
    });
  }

  void _resume() {
    _scene ??= DungeonScene(_run!);
    _scene!.reducedMotion = _reduced;
    _scene!.resumeEngine();
    setState(() => _screen = _Screen.playing);
    _mix();
    _focusControls();
  }

  void _pause() {
    if (_screen != _Screen.playing) return;
    setState(() => _screen = _Screen.paused);
    _scene?.pauseEngine();
    unawaited(services.suspend());
    unawaited(_save());
  }

  void _home() {
    setState(() => _screen = _Screen.home);
    _scene?.pauseEngine();
    unawaited(services.suspend());
    unawaited(_save());
  }

  void _act(ActionResult Function(KnellburrowGame) action) {
    if (_screen != _Screen.playing || _run == null) return;
    _focusControls();
    final result = action(_run!);
    if (!result.accepted) {
      setState(
        () => _inspection = result.reason ?? 'That action is unavailable.',
      );
      return;
    }
    final kinds = result.events
        .map(
          (e) => e.kind == EventKind.hit && e.sourceId != null
              ? 'attack'
              : e.kind.name,
        )
        .toList();
    final prioritized = [
      'loss',
      'win',
      'hit',
      'levelUp',
      'seal',
      'upgrade',
      'pulse',
      'kill',
      'heal',
      'pickup',
      'attack',
      'guard',
      'move',
    ];
    final event = prioritized.firstWhere(kinds.contains, orElse: () => 'move');
    final cue = switch (event) {
      'move' => 'step',
      'attack' || 'kill' => 'strike',
      'hit' => 'hurt',
      'levelUp' => 'upgrade',
      'guard' => 'ui',
      _ => event,
    };
    _scene?.present(_run!, event: event);
    _scene?.selected = null;
    _playCue(cue);
    _mix();
    setState(() {
      _inspection = '';
      if (!_active && !_recorded) {
        _recorded = true;
        _runs++;
        if (_run!.status == RunStatus.won) _wins++;
        _best = math.max(_best, _score(_run!));
      }
    });
    unawaited(_save());
  }

  int _score(KnellburrowGame g) =>
      g.stats.shards * 10 +
      g.stats.kills * 25 +
      g.stats.floorsCleared * 200 +
      (g.status == RunStatus.won ? 1000 : 0);
  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || ModalRoute.of(context)?.isCurrent == false) {
      return KeyEventResult.ignored;
    }
    final k = event.logicalKey;
    if (k == LogicalKeyboardKey.escape) {
      if (_screen == _Screen.playing) {
        _pause();
      } else if (_screen == _Screen.paused) {
        _resume();
      }
      return KeyEventResult.handled;
    }
    if (_screen != _Screen.playing || _run?.status != RunStatus.playing) {
      return KeyEventResult.ignored;
    }
    if ([LogicalKeyboardKey.arrowUp, LogicalKeyboardKey.keyW].contains(k)) {
      _act((g) => g.move(0, -1));
    } else if ([
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.keyS,
    ].contains(k)) {
      _act((g) => g.move(0, 1));
    } else if ([
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.keyA,
    ].contains(k)) {
      _act((g) => g.move(-1, 0));
    } else if ([
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.keyD,
    ].contains(k)) {
      _act((g) => g.move(1, 0));
    } else if (k == LogicalKeyboardKey.space) {
      _act((g) => g.guard());
    } else if (k == LogicalKeyboardKey.keyQ) {
      _act((g) => g.pulse());
    } else if (k == LogicalKeyboardKey.keyH) {
      _act((g) => g.heal());
    } else if (k == LogicalKeyboardKey.keyE) {
      _act((g) => g.interact());
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Future<bool> _confirm(String title, String message, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep exploring'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> _sheet(String title, Widget body) async {
    _scene?.pauseEngine();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Etched',
                  fontSize: 28,
                  color: Ink.brass,
                ),
              ),
              const SizedBox(height: 18),
              body,
              const SizedBox(height: 18),
              OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Return'),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && _screen == _Screen.playing) {
      _scene?.resumeEngine();
      _focusControls();
    }
  }

  Future<void> _guide() => _sheet(
    'A surveyor’s field guide',
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recover a seal on each depth. At the fourth, silence the Bellheart and reclaim its seal.',
          style: TextStyle(fontSize: 16, color: Ink.paper),
        ),
        const SizedBox(height: 20),
        _lesson(
          '01',
          'Every step is a decision',
          'Use the arrows or tap a neighboring tile. Bump into an enemy to strike. The world moves only after you act.',
        ),
        _lesson(
          '02',
          'Read the warning',
          'Striped red tiles mark the next enemy attack. Step away, defeat the attacker, guard, or interrupt it with a pulse.',
        ),
        _lesson(
          '03',
          'Sound has a price',
          'Pulse hits nearby foes and cancels their attacks. It spends charge and adds pressure. Defeating enemies restores charge.',
        ),
        _lesson(
          '04',
          'Leave before the walls sing',
          'Pressure rises each turn. When its bar fills, the chamber hurts you every third turn. Find its round seal, then the turquoise stairs.',
        ),
        _lesson(
          '05',
          'Prepare for the next depth',
          'Salves heal and spend a turn. Stairs offer one lasting upgrade. Defeat ends the expedition; a fresh chart is always one tap away.',
        ),
        const Divider(height: 28),
        const Eyebrow('Signs beneath the earth'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 18,
          runSpacing: 14,
          children: [
            for (final (kind, label, color) in [
              ('seal', 'Seal', Ink.brass),
              ('salve', 'Salve', Ink.coral),
              ('charge', 'Charge', Ink.teal),
              ('shards', 'Shards', Ink.brass),
              ('shardling', 'Shardling', Ink.coral),
              ('husk', 'Husk', Ink.brass),
              ('cantor', 'Cantor', Ink.violet),
              ('bellheart', 'Bellheart', Ink.brass),
            ])
              SizedBox(
                width: 72,
                child: Column(
                  children: [
                    SizedBox(
                      width: 38,
                      height: 38,
                      child: CustomPaint(
                        painter: SigilPainter(kind: kind, color: color),
                      ),
                    ),
                    Text(label, style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 20),
        const Text(
          'Cracked tiles are burial thorns: crossing one costs 1 health. Examine a tile before stepping. Guard reduces damage but never restores charge. You can pause safely at any time.',
          style: TextStyle(color: Ink.muted),
        ),
        const SizedBox(height: 16),
        const Text(
          'Keyboard: arrows / WASD move · Space guard · Q pulse · H salve · E interact · Esc pause. Holding a key does not repeat turns.',
          style: TextStyle(fontSize: 12, color: Ink.muted),
        ),
      ],
    ),
  );
  Widget _lesson(String n, String title, String body) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          n,
          style: const TextStyle(
            color: Ink.brass,
            fontFamily: 'Etched',
            fontSize: 22,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(body, style: const TextStyle(color: Ink.muted)),
            ],
          ),
        ),
      ],
    ),
  );
  Future<void> _settings() => _sheet(
    'Make yourself at home',
    StatefulBuilder(
      builder: (context, update) => Column(
        children: [
          for (final item in [
            ('Sound effects', _sound, 0),
            ('Chamber music', _music, 1),
            ('Haptic feedback', _haptics, 2),
            ('Reduce motion', _reduced, 3),
          ])
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item.$1),
              value: item.$2,
              onChanged: (v) {
                setState(() {
                  switch (item.$3) {
                    case 0:
                      _sound = v;
                    case 1:
                      _music = v;
                    case 2:
                      _haptics = v;
                    case 3:
                      _reduced = v;
                  }
                  _scene?.reducedMotion = _reduced;
                });
                update(() {});
                if (_screen == _Screen.playing) _mix();
                if (item.$3 == 0 && v) _playCue('ui');
                if (item.$3 == 2 && v) unawaited(services.haptic());
                unawaited(_save());
              },
            ),
          const Divider(),
          const Text(
            'Progress and settings stay on this device. No account, ads, purchases, or connection needed.',
            style: TextStyle(color: Ink.muted),
          ),
          const SizedBox(height: 12),
          const Text(
            'Knellburrow · 0.1.0\nOriginal rules, drawings, and synthesized sound.\nTypography: Lato and Liberation Serif.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Ink.muted),
          ),
          TextButton(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'Knellburrow',
              applicationVersion: '0.1.0',
            ),
            child: const Text('Open-source licenses'),
          ),
        ],
      ),
    ),
  );
  Future<void> _chart() async {
    final input = TextEditingController();
    String? error;
    final seed = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Follow a chart'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Enter a chart number to repeat its chambers. Equipment choices and your route remain yours.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: input,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: InputDecoration(
                  labelText: 'Chart number · 1–999999',
                  errorText: error,
                ),
                autofocus: true,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final n = int.tryParse(input.text);
                if (n == null || n < 1 || n > 999999) {
                  update(() => error = 'Enter a number from 1 to 999999.');
                } else {
                  Navigator.pop(context, n);
                }
              },
              child: const Text('Begin chart'),
            ),
          ],
        ),
      ),
    );
    input.dispose();
    if (seed != null && mounted) {
      await _newRun(seed);
    }
  }

  String _enemyName(EnemyType type) => switch (type) {
    EnemyType.shardling => 'Shardling',
    EnemyType.husk => 'Husk',
    EnemyType.cantor => 'Cantor',
    EnemyType.bellheart => 'Bellheart',
  };
  String _tileDescription(Position p) {
    final g = _run!;
    if (!g.floor.isRemembered(p)) {
      return 'Uncharted stone. Move closer to reveal it.';
    }
    if (!g.floor.isVisible(p)) {
      return 'Remembered ${g.floor.tileAt(p).name}. Present threats are unknown.';
    }
    for (final e in g.visibleEnemies) {
      if (e.position == p) {
        return '${_enemyName(e.type)} · ${e.hp}/${e.maxHp} health. ${e.stunned
            ? 'Stunned.'
            : e.intent != null
            ? 'Attack marked for your next turn.'
            : 'Approaching or recovering.'}';
      }
    }
    for (final item in g.floor.pickups) {
      if (item.position == p) {
        return '${item.type.name} · walk onto it to collect.';
      }
    }
    if (p == g.player.position) {
      return 'You · strike ${g.player.damage}, guard ${g.player.guardBlock}. Tap an adjacent tile to move or attack.';
    }
    return switch (g.floor.tileAt(p)) {
      TileType.wall => 'Solid stone. No turn is spent on blocked movement.',
      TileType.hazard =>
        g.floor.isHazardActive(p)
            ? 'Burial thorns · crossing this tile costs 1 health.'
            : 'Burial thorns · crossing this tile costs 1 health.',
      TileType.seal =>
        g.player.hasSeal
            ? 'The seal has been recovered.'
            : 'Chamber seal · stand here and use Recover seal.',
      TileType.stairs =>
        g.player.hasSeal
            ? 'Stairs are open. Stand here and Descend.'
            : 'Stairs are sealed. Find the round chamber seal first.',
      TileType.exit =>
        'Final seal · silence the Bellheart, then stand here and recover it.',
      _ => 'Clear floor. Move one tile at a time.',
    };
  }

  Future<void> _survey() => _sheet(
    'Survey the chamber',
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Position ${_run!.player.position.x + 1}, ${_run!.player.position.y + 1}. ${_run!.player.hasSeal ? 'Seal recovered.' : 'Seal still hidden in this chamber.'}',
        ),
        const SizedBox(height: 12),
        for (final (dx, dy, label) in [
          (0, -1, 'North'),
          (1, 0, 'East'),
          (0, 1, 'South'),
          (-1, 0, 'West'),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              '$label: ${_tileDescription(Position(_run!.player.position.x + dx, _run!.player.position.y + dy))}',
            ),
          ),
        const Divider(height: 24),
        const Eyebrow('Visible creatures'),
        const SizedBox(height: 12),
        if (_run!.visibleEnemies.isEmpty) const Text('No creatures in sight.'),
        for (final e in _run!.visibleEnemies)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              '${_enemyName(e.type)} at ${e.position.x + 1}, ${e.position.y + 1} · ${e.hp} health. ${e.intent == null ? 'No attack marked.' : 'Marked attack: ${e.intent!.damage} damage.'}',
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _screen == _Screen.home,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) {
        if (_screen == _Screen.playing) {
          _pause();
        } else {
          _home();
        }
      }
    },
    child: Scaffold(
      body: SafeArea(
        child: Focus(
          focusNode: _keys,
          onKeyEvent: _key,
          child: Semantics(
            label: 'Knellburrow game ready',
            container: true,
            child: !_loaded
                ? const Center(child: CircularProgressIndicator())
                : switch (_screen) {
                    _Screen.home => _landing(),
                    _Screen.paused => _paused(),
                    _Screen.playing => _playSurface(),
                  },
          ),
        ),
      ),
    ),
  );
  Widget _landing() => LayoutBuilder(
    builder: (context, box) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(child: Eyebrow('A tactical descent')),
                  IconButton(
                    tooltip: 'Settings',
                    onPressed: _settings,
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ],
              ),
              SizedBox(
                height: box.maxHeight < 650 ? 150 : 220,
                child: CustomPaint(painter: Frontispiece()),
              ),
              const Text(
                'KNELLBURROW',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Etched',
                  fontSize: 34,
                  letterSpacing: 2.0,
                  color: Ink.paper,
                ),
              ),
              const SizedBox(height: 9),
              const Text(
                'The deep remembers every sound.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Ink.brass, fontSize: 14),
              ),
              const SizedBox(height: 22),
              const Text(
                'Four buried chambers. One borrowed life.\nRead the danger. Choose when to be heard.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Ink.muted, fontSize: 14, height: 1.55),
              ),
              const SizedBox(height: 24),
              if (_active) ...[
                FilledButton.icon(
                  onPressed: _resume,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text('Continue · depth ${_run!.depth}'),
                ),
                const SizedBox(height: 10),
              ],
              if (_active)
                OutlinedButton(
                  onPressed: _newRun,
                  child: const Text('New expedition'),
                )
              else
                FilledButton.icon(
                  onPressed: _newRun,
                  icon: const Icon(Icons.south_rounded),
                  label: const Text('Begin expedition'),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: _guide,
                      child: const Text('Field guide'),
                    ),
                  ),
                  Expanded(
                    child: TextButton(
                      onPressed: _chart,
                      child: const Text('Follow a chart'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Expanded(child: _record('EXPEDITIONS', '$_runs')),
                  Expanded(child: _record('RETURNS', '$_wins')),
                  Expanded(child: _record('BEST RECORD', '$_best')),
                ],
              ),
              if (_notice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    _notice!,
                    style: const TextStyle(color: Ink.coral),
                  ),
                ),
              if (_saveFailed) _saveWarning(),
            ],
          ),
        ),
      ),
    ),
  );
  Widget _record(String label, String value) => Column(
    children: [
      Text(
        value,
        style: const TextStyle(
          fontFamily: 'Etched',
          fontSize: 22,
          color: Ink.paper,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 9,
          letterSpacing: 1.2,
          color: Ink.muted,
        ),
      ),
    ],
  );
  Widget _paused() => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(30),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 30),
            const Center(child: Eyebrow('A moment of quiet')),
            const SizedBox(height: 18),
            const Text(
              'The chamber waits.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Etched',
                fontSize: 31,
                color: Ink.brass,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'No turns pass while you are away.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Ink.muted),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _resume,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Resume expedition'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _guide, child: const Text('Field guide')),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _settings, child: const Text('Settings')),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _home,
              child: const Text('Save and return to title'),
            ),
            if (_saveFailed) _saveWarning(),
          ],
        ),
      ),
    ),
  );
  Widget _saveWarning() => const Padding(
    padding: EdgeInsets.only(top: 12),
    child: Text(
      'Saving is unavailable. Keep the game open to preserve this expedition.',
      style: TextStyle(color: Ink.coral, fontSize: 12),
      textAlign: TextAlign.center,
    ),
  );
  Widget _playSurface() {
    final g = _run!;
    if (g.status == RunStatus.won || g.status == RunStatus.lost) {
      return _result(g);
    }
    if (g.status == RunStatus.choosingUpgrade) return _upgrades(g);
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth > box.maxHeight && box.maxWidth > 600;
        if (wide) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1000),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(child: _map(g)),
                    const SizedBox(width: 22),
                    SizedBox(
                      width: math.min(350, box.maxWidth * .44),
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            _hud(g),
                            const SizedBox(height: 8),
                            _readout(g),
                            _controls(g),
                            _interact(g),
                            if (_saveFailed) _saveWarning(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        final availableMap = box.maxHeight - 360;
        final mapHeight = math.max(
          275.0,
          math.min(box.maxWidth * 13 / 11, availableMap),
        );
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
              child: Column(
                children: [
                  _hud(g),
                  const SizedBox(height: 6),
                  SizedBox(height: mapHeight, child: _map(g)),
                  const SizedBox(height: 8),
                  _readout(g),
                  const SizedBox(height: 6),
                  _controls(g),
                  _interact(g),
                  if (_saveFailed) _saveWarning(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _hud(KnellburrowGame g) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow('Depth ${g.depth} / 4 · chart ${g.seed}'),
                const SizedBox(height: 3),
                Text(
                  [
                    '',
                    'The Listening Gate',
                    'The Silt Galleries',
                    'The Hollow Choir',
                    'Heart of the Burrow',
                  ][g.depth],
                  style: const TextStyle(fontFamily: 'Etched', fontSize: 21),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Pause expedition',
            onPressed: _pause,
            icon: const Icon(Icons.pause_rounded),
          ),
        ],
      ),
      const SizedBox(height: 5),
      Row(
        children: [
          Expanded(
            child: _meter(
              'Health',
              '${g.player.hp}/${g.player.maxHp}',
              g.player.hp / g.player.maxHp,
              Ink.coral,
              Icons.favorite_outline_rounded,
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: _meter(
              'Charge',
              '${g.player.charge}/${g.player.maxCharge}',
              g.player.charge / g.player.maxCharge,
              Ink.teal,
              Icons.bolt_rounded,
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          const Icon(Icons.graphic_eq_rounded, size: 15, color: Ink.brass),
          const SizedBox(width: 5),
          Text(
            'PRESSURE ${g.pressure}/${g.pressureThreshold}',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1,
              color: g.pressure >= g.pressureThreshold ? Ink.coral : Ink.brass,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: (g.pressure / g.pressureThreshold).clamp(0, 1),
                minHeight: 3,
                backgroundColor: Ink.raised,
                color: g.pressure >= g.pressureThreshold
                    ? Ink.coral
                    : Ink.brass,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'T${g.turn}',
            style: const TextStyle(fontSize: 10, color: Ink.muted),
          ),
        ],
      ),
    ],
  );
  Widget _meter(
    String label,
    String text,
    double amount,
    Color color,
    IconData icon,
  ) => Semantics(
    label: '$label $text',
    child: Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 12, color: Ink.muted),
              ),
            ),
            Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: amount.clamp(0, 1),
            minHeight: 5,
            color: color,
            backgroundColor: Ink.raised,
          ),
        ),
      ],
    ),
  );
  Widget _map(KnellburrowGame g) => Center(
    child: AspectRatio(
      aspectRatio: g.floor.width / g.floor.height,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Ink.edge),
          borderRadius: BorderRadius.circular(4),
        ),
        child: LayoutBuilder(
          builder: (context, box) => GestureDetector(
            onTapUp: (tap) {
              final p = Position(
                (tap.localPosition.dx / box.maxWidth * g.floor.width).floor(),
                (tap.localPosition.dy / box.maxHeight * g.floor.height).floor(),
              );
              final dx = p.x - g.player.position.x;
              final dy = p.y - g.player.position.y;
              if (dx.abs() + dy.abs() == 1) {
                _act((g) => g.move(dx, dy));
              } else {
                setState(() => _inspection = _tileDescription(p));
                _scene!.selected = p;
              }
            },
            onLongPressStart: (tap) {
              final p = Position(
                (tap.localPosition.dx / box.maxWidth * g.floor.width).floor(),
                (tap.localPosition.dy / box.maxHeight * g.floor.height).floor(),
              );
              setState(() => _inspection = _tileDescription(p));
              _scene!.selected = p;
            },
            child: ExcludeSemantics(
              child: GameWidget<DungeonScene>(game: _scene!, autofocus: false),
            ),
          ),
        ),
      ),
    ),
  );
  Widget _readout(KnellburrowGame g) {
    final threatened = g.visibleIntentions.any(
      (i) => i.cells.contains(g.player.position),
    );
    final line = _inspection.isNotEmpty
        ? _inspection
        : g.eventLog.isNotEmpty
        ? g.eventLog.last.message
        : 'Find the round seal, then the stairs.';
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: threatened ? Ink.coral.withValues(alpha: .08) : Ink.panel,
            borderRadius: BorderRadius.circular(5),
          ),
          child: Semantics(
            liveRegion: true,
            child: Text(
              threatened && _inspection.isEmpty
                  ? 'ATTACK INCOMING · move, guard, or pulse.'
                  : line,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: threatened ? Ink.coral : Ink.muted,
                fontSize: 12,
                height: 1.3,
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(
              'LV ${g.player.level} · ${g.player.xp}/${g.player.xpToNext} XP',
              style: const TextStyle(fontSize: 10, color: Ink.muted),
            ),
            Text(
              'STRIKE ${g.player.damage}   GUARD ${g.player.guardBlock}',
              style: const TextStyle(fontSize: 10, color: Ink.muted),
            ),
            Text(
              g.player.hasSeal ? '◈ SEAL' : '◇ FIND SEAL',
              style: TextStyle(
                fontSize: 10,
                color: g.player.hasSeal ? Ink.teal : Ink.brass,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _controls(KnellburrowGame g) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      SizedBox(
        width: 148,
        height: 148,
        child: Column(
          children: [
            _direction('Move north', Icons.keyboard_arrow_up_rounded, 0, -1),
            Row(
              children: [
                _direction(
                  'Move west',
                  Icons.keyboard_arrow_left_rounded,
                  -1,
                  0,
                ),
                SizedBox(
                  width: 48,
                  height: 48,
                  child: IconButton(
                    tooltip: 'Survey nearby tiles and enemies',
                    onPressed: _survey,
                    icon: const Icon(Icons.explore_outlined, size: 23),
                  ),
                ),
                _direction(
                  'Move east',
                  Icons.keyboard_arrow_right_rounded,
                  1,
                  0,
                ),
              ],
            ),
            _direction('Move south', Icons.keyboard_arrow_down_rounded, 0, 1),
          ],
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _action(
              'Guard',
              'Block ${g.player.guardBlock}',
              Icons.shield_outlined,
              Ink.brass,
              () => _act((g) => g.guard()),
            ),
            const SizedBox(height: 4),
            _action(
              'Pulse',
              '${g.player.pulseCost} charge · +7 pressure',
              Icons.waves_rounded,
              Ink.teal,
              g.player.charge >= g.player.pulseCost
                  ? () => _act((g) => g.pulse())
                  : null,
            ),
            const SizedBox(height: 4),
            _action(
              'Salve',
              '${g.player.salves} left · heal ${g.player.healAmount}',
              Icons.add_rounded,
              Ink.coral,
              g.player.salves > 0 && g.player.hp < g.player.maxHp
                  ? () => _act((g) => g.heal())
                  : null,
            ),
          ],
        ),
      ),
    ],
  );
  Widget _direction(String label, IconData icon, int dx, int dy) => SizedBox(
    width: 48,
    height: 48,
    child: OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: EdgeInsets.zero,
        backgroundColor: Ink.panel,
      ),
      onPressed: () => _act((g) => g.move(dx, dy)),
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: Icon(icon, size: 28, color: Ink.paper),
      ),
    ),
  );
  Widget _action(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback? onPressed,
  ) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 48),
    child: OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        minimumSize: const Size(48, 48),
        foregroundColor: color,
      ),
      onPressed: onPressed,
      child: Row(
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 9,
                    color: onPressed == null
                        ? Ink.muted.withValues(alpha: .4)
                        : Ink.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  Widget _interact(KnellburrowGame g) {
    final tile = g.floor.tileAt(g.player.position);
    final title = switch (tile) {
      TileType.seal => g.player.hasSeal ? 'Seal recovered' : 'Recover seal',
      TileType.stairs =>
        g.player.hasSeal
            ? 'Descend · choose an upgrade'
            : 'Find the chamber seal',
      TileType.exit => 'Recover the final seal',
      _ => 'Survey / field guide',
    };
    final isPlace = [
      TileType.seal,
      TileType.stairs,
      TileType.exit,
    ].contains(tile);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: SizedBox(
        width: double.infinity,
        child: isPlace
            ? FilledButton(
                onPressed: () => _act((g) => g.interact()),
                child: Text(title),
              )
            : TextButton(
                onPressed: _survey,
                child: const Text(
                  'Survey the chamber',
                  style: TextStyle(fontSize: 12),
                ),
              ),
      ),
    );
  }

  Widget _upgrades(KnellburrowGame g) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(26),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Eyebrow('Between the echoes'),
            const SizedBox(height: 12),
            const Text(
              'Carry something\nstronger below.',
              style: TextStyle(
                fontFamily: 'Etched',
                fontSize: 32,
                color: Ink.brass,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Depth ${g.depth} is behind you. Choose one improvement for the rest of this expedition.',
              style: const TextStyle(color: Ink.muted),
            ),
            const SizedBox(height: 28),
            for (final offer in g.upgradeOffers)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(18),
                    backgroundColor: Ink.panel,
                  ),
                  onPressed: () => _act((g) => g.chooseUpgrade(offer.type)),
                  child: Row(
                    children: [
                      const Icon(Icons.auto_awesome_outlined, color: Ink.brass),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              offer.title,
                              style: const TextStyle(
                                fontSize: 17,
                                color: Ink.paper,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              offer.description,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Ink.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
            TextButton(
              onPressed: _pause,
              child: const Text('Pause expedition'),
            ),
          ],
        ),
      ),
    ),
  );
  Widget _result(KnellburrowGame g) {
    final won = g.status == RunStatus.won;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Eyebrow(
                  won ? 'The final seal is yours' : 'An expedition ends',
                  color: won ? Ink.teal : Ink.coral,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 120,
                child: CustomPaint(
                  painter: SigilPainter(
                    kind: won ? 'seal' : 'hero',
                    color: won ? Ink.brass : Ink.muted,
                  ),
                ),
              ),
              Text(
                won ? 'Silence, at last.' : 'The deep keeps\nyour name.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Etched',
                  fontSize: 34,
                  color: won ? Ink.brass : Ink.paper,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                won
                    ? 'You quieted the Bellheart and carried its last note home. The next chart will tell another story.'
                    : switch (g.defeatCause) {
                        DefeatCause.pressure => 'The chamber’s pressure overcame you. Next time, keep a quieter route to the seal.',
                        DefeatCause.hazard => 'Burial thorns ended your survey. Watch the cracks before committing a step.',
                        _ => 'A creature ended your survey. Read the striped attack tiles, then choose your answer.',
                      },
                textAlign: TextAlign.center,
                style: const TextStyle(color: Ink.muted, height: 1.5),
              ),
              const SizedBox(height: 26),
              const Divider(),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _record('DEPTH', '${g.depth}/4'),
                  _record('TURNS', '${g.stats.turns}'),
                  _record('RECORD', '${_score(g)}'),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '${g.stats.kills} creatures silenced · ${g.stats.shards} shards\nChart ${g.seed}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Ink.muted, fontSize: 12),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _newRun,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Next expedition'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: () => _newRun(g.seed),
                child: const Text('Retry this chart'),
              ),
              TextButton(
                onPressed: _home,
                child: const Text('Return to title'),
              ),
              if (_saveFailed) _saveWarning(),
            ],
          ),
        ),
      ),
    );
  }
}
