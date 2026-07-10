import 'dart:math';

/// The four pillars, one data model. Every entry in the keep is one of these:
/// the two collectors build the case, the two reframers build the skill.
enum EntryKind {
  /// Small Wins — one thing you did today, however small.
  win,

  /// Receipts — evidence: a compliment, a hard thing you did, a proud moment.
  receipt,

  /// Kind Voice — what the critic said, answered like you'd answer a friend.
  reframe,

  /// Lessons Learned — what a failure cost you, and what it bought you.
  lesson,
}

EntryKind entryKindFrom(String? name) => EntryKind.values.firstWhere(
      (k) => k.name == name,
      orElse: () => EntryKind.win,
    );

/// One ember. `text` is the primary line; the two-part reframer kinds carry
/// their second half in `secondary` (the answer to the critic, the lesson a
/// failure taught). `source` is receipt provenance — who said it, where it
/// came from. Every word is the user's own; the app never writes any of this.
class Entry {
  Entry({
    required this.id,
    required this.kind,
    required this.text,
    this.secondary,
    this.source,
    required this.at,
    DateTime? updatedAt,
  }) : updatedAt = updatedAt ?? at.toUtc();

  final String id;
  EntryKind kind;
  String text;
  String? secondary;
  String? source;

  /// When it was logged (local) — drives the feed order and streaks.
  final DateTime at;

  /// Last edit (UTC) — future sync's LWW clock; harmless to carry now.
  DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'text': text,
        if (secondary != null) 'secondary': secondary,
        if (source != null) 'source': source,
        'at': at.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
        id: j['id'] as String,
        kind: entryKindFrom(j['kind'] as String?),
        text: j['text'] as String? ?? '',
        secondary: j['secondary'] as String?,
        source: j['source'] as String?,
        at: DateTime.parse(j['at'] as String),
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? ''),
      );
}

final _rand = Random();

String newId() {
  final t = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final r = _rand.nextInt(1 << 30).toRadixString(36);
  return '$t-$r';
}
