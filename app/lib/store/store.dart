import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'storage.dart';

/// App state: one list of entries, newest first, persisted as one JSON doc.
class EmberStore extends ChangeNotifier {
  EmberStore(this._storage);

  final Storage _storage;

  final List<Entry> entries = [];

  /// Deleted-entry tombstones (id → deletedAt, UTC). Sync needs deletions to
  /// out-argue the synced copy, so a delete leaves a dated marker instead of
  /// just vanishing. Tiny — ids and timestamps only, never the words.
  final Map<String, DateTime> tombstones = {};

  bool _loaded = false;
  bool get loaded => _loaded;

  Future<void> load() async {
    final raw = await _storage.read();
    if (raw != null) {
      try {
        final doc = jsonDecode(raw) as Map<String, dynamic>;
        entries.addAll(
          (doc['entries'] as List? ?? const [])
              .map((j) => Entry.fromJson((j as Map).cast())),
        );
        ((doc['tombstones'] as Map?) ?? const {}).forEach((id, at) {
          final t = DateTime.tryParse('$at');
          if (t != null) tombstones['$id'] = t.toUtc();
        });
        _sort();
      } catch (e) {
        // A corrupt document shouldn't brick the app; start empty and the
        // next save rewrites it. The old doc survives until then.
        debugPrint('emberkeep: failed to load store: $e');
      }
    }
    _loaded = true;
    notifyListeners();
  }

  void _sort() => entries.sort((a, b) => b.at.compareTo(a.at));

  Future<void> _persist() async {
    await _storage.write(jsonEncode({
      'version': 1,
      'entries': [for (final e in entries) e.toJson()],
      if (tombstones.isNotEmpty)
        'tombstones':
            tombstones.map((id, at) => MapEntry(id, at.toIso8601String())),
    }));
  }

  Future<Entry> addEntry({
    required EntryKind kind,
    required String text,
    String? secondary,
    String? source,
  }) async {
    final e = Entry(
      id: newId(),
      kind: kind,
      text: text.trim(),
      secondary: _clean(secondary),
      source: _clean(source),
      at: DateTime.now(),
    );
    entries.insert(0, e);
    await _persist();
    notifyListeners();
    return e;
  }

  Future<void> updateEntry(
    Entry e, {
    required String text,
    String? secondary,
    String? source,
  }) async {
    e.text = text.trim();
    e.secondary = _clean(secondary);
    e.source = _clean(source);
    e.updatedAt = DateTime.now().toUtc();
    await _persist();
    notifyListeners();
  }

  Future<void> deleteEntry(Entry e) async {
    entries.remove(e);
    tombstones[e.id] = DateTime.now().toUtc();
    await _persist();
    notifyListeners();
  }

  /// The bad-day evidence pile: receipts + wins, the collectors' case file.
  List<Entry> evidence() => entries
      .where((e) => e.kind == EntryKind.win || e.kind == EntryKind.receipt)
      .toList();

  // ── Sync engine surface ──────────────────────────────────────────────────
  // Batch mutations applied while merging the remote copy. None of these
  // persist or notify on their own; the engine calls [commitRemoteChanges]
  // once at the end of a round that pulled anything.

  /// Insert or replace an entry with the remote copy; clears any tombstone
  /// (a save that postdates a delete resurrects the ember).
  void applyRemoteEntry(Entry e) {
    tombstones.remove(e.id);
    final i = entries.indexWhere((x) => x.id == e.id);
    if (i >= 0) {
      entries[i] = e;
    } else {
      entries.add(e);
    }
    _sort();
  }

  /// Honor a remote deletion (or record its tombstone for an entry this
  /// device never had).
  void applyRemoteDelete(String id, DateTime deletedAt) {
    entries.removeWhere((e) => e.id == id);
    final existing = tombstones[id];
    if (existing == null || deletedAt.isAfter(existing)) {
      tombstones[id] = deletedAt.toUtc();
    }
  }

  Future<void> commitRemoteChanges() async {
    await _persist();
    notifyListeners();
  }

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}
