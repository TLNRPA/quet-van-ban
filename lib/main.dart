import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app_shell.dart';
import 'theme.dart';

void main() {
  runApp(const ProviderScope(child: QuetVanBanApp()));
}

class QuetVanBanApp extends StatelessWidget {
  const QuetVanBanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quét Văn Bản',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      darkTheme: buildTheme(),
      themeMode: ThemeMode.dark,
      home: const AppShell(),
    );
  }
}
