import 'package:cascade_dispatch/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('exposes the deterministic debug smoke marker', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const CascadeDispatchApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('Prototype ready'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Cascade Dispatch game ready')),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
