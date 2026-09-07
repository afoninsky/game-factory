import 'package:arcane_frontier/campaign/campaign_content.dart';
import 'package:arcane_frontier/campaign/campaign_model.dart';
import 'package:arcane_frontier/game/laboratory.dart' show Cell, Direction;
import 'package:arcane_frontier/location_framework/grid_location.dart'
    show opposite;
import 'package:flutter_test/flutter_test.dart';

void main() {
  late CampaignPack pack;
  late CampaignState state;
  var command = 0;

  setUp(() {
    final manifest = CampaignGenerator.generate(
      'campaign-model',
      history: HistoryFamily.inheritedDebt,
      transform: LayoutTransform.identity,
    );
    pack = CampaignPack(manifest);
    state = CampaignState.begin(manifest);
    command = 0;
  });

  CampaignResolution apply(
    String kind, {
    Cell? target,
    String? detail,
    String? id,
    int? revision,
  }) {
    final result = CampaignRules.apply(
      state,
      CampaignCommand(
        id: id ?? 'ct${command++}',
        expectedRevision: revision ?? state.revision,
        kind: kind,
        target: target,
        detail: detail,
      ),
      pack,
    );
    if (result.accepted) state = result.state;
    return result;
  }

  void moveToward(Cell target, {int limit = 160}) {
    for (var i = 0; i < limit; i++) {
      if (state.player == target || state.player.distance(target) <= 1) return;
      final result = apply('move', target: target);
      expect(result.accepted, isTrue, reason: result.reason);
      expect(state.defeated, isFalse, reason: 'defeated en route to $target');
    }
    fail('route did not reach $target');
  }

  test('begin stores complete bounded identity and six inhabitants', () {
    expect(campaignRecipes, hasLength(12));
    expect(state.actors, hasLength(6));
    expect(state.prepared, ['sear-touch', 'cool-touch', 'impulse-touch']);
    expect(state.focus, 12);
    expect(state.hp, 6);
    expect(state.visitedSites, {CampaignSiteId.refuge.name});
    expect(state.knowledge, contains('recipe:impulse-line'));
    expect(state.knowledge, isNot(contains('recipe:gentle-sear-touch')));
    expect(CampaignRules.invariantViolations(state, pack), isEmpty);
    expect(CampaignState.decode(state.encode()).encode(), state.encode());
  });

  test(
    'command receipts replay exactly and reject collisions or staleness',
    () {
      final first = CampaignCommand(
        id: 'cretry',
        expectedRevision: state.revision,
        kind: 'depart',
        detail: CampaignSiteId.glasshouse.name,
      );
      final committed = CampaignRules.apply(state, first, pack);
      expect(committed.accepted, isTrue);
      final replay = CampaignRules.apply(committed.state, first, pack);
      expect(replay.accepted, isTrue);
      expect(replay.replayed, isTrue);
      expect(replay.state.encode(), committed.state.encode());
      final collision = CampaignRules.apply(
        committed.state,
        CampaignCommand(
          id: 'cretry',
          expectedRevision: committed.state.revision,
          kind: 'channel',
        ),
        pack,
      );
      expect(collision.reason, 'command_id_collision');
      state = committed.state;
      expect(apply('channel', revision: 0).reason, contains('world changed'));
    },
  );

  test(
    'Preview then Cast is exact, stale-safe, paid, and renderer-independent',
    () {
      expect(
        apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
        isTrue,
      );
      final location = pack.locations[state.site]!;
      final target = location.points['shelter-timber']!.cell;
      state
        ..player = location.construction.walk.firstWhere(
          (cell) => cell.distance(target) == 1,
        )
        ..intentions.clear();
      final cast = CampaignCommand(
        id: 'ccast',
        expectedRevision: state.revision,
        kind: 'cast',
        target: target,
        detail: 'sear-touch',
      );
      final preview = CampaignRules.preview(state, cast, pack);
      expect(preview.valid, isTrue);
      expect(preview.cost, 1);
      expect(preview.cells, [target]);
      final beforeFocus = state.focus;
      final result = CampaignRules.apply(state, cast, pack);
      expect(result.accepted, isTrue);
      expect(result.state.focus, beforeFocus - 1);
      expect(result.state.cycle, state.cycle + 1);
      final replay = CampaignRules.apply(result.state, cast, pack);
      expect(replay.replayed, isTrue);
    },
  );

  test('movement is one paid cell, occupancy-aware, and gate-bound', () {
    expect(
      apply('depart', detail: CampaignSiteId.serviceCourt.name).accepted,
      isTrue,
    );
    final gate = pack.locations[state.site]!.points['service-gate']!.cell;
    final before = state.player;
    expect(apply('move', target: gate).accepted, isTrue);
    expect(state.player.distance(before), 1);
    moveToward(gate);
    expect(state.player.distance(gate), 1);
    expect(apply('interact', detail: 'service-gate:open').accepted, isTrue);
    expect(state.gateOpen, isTrue);
  });

  test(
    'movement blocks the current cell instead of applying an empty step',
    () {
      final command = CampaignCommand(
        id: 'ccurrent-cell',
        expectedRevision: state.revision,
        kind: 'move',
        target: state.player,
      );

      final preview = CampaignRules.preview(state, command, pack);
      expect(preview.valid, isFalse);
      expect(preview.detail, contains('already at'));

      final result = CampaignRules.apply(state, command, pack);
      expect(result.accepted, isFalse);
      expect(result.state.encode(), state.encode());
    },
  );

  test(
    'combat requires changing approach and intentions cause consequences',
    () {
      expect(
        apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
        isTrue,
      );
      final sentinel = state.actors['custodian-sentinel']!;
      final adjacent = pack.locations[state.site]!.construction.walk.firstWhere(
        (cell) => cell.distance(sentinel.cell) == 1,
      );
      state.player = adjacent;
      state.intentions['custodian-sentinel'] = CampaignIntent(
        'custodian-sentinel',
        'strike',
        adjacent,
        'custodian-sentinel will strike this cell.',
      );
      final first = apply('contact', target: sentinel.cell);
      expect(first.accepted, isTrue);
      expect(state.actors['custodian-sentinel']!.hp, 7);
      final repeated = apply(
        'contact',
        target: state.actors['custodian-sentinel']!.cell,
      );
      expect(repeated.accepted, isFalse);
      expect(repeated.reason, contains('braced'));
      expect(state.hp, lessThan(6));
    },
  );

  test('actor-relative perception does not share one omniscient set', () {
    expect(
      apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
      isTrue,
    );
    final playerVisible = CampaignRules.visibleCells(state, pack);
    final sentinelVisible = CampaignRules.visibleCells(
      state,
      pack,
      actorId: 'custodian-sentinel',
    );
    expect(playerVisible, isNot(sentinelVisible));
    expect(playerVisible, contains(state.player));
    for (final id in state.lastSeenActors.keys) {
      expect(state.knowledge, contains('seen:$id'));
    }
  });

  test('unseen nearby intentions are reported as directional sound', () {
    expect(
      apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
      isTrue,
    );
    final location = pack.locations[state.site]!;
    final pair = <(Cell, Cell)>[
      for (final origin in location.construction.walk)
        for (final target in location.construction.walk)
          if (origin.distance(target) <= 4 &&
              !CampaignRules.visibleCells(
                state..player = origin,
                pack,
              ).contains(target))
            (origin, target),
    ].first;
    final sentinel = state.actors['custodian-sentinel']!..cell = pair.$2;
    state.player = pair.$1;
    state.intentions['custodian-sentinel'] = CampaignIntent(
      sentinel.id,
      'advance',
      state.player,
      'This exact intention must remain hidden.',
    );
    final reports = CampaignRules.perceivedIntentions(state, pack);
    expect(reports.single, contains('You hear'));
    expect(reports.single, contains('exact cell is unknown'));
    expect(reports.single, isNot(contains('exact intention')));
  });

  test('Channel has no full-Focus exploit and releases Aegis', () {
    expect(apply('channel').accepted, isFalse);
    state.focus = 4;
    expect(apply('channel').reason, contains('expedition pressure'));
    expect(
      apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
      isTrue,
    );
    state
      ..shield = 2
      ..shieldBoundaries = 2
      ..shieldInstalledCycle = state.cycle
      ..maintainedAegisTarget = 'player';
    final cycle = state.cycle;
    expect(apply('channel').accepted, isTrue);
    expect(state.focus, 8);
    expect(state.shield, 0);
    expect(state.cycle, cycle + 1);
  });

  test(
    'an unpressured depleted inhabitant publishes and completes Channel',
    () {
      state.actors['sile']!.focus = 0;
      expect(
        apply('depart', detail: CampaignSiteId.serviceCourt.name).accepted,
        isTrue,
      );
      expect(state.intentions['sile']!.kind, 'channel');
      final location = pack.locations[state.site]!;
      final step = location.construction.walk.firstWhere(
        (cell) =>
            cell.distance(state.player) == 1 &&
            !state.actors.values.any(
              (actor) => actor.alive && actor.cell == cell,
            ),
      );
      expect(apply('move', target: step).accepted, isTrue);
      expect(state.actors['sile']!.focus, 4);
      expect(
        state.recentEvents.any(
          (event) => event.contains('sile completed Channel'),
        ),
        isTrue,
      );
    },
  );

  test('Wait advances one cycle without granting resources or progress', () {
    expect(
      apply('depart', detail: CampaignSiteId.serviceCourt.name).accepted,
      isTrue,
    );
    final cycle = state.cycle;
    final hp = state.hp;
    final focus = state.focus;
    final xp = state.xp;
    expect(apply('wait').accepted, isTrue);
    expect(state.cycle, cycle + 1);
    expect((state.hp, state.focus, state.xp), (hp, focus, xp));
  });

  test('Sile keeps her current action then opens the requested gate', () {
    for (final actor in state.actors.values) {
      if (actor.site == CampaignSiteId.serviceCourt) {
        actor.disposition = 'welcoming';
      }
    }
    expect(
      apply('depart', detail: CampaignSiteId.serviceCourt.name).accepted,
      isTrue,
    );
    final location = pack.locations[state.site]!;
    moveToward(location.points['sile']!.cell);
    final previouslyPublished = state.intentions['sile']!.kind;
    expect(apply('talk', detail: 'sile').accepted, isTrue);
    expect(state.observations, contains('request:sile:open-gate'));
    expect(previouslyPublished, isNot('operate-gate'));
    for (var attempt = 0; attempt < 16 && !state.gateOpen; attempt++) {
      expect(apply('wait').accepted, isTrue);
    }
    expect(state.gateOpen, isTrue);
    expect(state.observations, contains('completed:sile:open-gate'));
    expect(apply('talk', detail: 'sile').accepted, isFalse);
  });

  test('Aegis expires after two subsequent local cycle boundaries', () {
    expect(apply('prepare', detail: 'aegis-touch').accepted, isTrue);
    expect(
      apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
      isTrue,
    );
    expect(
      apply('cast', target: state.player, detail: 'aegis-touch').accepted,
      isTrue,
    );
    expect(state.shield, 3);
    expect(state.shieldBoundaries, 2);

    final exit = pack.locations[state.site]!.construction.exit;
    expect(apply('move', target: exit).accepted, isTrue);
    expect(state.shield, 3);
    expect(state.shieldBoundaries, 1);
    expect(apply('move', target: exit).accepted, isTrue);
    expect(state.shield, 0);
    expect(state.shieldBoundaries, 0);
    expect(state.shieldInstalledCycle, -1);
    expect(state.recentEvents, contains('The explorer’s Aegis expired.'));
  });

  test(
    'Sear Sigil arms later, consumes before payload, and owns maintenance',
    () {
      state.knowledge.add('recipe:sear-sigil');
      state.prepared
        ..clear()
        ..addAll(['aegis-touch', 'sear-sigil', 'cool-touch']);
      expect(
        apply('depart', detail: CampaignSiteId.serviceCourt.name).accepted,
        isTrue,
      );
      final location = pack.locations[state.site]!;
      final sigil = Direction.cardinals.map(state.player.toward).firstWhere((
        cell,
      ) {
        final preview = CampaignRules.preview(
          state,
          CampaignCommand(
            id: 'csigil-probe',
            expectedRevision: state.revision,
            kind: 'cast',
            target: cell,
            detail: 'sear-sigil',
          ),
          pack,
        );
        return location.construction.walk.contains(cell) && preview.valid;
      });
      expect(
        apply('cast', target: state.player, detail: 'aegis-touch').accepted,
        isTrue,
      );
      expect(state.maintainedAegisTarget, 'player');
      state.intentions.clear();
      expect(
        apply('cast', target: sigil, detail: 'sear-sigil').accepted,
        isTrue,
      );
      expect(state.shield, 0);
      expect(state.sigilCell, sigil);
      final hp = state.hp;
      state.intentions.clear();
      expect(apply('move', target: sigil).accepted, isTrue);
      expect(state.hp, hp - 2);
      expect(state.sigilCell, isNull);
      expect(state.sigilBoundaries, 0);
    },
  );

  test('cold pauses moving water and heat resumes the same hazard', () {
    expect(
      apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
      isTrue,
    );
    final location = pack.locations[state.site]!;
    final water = location.points['water-nursery-0']!.cell;
    state
      ..waterAllocation = 'leftOnly'
      ..player = water;
    state.intentions.clear();
    final hp = state.hp;
    final cold = apply('cast', target: water, detail: 'cool-touch');
    expect(cold.accepted, isTrue, reason: cold.reason);
    expect(state.frozenWater, contains('water-nursery-0'));
    expect(state.hp, hp);
    state.intentions.clear();
    final heat = apply('cast', target: water, detail: 'sear-touch');
    expect(heat.accepted, isTrue, reason: heat.reason);
    expect(state.frozenWater, isNot(contains('water-nursery-0')));
    expect(state.hp, hp - 1);
  });

  test('immersion leaves visible Wet that consumes against later heat', () {
    expect(
      apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
      isTrue,
    );
    final location = pack.locations[state.site]!;
    final water = location.points['water-nursery-0']!.cell;
    final approach = Direction.cardinals
        .map(water.toward)
        .firstWhere(
          (cell) =>
              location.construction.walk.contains(cell) &&
              !state.actors.values.any((actor) => actor.cell == cell) &&
              cell != location.points['shelter-timber']!.cell &&
              cell != location.points['nursery-specimen']!.cell,
        );
    state
      ..waterAllocation = 'leftOnly'
      ..player = approach
      ..intentions.clear();
    expect(apply('move', target: water).accepted, isTrue);
    expect(state.player, water);
    expect(state.wetDryRemaining, 1);
    final timber = location.points['shelter-timber']!.cell;
    state
      ..player = timber
      ..timberSpent = true
      ..timberBurning = true
      ..timberFlameRemaining = 2
      ..focus = state.maxFocus - 1;
    final hp = state.hp;
    state.intentions.clear();
    expect(apply('channel').accepted, isTrue);
    expect(state.hp, hp, reason: 'Wet reduces the active flame by one');
    expect(
      state.recentEvents.any((event) => event.contains('Wet was consumed')),
      isTrue,
    );
    expect(state.wetDryRemaining, 0);
  });

  test('harmful Touch cannot misleadingly target the explorer', () {
    expect(
      apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
      isTrue,
    );
    final harmful = CampaignRules.preview(
      state,
      CampaignCommand(
        id: 'c-self-sear',
        expectedRevision: state.revision,
        kind: 'cast',
        target: state.player,
        detail: 'sear-touch',
      ),
      pack,
    );
    expect(harmful.valid, isFalse);
    expect(harmful.detail, contains('support Touch'));
    state.prepared[0] = 'aegis-touch';
    expect(
      apply('cast', target: state.player, detail: 'aegis-touch').accepted,
      isTrue,
    );
  });

  test('Line admits clear diagonals and rejects a solid corner', () {
    expect(
      apply('depart', detail: CampaignSiteId.serviceCourt.name).accepted,
      isTrue,
    );
    state.prepared
      ..clear()
      ..addAll(['sear-line', 'cool-touch', 'impulse-touch']);
    final location = pack.locations[state.site]!;
    (Cell, Cell)? clearDiagonal;
    (Cell, Cell)? blockedDiagonal;
    for (final origin in location.construction.walk) {
      for (final direction in Direction.values.where((d) => d.diagonal)) {
        final target = origin.toward(direction);
        if (!location.construction.walk.contains(target)) continue;
        final flankA = Cell(origin.x + direction.dx, origin.y);
        final flankB = Cell(origin.x, origin.y + direction.dy);
        final blocked =
            location.construction.collision.contains(flankA) ||
            location.construction.collision.contains(flankB);
        if (blocked) {
          blockedDiagonal ??= (origin, target);
        } else {
          clearDiagonal ??= (origin, target);
        }
      }
    }
    expect(clearDiagonal, isNotNull);
    expect(blockedDiagonal, isNotNull);

    state.player = clearDiagonal!.$1;
    var preview = CampaignRules.preview(
      state,
      CampaignCommand(
        id: 'cclear-diagonal',
        expectedRevision: state.revision,
        kind: 'cast',
        target: clearDiagonal.$2,
        detail: 'sear-line',
      ),
      pack,
    );
    expect(preview.valid, isTrue, reason: preview.detail);

    state.player = blockedDiagonal!.$1;
    preview = CampaignRules.preview(
      state,
      CampaignCommand(
        id: 'cblocked-diagonal',
        expectedRevision: state.revision,
        kind: 'cast',
        target: blockedDiagonal.$2,
        detail: 'sear-line',
      ),
      pack,
    );
    expect(preview.valid, isFalse);
  });

  test('force preview declares landing and occupied gates fail in preview', () {
    expect(
      apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
      isTrue,
    );
    final sentinel = state.actors['custodian-sentinel']!;
    state.player = pack.locations[state.site]!.construction.walk.firstWhere(
      (cell) => cell.distance(sentinel.cell) == 1,
    );
    final force = CampaignRules.preview(
      state,
      CampaignCommand(
        id: 'cforce-preview',
        expectedRevision: state.revision,
        kind: 'cast',
        target: sentinel.cell,
        detail: 'impulse-touch',
      ),
      pack,
    );
    expect(force.valid, isTrue);
    expect(force.detail, anyOf(contains('lands at'), contains('blocked at')));

    state
      ..site = CampaignSiteId.serviceCourt
      ..gateOpen = true;
    final gate = pack.locations[state.site]!.points['service-gate']!.cell;
    state.player = gate;
    final close = CampaignRules.preview(
      state,
      CampaignCommand(
        id: 'cgate-preview',
        expectedRevision: state.revision,
        kind: 'interact',
        detail: 'service-gate:close',
      ),
      pack,
    );
    expect(close.valid, isFalse);
    expect(close.detail, contains('occupied'));
  });

  test('all six admitted packs begin and advance through production rules', () {
    for (final manifest in CampaignGenerator.boundedVariationPack) {
      var variation = CampaignState.begin(manifest);
      final variationPack = CampaignPack(manifest);
      final depart = CampaignRules.apply(
        variation,
        CampaignCommand(
          id: 'cvariation-${manifest.history.index}-${manifest.transform.index}',
          expectedRevision: variation.revision,
          kind: 'depart',
          detail: CampaignSiteId.glasshouse.name,
        ),
        variationPack,
      );
      expect(depart.accepted, isTrue, reason: depart.reason);
      variation = depart.state;
      final destination = variationPack
          .locations[variation.site]!
          .construction
          .walk
          .firstWhere((cell) => cell != variation.player);
      final movement = CampaignRules.apply(
        variation,
        CampaignCommand(
          id: 'cmove-${manifest.history.index}-${manifest.transform.index}',
          expectedRevision: variation.revision,
          kind: 'move',
          target: destination,
        ),
        variationPack,
      );
      expect(movement.accepted, isTrue, reason: movement.reason);
      expect(
        CampaignRules.invariantViolations(movement.state, variationPack),
        isEmpty,
      );
    }
  });

  test('one complete two-site expedition settles, returns, and progresses', () {
    expect(apply('prepare', detail: 'aegis-touch').accepted, isTrue);
    expect(
      apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
      isTrue,
    );
    var location = pack.locations[state.site]!;
    moveToward(location.points['allocation-record']!.cell);
    expect(apply('interact', detail: 'allocation-record').accepted, isTrue);
    moveToward(location.points['mera']!.cell);
    expect(apply('talk', detail: 'mera').accepted, isTrue);
    moveToward(location.points['spring-valve']!.cell);
    expect(apply('interact', detail: 'spring-valve:leftOnly').accepted, isTrue);
    expect(apply('settle', detail: 'spring:restore').accepted, isTrue);
    expect(state.springOutcome, 'restore');
    expect(
      apply('cast', target: state.player, detail: 'aegis-touch').accepted,
      isTrue,
    );
    moveToward(location.construction.exit);
    if (state.player != location.construction.exit) {
      expect(
        apply('move', target: location.construction.exit).accepted,
        isTrue,
      );
    }
    expect(apply('return').accepted, isTrue);

    expect(
      apply('depart', detail: CampaignSiteId.serviceCourt.name).accepted,
      isTrue,
    );
    location = pack.locations[state.site]!;
    moveToward(location.points['porter']!.cell);
    expect(apply('talk', detail: 'porter').accepted, isTrue);
    moveToward(location.points['sile']!.cell);
    expect(apply('talk', detail: 'sile').accepted, isTrue);
    moveToward(location.points['service-gate']!.cell);
    if (!state.gateOpen) {
      expect(apply('interact', detail: 'service-gate:open').accepted, isTrue);
    }
    moveToward(location.points['contrast-marker']!.cell);
    expect(apply('interact', detail: 'contrast-marker').accepted, isTrue);
    expect(
      apply('cast', target: state.player, detail: 'aegis-touch').accepted,
      isTrue,
    );
    moveToward(location.points['court-history']!.cell);
    expect(apply('interact', detail: 'court-history').accepted, isTrue);
    moveToward(location.points['fragile-paper']!.cell);
    expect(apply('interact', detail: 'fragile-paper').accepted, isTrue);
    moveToward(location.construction.exit);
    if (state.player != location.construction.exit) {
      expect(
        apply('move', target: location.construction.exit).accepted,
        isTrue,
      );
    }
    expect(apply('return').accepted, isTrue);
    expect(apply('interact', detail: 'archive').accepted, isTrue);
    expect(apply('settle', detail: 'atlas:practical').accepted, isTrue);
    expect(state.atlasOutcome, 'practical');
    expect(state.completedQuests, {'spring', 'atlas'});
    expect(state.xp, 7);
    expect(state.level, 3);
    expect(
      state.visitedSites,
      CampaignSiteId.values.map((site) => site.name).toSet(),
    );
    expect(CampaignState.decode(state.encode()).encode(), state.encode());
  });

  test('defeat recovery loses unsecured paper and freezes off-site state', () {
    expect(
      apply('depart', detail: CampaignSiteId.serviceCourt.name).accepted,
      isTrue,
    );
    state.cargo = 'fragile-paper';
    state.fragilePaperStatus = 'carried';
    state.observations.add('historical-witness');
    state.hp = 0;
    state.defeated = true;
    final actorsBefore = state.actors.map(
      (id, actor) => MapEntry(id, actor.toJson()),
    );
    final localBefore = Map<String, int>.of(state.localCycles);
    expect(apply('recover').accepted, isTrue);
    expect(state.site, CampaignSiteId.refuge);
    expect(state.hp, state.maxHp);
    expect(state.focus, state.maxFocus);
    expect(state.cargo, isNull);
    expect(
      state.actors.map((id, actor) => MapEntry(id, actor.toJson())),
      actorsBefore,
    );
    expect(state.localCycles, localBefore);
    expect(state.observations, contains('historical-witness'));
  });

  test('awards and progression cannot apply twice', () {
    expect(
      apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
      isTrue,
    );
    final location = pack.locations[state.site]!;
    final valve = location.points['spring-valve']!.cell;
    state
      ..player = location.construction.walk.firstWhere(
        (cell) =>
            cell.distance(valve) <= 1 &&
            !state.actors.values.any((actor) => actor.cell == cell),
      )
      ..intentions.clear();
    state.observations.addAll({
      'inspected:allocation-record',
      'allocation:rightOnly',
      'interest:mera',
    });
    expect(apply('settle', detail: 'spring:preserve').accepted, isTrue);
    final saved = state.encode();
    expect(apply('settle', detail: 'spring:preserve').accepted, isFalse);
    expect(state.encode(), saved);
    expect(state.xp, 3);
    expect(state.level, 2);
  });

  test(
    'ordinary counterweight proves paid blocked and open Force outcomes',
    () {
      expect(
        apply('depart', detail: CampaignSiteId.serviceCourt.name).accepted,
        isTrue,
      );
      final location = pack.locations[state.site]!;
      final origin = state.weightCell;
      Cell? blockedContact;
      Cell? openContact;
      for (final direction in Direction.cardinals) {
        final contact = origin.toward(opposite(direction));
        final landing = origin.toward(direction);
        if (!location.construction.walk.contains(contact)) continue;
        if (!location.construction.walk.contains(landing)) {
          blockedContact ??= contact;
        } else if (landing != state.fragilePaperCell &&
            !state.actors.values.any((actor) => actor.cell == landing)) {
          openContact ??= contact;
        }
      }
      expect(blockedContact, isNotNull);
      expect(openContact, isNotNull);
      state
        ..player = blockedContact!
        ..intentions.clear();
      final beforeFocus = state.focus;
      expect(
        apply('cast', target: origin, detail: 'impulse-touch').accepted,
        isTrue,
      );
      expect(state.weightCell, origin);
      expect(state.focus, beforeFocus - 2);
      expect(state.observations, contains('impulse:blocked'));

      state
        ..player = openContact!
        ..intentions.clear();
      expect(
        apply('cast', target: origin, detail: 'impulse-touch').accepted,
        isTrue,
      );
      expect(state.weightCell, isNot(origin));
      expect(state.observations, contains('impulse:open'));
      expect(state.knowledge, contains('recipe:draw-impulse-line'));
      expect(state.awards, contains('impulse-clearance'));

      final moved = state.weightCell;
      Cell? drawOrigin;
      Cell? drawnLanding;
      for (final direction in Direction.cardinals) {
        final landing = moved.toward(direction);
        final candidate = landing.toward(direction);
        if (location.construction.walk.containsAll([landing, candidate]) &&
            landing != state.fragilePaperCell &&
            !state.actors.values.any(
              (actor) => actor.cell == landing || actor.cell == candidate,
            )) {
          drawOrigin = candidate;
          drawnLanding = landing;
          break;
        }
      }
      expect(drawOrigin, isNotNull);
      state.player = drawOrigin!;
      state.prepared
        ..clear()
        ..addAll(['draw-impulse-line', 'cool-touch', 'sear-touch']);
      state.intentions.clear();
      final focusBeforeDraw = state.focus;
      expect(
        apply('cast', target: moved, detail: 'draw-impulse-line').accepted,
        isTrue,
      );
      expect(state.weightCell, drawnLanding);
      expect(state.focus, focusBeforeDraw - 6);
    },
  );

  test('timber is consumed once and flame expires after three boundaries', () {
    expect(
      apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
      isTrue,
    );
    final location = pack.locations[state.site]!;
    final timber = location.points['shelter-timber']!.cell;
    state
      ..player = location.construction.walk.firstWhere(
        (cell) => cell.distance(timber) == 1,
      )
      ..intentions.clear();
    expect(
      apply('cast', target: timber, detail: 'sear-touch').accepted,
      isTrue,
    );
    expect(state.timberSpent, isTrue);
    expect(state.timberBurning, isTrue);
    expect(state.timberFlameRemaining, 2);
    final firstMove = location.construction.walk.firstWhere(
      (cell) => cell.distance(state.player) == 1 && cell != timber,
    );
    expect(apply('move', target: firstMove).accepted, isTrue);
    expect(state.timberFlameRemaining, 1);
    final secondMove = location.construction.walk.firstWhere(
      (cell) => cell.distance(state.player) == 1 && cell != timber,
    );
    expect(apply('move', target: secondMove).accepted, isTrue);
    expect(state.timberBurning, isFalse);
    expect(state.timberFlameRemaining, 0);
    expect(state.timberSpent, isTrue);
  });

  test('territory admission warns, grants one opportunity, then escalates', () {
    expect(
      apply('depart', detail: CampaignSiteId.glasshouse.name).accepted,
      isTrue,
    );
    final sentinel = state.actors['custodian-sentinel']!;
    final location = pack.locations[state.site]!;
    final territory = location.construction.walk.toList()
      ..sort((a, b) {
        final distance = a
            .distance(sentinel.cell)
            .compareTo(b.distance(sentinel.cell));
        if (distance != 0) return distance;
        final y = a.y.compareTo(b.y);
        return y != 0 ? y : a.x.compareTo(b.x);
      });
    state
      ..player = territory.firstWhere((cell) => cell != sentinel.cell)
      ..prepared[0] = 'aegis-touch'
      ..intentions.clear();
    final hp = state.hp;
    expect(
      apply('cast', target: state.player, detail: 'aegis-touch').accepted,
      isTrue,
    );
    expect(state.hp, hp);
    expect(state.warningGrace['custodian-sentinel'], 1);
    expect(state.intentions['custodian-sentinel']!.kind, 'warning');
    expect(
      apply('cast', target: state.player, detail: 'aegis-touch').accepted,
      isTrue,
    );
    expect(state.hp, hp);
    expect(state.warningGrace['custodian-sentinel'], 0);
    expect(state.intentions['custodian-sentinel']!.kind, isNot('warning'));
  });

  test(
    'fragile paper has one persistent loose, carried, secured or lost ID',
    () {
      state
        ..site = CampaignSiteId.serviceCourt
        ..player = state.fragilePaperCell.toward(Direction.west)
        ..intentions.clear();
      if (!pack.locations[state.site]!.construction.walk.contains(
        state.player,
      )) {
        state.player = pack.locations[state.site]!.construction.walk.firstWhere(
          (cell) => cell.distance(state.fragilePaperCell) == 1,
        );
      }
      expect(apply('interact', detail: 'fragile-paper').accepted, isTrue);
      expect(state.fragilePaperStatus, 'carried');
      state
        ..site = CampaignSiteId.refuge
        ..player = pack.locations[CampaignSiteId.refuge]!.construction.entry
        ..intentions.clear();
      expect(apply('interact', detail: 'archive').accepted, isTrue);
      expect(state.fragilePaperStatus, 'secured');
      expect(state.secured, contains('fragile-paper'));
      expect(
        CampaignState.decode(state.encode()).fragilePaperStatus,
        'secured',
      );
      expect(apply('interact', detail: 'archive').accepted, isTrue);
      expect(state.fragilePaperStatus, 'carried');
      state
        ..hp = 0
        ..defeated = true;
      expect(apply('recover').accepted, isTrue);
      expect(state.fragilePaperStatus, 'lost');
      expect(state.secured, isNot(contains('fragile-paper')));
    },
  );

  test('movement alone cannot bypass either authored investigation', () {
    state.observations.addAll({
      'allocation:rightOnly',
      'interest:mera',
      'heat-body-contrast',
      'interest:sile',
    });
    state
      ..fragilePaperStatus = 'secured'
      ..secured.add('fragile-paper');
    final spring = apply('settle', detail: 'spring:preserve');
    expect(spring.accepted, isFalse);
    expect(spring.reason, contains('ceramic allocation'));
    final atlas = apply('settle', detail: 'atlas:private');
    expect(atlas.accepted, isFalse);
    expect(atlas.reason, contains('court history'));
  });
}
