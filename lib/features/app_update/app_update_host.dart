import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/app_update/apk_installer.dart';
import '../../data/app_update/app_update_service.dart';
import '../../data/app_update/github_release.dart';
import '../../providers/providers.dart';
import '../../strings_sv.dart';

/// Runs a one-shot update check after first frame and shows a dialog when needed.
class AppUpdateHost extends ConsumerStatefulWidget {
  const AppUpdateHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppUpdateHost> createState() => _AppUpdateHostState();
}

class _AppUpdateHostState extends ConsumerState<AppUpdateHost> {
  var _checked = false;
  var _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkOnce());
  }

  Future<void> _checkOnce() async {
    if (_checked || !mounted) return;
    _checked = true;
    final service = ref.read(appUpdateServiceProvider);
    final result = await service.checkForUpdate();
    if (!mounted || !result.hasUpdate || result.release == null) return;
    if (_dialogOpen) return;
    _dialogOpen = true;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _UpdateDialog(
        release: result.release!,
        installedVersion: result.installedVersion ?? '',
      ),
    );
    if (mounted) _dialogOpen = false;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _UpdateDialog extends ConsumerStatefulWidget {
  const _UpdateDialog({
    required this.release,
    required this.installedVersion,
  });

  final GitHubApkRelease release;
  final String installedVersion;

  @override
  ConsumerState<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends ConsumerState<_UpdateDialog> {
  var _downloading = false;
  double? _progress;
  String? _error;

  String _displayVersion(String tag) {
    var s = tag.trim();
    if (s.startsWith('v') || s.startsWith('V')) {
      s = s.substring(1);
    }
    return s;
  }

  Future<void> _update() async {
    if (_downloading) return;
    setState(() {
      _downloading = true;
      _error = null;
      _progress = null;
    });
    final service = ref.read(appUpdateServiceProvider);
    try {
      final file = await service.downloadApk(
        widget.release,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _progress = total != null && total > 0 ? received / total : null;
          });
        },
      );
      if (!mounted) return;
      final canInstall = await ApkInstaller.canRequestPackageInstalls();
      if (!canInstall) {
        await ApkInstaller.openInstallPermissionSettings();
        if (mounted) {
          setState(() {
            _downloading = false;
            _error = StringsSv.updateNeedInstallPermission;
          });
        }
        return;
      }
      final started = await ApkInstaller.installApk(file);
      if (!mounted) return;
      if (!started) {
        setState(() {
          _downloading = false;
          _error = StringsSv.updateInstallFailed;
        });
        return;
      }
      Navigator.of(context).pop();
    } on AppUpdateException catch (e) {
      if (mounted) {
        setState(() {
          _downloading = false;
          _error = e.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _downloading = false;
          _error = '${StringsSv.errorPrefix}$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final newVer = _displayVersion(widget.release.versionTag);
    return AlertDialog(
      title: const Text(StringsSv.updateAvailableTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(StringsSv.updateAvailableBody(newVer, widget.installedVersion)),
          if (_downloading) ...[
            const SizedBox(height: 16),
            if (_progress != null)
              LinearProgressIndicator(value: _progress)
            else
              const LinearProgressIndicator(),
            const SizedBox(height: 8),
            const Text(
              StringsSv.updateDownloading,
              textAlign: TextAlign.center,
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _downloading
              ? null
              : () => Navigator.of(context).pop(),
          child: const Text(StringsSv.updateLater),
        ),
        FilledButton(
          onPressed: _downloading ? null : _update,
          child: const Text(StringsSv.updateNow),
        ),
      ],
    );
  }
}
