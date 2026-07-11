import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:emberkeep/models/models.dart';
import 'package:emberkeep/store/storage.dart';
import 'package:emberkeep/store/store.dart';
import 'package:emberkeep/sync/photo_shelf.dart';
import 'package:emberkeep/theme.dart';
import 'package:emberkeep/ui/scrap_card.dart';
import 'package:emberkeep/ui/scrap_paper.dart';
import 'package:emberkeep/ui/scrapbook_screens.dart';

Future<EmberStore> freshStore() async {
  final store = EmberStore(InMemoryStorage());
  await store.load();
  return store;
}

Widget app(Widget home) => MaterialApp(theme: emberkeepTheme(), home: home);

void main() {
  testWidgets('the shelf holds two separate albums', (tester) async {
    final store = await freshStore();
    await store.addScrap(board: ScrapBoard.journal, text: 'a kept thing');

    await tester.pumpWidget(app(ScrapbookScreen(store: store)));

    expect(find.text('Junk Journal'), findsOneWidget);
    expect(find.text('Vision Board'), findsOneWidget);
    expect(find.text('1 scrap inside'), findsOneWidget);
    expect(find.text('Nothing pasted in yet'), findsOneWidget);
  });

  testWidgets('journal scraps stay out of the vision board', (tester) async {
    final store = await freshStore();
    await store.addScrap(board: ScrapBoard.journal, text: 'journal only');

    await tester.pumpWidget(app(ScrapbookScreen(store: store)));
    await tester.tap(find.text('Vision Board'));
    await tester.pumpAndSettle();

    expect(find.text('journal only'), findsNothing);
    expect(find.textContaining('blank board'), findsOneWidget);
  });

  testWidgets('a scrap is written, papered, stickered, and saved',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final store = await freshStore();
    await tester.pumpWidget(app(ScrapbookScreen(store: store)));

    await tester.tap(find.text('Junk Journal'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a scrap'));
    await tester.pumpAndSettle();

    // Words on the page.
    await tester.enterText(
        find.byType(TextField).first, 'the smell of rain on a hot road');
    await tester.pump();

    // A sticker from the drawer lands on the live preview.
    final leaf = find.byWidgetPredicate(
        (w) => w is StickerFace && w.code == 'emoji:🍂');
    expect(leaf, findsOneWidget); // drawer copy only
    await tester.tap(leaf);
    await tester.pump();
    expect(
      find.byWidgetPredicate((w) => w is StickerFace && w.code == 'emoji:🍂'),
      findsNWidgets(2), // drawer + preview
    );

    // A different paper.
    await tester.tap(find.text('Ruled'));
    await tester.pump();

    await tester.ensureVisible(find.text('Paste it in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paste it in'));
    await tester.pumpAndSettle();

    final s = store.scraps.single;
    expect(s.board, ScrapBoard.journal);
    expect(s.text, 'the smell of rain on a hot road');
    expect(s.paper, 4);
    expect(s.stickers.single.code, 'emoji:🍂');

    // Back in the room, the scrap is on the page.
    expect(find.text('the smell of rain on a hot road'), findsOneWidget);
  });

  testWidgets('signed out, the editor is honest about photos',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final store = await freshStore();
    await tester.pumpWidget(app(ScrapbookScreen(store: store)));
    await tester.tap(find.text('Vision Board'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to the board'));
    await tester.pumpAndSettle();

    expect(find.textContaining('sign in on the Account tab'), findsOneWidget);
    expect(find.text('Add a photo'), findsNothing);
  });

  testWidgets('editing a scrap keeps its id and updates the words',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1700);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final store = await freshStore();
    await store.addScrap(
        board: ScrapBoard.journal, text: 'first draft', paper: 1);
    final id = store.scraps.single.id;

    await tester.pumpWidget(app(
        BoardRoomPage(store: store, board: ScrapBoard.journal)));
    await tester.tap(find.text('first draft'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'second draft');
    await tester.pump();
    await tester.ensureVisible(find.text('Keep the changes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep the changes'));
    await tester.pumpAndSettle();

    expect(store.scraps.single.id, id);
    expect(store.scraps.single.text, 'second draft');
    expect(find.text('second draft'), findsOneWidget);
  });

  test('compressPhoto caps the long edge and re-encodes as JPEG', () async {
    // A 1600×800 painted PNG: big enough to trip the 1400 cap.
    final big = img.Image(width: 1600, height: 800);
    img.fill(big, color: img.ColorRgb8(200, 150, 90));
    final bytes = Uint8List.fromList(img.encodePng(big));

    final pressed = await compressPhoto(bytes);

    expect(pressed[0], 0xFF); // JPEG magic
    expect(pressed[1], 0xD8);
    final out = img.decodeJpg(pressed)!;
    expect(out.width, 1400);
    expect(out.height, 700);
  });

  test('compressPhoto leaves small photos their size', () async {
    final small = img.Image(width: 320, height: 240);
    img.fill(small, color: img.ColorRgb8(90, 120, 160));
    final pressed = await compressPhoto(
        Uint8List.fromList(img.encodePng(small)));

    final out = img.decodeJpg(pressed)!;
    expect(out.width, 320);
    expect(out.height, 240);
  });
}
