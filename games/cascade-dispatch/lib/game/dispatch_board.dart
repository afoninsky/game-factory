import 'dart:math' as math;
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart';

import '../ui/dispatch_theme.dart';
import 'dispatch_rules.dart';
import 'dispatch_session.dart';
import 'dispatch_scene_layout.dart';
import 'dispatch_transfer.dart';

class DispatchBoardGame extends FlameGame {
  DispatchBoardGame(this.session);
  final DispatchSession session;
  bool reducedMotion = false;
  bool largeText = false;
  Destination? get arrivalDestination => _yard?._arrived;
  int get displayedDelivered =>
      _yard?.displayedDelivered ?? session.state.delivered;
  Destination? get displayedNextDestination {
    final delivered = displayedDelivered;
    return delivered < session.puzzle.orders.length
        ? session.puzzle.orders[delivered]
        : null;
  }

  int get activeJourneyCount => _yard?._transfers.length ?? 0;
  bool get celebrating => _yard?.celebrating ?? false;
  final presentation = ValueNotifier<int>(0);
  bool travelling = false;

  void cancelTravel() {
    _yard?.cancelTravel();
  }

  _Yard? _yard;
  int? pressedParcel;
  int? guideParcel;
  @override
  Color backgroundColor() => const Color(0x00000000);
  @override
  Future<void> onLoad() async {
    _yard = _Yard(this);
    await add(_yard!);
  }
}

class _Yard extends Component {
  _Yard(this.board);
  final DispatchBoardGame board;
  final List<_ActiveTransfer> _transfers = [];
  DispatchState _previous = const DispatchState();
  Destination? _arrived;
  double _arrivalAge = 1;
  double _takeoffAge = 2;
  bool _clearCelebrationStarted = false;
  int _displayedDelivered = 0;
  int get displayedDelivered => _displayedDelivered;
  bool get celebrating =>
      board.session.status == DispatchStatus.cleared &&
      !board.reducedMotion &&
      _takeoffAge < 1.15;

  void cancelTravel() {
    _transfers.clear();
    _arrived = null;
    _previous = board.session.state;
    _displayedDelivered = board.session.state.delivered;
    _takeoffAge = 2;
    _clearCelebrationStarted = false;
    _syncTravelState();
  }

  void _syncTravelState() {
    board.travelling = _transfers.isNotEmpty;
    board.presentation.value++;
  }

  final Map<String, TextPainter> _labels = {};
  double _time = 0, _eventAge = 2, _entryAge = 2;
  int _seenRevision = -1;
  String _event = '';
  int? _eventParcel;

  @override
  void onMount() {
    super.onMount();
    _previous = board.session.state;
    _displayedDelivered = board.session.state.delivered;
    board.session.addListener(_changed);
    _entryAge = 0;
  }

  @override
  void onRemove() {
    board.session.removeListener(_changed);
    super.onRemove();
  }

  void _changed() {
    final s = board.session;
    if (_seenRevision == s.revision) return;
    _seenRevision = s.revision;
    if (s.lastEvent == 'setting') return;
    _event = s.lastEvent;
    _eventParcel = s.lastParcel;
    _eventAge = 0;
    if (s.status != DispatchStatus.cleared) {
      _takeoffAge = 2;
      _clearCelebrationStarted = false;
    }
    if (_event == 'start' || _event == 'undo') {
      cancelTravel();
      if (_event == 'start') _entryAge = 0;
    } else if (s.lastParcel != null &&
        ['hold', 'deliver', 'cascade', 'clear', 'jam'].contains(_event)) {
      if (board.reducedMotion) {
        _displayedDelivered = s.state.delivered;
        if (s.state.delivered > _previous.delivered) {
          _arrived = s.puzzle.orders[s.state.delivered - 1];
          _arrivalAge = 0;
        }
        if (s.status == DispatchStatus.cleared) {
          _clearCelebrationStarted = true;
          _takeoffAge = 2;
        }
      } else {
        _transfers.add(
          _ActiveTransfer(
            DispatchTransfer(s.puzzle, _previous, s.state, s.lastParcel!),
          ),
        );
      }
      _syncTravelState();
    }
    _previous = s.state;
  }

  @override
  void update(double dt) {
    _time += math.min(dt, .05);
    _arrivalAge += dt;
    final wasCelebrating = celebrating;
    _takeoffAge += dt;
    if (_arrivalAge > .6) _arrived = null;
    _eventAge += dt;
    _entryAge += dt;
    if (_transfers.isNotEmpty) {
      var changed = false;
      for (final active in List<_ActiveTransfer>.of(_transfers)) {
        active.age += dt;
        final boarded = active.transfer.boarded(active.age);
        while (active.boarded < boarded) {
          final id = active.transfer.deliveries[active.boarded++];
          _displayedDelivered = math.min(
            board.session.state.delivered,
            _displayedDelivered + 1,
          );
          _arrived = board.session.puzzle.parcels[id].destination;
          _arrivalAge = 0;
          final session = board.session;
          if (session.active) {
            unawaited(
              session.platform
                  .feedback('deliver', sound: session.sound, haptics: false)
                  .catchError((Object _) {}),
            );
          }
          changed = true;
        }
        if (active.age >= active.transfer.duration) {
          _transfers.remove(active);
          changed = true;
        }
      }
      if (changed) _syncTravelState();
    }
    if (_transfers.isEmpty &&
        board.session.status == DispatchStatus.cleared &&
        !_clearCelebrationStarted) {
      _clearCelebrationStarted = true;
      _takeoffAge = board.reducedMotion ? 2 : 0;
      board.presentation.value++;
    } else if (wasCelebrating && !celebrating) {
      board.presentation.value++;
    }
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    final s = board.session;
    final layout = DispatchSceneLayout(
      Size(board.size.x, board.size.y),
      largeText: board.largeText,
    );
    _airport(canvas, layout);
    canvas.save();
    canvas.translate(layout.yard.left, layout.yard.top);
    final width = layout.yard.width;
    final height = layout.yard.height;
    final cell = (width - 8) / s.puzzle.size;
    final rowHeight = (height - 8) / s.puzzle.size;
    final paint = Paint();
    final outer = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, width, height),
      const Radius.circular(24),
    );
    canvas.drawRRect(
      outer.shift(const Offset(0, 7)),
      paint..color = const Color(0x66203749),
    );
    paint.shader = ui.Gradient.linear(
      Offset.zero,
      Offset(width, height),
      const [Color(0xffe4ebe8), Color(0xffa9bab7)],
    );
    canvas.drawRRect(outer, paint);
    paint.shader = null;
    canvas.drawRRect(
      outer.deflate(2),
      paint
        ..color = DispatchTheme.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    paint.style = PaintingStyle.fill;
    for (var r = 0; r < s.puzzle.size; r++) {
      for (var c = 0; c < s.puzzle.size; c++) {
        final slot = Rect.fromLTWH(
          4 + c * cell + 3,
          4 + r * rowHeight + 3,
          cell - 6,
          rowHeight - 6,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            slot.deflate(1).shift(const Offset(0, 2)),
            const Radius.circular(11),
          ),
          paint
            ..color = const Color(0x46203749)
            ..style = PaintingStyle.fill,
        );
        paint.shader = ui.Gradient.linear(
          slot.topLeft,
          slot.bottomRight,
          const [Color(0xffedf1ec), Color(0xffc6d2ce)],
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(slot.deflate(1), const Radius.circular(11)),
          paint..style = PaintingStyle.fill,
        );
        paint.shader = null;
        canvas.drawRRect(
          RRect.fromRectAndRadius(slot.deflate(1), const Radius.circular(11)),
          paint
            ..color = const Color(0x3d243747)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        canvas.drawLine(
          Offset(slot.left + 8, slot.top + 6),
          Offset(slot.right - 8, slot.top + 6),
          paint
            ..color = const Color(0x8cffffff)
            ..strokeWidth = 1.5
            ..strokeCap = StrokeCap.round,
        );
        paint.style = PaintingStyle.fill;
      }
    }
    for (final corner in [
      const Offset(12, 12),
      Offset(width - 12, 12),
      Offset(12, height - 12),
      Offset(width - 12, height - 12),
    ]) {
      canvas.drawCircle(corner, 3.2, paint..color = const Color(0xff758985));
      canvas.drawCircle(corner, 1.2, paint..color = const Color(0xffeef4ef));
    }
    final pressed = board.pressedParcel;
    if (pressed != null && pressed < s.puzzle.parcels.length) {
      final p = s.puzzle.parcels[pressed];
      final center = Offset(
        4 + (p.column + .5) * cell,
        4 + (p.row + .5) * rowHeight,
      );
      final end = switch (p.direction) {
        Direction.up => Offset(center.dx, 3),
        Direction.down => Offset(center.dx, height - 3),
        Direction.left => Offset(3, center.dy),
        Direction.right => Offset(width - 3, center.dy),
      };
      final clear = s.puzzle.canRemove(p.id, s.state.removed);
      canvas.drawLine(
        center,
        end,
        paint
          ..color = (clear ? DispatchTheme.ink : DispatchTheme.accent)
              .withValues(alpha: .25)
          ..strokeWidth = cell * .2
          ..strokeCap = StrokeCap.round,
      );
    }
    for (final p in s.puzzle.parcels) {
      if (s.state.removed & (1 << p.id) != 0) continue;
      final compact = s.puzzle.size >= 5;
      final horizontalInset = compact ? 2.5 : 4.0;
      final caseHeight = math.min(
        rowHeight - (compact ? 6 : 10),
        (cell - horizontalInset * 2) * (compact ? 1.34 : 1.25),
      );
      var rect = Rect.fromLTWH(
        4 + p.column * cell + horizontalInset,
        4 + p.row * rowHeight + (rowHeight - caseHeight) / 2,
        cell - horizontalInset * 2,
        caseHeight,
      );
      final clear = s.puzzle.canRemove(p.id, s.state.removed);
      final isPressed = pressed == p.id;
      if (!board.reducedMotion && _entryAge < .45) {
        final t = ((_entryAge - (p.row + p.column) * .022) / .28).clamp(
          0.0,
          1.0,
        );
        final back = t - 1;
        final spring =
            1 + 2.70158 * math.pow(back, 3) + 1.70158 * math.pow(back, 2);
        rect = rect.shift(Offset(0, (1 - spring) * 10));
      }
      if (!board.reducedMotion &&
          _event == 'blocked' &&
          _eventParcel == p.id &&
          _eventAge < .28) {
        rect = rect.shift(
          Offset(math.sin(_eventAge * 75) * 3 * (1 - _eventAge / .28), 0),
        );
      }
      if (board.guideParcel == p.id) {
        final pulse = board.reducedMotion ? 0.0 : math.sin(_time * 4) * 1.5;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            rect.inflate(3 + pulse),
            const Radius.circular(15),
          ),
          paint
            ..color = DispatchTheme.gold
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        );
        paint.style = PaintingStyle.fill;
      }
      _parcel(
        canvas,
        p,
        isPressed ? rect.shift(const Offset(0, 3)).deflate(1) : rect,
        clear: clear,
        pressed: isPressed,
        focused: p.destination == board.displayedNextDestination,
        compact: compact,
      );
    }
    canvas.restore();
    _baggage(canvas, layout);
  }

  void _belt(Canvas canvas, List<Offset> points, {double width = 14}) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final previous = points[i - 1], corner = points[i], next = points[i + 1];
      final radius = math.min(
        11.0,
        math.min((corner - previous).distance, (next - corner).distance) / 2,
      );
      if (radius == 0) continue;
      path.lineTo(
        corner.dx +
            (previous - corner).dx / (previous - corner).distance * radius,
        corner.dy +
            (previous - corner).dy / (previous - corner).distance * radius,
      );
      final exit = corner + (next - corner) / (next - corner).distance * radius;
      path.quadraticBezierTo(corner.dx, corner.dy, exit.dx, exit.dy);
    }
    path.lineTo(points.last.dx, points.last.dy);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      path.shift(const Offset(0, 6)),
      paint
        ..color = const Color(0x66203749)
        ..strokeWidth = width + 18,
    );
    canvas.drawPath(
      path,
      paint
        ..color = DispatchTheme.gold
        ..strokeWidth = width + 13,
    );
    canvas.drawPath(
      path,
      paint
        ..color = DispatchTheme.ink
        ..strokeWidth = width + 8,
    );
    canvas.drawPath(
      path,
      paint
        ..color = const Color(0xff3f5d70)
        ..strokeWidth = width + 1,
    );
    final metric = path.computeMetrics().first;
    final shift = board.travelling && !board.reducedMotion
        ? (_time * 34) % 11
        : 0.0;
    for (double d = shift; d < metric.length; d += 11) {
      final marker = metric.getTangentForOffset(d)!;
      final vector = marker.vector;
      final length = vector.distance;
      final normal = length == 0
          ? Offset.zero
          : Offset(-vector.dy / length, vector.dx / length);
      canvas.drawLine(
        marker.position - normal * 5.5,
        marker.position + normal * 5.5,
        paint
          ..color = const Color(0x6ffff8e9)
          ..strokeWidth = 1.4,
      );
    }
    paint.style = PaintingStyle.fill;
    for (double d = 3; d < metric.length; d += 22) {
      final marker = metric.getTangentForOffset(d)!;
      canvas.drawCircle(
        marker.position,
        1.8,
        paint..color = const Color(0xffffe38a),
      );
    }
  }

  void _airport(Canvas canvas, DispatchSceneLayout l) {
    final paint = Paint();
    paint.shader = ui.Gradient.linear(
      Offset.zero,
      Offset(0, l.size.height),
      const [Color(0xffcfd0cd), Color(0xffffe6b7)],
      const [0, .88],
    );
    canvas.drawRect(Offset.zero & l.size, paint);
    paint.shader = null;

    // Large concrete slabs and service roads establish a miniature airport
    // before UI and gameplay are layered over it.
    for (double x = -20; x < l.size.width + 20; x += 72) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + 34, l.yard.top - 18),
        paint
          ..color = const Color(0x28909a9c)
          ..strokeWidth = 1,
      );
    }
    for (double y = 22; y < l.size.height; y += 64) {
      canvas.drawLine(
        Offset(0, y),
        Offset(l.size.width, y),
        paint
          ..color = const Color(0x1f52636b)
          ..strokeWidth = 1,
      );
    }
    final serviceRoad = Path()
      ..moveTo(-18, 34)
      ..lineTo(l.size.width * .31, 1)
      ..lineTo(l.size.width * .72, 1)
      ..lineTo(l.size.width + 18, 42)
      ..lineTo(l.size.width + 18, 64)
      ..lineTo(l.size.width * .71, 27)
      ..lineTo(l.size.width * .33, 27)
      ..lineTo(-18, 58)
      ..close();
    canvas.drawPath(serviceRoad, paint..color = const Color(0x956f747b));
    canvas.drawPath(
      serviceRoad,
      paint
        ..color = const Color(0xa8ffd04b)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    paint.style = PaintingStyle.fill;

    _drawHeroPlane(canvas, l);
    _drawServiceCart(canvas, Offset(l.size.width * .72, 45));
    _drawTower(canvas, Offset(15, l.yard.top - 68));
    _drawShrub(canvas, Offset(7, l.yard.top - 18), 21);
    _drawShrub(canvas, Offset(l.size.width - 5, l.yard.top - 10), 24);
    _drawShrub(canvas, Offset(6, l.yard.bottom + 42), 18);
    _drawShrub(canvas, Offset(l.size.width - 4, l.yard.bottom + 56), 22);
    _drawCone(canvas, Offset(l.size.width * .29, l.yard.top - 87));
    _drawCone(canvas, Offset(l.size.width * .67, l.yard.top - 80));
    _drawCone(canvas, Offset(l.size.width - 22, l.yard.top - 60));

    final next = board.displayedNextDestination;
    for (final destination in Destination.values) {
      _drawGate(
        canvas,
        l,
        destination,
        focused: next == destination,
        arrived: _arrived == destination,
      );
    }

    final b = l.belt;
    _belt(canvas, [
      b.topLeft,
      b.topRight,
      b.bottomRight,
      b.bottomLeft,
      b.topLeft,
    ]);
    _drawBeltArrow(canvas, Offset(l.size.width / 2, b.top), 0);
    _drawBeltArrow(canvas, Offset(b.right, l.yard.center.dy), math.pi / 2);
    _drawBeltArrow(canvas, Offset(b.left, l.yard.center.dy), -math.pi / 2);

    final holdingBay = Rect.fromCenter(
      center: Offset(l.size.width / 2, l.belt.bottom),
      width: math.min(190.0, l.size.width * .52),
      height: 52,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        holdingBay.shift(const Offset(0, 7)),
        const Radius.circular(15),
      ),
      paint..color = const Color(0x70203749),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(holdingBay, const Radius.circular(14)),
      paint..color = DispatchTheme.gold,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(holdingBay.deflate(4), const Radius.circular(11)),
      paint..color = DispatchTheme.ink,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(holdingBay.deflate(7), const Radius.circular(8)),
      paint..color = const Color(0xff385b6e),
    );
    for (var i = 1; i < 3; i++) {
      final x = holdingBay.left + holdingBay.width * i / 3;
      canvas.drawLine(
        Offset(x, holdingBay.top + 5),
        Offset(x, holdingBay.bottom - 5),
        paint
          ..color = DispatchTheme.gold
          ..strokeWidth = 3,
      );
    }
    for (var i = 0; i < 3; i++) {
      final pocket = l.pocket(i);
      final rect = Rect.fromCenter(center: pocket, width: 49, height: 39);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(9)),
        paint
          ..color = board.session.status == DispatchStatus.jammed
              ? DispatchTheme.accent
              : const Color(0xff45697c)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(9)),
        paint
          ..color = DispatchTheme.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
      paint.style = PaintingStyle.fill;
      _text(canvas, '${i + 1}', pocket, 11);
    }

    // Foreground props carry the diorama to the bottom edge without covering
    // the recovery controls drawn by Flutter.
    _drawServiceCart(canvas, Offset(94, l.size.height - 17), scale: 1.15);
    _drawPlaneCrop(canvas, Offset(l.size.width - 55, l.size.height + 8));

    if (!board.reducedMotion &&
        board.session.lastDeliveryCount > 1 &&
        _eventAge < .9) {
      final strength = (1 - _eventAge / .9).clamp(0.0, 1.0);
      for (var i = 0; i < 18; i++) {
        final angle = i * math.pi * 2 / 18 + .35;
        final distance = 28 + (1 - strength) * (30 + i % 3 * 8);
        final center = Offset(
          l.size.width / 2 + math.cos(angle) * distance,
          l.belt.top + math.sin(angle) * distance * .55,
        );
        canvas.drawCircle(
          center,
          1.8 + (i % 2) * 1.2,
          paint
            ..color = (i.isEven ? DispatchTheme.gold : DispatchTheme.paper)
                .withValues(alpha: strength),
        );
      }
    }
  }

  void _drawHeroPlane(Canvas canvas, DispatchSceneLayout layout) {
    final activeTakeoff =
        board.session.status == DispatchStatus.cleared && _takeoffAge < 1.15;
    final raw = activeTakeoff ? (_takeoffAge / .95).clamp(0.0, 1.0) : 0.0;
    final departure = 1 - math.pow(1 - raw, 3).toDouble();
    final center = layout.heroPlaneBounds.center - Offset(0, departure * 112);
    final paint = Paint();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1 + departure * .16);
    final plane = Path()
      ..moveTo(0, -39)
      ..quadraticBezierTo(9, -34, 10, -13)
      ..lineTo(50, 5)
      ..lineTo(50, 13)
      ..lineTo(10, 7)
      ..lineTo(8, 24)
      ..lineTo(23, 34)
      ..lineTo(23, 39)
      ..lineTo(0, 32)
      ..lineTo(-23, 39)
      ..lineTo(-23, 34)
      ..lineTo(-8, 24)
      ..lineTo(-10, 7)
      ..lineTo(-50, 13)
      ..lineTo(-50, 5)
      ..lineTo(-10, -13)
      ..quadraticBezierTo(-9, -34, 0, -39)
      ..close();
    canvas.drawPath(
      plane.shift(const Offset(3, 5)),
      paint..color = const Color(0x68203749),
    );
    paint.shader = ui.Gradient.linear(
      const Offset(-35, -25),
      const Offset(35, 30),
      const [Color(0xffffffff), Color(0xffdce5e8)],
    );
    canvas.drawPath(plane, paint);
    paint.shader = null;
    canvas.drawPath(
      plane,
      paint
        ..color = DispatchTheme.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(
      const Offset(0, -32),
      4.5,
      paint..color = const Color(0xffff6c3e),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-7, -25, 14, 19),
        const Radius.circular(7),
      ),
      paint..color = const Color(0xff23779c),
    );
    for (final x in [-5.0, 5.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, -3), width: 4, height: 8),
          const Radius.circular(2),
        ),
        paint..color = const Color(0xff23779c),
      );
    }
    canvas.restore();
  }

  void _drawGate(
    Canvas canvas,
    DispatchSceneLayout layout,
    Destination destination, {
    required bool focused,
    required bool arrived,
  }) {
    final bounds = layout.gateBounds(destination.index);
    final paint = Paint();
    final pulse = board.reducedMotion ? .5 : (math.sin(_time * 4) + 1) / 2;
    if (focused && board.session.status == DispatchStatus.playing) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          bounds.inflate(4 + pulse * 2),
          const Radius.circular(27),
        ),
        paint..color = DispatchTheme.gold.withValues(alpha: .28 - pulse * .07),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        bounds.shift(const Offset(2, 6)),
        const Radius.circular(24),
      ),
      paint..color = const Color(0x5c203749),
    );
    final shell = RRect.fromRectAndCorners(
      bounds,
      topLeft: const Radius.circular(28),
      topRight: const Radius.circular(28),
      bottomLeft: const Radius.circular(8),
      bottomRight: const Radius.circular(8),
    );
    paint.shader = ui.Gradient.linear(bounds.topLeft, bounds.bottomRight, [
      Color.lerp(
        DispatchTheme.parcel(destination),
        const Color(0xffffffff),
        .32,
      )!,
      Color.lerp(DispatchTheme.parcel(destination), DispatchTheme.ink, .15)!,
    ]);
    canvas.drawRRect(shell, paint);
    paint.shader = null;
    canvas.drawRRect(
      shell,
      paint
        ..color = focused ? DispatchTheme.gold : DispatchTheme.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = focused ? 4 : 2.5,
    );
    paint.style = PaintingStyle.fill;
    final door = Rect.fromLTWH(
      bounds.left + bounds.width * .25,
      bounds.top + bounds.height * .48,
      bounds.width * .5,
      bounds.height * .52,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        door,
        topLeft: const Radius.circular(13),
        topRight: const Radius.circular(13),
      ),
      paint..color = DispatchTheme.ink,
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(
        Offset(door.left + 5, door.top + 9 + i * 8),
        Offset(door.right - 5, door.top + 9 + i * 8),
        paint
          ..color = const Color(0x727ca0ad)
          ..strokeWidth = 2,
      );
    }
    final sign = Rect.fromCenter(
      center: Offset(bounds.center.dx, bounds.top + 28),
      width: bounds.width * .48,
      height: 35,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        sign.shift(const Offset(2, 3)),
        const Radius.circular(8),
      ),
      paint..color = const Color(0x5c203749),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(sign, const Radius.circular(8)),
      paint..color = DispatchTheme.parcel(destination),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(sign, const Radius.circular(8)),
      paint
        ..color = DispatchTheme.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    paint.style = PaintingStyle.fill;
    _text(canvas, destination.label, sign.center, 23);
    canvas.drawCircle(
      Offset(bounds.center.dx, bounds.top - 3),
      6,
      paint..color = focused ? DispatchTheme.gold : DispatchTheme.paper,
    );
    canvas.drawCircle(
      Offset(bounds.center.dx, bounds.top - 3),
      8,
      paint
        ..color = DispatchTheme.parcel(destination).withValues(alpha: .75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    paint.style = PaintingStyle.fill;
    if (arrived) {
      canvas.drawCircle(
        layout.gate(destination.index),
        24,
        paint
          ..color = DispatchTheme.gold.withValues(alpha: .78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5,
      );
      paint.style = PaintingStyle.fill;
      _text(
        canvas,
        '+1',
        layout.gate(destination.index) + const Offset(25, -8),
        16,
      );
    }
  }

  void _drawCone(Canvas canvas, Offset center) {
    final paint = Paint();
    final cone = Path()
      ..moveTo(center.dx, center.dy - 8)
      ..lineTo(center.dx + 6, center.dy + 7)
      ..lineTo(center.dx - 6, center.dy + 7)
      ..close();
    canvas.drawOval(
      Rect.fromCenter(
        center: center + const Offset(0, 7),
        width: 17,
        height: 5,
      ),
      paint..color = const Color(0x50203749),
    );
    canvas.drawPath(cone, paint..color = const Color(0xffff6c3e));
    canvas.drawLine(
      center + const Offset(-4, 2),
      center + const Offset(4, 2),
      paint
        ..color = DispatchTheme.paper
        ..strokeWidth = 2.5,
    );
  }

  void _drawShrub(Canvas canvas, Offset center, double radius) {
    final paint = Paint();
    for (var i = 0; i < 7; i++) {
      final angle = i * math.pi * 2 / 7;
      final offset = Offset(math.cos(angle), math.sin(angle)) * radius * .46;
      canvas.drawCircle(
        center + offset,
        radius * .55,
        paint
          ..color = i.isEven
              ? const Color(0xff6da94c)
              : const Color(0xff4f8b3e),
      );
    }
    canvas.drawCircle(
      center,
      radius * .55,
      paint..color = const Color(0xff79b957),
    );
  }

  void _drawTower(Canvas canvas, Offset center) {
    final paint = Paint();
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center + const Offset(0, 23),
          width: 25,
          height: 52,
        ),
        const Radius.circular(6),
      ),
      paint..color = const Color(0xfff7efe0),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 40, height: 22),
        const Radius.circular(9),
      ),
      paint..color = const Color(0xff3b88a6),
    );
    for (final x in [-10.0, 0.0, 10.0]) {
      canvas.drawRect(
        Rect.fromCenter(center: center + Offset(x, 0), width: 6, height: 9),
        paint..color = const Color(0xffbde9ec),
      );
    }
    canvas.drawCircle(
      center - const Offset(0, 16),
      3.5,
      paint..color = DispatchTheme.accent,
    );
  }

  void _drawServiceCart(Canvas canvas, Offset center, {double scale = 1}) {
    final paint = Paint();
    final body = Rect.fromCenter(
      center: center,
      width: 34 * scale,
      height: 15 * scale,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        body.shift(Offset(1, 3 * scale)),
        Radius.circular(4 * scale),
      ),
      paint..color = const Color(0x54203749),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(4 * scale)),
      paint..color = DispatchTheme.gold,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        body.left + 4 * scale,
        body.top - 8 * scale,
        12 * scale,
        10 * scale,
      ),
      paint..color = const Color(0xff45c8c7),
    );
    for (final x in [body.left + 7 * scale, body.right - 7 * scale]) {
      canvas.drawCircle(
        Offset(x, body.bottom + 2 * scale),
        3.5 * scale,
        paint..color = DispatchTheme.ink,
      );
      canvas.drawCircle(
        Offset(x, body.bottom + 2 * scale),
        1.5 * scale,
        paint..color = DispatchTheme.paper,
      );
    }
  }

  void _drawPlaneCrop(Canvas canvas, Offset center) {
    final paint = Paint();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-.32);
    final wing = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-54, -13, 108, 27),
      const Radius.circular(13),
    );
    canvas.drawRRect(
      wing.shift(const Offset(3, 5)),
      paint..color = const Color(0x55203749),
    );
    canvas.drawRRect(wing, paint..color = DispatchTheme.paper);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-14, -56, 28, 86),
        const Radius.circular(14),
      ),
      paint..color = const Color(0xfff8fbf8),
    );
    canvas.drawCircle(
      const Offset(0, -44),
      7,
      paint..color = const Color(0xffff6c3e),
    );
    canvas.restore();
  }

  void _drawBeltArrow(Canvas canvas, Offset center, double rotation) {
    final paint = Paint()..color = DispatchTheme.paper;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    final arrow = Path()
      ..moveTo(-7, -3)
      ..lineTo(2, -3)
      ..lineTo(2, -7)
      ..lineTo(9, 0)
      ..lineTo(2, 7)
      ..lineTo(2, 3)
      ..lineTo(-7, 3)
      ..close();
    canvas.drawPath(arrow, paint);
    canvas.restore();
  }

  Offset _along(List<Offset> points, double progress) {
    final lengths = <double>[];
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      final length = (points[i] - points[i - 1]).distance;
      lengths.add(length);
      total += length;
    }
    var distance = total * progress.clamp(0.0, 1.0);
    for (var i = 0; i < lengths.length; i++) {
      if (distance <= lengths[i]) {
        return Offset.lerp(
          points[i],
          points[i + 1],
          lengths[i] == 0 ? 1 : distance / lengths[i],
        )!;
      }
      distance -= lengths[i];
    }
    return points.last;
  }

  void _baggage(Canvas canvas, DispatchSceneLayout l) {
    final s = board.session;
    final rendered = <int>{};
    void bag(int id, Offset center, {double side = 45}) {
      if (!rendered.add(id)) return;
      _parcel(
        canvas,
        s.puzzle.parcels[id],
        Rect.fromCenter(center: center, width: side, height: side),
        clear: true,
      );
    }

    final collecting = {
      for (final active in _transfers)
        if (active.age < DispatchTransfer.collectionSeconds)
          active.transfer.parcel,
    };
    for (var i = 0; i < s.state.tray.length; i++) {
      final id = s.state.tray[i];
      if (!collecting.contains(id)) bag(id, l.pocket(i));
    }

    for (final active in _transfers) {
      final t = active.transfer;
      final age = active.age;
      if (age < DispatchTransfer.collectionSeconds) {
        final p = s.puzzle.parcels[t.parcel];
        final cell = (l.yard.width - 8) / s.puzzle.size;
        final rowHeight = (l.yard.height - 8) / s.puzzle.size;
        final start =
            l.yard.topLeft +
            Offset(4 + (p.column + .5) * cell, 4 + (p.row + .5) * rowHeight);
        final direct = t.deliveries.contains(t.parcel);
        final target = direct
            ? l.dispatchEntry
            : l.pocket(t.after.tray.indexOf(t.parcel));
        final progress = age / DispatchTransfer.collectionSeconds;
        bag(
          t.parcel,
          _along(
            _collectionPath(l, p, start, target, direct: direct),
            progress,
          ),
          side: 45 + (cell - 45) * (1 - progress).clamp(0.0, 1.0),
        );
      }

      for (var index = 0; index < t.deliveries.length; index++) {
        final id = t.deliveries[index];
        final starts =
            DispatchTransfer.collectionSeconds +
            DispatchTransfer.boardingSeconds * index;
        final ends = starts + DispatchTransfer.boardingSeconds;
        final isDirect = id == t.parcel;
        if (age < starts) {
          if (isDirect && age >= DispatchTransfer.collectionSeconds) {
            bag(id, l.dispatchEntry, side: 36);
          } else if (!isDirect) {
            bag(id, l.pocket(t.before.tray.indexOf(id)), side: 36);
          }
          continue;
        }
        if (age >= ends) continue;
        final destination = s.puzzle.parcels[id].destination.index;
        final route = isDirect
            ? l.directLoading(destination)
            : l.holdingLoading(t.before.tray.indexOf(id), destination);
        bag(
          id,
          _along(route, (age - starts) / DispatchTransfer.boardingSeconds),
          side: 36,
        );
      }

      if (active.boarded > 0) {
        final id = t.deliveries[active.boarded - 1];
        final gate = l.gate(s.puzzle.parcels[id].destination.index);
        canvas.drawCircle(
          gate,
          18,
          Paint()..color = DispatchTheme.gold.withValues(alpha: .35),
        );
      }
    }
  }

  List<Offset> _collectionPath(
    DispatchSceneLayout l,
    Parcel parcel,
    Offset start,
    Offset target, {
    required bool direct,
  }) {
    final b = l.belt;
    final exit = switch (parcel.direction) {
      Direction.up => Offset(start.dx, b.top),
      Direction.down => Offset(start.dx, b.bottom),
      Direction.left => Offset(b.left, start.dy),
      Direction.right => Offset(b.right, start.dy),
    };
    if (direct) {
      return [
        start,
        exit,
        if (parcel.direction == Direction.left) b.topLeft,
        if (parcel.direction == Direction.down) b.bottomRight,
        b.topRight,
        target,
      ];
    }
    return [
      start,
      exit,
      if (parcel.direction == Direction.up) ...[b.topRight, b.bottomRight],
      if (parcel.direction == Direction.left) b.bottomLeft,
      if (parcel.direction == Direction.right) b.bottomRight,
      Offset(target.dx, b.bottom),
      target,
    ];
  }

  void _parcel(
    Canvas canvas,
    Parcel p,
    Rect rect, {
    required bool clear,
    bool pressed = false,
    bool focused = false,
    bool compact = false,
  }) {
    final color = DispatchTheme.parcel(p.destination), paint = Paint();
    final body = Rect.fromLTWH(
      rect.left + rect.width * (compact ? .035 : .07),
      rect.top + rect.height * (compact ? .11 : .13),
      rect.width * (compact ? .93 : .86),
      rect.height * (compact ? .76 : .72),
    );
    final radius = Radius.circular(rect.width * .17);
    final front = RRect.fromRectAndRadius(body, radius);
    final handleWidth = rect.width * .3;
    final handle = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        rect.center.dx - handleWidth / 2,
        rect.top + rect.height * .025,
        handleWidth,
        rect.height * .19,
      ),
      Radius.circular(rect.width * .07),
    );
    canvas.drawRRect(
      front.shift(Offset(0, pressed ? 2 : 6)),
      paint..color = const Color(0x55201817),
    );
    if (focused) {
      final pulse = board.reducedMotion ? .5 : (math.sin(_time * 4) + 1) / 2;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          body.inflate(2.5 + pulse * 1.5),
          Radius.circular(rect.width * .21),
        ),
        paint
          ..color = DispatchTheme.gold.withValues(alpha: .78 - pulse * .16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = compact ? 2.4 : 3.2,
      );
      paint.style = PaintingStyle.fill;
    }
    canvas.drawRRect(
      handle,
      paint
        ..color = DispatchTheme.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2, rect.width * .055),
    );
    paint.style = PaintingStyle.fill;
    canvas.drawRRect(
      front.shift(Offset(0, pressed ? 1 : 4)),
      paint..color = Color.lerp(color, DispatchTheme.ink, .3)!,
    );
    paint.shader = ui.Gradient.linear(
      body.topLeft,
      body.bottomRight,
      [
        Color.lerp(color, const Color(0xfffff7df), .32)!,
        color,
        Color.lerp(color, DispatchTheme.ink, .18)!,
      ],
      [0, .48, 1],
    );
    canvas.drawRRect(front, paint);
    paint.shader = null;
    canvas.save();
    canvas.clipRRect(front);
    final strap = Rect.fromLTWH(
      body.left + body.width * .43,
      body.top,
      body.width * .14,
      body.height,
    );
    canvas.drawRect(strap, paint..color = const Color(0x55fff1c5));
    if (!compact) {
      for (var i = 1; i <= 2; i++) {
        final x = body.left + body.width * (i == 1 ? .19 : .81);
        canvas.drawLine(
          Offset(x, body.top + body.height * .15),
          Offset(x, body.bottom - body.height * .15),
          paint
            ..color = const Color(0x2f203b50)
            ..strokeWidth = math.max(1, rect.width * .018),
        );
      }
    }
    final arrowCenter = Offset(
      body.left + body.width * .58,
      body.top + body.height * .48,
    );
    canvas.drawCircle(
      arrowCenter,
      rect.width * (compact ? .205 : .18),
      paint..color = const Color(0xbffff8e9),
    );
    canvas.drawCircle(
      arrowCenter,
      rect.width * (compact ? .205 : .18),
      paint
        ..color = const Color(0x55203b50)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    paint.style = PaintingStyle.fill;
    canvas.save();
    canvas.translate(arrowCenter.dx, arrowCenter.dy);
    canvas.rotate(switch (p.direction) {
      Direction.up => -math.pi / 2,
      Direction.down => math.pi / 2,
      Direction.left => math.pi,
      Direction.right => 0,
    });
    final length = rect.width * (compact ? .29 : .25);
    final thick = rect.width * (compact ? .08 : .07);
    final arrow = Path()
      ..moveTo(-length * .48, -thick * .5)
      ..lineTo(length * .05, -thick * .5)
      ..lineTo(length * .05, -thick * 1.45)
      ..lineTo(length * .58, 0)
      ..lineTo(length * .05, thick * 1.45)
      ..lineTo(length * .05, thick * .5)
      ..lineTo(-length * .48, thick * .5)
      ..close();
    canvas.drawPath(arrow, paint..color = DispatchTheme.ink);
    canvas.restore();
    final tag = Rect.fromLTWH(
      body.left + body.width * .05,
      body.top + body.height * .42,
      body.width * (compact ? .29 : .27),
      body.height * (compact ? .42 : .38),
    );
    canvas.drawLine(
      Offset(body.left + body.width * .2, body.top + body.height * .28),
      Offset(tag.center.dx, tag.top),
      paint
        ..color = DispatchTheme.ink.withValues(alpha: .7)
        ..strokeWidth = math.max(1, rect.width * .02),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(tag, Radius.circular(rect.width * .045)),
      paint..color = const Color(0xfffff4db),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(tag, Radius.circular(rect.width * .045)),
      paint
        ..color = DispatchTheme.ink.withValues(alpha: .45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    paint.style = PaintingStyle.fill;
    _text(
      canvas,
      p.destination.label,
      tag.center,
      rect.width * (compact ? .23 : .2),
    );
    canvas.restore();
    for (final x in [
      body.left + body.width * .2,
      body.right - body.width * .2,
    ]) {
      canvas.drawCircle(
        Offset(x, body.bottom + rect.height * .035),
        rect.width * .045,
        paint..color = DispatchTheme.ink,
      );
      canvas.drawCircle(
        Offset(x, body.bottom + rect.height * .03),
        rect.width * .018,
        paint..color = const Color(0xffd9c9a8),
      );
    }
    canvas.drawRRect(
      front.deflate(.5),
      paint
        ..color = clear ? const Color(0xaa203b50) : const Color(0x66203b50)
        ..style = PaintingStyle.stroke
        ..strokeWidth = clear ? 1.6 : 1,
    );
  }

  void _text(Canvas canvas, String text, Offset center, double size) {
    final key = '$text:${size.toStringAsFixed(2)}';
    if (_labels.length > 150) _labels.clear();
    final painter = _labels.putIfAbsent(
      key,
      () => TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: size,
            fontWeight: FontWeight.w900,
            color: DispatchTheme.ink,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(),
    );
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }
}

class _ActiveTransfer {
  _ActiveTransfer(this.transfer);

  final DispatchTransfer transfer;
  double age = 0;
  int boarded = 0;
}
