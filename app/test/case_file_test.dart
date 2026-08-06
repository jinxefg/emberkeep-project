import 'package:emberkeep/export/case_file.dart';
import 'package:emberkeep/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('renders the words, escapes HTML, and counts the evidence', () {
    final ev = [
      Entry(
        id: '2',
        kind: EntryKind.receipt,
        text: 'Donny said "great"',
        source: 'Donny',
        at: DateTime(2026, 7, 2),
      ),
      Entry(
        id: '1',
        kind: EntryKind.win,
        text: 'shipped <b>it</b>',
        at: DateTime(2026, 7, 1),
      ),
    ];
    final html = buildCaseFileHtml(ev, now: DateTime(2026, 8, 6));

    // User text is escaped, not injected as live markup.
    expect(html.contains('shipped &lt;b&gt;it&lt;/b&gt;'), isTrue);
    expect(html.contains('&quot;great&quot;'), isTrue);
    expect(html.contains('<b>it</b>'), isFalse);

    // Source, count, and the auto-print hook are present.
    expect(html.contains('Donny'), isTrue);
    expect(html.contains('2 pieces of evidence'), isTrue);
    expect(html.contains('window.print()'), isTrue);
    expect(html.contains('The case for you'), isTrue);
  });

  test('an empty case file still renders a gentle page', () {
    final html = buildCaseFileHtml(const [], now: DateTime(2026, 8, 6));
    expect(html.contains('The case file starts with one small win'), isTrue);
    expect(html.contains('Nothing banked yet.'), isTrue);
  });
}
