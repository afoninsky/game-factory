import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';

import '../ui/dispatch_theme.dart';
import 'dispatch_rules.dart';
import 'dispatch_session.dart';

class DispatchBoardGame extends FlameGame {
  DispatchBoardGame(this.session);
  final DispatchSession session;
  bool reducedMotion = false;
  int? pressedParcel;
  int? guideParcel;
  @override
  Color backgroundColor() => const Color(0x00000000);
  @override
  Future<void> onLoad() async => add(_Yard(this));
}

class _Flight {
  _Flight(this.parcel);
  final Parcel parcel;
  double age = 0;
}

class _Yard extends Component {
  _Yard(this.board);
  final DispatchBoardGame board;
  final List<_Flight> _flights = [];
  final Map<String, TextPainter> _labels = {};
  double _time = 0, _eventAge = 2, _entryAge = 2;
  int _seenRevision = -1;
  String _event = '';
  int? _eventParcel;

  @override
  void onMount() {
    super.onMount();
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
      _flights.clear();
      if (_event == 'start') _entryAge = 0;
    }
    if (s.lastParcel != null &&
        ['hold', 'deliver', 'cascade', 'clear', 'jam'].contains(_event)) {
      _flights.add(_Flight(s.puzzle.parcels[s.lastParcel!]));
      if (_flights.length > 12) _flights.removeAt(0);
    }
  }

  @override
  void update(double dt) {
    _time += math.min(dt, .05);
    _eventAge += dt;
    _entryAge += dt;
    for (final flight in _flights) {
      flight.age += dt;
    }
    _flights.removeWhere((flight) => flight.age >= .42);
    super.update(dt);
  }

  @override
  void render(Canvas canvas) {
    final s = board.session;
    final width = board.size.x;
    final cell = (width - 20) / s.puzzle.size;
    final paint = Paint();
    final outer = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, width, width),
      const Radius.circular(24),
    );
    paint.shader = ui.Gradient.linear(Offset.zero, Offset(0, width), [
      const Color(0xff526e65),
      const Color(0xff294b43),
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
    for (double y = 12; y < width - 12; y += 17) {
      canvas.drawLine(
        Offset(12, y),
        Offset(width - 12, y),
        paint
          ..color = const Color(0x18401224)
          ..strokeWidth = 7,
      );
      canvas.drawLine(
        Offset(12, y - 2),
        Offset(width - 12, y - 2),
        paint
          ..color = const Color(0x226f8c81)
          ..strokeWidth = 1,
      );
    }
    for (var r = 0; r < s.puzzle.size; r++) {
      for (var c = 0; c < s.puzzle.size; c++) {
        final slot = Rect.fromLTWH(
          10 + c * cell + 3,
          10 + r * cell + 3,
          cell - 6,
          cell - 6,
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
            ..color = const Color(0x337f9a90)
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
        10 + (p.column + .5) * cell,
        10 + (p.row + .5) * cell,
      );
      final end = switch (p.direction) {
        Direction.up => Offset(center.dx, 3),
        Direction.down => Offset(center.dx, width - 3),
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
      var rect = Rect.fromLTWH(
        10 + p.column * cell + 4,
        10 + p.row * cell + 2,
        cell - 8,
        cell - 10,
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
      );
    }
    if (!board.reducedMotion) {
      for (final flight in _flights) {
        final p = flight.parcel;
        final t = (flight.age / .42).clamp(0.0, 1.0);
        final move = (.12 + t * t) * cell * 1.8;
        final offset = Offset(p.direction.dc * move, p.direction.dr * move);
        final rect = Rect.fromLTWH(
          10 + p.column * cell + 4,
          10 + p.row * cell + 2,
          cell - 8,
          cell - 10,
        ).shift(offset);
        canvas.saveLayer(
          Rect.fromLTWH(0, 0, width, width),
          Paint()..color = Color.fromRGBO(255, 255, 255, 1 - t),
        );
        _parcel(canvas, p, rect, clear: true);
        canvas.restore();
      }
      if (_eventAge < .85 && ['deliver', 'cascade', 'clear'].contains(_event)) {
        final count = _event == 'clear'
            ? 28
            : _event == 'cascade'
            ? 16
            : 6;
        final p = _eventParcel == null ? null : s.puzzle.parcels[_eventParcel!];
        final origin = _event == 'clear'
            ? Offset(width / 2, width / 2)
            : Offset(
                10 + ((p?.column ?? 1) + .5) * cell,
                10 + ((p?.row ?? 1) + .5) * cell,
              );
        final t = _eventAge / .85;
        for (var i = 0; i < count; i++) {
          final angle = i * 2.39996;
          final distance = (18 + 55 * t) * (1 + (i % 3) * .35);
          final pos =
              origin +
              Offset(
                math.cos(angle) * distance,
                math.sin(angle) * distance + 35 * t * t,
              );
          canvas.drawCircle(
            pos,
            (i % 2 == 0 ? 3 : 2) * (1 - t),
            paint
              ..color = [
                DispatchTheme.gold,
                DispatchTheme.parcel(Destination.a),
                DispatchTheme.ink,
              ][i % 3].withValues(alpha: 1 - t),
          );
        }
      }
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
          ..color = const Color(0x2f294b43)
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
        ..color = const Color(0x55294b43)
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
    _text(canvas, p.destination.label, tag.center, rect.width * .2);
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
        ..color = clear ? const Color(0xaa294b43) : const Color(0x66294b43)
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
