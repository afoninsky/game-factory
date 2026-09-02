import 'package:program_pulse/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('exposes the deterministic debug smoke marker', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const ProgramPulseApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text('Prototype ready'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Program Pulse game ready')),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
