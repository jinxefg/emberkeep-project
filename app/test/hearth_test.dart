import 'package:emberkeep/main.dart';
import 'package:emberkeep/models/models.dart';
import 'package:emberkeep/store/storage.dart';
import 'package:emberkeep/store/store.dart';
import 'package:emberkeep/ui/ember_fire.dart';
import 'package:emberkeep/ui/hearth_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() => EmberFire.debugDisableAnimation = true);

  group('fire geometry', () {
    test('the flame loop is seamless — t=0 and t=1 are the same flame', () {
      final a = flameOutline(t: 0, cx: 50, baseY: 90, h: 60, w: 20);
      final b = flameOutline(t: 1, cx: 50, baseY: 90, h: 60, w: 20);
      final ba = a.getBounds();
      final bb = b.getBounds();
      expect(ba.left, closeTo(bb.left, 1e-6));
      expect(ba.top, closeTo(bb.top, 1e-6));
      expect(ba.right, closeTo(bb.right, 1e-6));
      expect(ba.bottom, closeTo(bb.bottom, 1e-6));
      final la = a.computeMetrics().fold<double>(0, (s, m) => s + m.length);
      final lb = b.computeMetrics().fold<double>(0, (s, m) => s + m.length);
      expect(la, closeTo(lb, 1e-4));
    });

    test('the flame stays rooted — its base never leaves the coal bed', () {
      for (final t in [0.0, 0.2, 0.35, 0.6, 0.85]) {
        final bounds =
            flameOutline(t: t, cx: 50, baseY: 90, h: 60, w: 20).getBounds();
        // The root arc dips a touch below baseY; the tip flickers above.
        expect(bounds.bottom, closeTo(90 + 20 * 0.45 / 2, 6));
        expect(bounds.top, lessThan(90 - 60 * 0.85));
        // And it never wanders sideways off its own hearth.
        expect(bounds.left, greaterThan(50 - 20 * 2.2));
        expect(bounds.right, lessThan(50 + 20 * 2.2));
      }
    });

    test('a coal is a closed lump, deterministic per seed, inside its bounds',
        () {
      final a = coalOutline(
          seed: 3, center: const Offset(40, 40), rx: 12, ry: 8);
      final b = coalOutline(
          seed: 3, center: const Offset(40, 40), rx: 12, ry: 8);
      expect(a.getBounds(), b.getBounds());
      final bounds = a.getBounds();
      expect(bounds.left, greaterThanOrEqualTo(40 - 12.01));
      expect(bounds.right, lessThanOrEqualTo(40 + 12.01));
      expect(bounds.top, greaterThanOrEqualTo(40 - 8.01));
      expect(bounds.bottom, lessThanOrEqualTo(40 + 8.01));
      // Different seed, different lump.
      final c = coalOutline(
          seed: 4, center: const Offset(40, 40), rx: 12, ry: 8);
      expect(c.getBounds() == bounds, isFalse);
    });
  });

  group('hearth labels', () {
    test('month marks name the month, and the year once it differs', () {
      final now = DateTime(2026, 7, 11);
      expect(hearthMonthLabel(DateTime(2026, 7, 2), now: now), 'July');
      expect(hearthMonthLabel(DateTime(2026, 6, 30), now: now), 'June');
      expect(hearthMonthLabel(DateTime(2025, 12, 25), now: now),
          'December 2025');
    });

    test('embers dim gently with age and never fade out', () {
      final now = DateTime(2026, 7, 11);
      expect(ageFade(now, now: now), 1.0);
      expect(ageFade(DateTime(2026, 7, 1), now: now), lessThan(1.0));
      expect(ageFade(DateTime(2020, 1, 1), now: now), closeTo(0.84, 1e-9));
    });
  });

  group('the Hearth screen', () {
    Future<EmberStore> seeded() async {
      final store = EmberStore(InMemoryStorage());
      await store.load();
      final now = DateTime.now();
      // Straight into the store so we control the dates.
      store.entries.addAll([
        Entry(id: 'a', kind: EntryKind.win, text: 'shipped the hearth',
            at: now),
        Entry(id: 'b', kind: EntryKind.receipt, text: 'said it was lovely',
            source: 'a friend', at: now.subtract(const Duration(days: 1))),
        Entry(id: 'c', kind: EntryKind.reframe, text: 'you got lucky',
            secondary: 'Luck doesn’t ship twice.',
            at: DateTime(now.year - 1, 3, 9)),
      ]);
      return store;
    }

    testWidgets('scrolls down through time — words leading, stats one line',
        (tester) async {
      final store = await seeded();
      await tester.pumpWidget(EmberkeepApp(store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hearth'));
      await tester.pumpAndSettle();

      expect(find.text('The Hearth'), findsOneWidget);
      // Newest on top, words front and center.
      expect(find.text('shipped the hearth'), findsOneWidget);
      expect(find.text('said it was lovely'), findsOneWidget);
      expect(find.text('— a friend'), findsOneWidget);

      // Stats demoted to the quiet line under the fire.
      expect(find.textContaining('3 embers banked'), findsOneWidget);

      // Scroll DOWN through time: the hearth's own scrollable reaches last
      // year — a month mark says so, and the reframe card leads with HER
      // answer, not the critic.
      final hearthList = find.descendant(
          of: find.byType(HearthScreen), matching: find.byType(Scrollable));
      await tester.scrollUntilVisible(
          find.text('Luck doesn’t ship twice.'), 200,
          scrollable: hearthList);
      expect(find.text('·  March ${DateTime.now().year - 1}  ·'),
          findsOneWidget);
      expect(find.byType(HearthCard), findsWidgets);

      // The bed waits beneath it all.
      await tester.scrollUntilVisible(find.text('The bed'), 200,
          scrollable: hearthList);
      expect(find.text('The bed'), findsOneWidget);
    });

    testWidgets('a hearth card opens its ember for editing', (tester) async {
      final store = await seeded();
      await tester.pumpWidget(EmberkeepApp(store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hearth'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('shipped the hearth'));
      await tester.pumpAndSettle();

      // The capture sheet came up holding the ember's own words.
      expect(
        find.descendant(
            of: find.byType(TextField),
            matching: find.text('shipped the hearth')),
        findsOneWidget,
      );
    });

    testWidgets('an empty hearth invites, never lectures', (tester) async {
      final store = EmberStore(InMemoryStorage());
      await store.load();
      await tester.pumpWidget(EmberkeepApp(store: store));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hearth'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Nothing kept yet'), findsOneWidget);
      expect(find.text('The bed'), findsNothing);
    });
  });
}
