import 'package:flutter/material.dart';

import 'atlas_theme.dart';

/// The conservatory's instrument is the entry to its real training annex.
class MainMenu extends StatelessWidget {
  const MainMenu({super.key, required this.onTest});
  final VoidCallback onTest;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: instrumentBase,
    body: Semantics(
      container: true,
      label: 'Arcane Frontier game ready',
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: Image.asset(
              'assets/images/training_menu.webp',
              fit: BoxFit.cover,
              alignment: const Alignment(.4, 0),
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: instrumentBase),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x6620392e),
                  Color(0x3320392e),
                  Color(0xbb10291f),
                ],
              ),
            ),
          ),
          DisplayFeatureSubScreen(
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, box) {
                  final landscape = box.maxWidth >= 600 && box.maxHeight < 600;
                  final actions = Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _EntryDial(onTest: onTest, compact: landscape),
                      const SizedBox(height: 28),
                      const _UnavailableEntries(),
                    ],
                  );
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (box.maxHeight - 48).clamp(
                          0,
                          double.infinity,
                        ),
                      ),
                      child: landscape
                          ? Row(
                              children: [
                                const Expanded(child: _Heading()),
                                const SizedBox(width: 32),
                                Expanded(child: actions),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const SizedBox(height: 26),
                                const _Heading(),
                                const SizedBox(height: 50),
                                actions,
                                const SizedBox(height: 24),
                                const Text(
                                  'THE TRAINING ANNEX',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: instrumentMuted,
                                    fontSize: 14,
                                    letterSpacing: 1.6,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading();
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text(
        'THE FIELD ATLAS',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14,
          letterSpacing: 2.8,
          color: instrumentText,
        ),
      ),
      const SizedBox(height: 18),
      Semantics(
        header: true,
        child: const Text(
          'Arcane\nFrontier',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Alegreya',
            fontSize: 53,
            height: .98,
            color: instrumentText,
            shadows: [Shadow(color: Color(0xaa10271d), blurRadius: 18)],
          ),
        ),
      ),
    ],
  );
}

class _EntryDial extends StatelessWidget {
  const _EntryDial({required this.onTest, required this.compact});
  final VoidCallback onTest;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final diameter = (compact ? 204.0 : 260.0) + (scale > 1.4 ? 40 : 0);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: diameter),
      child: AspectRatio(
        aspectRatio: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: instrumentBrass.withAlpha(170)),
            gradient: const RadialGradient(
              colors: [Color(0xef25473d), Color(0xdf18392e), Color(0x557c7654)],
              stops: [0, .83, 1],
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x660c2017),
                blurRadius: 22,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: instrumentBrass.withAlpha(95)),
              ),
              child: FilledButton(
                onPressed: onTest,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: instrumentText,
                  shape: const CircleBorder(),
                  padding: const EdgeInsets.all(17),
                ),
                child: Semantics(
                  label: 'Test',
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.diamond_outlined, size: compact ? 30 : 38),
                        const SizedBox(height: 8),
                        Text(
                          'Test',
                          style: TextStyle(
                            fontFamily: 'Alegreya',
                            fontSize: scale > 1.4
                                ? (compact ? 22 : 26)
                                : compact
                                ? 34
                                : 43,
                            height: 1,
                          ),
                        ),
                        if (scale <= 1.4) ...[
                          const SizedBox(height: 9),
                          const Text(
                            'The training annex',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, height: 1.15),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UnavailableEntries extends StatelessWidget {
  const _UnavailableEntries();
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 310),
    child: Row(
      children: [
        for (final label in ['Play', 'Settings'])
          Expanded(
            child: TextButton(
              onPressed: null,
              style: TextButton.styleFrom(
                disabledForegroundColor: instrumentMuted,
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 10,
                ),
              ),
              child: Semantics(
                label: label,
                child: ExcludeSemantics(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontFamily: 'Alegreya',
                          fontSize: 24,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Coming later',
                        style: TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
