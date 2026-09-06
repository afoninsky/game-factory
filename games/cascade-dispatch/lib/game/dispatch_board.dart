import 'dart:math' as math;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';

import '../ui/dispatch_theme.dart';
import 'dispatch_session.dart';

class DispatchBoardGame extends FlameGame {
  DispatchBoardGame(this.session);
  final DispatchSession session;
  bool reducedMotion = false;
  @override
  Color backgroundColor() => const Color(0x00000000);
  @override
  Future<void> onLoad() async {
    add(_Yard(this));
  }
}

class _Yard extends Component {
  _Yard(this.board);
  final DispatchBoardGame board;
  int _revision = -1;
  double _age = 1;

  @override
  void update(double dt) {
    super.update(dt);
    if (_revision != board.session.revision) {
      _revision = board.session.revision;
      _age = 0;
    }
    _age = math.min(1, _age + dt);
  }

  @override
  void render(Canvas canvas) {
    final session = board.session;
    final puzzle = session.puzzle;
    final cell = board.size.x / puzzle.size;
    final paint = Paint();
    for (var r = 0; r < puzzle.size; r++) {
      for (var c = 0; c < puzzle.size; c++) {
        final rect = Rect.fromLTWH(
          c * cell + 3,
          r * cell + 3,
          cell - 6,
          cell - 6,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(13)),
          paint..color = const Color(0xffe9e7db),
        );
        canvas.drawCircle(
          rect.center,
          1.5,
          paint..color = const Color(0xffc0c6b9),
        );
      }
    }
    for (final parcel in puzzle.parcels) {
      if (session.state.removed & (1 << parcel.id) != 0) {
        continue;
      }
      var rect = Rect.fromLTWH(
        parcel.column * cell + 4,
        parcel.row * cell + 3,
        cell - 8,
        cell - 9,
      );
      final blocked = !puzzle.canRemove(parcel.id, session.state.removed);
      if (!board.reducedMotion &&
          session.lastEvent == 'blocked' &&
          session.lastParcel == parcel.id &&
          _age < .35) {
        rect = rect.shift(
          Offset(math.sin(_age * 70) * 3 * (1 - _age / .35), 0),
        );
      }
      final rr = RRect.fromRectAndRadius(rect, const Radius.circular(12));
      canvas.drawRRect(
        rr.shift(const Offset(0, 4)),
        paint..color = const Color(0xffc8c9b7),
      );
      canvas.drawRRect(
        rr,
        paint..color = DispatchTheme.parcel(parcel.destination),
      );
      paint.color = blocked ? const Color(0xff8f9c91) : DispatchTheme.ink;
      paint.style = PaintingStyle.stroke;
      paint.strokeWidth = blocked ? 1 : 2;
      canvas.drawRRect(rr, paint);
      paint.style = PaintingStyle.fill;
      canvas.drawLine(
        Offset(rect.left + 8, rect.top + 7),
        Offset(rect.right - 8, rect.top + 7),
        paint
          ..color = const Color(0x44ffffff)
          ..strokeWidth = 2,
      );
      _text(
        canvas,
        parcel.destination.label,
        Offset(rect.left + rect.width * .30, rect.top + rect.height * .50),
        cell * .30,
        FontWeight.w900,
      );
      _text(
        canvas,
        parcel.direction.arrow,
        Offset(rect.left + rect.width * .72, rect.top + rect.height * .49),
        cell * .34,
        FontWeight.w700,
      );
      _text(
        canvas,
        DispatchTheme.symbol(parcel.destination),
        Offset(rect.left + rect.width * .30, rect.bottom - 11),
        cell * .12,
        FontWeight.w600,
      );
      if (blocked) {
        canvas.drawCircle(
          Offset(rect.right - 9, rect.bottom - 9),
          2.2,
          paint..color = const Color(0xff63736a),
        );
      }
    }
    if (!board.reducedMotion &&
        _age < .55 &&
        session.lastParcel != null &&
        (session.lastEvent == 'deliver' || session.lastEvent == 'clear')) {
      final parcel = puzzle.parcels[session.lastParcel!];
      final origin = Offset(
        (parcel.column + .5) * cell,
        (parcel.row + .5) * cell,
      );
      for (var i = 0; i < 8; i++) {
        final angle = i * math.pi / 4;
        final distance = 10 + _age * 75;
        canvas.drawCircle(
          origin + Offset(math.cos(angle), math.sin(angle)) * distance,
          3 * (1 - _age / .55),
          paint..color = DispatchTheme.ink.withValues(alpha: 1 - _age / .55),
        );
      }
    }
  }

  void _text(
    Canvas canvas,
    String text,
    Offset center,
    double size,
    FontWeight weight,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: DispatchTheme.ink,
          fontSize: size,
          fontWeight: weight,
          fontFamily: 'sans-serif',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }
}
