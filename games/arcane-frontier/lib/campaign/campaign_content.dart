import 'dart:convert';

import '../game/location_construction.dart';
import '../location_framework/conservatory_layers.dart';
import '../location_framework/game_location_adapter.dart';
import '../location_framework/grid_location.dart';

const campaignContentVersion = 'af-first-expedition-2026-09-07-v1';
const campaignGenerationVersion = 'af-sha256-counter-2026-09-07-v1';

enum HistoryFamily { rescueClosure, brokenSharing, inheritedDebt }

enum LayoutTransform { identity, mirrorHorizontal }

enum CampaignSiteId { refuge, glasshouse, serviceCourt }

extension HistoryFamilyLabel on HistoryFamily {
  String get label => switch (this) {
    HistoryFamily.rescueClosure => 'Rescue closure',
    HistoryFamily.brokenSharing => 'Broken sharing',
    HistoryFamily.inheritedDebt => 'Inherited debt',
  };
}

extension LayoutTransformLabel on LayoutTransform {
  String get label => switch (this) {
    LayoutTransform.identity => 'Identity',
    LayoutTransform.mirrorHorizontal => 'Mirror horizontal',
  };
}

extension CampaignSiteLabel on CampaignSiteId {
  String get label => switch (this) {
    CampaignSiteId.refuge => 'Field refuge',
    CampaignSiteId.glasshouse => 'Buried glasshouse',
    CampaignSiteId.serviceCourt => 'Breached service court',
  };
}

final class CampaignManifest {
  const CampaignManifest({
    required this.seed,
    required this.history,
    required this.transform,
    required this.attempt,
    required this.fallbackUsed,
  });

  final String seed;
  final HistoryFamily history;
  final LayoutTransform transform;
  final int attempt;
  final bool fallbackUsed;

  String get id =>
      '$campaignContentVersion:${history.name}:${transform.name}:$seed';

  Map<String, Object> toJson() => {
    'contentVersion': campaignContentVersion,
    'generationVersion': campaignGenerationVersion,
    'seed': seed,
    'history': history.name,
    'transform': transform.name,
    'attempt': attempt,
    'fallbackUsed': fallbackUsed,
  };

  factory CampaignManifest.fromJson(Object? value) {
    final map = value as Map<String, Object?>;
    if (map['contentVersion'] != campaignContentVersion ||
        map['generationVersion'] != campaignGenerationVersion ||
        map['seed'] is! String ||
        map['attempt'] is! int ||
        map['fallbackUsed'] is! bool) {
      throw const FormatException('Incompatible campaign manifest');
    }
    return CampaignManifest(
      seed: map['seed']! as String,
      history: HistoryFamily.values.byName(map['history']! as String),
      transform: LayoutTransform.values.byName(map['transform']! as String),
      attempt: map['attempt']! as int,
      fallbackUsed: map['fallbackUsed']! as bool,
    );
  }
}

/// The bounded catalogue is admitted by a portable SHA-256 counter stream.
/// A caller may pin a family/transform for tests; normal Begin uses the stream.
abstract final class CampaignGenerator {
  static const maxAttempts = 32;
  static const fallback = CampaignManifest(
    seed: 'arcane-frontier-fallback-v1',
    history: HistoryFamily.inheritedDebt,
    transform: LayoutTransform.identity,
    attempt: 32,
    fallbackUsed: true,
  );

  static CampaignManifest generate(
    String seed, {
    HistoryFamily? history,
    LayoutTransform? transform,
    bool Function(CampaignManifest candidate)? additionalAdmission,
  }) {
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      final digest = _Sha256.digest(
        utf8.encode('$campaignGenerationVersion\u0000$seed\u0000$attempt'),
      );
      final candidate = CampaignManifest(
        seed: seed,
        history: history ?? HistoryFamily.values[digest[0] % 3],
        transform: transform ?? LayoutTransform.values[digest[1] % 2],
        attempt: attempt,
        fallbackUsed: false,
      );
      if (CampaignPack(candidate).diagnostics.isEmpty &&
          (additionalAdmission?.call(candidate) ?? true)) {
        return candidate;
      }
    }
    return fallback;
  }

  static List<CampaignManifest> get boundedVariationPack => [
    for (final history in HistoryFamily.values)
      for (final transform in LayoutTransform.values)
        generate(
          'catalogue-${history.name}-${transform.name}',
          history: history,
          transform: transform,
        ),
  ];
}

final class BoundPoint {
  const BoundPoint({
    required this.id,
    required this.label,
    required this.cell,
    required this.kind,
    this.blocks = false,
  });

  final String id;
  final String label;
  final Cell cell;
  final String kind;
  final bool blocks;
}

final class CampaignLocation {
  const CampaignLocation({
    required this.id,
    required this.layers,
    required this.construction,
    required this.points,
  });

  final CampaignSiteId id;
  final ConservatoryLayers layers;
  final GameLocationConstruction construction;
  final Map<String, BoundPoint> points;

  Cell displayCell(Cell authored, LayoutTransform transform) =>
      transform == LayoutTransform.identity
      ? authored
      : Cell(layers.location.columns - 1 - authored.x, authored.y);

  Cell authoredCell(Cell displayed, LayoutTransform transform) =>
      displayCell(displayed, transform);

  List<String> get diagnostics {
    final errors = <String>[...construction.diagnostics];
    final cells = <Cell>{};
    for (final point in points.values) {
      if (!construction.walk.contains(point.cell)) {
        errors.add('${point.id} is not on an authored walk cell');
      }
      if (!cells.add(point.cell)) {
        errors.add('${point.id} overlaps another bound point');
      }
      if (construction.floodFill().contains(point.cell) == false) {
        errors.add('${point.id} is unreachable from the entrance');
      }
    }
    return errors;
  }
}

/// Production binding from reusable authored geometry to campaign roles.
/// Points are selected by semantic anchors and spacing, never pixel positions.
final class CampaignPack {
  CampaignPack(this.manifest)
    : locations = Map.unmodifiable({
        CampaignSiteId.refuge: _bind(
          CampaignSiteId.refuge,
          LocationFamily.branching,
          const [
            ('archive', 'Field archive', 'fixture0'),
            ('workbench', 'Preparation bench', 'fixture1'),
            ('recovery-cot', 'Recovery cot', 'nearEntry'),
          ],
        ),
        CampaignSiteId.glasshouse: _bind(
          CampaignSiteId.glasshouse,
          LocationFamily.loop,
          const [
            ('mera', 'Mera', 'fixture0'),
            ('custodian-sentinel', 'Custodian rune sentinel', 'southEast'),
            ('warden', 'Ash-bark warden', 'northWest'),
            ('spring-valve', 'Spring valve', 'fixture1'),
            ('water-nursery-0', 'Nursery basin · unit A', 'west'),
            ('water-nursery-1', 'Nursery basin · unit B', 'southWest'),
            ('water-hearth-0', 'Hearth basin · unit A', 'east'),
            ('water-hearth-1', 'Hearth basin · unit B', 'southEast'),
            ('shelter-timber', 'Shelter timber · 1 fuel', 'center'),
            ('allocation-record', 'Ceramic allocation record', 'northEast'),
            ('nursery-marker', 'Nursery approach marker', 'southWest'),
            ('nursery-specimen', 'Living nursery specimen · 3 HP', 'north'),
          ],
        ),
        CampaignSiteId.serviceCourt: _bind(
          CampaignSiteId.serviceCourt,
          LocationFamily.spine,
          const [
            ('rootbound-sentinel', 'Rootbound rune sentinel', 'fixture1'),
            ('sile', 'Sile', 'fixture0'),
            ('porter', 'Ceramic porter', 'northWest'),
            ('service-gate', 'Service gate', 'center'),
            ('contrast-marker', 'Heat-body marker', 'east'),
            ('fragile-paper', 'Fragile history sheet', 'southWest'),
            ('root-patch', 'Root patch', 'southEast'),
            ('court-history', 'Ceramic court history', 'northEast'),
            ('weight', 'Western counterweight', 'forceWeight'),
            ('weight-target', 'Counterweight calibration mark', 'forceTarget'),
          ],
        ),
      });

  final CampaignManifest manifest;
  final Map<CampaignSiteId, CampaignLocation> locations;

  List<String> get diagnostics => [
    for (final location in locations.values) ...location.diagnostics,
    if (locations.length != CampaignSiteId.values.length)
      'Every campaign site must be bound',
    if (manifest.history == HistoryFamily.brokenSharing &&
        _startingAllocation == 'split')
      'Broken sharing cannot start in split allocation',
  ];

  String get startingAllocation => _startingAllocation;
  String get _startingAllocation => switch (manifest.history) {
    HistoryFamily.rescueClosure => 'rightOnly',
    HistoryFamily.brokenSharing => 'leftOnly',
    HistoryFamily.inheritedDebt => 'rightOnly',
  };

  String get historicalAllocation => switch (manifest.history) {
    HistoryFamily.rescueClosure => 'leftOnly',
    HistoryFamily.brokenSharing => 'rightOnly',
    HistoryFamily.inheritedDebt => 'leftOnly',
  };

  static CampaignLocation _bind(
    CampaignSiteId id,
    LocationFamily family,
    List<(String, String, String)> roles,
  ) {
    final layers = ConservatoryLayers.generate(family: family, seed: 41);
    final construction = ConservatoryGameLocationAdapter.fromLayers(layers);
    final occupied = <Cell>{construction.entry, construction.exit};
    final fixtures = construction.interactions;
    Cell? forceTarget;
    Cell choose(String anchor) {
      final desired = switch (anchor) {
        'fixture0' => fixtures.first.approach,
        'fixture1' => fixtures.last.approach,
        'nearEntry' => construction.entry,
        'northWest' => const Cell(3, 5),
        'north' => Cell(layers.location.columns ~/ 2, 3),
        'northEast' => Cell(layers.location.columns - 4, 5),
        'southWest' => Cell(3, layers.location.rows - 5),
        'southEast' => Cell(
          layers.location.columns - 4,
          layers.location.rows - 5,
        ),
        'east' => Cell(layers.location.columns - 4, layers.location.rows ~/ 2),
        'west' => Cell(3, layers.location.rows ~/ 2),
        _ => Cell(layers.location.columns ~/ 2, layers.location.rows ~/ 2),
      };
      final candidates =
          construction.walk.where((cell) => !occupied.contains(cell)).toList()
            ..sort((a, b) {
              final distance = a
                  .distance(desired)
                  .compareTo(b.distance(desired));
              if (distance != 0) return distance;
              final y = a.y.compareTo(b.y);
              return y != 0 ? y : a.x.compareTo(b.x);
            });
      if (anchor == 'forceWeight') {
        for (final candidate in candidates) {
          var hasBlockedTrace = false;
          Cell? openLanding;
          for (final direction in Direction.cardinals) {
            final contact = candidate.toward(opposite(direction));
            final landing = candidate.toward(direction);
            if (!construction.walk.contains(contact) ||
                occupied.contains(contact)) {
              continue;
            }
            if (!construction.walk.contains(landing) ||
                construction.collision.contains(landing)) {
              hasBlockedTrace = true;
            } else if (!occupied.contains(landing)) {
              openLanding ??= landing;
            }
          }
          if (hasBlockedTrace && openLanding != null) {
            occupied.add(candidate);
            forceTarget = openLanding;
            return candidate;
          }
        }
        throw StateError('No blocked/open Force study for $id');
      }
      if (anchor == 'forceTarget') {
        final selected = forceTarget;
        if (selected == null || occupied.contains(selected)) {
          throw StateError('No Force landing marker for $id');
        }
        occupied.add(selected);
        return selected;
      }
      if (candidates.isEmpty) throw StateError('No cell for $id/$anchor');
      final selected = candidates.first;
      occupied.add(selected);
      return selected;
    }

    final points = <String, BoundPoint>{};
    for (final (pointId, label, anchor) in roles) {
      points[pointId] = BoundPoint(
        id: pointId,
        label: label,
        cell: choose(anchor),
        kind: switch (pointId) {
          'mera' || 'sile' => 'researcher',
          'warden' || 'porter' => 'inhabitant',
          'custodian-sentinel' || 'rootbound-sentinel' => 'sentinel',
          'water-nursery-0' ||
          'water-nursery-1' ||
          'water-hearth-0' ||
          'water-hearth-1' => 'water',
          'shelter-timber' => 'timber',
          'fragile-paper' => 'paper',
          'nursery-specimen' => 'specimen',
          'weight' => 'weight',
          'weight-target' => 'marker',
          'root-patch' => 'roots',
          'service-gate' => 'gate',
          _ => 'fixture',
        },
        blocks: pointId == 'service-gate',
      );
    }
    return CampaignLocation(
      id: id,
      layers: layers,
      construction: construction,
      points: Map.unmodifiable(points),
    );
  }
}

abstract final class _Sha256 {
  static const _k = <int>[
    0x428a2f98,
    0x71374491,
    0xb5c0fbcf,
    0xe9b5dba5,
    0x3956c25b,
    0x59f111f1,
    0x923f82a4,
    0xab1c5ed5,
    0xd807aa98,
    0x12835b01,
    0x243185be,
    0x550c7dc3,
    0x72be5d74,
    0x80deb1fe,
    0x9bdc06a7,
    0xc19bf174,
    0xe49b69c1,
    0xefbe4786,
    0x0fc19dc6,
    0x240ca1cc,
    0x2de92c6f,
    0x4a7484aa,
    0x5cb0a9dc,
    0x76f988da,
    0x983e5152,
    0xa831c66d,
    0xb00327c8,
    0xbf597fc7,
    0xc6e00bf3,
    0xd5a79147,
    0x06ca6351,
    0x14292967,
    0x27b70a85,
    0x2e1b2138,
    0x4d2c6dfc,
    0x53380d13,
    0x650a7354,
    0x766a0abb,
    0x81c2c92e,
    0x92722c85,
    0xa2bfe8a1,
    0xa81a664b,
    0xc24b8b70,
    0xc76c51a3,
    0xd192e819,
    0xd6990624,
    0xf40e3585,
    0x106aa070,
    0x19a4c116,
    0x1e376c08,
    0x2748774c,
    0x34b0bcb5,
    0x391c0cb3,
    0x4ed8aa4a,
    0x5b9cca4f,
    0x682e6ff3,
    0x748f82ee,
    0x78a5636f,
    0x84c87814,
    0x8cc70208,
    0x90befffa,
    0xa4506ceb,
    0xbef9a3f7,
    0xc67178f2,
  ];

  static List<int> digest(List<int> source) {
    final bytes = [...source, 0x80];
    while (bytes.length % 64 != 56) {
      bytes.add(0);
    }
    final bitLength = source.length * 8;
    for (var shift = 56; shift >= 0; shift -= 8) {
      bytes.add((bitLength >> shift) & 0xff);
    }
    final h = <int>[
      0x6a09e667,
      0xbb67ae85,
      0x3c6ef372,
      0xa54ff53a,
      0x510e527f,
      0x9b05688c,
      0x1f83d9ab,
      0x5be0cd19,
    ];
    for (var offset = 0; offset < bytes.length; offset += 64) {
      final w = List<int>.filled(64, 0);
      for (var i = 0; i < 16; i++) {
        final j = offset + i * 4;
        w[i] =
            (bytes[j] << 24) |
            (bytes[j + 1] << 16) |
            (bytes[j + 2] << 8) |
            bytes[j + 3];
      }
      for (var i = 16; i < 64; i++) {
        final s0 =
            _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
        final s1 =
            _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
        w[i] = _u32(w[i - 16] + s0 + w[i - 7] + s1);
      }
      var a = h[0], b = h[1], c = h[2], d = h[3];
      var e = h[4], f = h[5], g = h[6], hh = h[7];
      for (var i = 0; i < 64; i++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e) & g);
        final t1 = _u32(hh + s1 + ch + _k[i] + w[i]);
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final t2 = _u32(s0 + maj);
        hh = g;
        g = f;
        f = e;
        e = _u32(d + t1);
        d = c;
        c = b;
        b = a;
        a = _u32(t1 + t2);
      }
      final working = [a, b, c, d, e, f, g, hh];
      for (var i = 0; i < 8; i++) {
        h[i] = _u32(h[i] + working[i]);
      }
    }
    return [
      for (final word in h)
        for (var shift = 24; shift >= 0; shift -= 8) (word >> shift) & 0xff,
    ];
  }

  static int _u32(int value) => value & 0xffffffff;
  static int _rotr(int value, int count) =>
      _u32((value >>> count) | (value << (32 - count)));
}
