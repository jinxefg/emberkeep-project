import 'package:emberkeep/ui/ember_fire.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  tearDown(() => EmberFire.debugDisableAnimation = false);

  testWidgets('renders the fire over a painted ember bed', (tester) async {
    EmberFire.debugDisableAnimation = true;
    await tester.pumpWidget(_host(const EmberFire(size: 34)));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.local_fire_department), findsOneWidget);
    expect(
      find.descendant(
          of: find.byType(EmberFire), matching: find.byType(CustomPaint)),
      findsOneWidget,
    );
  });

  testWidgets('animates by default without throwing', (tester) async {
    await tester.pumpWidget(_host(const EmberFire()));
    // A repeating loop never settles — step through it frame by frame.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 900));
    }
    expect(find.byIcon(Icons.local_fire_department), findsOneWidget);
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('reduced motion renders a still bed', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _host(const EmberFire()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.byIcon(Icons.local_fire_department), findsOneWidget);
  });
}
