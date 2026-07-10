import 'package:emberkeep/main.dart';
import 'package:emberkeep/models/models.dart';
import 'package:emberkeep/store/storage.dart';
import 'package:emberkeep/store/store.dart';
import 'package:emberkeep/ui/ember_fire.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // The ember bed loops forever; still it so pumpAndSettle can settle.
  setUpAll(() => EmberFire.debugDisableAnimation = true);

  testWidgets('boots empty, logs a win through the front door',
      (tester) async {
    final store = EmberStore(InMemoryStorage());
    await store.load();
    await tester.pumpWidget(EmberkeepApp(store: store));
    await tester.pumpAndSettle();

    // Empty keep nudges toward the first win — never a brag-list lecture.
    expect(find.text('The keep is empty — for now.'), findsOneWidget);

    // Front door = log a win (Allysa's spec).
    await tester.tap(find.text('Log a win'));
    await tester.pumpAndSettle();
    expect(find.text("The voice has something to say? Answer it →"),
        findsOneWidget);

    await tester.enterText(
        find.byType(TextField).first, 'built emberkeep v0');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bank it'));
    await tester.pumpAndSettle();

    expect(find.text('built emberkeep v0'), findsOneWidget);
    // Card kind label + the "Small win" filter chip.
    expect(find.text('Small win'), findsNWidgets(2));
    // A win today hides the daily prompt.
    expect(find.text("What's one thing you did today?"), findsNothing);
  });

  testWidgets('the critic link flips the sheet into reframe mode',
      (tester) async {
    final store = EmberStore(InMemoryStorage());
    await store.load();
    await tester.pumpWidget(EmberkeepApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bank the first ember'));
    await tester.pumpAndSettle();
    await tester.tap(
        find.text("The voice has something to say? Answer it →"));
    await tester.pumpAndSettle();

    expect(find.text('Answer the voice'), findsOneWidget);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), "you only got lucky");
    await tester.enterText(fields.at(1), 'Luck doesn’t ship four repos.');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep the answer'));
    await tester.pumpAndSettle();

    expect(store.entries.single.secondary, 'Luck doesn’t ship four repos.');
    // The feed leads with the answer, keeps the critic quiet.
    expect(find.textContaining('the voice said:'), findsOneWidget);
  });

  testWidgets('bad-day mode walks reframe-first, then hands the evidence',
      (tester) async {
    final store = EmberStore(InMemoryStorage());
    await store.load();
    await store.addEntry(kind: EntryKind.win, text: 'ran 5k');
    await tester.pumpWidget(EmberkeepApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bad day'));
    await tester.pumpAndSettle();
    expect(find.text('Rough one?'), findsOneWidget);

    await tester.tap(find.text('Skip straight to the evidence'));
    await tester.pumpAndSettle();
    expect(find.text('ran 5k'), findsOneWidget);
    expect(find.text('The evidence — 1 of 1'), findsOneWidget);

    await tester.tap(find.text('That’s all of them'));
    await tester.pumpAndSettle();
    expect(find.text('1 ember. Every word yours.'), findsOneWidget);
  });
}
