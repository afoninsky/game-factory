import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../game/laboratory.dart';

const atlasInk = Color(0xff263b36),
    atlasPaper = Color(0xfff2e8cf),
    atlasRaised = Color(0xfffff8e9),
    atlasMuted = Color(0xff53675e),
    atlasCopper = Color(0xff9c542c),
    atlasLine = Color(0xffb5b39b);
Color elementColor(Magic m) => switch (m) {
  Magic.heat => const Color(0xffb85029),
  Magic.cold => const Color(0xff237f91),
  Magic.force => const Color(0xff72569c),
};

// Interface materials are separate from terrain/actor ink used by Flame.
const instrumentBase = Color(0xff1b342a),
    instrumentRaised = Color(0xff294438),
    instrumentText = Color(0xffeee4c5),
    instrumentMuted = Color(0xffb7c2aa),
    instrumentBrass = Color(0xffc5ae7b),
    instrumentLine = Color(0xff687657);
Color instrumentElementColor(Magic magic) => switch (magic) {
  Magic.heat => const Color(0xffdea175),
  Magic.cold => const Color(0xffa0cccb),
  Magic.force => const Color(0xffceb3df),
};

ThemeData atlasTheme() => ThemeData(
  useMaterial3: true,
  visualDensity: VisualDensity.standard,
  brightness: Brightness.dark,
  fontFamily: 'SourceSans3',
  scaffoldBackgroundColor: instrumentBase,
  colorScheme: const ColorScheme.dark(
    primary: instrumentBrass,
    onPrimary: instrumentBase,
    secondary: instrumentBrass,
    surface: instrumentBase,
    onSurface: instrumentText,
    error: Color(0xffe39b82),
  ),
  textTheme: const TextTheme(
    displayLarge: TextStyle(
      fontFamily: 'Alegreya',
      fontSize: 56,
      height: 1.02,
      color: instrumentText,
    ),
    headlineLarge: TextStyle(
      fontFamily: 'Alegreya',
      fontSize: 36,
      height: 1.12,
      color: instrumentText,
    ),
    headlineMedium: TextStyle(
      fontFamily: 'Alegreya',
      fontSize: 28,
      color: instrumentText,
    ),
    headlineSmall: TextStyle(
      fontFamily: 'Alegreya',
      fontSize: 24,
      color: instrumentText,
    ),
    titleLarge: TextStyle(
      fontFamily: 'Alegreya',
      fontSize: 22,
      color: instrumentText,
    ),
    titleMedium: TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w600,
      color: instrumentText,
    ),
    bodyLarge: TextStyle(fontSize: 17, height: 1.4, color: instrumentText),
    bodyMedium: TextStyle(fontSize: 16, height: 1.35, color: instrumentText),
    bodySmall: TextStyle(fontSize: 14, height: 1.3, color: instrumentMuted),
    labelLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 48),
      foregroundColor: instrumentText,
      backgroundColor: instrumentRaised,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    ).copyWith(backgroundBuilder: _focusRing),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      foregroundColor: instrumentText,
      side: const BorderSide(color: instrumentLine),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ).copyWith(backgroundBuilder: _focusRing),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(minimumSize: const Size(48, 48))
        .copyWith(backgroundBuilder: _focusRing),
  ),
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(
      minimumSize: const Size(48, 48),
      side: const BorderSide(color: instrumentLine),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ).copyWith(backgroundBuilder: _focusRing),
  ),
  dividerColor: instrumentLine,
  dialogTheme: const DialogThemeData(
    backgroundColor: instrumentRaised,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(8)),
    ),
  ),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: instrumentRaised,
    showDragHandle: false,
    shape: RoundedRectangleBorder(),
  ),
);

class AtlasPanel extends StatelessWidget {
  const AtlasPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.raised = false,
  });
  final Widget child;
  final EdgeInsets padding;
  final bool raised;
  @override
  Widget build(BuildContext context) => Material(
    color: raised ? instrumentRaised : instrumentBase,
    shape: RoundedRectangleBorder(
      side: const BorderSide(color: instrumentLine),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class ElementGlyph extends StatelessWidget {
  const ElementGlyph(this.magic, {super.key, this.size = 34});
  final Magic magic;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _GlyphPainter(magic)),
  );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.magic);
  final Magic magic;
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width,
        center = Offset(s / 2, s / 2),
        color = instrumentElementColor(magic);
    canvas.drawCircle(center, s * .46, Paint()..color = color.withAlpha(18));
    canvas.drawCircle(
      center,
      s * .43,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * .035,
    );
    final shape = Path();
    switch (magic) {
      case Magic.heat:
        shape.moveTo(s * .5, s * .16);
        shape.cubicTo(s * .47, s * .39, s * .22, s * .46, s * .31, s * .68);
        shape.cubicTo(s * .39, s * .87, s * .72, s * .78, s * .72, s * .59);
        shape.cubicTo(s * .72, s * .44, s * .60, s * .36, s * .62, s * .27);
        shape.lineTo(s * .53, s * .48);
        shape.close();
      case Magic.cold:
        shape.moveTo(s * .5, s * .13);
        shape.lineTo(s * .77, s * .5);
        shape.lineTo(s * .5, s * .87);
        shape.lineTo(s * .23, s * .5);
        shape.close();
      case Magic.force:
        final stroke = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * .045
          ..strokeCap = StrokeCap.round;
        for (final radius in [.15, .29]) {
          final oval = Rect.fromCircle(center: center, radius: s * radius);
          canvas.drawArc(oval, math.pi * .62, math.pi * .76, false, stroke);
          canvas.drawArc(oval, -math.pi * .38, math.pi * .76, false, stroke);
        }
        canvas.drawCircle(center, s * .035, Paint()..color = color);
    }
    canvas.drawPath(shape, Paint()..color = color);
    if (magic == Magic.cold) {
      canvas.drawLine(
        Offset(s * .5, s * .24),
        Offset(s * .5, s * .76),
        Paint()
          ..color = instrumentRaised
          ..strokeWidth = s * .025,
      );
      canvas.drawLine(
        Offset(s * .30, s * .5),
        Offset(s * .70, s * .5),
        Paint()
          ..color = instrumentRaised
          ..strokeWidth = s * .025,
      );
    }
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawCircle(
        center + Offset(math.cos(a), math.sin(a)) * s * .46,
        s * .018,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) => oldDelegate.magic != magic;
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontSize: 14,
      letterSpacing: 2.1,
      fontWeight: FontWeight.w600,
      color: instrumentMuted,
    ),
  );
}

Widget _focusRing(
  BuildContext context,
  Set<WidgetState> states,
  Widget? child,
) => CustomPaint(
  foregroundPainter: states.contains(WidgetState.focused)
      ? _FocusRingPainter()
      : null,
  child: child,
);

class _FocusRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final inset in [2.0, 5.0]) {
      final rect = RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(inset),
        const Radius.circular(2),
      );
      canvas.drawRRect(
        rect,
        paint
          ..color = instrumentRaised
          ..strokeWidth = 3,
      );
      canvas.drawRRect(
        rect,
        paint
          ..color = instrumentText
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_FocusRingPainter oldDelegate) => false;
}

/// Keep the accessible name stable when the visual hover tooltip opens.
class AtlasTooltip extends StatelessWidget {
  const AtlasTooltip({super.key, required this.message, required this.child});
  final String message;
  final Widget child;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: message,
    excludeFromSemantics: true,
    child: Semantics(
      label: message,
      child: ExcludeSemantics(child: child),
    ),
  );
}

class AtlasIconButton extends StatelessWidget {
  const AtlasIconButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    this.style,
    this.autofocus = false,
  }) : _variant = 0;
  const AtlasIconButton.outlined({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    this.style,
    this.autofocus = false,
  }) : _variant = 1;
  const AtlasIconButton.filledTonal({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    this.style,
    this.autofocus = false,
  }) : _variant = 2;
  final String tooltip;
  final VoidCallback? onPressed;
  final Widget icon;
  final ButtonStyle? style;
  final bool autofocus;
  final int _variant;
  @override
  Widget build(BuildContext context) {
    final labelled = Semantics(
      label: tooltip,
      child: ExcludeSemantics(child: icon),
    );
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: switch (_variant) {
        1 => IconButton.outlined(
          onPressed: onPressed,
          icon: labelled,
          style: style,
          autofocus: autofocus,
        ),
        2 => IconButton.filledTonal(
          onPressed: onPressed,
          icon: labelled,
          style: style,
          autofocus: autofocus,
        ),
        _ => IconButton(
          onPressed: onPressed,
          icon: labelled,
          style: style,
          autofocus: autofocus,
        ),
      },
    );
  }
}
