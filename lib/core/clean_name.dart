/// Kanal adı temizliği: "(1080p)" ve "[Not 24/7]" gibi etiketleri ayırır.
library;

class CleanName {
  const CleanName({required this.name, required this.quality, required this.note});

  final String name;
  final String quality;
  final String note;
}

final _parenQuality = RegExp(r'\((\d{3,4}p)\)', caseSensitive: false);
final _bracketTags = RegExp(r'\[([^\]]+)\]');
final _qualityToken = RegExp(
  r'\b(FHD|UHD|4K|HD|SD)\b(?=\s*\(|\s*$|\s*\[)',
  caseSensitive: false,
);
final _allBrackets = RegExp(r'\[[^\]]*\]');
final _spaces = RegExp(r'\s{2,}');
final _trailingSeparator = RegExp(r'\s*[-–|]\s*$');
final _corner4k = RegExp(r'\b4K\b|\bUHD\b', caseSensitive: false);
final _cornerFhd = RegExp(r'\bFHD\b', caseSensitive: false);

/// "Kanal D (1080p) [Not 24/7]" -> ad: "Kanal D", kalite: "1080p", not: "Not 24/7".
CleanName cleanName(String? raw) {
  var name = (raw ?? '').trim();
  var quality = '';
  var note = '';

  final paren = _parenQuality.firstMatch(name);
  if (paren != null) quality = paren.group(1)!;

  final tags = _bracketTags.allMatches(name).map((m) => m.group(1)!).toList();
  if (tags.isNotEmpty) note = tags.join(' · ');

  name = name.replaceAll(_parenQuality, '');
  name = name.replaceAllMapped(_qualityToken, (match) {
    if (quality.isEmpty) quality = match.group(1)!.toUpperCase();
    return '';
  });
  name = name
      .replaceAll(_allBrackets, '')
      .replaceAll(_spaces, ' ')
      .replaceAll(_trailingSeparator, '')
      .trim();

  if (quality.isEmpty && _corner4k.hasMatch(name)) quality = '4K';
  if (quality.isEmpty && _cornerFhd.hasMatch(name)) quality = '1080p';

  if (name.isEmpty) name = 'İsimsiz Kanal';
  return CleanName(name: name, quality: quality, note: note);
}

final _tvgCountry = RegExp(r'\.([a-z]{2,3})@', caseSensitive: false);

/// "00sReplay.us@SD" -> "us".
String countryCode(String tvgId) {
  final match = _tvgCountry.firstMatch(tvgId);
  return match == null ? '' : match.group(1)!.toLowerCase();
}
