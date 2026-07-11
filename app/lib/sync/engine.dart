import '../models/models.dart';
import '../store/store.dart';
import 'remote.dart';

/// What one sync round did — surfaced on the Account screen.
class SyncReport {
  const SyncReport({this.pushed = 0, this.pulled = 0, this.tableMissing = false});

  final int pushed;
  final int pulled;

  /// True when the shared project has no `ek_sync` table yet (the
  /// consolidation SQL hasn't been run). Everything stayed local.
  final bool tableMissing;

  bool get changedAnything => pushed > 0 || pulled > 0;
}

/// One synced collection's local half: how the engine reads local state and
/// applies remote wins. Embers and scraps share every merge rule and differ
/// only here, so the engine stays a single copy of the logic.
abstract class SyncSide {
  String get collection;
  List<RemoteRow> localRows();
  Map<String, DateTime> get tombstones;
  void applyRemote(RemoteRow row);
  void applyRemoteDelete(String id, DateTime deletedAt);
}

class EntrySide implements SyncSide {
  EntrySide(this.store);

  final EmberStore store;

  @override
  String get collection => 'entries';

  @override
  List<RemoteRow> localRows() => [
        for (final e in store.entries)
          RemoteRow(id: e.id, data: e.toJson(), updatedAt: e.updatedAt),
      ];

  @override
  Map<String, DateTime> get tombstones => store.tombstones;

  @override
  void applyRemote(RemoteRow row) {
    final e = Entry.fromJson(row.data);
    // The row's updatedAt is authoritative — the payload's copy should
    // match, but the merge clock must be the one both sides compared.
    e.updatedAt = row.updatedAt;
    store.applyRemoteEntry(e);
  }

  @override
  void applyRemoteDelete(String id, DateTime deletedAt) =>
      store.applyRemoteDelete(id, deletedAt);
}

class ScrapSide implements SyncSide {
  ScrapSide(this.store);

  final EmberStore store;

  @override
  String get collection => 'scraps';

  @override
  List<RemoteRow> localRows() => [
        for (final s in store.scraps)
          RemoteRow(id: s.id, data: s.toJson(), updatedAt: s.updatedAt),
      ];

  @override
  Map<String, DateTime> get tombstones => store.scrapTombstones;

  @override
  void applyRemote(RemoteRow row) {
    final s = Scrap.fromJson(row.data);
    s.updatedAt = row.updatedAt;
    store.applyRemoteScrap(s);
  }

  @override
  void applyRemoteDelete(String id, DateTime deletedAt) =>
      store.applyRemoteScrapDelete(id, deletedAt);
}

/// Full-state merge sync. Every round pulls all remote rows per collection,
/// resolves each id, and pushes only the rows where the local copy won (or
/// the remote has never seen). Fine at keep scale — years of embers and
/// scraps are a few thousand short rows, one GET each — and it means there
/// is no cursor state that can drift or corrupt.
///
/// Resolution rules:
///  - last-write-wins on the client-supplied `updatedAt`. Equal timestamps
///    mean "same write" and are left alone.
///  - deletions: tombstones (id → deletedAt). A tombstone beats a row it
///    postdates; a row saved after the tombstone resurrects it.
class SyncEngine {
  SyncEngine(this.store, this.remote);

  final EmberStore store;
  final SyncRemote remote;

  Future<SyncReport> sync() async {
    var pushed = 0;
    var pulled = 0;
    for (final side in [EntrySide(store), ScrapSide(store)]) {
      List<RemoteRow> remoteRows;
      try {
        remoteRows = await remote.fetchRows(side.collection);
      } on MissingTableException {
        return const SyncReport(tableMissing: true);
      }
      final (p, q) = await _mergeSide(side, remoteRows);
      pushed += p;
      pulled += q;
    }

    if (pulled > 0) await store.commitRemoteChanges();
    return SyncReport(pushed: pushed, pulled: pulled);
  }

  Future<(int, int)> _mergeSide(
      SyncSide side, List<RemoteRow> remoteRows) async {
    var pulled = 0;
    final push = <RemoteRow>[];
    final localById = {for (final r in side.localRows()) r.id: r};
    final remoteIds = <String>{};

    for (final row in remoteRows) {
      remoteIds.add(row.id);
      final local = localById[row.id];
      final tomb = side.tombstones[row.id];

      if (row.deleted) {
        if (local != null && local.updatedAt.isAfter(row.updatedAt)) {
          push.add(local); // edited after the delete — resurrect
        } else if (local != null || tomb == null || row.updatedAt.isAfter(tomb)) {
          final hadRow = local != null;
          side.applyRemoteDelete(row.id, row.updatedAt);
          if (hadRow) pulled++;
        }
      } else if (tomb != null) {
        if (tomb.isAfter(row.updatedAt)) {
          // Our delete postdates their copy — push the tombstone.
          push.add(RemoteRow(
            id: row.id,
            data: const {},
            updatedAt: tomb,
            deleted: true,
          ));
        } else {
          side.applyRemote(row); // saved after our delete
          pulled++;
        }
      } else if (local == null) {
        side.applyRemote(row);
        pulled++;
      } else if (local.updatedAt.isAfter(row.updatedAt)) {
        push.add(local);
      } else if (row.updatedAt.isAfter(local.updatedAt)) {
        side.applyRemote(row);
        pulled++;
      }
    }

    // Anything the remote has never seen: rows and tombstones alike.
    for (final r in side.localRows()) {
      if (!remoteIds.contains(r.id)) push.add(r);
    }
    side.tombstones.forEach((id, at) {
      if (!remoteIds.contains(id)) {
        push.add(RemoteRow(id: id, data: const {}, updatedAt: at, deleted: true));
      }
    });

    if (push.isNotEmpty) await remote.upsertRows(side.collection, push);
    return (push.length, pulled);
  }
}
