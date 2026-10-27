import 'dart:convert';

class GitHubApkRelease {
  const GitHubApkRelease({
    required this.versionTag,
    required this.apkDownloadUrl,
    required this.apkFileName,
  });

  final String versionTag;
  final String apkDownloadUrl;
  final String apkFileName;
}

/// Picks the first `.apk` asset from a GitHub `releases/latest` JSON body.
GitHubApkRelease? parseLatestReleaseApk(String jsonBody) {
  final decoded = jsonDecode(jsonBody);
  if (decoded is! Map<String, dynamic>) return null;
  final tag = decoded['tag_name'];
  if (tag is! String || tag.isEmpty) return null;
  final assets = decoded['assets'];
  if (assets is! List) return null;
  for (final item in assets) {
    if (item is! Map<String, dynamic>) continue;
    final name = item['name'];
    final url = item['browser_download_url'];
    if (name is String &&
        url is String &&
        name.toLowerCase().endsWith('.apk')) {
      return GitHubApkRelease(
        versionTag: tag,
        apkDownloadUrl: url,
        apkFileName: name,
      );
    }
  }
  return null;
}
