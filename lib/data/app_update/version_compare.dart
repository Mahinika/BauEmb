/// Parses `1.2.3` or `v1.2.3` into comparable triples. Missing parts count as 0.
(int, int, int) parseVersionTriple(String raw) {
  var s = raw.trim();
  if (s.startsWith('v') || s.startsWith('V')) {
    s = s.substring(1);
  }
  final plus = s.indexOf('+');
  if (plus >= 0) {
    s = s.substring(0, plus);
  }
  final parts = s.split('.');
  final major = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
  final minor = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  final patch = parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0;
  return (major, minor, patch);
}

/// True when [remote] is strictly newer than [installed].
bool isRemoteVersionNewer(String installed, String remote) {
  final a = parseVersionTriple(installed);
  final b = parseVersionTriple(remote);
  if (b.$1 != a.$1) return b.$1 > a.$1;
  if (b.$2 != a.$2) return b.$2 > a.$2;
  return b.$3 > a.$3;
}
