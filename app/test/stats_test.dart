import 'package:emberkeep/models/models.dart';
import 'package:emberkeep/stats/stats.dart';
import 'package:flutter_test/flutter_test.dart';

Entry _e(EntryKind kind, DateTime at) => Entry(
      id: newId(),
      kind: kind,
      text: 'x',
      secondary:
          (kind == EntryKind.reframe || kind == EntryKind.lesson) ? 'y' : null,
      at: at,
    );

void main() {
  final today = DateTime(2026, 7, 10);
  DateTime d(int daysAgo) => today.subtract(Duration(days: daysAgo));

  group('currentStreak', () {
    test('empty keep → 0', () {
      expect(currentStreak(const [], today: today), 0);
    });

    test('counts consecutive days ending today', () {
      final es = [_e(EntryKind.win, d(0)), _e(EntryKind.win, d(1)), _e(EntryKind.receipt, d(2))];
      expect(currentStreak(es, today: today), 3);
    });

    test('yesterday-grace: nothing today keeps the streak alive', () {
      final es = [_e(EntryKind.win, d(1)), _e(EntryKind.lesson, d(2))];
      expect(currentStreak(es, today: today), 2);
    });

    test('a full missed day ends the count (but never the record)', () {
      final es = [_e(EntryKind.win, d(2)), _e(EntryKind.win, d(3))];
      expect(currentStreak(es, today: today), 0);
    });

    test('every kind counts as tending the fire', () {
      for (final k in EntryKind.values) {
        expect(currentStreak([_e(k, d(0))], today: today), 1);
      }
    });

    test('multiple entries in one day count once', () {
      final es = [_e(EntryKind.win, d(0)), _e(EntryKind.receipt, d(0))];
      expect(currentStreak(es, today: today), 1);
    });
  });

  group('longestStreak', () {
    test('finds the best historical run', () {
      final es = [
        _e(EntryKind.win, d(0)),
        _e(EntryKind.win, d(10)),
        _e(EntryKind.win, d(11)),
        _e(EntryKind.win, d(12)),
        _e(EntryKind.win, d(13)),
      ];
      expect(longestStreak(es), 4);
    });
  });

  group('countsByKind', () {
    test('counts per pillar, optionally per year', () {
      final es = [
        _e(EntryKind.win, DateTime(2026, 1, 1)),
        _e(EntryKind.win, DateTime(2025, 6, 1)),
        _e(EntryKind.reframe, DateTime(2026, 2, 2)),
      ];
      final all = countsByKind(es);
      expect(all[EntryKind.win], 2);
      expect(all[EntryKind.reframe], 1);
      expect(all[EntryKind.lesson], 0);
      expect(countsByKind(es, year: 2026)[EntryKind.win], 1);
    });
  });

  group('entriesPerDay', () {
    test('buckets by calendar day, keyed at midnight', () {
      final es = [
        _e(EntryKind.win, DateTime(2026, 7, 10, 8, 30)),
        _e(EntryKind.receipt, DateTime(2026, 7, 10, 22, 5)),
        _e(EntryKind.lesson, DateTime(2026, 7, 8, 12)),
      ];
      final m = entriesPerDay(es);
      expect(m[DateTime(2026, 7, 10)], 2);
      expect(m[DateTime(2026, 7, 8)], 1);
      expect(m[DateTime(2026, 7, 9)], isNull);
      expect(m.length, 2);
    });

    test('empty keep → empty map', () {
      expect(entriesPerDay(const []), isEmpty);
    });
  });

  group('hasWinOn', () {
    test('only wins count for the daily prompt', () {
      final es = [_e(EntryKind.receipt, d(0)), _e(EntryKind.win, d(1))];
      expect(hasWinOn(es, today), isFalse);
      expect(hasWinOn(es, d(1)), isTrue);
    });
  });
}
