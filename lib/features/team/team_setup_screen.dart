import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/user_message.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';
import '../../theme/bauhaus_app_bar.dart';
import '../../theme/bauhaus_theme.dart';
import '../../theme/bauhaus_widgets.dart';

class TeamSetupScreen extends ConsumerStatefulWidget {
  const TeamSetupScreen({super.key});

  @override
  ConsumerState<TeamSetupScreen> createState() => _TeamSetupScreenState();
}

class _TeamSetupScreenState extends ConsumerState<TeamSetupScreen> {
  final _teamNameController = TextEditingController(text: 'Packlager');
  final _joinCodeController = TextEditingController();
  bool _busy = false;
  String? _error;
  bool _joinMode = false;

  @override
  void dispose() {
    _teamNameController.dispose();
    _joinCodeController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(teamActionsProvider).createTeamForCurrentUser(
            teamName: _teamNameController.text,
          );
      ref.invalidate(teamBootstrapProvider);
    } catch (e) {
      setState(() => _error = userMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(teamActionsProvider).joinTeamForCurrentUser(
            joinCode: _joinCodeController.text,
          );
      ref.invalidate(teamBootstrapProvider);
    } catch (e) {
      setState(() => _error = userMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const BauhausAppBar(
        title: Text(StringsSv.teamSetupTitle),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(BauhausSpacing.lg),
        children: [
          Text(StringsSv.teamSetupIntro, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: BauhausSpacing.lg),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text(StringsSv.teamCreate)),
              ButtonSegment(value: true, label: Text(StringsSv.teamJoin)),
            ],
            selected: {_joinMode},
            onSelectionChanged: _busy
                ? null
                : (selected) => setState(() => _joinMode = selected.first),
          ),
          const SizedBox(height: BauhausSpacing.lg),
          if (!_joinMode) ...[
            TextField(
              controller: _teamNameController,
              decoration: const InputDecoration(labelText: StringsSv.teamName),
              enabled: !_busy,
            ),
            const SizedBox(height: BauhausSpacing.lg),
            FilledButton(
              onPressed: _busy ? null : _create,
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(StringsSv.teamCreateAction),
            ),
          ] else ...[
            TextField(
              controller: _joinCodeController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(labelText: StringsSv.teamJoinCode),
              enabled: !_busy,
            ),
            const SizedBox(height: BauhausSpacing.lg),
            FilledButton(
              onPressed: _busy ? null : _join,
              child: const Text(StringsSv.teamJoinAction),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: BauhausSpacing.md),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

class TeamScreen extends ConsumerStatefulWidget {
  const TeamScreen({super.key});

  @override
  ConsumerState<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends ConsumerState<TeamScreen> {
  bool _busy = false;

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(StringsSv.teamCodeCopied)),
    );
  }

  Future<void> _rotateCode(String teamId) async {
    setState(() => _busy = true);
    try {
      await ref.read(teamActionsProvider).rotateJoinCodeForCurrentUser();
      ref.invalidate(currentTeamProvider);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(userMessage(e))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removeMember(String memberUid) async {
    final confirmed = await showBauhausConfirmDialog(
      context: context,
      title: StringsSv.teamRemoveMemberTitle,
      message: StringsSv.teamRemoveMemberBody,
      confirmLabel: StringsSv.delete,
      cancelLabel: StringsSv.cancel,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(teamActionsProvider).removeMemberForCurrentUser(
            memberUid: memberUid,
          );
      ref.invalidate(teamMembersProvider);
      // Removing a member rotates the join code, so the header must refresh.
      ref.invalidate(currentTeamProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(StringsSv.teamMemberRemoved)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(userMessage(e))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final teamAsync = ref.watch(currentTeamProvider);
    final membersAsync = ref.watch(teamMembersProvider);
    final user = ref.watch(authUserProvider).asData?.value;

    return Scaffold(
      appBar: BauhausAppBar(title: const Text(StringsSv.teamTitle)),
      body: teamAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => BauhausErrorState(error: e),
        data: (team) {
          if (team == null) {
            return const BauhausEmptyState(
              icon: Icons.groups_outlined,
              title: StringsSv.teamMissing,
            );
          }
          final isOwner = user?.uid == team.ownerUid;
          return ListView(
            padding: const EdgeInsets.all(BauhausSpacing.lg),
            children: [
              Text(team.name, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: BauhausSpacing.sm),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(StringsSv.teamJoinCode),
                subtitle: Text(
                  team.joinCode,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        letterSpacing: 2,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.copy),
                  onPressed: () => _copyCode(team.joinCode),
                ),
              ),
              Text(
                StringsSv.teamInviteHint,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: BauhausColors.muted,
                    ),
              ),
              if (isOwner) ...[
                const SizedBox(height: BauhausSpacing.md),
                OutlinedButton(
                  onPressed: _busy ? null : () => _rotateCode(team.id),
                  child: const Text(StringsSv.teamRotateCode),
                ),
              ],
              const SizedBox(height: BauhausSpacing.lg),
              Text(
                StringsSv.teamMembers,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              membersAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(BauhausSpacing.lg),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => BauhausErrorState(error: e),
                data: (members) => Column(
                  children: [
                    for (final member in members)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(member.displayName),
                        subtitle: member.uid == team.ownerUid
                            ? const Text(StringsSv.teamOwner)
                            : null,
                        trailing: isOwner && member.uid != team.ownerUid
                            ? IconButton(
                                icon: const Icon(Icons.person_remove_outlined),
                                onPressed: _busy
                                    ? null
                                    : () => _removeMember(member.uid),
                              )
                            : null,
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
