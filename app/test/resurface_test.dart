import 'package:emberkeep/keep/resurface.dart';
import 'package:emberkeep/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

Entry _e(String id, DateTime at) =>
    Entry(id: id, kind: EntryKind.win, text: id, at: at);

void main() {
  final now = DateTime(2026, 8, 6);

  test('returns null when every ember is too young', () {
    final live = [
      _e('a', now.subtract(const Duration(days: 3))),
      _e('b', now.subtract(const Duration(days: 10))),
    ];
    expect(resurface(live, now: now), isNull);
  });

  test('surfaces only embers past the min age, with the right age', () {
    final old = _e('old', now.subtract(const Duration(days: 40)));
    final young = _e('young', now.subtract(const Duration(days: 2)));
    final r = resurface([young, old], now: now);
    expect(r, isNotNull);
    expect(r!.entry.id, 'old');
    expect(r.daysAgo, 40);
  });

  test('is stable within a single day', () {
    final pool = [
      for (var i = 0; i < 6; i++)
        _e('e$i', now.subtract(Duration(days: 30 + i))),
    ];
    final a = resurface(pool, now: now);
    final b = resurface(pool, now: now);
    expect(a!.entry.id, b!.entry.id);
  });

  test('agoLabel reads warm and rough', () {
    expect(agoLabel(1), 'yesterday');
    expect(agoLabel(5), '5 days ago');
    expect(agoLabel(21), '3 weeks ago');
    expect(agoLabel(30), 'a month ago');
    expect(agoLabel(60), '2 months ago');
    expect(agoLabel(400), 'a year ago');
  });
}
