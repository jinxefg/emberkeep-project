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
    DateTime? sealedUntil,
    this.anchored = false,
  })  : updatedAt = updatedAt ?? at.toUtc(),
        sealedUntil = sealedUntil?.toUtc();

  final String id;
  EntryKind kind;
  String text;
  String? secondary;
  String? source;

  /// When it was logged (local) — drives the feed order and streaks.
  final DateTime at;

  /// Last edit (UTC) — future sync's LWW clock; harmless to carry now.
  DateTime updatedAt;

  /// Time-locked ember (Allysa, 2026-08): a note sealed for future-you.
  /// While this is in the future the ember is hidden everywhere — feed,
  /// Hearth, evidence, streaks — a kindness deposit you forget you made,
  /// stored UTC so a device's clock zone can't shift the unlock day.
  DateTime? sealedUntil;

  /// The one anchor ember — your home truth (Allysa, 2026-08). Lives on the
  /// entry itself so it rides the same sync rows; the store keeps exactly
  /// one anchored at a time.
  bool anchored;

  /// Still sealed as of [now]? (Compared in UTC.)
  bool sealedAt(DateTime now) =>
      sealedUntil != null && sealedUntil!.isAfter(now.toUtc());

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'text': text,
        if (secondary != null) 'secondary': secondary,
        if (source != null) 'source': source,
        'at': at.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        if (sealedUntil != null) 'sealedUntil': sealedUntil!.toIso8601String(),
        if (anchored) 'anchored': true,
      };

  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
        id: j['id'] as String,
        kind: entryKindFrom(j['kind'] as String?),
        text: j['text'] as String? ?? '',
        secondary: j['secondary'] as String?,
        source: j['source'] as String?,
        at: DateTime.parse(j['at'] as String),
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? ''),
        sealedUntil: DateTime.tryParse(j['sealedUntil'] as String? ?? ''),
        anchored: j['anchored'] == true,
      );
}

final _rand = Random();

String newId() {
  final t = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final r = _rand.nextInt(1 << 30).toRadixString(36);
  return '$t-$r';
}

/// The two scrapbook rooms (Allysa's spec, 2026-07-11): the Junk Journal is
/// for ANYTHING — a photo, a memory, a scrap with no win attached — and the
/// Vision Board is who she wants to be / how she wants to feel and live.
/// Fully separate rooms from each other and from the Hearth.
enum ScrapBoard { journal, vision }

ScrapBoard scrapBoardFrom(String? name) => ScrapBoard.values.firstWhere(
      (b) => b.name == name,
      orElse: () => ScrapBoard.journal,
    );

/// One sticker resting on a scrap: what it is and where it sits. `x`/`y`
/// are fractions of the scrap's face (0..1) so a sticker keeps its spot on
/// any screen. `code` is either `emoji:<char>` or `tape:<variant>` (a
/// painted washi strip). `size` is a small/medium/large step (0/1/2);
/// the tilt is seeded from the sticker's own placement, not stored.
class StickerPlace {
  StickerPlace({
    required this.code,
    required this.x,
    required this.y,
    this.size = 1,
  });

  final String code;
  double x;
  double y;
  int size;

  Map<String, dynamic> toJson() => {
        'code': code,
        'x': double.parse(x.toStringAsFixed(4)),
        'y': double.parse(y.toStringAsFixed(4)),
        'size': size,
      };

  factory StickerPlace.fromJson(Map<String, dynamic> j) => StickerPlace(
        code: j['code'] as String? ?? 'emoji:⭐',
        x: ((j['x'] as num?) ?? 0.5).toDouble().clamp(0.0, 1.0),
        y: ((j['y'] as num?) ?? 0.5).toDouble().clamp(0.0, 1.0),
        size: ((j['size'] as num?) ?? 1).toInt().clamp(0, 2),
      );
}

/// One scrapbook page piece. Everything is optional except the board it
/// lives on — a scrap can be a photo, a few words, a link, or any mix,
/// dressed on a chosen paper with stickers placed around it.
class Scrap {
  Scrap({
    required this.id,
    required this.board,
    this.text = '',
    this.link,
    this.photoPath,
    this.paper = 0,
    List<StickerPlace>? stickers,
    required this.at,
    DateTime? updatedAt,
  })  : stickers = stickers ?? [],
        updatedAt = updatedAt ?? at.toUtc();

  final String id;
  final ScrapBoard board;
  String text;
  String? link;

  /// Where the photo lives on the keep's cloud shelf (Supabase Storage),
  /// `<user id>/<scrap id>.jpg`. Null for photo-less scraps.
  String? photoPath;

  /// Which scrapbook paper dresses this scrap (index into the paper set).
  int paper;

  final List<StickerPlace> stickers;

  final DateTime at;
  DateTime updatedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'board': board.name,
        if (text.isNotEmpty) 'text': text,
        if (link != null) 'link': link,
        if (photoPath != null) 'photo': photoPath,
        'paper': paper,
        if (stickers.isNotEmpty)
          'stickers': [for (final s in stickers) s.toJson()],
        'at': at.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Scrap.fromJson(Map<String, dynamic> j) => Scrap(
        id: j['id'] as String,
        board: scrapBoardFrom(j['board'] as String?),
        text: j['text'] as String? ?? '',
        link: j['link'] as String?,
        photoPath: j['photo'] as String?,
        paper: ((j['paper'] as num?) ?? 0).toInt(),
        stickers: [
          for (final s in (j['stickers'] as List? ?? const []))
            StickerPlace.fromJson((s as Map).cast()),
        ],
        at: DateTime.parse(j['at'] as String),
        updatedAt: DateTime.tryParse(j['updatedAt'] as String? ?? ''),
      );
}
