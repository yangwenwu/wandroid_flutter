import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/wan_repository.dart';
import 'state/app_state.dart';
import 'ui/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = WanRepository();
  await repository.init();
  runApp(
    ChangeNotifierProvider<AppState>(
      create: (_) {
        final state = AppState(repository);
        unawaited(state.bootstrap());
        return state;
      },
      child: const WandroidApp(),
    ),
  );
}

class WandroidApp extends StatelessWidget {
  const WandroidApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '玩安卓',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
        useMaterial3: true,
      ),
      home: const AppShell(),
    );
  }
}
