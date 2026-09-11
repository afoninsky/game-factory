import 'package:fuse_garden/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('exposes the deterministic debug smoke marker', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const FuseGardenApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('Prototype ready'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Fuse Garden game ready')),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
