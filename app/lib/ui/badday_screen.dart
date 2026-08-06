import 'dart:math';

import 'package:flutter/material.dart';

import '../models/models.dart';
import '../store/store.dart';
import '../theme.dart';
import 'capture.dart';
import 'ember_fire.dart';
import 'embers_screen.dart';

/// Bad-day mode — the reading mode the whole app exists for. It leads with
/// the reframe (Allysa's call): first answer the thing crushing you *right
/// now*, then get handed the evidence, one ember at a time, all in your own
/// words. Calm and deliberately slow; nothing here generates encouragement
/// at you — it only hands back what you banked.
class BadDayScreen extends StatefulWidget {
  const BadDayScreen({super.key, required this.store});

  final EmberStore store;

  @override
  State<BadDayScreen> createState() => _BadDayScreenState();
}

enum _Step { landing, voice, evidence, close }

class _BadDayScreenState extends State<BadDayScreen> {
  _Step _step = _Step.landing;
  final _critic = TextEditingController();
  final _answer = TextEditingController();
  List<Entry> _pile = [];
  int _shown = 0;

  @override
  void dispose() {
    _critic.dispose();
    _answer.dispose();
    super.dispose();
  }

  void _startEvidence() {
    _pile = widget.store.evidence()..shuffle(Random());
    _shown = _pile.isEmpty ? 0 : 1;
    setState(() => _step = _Step.evidence);
  }

  Future<void> _saveReframe() async {
    if (_critic.text.trim().isNotEmpty && _answer.text.trim().isNotEmpty) {
      await widget.store.addEntry(
        kind: EntryKind.reframe,
        text: _critic.text,
        secondary: _answer.text,
      );
      _critic.clear();
      _answer.clear();
    }
    _startEvidence();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Bad day')),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        child: switch (_step) {
          _Step.landing => _landing(),
          _Step.voice => _voice(),
          _Step.evidence => _evidence(),
          _Step.close => _close(),
        },
      ),
    );
  }

  Widget _pad(List<Widget> children, {Key? key}) => SingleChildScrollView(
        key: key,
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      );

  Widget _landing() {
    final anchor = widget.store.anchor;
    return _pad(key: const ValueKey('landing'), [
        const SizedBox(height: 24),
        Text(
          'Rough one?',
          style: entryTextStyle.copyWith(fontSize: 26),
        ),
        if (anchor != null) ...[
          const SizedBox(height: 18),
          _AnchorPanel(entry: anchor),
        ],
        const SizedBox(height: 12),
        const Text(
          'Two steps, no rush. First we answer whatever the voice is '
          'saying right now. Then you get the evidence — your own words, '
          'from better days.',
          style: TextStyle(color: EPalette.creamSoft, height: 1.5),
        ),
        const SizedBox(height: 28),
        FilledButton(
          onPressed: () => setState(() => _step = _Step.voice),
          child: const Text('Start'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _startEvidence,
          child: const Text(
            'Skip straight to the evidence',
            style: TextStyle(color: EPalette.sage),
          ),
        ),
      ]);
  }

  Widget _voice() => _pad(key: const ValueKey('voice'), [
        const SizedBox(height: 12),
        Text(
          "What's the voice saying right now?",
          style: entryTextStyle.copyWith(fontSize: 20),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _critic,
          minLines: 2,
          maxLines: 5,
          style: entryTextStyle,
          decoration: const InputDecoration(
            hintText: 'Word for word. Get it out of your head.',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 20),
        Text(
          "Now answer it — the way you'd answer a friend who said "
          'that about themselves.',
          style: entryTextStyle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _answer,
          minLines: 3,
          maxLines: 7,
          style: entryTextStyle,
          decoration: const InputDecoration(
            hintText: "You'd never let a friend keep that thought.",
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _critic.text.trim().isNotEmpty &&
                  _answer.text.trim().isNotEmpty
              ? _saveReframe
              : null,
          child: const Text('Keep the answer, then the evidence'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _startEvidence,
          child: const Text(
            'Not tonight — just show me the evidence',
            style: TextStyle(color: EPalette.sage),
          ),
        ),
      ]);

  Widget _evidence() {
    if (_pile.isEmpty) {
      return _pad(key: const ValueKey('evidence-empty'), [
        const SizedBox(height: 40),
        Text(
          'No embers banked yet.',
          style: entryTextStyle.copyWith(fontSize: 20),
        ),
        const SizedBox(height: 10),
        const Text(
          'The case file starts with one small win. Log it on a decent '
          'day and it will be here waiting on a bad one.',
          style: TextStyle(color: EPalette.creamSoft, height: 1.5),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => showCaptureSheet(context, widget.store),
          child: const Text('Bank the first ember'),
        ),
      ]);
    }
    final e = _pile[_shown - 1];
    final done = _shown >= _pile.length;
    return _pad(key: ValueKey('evidence-$_shown'), [
      const SizedBox(height: 8),
      Text('The evidence — $_shown of ${_pile.length}',
          style: metaTextStyle),
      const SizedBox(height: 14),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kindLabel(e.kind),
                style: metaTextStyle.copyWith(
                  color: kindColor(e.kind),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Text(e.text,
                  style: entryTextStyle.copyWith(fontSize: 20, height: 1.5)),
              if (e.source != null) ...[
                const SizedBox(height: 10),
                Text('— ${e.source}',
                    style:
                        metaTextStyle.copyWith(fontStyle: FontStyle.italic)),
              ],
              const SizedBox(height: 10),
              Text(dayLabel(e.at), style: metaTextStyle),
            ],
          ),
        ),
      ),
      const SizedBox(height: 24),
      FilledButton(
        onPressed: done
            ? () => setState(() => _step = _Step.close)
            : () => setState(() => _shown++),
        child: Text(done ? 'That’s all of them' : 'Another ember'),
      ),
      const SizedBox(height: 8),
      TextButton(
        onPressed: () => setState(() => _step = _Step.close),
        child: const Text(
          'That’s enough for now',
          style: TextStyle(color: EPalette.sage),
        ),
      ),
    ]);
  }

  Widget _close() => _pad(key: const ValueKey('close'), [
        const SizedBox(height: 40),
        const Center(child: EmberFire(size: 54)),
        const SizedBox(height: 18),
        Text(
          _pile.isEmpty
              ? 'The keep is ready when you are.'
              : '${_pile.length} ${_pile.length == 1 ? 'ember' : 'embers'}. '
                  'Every word yours.',
          textAlign: TextAlign.center,
          style: entryTextStyle.copyWith(fontSize: 21),
        ),
        const SizedBox(height: 10),
        const Text(
          'The case is real — you wrote it yourself, on days you '
          'could see straight.',
          textAlign: TextAlign.center,
          style: TextStyle(color: EPalette.creamSoft, height: 1.5),
        ),
        const SizedBox(height: 28),
        FilledButton(
          onPressed: () => setState(() => _step = _Step.landing),
          child: const Text('Back to the keep'),
        ),
      ]);
}

/// The anchor, held up first on a bad day — your home truth before anything
/// else. Just the words and a quiet mark; tapping isn't the point, reading is.
class _AnchorPanel extends StatelessWidget {
  const _AnchorPanel({required this.entry});

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: EPalette.glow.withValues(alpha: 0.4)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(EPalette.surface, EPalette.glow, 0.12)!,
            EPalette.surface,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.anchor, size: 16, color: EPalette.glow),
              SizedBox(width: 8),
              Text('Your anchor',
                  style: TextStyle(
                      color: EPalette.glow,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.3)),
            ],
          ),
          const SizedBox(height: 10),
          Text(emberHeadline(entry),
              style: entryTextStyle.copyWith(fontSize: 20, height: 1.5)),
        ],
      ),
    );
  }
}
