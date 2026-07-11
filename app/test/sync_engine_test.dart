import 'package:flutter_test/flutter_test.dart';

import 'package:emberkeep/models/models.dart';
import 'package:emberkeep/store/storage.dart';
import 'package:emberkeep/store/store.dart';
import 'package:emberkeep/sync/engine.dart';
import 'package:emberkeep/sync/remote.dart';

/// In-memory SyncRemote — the server's copy as plain per-collection maps,
/// so every merge rule is testable without a network in sight. `rows` is
/// the embers collection (what most tests exercise); `scrapRows` the other.
class FakeRemote implements SyncRemote {
  final Map<String, Map<String, RemoteRow>> byCollection = {
    'entries': {},
    'scraps': {},
  };
  bool missing = false;

  Map<String, RemoteRow> get rows => byCollection['entries']!;
  Map<String, RemoteRow> get scrapRows => byCollection['scraps']!;

  @override
  Future<List<RemoteRow>> fetchRows(String collection) async {
    if (missing) throw const MissingTableException();
    return byCollection[collection]!.values.toList();
  }

  @override
  Future<void> upsertRows(String collection, List<RemoteRow> pushed) async {
    if (missing) throw const MissingTableException();
    for (final r in pushed) {
      byCollection[collection]![r.id] = r;
    }
  }
}

Entry entry(String id, String text, DateTime updatedAt) => Entry(
      id: id,
      kind: EntryKind.win,
      text: text,
      at: updatedAt.toLocal(),
      updatedAt: updatedAt.toUtc(),
    );

RemoteRow rowFor(Entry e) =>
    RemoteRow(id: e.id, data: e.toJson(), updatedAt: e.updatedAt);

Future<EmberStore> freshStore() async {
  final store = EmberStore(InMemoryStorage());
  await store.load();
  return store;
}

void main() {
  final t1 = DateTime.utc(2026, 7, 1, 12);
  final t2 = DateTime.utc(2026, 7, 2, 12);
  final t3 = DateTime.utc(2026, 7, 3, 12);

  test('first sync uploads everything local', () async {
    final store = await freshStore();
    await store.addEntry(kind: EntryKind.win, text: 'shipped the thing');
    await store.addEntry(kind: EntryKind.receipt, text: 'they said it was good');

    final remote = FakeRemote();
    final report = await SyncEngine(store, remote).sync();

    expect(report.pushed, 2);
    expect(report.pulled, 0);
    expect(remote.rows.length, 2);
  });

  test('fresh device pulls everything remote', () async {
    final remote = FakeRemote();
    remote.rows['a'] = rowFor(entry('a', 'old win', t1));
    remote.rows['b'] = rowFor(entry('b', 'old receipt', t2));

    final store = await freshStore();
    final report = await SyncEngine(store, remote).sync();

    expect(report.pulled, 2);
    expect(store.entries.length, 2);
  });

  test('newer local edit wins and is pushed', () async {
    final remote = FakeRemote();
    remote.rows['a'] = rowFor(entry('a', 'stale text', t1));

    final store = await freshStore();
    store.applyRemoteEntry(entry('a', 'newer text', t2));
    await store.commitRemoteChanges();

    await SyncEngine(store, remote).sync();

    expect(store.entries.single.text, 'newer text');
    expect(remote.rows['a']!.data['text'], 'newer text');
  });

  test('newer remote edit wins and is pulled', () async {
    final remote = FakeRemote();
    remote.rows['a'] = rowFor(entry('a', 'newer remote', t2));

    final store = await freshStore();
    store.applyRemoteEntry(entry('a', 'stale local', t1));
    await store.commitRemoteChanges();

    final report = await SyncEngine(store, remote).sync();

    expect(report.pulled, 1);
    expect(store.entries.single.text, 'newer remote');
  });

  test('equal timestamps are left alone (same write)', () async {
    final remote = FakeRemote();
    remote.rows['a'] = rowFor(entry('a', 'same', t1));

    final store = await freshStore();
    store.applyRemoteEntry(entry('a', 'same', t1));
    await store.commitRemoteChanges();

    final report = await SyncEngine(store, remote).sync();
    expect(report.pushed, 0);
    expect(report.pulled, 0);
  });

  test('local delete pushes a tombstone', () async {
    final remote = FakeRemote();
    remote.rows['a'] = rowFor(entry('a', 'to be deleted', t1));

    final store = await freshStore();
    store.applyRemoteEntry(entry('a', 'to be deleted', t1));
    await store.commitRemoteChanges();
    await store.deleteEntry(store.entries.single);

    await SyncEngine(store, remote).sync();

    expect(remote.rows['a']!.deleted, isTrue);
    expect(store.entries, isEmpty);
  });

  test('remote tombstone removes the local entry', () async {
    final remote = FakeRemote();
    remote.rows['a'] =
        RemoteRow(id: 'a', data: const {}, updatedAt: t2, deleted: true);

    final store = await freshStore();
    store.applyRemoteEntry(entry('a', 'doomed', t1));
    await store.commitRemoteChanges();

    final report = await SyncEngine(store, remote).sync();

    expect(report.pulled, 1);
    expect(store.entries, isEmpty);
    expect(store.tombstones.containsKey('a'), isTrue);
  });

  test('edit after remote delete resurrects the entry', () async {
    final remote = FakeRemote();
    remote.rows['a'] =
        RemoteRow(id: 'a', data: const {}, updatedAt: t1, deleted: true);

    final store = await freshStore();
    store.applyRemoteEntry(entry('a', 'saved again', t2));
    await store.commitRemoteChanges();

    await SyncEngine(store, remote).sync();

    expect(store.entries.single.text, 'saved again');
    expect(remote.rows['a']!.deleted, isFalse);
    expect(remote.rows['a']!.data['text'], 'saved again');
  });

  test('remote save after local delete resurrects the entry', () async {
    final store = await freshStore();
    store.applyRemoteEntry(entry('a', 'first life', t1));
    await store.commitRemoteChanges();
    await store.deleteEntry(store.entries.single); // tombstone at "now" — but

    // force the tombstone into the past so the remote save postdates it
    store.tombstones['a'] = t1;

    final remote = FakeRemote();
    remote.rows['a'] = rowFor(entry('a', 'second life', t3));

    final report = await SyncEngine(store, remote).sync();

    expect(report.pulled, 1);
    expect(store.entries.single.text, 'second life');
    expect(store.tombstones.containsKey('a'), isFalse);
  });

  test('missing table reports and touches nothing', () async {
    final store = await freshStore();
    await store.addEntry(kind: EntryKind.win, text: 'stays local');

    final remote = FakeRemote()..missing = true;
    final report = await SyncEngine(store, remote).sync();

    expect(report.tableMissing, isTrue);
    expect(report.pushed, 0);
    expect(store.entries.length, 1);
  });

  test('two devices converge through the same remote', () async {
    final remote = FakeRemote();

    final phone = await freshStore();
    await phone.addEntry(kind: EntryKind.win, text: 'from the phone');
    await SyncEngine(phone, remote).sync();

    final laptop = await freshStore();
    await laptop.addEntry(kind: EntryKind.receipt, text: 'from the laptop');
    await SyncEngine(laptop, remote).sync();
    await SyncEngine(phone, remote).sync();

    expect(phone.entries.length, 2);
    expect(laptop.entries.length, 2);
    expect(
      phone.entries.map((e) => e.text).toSet(),
      laptop.entries.map((e) => e.text).toSet(),
    );
  });

  test('tombstones survive a store save/load round-trip', () async {
    final storage = InMemoryStorage();
    final store = EmberStore(storage);
    await store.load();
    await store.addEntry(kind: EntryKind.win, text: 'ephemeral');
    await store.deleteEntry(store.entries.single);

    final reloaded = EmberStore(storage);
    await reloaded.load();

    expect(reloaded.tombstones.length, 1);
    expect(reloaded.entries, isEmpty);
  });

  test('scraps sync in their own collection, away from embers', () async {
    final store = await freshStore();
    await store.addEntry(kind: EntryKind.win, text: 'an ember');
    await store.addScrap(
      board: ScrapBoard.journal,
      text: 'a seaside memory',
      paper: 2,
      stickers: [StickerPlace(code: 'emoji:🌼', x: 0.8, y: 0.1)],
    );

    final remote = FakeRemote();
    final report = await SyncEngine(store, remote).sync();

    expect(report.pushed, 2);
    expect(remote.rows.length, 1);
    expect(remote.scrapRows.length, 1);
    expect(remote.scrapRows.values.single.data['text'], 'a seaside memory');
    expect(remote.scrapRows.values.single.data['board'], 'journal');
  });

  test('two devices converge on scraps — stickers, papers, photos intact',
      () async {
    final remote = FakeRemote();

    final phone = await freshStore();
    await phone.addScrap(
      board: ScrapBoard.vision,
      text: 'mornings by a window',
      link: 'https://example.com/somewhere',
      photoPath: 'uid/abc.jpg',
      paper: 4,
      stickers: [StickerPlace(code: 'tape:1', x: 0.5, y: 0.02, size: 2)],
    );
    await SyncEngine(phone, remote).sync();

    final laptop = await freshStore();
    await SyncEngine(laptop, remote).sync();

    final s = laptop.scraps.single;
    expect(s.board, ScrapBoard.vision);
    expect(s.text, 'mornings by a window');
    expect(s.link, 'https://example.com/somewhere');
    expect(s.photoPath, 'uid/abc.jpg');
    expect(s.paper, 4);
    expect(s.stickers.single.code, 'tape:1');
    expect(s.stickers.single.size, 2);
  });

  test('scrap delete tombstones and propagates', () async {
    final remote = FakeRemote();

    final phone = await freshStore();
    await phone.addScrap(board: ScrapBoard.journal, text: 'fleeting');
    await SyncEngine(phone, remote).sync();

    final laptop = await freshStore();
    await SyncEngine(laptop, remote).sync();
    expect(laptop.scraps.length, 1);

    await phone.deleteScrap(phone.scraps.single);
    await SyncEngine(phone, remote).sync();
    await SyncEngine(laptop, remote).sync();

    expect(laptop.scraps, isEmpty);
    expect(remote.scrapRows.values.single.deleted, isTrue);
  });

  test('scraps and their tombstones survive a save/load round-trip',
      () async {
    final storage = InMemoryStorage();
    final store = EmberStore(storage);
    await store.load();
    await store.addScrap(
      board: ScrapBoard.journal,
      text: 'kept',
      stickers: [StickerPlace(code: 'emoji:🕯️', x: 0.1, y: 0.9, size: 0)],
    );
    await store.addScrap(board: ScrapBoard.vision, text: 'gone');
    await store.deleteScrap(
        store.scraps.firstWhere((s) => s.text == 'gone'));

    final reloaded = EmberStore(storage);
    await reloaded.load();

    expect(reloaded.scraps.length, 1);
    expect(reloaded.scraps.single.text, 'kept');
    expect(reloaded.scraps.single.stickers.single.code, 'emoji:🕯️');
    expect(reloaded.scrapTombstones.length, 1);
    expect(reloaded.boardScraps(ScrapBoard.vision), isEmpty);
  });
}
