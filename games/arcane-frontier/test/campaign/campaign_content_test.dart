import 'package:arcane_frontier/campaign/campaign_content.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('bounded pack admits all three histories and both transforms', () {
    final manifests = CampaignGenerator.boundedVariationPack;
    expect(manifests, hasLength(6));
    expect(
      manifests.map((m) => m.history).toSet(),
      HistoryFamily.values.toSet(),
    );
    expect(
      manifests.map((m) => m.transform).toSet(),
      LayoutTransform.values.toSet(),
    );
    for (final manifest in manifests) {
      expect(manifest.fallbackUsed, isFalse);
      expect(manifest.attempt, inInclusiveRange(0, 31));
      expect(CampaignPack(manifest).diagnostics, isEmpty);
    }
  });

  test('generation is deterministic and fallback declaration is truthful', () {
    final a = CampaignGenerator.generate('portable-seed');
    final b = CampaignGenerator.generate('portable-seed');
    expect(a.toJson(), b.toJson());
    expect(a.id, b.id);
    // Independently derived from SHA-256(
    // "af-sha256-counter-2026-09-07-v1\0portable-seed\00").
    expect(a.history, HistoryFamily.brokenSharing);
    expect(a.transform, LayoutTransform.identity);
    var rejected = 0;
    final forcedFallback = CampaignGenerator.generate(
      'forced-rejection',
      additionalAdmission: (_) {
        rejected++;
        return false;
      },
    );
    expect(rejected, CampaignGenerator.maxAttempts);
    expect(forcedFallback.toJson(), CampaignGenerator.fallback.toJson());
    expect(CampaignGenerator.fallback.fallbackUsed, isTrue);
    expect(CampaignGenerator.fallback.attempt, 32);
    expect(CampaignPack(CampaignGenerator.fallback).diagnostics, isEmpty);
  });

  test(
    'production binding uses connected authored cells and invertible mirror',
    () {
      final manifest = CampaignGenerator.generate(
        'binding',
        history: HistoryFamily.rescueClosure,
        transform: LayoutTransform.mirrorHorizontal,
      );
      final pack = CampaignPack(manifest);
      expect(pack.locations.values.map((site) => site.construction.family), [
        'branching',
        'loop',
        'spine',
      ]);
      for (final site in pack.locations.values) {
        expect(site.diagnostics, isEmpty);
        expect(site.construction.floodFill(), site.construction.walk);
        for (final point in site.points.values) {
          final display = site.displayCell(point.cell, manifest.transform);
          expect(site.authoredCell(display, manifest.transform), point.cell);
          expect(site.construction.walk, contains(point.cell));
        }
      }
    },
  );

  test('broken sharing never admits the unavailable split allocation', () {
    for (final transform in LayoutTransform.values) {
      final manifest = CampaignGenerator.generate(
        'broken-${transform.name}',
        history: HistoryFamily.brokenSharing,
        transform: transform,
      );
      expect(CampaignPack(manifest).startingAllocation, isNot('split'));
    }
  });

  test('history families retain exact historical and starting allocations', () {
    final expected = {
      HistoryFamily.rescueClosure: ('leftOnly', 'rightOnly'),
      HistoryFamily.brokenSharing: ('rightOnly', 'leftOnly'),
      HistoryFamily.inheritedDebt: ('leftOnly', 'rightOnly'),
    };
    for (final entry in expected.entries) {
      final pack = CampaignPack(
        CampaignGenerator.generate(
          'allocation-${entry.key.name}',
          history: entry.key,
          transform: LayoutTransform.identity,
        ),
      );
      expect((pack.historicalAllocation, pack.startingAllocation), entry.value);
    }
  });
}
