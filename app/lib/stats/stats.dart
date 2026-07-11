/// Streaks and counts, derived purely from the entries themselves.
/// No stored counters — the keep is the only source of truth.
///
/// Streak grace is a product rule, not a nicety: a missed day must never
/// read as evidence of failure (that would invert the whole app). Yesterday
/// still counts, and the UI never says "broken" — the embers stay banked.
library;

import '../models/models.dart';

DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

/// Days with any entry — logging anything counts as tending the fire.
Set<DateTime> activityDays(Iterable<Entry> entries) =>
    {for (final e in entries) _dayOf(e.at)};

/// Consecutive-day streak ending today or yesterday (yesterday still
/// counts: a quiet day isn't a cold one until a full day has passed).
int currentStreak(Iterable<Entry> entries, {DateTime? today}) {
  final days = activityDays(entries);
  if (days.isEmpty) return 0;
  var cursor = _dayOf(today ?? DateTime.now());
  if (!days.contains(cursor)) {
    cursor = cursor.subtract(const Duration(days: 1));
    if (!days.contains(cursor)) return 0;
  }
  var streak = 0;
  while (days.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

int longestStreak(Iterable<Entry> entries) {
  final days = activityDays(entries).toList()..sort();
  var best = 0, run = 0;
  DateTime? prev;
  for (final d in days) {
    run = (prev != null && d.difference(prev).inDays == 1) ? run + 1 : 1;
    if (run > best) best = run;
    prev = d;
  }
  return best;
}

Map<EntryKind, int> countsByKind(Iterable<Entry> entries, {int? year}) {
  final counts = {for (final k in EntryKind.values) k: 0};
  for (final e in entries) {
    if (year != null && e.at.year != year) continue;
    counts[e.kind] = counts[e.kind]! + 1;
  }
  return counts;
}

/// Entries logged per day — fuel for the coal-bed calendar on The Record.
Map<DateTime, int> entriesPerDay(Iterable<Entry> entries) {
  final m = <DateTime, int>{};
  for (final e in entries) {
    final d = _dayOf(e.at);
    m[d] = (m[d] ?? 0) + 1;
  }
  return m;
}

/// Whether a win was logged on [day] — hides the daily prompt once answered.
bool hasWinOn(Iterable<Entry> entries, DateTime day) {
  final d = _dayOf(day);
  return entries.any((e) => e.kind == EntryKind.win && _dayOf(e.at) == d);
}
