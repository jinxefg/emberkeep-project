import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../models/models.dart';
import '../store/store.dart';
import '../sync/photo_shelf.dart';
import '../sync/schema_sql.dart';
import '../sync/sync_service.dart';
import '../theme.dart';
import 'scrap_card.dart';
import 'scrap_paper.dart';

/// Making (or remaking) one scrapbook page piece. The page IS the editor:
/// the live card up top is the real thing — stickers drag on it, the paper
/// swaps under it — with the words, link, photo, paper and sticker drawers
/// below.
class ScrapEditorPage extends StatefulWidget {
  const ScrapEditorPage({
    super.key,
    required this.store,
    required this.board,
    this.sync,
    this.edit,
  });

  final EmberStore store;
  final ScrapBoard board;
  final SyncService? sync;
  final Scrap? edit;

  @override
  State<ScrapEditorPage> createState() => _ScrapEditorPageState();
}

class _ScrapEditorPageState extends State<ScrapEditorPage> {
  late final _text = TextEditingController(text: widget.edit?.text ?? '');
  late final _link = TextEditingController(text: widget.edit?.link ?? '');

  /// Minted up front so a new scrap's photo can upload under its id before
  /// the scrap itself is saved — a failed upload then saves nothing at all.
  late final String _id = widget.edit?.id ?? newId();

  late int _paper = widget.edit?.paper ??
      (widget.board == ScrapBoard.journal ? 0 : 6);
  late final List<StickerPlace> _stickers = [
    for (final s in widget.edit?.stickers ?? const <StickerPlace>[])
      StickerPlace(code: s.code, x: s.x, y: s.y, size: s.size),
  ];

  Uint8List? _pickedBytes;
  String? _photoPath;
  bool _saving = false;
  bool _pickingPhoto = false;

  @override
  void initState() {
    super.initState();
    _photoPath = widget.edit?.photoPath;
  }

  @override
  void dispose() {
    _text.dispose();
    _link.dispose();
    super.dispose();
  }

  bool get _editing => widget.edit != null;
  bool get _canAddPhotos => widget.sync?.signedIn ?? false;
  bool get _hasAnything =>
      _text.text.trim().isNotEmpty ||
      _link.text.trim().isNotEmpty ||
      _pickedBytes != null ||
      _photoPath != null;

  /// The live preview — a real Scrap assembled from the working state.
  Scrap get _draft => Scrap(
        id: _id,
        board: widget.board,
        text: _text.text.trim(),
        link: _link.text.trim().isEmpty ? null : _link.text.trim(),
        photoPath: _photoPath,
        paper: _paper,
        stickers: _stickers,
        at: widget.edit?.at ?? DateTime.now(),
      );

  Future<void> _pickPhoto() async {
    setState(() => _pickingPhoto = true);
    try {
      final picked =
          await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      final pressed = await compressPhoto(await picked.readAsBytes());
      if (!mounted) return;
      setState(() {
        _pickedBytes = pressed;
        _photoPath = null; // the new photo replaces any stored one on save
      });
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      var path = _photoPath;
      final oldPath = widget.edit?.photoPath;

      if (_pickedBytes != null) {
        try {
          path = await widget.sync!.photos.upload(_id, _pickedBytes!);
        } on PhotoBucketMissingException {
          if (mounted) _explainMissingBucket();
          return;
        }
      }

      if (_editing) {
        await widget.store.updateScrap(
          widget.edit!,
          text: _text.text,
          link: _link.text,
          photoPath: path,
          paper: _paper,
          stickers: _stickers,
        );
      } else {
        await widget.store.addScrap(
          board: widget.board,
          id: _id,
          text: _text.text,
          link: _link.text.trim().isEmpty ? null : _link.text.trim(),
          photoPath: path,
          paper: _paper,
          stickers: _stickers,
        );
      }

      // A replaced or removed photo leaves the shelf too — best effort.
      if (oldPath != null && oldPath != path) {
        await widget.sync?.photos.delete(oldPath);
      }

      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: EPalette.surface,
        title: const Text('Peel this one out?',
            style: TextStyle(fontFamily: 'Lora', color: EPalette.cream)),
        content: const Text(
          'The scrap comes out of the book everywhere. No undo.',
          style: TextStyle(color: EPalette.creamSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Peel it out'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    final path = widget.edit!.photoPath;
    await widget.store.deleteScrap(widget.edit!);
    if (path != null) await widget.sync?.photos.delete(path);
    if (mounted) Navigator.pop(context);
  }

  void _explainMissingBucket() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: EPalette.surface,
        title: const Text('The photo shelf isn\'t built yet',
            style: TextStyle(fontFamily: 'Lora', color: EPalette.cream)),
        content: const Text(
          'The shared project needs one more one-time paste — the same SQL '
          'from the Account tab now includes the photo shelf. Run it in the '
          'Supabase SQL editor and photos will stick. Nothing was saved.',
          style: TextStyle(color: EPalette.creamSoft),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(
                  const ClipboardData(text: emberkeepSchemaSql));
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Copy the SQL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Okay'),
          ),
        ],
      ),
    );
  }

  void _addSticker(String code) {
    // Scatter new stickers around the page instead of stacking them on one
    // spot; she drags them where they belong.
    final n = _stickers.length;
    setState(() {
      _stickers.add(StickerPlace(
        code: code,
        x: (0.12 + (n * 0.37) % 0.72),
        y: (0.06 + (n * 0.53) % 0.8),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    final journal = widget.board == ScrapBoard.journal;
    return Scaffold(
      backgroundColor: EPalette.bg,
      appBar: AppBar(
        title: Text(_editing
            ? 'This scrap'
            : (journal ? 'A new scrap' : 'Add to the board')),
        actions: [
          if (_editing)
            IconButton(
              tooltip: 'Peel it out',
              icon: const Icon(Icons.delete_outline, color: EPalette.creamSoft),
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          ScrapCard(
            scrap: _draft,
            editable: true,
            photoOverride: _pickedBytes,
            photoFetch:
                _canAddPhotos ? widget.sync!.photos.fetch : null,
            onStickersChanged: () => setState(() {}),
          ),
          const SizedBox(height: 6),
          if (_stickers.isNotEmpty)
            const Center(
              child: Text(
                'drag a sticker to move it · tap to grow it · '
                'double-tap to peel it off',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: EPalette.creamSoft),
              ),
            ),
          const SizedBox(height: 14),
          TextField(
            controller: _text,
            minLines: 1,
            maxLines: 6,
            style: entryTextStyle,
            decoration: InputDecoration(
              hintText: journal
                  ? 'The memory, the moment, the caption — anything.'
                  : 'Who you\'re becoming — how you want to feel and live.',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _link,
            style: entryTextStyle.copyWith(fontSize: 14),
            decoration: const InputDecoration(
              hintText: 'A link worth keeping (optional)',
              prefixIcon:
                  Icon(Icons.link, color: EPalette.creamSoft, size: 20),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 14),
          if (_canAddPhotos)
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _pickingPhoto || _saving ? null : _pickPhoto,
                  icon: _pickingPhoto
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.photo_outlined, size: 18),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: EPalette.cream,
                    side: const BorderSide(color: EPalette.line),
                  ),
                  label: Text(_pickedBytes != null || _photoPath != null
                      ? 'Swap the photo'
                      : 'Add a photo'),
                ),
                if (_pickedBytes != null || _photoPath != null)
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => setState(() {
                              _pickedBytes = null;
                              _photoPath = null;
                            }),
                    child: const Text('Remove',
                        style: TextStyle(color: EPalette.creamSoft)),
                  ),
                if (_pickedBytes != null)
                  Text(
                    '${(_pickedBytes!.length / 1024).round()} KB, pressed flat',
                    style: metaTextStyle.copyWith(fontSize: 11),
                  ),
              ],
            )
          else
            const Text(
              'Photos live in your keep — sign in on the Account tab to '
              'add them.',
              style: metaTextStyle,
            ),
          const SizedBox(height: 18),
          const Text('Paper', style: metaTextStyle),
          const SizedBox(height: 8),
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: paperStyles.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) => GestureDetector(
                onTap: () => setState(() => _paper = i),
                child: Container(
                  width: 64,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: i == _paper ? EPalette.glow : EPalette.line,
                      width: i == _paper ? 2 : 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: CustomPaint(
                      painter: ScrapPaperPainter(style: i, seed: 7 * i + 3),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            paperStyles[i].name,
                            style: TextStyle(
                              fontSize: 9.5,
                              color: paperStyles[i].inkSoft,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text('Stickers', style: metaTextStyle),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              for (final code in stickerSetFor(widget.board))
                GestureDetector(
                  onTap: () => _addSticker(code),
                  child: StickerFace(code: code, sizeStep: 1, slot: 0),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _hasAnything && !_saving ? _save : null,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_editing ? 'Keep the changes' : 'Paste it in'),
          ),
        ],
      ),
    );
  }
}
