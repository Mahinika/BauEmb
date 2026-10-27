import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class ApkInstaller {
  static const _channel = MethodChannel('se.bauemb.bau_emb/apk_install');

  /// Opens the system package installer, or settings to allow installs.
  /// Returns false if the user must grant permission in settings first.
  static Future<bool> installApk(File apkFile) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    final path = apkFile.path;
    final result = await _channel.invokeMethod<bool>('installApk', {'path': path});
    return result ?? false;
  }

  static Future<bool> canRequestPackageInstalls() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    final result =
        await _channel.invokeMethod<bool>('canRequestPackageInstalls');
    return result ?? false;
  }

  static Future<void> openInstallPermissionSettings() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _channel.invokeMethod<void>('openInstallPermissionSettings');
  }
}
