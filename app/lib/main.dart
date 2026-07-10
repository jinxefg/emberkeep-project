import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'store/storage.dart';
import 'store/store.dart';
import 'sync/sync_service.dart';
import 'theme.dart';
import 'ui/home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = EmberStore(defaultStorage());
  store.load();

  SyncService? sync;
  if (SyncConfig.enabled) {
    // publishableKey takes either the legacy anon JWT or a new sb_publishable_ key.
    // Implicit flow, deliberately: PKCE binds an emailed sign-in link to the
    // browser that requested it (the code verifier lives in its storage), but
    // on a phone the mail app opens links wherever it pleases. Implicit puts
    // the session in the link itself, so it signs in whichever browser lands.
    await Supabase.initialize(
      url: SyncConfig.url,
      publishableKey: SyncConfig.anonKey,
      authOptions:
          const FlutterAuthClientOptions(authFlowType: AuthFlowType.implicit),
    );
    sync = SyncService(store)..init();
  }

  runApp(EmberkeepApp(store: store, sync: sync));
}

class EmberkeepApp extends StatelessWidget {
  const EmberkeepApp({super.key, required this.store, this.sync});

  final EmberStore store;
  final SyncService? sync;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Emberkeep',
      theme: emberkeepTheme(),
      debugShowCheckedModeBanner: false,
      home: HomeShell(store: store, sync: sync),
    );
  }
}
