/// The wire-level seam between the merge engine and whatever backend holds
/// the synced copy. Pure Dart so the engine is unit-testable with an
/// in-memory fake; `SupabaseRemote` is the real implementation.
library;

class RemoteRow {
  const RemoteRow({
    required this.id,
    required this.data,
    required this.updatedAt,
    this.deleted = false,
  });

  final String id;
  final Map<String, dynamic> data;

  /// Client-supplied logical timestamp (NOT a server write time) — both
  /// sides of a conflict compare the same clock domain.
  final DateTime updatedAt;

  final bool deleted;
}

/// The backend doesn't have the `ek_sync` table (yet). The shared project's
/// consolidation SQL hasn't been run; the service catches this and the
/// Account tab explains — embers stay safely local instead of "sync is
/// broken".
class MissingTableException implements Exception {
  const MissingTableException();

  @override
  String toString() => 'MissingTableException(ek_sync)';
}

/// Rows are scoped by collection — `entries` for embers, `scraps` for the
/// two scrapbook rooms — all in the one `ek_sync` table.
abstract class SyncRemote {
  Future<List<RemoteRow>> fetchRows(String collection);
  Future<void> upsertRows(String collection, List<RemoteRow> rows);
}
