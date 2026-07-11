import 'package:flutter/foundation.dart';

/// Build stamp — greppable in the compiled web bundle, shown on Stats and
/// Account. Bump on every deployed build so "is the new build live?" has
/// one answer.
const appBuild = 'emberkeep-v0-build-5';

/// Backend wiring, injected at build time so no keys live in source:
///
///   flutter build web --dart-define=SUPABASE_URL=https://xyz.supabase.co \
///                     --dart-define=SUPABASE_ANON_KEY=eyJ...
///
/// The anon key is a publishable key (row-level security does the guarding),
/// but keeping it out of git means the repo never depends on one project.
/// Without both defines the app runs exactly as before: local-only, no sync.
///
/// Emberkeep points at the SHARED Supabase project (one project, all of
/// Allysa's apps, one sign-in — the 2026-07-10 consolidation decision).
/// Its tables are `ek_`-prefixed so nothing collides with the other apps'.
abstract final class SyncConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const enabled = url != '' && anonKey != '';

  /// Where auth links (magic link / OAuth) land the user afterwards.
  /// On web that's wherever the app is served from; io targets would need
  /// platform deep links, which v0 doesn't wire up.
  static String? get redirectUrl {
    if (!kIsWeb) return null;
    final base = Uri.base;
    return Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: base.path,
    ).toString();
  }
}
