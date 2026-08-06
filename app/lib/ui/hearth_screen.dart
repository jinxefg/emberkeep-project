import 'dart:math';

import 'package:flutter/material.dart';

import '../config.dart';
import '../export/case_file.dart';
import '../export/case_file_export.dart';
import '../models/models.dart';
import '../stats/stats.dart' as stats;
import '../store/store.dart';
import '../theme.dart';
import 'capture.dart';
import 'ember_fire.dart';
import 'embers_screen.dart' show dayLabel;

/// The Hearth — the record as a keepsake, not a report card (Allysa's
/// spec, 2026-07-11): scroll DOWN through time, newest on top fading into
/// the past, each ember its own warm card with the words front and
/// center. Stats stay but demoted to one quiet line — evidence over
/// metrics. Cards keep one cozy scrap shape but no two feel stamped out:
/// the ember's kind tints each card, a seeded tilt and corner set gives
/// each its own hand, longer entries simply breathe bigger.
class HearthScreen extends StatelessWidget {
  const HearthScreen({super.key, required this.store});

  final EmberStore store;

  @override
  Widget build(BuildContext context) {
    // Live embers only — a sealed note stays out of the keepsake until its
    // day comes.
    final entries = store.live(); // newest first — the store's order
    final evidence = store.evidence();
    final streak = stats.currentStreak(entries);
    final longest = stats.longestStreak(entries);
    final perDay = stats.entriesPerDay(entries);
    final year = DateTime.now().year;
    final daysThisYear =
        stats.activityDays(entries.where((e) => e.at.year == year)).length;

    final quiet = [
      '${entries.length} ${entries.length == 1 ? 'ember' : 'embers'} banked',
      if (daysThisYear > 0) '$daysThisYear days tended this year',
      if (longest > 1) 'longest fire $longest days',
    ].join(' · ');

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('The Hearth')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          _FireHero(streak: streak, quietLine: quiet),
          const SizedBox(height: 18),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Nothing kept yet — bank an ember and it lands here, '
                  'warm side up.',
                  textAlign: TextAlign.center,
                  style: metaTextStyle,
                ),
              ),
            ),
          ..._keepsake(context, entries),
          if (entries.isNotEmpty) ...[
            const SizedBox(height: 26),
            _MonthMark(label: 'beneath it all, the bed'),
            const SizedBox(height: 10),
            _CoalBed(perDay: perDay, daysThisYear: daysThisYear),
          ],
          if (evidence.isNotEmpty) ...[
            const SizedBox(height: 24),
            Center(
              child: OutlinedButton.icon(
                onPressed: () => printCaseFile(buildCaseFileHtml(evidence)),
                icon: const Icon(Icons.print_outlined, size: 18),
                label: const Text('Print your case file'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: EPalette.cream,
                  side: const BorderSide(color: EPalette.line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Center(
              child: Text(
                'Your wins and receipts, off the screen and in your hands.',
                textAlign: TextAlign.center,
                style: metaTextStyle,
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'No scores, no judgments. Just the keeping.',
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

  /// The scroll down through time: hearth cards, a quiet mark where the
  /// months turn, everything dimming gently with age.
  List<Widget> _keepsake(BuildContext context, List<Entry> entries) {
    final now = DateTime.now();
    final widgets = <Widget>[];
    String? lastMark;
    for (final e in entries) {
      final mark = hearthMonthLabel(e.at, now: now);
      final age = ageFade(e.at, now: now);
      if (mark != lastMark) {
        // The first mark is where "now" begins — today's month goes unsaid.
        if (lastMark != null || mark != hearthMonthLabel(now, now: now)) {
          widgets.add(Opacity(opacity: age, child: _MonthMark(label: mark)));
          widgets.add(const SizedBox(height: 10));
        }
        lastMark = mark;
      }
      widgets.add(Opacity(
        opacity: age,
        child: HearthCard(
          entry: e,
          onTap: () => showCaptureSheet(context, store, edit: e),
        ),
      ));
      widgets.add(const SizedBox(height: 14));
    }
    return widgets;
  }
}

/// "July", or "December 2025" once the scroll crosses into another year.
String hearthMonthLabel(DateTime at, {DateTime? now}) {
  const months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];
  final n = now ?? DateTime.now();
  final name = months[at.month - 1];
  return at.year == n.year ? name : '$name ${at.year}';
}

/// How much an ember dims with age: today reads full, half a year back
/// settles at the floor. A gesture, not a fog — everything stays legible.
double ageFade(DateTime at, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final days = DateTime(n.year, n.month, n.day)
      .difference(DateTime(at.year, at.month, at.day))
      .inDays;
  return 1.0 - 0.16 * (days.clamp(0, 180) / 180.0);
}

class _MonthMark extends StatelessWidget {
  const _MonthMark({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '·  $label  ·',
        style: metaTextStyle.copyWith(
          fontFamily: 'Lora',
          fontStyle: FontStyle.italic,
          fontSize: 13.5,
        ),
      ),
    );
  }
}

/// The fire itself leads — big, centered, breathing — with the streak as
/// a line of firelight under it and every number the screen holds demoted
/// to one quiet line beneath that.
class _FireHero extends StatelessWidget {
  const _FireHero({required this.streak, required this.quietLine});

  final int streak;
  final String quietLine;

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
                ? 'Yesterday always counts.'
                : 'Nothing banked is ever lost.',
            textAlign: TextAlign.center,
            style: metaTextStyle,
          ),
          const SizedBox(height: 4),
          Text(
            quietLine,
            textAlign: TextAlign.center,
            style: metaTextStyle.copyWith(
                fontSize: 11.5,
                color: EPalette.creamSoft.withValues(alpha: 0.75)),
          ),
        ],
      ),
    );
  }
}

/// One ember as a keepsake — a warm scrap in the scrapbook sense: same
/// cozy shape every time, but seeded per ember with its own tilt, its own
/// corners, its own paper flecks, and tinted by its kind. Words front and
/// center in serif; kind and day as a small caption underneath.
class HearthCard extends StatelessWidget {
  const HearthCard({super.key, required this.entry, this.onTap});

  final Entry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final k = entry.kind;
    final rnd = Random(entry.id.hashCode);
    final tilt = (rnd.nextDouble() * 2 - 1) * 0.014; // ≤ ~0.8°, a hand's rest
    Radius corner() => Radius.circular(10 + rnd.nextDouble() * 9);
    final shape = BorderRadius.only(
      topLeft: corner(),
      topRight: corner(),
      bottomRight: corner(),
      bottomLeft: corner(),
    );
    final textureSeed = rnd.nextInt(1 << 30);

    final main = (k == EntryKind.reframe || k == EntryKind.lesson)
        ? (entry.secondary ?? '')
        : entry.text;
    final mainSize = main.length <= 70
        ? 19.5
        : main.length <= 160
            ? 17.5
            : 16.0;

    return Transform.rotate(
      angle: tilt,
      child: Container(
        decoration: BoxDecoration(
          color: Color.lerp(EPalette.surface, kindColor(k), 0.07),
          borderRadius: shape,
          border: Border.all(
              color: Color.lerp(EPalette.line, kindColor(k), 0.22)!),
          boxShadow: [
            const BoxShadow(
                color: Color(0x40000000), blurRadius: 10, offset: Offset(0, 4)),
            BoxShadow(
                color: kindColor(k).withValues(alpha: 0.05), blurRadius: 16),
          ],
        ),
        child: ClipRRect(
          borderRadius: shape,
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                      painter: _ScrapTexturePainter(seed: textureSeed)),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: shape,
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (k == EntryKind.reframe) ...[
                          Text('the voice said: ${entry.text}',
                              style: criticTextStyle),
                          const SizedBox(height: 8),
                        ] else if (k == EntryKind.lesson) ...[
                          Text(entry.text, style: criticTextStyle),
                          const SizedBox(height: 8),
                        ],
                        Text(main,
                            style: entryTextStyle.copyWith(
                                fontSize: mainSize, height: 1.5)),
                        if (entry.source != null) ...[
                          const SizedBox(height: 8),
                          Text('— ${entry.source}',
                              style: metaTextStyle.copyWith(
                                  fontStyle: FontStyle.italic)),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: kindColor(k),
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color:
                                        kindColor(k).withValues(alpha: 0.5),
                                    blurRadius: 5,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${kindLabel(k)} · ${dayLabel(entry.at)}',
                              style: metaTextStyle.copyWith(fontSize: 12),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paper life: a few seeded flecks and hairline fibers, barely there —
/// enough that no two cards read stamped from one die.
class _ScrapTexturePainter extends CustomPainter {
  const _ScrapTexturePainter({required this.seed});

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(seed);
    final fleck = Paint();
    for (var i = 0; i < 14; i++) {
      final light = rnd.nextBool();
      fleck.color = light
          ? EPalette.cream.withValues(alpha: 0.020 + rnd.nextDouble() * 0.020)
          : Colors.black.withValues(alpha: 0.030 + rnd.nextDouble() * 0.030);
      canvas.drawCircle(
        Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
        0.6 + rnd.nextDouble() * 1.3,
        fleck,
      );
    }
    final fiber = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    for (var i = 0; i < 3; i++) {
      fiber.color =
          EPalette.cream.withValues(alpha: 0.015 + rnd.nextDouble() * 0.02);
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final a = rnd.nextDouble() * pi;
      final len = 8 + rnd.nextDouble() * 14;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + cos(a) * len, y + sin(a) * len),
        fiber,
      );
    }
  }

  @override
  bool shouldRepaint(_ScrapTexturePainter old) => old.seed != seed;
}

/// Twelve weeks of days as a bed of coals — kept from the Record, demoted
/// to the far end of the scroll: beneath every ember lies the bed. A day
/// with embers glows, and glows brighter the more it held.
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
