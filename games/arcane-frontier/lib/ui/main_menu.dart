import 'package:flutter/material.dart';

import 'atlas_theme.dart';

/// The annex is a real destination; campaign entry stays visibly unavailable.
class MainMenu extends StatelessWidget {
  const MainMenu({super.key, required this.onTest});

  final VoidCallback onTest;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff15251f),
    body: Semantics(
      container: true,
      label: 'Arcane Frontier game ready',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewportPortrait = constraints.maxWidth < 680;
          return Stack(
            fit: StackFit.expand,
            children: [
              ExcludeSemantics(
                child: Image.asset(
                  'assets/images/training_menu.webp',
                  fit: BoxFit.cover,
                  alignment: viewportPortrait
                      ? const Alignment(.65, 0)
                      : Alignment.center,
                  errorBuilder: (context, error, stackTrace) =>
                      const ColoredBox(color: Color(0xff15251f)),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: viewportPortrait
                        ? Alignment.topCenter
                        : Alignment.centerLeft,
                    end: viewportPortrait
                        ? Alignment.bottomCenter
                        : Alignment.centerRight,
                    colors: viewportPortrait
                        ? const [Color(0x80101e19), Color(0xee101e19)]
                        : const [
                            Color(0xe6101e19),
                            Color(0xa3101e19),
                            Color(0x00101e19),
                          ],
                    stops: viewportPortrait ? null : const [0, .36, .8],
                  ),
                ),
              ),
              SafeArea(
                child: DisplayFeatureSubScreen(
                  child: LayoutBuilder(
                    builder: (context, safe) {
                      final portrait = safe.maxWidth < 680;
                      final compact = safe.maxHeight < 520;
                      final split = compact && !portrait;
                      return SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: portrait ? 28 : safe.maxWidth * .07,
                          vertical: compact ? 20 : 36,
                        ),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: (safe.maxHeight - (compact ? 40 : 72))
                                .clamp(0, double.infinity),
                          ),
                          child: Align(
                            alignment: portrait
                                ? Alignment.center
                                : Alignment.centerLeft,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: split
                                    ? 1000
                                    : portrait
                                    ? 400
                                    : 500,
                              ),
                              child: split
                                  ? Row(
                                      children: [
                                        Expanded(
                                          child: _MenuHeading(
                                            compact: compact,
                                            portrait: portrait,
                                          ),
                                        ),
                                        const SizedBox(width: 36),
                                        Expanded(
                                          child: _MenuActions(onTest: onTest),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        _MenuHeading(
                                          compact: compact,
                                          portrait: portrait,
                                        ),
                                        SizedBox(height: compact ? 22 : 38),
                                        _MenuActions(onTest: onTest),
                                        SizedBox(height: compact ? 20 : 34),
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 26,
                                              height: 1,
                                              margin: const EdgeInsets.only(
                                                top: 10,
                                                right: 12,
                                              ),
                                              color: const Color(0xffb58b56),
                                            ),
                                            const Flexible(
                                              child: Text(
                                                'Beyond the glass, a place to experiment.',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  height: 1.45,
                                                  color: Color(0xffc7c6ad),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _MenuHeading extends StatelessWidget {
  const _MenuHeading({required this.compact, required this.portrait});
  final bool compact, portrait;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          const _AtlasSeal(),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              'THE FIELD ATLAS',
              style: TextStyle(
                color: atlasPaper.withAlpha(210),
                letterSpacing: 3,
                fontSize: compact ? 12 : 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      SizedBox(height: compact ? 12 : 24),
      Semantics(
        header: true,
        child: Text(
          'Arcane\nFrontier',
          style: TextStyle(
            fontFamily: 'Alegreya',
            fontSize: compact
                ? 48
                : portrait
                ? 64
                : 84,
            height: .96,
            letterSpacing: -.8,
            color: atlasRaised,
            shadows: const [Shadow(color: Color(0x99000000), blurRadius: 18)],
          ),
        ),
      ),
      SizedBox(height: compact ? 12 : 20),
      const Text(
        'Every spell leaves a trace.',
        style: TextStyle(
          fontFamily: 'Alegreya',
          fontStyle: FontStyle.italic,
          fontSize: 21,
          height: 1.3,
          color: Color(0xffd6c7a6),
        ),
      ),
    ],
  );
}

class _MenuActions extends StatelessWidget {
  const _MenuActions({required this.onTest});
  final VoidCallback onTest;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 340),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _MenuButton(label: 'Play', detail: 'Expeditions · coming soon'),
        const SizedBox(height: 10),
        _MenuButton(
          label: 'Test',
          detail: 'Enter the training annex',
          onPressed: onTest,
        ),
        const SizedBox(height: 10),
        const _MenuButton(label: 'Settings', detail: 'Coming soon'),
      ],
    ),
  );
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.label,
    required this.detail,
    this.onPressed,
  });
  final String label, detail;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final active = onPressed != null;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xffe7d2a5),
        foregroundColor: atlasInk,
        disabledBackgroundColor: const Color(0x6615221d),
        disabledForegroundColor: const Color(0xffa4ac99),
        side: BorderSide(
          color: active ? const Color(0xfff4dfb3) : const Color(0xff59604d),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        minimumSize: const Size(48, 66),
      ),
      child: Semantics(
        label: label,
        child: ExcludeSemantics(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontFamily: 'Alegreya',
                        fontSize: 25,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      detail,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.2,
                        color: active
                            ? const Color(0xff4b5b4c)
                            : const Color(0xffa4ac99),
                      ),
                    ),
                  ],
                ),
              ),
              if (active)
                const Padding(
                  padding: EdgeInsets.only(left: 12),
                  child: Icon(Icons.arrow_forward_rounded, size: 22),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AtlasSeal extends StatelessWidget {
  const _AtlasSeal();
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: const Size.square(34), painter: _SealPainter()),
  );
}

class _SealPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xffc8a46f)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final center = size.center(Offset.zero);
    canvas.drawCircle(center, 15, paint);
    canvas.drawCircle(center, 11, paint);
    canvas.drawPath(
      Path()
        ..moveTo(17, 4)
        ..lineTo(23, 17)
        ..lineTo(17, 30)
        ..lineTo(11, 17)
        ..close(),
      paint,
    );
    canvas.drawLine(const Offset(4, 17), const Offset(30, 17), paint);
  }

  @override
  bool shouldRepaint(_SealPainter oldDelegate) => false;
}
