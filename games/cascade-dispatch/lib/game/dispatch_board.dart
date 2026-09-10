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
  final presentation = ValueNotifier<int>(0);
  bool travelling = false;
  void finishTravel() {
    travelling = false;
    presentation.value++;
  }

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
  DispatchTransfer? _transfer;
  DispatchState _previous = const DispatchState();
  double _travelAge = 0;
  Destination? _arrived;
  double _arrivalAge = 1;
  int get displayedDelivered => _transfer == null
      ? board.session.state.delivered
      : _transfer!.before.delivered + _transfer!.boarded(_travelAge);
  void cancelTravel() {
    _transfer = null;
    _arrived = null;
    _previous = board.session.state;
    board.finishTravel();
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
    if (_event == 'start' || _event == 'undo') {
      cancelTravel();
      if (_event == 'start') _entryAge = 0;
    } else if (s.lastParcel != null &&
        ['hold', 'deliver', 'cascade', 'clear', 'jam'].contains(_event)) {
      _transfer = board.reducedMotion
          ? null
          : DispatchTransfer(s.puzzle, _previous, s.state, s.lastParcel!);
      _travelAge = 0;
      if (board.reducedMotion && s.state.delivered > _previous.delivered) {
        _arrived = s.puzzle.orders[s.state.delivered - 1];
        _arrivalAge = 0;
      }
      board.travelling = _transfer != null;
      board.presentation.value++;
    }
    _previous = s.state;
  }

  @override
  void update(double dt) {
    _time += math.min(dt, .05);
    _arrivalAge += dt;
    if (_arrivalAge > .6) _arrived = null;
    _eventAge += dt;
    _entryAge += dt;
    if (_transfer != null) {
      final previousDelivered = displayedDelivered;
      _travelAge += dt;
      if (displayedDelivered != previousDelivered) {
        _arrived = board.session.puzzle.orders[displayedDelivered - 1];
        _arrivalAge = 0;
        final session = board.session;
        if (session.active) {
          unawaited(
            session.platform
                .feedback('deliver', sound: session.sound, haptics: false)
                .catchError((Object _) {}),
          );
        }
        board.presentation.value++;
      }
      if (board.reducedMotion || _travelAge >= _transfer!.duration) {
        _transfer = null;
        board.finishTravel();
      }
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
    paint.shader = ui.Gradient.linear(Offset.zero, Offset(0, height), [
      const Color(0xff45667c),
      const Color(0xff203b50),
    ]);
    canvas.drawRRect(outer, paint);
    paint.shader = null;
    canvas.drawRRect(
      outer.deflate(2),
      paint
        ..color = const Color(0xaafff5dc)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    paint.style = PaintingStyle.fill;
    for (double y = 12; y < height - 12; y += 17) {
      canvas.drawLine(
        Offset(12, y),
        Offset(width - 12, y),
        paint
          ..color = const Color(0x18203b50)
          ..strokeWidth = 7,
      );
      canvas.drawLine(
        Offset(12, y - 2),
        Offset(width - 12, y - 2),
        paint
          ..color = const Color(0x225d879c)
          ..strokeWidth = 1,
      );
    }
    for (var r = 0; r < s.puzzle.size; r++) {
      for (var c = 0; c < s.puzzle.size; c++) {
        final slot = Rect.fromLTWH(
          4 + c * cell + 3,
          4 + r * rowHeight + 3,
          cell - 6,
          rowHeight - 6,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(slot.deflate(1), const Radius.circular(11)),
          paint
            ..color = const Color(0x22fff8e8)
            ..style = PaintingStyle.fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(slot.deflate(1), const Radius.circular(11)),
          paint
            ..color = const Color(0x337ba4b6)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1,
        );
        paint.style = PaintingStyle.fill;
      }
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
      final caseHeight = math.min(rowHeight - 10, (cell - 8) * 1.25);
      var rect = Rect.fromLTWH(
        4 + p.column * cell + 4,
        4 + p.row * rowHeight + (rowHeight - caseHeight) / 2,
        cell - 8,
        caseHeight,
      );
      final clear = s.puzzle.canRemove(p.id, s.state.removed);
      final isPressed = pressed == p.id;
      if (!board.reducedMotion && _entryAge < .45) {
        final t = ((_entryAge - (p.row + p.column) * .022) / .28).clamp(
          0.0,
          1.0,
        );
        rect = rect.shift(Offset(0, (1 - t) * 8));
      }
      if (!board.reducedMotion &&
          _event == 'blocked' &&
          _eventParcel == p.id &&
          _eventAge < .28) {
        rect = rect.shift(
          Offset(math.sin(_eventAge * 75) * 3 * (1 - _eventAge / .28), 0),
        );
      }
      if (!board.travelling && board.guideParcel == p.id) {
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
      );
    }
    canvas.restore();
    _baggage(canvas, layout);
  }

  void _belt(
    Canvas canvas,
    List<Offset> points, {
    double width = 10,
    bool holding = false,
  }) {
    // Rounded centerline is shared by the rails and tread, avoiding square elbows.
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length - 1; i++) {
      final previous = points[i - 1], corner = points[i], next = points[i + 1];
      final radius = math.min(
        9.0,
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
      path.shift(const Offset(0, 2)),
      paint
        ..color = const Color(0x55203b50)
        ..strokeWidth = width + 7,
    );
    canvas.drawPath(
      path,
      paint
        ..color = holding ? const Color(0xffb77b30) : const Color(0xff69889b)
        ..strokeWidth = width + 5,
    );
    canvas.drawPath(
      path,
      paint
        ..color = const Color(0xffe8eef0)
        ..strokeWidth = width + 2,
    );
    canvas.drawPath(
      path,
      paint
        ..color = holding ? const Color(0xff5c4530) : const Color(0xff233e52)
        ..strokeWidth = width,
    );
    final metric = path.computeMetrics().first;
    final shift = board.travelling && !board.reducedMotion
        ? (_travelAge * 36) % 8
        : 0.0;
    for (double d = shift; d < metric.length; d += 8) {
      final t = metric.getTangentForOffset(d)!;
      final n = Offset(-t.vector.dy, t.vector.dx) * (width / 2 - 1);
      canvas.drawLine(
        t.position - n,
        t.position + n,
        paint
          ..color = holding ? const Color(0xffd8a956) : const Color(0xff7fadc0)
          ..strokeWidth = 2.5,
      );
      canvas.drawLine(
        t.position - n + t.vector,
        t.position + n + t.vector,
        paint
          ..color = const Color(0x55203b50)
          ..strokeWidth = 1,
      );
    }
  }

  void _airport(Canvas canvas, DispatchSceneLayout l) {
    final paint = Paint();
    canvas.drawRect(
      Offset.zero & l.size,
      paint..color = const Color(0xfff3e9d8),
    );
    // Ground seams and apron markings share one continuous world.
    for (double y = 0; y < l.size.height; y += 48) {
      canvas.drawLine(
        Offset(0, y),
        Offset(l.size.width, y),
        paint
          ..color = const Color(0x12203b50)
          ..strokeWidth = 1,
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
    // Holding is a separate spur and outer return. Direct bags stay on the
    // collection perimeter and enter the aircraft through the lower ports.
    _belt(
      canvas,
      [
        b.bottomRight,
        l.junction,
        Offset(l.returnX, l.holdingY),
        Offset(l.returnX, l.returnY),
        Offset(l.returnGate(2).dx, l.returnY),
      ],
      width: 7,
      holding: true,
    );
    for (var i = 0; i < 3; i++) {
      _belt(
        canvas,
        [Offset(l.pocket(i).dx, l.holdingY), l.pocket(i)],
        width: 7,
        holding: true,
      );
      _belt(
        canvas,
        [Offset(l.returnGate(i).dx, l.returnY), l.returnGate(i)],
        width: 7,
        holding: true,
      );
    }
    final transfer = _transfer;
    final delivered = transfer == null
        ? board.session.state.delivered
        : transfer.before.delivered + transfer.boarded(_travelAge);
    final orders = board.session.puzzle.orders;
    final next = delivered < orders.length ? orders[delivered] : null;
    for (final d in Destination.values) {
      final gate = l.gate(d.index);
      _belt(canvas, [Offset(gate.dx, l.loadingY), gate], width: 10);
      // Small overhead aircraft silhouettes, each with a fixed cargo door.
      canvas.save();
      canvas.translate(gate.dx, gate.dy - 12);
      final plane = Path()
        ..moveTo(0, -31)
        ..quadraticBezierTo(6, -28, 6, -12)
        ..lineTo(29, 2)
        ..lineTo(29, 8)
        ..lineTo(6, 2)
        ..lineTo(5, 15)
        ..lineTo(14, 22)
        ..lineTo(14, 26)
        ..lineTo(0, 22)
        ..lineTo(-14, 26)
        ..lineTo(-14, 22)
        ..lineTo(-5, 15)
        ..lineTo(-6, 2)
        ..lineTo(-29, 8)
        ..lineTo(-29, 2)
        ..lineTo(-6, -12)
        ..quadraticBezierTo(-6, -28, 0, -31)
        ..close();
      canvas.drawPath(
        plane.shift(const Offset(2, 3)),
        paint..color = const Color(0x33203b50),
      );
      canvas.drawPath(plane, paint..color = const Color(0xfff9f3df));
      canvas.drawPath(
        plane,
        paint
          ..color = const Color(0xff6d8898)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      paint.style = PaintingStyle.fill;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-12, -12, 24, 22),
          const Radius.circular(5),
        ),
        paint..color = DispatchTheme.parcel(d),
      );
      _text(canvas, d.label, const Offset(-4, -1), 12);
      _destinationMarker(canvas, d, const Offset(7, -1), 3.5);
      canvas.restore();
      if (_arrived == d) {
        canvas.drawCircle(
          gate,
          22,
          paint..color = DispatchTheme.gold.withValues(alpha: .5),
        );
        _text(canvas, '+1', gate + const Offset(22, -14), 16);
      }
      canvas.drawCircle(
        gate + const Offset(18, 9),
        4,
        paint..color = next == d ? DispatchTheme.gold : const Color(0xff9badb4),
      );
    }
    _text(
      canvas,
      board.session.status == DispatchStatus.jammed && !board.travelling
          ? 'BAY FULL · UNDO TO MAKE ROOM'
          : 'HOLDING · 3 WAITING BAGS = JAM',
      Offset(l.size.width / 2, l.holdingY - 14),
      10,
    );
    for (var i = 0; i < 3; i++) {
      final rect = Rect.fromCenter(center: l.pocket(i), width: 54, height: 46);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(7)),
        paint..color = const Color(0xffe1be80),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(3), const Radius.circular(5)),
        paint
          ..color = const Color(0xfffff0cf)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      paint.style = PaintingStyle.fill;
      _text(canvas, '${i + 1}', l.pocket(i), 13);
    }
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
    final t = _transfer;
    final s = board.session;
    void bag(int id, Offset center, {double side = 45}) => _parcel(
      canvas,
      s.puzzle.parcels[id],
      Rect.fromCenter(center: center, width: side, height: side),
      clear: true,
    );
    if (t == null) {
      for (var i = 0; i < s.state.tray.length; i++) {
        bag(s.state.tray[i], l.pocket(i));
      }
      return;
    }
    final waiting = [...t.before.tray, t.parcel];
    final boarded = t.boarded(_travelAge);
    final activeIndex =
        ((_travelAge - DispatchTransfer.collectionSeconds) /
                DispatchTransfer.boardingSeconds)
            .floor();
    for (var i = 0; i < waiting.length; i++) {
      final id = waiting[i];
      if (t.deliveries.take(boarded).contains(id)) continue;
      if (id == t.parcel &&
          (_travelAge < DispatchTransfer.collectionSeconds ||
              t.deliveries.contains(id))) {
        continue;
      }
      if (activeIndex >= 0 &&
          activeIndex < t.deliveries.length &&
          t.deliveries[activeIndex] == id) {
        continue;
      }
      bag(id, l.pocket(i));
    }
    if (_travelAge < DispatchTransfer.collectionSeconds) {
      final p = s.puzzle.parcels[t.parcel];
      final cell = (l.yard.width - 8) / s.puzzle.size;
      final rowHeight = (l.yard.height - 8) / s.puzzle.size;
      final start =
          l.yard.topLeft +
          Offset(4 + (p.column + .5) * cell, 4 + (p.row + .5) * rowHeight);
      final b = l.belt;
      final exit = switch (p.direction) {
        Direction.up => Offset(start.dx, b.top),
        Direction.down => Offset(start.dx, b.bottom),
        Direction.left => Offset(b.left, start.dy),
        Direction.right => Offset(b.right, start.dy),
      };
      final direct = t.deliveries.contains(t.parcel);
      final points = [
        start,
        exit,
        if (direct) ...[
          if (p.direction == Direction.left) b.topLeft,
          if (p.direction == Direction.down) b.bottomRight,
          b.topRight,
        ] else ...[
          if (p.direction == Direction.up) b.topRight,
          if (p.direction == Direction.left) b.bottomLeft,
          b.bottomRight,
          l.junction,
          Offset(l.pocket(waiting.length - 1).dx, l.holdingY),
          l.pocket(waiting.length - 1),
        ],
      ];
      final progress = _travelAge / DispatchTransfer.collectionSeconds;
      bag(
        t.parcel,
        _along(points, progress),
        side: 45 + (cell - 45) * (1 - progress).clamp(0.0, 1.0),
      );
    } else if (activeIndex < t.deliveries.length) {
      final id = t.deliveries[activeIndex];
      final destination = s.puzzle.parcels[id].destination.index;
      final progress =
          (_travelAge - DispatchTransfer.collectionSeconds) /
              DispatchTransfer.boardingSeconds -
          activeIndex;
      final position = _along(
        id == t.parcel
            ? l.directLoading(destination)
            : l.holdingReturn(waiting.indexOf(id), destination),
        progress,
      );
      bag(id, position, side: math.min(36, position.dx * 2));
    }
    if (boarded > 0) {
      final id = t.deliveries[boarded - 1];
      final gate = l.gate(s.puzzle.parcels[id].destination.index);
      canvas.drawCircle(
        gate,
        18,
        Paint()..color = DispatchTheme.gold.withValues(alpha: .35),
      );
    }
  }

  void _parcel(
    Canvas canvas,
    Parcel p,
    Rect rect, {
    required bool clear,
    bool pressed = false,
  }) {
    final color = DispatchTheme.parcel(p.destination), paint = Paint();
    final body = Rect.fromLTWH(
      rect.left + rect.width * .08,
      rect.top + rect.height * .13,
      rect.width * .84,
      rect.height * .72,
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
    final arrowCenter = Offset(
      body.left + body.width * .58,
      body.top + body.height * .48,
    );
    canvas.drawCircle(
      arrowCenter,
      rect.width * .18,
      paint..color = const Color(0xbffff8e9),
    );
    canvas.drawCircle(
      arrowCenter,
      rect.width * .18,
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
    final length = rect.width * .25, thick = rect.width * .07;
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
      body.width * .27,
      body.height * .38,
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
      tag.center - Offset(tag.width * .12, 0),
      rect.width * .14,
    );
    _destinationMarker(
      canvas,
      p.destination,
      tag.center + Offset(tag.width * .25, 0),
      tag.width * .12,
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

  void _destinationMarker(
    Canvas canvas,
    Destination destination,
    Offset center,
    double radius,
  ) {
    final markerPaint = Paint()..color = DispatchTheme.ink;
    switch (destination) {
      case Destination.a:
        canvas.drawCircle(center, radius, markerPaint);
        break;
      case Destination.b:
        final triangle = Path()
          ..moveTo(center.dx, center.dy - radius)
          ..lineTo(center.dx + radius, center.dy + radius)
          ..lineTo(center.dx - radius, center.dy + radius)
          ..close();
        canvas.drawPath(triangle, markerPaint);
        break;
      case Destination.c:
        canvas.drawRect(
          Rect.fromCenter(
            center: center,
            width: radius * 1.8,
            height: radius * 1.8,
          ),
          markerPaint,
        );
        break;
    }
  }
}
