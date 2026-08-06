/// Non-web targets have no browser print pipeline in v0 (Emberkeep is
/// web-first, and the PWA is where printing actually happens). A quiet no-op
/// is honest — the button simply does nothing off the web.
Future<void> printCaseFile(String html) async {}
