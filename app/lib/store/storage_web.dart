import 'package:web/web.dart' as web;

import 'storage.dart';

Storage createStorage() => LocalStorage();

/// Browser persistence for the PWA build. localStorage is synchronous and
/// capped (~5MB), but the keep is one JSON doc of short text entries —
/// quota is years away; sync replaces this seam before it ever bites.
class LocalStorage implements Storage {
  LocalStorage([this._key = 'emberkeep.doc']);

  final String _key;

  @override
  Future<String?> read() async => web.window.localStorage.getItem(_key);

  @override
  Future<void> write(String contents) async =>
      web.window.localStorage.setItem(_key, contents);
}
