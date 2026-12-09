import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/theme/reading_themes.dart';
import 'features/bookshelf/presentation/bookshelf_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught platform error: $error\n$stack');
    return true;
  };
  runApp(
    const ProviderScope(
      child: ProjetoLeitorApp(),
    ),
  );
}

class ProjetoLeitorApp extends StatelessWidget {
  const ProjetoLeitorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Leitor Inteligente',
      debugShowCheckedModeBanner: false,
      theme: AppPalettes.buildShelfTheme(),
      home: const BookshelfScreen(),
    );
  }
}
