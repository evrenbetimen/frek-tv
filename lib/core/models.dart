/// Frek TV — kanal modeli.
///
/// `M3uEntry` ayrıştırıcının ürettiği ham kayıttır; `Channel` arayüzün
/// kullandığı zenginleştirilmiş hâlidir (temiz ad, kalite, ülke, arama metni).
library;

class M3uEntry {
  const M3uEntry({
    required this.name,
    required this.url,
    this.logo = '',
    this.group = 'Undefined',
    this.tvgId = '',
    this.tvgName = '',
    this.userAgent = '',
  });

  final String name;
  final String url;
  final String logo;
  final String group;
  final String tvgId;
  final String tvgName;
  final String userAgent;
}

class Channel {
  const Channel({
    required this.index,
    required this.name,
    required this.url,
    this.logo = '',
    this.group = 'Undefined',
    this.tvgId = '',
    this.tvgName = '',
    this.userAgent = '',
    this.quality = '',
    this.note = '',
    this.country = '',
    this.searchText = '',
  });

  /// Kaynak listedeki sıra (grid sıralaması sıralamadan bağımsız kalsın diye).
  final int index;
  final String name;
  final String url;
  final String logo;
  final String group;
  final String tvgId;
  final String tvgName;
  final String userAgent;
  final String quality;
  final String note;
  final String country;

  /// Türkçe karakter duyarsız, küçük harfe indirgenmiş arama metni.
  final String searchText;

  /// Favori ve son izlenen kayıtlarında kullanılan kararlı anahtar.
  String get key => '$name||$url';

  bool get hasLogo => logo.trim().isNotEmpty;

  Channel copyWith({int? index, String? name, String? searchText}) => Channel(
    index: index ?? this.index,
    name: name ?? this.name,
    url: url,
    logo: logo,
    group: group,
    tvgId: tvgId,
    tvgName: tvgName,
    userAgent: userAgent,
    quality: quality,
    note: note,
    country: country,
    searchText: searchText ?? this.searchText,
  );
}
