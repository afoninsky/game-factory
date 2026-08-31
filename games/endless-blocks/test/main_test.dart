import 'package:endless_blocks/game/endless_blocks_game.dart';
import 'package:endless_blocks/main.dart';
import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('boots the game and exposes the semantic prototype status', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();

    await tester.pumpWidget(const EndlessBlocksApp());

    // A Flame game continuously schedules frames, so advance a bounded frame
    // instead of waiting for the widget tree to settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byType(GameWidget<EndlessBlocksGame>), findsOneWidget);
    expect(find.text('Endless Blocks\nprototype scaffold'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Endless Blocks prototype scaffold is ready'),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
