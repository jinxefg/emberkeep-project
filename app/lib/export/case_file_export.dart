/// Hands a built case-file page to the platform's print pipeline. Web opens
/// the document in a new tab that auto-invokes the browser's print dialog
/// (print-to-PDF, or paper); io is a web-first no-op for now.
export 'case_file_io.dart'
    if (dart.library.js_interop) 'case_file_web.dart';
