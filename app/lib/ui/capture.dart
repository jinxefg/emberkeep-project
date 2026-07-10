import 'package:flutter/material.dart';

import '../models/models.dart';
import '../store/store.dart';
import '../theme.dart';

/// The capture sheet. The front door is win-first (Allysa's call,
/// 2026-07-10): the sheet opens on "log a win", with Receipt and Lesson a
/// tap away. The critic-reframe is deliberately NOT a headline kind here —
/// it's the quiet link at the bottom, because Kind Voice fires *reactively*,
/// when the mean voice shows up, not as a daily chore.
Future<void> showCaptureSheet(
  BuildContext context,
  EmberStore store, {
  EntryKind kind = EntryKind.win,
  Entry? edit,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: EPalette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _CaptureSheet(store: store, kind: kind, edit: edit),
  );
}

class _CaptureSheet extends StatefulWidget {
  const _CaptureSheet({required this.store, required this.kind, this.edit});

  final EmberStore store;
  final EntryKind kind;
  final Entry? edit;

  @override
  State<_CaptureSheet> createState() => _CaptureSheetState();
}

class _CaptureSheetState extends State<_CaptureSheet> {
  late EntryKind _kind = widget.edit?.kind ?? widget.kind;
  late final _text = TextEditingController(text: widget.edit?.text ?? '');
  late final _secondary =
      TextEditingController(text: widget.edit?.secondary ?? '');
  late final _source = TextEditingController(text: widget.edit?.source ?? '');

  bool get _editing => widget.edit != null;
  bool get _twoPart =>
      _kind == EntryKind.reframe || _kind == EntryKind.lesson;

  @override
  void dispose() {
    _text.dispose();
    _secondary.dispose();
    _source.dispose();
    super.dispose();
  }

  bool get _canSave =>
      _text.text.trim().isNotEmpty &&
      (!_twoPart || _secondary.text.trim().isNotEmpty);

  Future<void> _save() async {
    if (_editing) {
      await widget.store.updateEntry(
        widget.edit!,
        text: _text.text,
        secondary: _twoPart ? _secondary.text : null,
        source: _kind == EntryKind.receipt ? _source.text : null,
      );
    } else {
      await widget.store.addEntry(
        kind: _kind,
        text: _text.text,
        secondary: _twoPart ? _secondary.text : null,
        source: _kind == EntryKind.receipt ? _source.text : null,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await widget.store.deleteEntry(widget.edit!);
    if (mounted) Navigator.pop(context);
  }

  ({String title, String hint, String? secondHint, String save}) get _copy =>
      switch (_kind) {
        EntryKind.win => (
            title: 'Log a win',
            hint: 'One thing you did today — however small.',
            secondHint: null,
            save: 'Bank it',
          ),
        EntryKind.receipt => (
            title: 'Save a receipt',
            hint: 'The evidence — a compliment, a hard thing you did, '
                'a moment you were proud.',
            secondHint: null,
            save: 'Bank it',
          ),
        EntryKind.reframe => (
            title: 'Answer the voice',
            hint: "What's the voice saying?",
            secondHint: "Now answer it the way you'd answer a friend "
                'who said that about themselves.',
            save: 'Keep the answer',
          ),
        EntryKind.lesson => (
            title: 'Take the lesson',
            hint: 'What happened?',
            secondHint: 'What did it teach you — what did the tuition buy?',
            save: 'Bank it',
          ),
      };

  @override
  Widget build(BuildContext context) {
    final c = _copy;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _editing ? 'Edit — ${kindLabel(_kind)}' : c.title,
                  style: const TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    color: EPalette.cream,
                  ),
                ),
              ),
              if (_editing)
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline,
                      color: EPalette.creamSoft),
                  onPressed: _delete,
                ),
            ],
          ),
          if (!_editing && _kind != EntryKind.reframe) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final k in const [
                  EntryKind.win,
                  EntryKind.receipt,
                  EntryKind.lesson,
                ])
                  ChoiceChip(
                    label: Text(kindLabel(k)),
                    selected: _kind == k,
                    selectedColor: kindColor(k).withValues(alpha: 0.25),
                    onSelected: (_) => setState(() => _kind = k),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _text,
            autofocus: true,
            minLines: _kind == EntryKind.win ? 1 : 2,
            maxLines: 5,
            style: entryTextStyle,
            decoration: InputDecoration(hintText: c.hint),
            onChanged: (_) => setState(() {}),
          ),
          if (c.secondHint != null) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _secondary,
              minLines: 2,
              maxLines: 6,
              style: entryTextStyle,
              decoration: InputDecoration(hintText: c.secondHint),
              onChanged: (_) => setState(() {}),
            ),
          ],
          if (_kind == EntryKind.receipt) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _source,
              style: entryTextStyle,
              decoration: const InputDecoration(
                hintText: 'Where it came from (optional)',
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _canSave ? _save : null,
              child: Text(c.save),
            ),
          ),
          if (!_editing && _kind != EntryKind.reframe) ...[
            const SizedBox(height: 10),
            Center(
              child: TextButton(
                onPressed: () => setState(() => _kind = EntryKind.reframe),
                child: const Text(
                  'The voice has something to say? Answer it →',
                  style: TextStyle(color: EPalette.sage, fontSize: 13.5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
