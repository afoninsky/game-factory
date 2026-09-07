import 'package:flutter/material.dart';

import '../location_framework/conservatory_renderer.dart';
import 'campaign_content.dart';
import 'campaign_model.dart';

final class CampaignPainter extends ConservatoryPainter {
  CampaignPainter({
    required super.layers,
    required super.kit,
    required CampaignState state,
    required this.pack,
    super.route,
    super.selectedFixture,
  }) : _state = state,
       super(view: ConservatoryView.finalView, player: state.player);

  final CampaignState _state;
  final CampaignPack pack;

  @override
  void paint(Canvas canvas, Size size) {
    super.paint(canvas, size);
    final location = pack.locations[_state.site]!;
    canvas.save();
    canvas.scale(
      size.width /
          (location.layers.location.columns * ConservatoryPainter.unit),
      size.height / (location.layers.location.rows * ConservatoryPainter.unit),
    );
    final visible = CampaignRules.visibleCells(_state, pack);
    for (final point in location.points.values) {
      if (point.id == 'fragile-paper' && _state.fragilePaperStatus != 'loose' ||
          point.id == 'nursery-specimen' && _state.nurseryHp == 0) {
        continue;
      }
      final pointCell = CampaignRules.pointCell(_state, point);
      if (!(_state.seenCells[_state.site.name]?.contains(pointCell) ?? false)) {
        continue;
      }
      final center = this.center(pointCell);
      final color = switch (point.kind) {
        'water' =>
          _state.frozenWater.contains(point.id)
              ? const Color(0xffc5eced)
              : const Color(0xff65c4c2),
        'paper' => const Color(0xffffe6a8),
        'timber' =>
          _state.timberBurning
              ? const Color(0xffff7c3c)
              : _state.timberSpent
              ? const Color(0xff5f6258)
              : const Color(0xff9d7049),
        'gate' =>
          _state.gateOpen ? const Color(0xff92b483) : const Color(0xffd19b62),
        'roots' => const Color(0xff9abb70),
        'specimen' =>
          _state.nurseryShield > 0
              ? const Color(0xffa9e2c3)
              : const Color(0xff7eb271),
        'weight' => const Color(0xffa7aaa8),
        'marker' => const Color(0xffd4b966),
        _ => const Color(0xffead496),
      };
      if ({'researcher', 'inhabitant', 'sentinel'}.contains(point.kind)) {
        continue;
      }
      canvas.drawRect(
        Rect.fromCenter(center: center, width: 12, height: 12),
        Paint()..color = color,
      );
      canvas.drawRect(
        Rect.fromCenter(center: center, width: 16, height: 16),
        Paint()
          ..color = const Color(0xff182b25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
    for (final actor in _state.actors.values.where(
      (actor) => actor.alive && actor.site == _state.site,
    )) {
      final currentlyVisible = visible.contains(actor.cell);
      final remembered = _state.lastSeenActors[actor.id];
      if (!currentlyVisible && remembered == null) continue;
      final cell = currentlyVisible ? actor.cell : remembered!;
      final center = this.center(cell);
      final color = switch (actor.kind) {
        'sentinel' => const Color(0xffd56b55),
        'warden' => const Color(0xffb49465),
        'porter' => const Color(0xffa9b4a5),
        _ => const Color(0xff6fc0a5),
      };
      canvas.drawCircle(
        center,
        8,
        Paint()..color = color.withAlpha(currentlyVisible ? 255 : 105),
      );
      canvas.drawCircle(
        center,
        11,
        Paint()
          ..color = currentlyVisible
              ? const Color(0xffffedc2)
              : const Color(0x88ffedc2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      final intent = _state.intentions[actor.id];
      if (currentlyVisible && intent != null) {
        final target = this.center(intent.target);
        canvas.drawLine(
          center,
          target,
          Paint()
            ..color = const Color(0xfff2b562)
            ..strokeWidth = 3
            ..style = PaintingStyle.stroke,
        );
        canvas.drawCircle(target, 5, Paint()..color = const Color(0xfff2b562));
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CampaignPainter oldDelegate) =>
      super.shouldRepaint(oldDelegate) ||
      oldDelegate._state.encode() != _state.encode() ||
      oldDelegate.pack.manifest.id != pack.manifest.id;
}
