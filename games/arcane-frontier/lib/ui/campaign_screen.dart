import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../campaign/campaign_content.dart';
import '../campaign/campaign_model.dart';
import '../campaign/campaign_renderer.dart';
import '../campaign/campaign_session.dart';
import '../game/laboratory.dart' show Cell, Direction;
import '../input/semantic_input.dart';
import '../location_framework/conservatory_tiles.dart';
import '../platform/presentation.dart';
import '../session.dart' show SaveStore;
import 'atlas_theme.dart';
import 'glasshouse_screen.dart';

final class CampaignScreen extends StatefulWidget {
  const CampaignScreen({
    super.key,
    required this.store,
    required this.platform,
    this.beginRequested = false,
  });

  final SaveStore store;
  final PresentationPlatform platform;
  final bool beginRequested;

  @override
  State<CampaignScreen> createState() => _CampaignScreenState();
}

final class _CampaignScreenState extends State<CampaignScreen>
    with WidgetsBindingObserver {
  late final CampaignSession _session;
  late final AtlasPreferences _preferences;
  late final Future<ConservatoryTileKit> _kit;
  final FocusNode _focus = FocusNode(debugLabel: 'campaign-input');
  final PadMapper _pad = PadMapper();
  Timer? _padTimer;
  CampaignCommand? _staged;
  CampaignPreview? _preview;
  Cell? _target;
  int _spellIndex = 0;
  bool _replaceConfirmed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session = CampaignSession(widget.store)..addListener(_changed);
    _preferences = AtlasPreferences(widget.platform)..addListener(_changed);
    _kit = ConservatoryTileKit.load();
    unawaited(_load());
    _padTimer = Timer.periodic(
      const Duration(milliseconds: 50),
      (_) => _handlePad(_pad.sample(widget.platform.readPad())),
    );
  }

  Future<void> _load() async {
    await Future.wait([_session.load(), _preferences.load()]);
    if (mounted) _focus.requestFocus();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_session.resume());
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(_session.suspend());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _padTimer?.cancel();
    _focus.dispose();
    _session
      ..removeListener(_changed)
      ..dispose();
    _preferences
      ..removeListener(_changed)
      ..dispose();
    widget.platform.dispose();
    _kit.then((kit) => kit.atlas.dispose()).ignore();
    super.dispose();
  }

  void _stage(String kind, {Cell? target, String? detail}) {
    final command = _session.command(kind, target: target, detail: detail);
    setState(() {
      _staged = command;
      _preview = _session.preview(command);
    });
  }

  Future<void> _commit() async {
    final staged = _staged;
    if (staged == null || _preview?.valid != true) return;
    final leaving = staged.kind == 'menu';
    final accepted = await _session.commit(staged);
    if (!mounted) return;
    if (accepted) {
      setState(() {
        _staged = null;
        _preview = null;
        _target = _session.state?.player;
      });
      if (leaving) Navigator.of(context).pop();
    }
  }

  void _handlePad(List<AtlasAction> actions) {
    if (!mounted ||
        _session.state == null ||
        _session.busy ||
        _session.state?.site == CampaignSiteId.glasshouse) {
      return;
    }
    for (final action in actions) {
      switch (action) {
        case AtlasAction.north:
          _stageStep(Direction.north);
        case AtlasAction.east:
          _stageStep(Direction.east);
        case AtlasAction.south:
          _stageStep(Direction.south);
        case AtlasAction.west:
          _stageStep(Direction.west);
        case AtlasAction.confirm || AtlasAction.cast:
          unawaited(_commit());
        case AtlasAction.cancel:
          setState(() {
            _staged = null;
            _preview = null;
          });
        case AtlasAction.wait:
          _stage('wait');
        case AtlasAction.previousSpell:
          _selectSpell(-1);
        case AtlasAction.nextSpell:
          _selectSpell(1);
        case AtlasAction.journal:
          unawaited(_showJournal());
        case AtlasAction.menu:
          _stage('menu');
        default:
          break;
      }
    }
  }

  KeyEventResult _handleKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent || _session.state == null || _session.busy) {
      return KeyEventResult.ignored;
    }
    final direction = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.keyW => Direction.north,
      LogicalKeyboardKey.arrowRight ||
      LogicalKeyboardKey.keyD => Direction.east,
      LogicalKeyboardKey.arrowDown ||
      LogicalKeyboardKey.keyS => Direction.south,
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.keyA => Direction.west,
      _ => null,
    };
    if (direction != null) {
      _stageStep(direction);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.space) {
      unawaited(_commit());
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.keyC) {
      _stage('channel');
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.escape) {
      setState(() {
        _staged = null;
        _preview = null;
      });
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _stageStep(Direction direction) {
    final state = _session.state!;
    final target = state.player.toward(direction);
    setState(() => _target = target);
    _stage('move', target: target);
  }

  void _selectSpell(int delta) {
    final count = _session.state!.prepared.length;
    setState(() => _spellIndex = (_spellIndex + delta) % count);
  }

  @override
  Widget build(BuildContext context) {
    if (_session.state?.site == CampaignSiteId.glasshouse &&
        !_session.loading &&
        !_session.recoveryRequired &&
        (!widget.beginRequested || _replaceConfirmed)) {
      return GlasshouseScreen(
        session: _session,
        preferences: _preferences,
        platform: widget.platform,
        onSettings: _showSettings,
      );
    }
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 22;
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _handleKey,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: largeText ? 88 : null,
          titleSpacing: 12,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Arcane Frontier', style: TextStyle(fontSize: 20)),
              Text(
                'FIRST EXPEDITION',
                style: TextStyle(fontSize: 11, letterSpacing: 1.4),
              ),
            ],
          ),
          actions: [
            if (_session.state != null)
              IconButton(
                key: const ValueKey('campaign-journal'),
                tooltip: 'Journal and grimoire',
                onPressed: _showJournal,
                icon: const Icon(Icons.menu_book_outlined),
              ),
            IconButton(
              key: const ValueKey('campaign-settings'),
              tooltip: 'Presentation settings',
              onPressed: _showSettings,
              icon: const Icon(Icons.tune),
            ),
            if (_session.state != null)
              IconButton(
                key: const ValueKey('campaign-menu'),
                tooltip: 'Save and return to menu',
                onPressed: () => _stage('menu'),
                icon: const Icon(Icons.logout),
              ),
          ],
        ),
        body: SafeArea(top: false, child: _body()),
      ),
    );
  }

  Widget _body() {
    if (_session.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_session.recoveryRequired) return _saveRecovery();
    if (_session.state == null || widget.beginRequested && !_replaceConfirmed) {
      return _beginPanel();
    }
    final state = _session.state!;
    final pack = _session.pack!;
    return Column(
      children: [
        _status(state),
        if (_session.error case final message?)
          MaterialBanner(
            content: Text(message),
            actions: [
              TextButton(
                onPressed: _session.clearError,
                child: const Text('Dismiss'),
              ),
            ],
          ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final landscape = constraints.maxWidth >= 720;
              final map = _map(state, pack);
              final controls = _controls(state, pack);
              return landscape
                  ? Row(
                      children: [
                        Expanded(flex: 3, child: map),
                        SizedBox(
                          width: math.min(390, constraints.maxWidth * .4),
                          child: controls,
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        Expanded(flex: 5, child: map),
                        Expanded(flex: 4, child: controls),
                      ],
                    );
            },
          ),
        ),
      ],
    );
  }

  Widget _beginPanel() {
    final existing = _session.state != null;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: AtlasPanel(
            raised: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('Persistent campaign'),
                const SizedBox(height: 8),
                Text(
                  existing
                      ? 'Begin another world?'
                      : 'Begin the first expedition',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  existing
                      ? 'A new world replaces the current campaign save. The training annex remains separate and unchanged.'
                      : 'Establish a field refuge, prepare three spells, investigate two connected sites, and return with durable knowledge.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Every action is previewed before commitment. Wounds and Focus persist; recovery never advances an expedition site.',
                  style: TextStyle(color: instrumentMuted),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const ValueKey('campaign-begin'),
                  onPressed: _session.busy
                      ? null
                      : () async {
                          final accepted = await _session.begin(
                            seed: 'owner-first-expedition-v1',
                          );
                          if (mounted && accepted) {
                            setState(() => _replaceConfirmed = true);
                          }
                        },
                  icon: const Icon(Icons.explore_outlined),
                  label: Text(existing ? 'Replace and begin' : 'Begin'),
                ),
                if (existing) ...[
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => setState(() => _replaceConfirmed = true),
                    child: const Text('Keep and Continue'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _saveRecovery() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: AtlasPanel(
        raised: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_clock, size: 40),
            const SizedBox(height: 12),
            Text(_session.error ?? 'Campaign save needs attention.'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _session.reloadAfterAmbiguousWrite,
              child: const Text('Reload saved campaign'),
            ),
            TextButton(
              onPressed: () => setState(() => _replaceConfirmed = false),
              child: const Text('Review replacement option'),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _status(CampaignState state) => Container(
    color: instrumentRaised,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    child: Semantics(
      container: true,
      label:
          '${state.site.label}; health ${state.hp} of ${state.maxHp}; Focus ${state.focus} of ${state.maxFocus}; level ${state.level}; ${state.xp} experience${state.wetDryRemaining > 0 ? '; Wet reduces the next heat event by one' : ''}',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scaled = MediaQuery.textScalerOf(context).scale(16) > 22;
          final identity = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                state.site.label,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(
                '${state.manifest.history.label} · ${state.manifest.transform.label}',
                style: const TextStyle(fontSize: 12, color: instrumentMuted),
              ),
            ],
          );
          final meters = Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _meter('HP', state.hp, state.maxHp, const Color(0xffdf8d75)),
              _meter(
                'FOCUS',
                state.focus,
                state.maxFocus,
                const Color(0xff8bc8c4),
              ),
              Text('L${state.level} · ${state.xp} XP'),
              if (state.wetDryRemaining > 0)
                const Text(
                  'WET · next heat −1',
                  style: TextStyle(color: Color(0xff8bc8c4)),
                ),
            ],
          );
          if (scaled || constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [identity, const SizedBox(height: 6), meters],
            );
          }
          return Row(
            children: [
              Expanded(child: identity),
              const SizedBox(width: 12),
              meters,
            ],
          );
        },
      ),
    ),
  );

  Widget _meter(String label, int value, int maximum, Color color) => Column(
    children: [
      Text(label, style: const TextStyle(fontSize: 10, letterSpacing: 1)),
      Text(
        '$value/$maximum',
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
    ],
  );

  Widget _map(CampaignState state, CampaignPack pack) => SizedBox.expand(
    key: const ValueKey('campaign-map'),
    child: FutureBuilder<ConservatoryTileKit>(
      future: _kit,
      builder: (context, snapshot) {
        final kit = snapshot.data;
        if (kit == null) {
          return Center(
            child: snapshot.hasError
                ? const Text('The location tile kit could not load.')
                : const CircularProgressIndicator(),
          );
        }
        final location = pack.locations[state.site]!;
        return LayoutBuilder(
          builder: (context, constraints) {
            final unit = math.min(
              constraints.maxWidth / location.layers.location.columns,
              constraints.maxHeight / location.layers.location.rows,
            );
            final size = Size(
              location.layers.location.columns * unit,
              location.layers.location.rows * unit,
            );
            return Center(
              child: SizedBox.fromSize(
                size: size,
                child: Semantics(
                  container: true,
                  label:
                      '${state.site.label} connected tile map. Tap a visible floor cell to preview a route. Marked inhabitants and objects also appear in the points list.',
                  child: GestureDetector(
                    excludeFromSemantics: true,
                    behavior: HitTestBehavior.opaque,
                    onTapUp: state.defeated
                        ? null
                        : (details) {
                            final displayed = Cell(
                              (details.localPosition.dx / unit).floor(),
                              (details.localPosition.dy / unit).floor(),
                            );
                            final authored = location.authoredCell(
                              displayed,
                              state.manifest.transform,
                            );
                            setState(() => _target = authored);
                            _stage('move', target: authored);
                          },
                    child: Transform.flip(
                      flipX:
                          state.manifest.transform ==
                          LayoutTransform.mirrorHorizontal,
                      child: CustomPaint(
                        size: size,
                        painter: CampaignPainter(
                          layers: location.layers,
                          kit: kit,
                          state: state,
                          pack: pack,
                          route: _preview?.cells ?? const [],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  );

  Widget _controls(CampaignState state, CampaignPack pack) => DecoratedBox(
    decoration: const BoxDecoration(
      color: instrumentBase,
      border: Border(
        top: BorderSide(color: instrumentLine),
        left: BorderSide(color: instrumentLine),
      ),
    ),
    child: Material(
      type: MaterialType.transparency,
      child: ListView(
        key: const ValueKey('campaign-controls'),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 20),
        children: [
          if (state.defeated)
            _defeatCard()
          else ...[
            _objectiveCard(state),
            if (_preview != null) _previewCard(),
            if (_preview == null) ...[
              _events(state),
              if (state.site == CampaignSiteId.refuge)
                _refugeActions(state)
              else ...[
                _magicActions(state, pack),
                const SizedBox(height: 8),
                _nearbyActions(state, pack),
                const SizedBox(height: 8),
                _pointList(state, pack),
              ],
            ],
          ],
        ],
      ),
    ),
  );

  Widget _objectiveCard(CampaignState state) {
    final spring = state.completedQuests.contains('spring');
    final atlas = state.completedQuests.contains('atlas');
    return AtlasPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Eyebrow('Expedition record'),
          const SizedBox(height: 5),
          Text(
            spring && atlas
                ? 'Both field problems are settled. Continue to develop or revisit consequences.'
                : '${spring ? '✓' : '○'} Divided spring   ${atlas ? '✓' : '○'} Field atlas',
          ),
          if (state.springOutcome != null)
            Text(
              'Spring: ${state.springOutcome}',
              style: const TextStyle(color: instrumentMuted),
            ),
          if (state.atlasOutcome != null)
            Text(
              'Atlas: ${state.atlasOutcome}',
              style: const TextStyle(color: instrumentMuted),
            ),
          if (!spring && state.site == CampaignSiteId.glasshouse)
            const Text(
              'Record the allocation, choose who the conserved water supports, and hear Mera. Restricted territories warn before escalating.',
              style: TextStyle(color: instrumentMuted),
            ),
          if (!atlas && state.site == CampaignSiteId.serviceCourt)
            const Text(
              'Record court history, secure the one fragile sheet, hear Sile, and prove either a body or blocked/open Force contrast.',
              style: TextStyle(color: instrumentMuted),
            ),
          if (state.cargo != null)
            Text(
              'Carrying: ${state.cargo} · unsecured',
              style: const TextStyle(color: Color(0xffffd893)),
            ),
        ],
      ),
    );
  }

  Widget _events(CampaignState state) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Semantics(
      liveRegion: true,
      child: Text(
        state.recentEvents.isEmpty
            ? 'Tap a floor cell or choose a named point. Every commitment follows an exact preview.'
            : state.recentEvents.take(2).join('\n'),
        key: const ValueKey('campaign-events'),
        style: const TextStyle(color: instrumentMuted),
      ),
    ),
  );

  Widget _previewCard() {
    final preview = _preview!;
    return AtlasPanel(
      key: const ValueKey('campaign-preview'),
      raised: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(preview.valid ? 'Preview' : 'Blocked'),
          const SizedBox(height: 5),
          Text(preview.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 5),
          Text(preview.detail),
          if (preview.recipients.isNotEmpty)
            Text(
              'Known recipients: ${preview.recipients.join(', ')}',
              style: const TextStyle(color: instrumentMuted),
            ),
          if (preview.losses.isNotEmpty)
            Text(
              'Known loss: ${preview.losses.join(', ')}',
              style: const TextStyle(color: Color(0xffffaa88)),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  key: const ValueKey('campaign-commit'),
                  onPressed: preview.valid && !_session.busy ? _commit : null,
                  child: Text(
                    preview.cost > 0
                        ? 'Commit · ${preview.cost} Focus'
                        : 'Commit',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => setState(() {
                  _staged = null;
                  _preview = null;
                }),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _refugeActions(CampaignState state) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Eyebrow('Prepare and depart'),
      const SizedBox(height: 6),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton(
            key: const ValueKey('depart-glasshouse'),
            onPressed: () =>
                _stage('depart', detail: CampaignSiteId.glasshouse.name),
            child: const Text('Buried glasshouse'),
          ),
          FilledButton(
            key: const ValueKey('depart-service-court'),
            onPressed: () =>
                _stage('depart', detail: CampaignSiteId.serviceCourt.name),
            child: const Text('Service court'),
          ),
          OutlinedButton(
            onPressed: _showPreparation,
            child: const Text('Grimoire'),
          ),
          OutlinedButton(
            onPressed:
                state.cargo == 'fragile-paper' ||
                    state.fragilePaperStatus == 'secured'
                ? () => _stage('interact', detail: 'archive')
                : null,
            child: Text(
              state.fragilePaperStatus == 'secured'
                  ? 'Retrieve paper'
                  : 'Secure paper',
            ),
          ),
          if (!state.completedQuests.contains('atlas')) ...[
            OutlinedButton(
              key: const ValueKey('settle-atlas-private'),
              onPressed: () => _stage('settle', detail: 'atlas:private'),
              child: const Text('Atlas · private'),
            ),
            OutlinedButton(
              key: const ValueKey('settle-atlas-practical'),
              onPressed: () => _stage('settle', detail: 'atlas:practical'),
              child: const Text('Atlas · publish'),
            ),
            for (final community in const [
              ('custodians', 'Custodians'),
              ('rootbound', 'Rootbound'),
              ('hearth', 'Hearth'),
            ])
              OutlinedButton(
                onPressed: () =>
                    _stage('settle', detail: 'atlas:${community.$1}'),
                child: Text('Atlas · ${community.$2}'),
              ),
          ],
          if (state.level >= 3 &&
              state.vitalityPoints + state.focusPoints < 2) ...[
            OutlinedButton(
              onPressed: () => _stage('develop', detail: 'vitality'),
              child: const Text('Develop Vitality'),
            ),
            OutlinedButton(
              onPressed: () => _stage('develop', detail: 'focus'),
              child: const Text('Develop Focus'),
            ),
          ],
        ],
      ),
    ],
  );

  Widget _magicActions(CampaignState state, CampaignPack pack) {
    _spellIndex = _spellIndex.clamp(0, state.prepared.length - 1);
    final perceivedIntentions = CampaignRules.perceivedIntentions(state, pack);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('Ordinary and prepared actions'),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var index = 0; index < state.prepared.length; index++)
              ChoiceChip(
                key: ValueKey('spell-${state.prepared[index]}'),
                selected: _spellIndex == index,
                onSelected: (_) => setState(() => _spellIndex = index),
                label: Text(campaignRecipes[state.prepared[index]]!.label),
              ),
            OutlinedButton(
              key: const ValueKey('cast-selected'),
              onPressed: _target == null
                  ? null
                  : () => _stage(
                      'cast',
                      target: _target,
                      detail: state.prepared[_spellIndex],
                    ),
              child: const Text('Preview cast'),
            ),
            OutlinedButton(
              key: const ValueKey('campaign-channel'),
              onPressed: () => _stage('channel'),
              child: const Text('Channel'),
            ),
            OutlinedButton(
              key: const ValueKey('campaign-wait'),
              onPressed: () => _stage('wait'),
              child: const Text('Wait'),
            ),
            if (state.cargo == 'fragile-paper' && _target != null)
              OutlinedButton(
                key: const ValueKey('place-paper'),
                onPressed: () => _stage('place', target: _target),
                child: const Text('Place paper'),
              ),
            if (CampaignRules.actorAt(state, _target) case final actor?
                when actor.cell.distance(state.player) == 1)
              OutlinedButton(
                onPressed: () => _stage('contact', target: actor.cell),
                child: Text('Contact ${actor.id}'),
              ),
          ],
        ),
        if (perceivedIntentions.isNotEmpty) ...[
          const SizedBox(height: 6),
          for (final intent in perceivedIntentions)
            Text('⚠ $intent', style: const TextStyle(color: Color(0xffffce84))),
        ],
      ],
    );
  }

  Widget _nearbyActions(CampaignState state, CampaignPack pack) {
    final location = pack.locations[state.site]!;
    final actors = state.actors.values.where(
      (actor) =>
          actor.alive &&
          actor.site == state.site &&
          actor.cell.distance(state.player) <= 1,
    );
    final points = location.points.values.where(
      (point) =>
          _pointAvailable(state, point) &&
          !{'researcher', 'inhabitant', 'sentinel'}.contains(point.kind) &&
          CampaignRules.pointCell(state, point).distance(state.player) <= 1,
    );
    if (actors.isEmpty && points.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('Within reach'),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final actor in actors)
              OutlinedButton(
                onPressed: () => _stage('talk', detail: actor.id),
                child: Text(
                  actor.id == 'sile' && !state.gateOpen
                      ? 'Ask Sile: open gate'
                      : 'Speak: ${actor.id}',
                ),
              ),
            for (final point in points)
              if (point.id == 'spring-valve') ...[
                for (final mode in const [
                  ('leftOnly', 'Nursery 2 · Hearth 0'),
                  ('split', 'Split 1 · 1'),
                  ('rightOnly', 'Nursery 0 · Hearth 2'),
                ])
                  if (mode.$1 != state.waterAllocation &&
                      !(state.manifest.history == HistoryFamily.brokenSharing &&
                          mode.$1 == 'split'))
                    OutlinedButton(
                      onPressed: () =>
                          _stage('interact', detail: 'spring-valve:${mode.$1}'),
                      child: Text(mode.$2),
                    ),
                if (!state.completedQuests.contains('spring')) ...[
                  OutlinedButton(
                    key: const ValueKey('settle-spring-preserve'),
                    onPressed: () =>
                        _stage('settle', detail: 'spring:preserve'),
                    child: const Text('Declare · preserve'),
                  ),
                  OutlinedButton(
                    key: const ValueKey('settle-spring-restore'),
                    onPressed: () => _stage('settle', detail: 'spring:restore'),
                    child: const Text('Declare · restore'),
                  ),
                  if (state.manifest.history != HistoryFamily.brokenSharing)
                    OutlinedButton(
                      key: const ValueKey('settle-spring-share'),
                      onPressed: () => _stage('settle', detail: 'spring:share'),
                      child: const Text('Declare · share'),
                    ),
                ],
              ] else if (point.id == 'service-gate')
                OutlinedButton(
                  onPressed: () => _stage(
                    'interact',
                    detail: 'service-gate:${state.gateOpen ? 'close' : 'open'}',
                  ),
                  child: Text(state.gateOpen ? 'Close gate' : 'Open gate'),
                )
              else
                OutlinedButton(
                  onPressed: () => _stage('interact', detail: point.id),
                  child: Text(
                    point.id == 'fragile-paper'
                        ? 'Pick up: ${point.label}'
                        : 'Inspect: ${point.label}',
                  ),
                ),
          ],
        ),
      ],
    );
  }

  Widget _pointList(CampaignState state, CampaignPack pack) {
    final location = pack.locations[state.site]!;
    return ExpansionTile(
      key: const ValueKey('campaign-points'),
      initiallyExpanded: true,
      tilePadding: EdgeInsets.zero,
      title: const Text(
        'Named points',
        style: TextStyle(fontFamily: 'Alegreya', fontSize: 21),
      ),
      subtitle: const Text(
        'Preview a paid route; inhabitants and gates stop traversal.',
      ),
      children: [
        for (final point in location.points.values)
          if (_pointAvailable(state, point))
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                point.kind == 'sentinel'
                    ? Icons.warning_amber
                    : point.kind == 'researcher' || point.kind == 'inhabitant'
                    ? Icons.person_outline
                    : Icons.place_outlined,
              ),
              title: Text(point.label),
              subtitle: Text(
                '${point.kind} · cell ${location.displayCell(CampaignRules.pointCell(state, point), state.manifest.transform)}',
              ),
              trailing: TextButton(
                onPressed: () {
                  final target = CampaignRules.pointCell(state, point);
                  setState(() => _target = target);
                  _stage('move', target: target);
                },
                child: const Text('Route'),
              ),
            ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.exit_to_app),
          title: const Text('Site exit'),
          trailing: state.player == location.construction.exit
              ? FilledButton(
                  key: const ValueKey('campaign-return'),
                  onPressed: () => _stage('return'),
                  child: const Text('Return'),
                )
              : TextButton(
                  key: const ValueKey('route-exit'),
                  onPressed: () {
                    setState(() => _target = location.construction.exit);
                    _stage('move', target: location.construction.exit);
                  },
                  child: const Text('Route'),
                ),
        ),
      ],
    );
  }

  bool _pointAvailable(CampaignState state, BoundPoint point) =>
      switch (point.id) {
        'fragile-paper' => state.fragilePaperStatus == 'loose',
        'nursery-specimen' => state.nurseryHp > 0,
        _ => true,
      };

  Widget _defeatCard() => Center(
    child: AtlasPanel(
      raised: true,
      child: Column(
        children: [
          const Icon(Icons.broken_image_outlined, size: 42),
          Text(
            'Expedition defeated',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const Text(
            'Unsecured paper will be lost. Knowledge, experience, secured records, inhabitants, and environmental state remain.',
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const ValueKey('campaign-recover'),
            onPressed: () => _stage('recover'),
            child: const Text('Preview recovery'),
          ),
          if (_preview != null) ...[const SizedBox(height: 8), _previewCard()],
        ],
      ),
    ),
  );

  Future<void> _showJournal() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      final state = _session.state!;
      return SafeArea(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: .78,
          builder: (context, controller) => ListView(
            controller: controller,
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Field journal',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text(
                '${state.manifest.history.label} · ${state.manifest.transform.label} · cycle ${state.cycle}',
                style: const TextStyle(color: instrumentMuted),
              ),
              const SizedBox(height: 16),
              const Eyebrow('Prepared grimoire'),
              for (final id in state.prepared)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(campaignRecipes[id]!.label),
                  trailing: Text('${campaignRecipes[id]!.cost} Focus'),
                ),
              const Divider(),
              const Eyebrow('Chronicle'),
              for (final line in state.journal.reversed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Text(line),
                ),
            ],
          ),
        ),
      );
    },
  );

  Future<void> _showPreparation() => showModalBottomSheet<void>(
    context: context,
    builder: (context) {
      final state = _session.state!;
      final known = campaignRecipes.keys.where(
        (id) => state.knowledge.contains('recipe:$id'),
      );
      return SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Preparation bench',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const Text(
              'Exactly three recipes are prepared. Changes are zero-cycle and durable.',
            ),
            for (final id in known)
              CheckboxListTile(
                value: state.prepared.contains(id),
                title: Text(campaignRecipes[id]!.label),
                subtitle: Text('${campaignRecipes[id]!.cost} Focus'),
                onChanged: (_) {
                  Navigator.pop(context);
                  _stage('prepare', detail: id);
                },
              ),
          ],
        ),
      );
    },
  );

  Future<void> _showSettings() => showModalBottomSheet<void>(
    context: context,
    builder: (context) => SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Presentation',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          SwitchListTile(
            title: const Text('Mute sound'),
            subtitle: const Text('All warnings and outcomes remain visible.'),
            value: _preferences.muted,
            onChanged: (value) {
              _preferences.muted = value;
              unawaited(_preferences.save());
            },
          ),
          SwitchListTile(
            title: const Text('Reduced motion'),
            subtitle: const Text(
              'Campaign facts never depend on animation timing.',
            ),
            value: _preferences.reducedMotion,
            onChanged: (value) {
              _preferences.reducedMotion = value;
              unawaited(_preferences.save());
            },
          ),
          ListTile(
            title: const Text('Alternate input'),
            subtitle: const Text(
              'Arrow keys / WASD preview one step; Enter commits; C previews Channel. The controller Wait action previews Wait. Standard controls use the same command boundary.',
            ),
            trailing: IconButton(
              tooltip: 'Enable sound after user activation',
              onPressed: _preferences.activateSound,
              icon: const Icon(Icons.volume_up_outlined),
            ),
          ),
        ],
      ),
    ),
  );
}
