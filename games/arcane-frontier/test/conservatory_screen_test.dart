import 'package:arcane_frontier/location_framework/conservatory_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('phone authoring surface switches shared location families', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const MaterialApp(home: ConservatoryStudyScreen()));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();
    for (
      var i = 0;
      i < 40 &&
          find
              .byKey(const ValueKey('conservatory-family-picker'))
              .evaluate()
              .isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Branching · seed 41 · shared kit'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('conservatory-family-picker')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Loop'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    expect(find.text('Courtyard loop · seed 41 · shared kit'), findsOneWidget);
    expect(
      find.textContaining('construction loaded from the shared cell kit'),
      findsOneWidget,
    );

    await tester.tap(find.text('Spine'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 32));
    expect(find.text('Gallery spine · seed 41 · shared kit'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
