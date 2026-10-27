import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../shell/app_shell.dart';
import '../../theme/bauhaus_widgets.dart';
import 'auth_screen.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authUserProvider);
    return auth.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        body: BauhausErrorState(
          error: error,
          onRetry: () => ref.invalidate(authUserProvider),
        ),
      ),
      data: (user) => user == null ? const AuthScreen() : const AppShell(),
    );
  }
}
