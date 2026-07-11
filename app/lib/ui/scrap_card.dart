import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/models.dart';
import 'embers_screen.dart' show dayLabel;
import 'link_open_io.dart' if (dart.library.js_interop) 'link_open_web.dart';
import 'scrap_paper.dart';

/// How a card gets its photo bytes — the card stays ignorant of Supabase.
typedef PhotoFetch = Future<Uint8List> Function(String path);

/// One scrapbook page piece: the chosen paper, a photo held down by washi
/// tape, the words in ink, a link if one was kept, and the stickers resting
/// wherever she put them. In [editable] mode stickers drag (pan), resize
/// (tap) and peel off (double-tap); otherwise they just sit there being
/// pretty.
class ScrapCard extends StatelessWidget {
  const ScrapCard({
    super.key,
    required this.scrap,
    this.photoFetch,
    this.photoOverride,
    this.editable = false,
    this.onStickersChanged,
    this.onTap,
  });

  final Scrap scrap;
  final PhotoFetch? photoFetch;

  /// Freshly picked bytes in the editor, shown before any upload exists.
  final Uint8List? photoOverride;

  final bool editable;
  final VoidCallback? onStickersChanged;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final spec = paperStyle(scrap.paper);
    final rnd = Random(scrap.id.hashCode);
    final tilt = editable ? 0.0 : (rnd.nextDouble() * 2 - 1) * 0.016;
    Radius corner() => Radius.circular(6 + rnd.nextDouble() * 8);
    final shape = BorderRadius.only(
      topLeft: corner(),
      topRight: corner(),
      bottomRight: corner(),
      bottomLeft: corner(),
    );

    final hasPhoto = photoOverride != null || scrap.photoPath != null;

    return Transform.rotate(
      angle: tilt,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: shape,
          boxShadow: const [
            BoxShadow(
              color: Color(0x59000000),
              blurRadius: 12,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: shape,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: ScrapPaperPainter(
                    style: scrap.paper,
                    seed: scrap.id.hashCode,
                  ),
                ),
              ),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 96),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (hasPhoto) ...[
                          _TapedPhoto(
                            scrap: scrap,
                            photoFetch: photoFetch,
                            picked: photoOverride,
                            seed: rnd.nextInt(1 << 30),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (scrap.text.isNotEmpty)
                          Text(
                            scrap.text,
                            style: TextStyle(
                              fontFamily: 'Lora',
                              fontSize: scrap.text.length <= 80 ? 17.5 : 15.5,
                              height: 1.5,
                              color: spec.ink,
                            ),
                          ),
                        if (scrap.link != null) ...[
                          if (scrap.text.isNotEmpty) const SizedBox(height: 8),
                          _LinkThread(link: scrap.link!, spec: spec),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          dayLabel(scrap.at),
                          style: TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: spec.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: _StickerLayer(
                  scrap: scrap,
                  editable: editable,
                  onChanged: onStickersChanged,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The photo, straight on the page, held down by two washi strips at its
/// top corners the way a real scrapbook photo is.
class _TapedPhoto extends StatelessWidget {
  const _TapedPhoto({
    required this.scrap,
    required this.photoFetch,
    required this.picked,
    required this.seed,
  });

  final Scrap scrap;
  final PhotoFetch? photoFetch;
  final Uint8List? picked;
  final int seed;

  @override
  Widget build(BuildContext context) {
    Widget photo;
    if (picked != null) {
      photo = Image.memory(picked!, fit: BoxFit.cover);
    } else if (photoFetch == null) {
      photo = const _PhotoNote(
          'This photo lives in the keep — sign in to see it.');
    } else {
      photo = FutureBuilder<Uint8List>(
        future: photoFetch!(scrap.photoPath!),
        builder: (context, snap) {
          if (snap.hasData) return Image.memory(snap.data!, fit: BoxFit.cover);
          if (snap.hasError) {
            return const _PhotoNote("Couldn't fetch this photo just now.");
          }
          return const Center(
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 4),
            borderRadius: BorderRadius.circular(3),
            boxShadow: const [
              BoxShadow(
                color: Color(0x40000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: AspectRatio(aspectRatio: 4 / 3, child: photo),
          ),
        ),
        // Two washi strips across the top corners, the way a real
        // scrapbook photo is held down. Same tape variant both sides —
        // torn from the same roll.
        Positioned(
          top: -9,
          left: -8,
          child: Transform.rotate(
            angle: -0.6,
            child: StickerFace(
                code: 'tape:$_variant', sizeStep: 1, slot: seed),
          ),
        ),
        Positioned(
          top: -9,
          right: -8,
          child: Transform.rotate(
            angle: 0.6,
            child: StickerFace(
                code: 'tape:$_variant', sizeStep: 1, slot: seed + 1),
          ),
        ),
      ],
    );
  }

  int get _variant => Random(seed).nextInt(4);
}

class _PhotoNote extends StatelessWidget {
  const _PhotoNote(this.note);

  final String note;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.15),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      child: Text(
        note,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12, color: Color(0xCCF4EADD)),
      ),
    );
  }
}

class _LinkThread extends StatelessWidget {
  const _LinkThread({required this.link, required this.spec});

  final String link;
  final PaperStyle spec;

  @override
  Widget build(BuildContext context) {
    final label = link
        .replaceFirst(RegExp(r'^https?://'), '')
        .replaceFirst(RegExp(r'/$'), '');
    return InkWell(
      onTap: () => openLink(link),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.link, size: 15, color: spec.inkSoft),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: spec.ink,
                decoration: TextDecoration.underline,
                decorationColor: spec.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Stickers over the whole page face. Positions are fractions of the card,
/// so the same scrap lays out the same on any screen.
class _StickerLayer extends StatefulWidget {
  const _StickerLayer({
    required this.scrap,
    required this.editable,
    this.onChanged,
  });

  final Scrap scrap;
  final bool editable;
  final VoidCallback? onChanged;

  @override
  State<_StickerLayer> createState() => _StickerLayerState();
}

class _StickerLayerState extends State<_StickerLayer> {
  @override
  Widget build(BuildContext context) {
    if (widget.scrap.stickers.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        return Stack(
          children: [
            for (final (i, s) in widget.scrap.stickers.indexed)
              Positioned(
                left: s.x * (w - stickerEdge(s.size)),
                top: s.y * (h - stickerEdge(s.size)),
                child: widget.editable
                    ? GestureDetector(
                        onPanUpdate: (d) {
                          setState(() {
                            s.x = (s.x + d.delta.dx / max(1, w - stickerEdge(s.size)))
                                .clamp(0.0, 1.0);
                            s.y = (s.y + d.delta.dy / max(1, h - stickerEdge(s.size)))
                                .clamp(0.0, 1.0);
                          });
                          widget.onChanged?.call();
                        },
                        onTap: () {
                          setState(() => s.size = (s.size + 1) % 3);
                          widget.onChanged?.call();
                        },
                        onDoubleTap: () {
                          setState(() => widget.scrap.stickers.removeAt(i));
                          widget.onChanged?.call();
                        },
                        child: StickerFace(
                            code: s.code, sizeStep: s.size, slot: i),
                      )
                    : IgnorePointer(
                        child: StickerFace(
                            code: s.code, sizeStep: s.size, slot: i),
                      ),
              ),
          ],
        );
      },
    );
  }
}
