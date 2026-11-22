import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../strings_sv.dart';
import 'github_release.dart';
import 'version_compare.dart';

const _githubLatestUrl =
    'https://api.github.com/repos/Mahinika/BauEmb/releases/latest';
const _githubUserAgent = 'BauEmb-Packinventering';

class AppUpdateCheckResult {
  const AppUpdateCheckResult.none()
      : release = null,
        installedVersion = null;

  const AppUpdateCheckResult.available(this.release, this.installedVersion);

  final GitHubApkRelease? release;
  final String? installedVersion;

  bool get hasUpdate => release != null;
}

class AppUpdateService {
  AppUpdateService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  void dispose() => _client.close();

  Future<AppUpdateCheckResult> checkForUpdate() async {
    if (kIsWeb || !Platform.isAndroid) {
      return const AppUpdateCheckResult.none();
    }
    try {
      final info = await PackageInfo.fromPlatform();
      final response = await _client
          .get(
            Uri.parse(_githubLatestUrl),
            headers: const {'User-Agent': _githubUserAgent},
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode >= 400) {
        return const AppUpdateCheckResult.none();
      }
      final release = parseLatestReleaseApk(response.body);
      if (release == null) {
        return const AppUpdateCheckResult.none();
      }
      if (!isRemoteVersionNewer(info.version, release.versionTag)) {
        return const AppUpdateCheckResult.none();
      }
      return AppUpdateCheckResult.available(release, info.version);
    } catch (_) {
      return const AppUpdateCheckResult.none();
    }
  }

  /// Assets are only accepted from this repository's own release path, so a
  /// doctored API response cannot point the installer at another host.
  static const _downloadUrlPrefix =
      'https://github.com/Mahinika/BauEmb/releases/download/';

  Future<File> downloadApk(
    GitHubApkRelease release, {
    void Function(int received, int? total)? onProgress,
  }) async {
    final uri = Uri.tryParse(release.apkDownloadUrl);
    if (uri == null ||
        uri.scheme != 'https' ||
        !release.apkDownloadUrl.startsWith(_downloadUrlPrefix)) {
      throw AppUpdateException(StringsSv.updateInvalidDownload);
    }

    final request = http.Request('GET', uri);
    request.headers['User-Agent'] = _githubUserAgent;
    final streamed = await _client.send(request).timeout(
      const Duration(minutes: 10),
    );
    if (streamed.statusCode >= 400) {
      throw AppUpdateException('Nedladdning misslyckades (HTTP ${streamed.statusCode})');
    }
    final totalBytes = streamed.contentLength;
    final dir = await getTemporaryDirectory();
    // A dedicated folder keeps the FileProvider grant as narrow as possible
    // (see android/app/src/main/res/xml/file_paths.xml).
    final apkDir = Directory(p.join(dir.path, 'apk'));
    await apkDir.create(recursive: true);
    await _deleteOldApks(apkDir);
    final file = File(p.join(apkDir.path, _safeFileName(release.apkFileName)));

    var received = 0;
    try {
      final sink = file.openWrite();
      try {
        await for (final chunk in streamed.stream) {
          received += chunk.length;
          sink.add(chunk);
          onProgress?.call(
            received,
            totalBytes != null && totalBytes > 0 ? totalBytes : null,
          );
        }
      } finally {
        await sink.close();
      }
      await _verifyDownloadedApk(file, expectedLength: totalBytes);
    } catch (_) {
      await _deleteQuietly(file);
      rethrow;
    }
    return file;
  }

  /// Rejects truncated files and anything that is not a zip/APK container.
  ///
  /// This is a cheap sanity check, not a signature check: a full guarantee
  /// needs the release asset's SHA-256 compared here (add `package:crypto`),
  /// or `apksigner verify` before handing the file to the installer.
  Future<void> _verifyDownloadedApk(File file, {int? expectedLength}) async {
    final length = await file.length();
    if (length == 0 ||
        (expectedLength != null && expectedLength > 0 && length != expectedLength)) {
      throw AppUpdateException(StringsSv.updateInvalidDownload);
    }
    final header = await file.openRead(0, 2).first;
    if (header.length < 2 || header[0] != 0x50 || header[1] != 0x4B) {
      throw AppUpdateException(StringsSv.updateInvalidDownload);
    }
  }

  /// Keeps one `.apk` in the cache instead of growing with every attempt.
  Future<void> _deleteOldApks(Directory dir) async {
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.toLowerCase().endsWith('.apk')) {
        await _deleteQuietly(entity);
      }
    }
  }

  /// Never lets the file name leave the target directory or pick a new one.
  String _safeFileName(String raw) {
    final base = p.basename(raw).replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (base.isEmpty || base == '.' || base == '..') {
      return 'packinventering.apk';
    }
    return base.toLowerCase().endsWith('.apk') ? base : '$base.apk';
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Best effort: a leftover cache file is harmless.
    }
  }
}

class AppUpdateException implements Exception {
  AppUpdateException(this.message);
  final String message;

  @override
  String toString() => message;
}
