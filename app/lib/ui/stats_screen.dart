import 'package:flutter/material.dart';

import '../config.dart';
import '../models/models.dart';
import '../stats/stats.dart' as stats;
import '../store/store.dart';
import '../theme.dart';
import 'ember_fire.dart';

/// Quiet numbers — the record, not a report card. No badges in v0 and no
/// judgment anywhere: a low week is not evidence of anything.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.store});

  final EmberStore store;

  @override
  Widget build(BuildContext context) {
    final entries = store.entries;
    final streak = stats.currentStreak(entries);
    final longest = stats.longestStreak(entries);
    final counts = stats.countsByKind(entries);
    final year = DateTime.now().year;
    final daysThisYear = stats
        .activityDays(entries.where((e) => e.at.year == year))
        .length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('The record')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  const EmberFire(size: 44),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          streak > 0
                              ? '$streak-day fire'
                              : 'The embers keep.',
                          style: entryTextStyle.copyWith(
                              fontSize: 21, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          streak > 0
                              ? 'Yesterday always counts. Longest: '
                                  '$longest days.'
                              : 'Nothing banked is ever lost. '
                                  'Longest fire: $longest days.',
                          style: metaTextStyle,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${entries.length} embers banked',
                      style: entryTextStyle.copyWith(
                          fontSize: 19, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  for (final k in EntryKind.values) ...[
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: kindColor(k),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(_plural(k),
                              style: const TextStyle(
                                  color: EPalette.cream)),
                        ),
                        Text('${counts[k]}',
                            style: const TextStyle(
                                color: EPalette.creamSoft)),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Days tended this year',
                        style: entryTextStyle.copyWith(fontSize: 16)),
                  ),
                  Text('$daysThisYear',
                      style: entryTextStyle.copyWith(
                          fontSize: 21, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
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

  String _plural(EntryKind k) => switch (k) {
        EntryKind.win => 'Small wins',
        EntryKind.receipt => 'Receipts',
        EntryKind.reframe => 'Voices answered',
        EntryKind.lesson => 'Lessons taken',
      };
}
