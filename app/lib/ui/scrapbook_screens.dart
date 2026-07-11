import 'package:flutter/material.dart';

import '../models/models.dart';
import '../store/store.dart';
import '../sync/sync_service.dart';
import '../theme.dart';
import 'hearth_screen.dart' show hearthMonthLabel;
import 'scrap_card.dart';
import 'scrap_editor.dart';
import 'scrap_paper.dart';

/// The Scrapbook tab: a shelf holding two albums. Each is its own room —
/// the Junk Journal (anything worth keeping, no win required) and the
/// Vision Board (who she's becoming) — fully separate, per the 2026-07-11
/// spec. The Hearth is a third room and lives on its own tab.
class ScrapbookScreen extends StatelessWidget {
  const ScrapbookScreen({super.key, required this.store, this.sync});

  final EmberStore store;
  final SyncService? sync;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Scrapbook')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          _AlbumCover(
            title: 'Junk Journal',
            line: 'Anything worth keeping. No win required.',
            paper: 0,
            stickers: const ['emoji:🍂', 'emoji:✉️', 'emoji:🌼'],
            count: store.boardScraps(ScrapBoard.journal).length,
            onOpen: () => _open(context, ScrapBoard.journal),
          ),
          const SizedBox(height: 18),
          _AlbumCover(
            title: 'Vision Board',
            line: 'Who you\'re becoming — how you want to feel and live.',
            paper: 6,
            stickers: const ['emoji:✨', 'emoji:🌅', 'emoji:🧭'],
            count: store.boardScraps(ScrapBoard.vision).length,
            onOpen: () => _open(context, ScrapBoard.vision),
          ),
          const SizedBox(height: 18),
          const Center(
            child: Text(
              'Two albums, one shelf. Each keeps its own pages.',
              style: metaTextStyle,
            ),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context, ScrapBoard board) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => BoardRoomPage(store: store, sync: sync, board: board),
    ));
  }
}

/// An album cover: a broad paper face, the title in ink, a few stickers
/// resting on it, and how many scraps live inside.
class _AlbumCover extends StatelessWidget {
  const _AlbumCover({
    required this.title,
    required this.line,
    required this.paper,
    required this.stickers,
    required this.count,
    required this.onOpen,
  });

  final String title;
  final String line;
  final int paper;
  final List<String> stickers;
  final int count;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final spec = paperStyle(paper);
    return Container(
      height: 148,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
              color: Color(0x59000000), blurRadius: 12, offset: Offset(0, 5)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
                painter:
                    ScrapPaperPainter(style: paper, seed: title.hashCode)),
            // The spine — a cloth band up the left edge.
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 16,
              child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.18)),
            ),
            for (final (i, code) in stickers.indexed)
              Positioned(
                right: 18.0 + i * 40,
                top: i.isEven ? 14 : 26,
                child: StickerFace(code: code, sizeStep: 1, slot: i),
              ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onOpen,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(32, 18, 18, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: 'Lora',
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: spec.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(line,
                          style: TextStyle(fontSize: 12.5, color: spec.inkSoft)),
                      const SizedBox(height: 6),
                      Text(
                        count == 0
                            ? 'Nothing pasted in yet'
                            : '$count ${count == 1 ? 'scrap' : 'scraps'} inside',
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
          ],
        ),
      ),
    );
  }
}

/// One open album. The Junk Journal reads down through time with quiet
/// month marks (a memory book); the Vision Board lays out as a loose
/// two-column collage (a board, not a diary).
class BoardRoomPage extends StatelessWidget {
  const BoardRoomPage({
    super.key,
    required this.store,
    required this.board,
    this.sync,
  });

  final EmberStore store;
  final ScrapBoard board;
  final SyncService? sync;

  bool get _journal => board == ScrapBoard.journal;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final scraps = store.boardScraps(board);
        return Scaffold(
          backgroundColor: EPalette.bg,
          body: RoomBackdrop(
            board: board,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              appBar: AppBar(
                  title: Text(_journal ? 'Junk Journal' : 'Vision Board')),
              body: scraps.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          _journal
                              ? 'Empty pages, all yours. Paste in a photo, '
                                  'a memory, a scrap of anything.'
                              : 'A blank board is a good sign — it means '
                                  'there\'s somewhere you\'re headed. '
                                  'Put up the first piece.',
                          textAlign: TextAlign.center,
                          style: metaTextStyle.copyWith(fontSize: 14, height: 1.6),
                        ),
                      ),
                    )
                  : (_journal
                      ? _JournalScroll(
                          scraps: scraps,
                          fetch: _fetch,
                          onOpen: (s) => _edit(context, s))
                      : _VisionCollage(
                          scraps: scraps,
                          fetch: _fetch,
                          onOpen: (s) => _edit(context, s))),
              floatingActionButton: FloatingActionButton.extended(
                heroTag: 'scrap-fab-${board.name}',
                onPressed: () => _edit(context, null),
                icon: const Icon(Icons.add),
                label: Text(_journal ? 'Add a scrap' : 'Add to the board'),
              ),
            ),
          ),
        );
      },
    );
  }

  void _edit(BuildContext context, Scrap? scrap) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ScrapEditorPage(
          store: store, board: board, sync: sync, edit: scrap),
    ));
  }

  PhotoFetch? get _fetch =>
      (sync?.signedIn ?? false) ? sync!.photos.fetch : null;
}

class _JournalScroll extends StatelessWidget {
  const _JournalScroll({
    required this.scraps,
    required this.fetch,
    required this.onOpen,
  });

  final List<Scrap> scraps;
  final PhotoFetch? fetch;
  final void Function(Scrap) onOpen;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final children = <Widget>[];
    String? lastMark;
    for (final s in scraps) {
      final mark = hearthMonthLabel(s.at, now: now);
      if (mark != lastMark) {
        if (lastMark != null || mark != hearthMonthLabel(now, now: now)) {
          children.add(Center(
            child: Text(
              '·  $mark  ·',
              style: metaTextStyle.copyWith(
                fontFamily: 'Lora',
                fontStyle: FontStyle.italic,
                fontSize: 13.5,
              ),
            ),
          ));
          children.add(const SizedBox(height: 10));
        }
        lastMark = mark;
      }
      children.add(ScrapCard(
        scrap: s,
        photoFetch: fetch,
        onTap: () => onOpen(s),
      ));
      children.add(const SizedBox(height: 16));
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
      children: children,
    );
  }
}

/// Two loose columns, dealt alternately — a board you arrange by adding,
/// not a diary you read in order.
class _VisionCollage extends StatelessWidget {
  const _VisionCollage({
    required this.scraps,
    required this.fetch,
    required this.onOpen,
  });

  final List<Scrap> scraps;
  final PhotoFetch? fetch;
  final void Function(Scrap) onOpen;

  @override
  Widget build(BuildContext context) {
    final left = <Scrap>[];
    final right = <Scrap>[];
    for (final (i, s) in scraps.indexed) {
      (i.isEven ? left : right).add(s);
    }
    Widget column(List<Scrap> list) => Expanded(
          child: Column(
            children: [
              for (final s in list) ...[
                ScrapCard(scrap: s, photoFetch: fetch, onTap: () => onOpen(s)),
                const SizedBox(height: 14),
              ],
            ],
          ),
        );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          column(left),
          const SizedBox(width: 14),
          column(right),
        ],
      ),
    );
  }
}
