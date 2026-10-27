import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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

  Future<File> downloadApk(
    GitHubApkRelease release, {
    void Function(int received, int? total)? onProgress,
  }) async {
    final request = http.Request('GET', Uri.parse(release.apkDownloadUrl));
    request.headers['User-Agent'] = _githubUserAgent;
    final streamed = await _client.send(request).timeout(
      const Duration(minutes: 10),
    );
    if (streamed.statusCode >= 400) {
      throw AppUpdateException('Nedladdning misslyckades (HTTP ${streamed.statusCode})');
    }
    final totalBytes = streamed.contentLength;
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, release.apkFileName));
    final sink = file.openWrite();
    var received = 0;
    await for (final chunk in streamed.stream) {
      received += chunk.length;
      sink.add(chunk);
      onProgress?.call(
        received,
        totalBytes != null && totalBytes > 0 ? totalBytes : null,
      );
    }
    await sink.close();
    return file;
  }
}

class AppUpdateException implements Exception {
  AppUpdateException(this.message);
  final String message;

  @override
  String toString() => message;
}
