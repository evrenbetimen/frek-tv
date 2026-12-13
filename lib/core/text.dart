/// Türkçe metin yardımcıları: arama normalizasyonu, büyük/küçük harf ve bayrak.
library;

const _turkishUpperToLower = {
  'I': 'ı',
  'İ': 'i',
  'Ç': 'ç',
  'Ğ': 'ğ',
  'Ö': 'ö',
  'Ş': 'ş',
  'Ü': 'ü',
};

/// `toLowerCase()` Türkçe `I`/`İ` ayrımını bilmez; bu yardımcı bilir.
String trLower(String input) {
  final out = StringBuffer();
  for (final rune in input.runes) {
    final ch = String.fromCharCode(rune);
    out.write(_turkishUpperToLower[ch] ?? ch.toLowerCase());
  }
  return out.toString();
}

final _nonAlnum = RegExp(r'[^a-z0-9]+');

/// Arama için sadeleştirir: "İSTANBUL Işık Çağ" -> "istanbul isik cag".
String norm(String? input) {
  final lowered = trLower(input ?? '');
  final folded = lowered
      .replaceAll('ı', 'i')
      .replaceAll('ş', 's')
      .replaceAll('ğ', 'g')
      .replaceAll('ü', 'u')
      .replaceAll('ö', 'o')
      .replaceAll('ç', 'c')
      .replaceAll('â', 'a')
      .replaceAll('î', 'i')
      .replaceAll('û', 'u');
  return folded.replaceAll(_nonAlnum, ' ').trim();
}

/// İki harfli ülke kodunu bayrak emojisine çevirir; geçersizse boş döner.
String flag(String code) {
  if (code.length != 2) return '';
  final upper = code.toUpperCase();
  final first = upper.codeUnitAt(0);
  final second = upper.codeUnitAt(1);
  if (first < 0x41 || first > 0x5A || second < 0x41 || second > 0x5A) return '';
  return String.fromCharCodes([0x1F1E6 + first - 0x41, 0x1F1E6 + second - 0x41]);
}

final _wordSplit = RegExp(r'[^\p{L}\p{N} ]+', unicode: true);

/// Kanal adından iki harflik kısaltma üretir (logo yoksa yer tutucu).
String initials(String name) {
  final cleaned = name.replaceAll(_wordSplit, ' ').trim();
  final words = cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '?';
  if (words.length == 1) {
    final w = words.first;
    return w.length == 1 ? w.toUpperCase() : w.substring(0, 2).toUpperCase();
  }
  return (words[0][0] + words[1][0]).toUpperCase();
}

const _palette = <int>[
  0xFF22D3EE,
  0xFFA78BFA,
  0xFFA3E635,
  0xFFFBBF24,
  0xFFFB7185,
  0xFF3DDC97,
  0xFF60A5FA,
  0xFFF472B6,
];

/// Adı kararlı bir palet rengine eşler (logo yer tutucu arka planı).
int hashColor(String name) {
  var hash = 0;
  for (final unit in name.codeUnits) {
    hash = (hash * 31 + unit) & 0x7FFFFFFF;
  }
  return _palette[hash % _palette.length];
}

String formatCount(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}$buffer';
}

const _months = [
  'Ocak',
  'Şubat',
  'Mart',
  'Nisan',
  'Mayıs',
  'Haziran',
  'Temmuz',
  'Ağustos',
  'Eylül',
  'Ekim',
  'Kasım',
  'Aralık',
];

const _weekdays = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

String formatClock(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

String formatShortDate(DateTime time) =>
    '${_weekdays[time.weekday - 1]} ${time.day} ${_months[time.month - 1]}';

String formatStamp(DateTime time) {
  final local = time.toLocal();
  return '${local.day.toString().padLeft(2, '0')}.'
      '${local.month.toString().padLeft(2, '0')} '
      '${formatClock(local)}';
}

const _collationSubstitutes = <String, String>{
  'â': 'a{',
  'ç': 'c{',
  'ğ': 'g{',
  'ı': 'h{',
  'î': 'i',
  'ö': 'o{',
  'ş': 's{',
  'û': 'u{',
  'ü': 'u{',
};

/// Türk alfabesi sırasına uygun, ASCII ile karşılaştırılabilir anahtar.
/// "ç" harfi "c"den hemen sonra, "d"den önce gelir.
String collationKey(String input) {
  final lower = trLower(input);
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(_collationSubstitutes[ch] ?? ch);
  }
  return buffer.toString();
}

/// Türkçe sözlük sırası; eşitlikte özgün metin karşılaştırılır (kararlı sıralama).
int compareTr(String a, String b) {
  final diff = collationKey(a).compareTo(collationKey(b));
  return diff != 0 ? diff : a.compareTo(b);
}
