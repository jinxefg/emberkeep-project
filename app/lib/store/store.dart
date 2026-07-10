import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'storage.dart';

/// App state: one list of entries, newest first, persisted as one JSON doc.
class EmberStore extends ChangeNotifier {
  EmberStore(this._storage);

  final Storage _storage;

  final List<Entry> entries = [];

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
    await _persist();
    notifyListeners();
  }

  /// The bad-day evidence pile: receipts + wins, the collectors' case file.
  List<Entry> evidence() => entries
      .where((e) => e.kind == EntryKind.win || e.kind == EntryKind.receipt)
      .toList();

  static String? _clean(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}
