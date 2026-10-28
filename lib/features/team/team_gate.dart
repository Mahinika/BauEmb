import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../theme/bauhaus_widgets.dart';
import '../shell/app_shell.dart';
import 'team_setup_screen.dart';

class TeamGate extends ConsumerWidget {
  const TeamGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamAsync = ref.watch(teamBootstrapProvider);
    return teamAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        body: BauhausErrorState(
          error: error,
          onRetry: () => ref.invalidate(teamBootstrapProvider),
        ),
      ),
      data: (teamId) {
        if (teamId == null) {
          return const TeamSetupScreen();
        }
        return const TeamReadyHost();
      },
    );
  }
}

class TeamReadyHost extends ConsumerStatefulWidget {
  const TeamReadyHost({super.key});

  @override
  ConsumerState<TeamReadyHost> createState() => _TeamReadyHostState();
}

class _TeamReadyHostState extends ConsumerState<TeamReadyHost> {
  @override
  void initState() {
    super.initState();
    ref.listenManual(realtimeSyncProvider, (_, __) {}, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(bootstrapProvider);
    return const AppShellHost();
  }
}

class AppShellHost extends ConsumerWidget {
  const AppShellHost({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boot = ref.watch(bootstrapProvider);
    return boot.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => Scaffold(
        body: BauhausErrorState(
          error: error,
          onRetry: () => ref.invalidate(bootstrapProvider),
        ),
      ),
      data: (_) => const AppShell(),
    );
  }
}
