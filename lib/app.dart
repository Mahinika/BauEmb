import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/app_update/app_update_host.dart';
import 'features/auth/auth_gate.dart';
import 'features/home/home_screen.dart';
import 'providers/providers.dart';
import 'strings_sv.dart';
import 'theme/bauhaus_theme.dart';

class BauEmbApp extends ConsumerWidget {
  const BauEmbApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authRequired = ref.watch(authRequiredProvider);
    return MaterialApp(
      title: StringsSv.appTitle,
      theme: bauhausTheme(),
      home: AppUpdateHost(
        child: authRequired ? const AuthGate() : const HomeScreen(),
      ),
    );
  }
}
