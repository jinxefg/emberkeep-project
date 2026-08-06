import 'package:flutter/material.dart';

import '../keep/resurface.dart';
import '../models/models.dart';
import '../stats/stats.dart';
import '../store/store.dart';
import '../theme.dart';
import 'capture.dart';
import 'ember_fire.dart';
import 'sealed_shelf.dart';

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

  /// Session-only dismissals for the quiet surfacing cards — closing one
  /// shouldn't scrub anything from the keep, just from this glance.
  bool _hideResurface = false;
  final Set<String> _dismissedArrivals = {};

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final now = DateTime.now();
    final live = store.live(now);
    final entries =
        _filter == null ? live : live.where((e) => e.kind == _filter).toList();
    final streak = currentStreak(live);
    final promptToday = !hasWinOn(live, now);
    final sealedList = store.sealed(now);

    // Sealed notes that opened in the last week — future-you, meet past-you.
    final arrivals = [
      for (final e in store.entries)
        if (e.sealedUntil != null &&
            !e.sealedAt(now) &&
            now.toUtc().difference(e.sealedUntil!).inDays < 7 &&
            !_dismissedArrivals.contains(e.id))
          e,
    ]..sort((a, b) => b.sealedUntil!.compareTo(a.sealedUntil!));

    final anchor = store.anchor;
    final surfaced =
        (_filter == null && !_hideResurface) ? resurface(live, now: now) : null;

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
      body: (live.isEmpty && sealedList.isEmpty)
          ? _EmptyKeep(store: store)
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                if (_filter == null) ...[
                  for (final e in arrivals) ...[
                    _ArrivalCard(
                      entry: e,
                      onOpen: () => showCaptureSheet(context, store, edit: e),
                      onDismiss: () =>
                          setState(() => _dismissedArrivals.add(e.id)),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (anchor != null) ...[
                    _AnchorCard(
                      entry: anchor,
                      onTap: () =>
                          showCaptureSheet(context, store, edit: anchor),
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (surfaced != null) ...[
                    _ResurfaceCard(
                      surfaced: surfaced,
                      onTap: () => showCaptureSheet(context, store,
                          edit: surfaced.entry),
                      onDismiss: () => setState(() => _hideResurface = true),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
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
                if (_filter == null && sealedList.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SealedShelfLine(
                    sealed: sealedList,
                    onTap: () => showSealedShelf(context, sealedList),
                  ),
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

/// The line the feed leads with for an ember: the answer for the reframers,
/// the words themselves for the collectors.
String emberHeadline(Entry e) =>
    (e.kind == EntryKind.reframe || e.kind == EntryKind.lesson)
        ? (e.secondary ?? e.text)
        : e.text;

/// The unlocked time-lock: a note past-you sealed, arriving on its day.
class _ArrivalCard extends StatelessWidget {
  const _ArrivalCard({
    required this.entry,
    required this.onOpen,
    required this.onDismiss,
  });

  final Entry entry;
  final VoidCallback onOpen;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: EPalette.glow.withValues(alpha: 0.5)),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(EPalette.surface, EPalette.glow, 0.16)!,
            EPalette.surface,
          ],
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lock_open, size: 16, color: EPalette.glow),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'A note you sealed for today',
                        style: TextStyle(
                            color: EPalette.glow,
                            fontSize: 13,
                            fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close,
                          size: 16, color: EPalette.creamSoft),
                      onPressed: onDismiss,
                      tooltip: 'Dismiss',
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(emberHeadline(entry),
                      style: entryTextStyle.copyWith(fontSize: 16.5)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The anchor ember — your home truth, pinned to the top.
class _AnchorCard extends StatelessWidget {
  const _AnchorCard({required this.entry, required this.onTap});

  final Entry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                children: const [
                  Icon(Icons.anchor, size: 15, color: EPalette.glow),
                  SizedBox(width: 8),
                  Text('Your anchor',
                      style: TextStyle(
                          color: EPalette.glow,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.3)),
                ],
              ),
              const SizedBox(height: 8),
              Text(emberHeadline(entry),
                  style: entryTextStyle.copyWith(fontSize: 17)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Resurfacing — one older ember handed back quietly, "3 weeks ago you
/// wrote…". Pure retrieval; dismissible for the session.
class _ResurfaceCard extends StatelessWidget {
  const _ResurfaceCard({
    required this.surfaced,
    required this.onTap,
    required this.onDismiss,
  });

  final Resurfaced surfaced;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.history_toggle_off,
                      size: 15, color: EPalette.creamSoft),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('${agoLabel(surfaced.daysAgo)} you wrote',
                        style: metaTextStyle.copyWith(
                            fontStyle: FontStyle.italic, fontSize: 12.5)),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close,
                        size: 16, color: EPalette.creamSoft),
                    onPressed: onDismiss,
                    tooltip: 'Dismiss',
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(emberHeadline(surfaced.entry),
                    style: entryTextStyle.copyWith(fontSize: 16.5)),
              ),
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
