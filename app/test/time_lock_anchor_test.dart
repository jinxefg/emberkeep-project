import 'package:emberkeep/models/models.dart';
import 'package:emberkeep/store/storage.dart';
import 'package:emberkeep/store/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('time-locked ember', () {
    test('a sealed ember stays out of live/evidence until its day', () async {
      final store = EmberStore(InMemoryStorage());
      await store.load();
      final now = DateTime(2026, 8, 6, 12);

      await store.addEntry(kind: EntryKind.win, text: 'open now');
      await store.addEntry(
        kind: EntryKind.receipt,
        text: 'future proof',
        sealedUntil: DateTime(2026, 12, 25),
      );

      // Both are kept, but only the unsealed one is visible today.
      expect(store.entries.length, 2);
      expect(store.live(now).map((e) => e.text), ['open now']);
      expect(store.sealed(now).map((e) => e.text), ['future proof']);
      expect(store.evidence(now).map((e) => e.text), ['open now']);

      // After the seal opens, it joins the keep like any other ember.
      final later = DateTime(2026, 12, 26);
      expect(store.live(later).map((e) => e.text).toSet(),
          {'open now', 'future proof'});
      expect(store.sealed(later), isEmpty);
      expect(store.evidence(later).map((e) => e.text).toSet(),
          {'open now', 'future proof'});
    });

    test('sealedUntil round-trips through persist/load', () async {
      final storage = InMemoryStorage();
      final store = EmberStore(storage);
      await store.load();
      await store.addEntry(
        kind: EntryKind.win,
        text: 'letter to future me',
        sealedUntil: DateTime.utc(2027, 1, 1),
      );

      final reloaded = EmberStore(storage);
      await reloaded.load();
      final e = reloaded.entries.single;
      expect(e.sealedUntil, DateTime.utc(2027, 1, 1));
      expect(e.sealedAt(DateTime(2026, 8, 6)), isTrue);
    });

    test('sealed embers never leak into the default streak/prompt lists', () {
      // `live` is the only list the feed/streak read; a sealed ember must be
      // absent from it so a future note can't silently satisfy "a win today".
      final sealed = Entry(
        id: 's',
        kind: EntryKind.win,
        text: 'sealed win',
        at: DateTime(2026, 8, 6),
        sealedUntil: DateTime(2026, 9, 1),
      );
      expect(sealed.sealedAt(DateTime(2026, 8, 6)), isTrue);
      expect(sealed.sealedAt(DateTime(2026, 9, 2)), isFalse);
    });
  });

  group('anchor ember', () {
    test('exactly one anchor — setting a new one clears the old', () async {
      final store = EmberStore(InMemoryStorage());
      await store.load();
      final a = await store.addEntry(kind: EntryKind.receipt, text: 'a');
      final b = await store.addEntry(kind: EntryKind.receipt, text: 'b');

      await store.setAnchor(a);
      expect(store.anchor?.text, 'a');
      expect(a.anchored, isTrue);

      await store.setAnchor(b);
      expect(store.anchor?.text, 'b');
      expect(a.anchored, isFalse);
      expect(b.anchored, isTrue);
      expect(store.entries.where((e) => e.anchored).length, 1);

      await store.clearAnchor();
      expect(store.anchor, isNull);
      expect(store.entries.any((e) => e.anchored), isFalse);
    });

    test('the anchor flag rides through persist (so it can sync)', () async {
      final storage = InMemoryStorage();
      final store = EmberStore(storage);
      await store.load();
      final a = await store.addEntry(kind: EntryKind.win, text: 'anchor me');
      await store.setAnchor(a);

      final reloaded = EmberStore(storage);
      await reloaded.load();
      expect(reloaded.anchor?.text, 'anchor me');
    });

    test('a still-sealed ember is not offered as the visible anchor', () async {
      final store = EmberStore(InMemoryStorage());
      await store.load();
      final s = await store.addEntry(
        kind: EntryKind.win,
        text: 'sealed',
        sealedUntil: DateTime(2099, 1, 1),
      );
      await store.setAnchor(s);
      // Flag is set, but the getter hides it until it opens.
      expect(s.anchored, isTrue);
      expect(store.anchor, isNull);
    });
  });
}
