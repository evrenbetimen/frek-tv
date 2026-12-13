/// iptv-org kategori ve ülke sözlükleri (Türkçe karşılıklarıyla).
library;

class CategoryInfo {
  const CategoryInfo({
    required this.key,
    required this.label,
    required this.icon,
    required this.color,
    this.all = const [],
  });

  final String key;
  final String label;
  final String icon;
  final int color;

  /// `group-title` içindeki tüm parçalar (Türkçe etiketlerle).
  final List<String> all;
}

class _Category {
  const _Category(this.label, this.icon, this.color);

  final String label;
  final String icon;
  final int color;
}

const _categories = <String, _Category>{
  'General': _Category('Genel', 'tv', 0xFF22D3EE),
  'Undefined': _Category('Diğer', 'layers', 0xFF8B93A7),
  'News': _Category('Haber', 'newspaper', 0xFFFF7A7A),
  'Entertainment': _Category('Eğlence', 'spark', 0xFFF472B6),
  'Religious': _Category('Din', 'book', 0xFFA78BFA),
  'Music': _Category('Müzik', 'music', 0xFF34D399),
  'Movies': _Category('Film', 'film', 0xFFFBBF24),
  'Sports': _Category('Spor', 'trophy', 0xFF4ADE80),
  'Series': _Category('Dizi', 'monitor', 0xFF60A5FA),
  'Kids': _Category('Çocuk', 'smile', 0xFFF9A8D4),
  'Documentary': _Category('Belgesel', 'compass', 0xFF38BDF8),
  'Legislative': _Category('Meclis', 'flag', 0xFF94A3B8),
  'Education': _Category('Eğitim', 'book', 0xFF22D3EE),
  'Comedy': _Category('Komedi', 'smile', 0xFFFDE047),
  'Culture': _Category('Kültür', 'spark', 0xFFC084FC),
  'Lifestyle': _Category('Yaşam', 'heart', 0xFFFB7185),
  'Shop': _Category('Alışveriş', 'bag', 0xFFF472B6),
  'Business': _Category('İş Dünyası', 'briefcase', 0xFF60A5FA),
  'Animation': _Category('Animasyon', 'spark', 0xFFF0ABFC),
  'Classic': _Category('Klasik', 'film', 0xFFD4C5A9),
  'Outdoor': _Category('Doğa', 'compass', 0xFF4ADE80),
  'Travel': _Category('Seyahat', 'globe', 0xFF38BDF8),
  'Family': _Category('Aile', 'heart', 0xFFFCA5A5),
  'Cooking': _Category('Yemek', 'flame', 0xFFFB923C),
  'Auto': _Category('Otomobil', 'car', 0xFF94A3B8),
  'Weather': _Category('Hava', 'cloud', 0xFF7DD3FC),
  'Science': _Category('Bilim', 'zap', 0xFF818CF8),
  'Public': _Category('Kamu', 'flag', 0xFF94A3B8),
  'MusicVideos': _Category('Müzik Klipleri', 'music', 0xFF2DD4BF),
  'Radio': _Category('Radyo', 'satellite', 0xFF94A3B8),
};

const fallbackCategory = _Category('Diğer', 'layers', 0xFF8B93A7);

/// Kategorileri sabit bir sıralama ile döner (grid ve yan ray için).
List<String> get categoryKeys => _categories.keys.toList(growable: false);

bool isKnownCategory(String key) => _categories.containsKey(key);

/// `group-title` → ilk geçerli kategori anahtarı.
String categoryKey(String group) {
  final first = (group.isEmpty ? 'Undefined' : group).split(';').first.trim();
  return _categories.containsKey(first) ? first : 'Undefined';
}

CategoryInfo categoryInfo(String group) {
  final key = categoryKey(group);
  final entry = _categories[key] ?? fallbackCategory;
  final pieces = group
      .split(';')
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .map((part) => _categories[part]?.label ?? part)
      .toList();
  return CategoryInfo(
    key: key,
    label: entry.label,
    icon: entry.icon,
    color: entry.color,
    all: pieces.isEmpty ? [entry.label] : pieces,
  );
}

const _countries = <String, String>{
  'tr': 'Türkiye',
  'us': 'ABD',
  'gb': 'Birleşik Krallık',
  'de': 'Almanya',
  'fr': 'Fransa',
  'it': 'İtalya',
  'es': 'İspanya',
  'pt': 'Portekiz',
  'nl': 'Hollanda',
  'be': 'Belçika',
  'ru': 'Rusya',
  'ua': 'Ukrayna',
  'by': 'Belarus',
  'pl': 'Polonya',
  'cz': 'Çekya',
  'sk': 'Slovakya',
  'si': 'Slovenya',
  'hu': 'Macaristan',
  'ro': 'Romanya',
  'bg': 'Bulgaristan',
  'gr': 'Yunanistan',
  'cy': 'Kıbrıs',
  'mt': 'Malta',
  'rs': 'Sırbistan',
  'ba': 'Bosna-Hersek',
  'mk': 'Kuzey Makedonya',
  'me': 'Karadağ',
  'al': 'Arnavutluk',
  'xk': 'Kosova',
  'hr': 'Hırvatistan',
  'se': 'İsveç',
  'no': 'Norveç',
  'dk': 'Danimarka',
  'fi': 'Finlandiya',
  'is': 'İzlanda',
  'ie': 'İrlanda',
  'lu': 'Lüksemburg',
  'at': 'Avusturya',
  'ch': 'İsviçre',
  'lt': 'Litvanya',
  'lv': 'Letonya',
  'ee': 'Estonya',
  'md': 'Moldova',
  'kz': 'Kazakistan',
  'uz': 'Özbekistan',
  'az': 'Azerbaycan',
  'ge': 'Gürcistan',
  'am': 'Ermenistan',
  'kg': 'Kırgızistan',
  'il': 'İsrail',
  'sa': 'Suudi Arabistan',
  'ae': 'BAE',
  'qa': 'Katar',
  'kw': 'Kuveyt',
  'bh': 'Bahreyn',
  'om': 'Umman',
  'iq': 'Irak',
  'ir': 'İran',
  'sy': 'Suriye',
  'lb': 'Lübnan',
  'jo': 'Ürdün',
  'ye': 'Yemen',
  'eg': 'Mısır',
  'ma': 'Fas',
  'tn': 'Tunus',
  'dz': 'Cezayir',
  'ly': 'Libya',
  'sd': 'Sudan',
  'ng': 'Nijerya',
  'ke': 'Kenya',
  'gh': 'Gana',
  'et': 'Etiyopya',
  'za': 'Güney Afrika',
  'in': 'Hindistan',
  'pk': 'Pakistan',
  'bd': 'Bangladeş',
  'lk': 'Sri Lanka',
  'cn': 'Çin',
  'jp': 'Japonya',
  'kr': 'Güney Kore',
  'tw': 'Tayvan',
  'hk': 'Hong Kong',
  'th': 'Tayland',
  'vn': 'Vietnam',
  'id': 'Endonezya',
  'my': 'Malezya',
  'ph': 'Filipinler',
  'sg': 'Singapur',
  'au': 'Avustralya',
  'nz': 'Yeni Zelanda',
  'mn': 'Moğolistan',
  'br': 'Brezilya',
  'ar': 'Arjantin',
  'mx': 'Meksika',
  'co': 'Kolombiya',
  'cl': 'Şili',
  'pe': 'Peru',
  've': 'Venezuela',
  'uy': 'Uruguay',
  'bo': 'Bolivya',
  'ec': 'Ekvador',
  'ca': 'Kanada',
  'tm': 'Türkmenistan',
  'tj': 'Tacikistan',
  'af': 'Afganistan',
};

String countryName(String code) => _countries[code] ?? '';

bool isKnownCountry(String code) => _countries.containsKey(code);
