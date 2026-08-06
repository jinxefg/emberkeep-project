import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'storage.dart';

/// App state: one list of entries, newest first, persisted as one JSON doc.
/// The two scrapbook rooms' scraps live alongside them in the same doc —
/// one keep, one file, one sync round.
class EmberStore extends ChangeNotifier {
  EmberStore(this._storage);

  final Storage _storage;

  final List<Entry> entries = [];

  /// Junk Journal + Vision Board pieces, newest first (each room filters
  /// by its own board).
  final List<Scrap> scraps = [];

  /// Deleted-entry tombstones (id → deletedAt, UTC). Sync needs deletions to
  /// out-argue the synced copy, so a delete leaves a dated marker instead of
  /// just vanishing. Tiny — ids and timestamps only, never the words.
  final Map<String, DateTime> tombstones = {};

  /// Same, for scraps.
  final Map<String, DateTime> scrapTombstones = {};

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
        scraps.addAll(
          (doc['scraps'] as List? ?? const [])
              .map((j) => Scrap.fromJson((j as Map).cast())),
        );
        ((doc['tombstones'] as Map?) ?? const {}).forEach((id, at) {
          final t = DateTime.tryParse('$at');
          if (t != null) tombstones['$id'] = t.toUtc();
        });
        ((doc['scrapTombstones'] as Map?) ?? const {}).forEach((id, at) {
          final t = DateTime.tryParse('$at');
          if (t != null) scrapTombstones['$id'] = t.toUtc();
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

  void _sort() {
    entries.sort((a, b) => b.at.compareTo(a.at));
    scraps.sort((a, b) => b.at.compareTo(a.at));
  }

  Future<void> _persist() async {
    await _storage.write(jsonEncode({
      'version': 1,
      'entries': [for (final e in entries) e.toJson()],
      if (scraps.isNotEmpty) 'scraps': [for (final s in scraps) s.toJson()],
      if (tombstones.isNotEmpty)
        'tombstones':
            tombstones.map((id, at) => MapEntry(id, at.toIso8601String())),
      if (scrapTombstones.isNotEmpty)
        'scrapTombstones': scrapTombstones
            .map((id, at) => MapEntry(id, at.toIso8601String())),
    }));
  }

  Future<Entry> addEntry({
    required EntryKind kind,
    required String text,
    String? secondary,
    String? source,
    DateTime? sealedUntil,
  }) async {
    final e = Entry(
      id: newId(),
      kind: kind,
      text: text.trim(),
      secondary: _clean(secondary),
      source: _clean(source),
      at: DateTime.now(),
      sealedUntil: sealedUntil,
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

  // ── Sealed / live embers (time-locked ember) ────────────────────────────
  // A sealed ember is written now but hidden until its date arrives. `live`
  // is everything the app should show right now; `sealed` is the closed
  // vault, exposed only as dates and counts — never the words.

  /// Every ember whose seal (if any) has already opened, as of [now].
  List<Entry> live([DateTime? now]) {
    final t = now ?? DateTime.now();
    return entries.where((e) => !e.sealedAt(t)).toList();
  }

  /// Still-sealed embers, soonest to open first. The UI shows the date and
  /// the count, never the text — that's the whole point of sealing it.
  List<Entry> sealed([DateTime? now]) {
    final t = now ?? DateTime.now();
    return entries.where((e) => e.sealedAt(t)).toList()
      ..sort((a, b) => a.sealedUntil!.compareTo(b.sealedUntil!));
  }

  /// The bad-day evidence pile: receipts + wins, the collectors' case file.
  /// Sealed embers stay out until they open.
  List<Entry> evidence([DateTime? now]) {
    final t = now ?? DateTime.now();
    return entries
        .where((e) =>
            (e.kind == EntryKind.win || e.kind == EntryKind.receipt) &&
            !e.sealedAt(t))
        .toList();
  }

  // ── Anchor ember ─────────────────────────────────────────────────────────
  // One ember pinned as your home truth. Stored as a flag on the entry so it
  // rides the sync rows; the store enforces "exactly one" and skips sealed
  // ones (an anchor you can't see yet isn't an anchor).

  /// The current anchor, or null. If a sync ever leaves two flagged, the
  /// most recently touched one wins so the view is never ambiguous.
  Entry? get anchor {
    final now = DateTime.now();
    final flagged =
        entries.where((e) => e.anchored && !e.sealedAt(now)).toList();
    if (flagged.isEmpty) return null;
    flagged.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return flagged.first;
  }

  /// Pin [e] as the one anchor, clearing any other. Touches updatedAt on
  /// every entry it changes so the flip propagates through sync.
  Future<void> setAnchor(Entry e) async {
    final now = DateTime.now().toUtc();
    for (final other in entries) {
      if (other.anchored && other.id != e.id) {
        other.anchored = false;
        other.updatedAt = now;
      }
    }
    if (!e.anchored) {
      e.anchored = true;
      e.updatedAt = now;
    }
    await _persist();
    notifyListeners();
  }

  Future<void> clearAnchor() async {
    final now = DateTime.now().toUtc();
    var changed = false;
    for (final e in entries) {
      if (e.anchored) {
        e.anchored = false;
        e.updatedAt = now;
        changed = true;
      }
    }
    if (changed) {
      await _persist();
      notifyListeners();
    }
  }

  // ── Scraps (Junk Journal + Vision Board) ─────────────────────────────────

  List<Scrap> boardScraps(ScrapBoard board) =>
      scraps.where((s) => s.board == board).toList();

  /// [id] may be pre-generated by the caller (the editor mints one early so
  /// a photo can upload under it before the scrap exists).
  Future<Scrap> addScrap({
    required ScrapBoard board,
    String? id,
    String text = '',
    String? link,
    String? photoPath,
    int paper = 0,
    List<StickerPlace>? stickers,
  }) async {
    final s = Scrap(
      id: id ?? newId(),
      board: board,
      text: text.trim(),
      link: _clean(link),
      photoPath: photoPath,
      paper: paper,
      stickers: stickers,
      at: DateTime.now(),
    );
    scraps.insert(0, s);
    await _persist();
    notifyListeners();
    return s;
  }

  Future<void> updateScrap(
    Scrap s, {
    required String text,
    String? link,
    String? photoPath,
    int? paper,
    List<StickerPlace>? stickers,
  }) async {
    s.text = text.trim();
    s.link = _clean(link);
    s.photoPath = photoPath;
    if (paper != null) s.paper = paper;
    if (stickers != null) {
      s.stickers
        ..clear()
        ..addAll(stickers);
    }
    s.updatedAt = DateTime.now().toUtc();
    await _persist();
    notifyListeners();
  }

  Future<void> deleteScrap(Scrap s) async {
    scraps.remove(s);
    scrapTombstones[s.id] = DateTime.now().toUtc();
    await _persist();
    notifyListeners();
  }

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

  /// Scrap twins of the entry hooks above — same rules, other collection.
  void applyRemoteScrap(Scrap s) {
    scrapTombstones.remove(s.id);
    final i = scraps.indexWhere((x) => x.id == s.id);
    if (i >= 0) {
      scraps[i] = s;
    } else {
      scraps.add(s);
    }
    _sort();
  }

  void applyRemoteScrapDelete(String id, DateTime deletedAt) {
    scraps.removeWhere((s) => s.id == id);
    final existing = scrapTombstones[id];
    if (existing == null || deletedAt.isAfter(existing)) {
      scrapTombstones[id] = deletedAt.toUtc();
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
