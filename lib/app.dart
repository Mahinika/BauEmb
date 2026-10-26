import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/home/home_screen.dart';
import 'strings_sv.dart';
import 'theme/bauhaus_theme.dart';

class BauEmbApp extends ConsumerWidget {
  const BauEmbApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: StringsSv.appTitle,
      theme: bauhausTheme(),
      home: const HomeScreen(),
    );
  }
}
