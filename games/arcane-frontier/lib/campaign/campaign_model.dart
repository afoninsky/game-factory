import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;

import '../game/laboratory.dart'
    show Cell, Direction, alignedDirection, clearCorner;
import 'campaign_content.dart';

const campaignSaveSchema = 'arcane-frontier-campaign-save-v1';
const campaignRulesVersion = 'm1-b1-w2-first-playable-v1';

const campaignRecipes = <String, CampaignRecipe>{
  'sear-touch': CampaignRecipe('Sear · Touch', 1, 'heat', 'touch'),
  'cool-touch': CampaignRecipe('Cool · Touch', 1, 'cold', 'touch'),
  'impulse-touch': CampaignRecipe('Impulse · Touch', 2, 'force', 'touch'),
  'sear-line': CampaignRecipe('Sear · Line', 3, 'heat', 'line'),
  'cool-line': CampaignRecipe('Cool · Line', 3, 'cold', 'line'),
  'impulse-line': CampaignRecipe('Impulse · Line', 6, 'force', 'line'),
  'aegis-touch': CampaignRecipe('Aegis · Touch', 2, 'guard', 'touch'),
  'sear-sigil': CampaignRecipe('Sear · Sigil', 2, 'heat', 'sigil'),
  'gentle-sear-touch': CampaignRecipe(
    'Gentle Sear · Touch',
    1,
    'gentleHeat',
    'touch',
  ),
  'gentle-sear-line': CampaignRecipe(
    'Gentle Sear · Line',
    3,
    'gentleHeat',
    'line',
  ),
  'gentle-sear-sigil': CampaignRecipe(
    'Gentle Sear · Sigil',
    2,
    'gentleHeat',
    'sigil',
  ),
  'draw-impulse-line': CampaignRecipe(
    'Draw Impulse · Line',
    6,
    'drawForce',
    'line',
  ),
};

final class CampaignRecipe {
  const CampaignRecipe(this.label, this.cost, this.effect, this.form);
  final String label, effect, form;
  final int cost;
}

final class CampaignActorState {
  CampaignActorState({
    required this.id,
    required this.site,
    required this.cell,
    required this.hp,
    required this.focus,
    required this.kind,
    required this.disposition,
    this.alive = true,
    this.shield = 0,
    this.shieldBoundaries = 0,
    this.shieldInstalledCycle = -1,
    this.wetDryRemaining = 0,
  }) : maxHp = hp,
       maxFocus = focus;

  CampaignActorState._({
    required this.id,
    required this.site,
    required this.cell,
    required this.hp,
    required this.maxHp,
    required this.focus,
    required this.maxFocus,
    required this.kind,
    required this.disposition,
    required this.alive,
    required this.shield,
    required this.shieldBoundaries,
    required this.shieldInstalledCycle,
    required this.wetDryRemaining,
  });

  final String id, kind;
  final CampaignSiteId site;
  Cell cell;
  int hp, maxHp, focus, maxFocus;
  String disposition;
  bool alive;
  int shield, shieldBoundaries, shieldInstalledCycle, wetDryRemaining;

  CampaignActorState copy() => CampaignActorState._(
    id: id,
    site: site,
    cell: cell,
    hp: hp,
    maxHp: maxHp,
    focus: focus,
    maxFocus: maxFocus,
    kind: kind,
    disposition: disposition,
    alive: alive,
    shield: shield,
    shieldBoundaries: shieldBoundaries,
    shieldInstalledCycle: shieldInstalledCycle,
    wetDryRemaining: wetDryRemaining,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'site': site.name,
    'cell': cell.toJson(),
    'hp': hp,
    'maxHp': maxHp,
    'focus': focus,
    'maxFocus': maxFocus,
    'kind': kind,
    'disposition': disposition,
    'alive': alive,
    'shield': shield,
    'shieldBoundaries': shieldBoundaries,
    'shieldInstalledCycle': shieldInstalledCycle,
    'wetDryRemaining': wetDryRemaining,
  };

  factory CampaignActorState.fromJson(Object? value) {
    final map = value as Map<String, Object?>;
    return CampaignActorState._(
      id: map['id']! as String,
      site: CampaignSiteId.values.byName(map['site']! as String),
      cell: Cell.fromJson(map['cell']),
      hp: map['hp']! as int,
      maxHp: map['maxHp']! as int,
      focus: map['focus']! as int,
      maxFocus: map['maxFocus']! as int,
      kind: map['kind']! as String,
      disposition: map['disposition']! as String,
      alive: map['alive']! as bool,
      shield: map['shield']! as int,
      shieldBoundaries: map['shieldBoundaries']! as int,
      shieldInstalledCycle: map['shieldInstalledCycle']! as int,
      wetDryRemaining: map['wetDryRemaining']! as int,
    );
  }
}

final class CampaignIntent {
  const CampaignIntent(this.actorId, this.kind, this.target, this.label);
  final String actorId, kind, label;
  final Cell target;
  Map<String, Object> toJson() => {
    'actorId': actorId,
    'kind': kind,
    'target': target.toJson(),
    'label': label,
  };
  factory CampaignIntent.fromJson(Object? value) {
    final map = value as Map<String, Object?>;
    return CampaignIntent(
      map['actorId']! as String,
      map['kind']! as String,
      Cell.fromJson(map['target']),
      map['label']! as String,
    );
  }
}

final class CampaignCommand {
  const CampaignCommand({
    required this.id,
    required this.expectedRevision,
    required this.kind,
    this.target,
    this.detail,
  });
  final String id, kind;
  final int expectedRevision;
  final Cell? target;
  final String? detail;

  Map<String, Object?> toJson() => {
    'id': id,
    'expectedRevision': expectedRevision,
    'kind': kind,
    'target': target?.toJson(),
    'detail': detail,
  };
  String get canonical => stableCampaignJson(toJson());
}

final class CampaignPreview {
  const CampaignPreview({
    required this.valid,
    required this.title,
    required this.detail,
    this.cost = 0,
    this.cells = const [],
    this.recipients = const [],
    this.losses = const [],
  });
  final bool valid;
  final String title, detail;
  final int cost;
  final List<Cell> cells;
  final List<String> recipients, losses;
}

final class CampaignResolution {
  const CampaignResolution(
    this.state,
    this.accepted,
    this.reason, {
    this.replayed = false,
  });
  final CampaignState state;
  final bool accepted, replayed;
  final String reason;
}

final class CampaignState {
  CampaignState._();

  late CampaignManifest manifest;
  late String worldId;
  int revision = 0;
  int cycle = 0;
  CampaignSiteId site = CampaignSiteId.refuge;
  late Cell player;
  int hp = 6, maxHp = 6, focus = 12, maxFocus = 12, shield = 0;
  int shieldBoundaries = 0, shieldInstalledCycle = -1;
  int wetDryRemaining = 0;
  String? maintainedAegisTarget;
  CampaignSiteId? sigilSite;
  Cell? sigilCell;
  String? sigilEffect;
  int sigilBoundaries = 0, sigilInstalledCycle = -1;
  int xp = 0, level = 1, vitalityPoints = 0, focusPoints = 0;
  bool defeated = false, atMenu = false;
  String waterAllocation = 'leftOnly';
  bool gateOpen = false, timberBurning = false, timberSpent = false;
  int timberFlameRemaining = 0;
  int nurseryHp = 3, nurseryMaxHp = 3, nurseryShield = 0;
  int nurseryShieldBoundaries = 0, nurseryShieldInstalledCycle = -1;
  int nurseryWetDryRemaining = 0;
  String fragilePaperStatus = 'loose';
  late Cell fragilePaperCell;
  late Cell weightCell;
  String? cargo;
  String? springOutcome, atlasOutcome;
  final Set<String> frozenWater = {};
  final Set<String> secured = {};
  final Set<String> knowledge = {};
  final Set<String> observations = {};
  final Set<String> awards = {};
  final Set<String> completedQuests = {};
  final Set<String> visitedSites = {};
  final Set<String> permissions = {};
  final Map<String, int> warningGrace = {};
  final List<String> prepared = [];
  final Map<String, CampaignActorState> actors = {};
  final Map<String, CampaignIntent> intentions = {};
  final Map<String, String> commandPayloads = {};
  final Map<String, String> commandReceipts = {};
  final Map<String, Set<Cell>> seenCells = {};
  final Map<String, Cell> lastSeenActors = {};
  final Map<String, int> localCycles = {};
  final List<String> journal = [];
  final List<String> recentEvents = [];

  factory CampaignState.begin(CampaignManifest manifest) {
    final state = CampaignState._()
      ..manifest = manifest
      ..worldId = manifest.id
      ..waterAllocation = CampaignPack(manifest).startingAllocation
      ..knowledge.addAll({
        'recipe:sear-touch',
        'recipe:cool-touch',
        'recipe:impulse-touch',
        'recipe:sear-line',
        'recipe:cool-line',
        'recipe:impulse-line',
        'recipe:aegis-touch',
        'history:${manifest.history.name}',
      })
      ..prepared.addAll(['sear-touch', 'cool-touch', 'impulse-touch'])
      ..visitedSites.add(CampaignSiteId.refuge.name)
      ..journal.add(
        'The Field Atlas admits ${manifest.history.label.toLowerCase()} under '
        '${manifest.transform.label.toLowerCase()}. Two unresolved sites remain.',
      );
    final pack = CampaignPack(manifest);
    state.player = pack.locations[CampaignSiteId.refuge]!.construction.entry;
    state.fragilePaperCell = pack
        .locations[CampaignSiteId.serviceCourt]!
        .points['fragile-paper']!
        .cell;
    state.weightCell =
        pack.locations[CampaignSiteId.serviceCourt]!.points['weight']!.cell;
    void actor(
      String id,
      CampaignSiteId site,
      int hp,
      int focus,
      String kind,
      String disposition,
    ) {
      state.actors[id] = CampaignActorState(
        id: id,
        site: site,
        cell: pack.locations[site]!.points[id]!.cell,
        hp: hp,
        focus: focus,
        kind: kind,
        disposition: disposition,
      );
    }

    actor('mera', CampaignSiteId.glasshouse, 7, 12, 'researcher', 'excluding');
    actor(
      'custodian-sentinel',
      CampaignSiteId.glasshouse,
      8,
      10,
      'sentinel',
      'excluding',
    );
    actor('warden', CampaignSiteId.glasshouse, 9, 6, 'warden', 'excluding');
    actor(
      'rootbound-sentinel',
      CampaignSiteId.serviceCourt,
      8,
      10,
      'sentinel',
      'excluding',
    );
    actor('sile', CampaignSiteId.serviceCourt, 7, 8, 'researcher', 'welcoming');
    actor('porter', CampaignSiteId.serviceCourt, 8, 8, 'porter', 'cautious');
    CampaignRules._observe(state, pack);
    CampaignRules._initializeIntentions(state);
    return state;
  }

  CampaignState copy() => CampaignState.decode(encode());

  Map<String, Object?> toJson() => {
    'schema': campaignSaveSchema,
    'rulesVersion': campaignRulesVersion,
    'contentVersion': campaignContentVersion,
    'worldId': worldId,
    'manifest': manifest.toJson(),
    'revision': revision,
    'cycle': cycle,
    'site': site.name,
    'player': player.toJson(),
    'hp': hp,
    'maxHp': maxHp,
    'focus': focus,
    'maxFocus': maxFocus,
    'shield': shield,
    'shieldBoundaries': shieldBoundaries,
    'shieldInstalledCycle': shieldInstalledCycle,
    'wetDryRemaining': wetDryRemaining,
    'maintainedAegisTarget': maintainedAegisTarget,
    'sigilSite': sigilSite?.name,
    'sigilCell': sigilCell?.toJson(),
    'sigilEffect': sigilEffect,
    'sigilBoundaries': sigilBoundaries,
    'sigilInstalledCycle': sigilInstalledCycle,
    'xp': xp,
    'level': level,
    'vitalityPoints': vitalityPoints,
    'focusPoints': focusPoints,
    'defeated': defeated,
    'atMenu': atMenu,
    'waterAllocation': waterAllocation,
    'gateOpen': gateOpen,
    'timberBurning': timberBurning,
    'timberSpent': timberSpent,
    'timberFlameRemaining': timberFlameRemaining,
    'nurseryHp': nurseryHp,
    'nurseryMaxHp': nurseryMaxHp,
    'nurseryShield': nurseryShield,
    'nurseryShieldBoundaries': nurseryShieldBoundaries,
    'nurseryShieldInstalledCycle': nurseryShieldInstalledCycle,
    'nurseryWetDryRemaining': nurseryWetDryRemaining,
    'fragilePaperStatus': fragilePaperStatus,
    'fragilePaperCell': fragilePaperCell.toJson(),
    'weightCell': weightCell.toJson(),
    'cargo': cargo,
    'springOutcome': springOutcome,
    'atlasOutcome': atlasOutcome,
    'frozenWater': frozenWater.toList()..sort(),
    'secured': secured.toList()..sort(),
    'knowledge': knowledge.toList()..sort(),
    'observations': observations.toList()..sort(),
    'awards': awards.toList()..sort(),
    'completedQuests': completedQuests.toList()..sort(),
    'visitedSites': visitedSites.toList()..sort(),
    'permissions': permissions.toList()..sort(),
    'warningGrace': warningGrace,
    'prepared': prepared,
    'actors': actors.map((key, value) => MapEntry(key, value.toJson())),
    'intentions': intentions.map((key, value) => MapEntry(key, value.toJson())),
    'commandPayloads': commandPayloads,
    'commandReceipts': commandReceipts,
    'seenCells': seenCells.map(
      (key, value) => MapEntry(
        key,
        (value.toList()..sort(_compareCells))
            .map((cell) => cell.toJson())
            .toList(),
      ),
    ),
    'lastSeenActors': lastSeenActors.map(
      (key, value) => MapEntry(key, value.toJson()),
    ),
    'localCycles': localCycles,
    'journal': journal,
    'recentEvents': recentEvents,
  };

  String encode() => stableCampaignJson(toJson());

  factory CampaignState.decode(String raw) {
    final value = jsonDecode(raw);
    if (value is! Map<String, dynamic> ||
        value['schema'] != campaignSaveSchema ||
        value['rulesVersion'] != campaignRulesVersion ||
        value['contentVersion'] != campaignContentVersion) {
      throw const FormatException('Incompatible campaign save');
    }
    final state = CampaignState._()
      ..manifest = CampaignManifest.fromJson(value['manifest'])
      ..worldId = value['worldId'] as String
      ..revision = value['revision'] as int
      ..cycle = value['cycle'] as int
      ..site = CampaignSiteId.values.byName(value['site'] as String)
      ..player = Cell.fromJson(value['player'])
      ..hp = value['hp'] as int
      ..maxHp = value['maxHp'] as int
      ..focus = value['focus'] as int
      ..maxFocus = value['maxFocus'] as int
      ..shield = value['shield'] as int
      ..shieldBoundaries = value['shieldBoundaries'] as int
      ..shieldInstalledCycle = value['shieldInstalledCycle'] as int
      ..wetDryRemaining = value['wetDryRemaining'] as int
      ..maintainedAegisTarget = value['maintainedAegisTarget'] as String?
      ..sigilSite = value['sigilSite'] == null
          ? null
          : CampaignSiteId.values.byName(value['sigilSite'] as String)
      ..sigilCell = value['sigilCell'] == null
          ? null
          : Cell.fromJson(value['sigilCell'])
      ..sigilEffect = value['sigilEffect'] as String?
      ..sigilBoundaries = value['sigilBoundaries'] as int
      ..sigilInstalledCycle = value['sigilInstalledCycle'] as int
      ..xp = value['xp'] as int
      ..level = value['level'] as int
      ..vitalityPoints = value['vitalityPoints'] as int
      ..focusPoints = value['focusPoints'] as int
      ..defeated = value['defeated'] as bool
      ..atMenu = value['atMenu'] as bool
      ..waterAllocation = value['waterAllocation'] as String
      ..gateOpen = value['gateOpen'] as bool
      ..timberBurning = value['timberBurning'] as bool
      ..timberSpent = value['timberSpent'] as bool
      ..timberFlameRemaining = value['timberFlameRemaining'] as int
      ..nurseryHp = value['nurseryHp'] as int
      ..nurseryMaxHp = value['nurseryMaxHp'] as int
      ..nurseryShield = value['nurseryShield'] as int
      ..nurseryShieldBoundaries = value['nurseryShieldBoundaries'] as int
      ..nurseryShieldInstalledCycle =
          value['nurseryShieldInstalledCycle'] as int
      ..nurseryWetDryRemaining = value['nurseryWetDryRemaining'] as int
      ..fragilePaperStatus = value['fragilePaperStatus'] as String
      ..fragilePaperCell = Cell.fromJson(value['fragilePaperCell'])
      ..weightCell = Cell.fromJson(value['weightCell'])
      ..cargo = value['cargo'] as String?
      ..springOutcome = value['springOutcome'] as String?
      ..atlasOutcome = value['atlasOutcome'] as String?;
    void strings(String key, Set<String> target) =>
        target.addAll((value[key] as List).cast<String>());
    strings('secured', state.secured);
    strings('frozenWater', state.frozenWater);
    strings('knowledge', state.knowledge);
    strings('observations', state.observations);
    strings('awards', state.awards);
    strings('completedQuests', state.completedQuests);
    strings('visitedSites', state.visitedSites);
    strings('permissions', state.permissions);
    state.warningGrace.addAll(
      (value['warningGrace'] as Map<String, dynamic>).cast<String, int>(),
    );
    state.prepared.addAll((value['prepared'] as List).cast<String>());
    for (final entry in (value['actors'] as Map<String, dynamic>).entries) {
      state.actors[entry.key] = CampaignActorState.fromJson(entry.value);
    }
    for (final entry in (value['intentions'] as Map<String, dynamic>).entries) {
      state.intentions[entry.key] = CampaignIntent.fromJson(entry.value);
    }
    state.commandPayloads.addAll(
      (value['commandPayloads'] as Map<String, dynamic>).cast<String, String>(),
    );
    state.commandReceipts.addAll(
      (value['commandReceipts'] as Map<String, dynamic>).cast<String, String>(),
    );
    for (final entry in (value['seenCells'] as Map<String, dynamic>).entries) {
      state.seenCells[entry.key] = {
        for (final cell in entry.value as List) Cell.fromJson(cell),
      };
    }
    for (final entry
        in (value['lastSeenActors'] as Map<String, dynamic>).entries) {
      state.lastSeenActors[entry.key] = Cell.fromJson(entry.value);
    }
    state.localCycles.addAll(
      (value['localCycles'] as Map<String, dynamic>).cast<String, int>(),
    );
    state.journal.addAll((value['journal'] as List).cast<String>());
    state.recentEvents.addAll((value['recentEvents'] as List).cast<String>());
    final errors = CampaignRules.invariantViolations(
      state,
      CampaignPack(state.manifest),
    );
    if (errors.isNotEmpty) {
      throw FormatException('Invalid campaign save: ${errors.join(', ')}');
    }
    return state;
  }
}

abstract final class CampaignRules {
  static const Set<String> _waterIds = {
    'water-nursery-0',
    'water-nursery-1',
    'water-hearth-0',
    'water-hearth-1',
  };

  static Set<String> _activeWaterIds(CampaignState state) =>
      switch (state.waterAllocation) {
        'leftOnly' => const {'water-nursery-0', 'water-nursery-1'},
        'rightOnly' => const {'water-hearth-0', 'water-hearth-1'},
        _ => const {'water-nursery-0', 'water-hearth-0'},
      };

  static CampaignPreview preview(
    CampaignState state,
    CampaignCommand command,
    CampaignPack pack,
  ) {
    CampaignPreview invalid(String detail) =>
        CampaignPreview(valid: false, title: 'Blocked', detail: detail);
    if (state.defeated && command.kind != 'recover' && command.kind != 'menu') {
      return invalid('Recover at the refuge before taking another action.');
    }
    if (command.expectedRevision != state.revision) {
      return invalid('The world changed. Preview this action again.');
    }
    final location = pack.locations[state.site]!;
    switch (command.kind) {
      case 'wait':
        return const CampaignPreview(
          valid: true,
          title: 'Wait one opportunity',
          detail: 'Spend one local cycle. This grants no Focus, HP, finding or reward; saved intentions and the environment still resolve.',
        );
      case 'move':
        if (state.site == CampaignSiteId.refuge && command.target == null) {
          return invalid('Choose a destination cell.');
        }
        final target = command.target;
        if (target == null) return invalid('Choose a destination cell.');
        final route = pathTo(state, pack, target);
        if (route.isEmpty) {
          return invalid(
            'That cell has no safe route from the current position.',
          );
        }
        if (route.length == 1) {
          return invalid('The explorer is already at that cell.');
        }
        return CampaignPreview(
          valid: true,
          title: 'Move one step',
          detail:
              'One paid cycle toward ${route.last}. Current published intentions '
              'resolve against their shown cells, then hazards and new intentions.',
          cells: route,
        );
      case 'depart':
        if (state.site != CampaignSiteId.refuge) {
          return invalid('Return to the refuge before choosing another site.');
        }
        final target = CampaignSiteId.values.byName(command.detail!);
        if (target == CampaignSiteId.refuge) {
          return invalid('Choose an expedition site.');
        }
        return CampaignPreview(
          valid: true,
          title: 'Depart for ${target.label}',
          detail:
              'Costs one world cycle. Focus and wounds carry into the site.',
        );
      case 'return':
        if (state.site == CampaignSiteId.refuge) {
          return invalid('Already at the refuge.');
        }
        if (state.player != location.construction.exit) {
          return invalid('Reach the marked exit before returning.');
        }
        return const CampaignPreview(
          valid: true,
          title: 'Return to the refuge',
          detail:
              'Costs one cycle. There is no automatic healing or Focus refill.',
        );
      case 'channel':
        if (state.site == CampaignSiteId.refuge) {
          return invalid(
            'Channel requires expedition pressure; the refuge cannot refill Focus.',
          );
        }
        if (state.focus >= state.maxFocus) {
          return invalid('Focus is already full.');
        }
        return CampaignPreview(
          valid: true,
          title: 'Channel',
          detail:
              'Release your maintained Aegis. Recover 4 Focus if unharmed, '
              '2 if harmed, and 0 if displaced or defeated.',
          losses: state.maintainedAegisTarget != null || state.sigilCell != null
              ? const ['Owned maintained magic']
              : const [],
        );
      case 'contact':
        final actor = actorAt(state, command.target);
        if (actor == null ||
            !actor.alive ||
            actor.cell.distance(state.player) != 1) {
          return invalid('Contact requires a living adjacent inhabitant.');
        }
        if (actor.kind == 'porter') {
          return invalid('The ceramic porter cannot be targeted by Contact.');
        }
        if (actor.kind == 'sentinel' &&
            state.observations.contains('brace:${actor.id}:physical')) {
          return invalid(
            '${actor.id} has braced against repeated Contact. Displace it before striking again.',
          );
        }
        return CampaignPreview(
          valid: true,
          title: 'Contact ${actor.id}',
          detail:
              '${math.max(0, 1 + _physicalModifier(state, actor))} physical damage after the visible body modifier, before intentions resolve.',
          recipients: [actor.id],
        );
      case 'cast':
        final recipe = campaignRecipes[command.detail];
        if (recipe == null || !state.prepared.contains(command.detail)) {
          return invalid('That recipe is not prepared.');
        }
        if (state.focus < recipe.cost) {
          return invalid(
            'Requires ${recipe.cost} Focus; ${state.focus} available.',
          );
        }
        final target = command.target;
        if (target == null) return invalid('Choose an exact target cell.');
        if (!visibleCells(state, pack).contains(target)) {
          return invalid('Not currently visible.');
        }
        final cells = _spellCells(state, target, recipe.form, location);
        if (cells.isEmpty) {
          return invalid('Target is outside the admitted form.');
        }
        if (recipe.form == 'sigil' &&
            (target == state.player ||
                !_landingAvailable(state, target, location))) {
          return invalid(
            'Sigil needs one empty, visible, walkable Touch cell.',
          );
        }
        final affectsPresentPoint = location.points.values.any(
          (point) =>
              _pointPresent(state, point) &&
              cells.contains(pointCell(state, point)),
        );
        if (target == state.player &&
            recipe.effect != 'guard' &&
            !affectsPresentPoint) {
          return invalid(
            'Only a support Touch may target the explorer directly.',
          );
        }
        if (recipe.effect == 'guard') {
          final actor = actorAt(state, target);
          final specimen =
              state.site == CampaignSiteId.glasshouse &&
              state.nurseryHp > 0 &&
              target == location.points['nursery-specimen']!.cell;
          if (target != state.player && actor == null && !specimen) {
            return invalid(
              'Aegis needs one visible HP-bearing recipient in Touch contact.',
            );
          }
        }
        final recipients = <String>[
          for (final actor in state.actors.values)
            if (actor.alive &&
                actor.site == state.site &&
                cells.contains(actor.cell))
              actor.id,
          for (final point in location.points.values)
            if (_pointPresent(state, point) &&
                cells.contains(pointCell(state, point)))
              point.label,
        ];
        final repeatedHeatTarget = state.actors.values.any(
          (actor) =>
              actor.alive &&
              actor.site == state.site &&
              actor.kind == 'sentinel' &&
              cells.contains(actor.cell) &&
              recipe.effect == 'heat' &&
              state.observations.contains('brace:${actor.id}:heat'),
        );
        if (repeatedHeatTarget && recipients.length == 1) {
          return invalid(
            'The sentinel has adapted to repeated Sear. Displace it or change approach.',
          );
        }
        final losses = <String>[];
        final landings = <String>[];
        if (recipe.effect == 'force' || recipe.effect == 'drawForce') {
          for (final actor in state.actors.values.where(
            (actor) =>
                actor.alive &&
                actor.site == state.site &&
                cells.contains(actor.cell),
          )) {
            final landing = _impulseLanding(
              state,
              actor,
              location,
              draw: recipe.effect == 'drawForce',
            );
            landings.add(
              landing == null
                  ? '${actor.id}: blocked at ${actor.cell}'
                  : '${actor.id}: lands at $landing',
            );
          }
          if (state.site == CampaignSiteId.serviceCourt &&
              cells.contains(state.weightCell)) {
            final landing = _impulseLandingForCell(
              state,
              state.weightCell,
              location,
              movingId: 'weight',
              draw: recipe.effect == 'drawForce',
            );
            landings.add(
              landing == null
                  ? 'weight: blocked at ${state.weightCell}'
                  : 'weight: lands at $landing',
            );
          }
          if (state.site == CampaignSiteId.serviceCourt &&
              state.fragilePaperStatus == 'loose' &&
              cells.contains(state.fragilePaperCell)) {
            final landing = _impulseLandingForCell(
              state,
              state.fragilePaperCell,
              location,
              movingId: 'fragile-paper',
              draw: recipe.effect == 'drawForce',
            );
            landings.add(
              landing == null
                  ? 'fragile-paper: blocked at ${state.fragilePaperCell}'
                  : 'fragile-paper: lands at $landing',
            );
          }
        }
        final fragile = state.fragilePaperCell;
        if ((recipe.effect.contains('Heat') || recipe.effect == 'heat') &&
            cells.contains(fragile) &&
            state.fragilePaperStatus == 'loose') {
          losses.add('Fragile history sheet');
        }
        if ((recipe.effect == 'heat' || recipe.effect == 'gentleHeat') &&
            cells.contains(state.player) &&
            state.cargo != null) {
          losses.add('Carried fragile history sheet');
        }
        return CampaignPreview(
          valid: true,
          title: recipe.label,
          detail:
              'Costs exactly ${recipe.cost} Focus. Affects ${cells.length} '
              '${cells.length == 1 ? 'cell' : 'cells'} before intentions resolve.'
              '${recipe.form == 'sigil' ? ' Arms after this cycle and expires after six subsequent environment boundaries.' : ''}'
              '${landings.isEmpty ? '' : ' Force landing — ${landings.join('; ')}.'}',
          cost: recipe.cost,
          cells: cells,
          recipients: recipients,
          losses: losses,
        );
      case 'interact':
        final interactionId = command.detail?.split(':').first;
        final point = location.points[interactionId];
        if (point == null ||
            point.id != 'archive' &&
                pointCell(state, point).distance(state.player) > 1) {
          return invalid('Stand beside that object before acting.');
        }
        if (point.id == 'spring-valve') {
          final desired = command.detail?.split(':').elementAtOrNull(1);
          final modes = state.manifest.history == HistoryFamily.brokenSharing
              ? const {'leftOnly', 'rightOnly'}
              : const {'leftOnly', 'split', 'rightOnly'};
          if (desired == null || !modes.contains(desired)) {
            return invalid('Choose a supported water allocation explicitly.');
          }
          if (desired == state.waterAllocation) {
            return invalid('The spring already uses that allocation.');
          }
          if (state.frozenWater.isNotEmpty) {
            return invalid(
              'Melt every allocated ice unit before moving water.',
            );
          }
        }
        if (point.id == 'service-gate') {
          final desiredOpen = command.detail == 'service-gate:open';
          final desiredClosed = command.detail == 'service-gate:close';
          if (!desiredOpen && !desiredClosed) {
            return invalid('Choose Open gate or Close gate explicitly.');
          }
          if (desiredOpen == state.gateOpen) {
            return invalid('The service gate is already in that state.');
          }
        }
        if (command.detail == 'service-gate:close') {
          final gatePoint = location.points['service-gate']!;
          final gateCell = gatePoint.cell;
          final occupied =
              state.player == gateCell ||
              state.actors.values.any(
                (actor) =>
                    actor.alive &&
                    actor.site == state.site &&
                    actor.cell == gateCell,
              ) ||
              state.weightCell == gateCell ||
              state.nurseryHp > 0 &&
                  location.points['nursery-specimen']?.cell == gateCell ||
              state.fragilePaperStatus == 'loose' &&
                  state.fragilePaperCell == gateCell;
          if (occupied) {
            return invalid('The occupied gate cell cannot close.');
          }
        }
        if (point.id == 'fragile-paper') {
          if (state.fragilePaperStatus != 'loose') {
            return invalid('No loose paper remains at that point.');
          }
          if (state.cargo != null) {
            return invalid(
              'Cargo is full. Secure or lose it before collecting another paper.',
            );
          }
        }
        final detail = switch (point.id) {
          'spring-valve' => 'Route the same two water units to the selected supported allocation.',
          'service-gate' => 'Choose an explicit desired gate state.',
          'fragile-paper' =>
            state.cargo == null
                ? 'Carry this one paper object; it remains unsecured until archived.'
                : 'Cargo is full. Secure or lose the current paper first.',
          'contrast-marker' =>
            'Record a durable heat/body contrast observation.',
          'archive' =>
            state.cargo == 'fragile-paper'
                ? 'Secure the carried paper in one refuge opportunity.'
                : state.fragilePaperStatus == 'secured'
                ? 'Retrieve the same paper into the empty cargo slot.'
                : 'Review the secured archive.',
          _ => 'Inspect this constructed feature.',
        };
        return CampaignPreview(
          valid: true,
          title: point.label,
          detail: detail,
          recipients: [point.label],
        );
      case 'place':
        final target = command.target;
        if (state.cargo != 'fragile-paper' || target == null) {
          return invalid(
            'Carry the fragile paper and choose a placement cell.',
          );
        }
        if (target.distance(state.player) > 1 ||
            !_landingAvailable(state, target, location)) {
          return invalid(
            'Place requires an empty same/adjacent traversable cell.',
          );
        }
        return CampaignPreview(
          valid: true,
          title: 'Place fragile history sheet',
          detail:
              'Transfers the original paper ID to $target for one opportunity. '
              '${state.timberBurning && target == location.points['shelter-timber']?.cell ? 'Active flame will destroy it this cycle.' : 'It remains unsecured.'}',
          cells: [target],
          losses:
              state.timberBurning &&
                  target == location.points['shelter-timber']?.cell
              ? const ['Fragile history sheet']
              : const [],
        );
      case 'talk':
        final actor = state.actors[command.detail];
        if (actor == null ||
            !actor.alive ||
            actor.site != state.site ||
            actor.cell.distance(state.player) > 1) {
          return invalid('Stand beside that inhabitant to speak.');
        }
        if (actor.id == 'sile' &&
            (state.observations.contains('request:sile:open-gate') ||
                state.observations.contains('completed:sile:open-gate'))) {
          return invalid(
            state.gateOpen
                ? 'Sile’s service-gate request is complete.'
                : 'Sile’s service-gate request is already active.',
          );
        }
        return CampaignPreview(
          valid: true,
          title: actor.id == 'sile' && !state.gateOpen
              ? 'Ask Sile to open the service gate'
              : 'Speak with ${actor.id}',
          detail: _speechPreview(actor, state),
          recipients: [actor.id],
        );
      case 'settle':
        final parts = command.detail?.split(':') ?? const <String>[];
        final quest = parts.firstOrNull;
        final outcome = parts.elementAtOrNull(1);
        if (!_questReady(state, quest)) {
          return invalid(_questRequirement(state, quest));
        }
        if (quest == 'spring') {
          final valve = pack
              .locations[CampaignSiteId.glasshouse]!
              .points['spring-valve']!
              .cell;
          if (state.site != CampaignSiteId.glasshouse ||
              state.player.distance(valve) > 1) {
            return invalid('Declare the spring settlement beside its valve.');
          }
          final requiredMode = switch (outcome) {
            'preserve' => pack.startingAllocation,
            'restore' => pack.historicalAllocation,
            'share' => 'split',
            _ => null,
          };
          if (requiredMode == null) {
            return invalid('Choose Preserve, Restore or Share explicitly.');
          }
          if (outcome == 'share' &&
              state.manifest.history == HistoryFamily.brokenSharing) {
            return invalid(
              'Share is unavailable because this history has no sharing gate.',
            );
          }
          if (state.waterAllocation != requiredMode) {
            return invalid(
              '${_outcomeLabel(outcome)} requires $requiredMode; the spring is ${state.waterAllocation}.',
            );
          }
        } else if (quest == 'atlas') {
          if (state.site != CampaignSiteId.refuge) {
            return invalid('Deposit the Atlas at the refuge instrument.');
          }
          if (!const {
            'private',
            'practical',
            'custodians',
            'rootbound',
            'hearth',
          }.contains(outcome)) {
            return invalid(
              'Choose private, practical, or one named community.',
            );
          }
        }
        return CampaignPreview(
          valid: true,
          title: quest == 'spring'
              ? '${_outcomeLabel(outcome)} the divided spring'
              : 'Deposit the field atlas · $outcome',
          detail: 'Records this exact disposition and awards 3 XP once. Physical state and unresolved work remain.',
        );
      case 'prepare':
        if (state.site != CampaignSiteId.refuge) {
          return invalid(
            'Prepared recipes can only change at the refuge bench.',
          );
        }
        if (!state.knowledge.contains('recipe:${command.detail}')) {
          return invalid('That recipe is not understood.');
        }
        return const CampaignPreview(
          valid: true,
          title: 'Change prepared magic',
          detail: 'Zero-cycle refuge change; exactly three prepared recipes remain.',
        );
      case 'develop':
        if (state.site != CampaignSiteId.refuge || state.level < 3) {
          return invalid('Development opens at level 3 in the refuge.');
        }
        if (command.detail == 'vitality' && state.vitalityPoints >= 2 ||
            command.detail == 'focus' && state.focusPoints >= 2 ||
            state.vitalityPoints + state.focusPoints >= 2) {
          return invalid('No point is available for that development.');
        }
        return const CampaignPreview(
          valid: true,
          title: 'Record development',
          detail: 'Zero-cycle and durable. Current resources are not refilled.',
        );
      case 'recover':
        if (!state.defeated) {
          return invalid('Recovery is only available after defeat.');
        }
        return const CampaignPreview(
          valid: true,
          title: 'Recover at the refuge',
          detail:
              'Restore the explorer only. Unsecured paper is lost; knowledge, XP, '
              'secured records, and off-site state remain unchanged.',
        );
      case 'menu':
        return const CampaignPreview(
          valid: true,
          title: 'Return to menu',
          detail: 'Zero-cycle. Save this exact resumable world before leaving.',
        );
      default:
        return invalid('Unknown campaign action.');
    }
  }

  static CampaignResolution apply(
    CampaignState state,
    CampaignCommand command,
    CampaignPack pack,
  ) {
    final priorPayload = state.commandPayloads[command.id];
    if (priorPayload != null) {
      return priorPayload == command.canonical
          ? CampaignResolution(
              state,
              true,
              state.commandReceipts[command.id]!,
              replayed: true,
            )
          : CampaignResolution(state, false, 'command_id_collision');
    }
    if (!RegExp(r'^c[a-zA-Z0-9_-]{1,63}$').hasMatch(command.id)) {
      return CampaignResolution(state, false, 'invalid_command_id');
    }
    final plan = preview(state, command, pack);
    if (!plan.valid) return CampaignResolution(state, false, plan.detail);
    final next = state.copy()..recentEvents.clear();
    switch (command.kind) {
      case 'wait':
        _cycle(next, pack, action: 'wait');
      case 'move':
        final route = pathTo(next, pack, command.target!);
        next.player = route[1];
        _cycle(next, pack, action: 'move');
      case 'depart':
        final destination = CampaignSiteId.values.byName(command.detail!);
        next.site = destination;
        next.player = pack.locations[destination]!.construction.entry;
        next.visitedSites.add(destination.name);
        _cycle(next, pack, action: 'depart');
        next.recentEvents.add(
          'Entered ${destination.label}. Nothing off-site advanced before arrival.',
        );
      case 'return':
        _cycle(next, pack, action: 'return');
        if (!next.defeated) {
          _releaseFixedMaintenance(next);
          next.site = CampaignSiteId.refuge;
          next.player =
              pack.locations[CampaignSiteId.refuge]!.construction.entry;
          next.recentEvents.add(
            'Returned to the refuge without a free refill.',
          );
        }
      case 'channel':
        final hpBefore = next.hp;
        final maintainedBefore =
            next.maintainedAegisTarget != null || next.sigilCell != null;
        _releasePlayerMaintenance(next);
        final displaced = _cycle(next, pack, action: 'channel');
        final gain = next.defeated || displaced
            ? 0
            : next.hp < hpBefore
            ? 2
            : 4;
        next.focus = math.min(next.maxFocus, next.focus + gain);
        next.recentEvents.add(
          'Channel released${maintainedBefore ? ' maintained magic' : ' no maintained magic'}; recovered $gain Focus.',
        );
      case 'contact':
        final actorHpBefore = {
          for (final actor in next.actors.values) actor.id: actor.hp,
        };
        final actor = actorAt(next, command.target)!;
        _hurtActor(
          next,
          actor,
          math.max(0, 1 + _physicalModifier(next, actor)),
          'physical',
        );
        if (actor.kind == 'sentinel') {
          next.observations.add('brace:${actor.id}:physical');
        }
        _cycle(
          next,
          pack,
          action: 'contact',
          actorHpAtCycleStart: actorHpBefore,
        );
      case 'cast':
        final actorHpBefore = {
          for (final actor in next.actors.values) actor.id: actor.hp,
        };
        _cast(next, command, pack);
        _cycle(next, pack, action: 'cast', actorHpAtCycleStart: actorHpBefore);
      case 'interact':
        _interact(next, command.detail!, pack);
      case 'place':
        next
          ..fragilePaperStatus = 'loose'
          ..fragilePaperCell = command.target!
          ..cargo = null;
        _cycle(next, pack, action: 'place paper');
        next.recentEvents.add(
          'Placed the original fragile history sheet at ${command.target}.',
        );
      case 'talk':
        _talk(next, command.detail!);
        _cycle(next, pack, action: 'talk');
      case 'settle':
        _settle(next, command.detail!);
        _cycle(next, pack, action: 'settle');
      case 'prepare':
        final recipe = command.detail!;
        if (next.prepared.contains(recipe)) {
          next.prepared.remove(recipe);
        } else {
          if (next.prepared.length == 3) next.prepared.removeAt(0);
          next.prepared.add(recipe);
        }
        while (next.prepared.length < 3) {
          next.prepared.add(
            [
              'sear-touch',
              'cool-touch',
              'impulse-touch',
            ].firstWhere((id) => !next.prepared.contains(id)),
          );
        }
        next.recentEvents.add('Prepared ${campaignRecipes[recipe]!.label}.');
      case 'develop':
        if (command.detail == 'vitality') {
          next.vitalityPoints++;
          next.maxHp++;
        } else {
          next.focusPoints++;
          next.maxFocus += 2;
        }
        next.recentEvents.add(
          'Development recorded; current resources did not refill.',
        );
      case 'recover':
        if (next.cargo == 'fragile-paper') {
          next.fragilePaperStatus = 'lost';
        }
        _releasePlayerMaintenance(next);
        next
          ..defeated = false
          ..site = CampaignSiteId.refuge
          ..player = pack.locations[CampaignSiteId.refuge]!.construction.entry
          ..hp = next.maxHp
          ..focus = next.maxFocus
          ..cargo = null;
        next.recentEvents.add(
          'Recovered at the refuge. Off-site clocks did not advance.',
        );
      case 'menu':
        next.atMenu = true;
        next.recentEvents.add('World secured for Continue.');
    }
    next.revision++;
    final receipt = 'r${next.revision}:${command.kind}:${next.cycle}';
    next.commandPayloads[command.id] = command.canonical;
    next.commandReceipts[command.id] = receipt;
    if (next.recentEvents.isNotEmpty) {
      next.journal.addAll(
        next.recentEvents.map((event) => 'Cycle ${next.cycle}: $event'),
      );
      if (next.journal.length > 80) {
        next.journal.removeRange(0, next.journal.length - 80);
      }
    }
    final errors = invariantViolations(next, pack);
    if (errors.isNotEmpty) {
      return CampaignResolution(state, false, 'invariant:${errors.join(',')}');
    }
    return CampaignResolution(next, true, receipt);
  }

  static List<Cell> pathTo(
    CampaignState state,
    CampaignPack pack,
    Cell requested,
  ) {
    final location = pack.locations[state.site]!;
    final blocked = <Cell>{
      for (final actor in state.actors.values)
        if (actor.alive && actor.site == state.site) actor.cell,
      if (state.site == CampaignSiteId.serviceCourt && !state.gateOpen)
        location.points['service-gate']!.cell,
      if (state.site == CampaignSiteId.glasshouse && !state.timberSpent)
        location.points['shelter-timber']!.cell,
      if (state.site == CampaignSiteId.serviceCourt) state.weightCell,
      if (state.site == CampaignSiteId.glasshouse && state.nurseryHp > 0)
        location.points['nursery-specimen']!.cell,
    };
    var target = requested;
    if (blocked.contains(target)) {
      final neighbours =
          Direction.cardinals
              .map(target.toward)
              .where(
                (cell) =>
                    location.construction.walk.contains(cell) &&
                    !blocked.contains(cell),
              )
              .toList()
            ..sort(
              (a, b) =>
                  a.distance(state.player).compareTo(b.distance(state.player)),
            );
      if (neighbours.isEmpty) return const [];
      target = neighbours.first;
    }
    if (!location.construction.walk.contains(target) ||
        blocked.contains(target)) {
      return const [];
    }
    final previous = <Cell, Cell?>{state.player: null};
    final pending = Queue<Cell>()..add(state.player);
    while (pending.isNotEmpty && !previous.containsKey(target)) {
      final current = pending.removeFirst();
      for (final direction in Direction.cardinals) {
        final next = current.toward(direction);
        if (location.construction.walk.contains(next) &&
            !blocked.contains(next) &&
            !previous.containsKey(next)) {
          previous[next] = current;
          pending.add(next);
        }
      }
    }
    if (!previous.containsKey(target)) return const [];
    final route = <Cell>[];
    Cell? cursor = target;
    while (cursor != null) {
      route.add(cursor);
      cursor = previous[cursor];
    }
    return route.reversed.toList(growable: false);
  }

  static CampaignActorState? actorAt(CampaignState state, Cell? cell) {
    if (cell == null) return null;
    for (final actor in state.actors.values) {
      if (actor.site == state.site && actor.cell == cell) return actor;
    }
    return null;
  }

  static Cell pointCell(CampaignState state, BoundPoint point) =>
      switch (point.id) {
        'weight' => state.weightCell,
        'fragile-paper' => state.fragilePaperCell,
        _ => point.cell,
      };

  static bool _pointPresent(CampaignState state, BoundPoint point) =>
      switch (point.id) {
        'fragile-paper' => state.fragilePaperStatus == 'loose',
        'nursery-specimen' => state.nurseryHp > 0,
        'shelter-timber' => !state.timberSpent || state.timberBurning,
        _ => true,
      };

  static bool _landingAvailable(
    CampaignState state,
    Cell cell,
    CampaignLocation location, {
    String? movingId,
  }) {
    if (!location.construction.walk.contains(cell) ||
        state.actors.values.any(
          (actor) =>
              actor.alive && actor.site == state.site && actor.cell == cell,
        ) ||
        state.site == CampaignSiteId.serviceCourt &&
            !state.gateOpen &&
            cell == location.points['service-gate']?.cell ||
        state.site == CampaignSiteId.glasshouse &&
            !state.timberSpent &&
            cell == location.points['shelter-timber']?.cell ||
        state.site == CampaignSiteId.glasshouse &&
            state.nurseryHp > 0 &&
            cell == location.points['nursery-specimen']?.cell ||
        state.site == CampaignSiteId.serviceCourt &&
            movingId != 'weight' &&
            cell == state.weightCell ||
        state.site == CampaignSiteId.serviceCourt &&
            movingId != 'fragile-paper' &&
            state.fragilePaperStatus == 'loose' &&
            cell == state.fragilePaperCell) {
      return false;
    }
    return true;
  }

  static Set<Cell> visibleCells(
    CampaignState state,
    CampaignPack pack, {
    String actorId = 'player',
  }) {
    final location = pack.locations[state.site]!;
    final origin = actorId == 'player'
        ? state.player
        : state.actors[actorId]?.cell;
    if (origin == null) return const {};
    final range = actorId == 'player'
        ? 5
        : state.actors[actorId]?.kind == 'sentinel'
        ? 4
        : 3;
    return {
      for (final target in location.construction.tiles.keys)
        if (math.max(
                  (origin.x - target.x).abs(),
                  (origin.y - target.y).abs(),
                ) <=
                range &&
            _lineVisible(state, origin, target, location))
          target,
    };
  }

  /// Player-facing intention reports obey sight and hearing instead of exposing
  /// the authoritative actor table. Audible reports remain textual when muted.
  static List<String> perceivedIntentions(
    CampaignState state,
    CampaignPack pack,
  ) {
    final visible = visibleCells(state, pack);
    final reports = <String>[];
    for (final intent in state.intentions.values) {
      final actor = state.actors[intent.actorId];
      if (actor == null || !actor.alive || actor.site != state.site) continue;
      if (visible.contains(actor.cell)) {
        reports.add(intent.label);
      } else if (actor.cell.distance(state.player) <= 4) {
        reports.add(
          'You hear ${_soundFor(actor)} to the '
          '${_sector(state.player, actor.cell, state.manifest.transform)}; '
          'its exact cell is unknown.',
        );
      }
    }
    return reports;
  }

  static String _soundFor(CampaignActorState actor) => switch (actor.kind) {
    'sentinel' => 'stone joints grind',
    'warden' => 'roots scrape the floor',
    'porter' => 'ceramic feet shift',
    _ => 'footsteps move',
  };

  static String _sector(Cell from, Cell to, LayoutTransform transform) {
    var dx = to.x - from.x;
    final dy = to.y - from.y;
    if (transform == LayoutTransform.mirrorHorizontal) dx = -dx;
    if (dx.abs() >= dy.abs()) return dx < 0 ? 'west' : 'east';
    return dy < 0 ? 'north' : 'south';
  }

  static List<String> invariantViolations(
    CampaignState state,
    CampaignPack pack,
  ) {
    final errors = <String>[...pack.diagnostics];
    final location = pack.locations[state.site];
    if (state.worldId != state.manifest.id) {
      errors.add('manifest_world_identity');
    }
    if (location == null ||
        !location.construction.walk.contains(state.player)) {
      errors.add('player_walkability');
    }
    if (state.hp < 0 ||
        state.hp > state.maxHp ||
        state.focus < 0 ||
        state.focus > state.maxFocus ||
        !state.wetDryRemaining.inRange(0, 1)) {
      errors.add('resource_bounds');
    }
    if (!_validAegis(
      shield: state.shield,
      boundaries: state.shieldBoundaries,
      installedCycle: state.shieldInstalledCycle,
      cycle: state.cycle,
    )) {
      errors.add('player_aegis_lifetime');
    }
    final maintainedTarget = state.maintainedAegisTarget;
    var maintainedTargetExists = true;
    if (maintainedTarget == 'player') {
      maintainedTargetExists = state.shield > 0;
    } else if (maintainedTarget == 'nursery-specimen') {
      maintainedTargetExists = state.nurseryShield > 0;
    } else if (maintainedTarget != null) {
      maintainedTargetExists =
          (state.actors[maintainedTarget]?.shield ?? 0) > 0;
    }
    if (!maintainedTargetExists ||
        maintainedTarget != null && state.sigilCell != null) {
      errors.add('player_maintenance_slot');
    }
    if (state.sigilCell == null) {
      if (state.sigilSite != null ||
          state.sigilEffect != null ||
          state.sigilBoundaries != 0 ||
          state.sigilInstalledCycle != -1) {
        errors.add('sigil_lifecycle');
      }
    } else if (state.sigilSite == null ||
        !{'heat', 'gentleHeat'}.contains(state.sigilEffect) ||
        !state.sigilBoundaries.inRange(1, 6) ||
        state.sigilInstalledCycle < 0 ||
        state.sigilInstalledCycle > state.cycle + 1 ||
        !pack.locations[state.sigilSite]!.construction.walk.contains(
          state.sigilCell,
        )) {
      errors.add('sigil_lifecycle');
    }
    if (state.defeated != (state.hp == 0)) errors.add('defeat_state');
    if ((state.completedQuests.contains('spring') !=
            (state.springOutcome != null)) ||
        (state.springOutcome != null &&
            !const {
              'preserve',
              'restore',
              'share',
            }.contains(state.springOutcome)) ||
        (state.completedQuests.contains('atlas') !=
            (state.atlasOutcome != null)) ||
        (state.atlasOutcome != null &&
            !const {
              'private',
              'practical',
              'custodians',
              'rootbound',
              'hearth',
            }.contains(state.atlasOutcome))) {
      errors.add('quest_disposition');
    }
    if (state.prepared.length != 3 ||
        state.prepared.toSet().length != 3 ||
        state.prepared.any((id) => !state.knowledge.contains('recipe:$id'))) {
      errors.add('prepared_registry');
    }
    if (!{'leftOnly', 'split', 'rightOnly'}.contains(state.waterAllocation)) {
      errors.add('water_conservation');
    }
    if (state.manifest.history == HistoryFamily.brokenSharing &&
        state.waterAllocation == 'split') {
      errors.add('broken_split_topology');
    }
    if (state.frozenWater.difference(_waterIds).isNotEmpty) {
      errors.add('frozen_water_registry');
    }
    if (state.timberFlameRemaining < 0 ||
        state.timberFlameRemaining > 3 ||
        state.timberBurning != (state.timberFlameRemaining > 0) ||
        state.timberBurning && !state.timberSpent) {
      errors.add('finite_fuel_state');
    }
    if (state.nurseryHp < 0 ||
        state.nurseryHp > state.nurseryMaxHp ||
        state.nurseryMaxHp != 3 ||
        !state.nurseryWetDryRemaining.inRange(0, 1) ||
        state.nurseryShield < 0 ||
        state.nurseryShield > 3 ||
        !_validAegis(
          shield: state.nurseryShield,
          boundaries: state.nurseryShieldBoundaries,
          installedCycle: state.nurseryShieldInstalledCycle,
          cycle: state.cycle,
        )) {
      errors.add('nursery_specimen_state');
    }
    if (!const {
          'loose',
          'carried',
          'secured',
          'destroyed',
          'lost',
        }.contains(state.fragilePaperStatus) ||
        (state.fragilePaperStatus == 'carried') !=
            (state.cargo == 'fragile-paper') ||
        (state.fragilePaperStatus == 'secured') !=
            state.secured.contains('fragile-paper') ||
        state.cargo != null && state.cargo != 'fragile-paper') {
      errors.add('unique_fragile_paper_state');
    }
    final court = pack.locations[CampaignSiteId.serviceCourt]!;
    if (!court.construction.walk.contains(state.weightCell) ||
        state.fragilePaperStatus == 'loose' &&
            !court.construction.walk.contains(state.fragilePaperCell)) {
      errors.add('movable_object_walkability');
    }
    if (state.xp != state.awards.fold(0, (sum, id) => sum + _awardValue(id))) {
      errors.add('award_dedupe');
    }
    final expectedLevel = state.xp >= 12
        ? 4
        : state.xp >= 7
        ? 3
        : state.xp >= 3
        ? 2
        : 1;
    if (state.level != expectedLevel) errors.add('level_threshold');
    if (!state.vitalityPoints.inRange(0, 2) ||
        !state.focusPoints.inRange(0, 2) ||
        state.vitalityPoints + state.focusPoints >
            math.max(0, state.level - 1)) {
      errors.add('development_bounds');
    }
    if (state.commandPayloads.keys
            .toSet()
            .difference(state.commandReceipts.keys.toSet())
            .isNotEmpty ||
        state.commandReceipts.keys
            .toSet()
            .difference(state.commandPayloads.keys.toSet())
            .isNotEmpty) {
      errors.add('command_receipts');
    }
    for (final actor in state.actors.values) {
      final actorLocation = pack.locations[actor.site]!;
      if (!actorLocation.construction.walk.contains(actor.cell) ||
          actor.hp < 0 ||
          actor.hp > actor.maxHp ||
          actor.focus < 0 ||
          actor.focus > actor.maxFocus ||
          !actor.wetDryRemaining.inRange(0, 1) ||
          actor.shield < 0 ||
          actor.shield > 3 ||
          !_validAegis(
            shield: actor.shield,
            boundaries: actor.shieldBoundaries,
            installedCycle: actor.shieldInstalledCycle,
            cycle: state.cycle,
          ) ||
          actor.alive != (actor.hp > 0)) {
        errors.add('actor:${actor.id}');
      }
    }
    final livingCells = <String, Set<Cell>>{};
    for (final actor in state.actors.values.where((actor) => actor.alive)) {
      if (!livingCells.putIfAbsent(actor.site.name, () => {}).add(actor.cell)) {
        errors.add('actor_occupancy:${actor.site.name}');
      }
      if (actor.site == CampaignSiteId.serviceCourt &&
              actor.cell == state.weightCell ||
          actor.site == CampaignSiteId.glasshouse &&
              state.nurseryHp > 0 &&
              actor.cell ==
                  pack
                      .locations[CampaignSiteId.glasshouse]!
                      .points['nursery-specimen']!
                      .cell) {
        errors.add('hp_or_solid_recipient_overlap:${actor.id}');
      }
    }
    return errors;
  }

  static bool _cycle(
    CampaignState state,
    CampaignPack pack, {
    required String action,
    Map<String, int>? actorHpAtCycleStart,
  }) {
    final actorHpBefore =
        actorHpAtCycleStart ??
        {for (final actor in state.actors.values) actor.id: actor.hp};
    final pendingActorChannels = <CampaignActorState>[];
    state.cycle++;
    state.localCycles.update(
      state.site.name,
      (value) => value + 1,
      ifAbsent: () => 1,
    );
    _triggerSigilForPlayer(state, pack);
    final before = state.player;
    final current = Map<String, CampaignIntent>.of(state.intentions);
    for (final actor in state.actors.values.where(
      (actor) => actor.alive && actor.site == state.site,
    )) {
      if (state.defeated) break;
      final intent = current[actor.id];
      if (intent == null) continue;
      if (intent.kind == 'strike' &&
          actor.cell.distance(state.player) == 1 &&
          intent.target == state.player) {
        _hurtPlayer(state, actor.kind == 'warden' ? 2 : 1, actor.id);
      } else if (intent.kind == 'sear' &&
          actor.focus >= 3 &&
          intent.target == state.player &&
          _lineVisible(
            state,
            actor.cell,
            state.player,
            pack.locations[state.site]!,
          )) {
        actor.focus -= 3;
        _hurtPlayerHeat(state, 2, actor.id);
      } else if (intent.kind == 'advance' && !state.defeated) {
        final step = _stepToward(actor.cell, state.player, state, pack);
        if (step != null) {
          actor.cell = step;
          _triggerSigilForActor(state, actor, pack);
        }
      } else if (intent.kind == 'advance-goal' && !state.defeated) {
        final step = _stepToward(actor.cell, intent.target, state, pack);
        if (step != null) {
          actor.cell = step;
          _triggerSigilForActor(state, actor, pack);
        }
      } else if (intent.kind == 'operate-gate' &&
          actor.id == 'sile' &&
          !state.gateOpen &&
          actor.cell.distance(intent.target) <= 1) {
        state.gateOpen = true;
        state.observations
          ..remove('request:sile:open-gate')
          ..add('completed:sile:open-gate')
          ..add('gate:open');
        state.recentEvents.add(
          'Sile spent her published opportunity opening the existing service gate.',
        );
      } else if (intent.kind == 'aegis-specimen' &&
          actor.focus >= 2 &&
          actor.cell.distance(intent.target) <= 1 &&
          state.nurseryHp > 0) {
        actor.focus -= 2;
        if (state.maintainedAegisTarget == 'nursery-specimen') {
          state.maintainedAegisTarget = null;
        }
        state
          ..nurseryShield = 3
          ..nurseryShieldBoundaries = 2
          ..nurseryShieldInstalledCycle = state.cycle + 1;
        state.recentEvents.add(
          '${actor.id} spent 2 Focus and warded the nursery specimen for 3.',
        );
      } else if (intent.kind == 'channel' && actor.focus < actor.maxFocus) {
        _releaseActorMaintenance(state, actor);
        pendingActorChannels.add(actor);
        state.recentEvents.add(
          '${actor.id} committed to Channel and released owned maintenance.',
        );
      }
      if (state.defeated) break;
    }
    _environment(state, pack);
    for (final actor in pendingActorChannels.where((actor) => actor.alive)) {
      final gain = actor.hp < (actorHpBefore[actor.id] ?? actor.hp) ? 2 : 4;
      final applied = math.min(gain, actor.maxFocus - actor.focus);
      actor.focus += applied;
      state.recentEvents.add(
        '${actor.id} completed Channel and recovered $applied Focus.',
      );
    }
    _observe(state, pack);
    _publishIntentions(state, pack);
    return state.player != before;
  }

  static void _environment(CampaignState state, CampaignPack pack) {
    final location = pack.locations[state.site]!;
    if (state.site == CampaignSiteId.glasshouse) {
      final water = <Cell>[
        for (final id in _activeWaterIds(state))
          if (!state.frozenWater.contains(id)) location.points[id]!.cell,
      ];
      if (water.contains(state.player)) {
        state.wetDryRemaining = 1;
        _hurtPlayer(state, 1, 'moving water');
        state.recentEvents.add('Moving water dealt 1 physical damage.');
      }
      for (final actor in state.actors.values.where(
        (actor) =>
            actor.alive &&
            actor.site == state.site &&
            water.contains(actor.cell),
      )) {
        actor.wetDryRemaining = 1;
        final amount = math.max(0, 1 + _physicalModifier(state, actor));
        _hurtActor(state, actor, amount, 'immersion');
      }
      if (state.nurseryHp > 0 &&
          water.contains(location.points['nursery-specimen']!.cell)) {
        state.nurseryWetDryRemaining = 1;
        _hurtSpecimen(state, 1, 'immersion');
      }
      if (state.timberBurning && state.timberFlameRemaining > 0) {
        final timber = location.points['shelter-timber']!.cell;
        for (final actor in state.actors.values.where(
          (actor) =>
              actor.alive && actor.site == state.site && actor.cell == timber,
        )) {
          _hurtActorHeat(state, actor, 1, 'flame');
        }
        if (state.player == timber) {
          _hurtPlayerHeat(state, 1, 'burning timber');
          if (state.cargo == 'fragile-paper') {
            state
              ..cargo = null
              ..fragilePaperStatus = 'destroyed';
            state.recentEvents.add(
              'The carried fragile history sheet became ash in flame.',
            );
          }
        }
        if (state.fragilePaperStatus == 'loose' &&
            state.fragilePaperCell == timber) {
          state.fragilePaperStatus = 'destroyed';
          state.recentEvents.add(
            'The loose fragile history sheet became ash in flame.',
          );
        }
        if (state.nurseryHp > 0 &&
            location.points['nursery-specimen']!.cell == timber) {
          _hurtSpecimenHeat(state, 1, 'flame');
        }
        state.timberFlameRemaining--;
        if (state.timberFlameRemaining == 0) {
          state.timberBurning = false;
          state.recentEvents.add(
            'The finite timber flame expired after its third boundary.',
          );
        }
      }
      if (!water.contains(state.player) && state.wetDryRemaining > 0) {
        state.wetDryRemaining--;
      }
      for (final actor in state.actors.values.where(
        (actor) =>
            actor.alive &&
            actor.site == state.site &&
            !water.contains(actor.cell),
      )) {
        if (actor.wetDryRemaining > 0) actor.wetDryRemaining--;
      }
      if (state.nurseryHp > 0 &&
          !water.contains(location.points['nursery-specimen']!.cell) &&
          state.nurseryWetDryRemaining > 0) {
        state.nurseryWetDryRemaining--;
      }
    }
    _ageAegis(state);
  }

  static bool _validAegis({
    required int shield,
    required int boundaries,
    required int installedCycle,
    required int cycle,
  }) =>
      shield.inRange(0, 3) &&
      (shield == 0
          ? boundaries == 0 && installedCycle == -1
          : boundaries.inRange(1, 2) &&
                installedCycle >= 0 &&
                installedCycle <= cycle + 1);

  static void _ageAegis(CampaignState state) {
    if (state.shield > 0 && state.cycle > state.shieldInstalledCycle) {
      state.shieldBoundaries--;
      if (state.shieldBoundaries == 0) {
        state
          ..shield = 0
          ..shieldInstalledCycle = -1;
        if (state.maintainedAegisTarget == 'player') {
          state.maintainedAegisTarget = null;
        }
        state.recentEvents.add('The explorer’s Aegis expired.');
      }
    }
    for (final actor in state.actors.values.where(
      (actor) => actor.alive && actor.site == state.site && actor.shield > 0,
    )) {
      if (state.cycle <= actor.shieldInstalledCycle) continue;
      actor.shieldBoundaries--;
      if (actor.shieldBoundaries == 0) {
        actor
          ..shield = 0
          ..shieldInstalledCycle = -1;
        if (state.maintainedAegisTarget == actor.id) {
          state.maintainedAegisTarget = null;
        }
        state.recentEvents.add('${actor.id}’s Aegis expired.');
      }
    }
    if (state.site == CampaignSiteId.glasshouse &&
        state.nurseryShield > 0 &&
        state.cycle > state.nurseryShieldInstalledCycle) {
      state.nurseryShieldBoundaries--;
      if (state.nurseryShieldBoundaries == 0) {
        state
          ..nurseryShield = 0
          ..nurseryShieldInstalledCycle = -1;
        if (state.maintainedAegisTarget == 'nursery-specimen') {
          state.maintainedAegisTarget = null;
        }
        state.recentEvents.add('The nursery specimen’s Aegis expired.');
      }
    }
    if (state.sigilCell != null &&
        state.sigilSite == state.site &&
        state.cycle > state.sigilInstalledCycle) {
      state.sigilBoundaries--;
      if (state.sigilBoundaries == 0) {
        state.recentEvents.add('The untriggered Sear sigil expired.');
        _clearSigil(state);
      }
    }
  }

  static void _releasePlayerMaintenance(CampaignState state) {
    final target = state.maintainedAegisTarget;
    if (target == 'player') {
      state
        ..shield = 0
        ..shieldBoundaries = 0
        ..shieldInstalledCycle = -1;
    } else if (target == 'nursery-specimen') {
      state
        ..nurseryShield = 0
        ..nurseryShieldBoundaries = 0
        ..nurseryShieldInstalledCycle = -1;
    } else if (target != null) {
      final actor = state.actors[target];
      actor
        ?..shield = 0
        ..shieldBoundaries = 0
        ..shieldInstalledCycle = -1;
    }
    state.maintainedAegisTarget = null;
    _clearSigil(state);
  }

  static void _releaseFixedMaintenance(CampaignState state) {
    if (state.sigilCell != null) _clearSigil(state);
    if (state.maintainedAegisTarget != null &&
        state.maintainedAegisTarget != 'player') {
      final selfShield = state.shield;
      final selfBoundaries = state.shieldBoundaries;
      final selfInstalled = state.shieldInstalledCycle;
      _releasePlayerMaintenance(state);
      state
        ..shield = selfShield
        ..shieldBoundaries = selfBoundaries
        ..shieldInstalledCycle = selfInstalled;
    }
  }

  static void _clearSigil(CampaignState state) {
    state
      ..sigilSite = null
      ..sigilCell = null
      ..sigilEffect = null
      ..sigilBoundaries = 0
      ..sigilInstalledCycle = -1;
  }

  static void _triggerSigilForPlayer(CampaignState state, CampaignPack pack) {
    if (!_sigilTriggersAt(state, state.player)) return;
    final effect = state.sigilEffect!;
    final triggerCell = state.sigilCell!;
    _clearSigil(state);
    state.recentEvents.add(
      'The explorer entered and consumed the armed sigil.',
    );
    if (effect == 'heat') _hurtPlayerHeat(state, 2, 'Sear sigil');
    _applySigilMaterial(state, pack, triggerCell);
  }

  static void _triggerSigilForActor(
    CampaignState state,
    CampaignActorState actor,
    CampaignPack pack,
  ) {
    if (!_sigilTriggersAt(state, actor.cell)) return;
    final effect = state.sigilEffect!;
    final triggerCell = state.sigilCell!;
    _clearSigil(state);
    state.recentEvents.add('${actor.id} entered and consumed the armed sigil.');
    if (effect == 'heat') {
      _hurtActorHeat(
        state,
        actor,
        math.max(0, 2 + _heatModifier(state, actor)),
        'sigil heat',
      );
    }
    _applySigilMaterial(state, pack, triggerCell);
  }

  static bool _sigilTriggersAt(CampaignState state, Cell cell) =>
      state.sigilCell == cell &&
      state.sigilSite == state.site &&
      state.cycle > state.sigilInstalledCycle;

  static void _applySigilMaterial(
    CampaignState state,
    CampaignPack pack,
    Cell triggerCell,
  ) {
    final location = pack.locations[state.site]!;
    if (state.fragilePaperStatus == 'loose' &&
        state.fragilePaperCell == triggerCell) {
      state.fragilePaperStatus = 'destroyed';
    }
    if (state.site == CampaignSiteId.glasshouse) {
      for (final id in _activeWaterIds(state)) {
        if (location.points[id]?.cell == triggerCell) {
          state.frozenWater.remove(id);
        }
      }
    }
  }

  static void _publishIntentions(CampaignState state, CampaignPack pack) {
    state.intentions.removeWhere(
      (id, _) => state.actors[id]?.site == state.site,
    );
    if (state.defeated) return;
    for (final actor in state.actors.values.where(
      (actor) => actor.alive && actor.site == state.site,
    )) {
      final witnessed = visibleCells(
        state,
        pack,
        actorId: actor.id,
      ).contains(state.player);
      final excluded =
          actor.disposition == 'excluding' &&
          !state.permissions.contains('${actor.id}:territory') &&
          _territory(actor, pack).contains(state.player);
      if (excluded && witnessed) {
        final grace = state.warningGrace[actor.id];
        if (grace == null) {
          state.warningGrace[actor.id] = 1;
          state.intentions[actor.id] = CampaignIntent(
            actor.id,
            'warning',
            state.player,
            '${actor.id} warns: restricted territory · grace 1.',
          );
          continue;
        }
        if (grace == 1) {
          state.warningGrace[actor.id] = 0;
          state.recentEvents.add(
            '${actor.id} consumed the witnessed grace; its next eligible attack is now explicit.',
          );
        }
        _publishAttack(state, actor);
        continue;
      }
      if (!excluded) state.warningGrace.remove(actor.id);
      if (actor.disposition == 'hostile' && witnessed) {
        _publishAttack(state, actor);
      } else if (actor.id == 'sile' &&
          state.observations.contains('request:sile:open-gate') &&
          !state.gateOpen) {
        final gate = pack
            .locations[CampaignSiteId.serviceCourt]!
            .points['service-gate']!
            .cell;
        if (actor.cell.distance(gate) <= 1) {
          state.intentions[actor.id] = CampaignIntent(
            actor.id,
            'operate-gate',
            gate,
            'sile will spend her next opportunity opening the service gate.',
          );
        } else {
          state.intentions[actor.id] = CampaignIntent(
            actor.id,
            'advance-goal',
            gate,
            'sile will move toward the requested service gate.',
          );
        }
      } else if (actor.id == 'warden' &&
          actor.cell.distance(
                pack
                    .locations[CampaignSiteId.glasshouse]!
                    .points['nursery-specimen']!
                    .cell,
              ) <=
              1 &&
          actor.focus >= 2 &&
          state.nurseryHp > 0 &&
          state.nurseryShield == 0 &&
          state.nurseryHp < state.nurseryMaxHp) {
        final specimen = pack
            .locations[CampaignSiteId.glasshouse]!
            .points['nursery-specimen']!
            .cell;
        state.intentions[actor.id] = CampaignIntent(
          actor.id,
          'aegis-specimen',
          specimen,
          'warden will spend 2 Focus to ward the nursery specimen at $specimen.',
        );
      } else if (actor.focus < actor.maxFocus &&
          _actorChannelSafe(state, actor, pack)) {
        state.intentions[actor.id] = CampaignIntent(
          actor.id,
          'channel',
          actor.cell,
          '${actor.id} will Channel here, releasing owned maintenance; +4 Focus if unharmed, +2 if hurt.',
        );
      } else {
        state.intentions[actor.id] = CampaignIntent(
          actor.id,
          'wait',
          actor.cell,
          '${actor.id} will inspect or guard at ${actor.cell}.',
        );
      }
    }
  }

  static void _initializeIntentions(CampaignState state) {
    for (final actor in state.actors.values) {
      state.intentions[actor.id] = CampaignIntent(
        actor.id,
        'wait',
        actor.cell,
        '${actor.id} will inspect or guard at ${actor.cell}.',
      );
    }
  }

  static bool _actorChannelSafe(
    CampaignState state,
    CampaignActorState actor,
    CampaignPack pack,
  ) {
    if (state.site == CampaignSiteId.glasshouse) {
      final location = pack.locations[state.site]!;
      final inMovingWater = _activeWaterIds(state).any(
        (id) =>
            !state.frozenWater.contains(id) &&
            location.points[id]!.cell == actor.cell,
      );
      final inFlame =
          state.timberBurning &&
          location.points['shelter-timber']!.cell == actor.cell;
      if (inMovingWater || inFlame) return false;
    }
    return true;
  }

  static void _releaseActorMaintenance(
    CampaignState state,
    CampaignActorState actor,
  ) {
    // The first slice has one NPC-owned maintained instance: the warden's
    // nursery Aegis. A player-owned ward is identified separately and retained.
    if (actor.id == 'warden' &&
        state.nurseryShield > 0 &&
        state.maintainedAegisTarget != 'nursery-specimen') {
      state
        ..nurseryShield = 0
        ..nurseryShieldBoundaries = 0
        ..nurseryShieldInstalledCycle = -1;
    }
  }

  static Set<Cell> _territory(CampaignActorState actor, CampaignPack pack) {
    final walk = pack.locations[actor.site]!.construction.walk.toList()
      ..sort((a, b) {
        final distance = a
            .distance(actor.cell)
            .compareTo(b.distance(actor.cell));
        if (distance != 0) return distance;
        final y = a.y.compareTo(b.y);
        return y != 0 ? y : a.x.compareTo(b.x);
      });
    return walk.take(6).toSet();
  }

  static void _publishAttack(CampaignState state, CampaignActorState actor) {
    if (actor.cell.distance(state.player) == 1) {
      state.intentions[actor.id] = CampaignIntent(
        actor.id,
        'strike',
        state.player,
        '${actor.id} will strike this cell.',
      );
    } else if (actor.focus >= 3 && actor.id == 'custodian-sentinel') {
      state.intentions[actor.id] = CampaignIntent(
        actor.id,
        'sear',
        state.player,
        '${actor.id} will spend 3 Focus to sear this cell.',
      );
    } else {
      state.intentions[actor.id] = CampaignIntent(
        actor.id,
        'advance',
        state.player,
        '${actor.id} will advance toward this cell.',
      );
    }
  }

  static void _observe(CampaignState state, CampaignPack pack) {
    final visible = visibleCells(state, pack);
    state.seenCells.putIfAbsent(state.site.name, () => {}).addAll(visible);
    for (final actor in state.actors.values.where(
      (actor) =>
          actor.alive &&
          actor.site == state.site &&
          visible.contains(actor.cell),
    )) {
      state.lastSeenActors[actor.id] = actor.cell;
      state.knowledge.add('seen:${actor.id}');
    }
  }

  static void _cast(
    CampaignState state,
    CampaignCommand command,
    CampaignPack pack,
  ) {
    final recipe = campaignRecipes[command.detail]!;
    final location = pack.locations[state.site]!;
    final cells = _spellCells(state, command.target!, recipe.form, location);
    state.focus -= recipe.cost;
    if (recipe.form == 'sigil') {
      _releasePlayerMaintenance(state);
      state
        ..sigilSite = state.site
        ..sigilCell = command.target
        ..sigilEffect = recipe.effect
        ..sigilBoundaries = 6
        ..sigilInstalledCycle = state.cycle + 1;
      state.recentEvents.add(
        '${recipe.label} armed at ${command.target} after this casting cycle.',
      );
      return;
    }
    if (recipe.effect == 'guard') {
      _releasePlayerMaintenance(state);
      final target = command.target!;
      final actor = actorAt(state, target);
      if (target == state.player) {
        state
          ..shield = 3
          ..shieldBoundaries = 2
          ..shieldInstalledCycle = state.cycle + 1;
        state.maintainedAegisTarget = 'player';
        state.recentEvents.add(
          'Aegis installed one 3-point pool on the explorer.',
        );
      } else if (actor != null) {
        actor
          ..shield = 3
          ..shieldBoundaries = 2
          ..shieldInstalledCycle = state.cycle + 1;
        state.maintainedAegisTarget = actor.id;
        state.recentEvents.add(
          'Aegis installed one 3-point pool on ${actor.id}.',
        );
      } else {
        state
          ..nurseryShield = 3
          ..nurseryShieldBoundaries = 2
          ..nurseryShieldInstalledCycle = state.cycle + 1;
        state.maintainedAegisTarget = 'nursery-specimen';
        state.recentEvents.add(
          'Aegis installed one 3-point pool on the nursery specimen.',
        );
      }
      return;
    }
    for (final actor in state.actors.values.where(
      (actor) =>
          actor.alive && actor.site == state.site && cells.contains(actor.cell),
    )) {
      if (recipe.effect == 'heat' || recipe.effect == 'gentleHeat') {
        if (recipe.effect == 'gentleHeat') {
          state.recentEvents.add(
            'Gentle Sear suppressed direct harm to ${actor.id}.',
          );
        } else {
          final damage = math.max(0, 2 + _heatModifier(state, actor));
          _hurtActorHeat(state, actor, damage, 'spell heat');
          if (actor.kind == 'sentinel') {
            state.observations.add('brace:${actor.id}:heat');
          }
        }
      } else if (recipe.effect == 'force' || recipe.effect == 'drawForce') {
        final landing = actor.kind == 'warden' || actor.kind == 'porter'
            ? null
            : _impulseLanding(
                state,
                actor,
                location,
                draw: recipe.effect == 'drawForce',
              );
        if (landing != null) {
          actor.cell = landing;
          _triggerSigilForActor(state, actor, pack);
          state.intentions.remove(actor.id);
          state.observations.remove('brace:${actor.id}:physical');
          state.observations.remove('brace:${actor.id}:heat');
          state.recentEvents.add(
            '${actor.id} was displaced to $landing; its intention broke.',
          );
        } else {
          state.recentEvents.add(
            '${actor.id} could not be displaced; the landing was blocked.',
          );
        }
      }
    }
    if ((recipe.effect == 'force' || recipe.effect == 'drawForce') &&
        state.site == CampaignSiteId.serviceCourt) {
      if (cells.contains(state.weightCell)) {
        final landing = _impulseLandingForCell(
          state,
          state.weightCell,
          location,
          movingId: 'weight',
          draw: recipe.effect == 'drawForce',
        );
        state.observations.add(
          landing == null ? 'impulse:blocked' : 'impulse:open',
        );
        if (landing == null) {
          state.recentEvents.add(
            'The counterweight paid the impulse but its landing was blocked.',
          );
        } else {
          state.weightCell = landing;
          state.recentEvents.add('The counterweight moved to $landing.');
        }
        if (state.observations.containsAll({
          'impulse:blocked',
          'impulse:open',
        })) {
          _award(state, 'impulse-clearance');
          state.knowledge.add('recipe:draw-impulse-line');
        }
      }
      if (state.fragilePaperStatus == 'loose' &&
          cells.contains(state.fragilePaperCell)) {
        final landing = _impulseLandingForCell(
          state,
          state.fragilePaperCell,
          location,
          movingId: 'fragile-paper',
          draw: recipe.effect == 'drawForce',
        );
        if (landing != null) {
          state.fragilePaperCell = landing;
          state.recentEvents.add('The loose paper moved to $landing.');
        }
      }
    }
    if (recipe.effect == 'heat' || recipe.effect == 'gentleHeat') {
      final carried = state.cargo;
      if (cells.contains(state.player) && carried != null) {
        state.cargo = null;
        state.fragilePaperStatus = 'destroyed';
        state.recentEvents.add('$carried became ash from carried heat.');
      }
      if (location.points['shelter-timber']?.cell case final timber?
          when cells.contains(timber) && !state.timberSpent) {
        state
          ..timberSpent = true
          ..timberBurning = true
          ..timberFlameRemaining = 3;
        state.observations.add('timber:consumed');
        state.recentEvents.add(
          'The one timber bundle was consumed; its obstruction is gone and flame has 3 boundaries.',
        );
      }
      if (state.fragilePaperStatus == 'loose' &&
          cells.contains(state.fragilePaperCell)) {
        state.fragilePaperStatus = 'destroyed';
        state.recentEvents.add(
          'The loose fragile history sheet became inert ash.',
        );
      }
      if (state.site == CampaignSiteId.glasshouse &&
          state.nurseryHp > 0 &&
          cells.contains(location.points['nursery-specimen']!.cell)) {
        _hurtSpecimenHeat(
          state,
          recipe.effect == 'gentleHeat' ? 1 : 2,
          'spell heat',
        );
      }
      for (final id in _activeWaterIds(state)) {
        if (cells.contains(location.points[id]?.cell) &&
            state.frozenWater.remove(id)) {
          state.recentEvents.add('$id thawed back into moving water.');
        }
      }
    }
    if (recipe.effect == 'cold' &&
        state.timberBurning &&
        cells.contains(location.points['shelter-timber']?.cell)) {
      state.timberBurning = false;
      state.timberFlameRemaining = 0;
      state.recentEvents.add('The timber flame was extinguished.');
    }
    if (recipe.effect == 'cold') {
      for (final id in _activeWaterIds(state)) {
        if (cells.contains(location.points[id]?.cell) &&
            state.frozenWater.add(id)) {
          state.recentEvents.add('$id froze; its moving-water hazard paused.');
        }
      }
    }
  }

  static Cell? _impulseLanding(
    CampaignState state,
    CampaignActorState actor,
    CampaignLocation location, {
    bool draw = false,
  }) {
    return _impulseLandingForCell(
      state,
      actor.cell,
      location,
      movingId: actor.id,
      draw: draw,
    );
  }

  static Cell? _impulseLandingForCell(
    CampaignState state,
    Cell source,
    CampaignLocation location, {
    required String movingId,
    bool draw = false,
  }) {
    final direction = draw ? -1 : 1;
    final dx = (source.x - state.player.x).sign * direction;
    final dy = (source.y - state.player.y).sign * direction;
    if (dx.abs() + dy.abs() != 1) return null;
    final landing = Cell(source.x + dx, source.y + dy);
    final occupiedByOtherActor = state.actors.values.any(
      (actor) =>
          actor.alive &&
          actor.site == state.site &&
          actor.id != movingId &&
          actor.cell == landing,
    );
    if (occupiedByOtherActor ||
        !_landingAvailable(state, landing, location, movingId: movingId)) {
      return null;
    }
    return landing;
  }

  static int _heatModifier(CampaignState state, CampaignActorState actor) {
    if (actor.kind == 'warden') return -1;
    if (actor.id == 'custodian-sentinel') {
      return switch (state.manifest.history) {
        HistoryFamily.rescueClosure => -1,
        HistoryFamily.brokenSharing => 1,
        HistoryFamily.inheritedDebt => 0,
      };
    }
    return 0;
  }

  static int _physicalModifier(CampaignState state, CampaignActorState actor) {
    if (actor.kind == 'porter') return -1;
    if (actor.id == 'custodian-sentinel' &&
        state.manifest.history == HistoryFamily.rescueClosure) {
      return 1;
    }
    return 0;
  }

  static void _interact(CampaignState state, String id, CampaignPack pack) {
    final parts = id.split(':');
    final objectId = parts.first;
    final choice = parts.length > 1 ? parts[1] : null;
    switch (objectId) {
      case 'spring-valve':
        state.waterAllocation = choice!;
        state.observations.add('allocation:${state.waterAllocation}');
        _cycle(state, pack, action: 'operate valve');
        state.recentEvents.add(
          'Two water units now follow ${state.waterAllocation}.',
        );
      case 'service-gate':
        state.gateOpen = choice == 'open';
        state.observations.add(state.gateOpen ? 'gate:open' : 'gate:closed');
        _cycle(state, pack, action: 'operate gate');
        state.recentEvents.add(
          'The service gate is ${state.gateOpen ? 'open' : 'closed'}.',
        );
      case 'fragile-paper':
        if (state.cargo == null && state.fragilePaperStatus == 'loose') {
          state.cargo = objectId;
          state.fragilePaperStatus = 'carried';
          _cycle(state, pack, action: 'collect paper');
          state.recentEvents.add(
            'Carrying the fragile history sheet; heat can destroy it.',
          );
        }
      case 'contrast-marker':
        state.observations.add('heat-body-contrast');
        _award(state, 'heat-body-contrast');
        _cycle(state, pack, action: 'inspect marker');
      case 'archive':
        if (state.cargo == 'fragile-paper') {
          state.secured.add('fragile-paper');
          state.fragilePaperStatus = 'secured';
          state.cargo = null;
          state.recentEvents.add(
            'Secured the original fragile-paper ID in the refuge archive.',
          );
        } else if (state.fragilePaperStatus == 'secured' &&
            state.cargo == null) {
          state.secured.remove('fragile-paper');
          state.fragilePaperStatus = 'carried';
          state.cargo = 'fragile-paper';
          state.recentEvents.add(
            'Retrieved the original fragile-paper ID; it is at risk again.',
          );
        } else {
          state.recentEvents.add(
            'The archive preserves ${state.secured.length} field records.',
          );
        }
        _cycle(state, pack, action: 'use refuge archive');
      case 'court-history':
        state.observations.add('historical-witness');
        _cycle(state, pack, action: 'record court history');
        state.recentEvents.add(
          'Recorded a durable historical witness from anchored ceramic.',
        );
      case 'nursery-marker':
        state.observations.add('nursery-marker');
        _cycle(state, pack, action: 'record nursery marker');
        state.recentEvents.add(
          'Recorded the nursery marker from the public dry approach.',
        );
      default:
        state.observations.add('inspected:$objectId');
        _cycle(state, pack, action: 'inspect');
    }
  }

  static void _talk(CampaignState state, String id) {
    state.observations.add('interest:$id');
    final line = switch (id) {
      'mera' => 'Mera asks for a recorded allocation that the glasshouse can actually sustain.',
      'warden' => 'The warden values restraint around roots and open flame.',
      'custodian-sentinel' =>
        'The custodian sentinel repeats its inherited exclusion warning.',
      'sile' => 'Sile asks that the blocked service gate and its history be documented.',
      'porter' =>
        'The porter offers guarded passage but cannot receive Contact.',
      'rootbound-sentinel' =>
        'The rootbound sentinel marks this gallery as restricted.',
      _ => 'No response.',
    };
    final meraGrant =
        id == 'mera' &&
        state.manifest.history == HistoryFamily.inheritedDebt &&
        state.observations.contains('nursery-marker') &&
        state.observations.contains('inspected:allocation-record') &&
        state.observations.any((entry) => entry.startsWith('allocation:')) &&
        !state.observations.contains('harm:mera');
    if (meraGrant) {
      state.permissions.add('mera:territory');
      state.warningGrace.remove('mera');
      state.recentEvents.add(
        'Mera grants the exact researcher inspection exception; other exclusions remain.',
      );
    }
    if (id == 'sile' && !state.gateOpen) {
      state.observations.add('request:sile:open-gate');
      state.recentEvents.add(
        'Sile accepted the service-gate request. Her saved current action resolves before the goal enters her next selector.',
      );
    }
    state.knowledge.add('report:$id');
    state.recentEvents.add(line);
  }

  static void _settle(CampaignState state, String detail) {
    final parts = detail.split(':');
    final quest = parts.first;
    final outcome = parts[1];
    state.completedQuests.add(quest);
    if (quest == 'spring') {
      state.springOutcome = outcome;
    } else {
      state.atlasOutcome = outcome;
    }
    _award(state, quest == 'spring' ? 'spring-settlement' : 'atlas-deposit');
    state.recentEvents.add(
      quest == 'spring'
          ? 'The divided spring records ${_outcomeLabel(outcome).toLowerCase()} as its witnessed, physically valid settlement.'
          : 'The Field Atlas records ${_outcomeLabel(outcome).toLowerCase()} with its secured history and useful contrast.',
    );
  }

  static void _award(CampaignState state, String id) {
    if (!state.awards.add(id)) return;
    state.xp += _awardValue(id);
    state.level = state.xp >= 12
        ? 4
        : state.xp >= 7
        ? 3
        : state.xp >= 3
        ? 2
        : 1;
  }

  static int _awardValue(String id) => switch (id) {
    'spring-settlement' || 'atlas-deposit' => 3,
    'heat-body-contrast' || 'impulse-clearance' => 1,
    _ => 0,
  };

  static bool _questReady(CampaignState state, String? quest) =>
      switch (quest) {
        'spring' =>
          !state.completedQuests.contains('spring') &&
              state.observations.contains('inspected:allocation-record') &&
              state.observations.any((id) => id.startsWith('allocation:')) &&
              state.observations.contains('interest:mera'),
        'atlas' =>
          !state.completedQuests.contains('atlas') &&
              state.observations.contains('historical-witness') &&
              (state.observations.contains('heat-body-contrast') ||
                  state.observations.containsAll({
                    'impulse:blocked',
                    'impulse:open',
                  })) &&
              state.observations.contains('interest:sile') &&
              state.fragilePaperStatus == 'secured',
        _ => false,
      };

  static String _questRequirement(CampaignState state, String? quest) =>
      quest == 'spring'
      ? 'Record the ceramic allocation, commit a valid allocation, and hear Mera’s affected interest.'
      : 'Record court history, secure the original paper, hear Sile, and record either the heat/body or blocked/open Force contrast.';

  static String _outcomeLabel(String? outcome) => switch (outcome) {
    'preserve' => 'Preserve',
    'restore' => 'Restore',
    'share' => 'Share',
    'private' => 'Keep private',
    'practical' => 'Publish practical facts',
    'custodians' => 'Entrust to Custodians',
    'rootbound' => 'Entrust to Rootbound',
    'hearth' => 'Entrust to Hearth',
    _ => 'Unknown',
  };

  static String _speechPreview(
    CampaignActorState actor,
    CampaignState state,
  ) => switch (actor.id) {
    'mera' => 'Records Mera’s affected interest in the divided spring.',
    'sile' when !state.gateOpen => 'Records Sile’s affected interest and requests the existing gate. Her saved current action remains first; danger can still delay the goal.',
    'sile' => 'Records Sile’s affected interest in the service court history.',
    'porter' => 'Reveals guarded passage; this body rejects Contact.',
    _ =>
      'Records this inhabitant’s present warning without changing allegiance.',
  };

  static List<Cell> _spellCells(
    CampaignState state,
    Cell target,
    String form,
    CampaignLocation location,
  ) {
    final origin = state.player;
    bool blocks(Cell cell) =>
        location.construction.collision.contains(cell) ||
        state.site == CampaignSiteId.serviceCourt &&
            !state.gateOpen &&
            cell == location.points['service-gate']?.cell;
    if (form == 'touch' || form == 'sigil') {
      if (origin == target) return [target];
      final direction = alignedDirection(origin, target, range: 1);
      return direction != null &&
              clearCorner(origin, direction, blocks) &&
              !blocks(target)
          ? [target]
          : const [];
    }
    final direction = alignedDirection(origin, target, range: 3);
    if (direction == null) return const [];
    final distance = math.max(
      (target.x - origin.x).abs(),
      (target.y - origin.y).abs(),
    );
    final cells = <Cell>[];
    var previous = origin;
    for (var i = 1; i <= distance; i++) {
      if (!clearCorner(previous, direction, blocks)) break;
      final cell = previous.toward(direction);
      if (blocks(cell)) break;
      cells.add(cell);
      previous = cell;
    }
    return cells;
  }

  static void _hurtPlayer(CampaignState state, int amount, String source) {
    final absorbed = math.min(state.shield, amount);
    state.shield -= absorbed;
    if (state.shield == 0) {
      state
        ..shieldBoundaries = 0
        ..shieldInstalledCycle = -1;
      if (state.maintainedAegisTarget == 'player') {
        state.maintainedAegisTarget = null;
      }
    }
    final applied = amount - absorbed;
    state.hp = math.max(0, state.hp - applied);
    if (applied > 0) state.recentEvents.add('$source dealt $applied harm.');
    if (state.hp == 0) {
      state.defeated = true;
      state.intentions.clear();
      if (state.cargo == 'fragile-paper') {
        state
          ..cargo = null
          ..fragilePaperStatus = 'lost';
        state.recentEvents.add(
          'The unsecured fragile-paper ID was lost permanently.',
        );
      }
      state.recentEvents.add('Defeated. Recover explicitly at the refuge.');
    }
  }

  static void _hurtPlayerHeat(CampaignState state, int amount, String source) {
    if (state.wetDryRemaining > 0) {
      state.wetDryRemaining = 0;
      amount = math.max(0, amount - 1);
      state.recentEvents.add('Wet was consumed and reduced $source heat by 1.');
    }
    _hurtPlayer(state, amount, source);
  }

  static void _hurtActor(
    CampaignState state,
    CampaignActorState actor,
    int amount,
    String type,
  ) {
    final absorbed = math.min(actor.shield, amount);
    actor.shield -= absorbed;
    if (actor.shield == 0) {
      actor
        ..shieldBoundaries = 0
        ..shieldInstalledCycle = -1;
      if (state.maintainedAegisTarget == actor.id) {
        state.maintainedAegisTarget = null;
      }
    }
    amount -= absorbed;
    if (amount <= 0) {
      state.recentEvents.add('${actor.id} resisted the $type effect.');
      return;
    }
    actor.hp = math.max(0, actor.hp - amount);
    if (actor.hp == 0) {
      actor.alive = false;
      state.intentions.remove(actor.id);
      state.recentEvents.add(
        '${actor.id} fell; its published intention vanished.',
      );
    } else {
      actor.disposition = 'hostile';
      state.recentEvents.add('${actor.id} took $amount $type harm.');
    }
  }

  static void _hurtActorHeat(
    CampaignState state,
    CampaignActorState actor,
    int amount,
    String source,
  ) {
    if (actor.wetDryRemaining > 0) {
      actor.wetDryRemaining = 0;
      amount = math.max(0, amount - 1);
      state.recentEvents.add(
        '${actor.id}’s Wet state reduced $source heat by 1.',
      );
    }
    _hurtActor(state, actor, amount, 'heat');
  }

  static void _hurtSpecimen(CampaignState state, int amount, String source) {
    final absorbed = math.min(state.nurseryShield, amount);
    state.nurseryShield -= absorbed;
    if (state.nurseryShield == 0) {
      state
        ..nurseryShieldBoundaries = 0
        ..nurseryShieldInstalledCycle = -1;
      if (state.maintainedAegisTarget == 'nursery-specimen') {
        state.maintainedAegisTarget = null;
      }
    }
    final applied = amount - absorbed;
    if (applied == 0) {
      if (absorbed > 0) {
        state.recentEvents.add(
          'The nursery specimen’s Aegis absorbed the $source exposure.',
        );
      }
      return;
    }
    state.nurseryHp = math.max(0, state.nurseryHp - applied);
    state.recentEvents.add(
      'The nursery specimen took $applied harm from $source.',
    );
    if (state.nurseryHp == 0) {
      state.recentEvents.add('The nursery specimen was permanently destroyed.');
    }
  }

  static void _hurtSpecimenHeat(
    CampaignState state,
    int amount,
    String source,
  ) {
    if (state.nurseryWetDryRemaining > 0) {
      state.nurseryWetDryRemaining = 0;
      amount = math.max(0, amount - 1);
      state.recentEvents.add(
        'The nursery specimen’s Wet state reduced $source heat by 1.',
      );
    }
    _hurtSpecimen(state, amount, source);
  }

  static Cell? _stepToward(
    Cell from,
    Cell target,
    CampaignState state,
    CampaignPack pack,
  ) {
    final location = pack.locations[state.site]!;
    final blocked = <Cell>{
      state.player,
      for (final actor in state.actors.values)
        if (actor.alive && actor.site == state.site && actor.cell != from)
          actor.cell,
      if (state.site == CampaignSiteId.serviceCourt && !state.gateOpen)
        location.points['service-gate']!.cell,
      if (state.site == CampaignSiteId.serviceCourt) state.weightCell,
      if (state.site == CampaignSiteId.glasshouse && !state.timberSpent)
        location.points['shelter-timber']!.cell,
      if (state.site == CampaignSiteId.glasshouse && state.nurseryHp > 0)
        location.points['nursery-specimen']!.cell,
    };
    final goals = blocked.contains(target)
        ? Direction.cardinals
              .map(target.toward)
              .where(
                (cell) =>
                    location.construction.walk.contains(cell) &&
                    !blocked.contains(cell),
              )
              .toSet()
        : {target};
    if (goals.contains(from)) return null;
    final previous = <Cell, Cell?>{from: null};
    final pending = Queue<Cell>()..add(from);
    Cell? reached;
    while (pending.isNotEmpty && reached == null) {
      final current = pending.removeFirst();
      for (final direction in Direction.cardinals) {
        final next = current.toward(direction);
        if (!location.construction.walk.contains(next) ||
            blocked.contains(next) ||
            previous.containsKey(next)) {
          continue;
        }
        previous[next] = current;
        if (goals.contains(next)) {
          reached = next;
          break;
        }
        pending.add(next);
      }
    }
    if (reached == null) return null;
    var step = reached;
    while (previous[step] != from) {
      step = previous[step]!;
    }
    return step;
  }

  static bool _lineVisible(
    CampaignState state,
    Cell from,
    Cell to,
    CampaignLocation location,
  ) {
    bool blocks(Cell cell) =>
        location.construction.collision.contains(cell) ||
        state.site == CampaignSiteId.serviceCourt &&
            !state.gateOpen &&
            cell == location.points['service-gate']?.cell;
    final dx = (to.x - from.x).abs();
    final dy = (to.y - from.y).abs();
    final steps = math.max(dx, dy);
    if (steps == 0) return true;
    var previous = from;
    for (var i = 1; i < steps; i++) {
      final x = from.x + ((to.x - from.x) * i / steps).round();
      final y = from.y + ((to.y - from.y) * i / steps).round();
      final cell = Cell(x, y);
      if (x != previous.x &&
          y != previous.y &&
          (blocks(Cell(x, previous.y)) || blocks(Cell(previous.x, y)))) {
        return false;
      }
      if (blocks(cell)) {
        return false;
      }
      previous = cell;
    }
    if (to.x != previous.x &&
        to.y != previous.y &&
        (blocks(Cell(to.x, previous.y)) || blocks(Cell(previous.x, to.y)))) {
      return false;
    }
    return true;
  }
}

extension on int {
  bool inRange(int minimum, int maximum) => this >= minimum && this <= maximum;
}

int _compareCells(Cell a, Cell b) {
  final y = a.y.compareTo(b.y);
  return y != 0 ? y : a.x.compareTo(b.x);
}

String stableCampaignJson(Object? value) {
  Object? sort(Object? item) {
    if (item is Map) {
      final keys = item.keys.cast<String>().toList()..sort();
      return {for (final key in keys) key: sort(item[key])};
    }
    if (item is Iterable) return item.map(sort).toList();
    return item;
  }

  return jsonEncode(sort(value));
}
