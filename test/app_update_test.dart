import 'package:bau_emb/data/app_update/github_release.dart';
import 'package:bau_emb/data/app_update/version_compare.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseVersionTriple', () {
    test('strips v prefix and build suffix', () {
      expect(parseVersionTriple('v1.2.3'), (1, 2, 3));
      expect(parseVersionTriple('1.0.0+1'), (1, 0, 0));
    });
  });

  group('isRemoteVersionNewer', () {
    test('compares semver parts', () {
      expect(isRemoteVersionNewer('1.0.0', 'v1.0.1'), isTrue);
      expect(isRemoteVersionNewer('1.0.1', '1.0.0'), isFalse);
      expect(isRemoteVersionNewer('1.0.0', '1.0.0'), isFalse);
      expect(isRemoteVersionNewer('0.9.9', '1.0.0'), isTrue);
    });
  });

  group('parseLatestReleaseApk', () {
    test('picks first apk asset', () {
      const body = '''
{
  "tag_name": "v1.2.0",
  "assets": [
    {"name": "notes.txt", "browser_download_url": "https://example.com/n.txt"},
    {"name": "packinventering-1.2.0.apk", "browser_download_url": "https://example.com/a.apk"}
  ]
}
''';
      final release = parseLatestReleaseApk(body);
      expect(release, isNotNull);
      expect(release!.versionTag, 'v1.2.0');
      expect(release.apkFileName, 'packinventering-1.2.0.apk');
      expect(release.apkDownloadUrl, 'https://example.com/a.apk');
    });

    test('returns null without apk', () {
      expect(
        parseLatestReleaseApk('{"tag_name":"v1.0.0","assets":[]}'),
        isNull,
      );
    });
  });
}
