import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Turn the case-file HTML into a Blob and open it in a new tab. The page's
/// own onload script calls window.print(), so the browser's print-to-PDF
/// dialog comes up on its own — no plugin, no native code, works in the PWA.
Future<void> printCaseFile(String html) async {
  final blob = web.Blob(
    <JSAny>[html.toJS].toJS,
    web.BlobPropertyBag(type: 'text/html'),
  );
  final url = web.URL.createObjectURL(blob);
  web.window.open(url, '_blank', 'noopener');
}
