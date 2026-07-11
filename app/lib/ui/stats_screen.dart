import 'package:flutter/material.dart';

import '../config.dart';
import '../models/models.dart';
import '../stats/stats.dart' as stats;
import '../store/store.dart';
import '../theme.dart';
import 'ember_fire.dart';

/// The record, not a report card. No badges in v0 and no judgment
/// anywhere: a low week is not evidence of anything. The centerpiece is
/// the coal bed — twelve weeks of days, each day tended glowing as a
/// coal, because that's what the record IS here: banked warmth, not a
/// score.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.store});

  final EmberStore store;

  @override
  Widget build(BuildContext context) {
    final entries = store.entries;
    final streak = stats.currentStreak(entries);
    final longest = stats.longestStreak(entries);
    final counts = stats.countsByKind(entries);
    final perDay = stats.entriesPerDay(entries);
    final year = DateTime.now().year;
    final daysThisYear = stats
        .activityDays(entries.where((e) => e.at.year == year))
        .length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('The record')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          _FireHero(streak: streak, longest: longest),
          const SizedBox(height: 14),
          _CoalBed(perDay: perDay, daysThisYear: daysThisYear),
          const SizedBox(height: 10),
          _EmberCounts(total: entries.length, counts: counts),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'No scores, no judgments. Just the record.',
              style: metaTextStyle,
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(appBuild,
                style: metaTextStyle.copyWith(
                    fontSize: 10.5,
                    color: EPalette.creamSoft.withValues(alpha: 0.5))),
          ),
        ],
      ),
    );
  }
}

/// The fire itself leads — big, centered, breathing — with the streak as
/// a line of firelight under it, not a metric in a box.
class _FireHero extends StatelessWidget {
  const _FireHero({required this.streak, required this.longest});

  final int streak;
  final int longest;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, 0.1),
          radius: 1.0,
          colors: [Color(0x2EE08850), Color(0x00E08850)],
        ),
      ),
      child: Column(
        children: [
          const EmberFire(size: 68),
          const SizedBox(height: 12),
          Text(
            streak > 0 ? '$streak-day fire' : 'The embers keep.',
            textAlign: TextAlign.center,
            style: entryTextStyle.copyWith(
                fontSize: 28, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            streak > 0
                ? 'Yesterday always counts · longest fire $longest days'
                : 'Nothing banked is ever lost · longest fire $longest days',
            textAlign: TextAlign.center,
            style: metaTextStyle,
          ),
        ],
      ),
    );
  }
}

/// Twelve weeks of days as a bed of coals — a day with embers glows, and
/// glows brighter the more it held. Monday-topped columns, this week on
/// the right. Days that haven't happened yet simply aren't drawn.
class _CoalBed extends StatelessWidget {
  const _CoalBed({required this.perDay, required this.daysThisYear});

  final Map<DateTime, int> perDay;
  final int daysThisYear;

  static const _weeks = 12;
  static const _gap = 3.0;

  Color _coalColor(int count) => switch (count) {
        0 => EPalette.surfaceHigh,
        1 => EPalette.emberDeep,
        2 => EPalette.ember,
        _ => EPalette.glow,
      };

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Monday of the current week; day arithmetic via the constructor so
    // DST shifts can't smear a day into its neighbor.
    final thisMonday =
        DateTime(today.year, today.month, today.day - (today.weekday - 1));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('The bed',
                      style: entryTextStyle.copyWith(
                          fontSize: 19, fontWeight: FontWeight.w600)),
                ),
                Text('$daysThisYear days tended this year',
                    style: metaTextStyle),
              ],
            ),
            const SizedBox(height: 14),
            LayoutBuilder(builder: (context, box) {
              final cell = ((box.maxWidth - _gap * (_weeks - 1)) / _weeks)
                  .clamp(8.0, 18.0);
              return Column(
                children: [
                  for (var row = 0; row < 7; row++) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var week = 0; week < _weeks; week++) ...[
                          _coal(
                            DateTime(
                                thisMonday.year,
                                thisMonday.month,
                                thisMonday.day -
                                    7 * (_weeks - 1 - week) +
                                    row),
                            today,
                            cell,
                          ),
                          if (week < _weeks - 1) const SizedBox(width: _gap),
                        ],
                      ],
                    ),
                    if (row < 6) const SizedBox(height: _gap),
                  ],
                ],
              );
            }),
            const SizedBox(height: 14),
            Row(
              children: [
                const Text('twelve weeks · a coal for every day tended',
                    style: metaTextStyle),
                const Spacer(),
                for (final c in const [1, 2, 3]) ...[
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(left: 3),
                    decoration: BoxDecoration(
                      color: _coalColor(c),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _coal(DateTime day, DateTime today, double size) {
    if (day.isAfter(today)) {
      // Not yet — hold the spot, draw nothing.
      return SizedBox(width: size, height: size);
    }
    final count = perDay[day] ?? 0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _coalColor(count),
        borderRadius: BorderRadius.circular(3.5),
        boxShadow: count >= 2
            ? [
                BoxShadow(
                  color: _coalColor(count).withValues(alpha: 0.45),
                  blurRadius: 6,
                ),
              ]
            : null,
      ),
    );
  }
}

/// What the keep holds: one total, one warm bar showing the fire's
/// makeup, and the four kinds with their embers.
class _EmberCounts extends StatelessWidget {
  const _EmberCounts({required this.total, required this.counts});

  final int total;
  final Map<EntryKind, int> counts;

  @override
  Widget build(BuildContext context) {
    final kindsWithEmbers =
        EntryKind.values.where((k) => (counts[k] ?? 0) > 0).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text('$total',
                    style: entryTextStyle.copyWith(
                        fontSize: 34,
                        fontWeight: FontWeight.w600,
                        color: EPalette.glow)),
                const SizedBox(width: 10),
                Text(total == 1 ? 'ember banked' : 'embers banked',
                    style: entryTextStyle.copyWith(fontSize: 17)),
              ],
            ),
            if (total > 0) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Row(
                  children: [
                    for (final k in kindsWithEmbers)
                      Expanded(
                        flex: counts[k]!,
                        child: Container(height: 10, color: kindColor(k)),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            for (final k in EntryKind.values) ...[
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: kindColor(k),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: kindColor(k).withValues(alpha: 0.5),
                          blurRadius: 5,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(_plural(k),
                        style: const TextStyle(color: EPalette.cream)),
                  ),
                  Text('${counts[k]}',
                      style: const TextStyle(color: EPalette.creamSoft)),
                ],
              ),
              if (k != EntryKind.values.last) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  String _plural(EntryKind k) => switch (k) {
        EntryKind.win => 'Small wins',
        EntryKind.receipt => 'Receipts',
        EntryKind.reframe => 'Voices answered',
        EntryKind.lesson => 'Lessons taken',
      };
}
