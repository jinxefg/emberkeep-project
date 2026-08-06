import '../models/models.dart';

/// Resurfacing (Allysa, 2026-08): on open, quietly hand back one older ember
/// — "3 weeks ago you wrote…". Pure retrieval, no AI, no ranking magic. It's
/// stable within a calendar day so the card doesn't reshuffle on every
/// rebuild, and a fresh one turns up tomorrow.
class Resurfaced {
  const Resurfaced(this.entry, this.daysAgo);

  final Entry entry;
  final int daysAgo;
}

int _dayNumber(DateTime t) =>
    DateTime(t.year, t.month, t.day).millisecondsSinceEpoch ~/ 86400000;

int _ageDays(DateTime at, DateTime today) =>
    today.difference(DateTime(at.year, at.month, at.day)).inDays;

/// Pick one ember at least [minAgeDays] old from [live] (already-unsealed
/// embers only — the caller passes `store.live()`). Deterministic per day so
/// the surfaced ember is the same all day. Null when the keep is too young.
Resurfaced? resurface(
  List<Entry> live, {
  DateTime? now,
  int minAgeDays = 14,
}) {
  final t = now ?? DateTime.now();
  final today = DateTime(t.year, t.month, t.day);
  final pool = [
    for (final e in live)
      if (_ageDays(e.at, today) >= minAgeDays) e,
  ];
  if (pool.isEmpty) return null;
  // Sort by id for a stable order, then index by the day number: the same
  // ember surfaces all day, a different one tomorrow.
  pool.sort((a, b) => a.id.compareTo(b.id));
  final pick = pool[_dayNumber(t) % pool.length];
  return Resurfaced(pick, _ageDays(pick.at, today));
}

/// "5 days ago", "3 weeks ago", "a month ago", "2 years ago" — warm and
/// rough, the way you'd actually say it, never a precise stopwatch.
String agoLabel(int days) {
  if (days <= 1) return 'yesterday';
  if (days < 14) return '$days days ago';
  if (days < 30) return '${(days / 7).round()} weeks ago';
  if (days < 345) {
    final m = (days / 30).round();
    return m <= 1 ? 'a month ago' : '$m months ago';
  }
  final y = (days / 365).round();
  return y <= 1 ? 'a year ago' : '$y years ago';
}
