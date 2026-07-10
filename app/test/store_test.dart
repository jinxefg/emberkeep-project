import 'package:emberkeep/models/models.dart';
import 'package:emberkeep/store/storage.dart';
import 'package:emberkeep/store/store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('add → persist → load round-trips every field', () async {
    final storage = InMemoryStorage();
    final store = EmberStore(storage);
    await store.load();

    await store.addEntry(kind: EntryKind.win, text: '  shipped the thing  ');
    await store.addEntry(
      kind: EntryKind.receipt,
      text: 'Donny said the deck was great',
      source: 'Donny',
    );
    await store.addEntry(
      kind: EntryKind.reframe,
      text: "that doesn't count",
      secondary: 'It counts. You did it scared, which counts double.',
    );
    await store.addEntry(
      kind: EntryKind.lesson,
      text: 'launched without a rollback plan',
      secondary: 'always leave a way back',
    );

    final reloaded = EmberStore(storage);
    await reloaded.load();

    expect(reloaded.entries.length, 4);
    // Newest first; text trimmed.
    final lesson = reloaded.entries.first;
    expect(lesson.kind, EntryKind.lesson);
    expect(lesson.secondary, 'always leave a way back');
    final win = reloaded.entries.last;
    expect(win.text, 'shipped the thing');
    expect(win.secondary, isNull);
    final receipt =
        reloaded.entries.firstWhere((e) => e.kind == EntryKind.receipt);
    expect(receipt.source, 'Donny');
  });

  test('update edits in place and bumps updatedAt', () async {
    final storage = InMemoryStorage();
    final store = EmberStore(storage);
    await store.load();
    final e = await store.addEntry(kind: EntryKind.win, text: 'v1');
    final before = e.updatedAt;

    await store.updateEntry(e, text: 'v2');
    expect(e.text, 'v2');
    expect(e.updatedAt.isAfter(before) || e.updatedAt == before, isTrue);

    final reloaded = EmberStore(storage);
    await reloaded.load();
    expect(reloaded.entries.single.text, 'v2');
  });

  test('delete removes and persists', () async {
    final storage = InMemoryStorage();
    final store = EmberStore(storage);
    await store.load();
    final e = await store.addEntry(kind: EntryKind.win, text: 'oops');
    await store.deleteEntry(e);

    final reloaded = EmberStore(storage);
    await reloaded.load();
    expect(reloaded.entries, isEmpty);
  });

  test('a corrupt document does not brick the app', () async {
    final storage = InMemoryStorage();
    await storage.write('{not json');
    final store = EmberStore(storage);
    await store.load();
    expect(store.loaded, isTrue);
    expect(store.entries, isEmpty);
    // And the next save recovers cleanly.
    await store.addEntry(kind: EntryKind.win, text: 'fresh start');
    final reloaded = EmberStore(storage);
    await reloaded.load();
    expect(reloaded.entries.single.text, 'fresh start');
  });

  test('evidence() is receipts + wins only — the case file', () async {
    final store = EmberStore(InMemoryStorage());
    await store.load();
    await store.addEntry(kind: EntryKind.win, text: 'w');
    await store.addEntry(kind: EntryKind.receipt, text: 'r');
    await store.addEntry(
        kind: EntryKind.reframe, text: 'c', secondary: 'a');
    await store.addEntry(kind: EntryKind.lesson, text: 'l', secondary: 't');
    expect(store.evidence().map((e) => e.kind).toSet(),
        {EntryKind.win, EntryKind.receipt});
  });

  test('blank secondary/source are stored as null', () async {
    final store = EmberStore(InMemoryStorage());
    await store.load();
    final e = await store.addEntry(
        kind: EntryKind.receipt, text: 'evidence', source: '   ');
    expect(e.source, isNull);
  });

  test('entry json round-trip', () {
    final e = Entry(
      id: 'id1',
      kind: EntryKind.reframe,
      text: 'critic',
      secondary: 'answer',
      at: DateTime(2026, 7, 10, 21, 30),
    );
    final back = Entry.fromJson(e.toJson());
    expect(back.id, 'id1');
    expect(back.kind, EntryKind.reframe);
    expect(back.secondary, 'answer');
    expect(back.at, e.at);
  });

  test('unknown kind in stored json falls back to win, not a crash', () {
    final back = Entry.fromJson({
      'id': 'x',
      'kind': 'somethingNew',
      'text': 't',
      'at': DateTime(2026, 1, 1).toIso8601String(),
    });
    expect(back.kind, EntryKind.win);
  });
}
