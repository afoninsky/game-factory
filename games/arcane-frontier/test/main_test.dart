import 'package:arcane_frontier/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('exposes the deterministic debug smoke marker', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const ArcaneFrontierApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('Prototype ready'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Arcane Frontier game ready')),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
