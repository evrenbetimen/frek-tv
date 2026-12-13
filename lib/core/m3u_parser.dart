/// M3U ayrıştırıcı — #EXTINF öznitelikleri, #EXTVLCOPT ve User-Agent desteği.
library;

import 'models.dart';

/// `#EXTINF` satırında öznitelikleri kanal adından ayıran virgülün konumu:
/// tırnak dışındaki ilk virgül. Böylece "Fox 5, New York" gibi adlar bölünmez,
/// `tvg-name="A, B"` gibi tırnaklı değerlerdeki virgüller de atlanır.
int nameSeparator(String line) {
  var quoted = false;
  for (var i = 0; i < line.length; i++) {
    final c = line[i];
    if (c == '"') {
      quoted = !quoted;
    } else if (c == ',' && !quoted) {
      return i;
    }
  }
  return -1;
}

final _attrCache = <String, RegExp>{};

RegExp _attrPattern(String key) => _attrCache.putIfAbsent(
  key,
  () => RegExp('$key="([^"]*)"', caseSensitive: false),
);

String _attr(String attrs, String key) {
  final match = _attrPattern(key).firstMatch(attrs);
  return match == null ? '' : match.group(1)!;
}

final _vlcUserAgent = RegExp(r'http-user-agent=(.*)$', caseSensitive: false);
final _httpUrl = RegExp(r'^https?://', caseSensitive: false);

/// `#EXTM3U` metnini ham kayıtlara dönüştürür.
List<M3uEntry> parseM3u(String? text) {
  final entries = <M3uEntry>[];
  if (text == null || text.isEmpty) return entries;

  Map<String, String>? info;
  var pendingUserAgent = '';

  for (final rawLine in text.split(RegExp(r'\r?\n'))) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;

    if (line.startsWith('#EXTINF')) {
      final comma = nameSeparator(line);
      final attrs = comma >= 0 ? line.substring(0, comma) : line;
      final name = comma >= 0 ? line.substring(comma + 1).trim() : 'İsimsiz Kanal';
      info = {
        'name': name,
        'logo': _attr(attrs, 'tvg-logo'),
        'group': _attr(attrs, 'group-title'),
        'tvgId': _attr(attrs, 'tvg-id'),
        'tvgName': _attr(attrs, 'tvg-name'),
        'ua': _attr(attrs, 'http-user-agent'),
      };
      continue;
    }

    if (line.startsWith('#EXTVLCOPT')) {
      final match = _vlcUserAgent.firstMatch(line);
      if (match != null) pendingUserAgent = match.group(1)!.trim();
      continue;
    }

    if (line.startsWith('#')) continue;
    if (info == null || !_httpUrl.hasMatch(line)) continue;

    final attrUa = info['ua'] ?? '';
    entries.add(
      M3uEntry(
        name: info['name']!,
        url: line,
        logo: info['logo']!,
        group: (info['group']?.isNotEmpty ?? false) ? info['group']! : 'Undefined',
        tvgId: info['tvgId']!,
        tvgName: info['tvgName']!,
        userAgent: attrUa.isNotEmpty ? attrUa : pendingUserAgent,
      ),
    );
    info = null;
    pendingUserAgent = '';
  }

  return entries;
}
