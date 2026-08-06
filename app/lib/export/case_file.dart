import '../models/models.dart';

/// The printable case file (Allysa, 2026-08): your Receipts + Small Wins as a
/// warm document you can print and hold — proof off the screen. Built as a
/// self-contained HTML page here (pure, Flutter-free so it's easy to test);
/// the platform layer hands it to the browser's print pipeline.
///
/// Kept deliberately quiet and keepsake-like — no scores, no charts, just the
/// evidence in your own words, the way the app treats it everywhere else.

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

String _caseKindLabel(EntryKind k) => switch (k) {
      EntryKind.win => 'Small win',
      EntryKind.receipt => 'Receipt',
      EntryKind.reframe => 'Kind voice',
      EntryKind.lesson => 'Lesson',
    };

String _longDate(DateTime at) => '${at.day} ${_months[at.month - 1]} ${at.year}';

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

/// Build the whole printable page for [evidence] (wins + receipts, newest
/// first — what `store.evidence()` returns). Callers pass an already-sealed-
/// filtered list. Empty lists still render a gentle page.
String buildCaseFileHtml(List<Entry> evidence, {DateTime? now}) {
  final printed = now ?? DateTime.now();
  final count = evidence.length;

  final range = () {
    if (evidence.isEmpty) return '';
    final dates = [for (final e in evidence) e.at]..sort();
    final first = _longDate(dates.first);
    final last = _longDate(dates.last);
    return first == last ? first : '$first — $last';
  }();

  final cards = StringBuffer();
  for (final e in evidence) {
    final source =
        e.source == null ? '' : '<p class="source">— ${_esc(e.source!)}</p>';
    cards.writeln('''
      <article class="ember ${e.kind.name}">
        <p class="kind">${_caseKindLabel(e.kind)}</p>
        <p class="words">${_esc(e.text)}</p>
        $source
        <p class="day">${_longDate(e.at)}</p>
      </article>''');
  }

  final body = evidence.isEmpty
      ? '<p class="empty">The case file starts with one small win. '
          'Log it on a decent day and it will be here waiting.</p>'
      : cards.toString();

  final subtitle = evidence.isEmpty
      ? 'Nothing banked yet.'
      : '$count ${count == 1 ? 'piece' : 'pieces'} of evidence · $range';

  return '''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Emberkeep — your case file</title>
<style>
  :root { color-scheme: light; }
  * { box-sizing: border-box; }
  body {
    margin: 0;
    background: #f4ece0;
    color: #2c2018;
    font-family: Georgia, 'Times New Roman', serif;
    line-height: 1.5;
    -webkit-print-color-adjust: exact;
    print-color-adjust: exact;
  }
  .sheet { max-width: 640px; margin: 0 auto; padding: 56px 40px 72px; }
  header { text-align: center; margin-bottom: 40px; }
  h1 { font-size: 30px; margin: 0 0 6px; letter-spacing: 0.5px; }
  .sub { color: #7a6a58; font-size: 14px; margin: 0; }
  .lede {
    text-align: center; color: #5a4a3a; font-style: italic;
    margin: 0 auto 36px; max-width: 460px;
  }
  .ember {
    border: 1px solid #d8c8b2;
    border-left: 4px solid #c98f5a;
    border-radius: 8px;
    background: #fbf5ea;
    padding: 16px 20px;
    margin: 0 0 16px;
    page-break-inside: avoid;
  }
  .ember.receipt { border-left-color: #e08850; }
  .ember.win { border-left-color: #f2b368; }
  .kind {
    text-transform: uppercase; letter-spacing: 1.2px;
    font-size: 11px; color: #a07a55; margin: 0 0 8px; font-family: Helvetica, Arial, sans-serif;
  }
  .words { font-size: 18px; margin: 0; }
  .source { color: #7a6a58; font-style: italic; margin: 8px 0 0; }
  .day { color: #9a8a76; font-size: 12px; margin: 10px 0 0; }
  .empty { text-align: center; color: #7a6a58; font-style: italic; }
  footer {
    text-align: center; color: #9a8a76; font-size: 12px;
    margin-top: 44px; border-top: 1px solid #ddcdb6; padding-top: 16px;
  }
  @media print {
    body { background: #fff; }
    .sheet { padding: 24px; }
  }
</style>
</head>
<body>
  <div class="sheet">
    <header>
      <h1>The case for you</h1>
      <p class="sub">${_esc(subtitle)}</p>
    </header>
    <p class="lede">Every word here is yours, written on days you could see
      straight. Keep it where you can reach it.</p>
    $body
    <footer>Emberkeep · printed ${_longDate(printed)}</footer>
  </div>
  <script>window.addEventListener('load', function () {
    try { window.focus(); window.print(); } catch (e) {}
  });</script>
</body>
</html>''';
}
