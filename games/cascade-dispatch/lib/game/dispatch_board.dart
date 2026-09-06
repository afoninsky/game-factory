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
      const Radius.circular(28),
    );
    paint.shader = ui.Gradient.linear(Offset.zero, Offset(0, width), [
      const Color(0xffecddbd),
      const Color(0xffddc79f),
    ]);
    canvas.drawRRect(outer, paint);
    paint.shader = null;
    canvas.drawRRect(
      outer.deflate(2),
      paint
        ..color = const Color(0xfffaf3df)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    paint.style = PaintingStyle.fill;
    for (var r = 0; r < s.puzzle.size; r++) {
      for (var c = 0; c < s.puzzle.size; c++) {
        final slot = Rect.fromLTWH(
          10 + c * cell + 3,
          10 + r * cell + 3,
          cell - 6,
          cell - 6,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(slot, const Radius.circular(13)),
          paint..color = const Color(0x23705a36),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            slot.shift(const Offset(0, 2)).deflate(1),
            const Radius.circular(12),
          ),
          paint..color = const Color(0xffe8d8b8),
        );
        canvas.drawCircle(
          slot.center,
          1.6,
          paint..color = const Color(0xffc4b18b),
        );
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
    final radius = Radius.circular(rect.width * .15);
    final front = RRect.fromRectAndRadius(rect, radius);
    canvas.drawRRect(
      front.shift(Offset(0, pressed ? 2 : 7)),
      paint..color = const Color(0x30714e29),
    );
    canvas.drawRRect(
      front.shift(Offset(0, pressed ? 1 : 4)),
      paint..color = Color.lerp(color, DispatchTheme.ink, .24)!,
    );
    paint.shader = ui.Gradient.linear(
      rect.topLeft,
      rect.bottomRight,
      [
        Color.lerp(color, const Color(0xfffff7df), .22)!,
        color,
        Color.lerp(color, DispatchTheme.ink, .08)!,
      ],
      [0, .55, 1],
    );
    canvas.drawRRect(front, paint);
    paint.shader = null;
    canvas.save();
    canvas.clipRRect(front);
    final tape = Rect.fromLTWH(
      rect.left + rect.width * .34,
      rect.top,
      rect.width * .17,
      rect.height * .3,
    );
    canvas.drawRect(tape, paint..color = const Color(0x77fff0ca));
    canvas.drawLine(
      Offset(rect.left + 3, rect.top + rect.height * .23),
      Offset(rect.right - 3, rect.top + rect.height * .23),
      paint
        ..color = const Color(0x28825838)
        ..strokeWidth = 1,
    );
    canvas.drawLine(
      Offset(rect.left + 7, rect.top + 4),
      Offset(rect.right - 7, rect.top + 4),
      paint
        ..color = const Color(0x66fffbe9)
        ..strokeWidth = 1.5,
    );
    final stamp = Rect.fromLTWH(
      rect.left + rect.width * .09,
      rect.top + rect.height * .32,
      rect.width * .39,
      rect.height * .5,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        stamp.shift(const Offset(0, 1.5)),
        const Radius.circular(5),
      ),
      paint..color = const Color(0x26603b28),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(stamp, const Radius.circular(5)),
      paint..color = const Color(0xfffff5df),
    );
    _text(
      canvas,
      p.destination.label,
      stamp.center - Offset(0, stamp.height * .05),
      rect.width * .29,
    );
    final seal = Offset(stamp.center.dx, stamp.bottom - stamp.height * .13);
    final sealRadius = rect.width * .026;
    paint.color = DispatchTheme.ink;
    if (p.destination == Destination.a) {
      canvas.drawCircle(seal, sealRadius, paint);
    } else {
      final mark = Path();
      final points = p.destination == Destination.b ? 4 : 8;
      for (var i = 0; i < points; i++) {
        final angle = -math.pi / 2 + i * math.pi * 2 / points;
        final radius = points == 8 && i.isOdd
            ? sealRadius * .42
            : sealRadius * 1.3;
        final x = seal.dx + math.cos(angle) * radius,
            y = seal.dy + math.sin(angle) * radius;
        if (i == 0) {
          mark.moveTo(x, y);
        } else {
          mark.lineTo(x, y);
        }
      }
      canvas.drawPath(mark..close(), paint);
    }
    final center = Offset(
      rect.left + rect.width * .73,
      rect.top + rect.height * .58,
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(switch (p.direction) {
      Direction.up => -math.pi / 2,
      Direction.down => math.pi / 2,
      Direction.left => math.pi,
      Direction.right => 0,
    });
    final length = rect.width * .24, thick = rect.width * .075;
    final path = Path()
      ..moveTo(-length * .5, -thick * .5)
      ..lineTo(length * .04, -thick * .5)
      ..lineTo(length * .04, -thick * 1.4)
      ..lineTo(length * .63, 0)
      ..lineTo(length * .04, thick * 1.4)
      ..lineTo(length * .04, thick * .5)
      ..lineTo(-length * .5, thick * .5)
      ..close();
    canvas.drawPath(path, paint..color = DispatchTheme.ink);
    canvas.restore();
    if (!clear) {
      canvas.drawCircle(
        Offset(rect.right - 6, rect.bottom - 6),
        1.6,
        paint..color = DispatchTheme.ink.withValues(alpha: .45),
      );
    }
    canvas.restore();
    canvas.drawRRect(
      front.deflate(.5),
      paint
        ..color = clear ? const Color(0x66805639) : const Color(0x33805639)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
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
