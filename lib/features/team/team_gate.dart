import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/providers.dart';
import '../../data/sync/cloud_sync.dart';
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

class _TeamReadyHostState extends ConsumerState<TeamReadyHost>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual(realtimeSyncProvider, (_, __) {}, fireImmediately: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Firestore drops its listeners while the app is in the background, so a
  /// resumed app would otherwise keep showing whatever it had cached until a
  /// document happens to change. Merge once on resume instead.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncOnResume();
    }
  }

  Future<void> _syncOnResume() async {
    final cloud = ref.read(cloudSyncProvider);
    if (cloud == null) return;
    try {
      await cloud.pullAndMerge(ref.read(databaseProvider));
    } on CloudSyncException {
      // The sync banner already explains the state; do not interrupt the user.
    } catch (_) {
      // Same: a failed background merge must never block the UI.
    }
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
