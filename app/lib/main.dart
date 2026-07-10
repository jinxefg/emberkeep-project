import 'package:flutter/material.dart';

import 'store/storage.dart';
import 'store/store.dart';
import 'theme.dart';
import 'ui/home.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = EmberStore(defaultStorage());
  store.load();
  runApp(EmberkeepApp(store: store));
}

class EmberkeepApp extends StatelessWidget {
  const EmberkeepApp({super.key, required this.store});

  final EmberStore store;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Emberkeep',
      theme: emberkeepTheme(),
      debugShowCheckedModeBanner: false,
      home: HomeShell(store: store),
    );
  }
}
