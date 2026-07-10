import 'package:flutter/material.dart';

import '../models/models.dart';
import '../stats/stats.dart';
import '../store/store.dart';
import '../theme.dart';
import 'capture.dart';
import 'ember_fire.dart';

/// The unified feed (Allysa: "lets try unified first") — every ember, one
/// fire, filterable by pillar but never split into silos.
class EmbersScreen extends StatefulWidget {
  const EmbersScreen({super.key, required this.store});

  final EmberStore store;

  @override
  State<EmbersScreen> createState() => _EmbersScreenState();
}

class _EmbersScreenState extends State<EmbersScreen> {
  EntryKind? _filter;

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final entries = _filter == null
        ? store.entries
        : store.entries.where((e) => e.kind == _filter).toList();
    final streak = currentStreak(store.entries);
    final promptToday = !hasWinOn(store.entries, DateTime.now());

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Emberkeep'),
        actions: [
          if (streak > 0)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Row(
                children: [
                  const EmberFire(size: 26),
                  const SizedBox(width: 4),
                  Text('$streak',
                      style: const TextStyle(
                          color: EPalette.glow,
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ],
      ),
      body: store.entries.isEmpty
          ? _EmptyKeep(store: store)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                if (promptToday) _PromptCard(store: store),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _filterChip(null, 'All'),
                      for (final k in EntryKind.values)
                        _filterChip(k, kindLabel(k)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (entries.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text('Nothing here yet.', style: metaTextStyle),
                    ),
                  ),
                for (final e in entries) ...[
                  EntryCard(
                    entry: e,
                    onTap: () =>
                        showCaptureSheet(context, store, edit: e),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
    );
  }

  Widget _filterChip(EntryKind? k, String label) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          label: Text(label),
          selected: _filter == k,
          selectedColor: (k == null ? EPalette.ember : kindColor(k))
              .withValues(alpha: 0.25),
          onSelected: (_) => setState(() => _filter = k),
        ),
      );
}

/// The daily nudge — the front door prompts a win (her spec). Shown until
/// today has one, then it quietly gets out of the way.
class _PromptCard extends StatelessWidget {
  const _PromptCard({required this.store});

  final EmberStore store;

  @override
  Widget build(BuildContext context) {
    // The one card that glows: the fire lives here, so its warmth bleeds
    // into the surface instead of sitting on a flat gray-brown tile.
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: EPalette.ember.withValues(alpha: 0.35)),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color.lerp(EPalette.surface, EPalette.emberDeep, 0.22)!,
            EPalette.surface,
          ],
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => showCaptureSheet(context, store),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const EmberFire(size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "What's one thing you did today?",
                    style: entryTextStyle.copyWith(fontSize: 16),
                  ),
                ),
                const Icon(Icons.chevron_right, color: EPalette.creamSoft),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyKeep extends StatelessWidget {
  const _EmptyKeep({required this.store});

  final EmberStore store;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const EmberFire(size: 62, color: EPalette.emberDeep),
            const SizedBox(height: 16),
            Text(
              'The keep is empty — for now.',
              textAlign: TextAlign.center,
              style: entryTextStyle.copyWith(fontSize: 19),
            ),
            const SizedBox(height: 8),
            const Text(
              'Start with one small thing you did today. '
              'It counts. That’s the whole point.',
              textAlign: TextAlign.center,
              style: TextStyle(color: EPalette.creamSoft, height: 1.4),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => showCaptureSheet(context, store),
              child: const Text('Bank the first ember'),
            ),
          ],
        ),
      ),
    );
  }
}

/// One ember in the feed. The reframers render their second half as the
/// headline — the answer outshines the critic, the lesson outshines the
/// failure. That's the product doing its job in the typography.
class EntryCard extends StatelessWidget {
  const EntryCard({super.key, required this.entry, this.onTap});

  final Entry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final k = entry.kind;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                  const SizedBox(width: 8),
                  Text(
                    kindLabel(k),
                    style: metaTextStyle.copyWith(
                      color: kindColor(k),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(dayLabel(entry.at), style: metaTextStyle),
                ],
              ),
              const SizedBox(height: 8),
              if (k == EntryKind.reframe || k == EntryKind.lesson) ...[
                Text(
                  k == EntryKind.reframe
                      ? 'the voice said: ${entry.text}'
                      : entry.text,
                  style: criticTextStyle,
                ),
                const SizedBox(height: 6),
                Text(entry.secondary ?? '', style: entryTextStyle),
              ] else ...[
                Text(entry.text, style: entryTextStyle),
                if (entry.source != null) ...[
                  const SizedBox(height: 6),
                  Text('— ${entry.source}',
                      style: metaTextStyle.copyWith(
                          fontStyle: FontStyle.italic)),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String dayLabel(DateTime at, {DateTime? today}) {
  final now = today ?? DateTime.now();
  final day = DateTime(at.year, at.month, at.day);
  final base = DateTime(now.year, now.month, now.day);
  final diff = base.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  final label = '${_months[at.month - 1]} ${at.day}';
  return at.year == now.year ? label : '$label, ${at.year}';
}
