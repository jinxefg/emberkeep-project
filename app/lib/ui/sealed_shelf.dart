import 'package:flutter/material.dart';

import '../models/models.dart';
import '../theme.dart';

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// A sealed ember's open day, in local time — the ONLY thing the vault ever
/// shows. Never the words: that's the whole point of sealing it.
String sealOpenLabel(DateTime sealedUntilUtc) {
  final d = sealedUntilUtc.toLocal();
  final base = '${_months[d.month - 1]} ${d.day}';
  return d.year == DateTime.now().year ? base : '$base, ${d.year}';
}

/// The quiet line at the foot of the feed: how many notes are sealed, and
/// when the next one opens. Tapping opens the vault list (dates only).
class SealedShelfLine extends StatelessWidget {
  const SealedShelfLine({super.key, required this.sealed, required this.onTap});

  final List<Entry> sealed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = sealed.length;
    final next = sealed.first.sealedUntil!; // soonest — store sorts ascending
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.lock_outline, size: 15, color: EPalette.creamSoft),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$n ${n == 1 ? 'note' : 'notes'} sealed for later · '
                  'next opens ${sealOpenLabel(next)}',
                  style: metaTextStyle.copyWith(fontStyle: FontStyle.italic),
                ),
              ),
              const Icon(Icons.chevron_right,
                  size: 16, color: EPalette.creamSoft),
            ],
          ),
        ),
      ),
    );
  }
}

/// The vault: still-sealed notes as a list of open-dates. Deliberately spare
/// — a kindness you forget you made, revealed only by its day.
void showSealedShelf(BuildContext context, List<Entry> sealed) {
  showModalBottomSheet(
    context: context,
    backgroundColor: EPalette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: const [
                Icon(Icons.lock_clock_outlined, size: 20, color: EPalette.glow),
                SizedBox(width: 10),
                Text('Sealed for later',
                    style: TextStyle(
                        fontFamily: 'Lora',
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: EPalette.cream)),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Notes you sealed for future-you. They open on their day — '
              'no peeking, that’s the gift.',
              style: TextStyle(color: EPalette.creamSoft, height: 1.4),
            ),
            const SizedBox(height: 16),
            for (final e in sealed) ...[
              Row(
                children: [
                  const Icon(Icons.circle, size: 7, color: EPalette.glow),
                  const SizedBox(width: 10),
                  Text('Opens ${sealOpenLabel(e.sealedUntil!)}',
                      style: entryTextStyle.copyWith(fontSize: 16)),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    ),
  );
}
