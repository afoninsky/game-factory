import 'dart:convert';

import 'package:arcane_frontier/campaign/campaign_content.dart';
import 'package:arcane_frontier/campaign/campaign_model.dart';
import 'package:arcane_frontier/game/laboratory.dart' show Cell;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('capture journeys reach real Glasshouse states through the reducer', () {
    final manifest = CampaignGenerator.generate(
      'owner-first-expedition-v1',
      history: HistoryFamily.inheritedDebt,
      transform: LayoutTransform.identity,
    );
    final pack = CampaignPack(manifest);
    var state = CampaignState.begin(manifest);
    final trace = <Map<String, Object?>>[];
    void apply(String kind, {Cell? target, String? detail}) {
      final command = CampaignCommand(
        id: 'capture-${trace.length}',
        expectedRevision: state.revision,
        kind: kind,
        target: target,
        detail: detail,
      );
      final result = CampaignRules.apply(state, command, pack);
      expect(result.accepted, isTrue, reason: result.reason);
      state = result.state;
      trace.add(command.toJson());
      expect(CampaignRules.invariantViolations(state, pack), isEmpty);
    }

    apply('depart', detail: 'glasshouse');
    final start = state.encode();
    final baseTrace = List<Map<String, Object?>>.of(trace);
    final location = pack.locations[state.site]!;
    final states = <String, Object>{};
    void reset() {
      state = CampaignState.decode(start);
      trace
        ..clear()
        ..addAll(baseTrace);
    }

    void walk(Cell target) {
      for (var i = 0; i < 160 && state.player.distance(target) > 1; i++) {
        apply('move', target: target);
        expect(
          state.defeated,
          isFalse,
          reason: 'Defeated while approaching $target',
        );
      }
      expect(state.player.distance(target), lessThanOrEqualTo(1));
    }

    void save(String name, {Cell? target, String? spell}) {
      states[name] = {
        'state': state.toJson(),
        'trace': List.of(trace),
        'target': target?.toJson(),
        'spell': spell,
      };
    }

    for (var i = 0; i < 7; i++) {
      apply('move', target: state.actors['mera']!.cell);
    }
    save('corridor');
    walk(state.actors['mera']!.cell);
    save('interaction', target: state.actors['mera']!.cell);
    reset();
    final water = location.points['water-hearth-0']!.cell;
    walk(water);
    final cast = CampaignCommand(
      id: 'cforecast',
      expectedRevision: state.revision,
      kind: 'cast',
      target: water,
      detail: 'cool-touch',
    );
    expect(CampaignRules.preview(state, cast, pack).valid, isTrue);
    expect(
      CampaignRules.apply(state, cast, pack).state.frozenWater.length,
      greaterThan(state.frozenWater.length),
    );
    save('exploration');
    save('spell', target: water, spell: 'cool-touch');
    reset();
    final sentinel = state.actors['custodian-sentinel']!.cell;
    walk(sentinel);
    if (!state.intentions.values.any(
      (i) => i.kind == 'warning' || i.kind == 'sear' || i.kind == 'strike',
    )) {
      apply('wait');
    }
    expect(
      state.intentions.values.any(
        (i) => i.kind == 'warning' || i.kind == 'sear' || i.kind == 'strike',
      ),
      isTrue,
    );
    save('hostile');
    // Retained by the remote test log for the CDP capture tool. These are
    // reducer-derived saves, not a runtime fixture or alternate game.
    // ignore: avoid_print
    print('GLASSHOUSE_CAPTURE_STATES=${jsonEncode(states)}');
  });
}
