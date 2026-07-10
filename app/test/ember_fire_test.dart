import 'package:emberkeep/ui/ember_fire.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  tearDown(() => EmberFire.debugDisableAnimation = false);

  testWidgets('paints the whole hearth — flame, bed, sparks — on one canvas',
      (tester) async {
    EmberFire.debugDisableAnimation = true;
    await tester.pumpWidget(_host(const EmberFire(size: 34)));
    await tester.pumpAndSettle();

    // The flame is painted, not an icon font glyph (the old tiny
    // local_fire_department is exactly what got replaced).
    expect(find.byIcon(Icons.local_fire_department), findsNothing);
    expect(
      find.descendant(
          of: find.byType(EmberFire), matching: find.byType(CustomPaint)),
      findsOneWidget,
    );

    // The hearth scales from the nominal size.
    final box = tester.getSize(find.byType(EmberFire));
    expect(box.width, closeTo(34 * 1.9, 0.01));
    expect(box.height, closeTo(34 * 1.52, 0.01));
  });

  testWidgets('animates by default without throwing', (tester) async {
    await tester.pumpWidget(_host(const EmberFire()));
    // A repeating loop never settles — step through it frame by frame.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 900));
    }
    expect(tester.hasRunningAnimations, isTrue);
    expect(
      find.descendant(
          of: find.byType(EmberFire), matching: find.byType(CustomPaint)),
      findsOneWidget,
    );
  });

  testWidgets('reduced motion renders a still hearth', (tester) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: _host(const EmberFire()),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    expect(
      find.descendant(
          of: find.byType(EmberFire), matching: find.byType(CustomPaint)),
      findsOneWidget,
    );
  });

  testWidgets('a banked fire accepts a quieter hue', (tester) async {
    EmberFire.debugDisableAnimation = true;
    await tester.pumpWidget(
        _host(const EmberFire(size: 60, color: Color(0xFFB96B3F))));
    await tester.pumpAndSettle();
    expect(find.byType(CustomPaint), findsWidgets);
  });
}
