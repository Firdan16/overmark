/// Version strings for What's New: `1.4`, `1.4.0`, `1.4.0+12`, and
/// `1.5.0-beta.2` are all understood, the way pub and semver order them.
///
/// Internal; not exported from the package.
library;

/// [version] without build metadata or surrounding spaces, with the core
/// padded to three numbers: `1.4+7` becomes `1.4.0`.
String normalizeOvermarkVersion(String version) {
  final _Version v = _Version.parse(version);
  final String core = v.core.join('.');
  return v.pre.isEmpty ? core : '$core-${v.pre.join('.')}';
}

/// Negative when [a] is older than [b], zero when they are the same release,
/// positive when [a] is newer. Build metadata (`+12`) is ignored, and a
/// pre-release (`2.0.0-beta`) comes before its release.
int compareOvermarkVersions(String a, String b) {
  final _Version x = _Version.parse(a);
  final _Version y = _Version.parse(b);
  for (int i = 0; i < 3; i++) {
    final int byPart = _compareIdentifier(x.core[i], y.core[i]);
    if (byPart != 0) return byPart;
  }
  if (x.pre.isEmpty || y.pre.isEmpty) {
    // A release outranks any of its pre-releases.
    return (x.pre.isEmpty ? 1 : 0) - (y.pre.isEmpty ? 1 : 0);
  }
  final int shared = x.pre.length < y.pre.length ? x.pre.length : y.pre.length;
  for (int i = 0; i < shared; i++) {
    final int byPart = _compareIdentifier(x.pre[i], y.pre[i]);
    if (byPart != 0) return byPart;
  }
  return x.pre.length.compareTo(y.pre.length);
}

/// Numbers compare as numbers and before words; words compare as text.
int _compareIdentifier(String a, String b) {
  final int? m = int.tryParse(a);
  final int? n = int.tryParse(b);
  if (m != null && n != null) return m.compareTo(n);
  if (m != null) return -1;
  if (n != null) return 1;
  return a.compareTo(b);
}

class _Version {
  const _Version(this.core, this.pre);

  factory _Version.parse(String raw) {
    String text = raw.trim();
    if (text.startsWith('v') || text.startsWith('V')) text = text.substring(1);
    final int plus = text.indexOf('+');
    if (plus >= 0) text = text.substring(0, plus);
    final int dash = text.indexOf('-');
    final String coreText = dash >= 0 ? text.substring(0, dash) : text;
    final String preText = dash >= 0 ? text.substring(dash + 1) : '';
    final List<String> core = <String>[
      for (final String part in coreText.split('.'))
        if (part.isNotEmpty) _trimZeros(part),
    ];
    while (core.length < 3) {
      core.add('0');
    }
    return _Version(
      core.take(3).toList(),
      <String>[
        for (final String part in preText.split('.'))
          if (part.isNotEmpty) part,
      ],
    );
  }

  final List<String> core;
  final List<String> pre;

  static String _trimZeros(String part) {
    final int? n = int.tryParse(part);
    return n == null ? part : '$n';
  }
}
