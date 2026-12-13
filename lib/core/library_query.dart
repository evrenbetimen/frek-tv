/// Kütüphane filtresi, araması ve sıralaması — arayüzden bağımsız saf fonksiyonlar.
library;

import 'catalog.dart';
import 'models.dart';
import 'text.dart';

enum LibraryMode { all, favorites, recent }

enum QualityBand {
  any('Tümü'),
  uhd('4K / UHD'),
  fullHd('Full HD 1080p'),
  hd('HD'),
  sd('SD');

  const QualityBand(this.label);

  final String label;
}

enum SortOrder {
  az('A → Z'),
  za('Z → A'),
  category('Kategoriye göre'),
  country('Ülkeye göre');

  const SortOrder(this.label);

  final String label;
}

class LibraryQuery {
  const LibraryQuery({
    this.search = '',
    this.category = '',
    this.country = '',
    this.quality = QualityBand.any,
    this.sort = SortOrder.az,
    this.mode = LibraryMode.all,
  });

  /// Ham arama metni (arama sırasında küçük harfli hâli normalize edilir).
  final String search;
  final String category;
  final String country;
  final QualityBand quality;
  final SortOrder sort;
  final LibraryMode mode;

  String get normalizedSearch => norm(search);

  bool get hasFilters =>
      search.trim().isNotEmpty ||
      category.isNotEmpty ||
      country.isNotEmpty ||
      quality != QualityBand.any;

  LibraryQuery copyWith({
    String? search,
    String? category,
    String? country,
    QualityBand? quality,
    SortOrder? sort,
    LibraryMode? mode,
  }) => LibraryQuery(
    search: search ?? this.search,
    category: category ?? this.category,
    country: country ?? this.country,
    quality: quality ?? this.quality,
    sort: sort ?? this.sort,
    mode: mode ?? this.mode,
  );
}

/// Kalite etiketini 4K / 1080p / HD / SD bandına eşler.
bool matchesQuality(String quality, QualityBand band) {
  final q = norm(quality);
  switch (band) {
    case QualityBand.any:
      return true;
    case QualityBand.uhd:
      return q.contains('4k') || q.contains('uhd');
    case QualityBand.fullHd:
      return q.contains('1080') || q.contains('fhd');
    case QualityBand.hd:
      return q == 'hd' || q.contains('720');
    case QualityBand.sd:
      return q == 'sd' || q.contains('576') || q.contains('480') || q.contains('360');
  }
}

List<Channel> _applySort(List<Channel> input, SortOrder sort) {
  final list = [...input];
  switch (sort) {
    case SortOrder.az:
      list.sort((a, b) => compareTr(a.name, b.name));
    case SortOrder.za:
      list.sort((a, b) => compareTr(b.name, a.name));
    case SortOrder.category:
      list.sort((a, b) {
        final byCategory = compareTr(
          categoryInfo(a.group).label,
          categoryInfo(b.group).label,
        );
        return byCategory != 0 ? byCategory : compareTr(a.name, b.name);
      });
    case SortOrder.country:
      list.sort((a, b) {
        final byCountry = compareTr(
          a.country.isEmpty ? 'zz' : a.country,
          b.country.isEmpty ? 'zz' : b.country,
        );
        return byCountry != 0 ? byCountry : compareTr(a.name, b.name);
      });
  }
  return list;
}

/// Kütüphane için kanal listesini üretir: mod seçimi → filtreler → arama → sıralama.
List<Channel> selectChannels({
  required List<Channel> channels,
  required List<Channel> favorites,
  required List<Channel> recent,
  required LibraryQuery query,
}) {
  var pool = switch (query.mode) {
    LibraryMode.all => channels,
    LibraryMode.favorites => favorites,
    LibraryMode.recent => recent,
  };

  if (query.category.isNotEmpty) {
    pool = pool.where((c) => categoryKey(c.group) == query.category).toList();
  }
  if (query.country.isNotEmpty) {
    pool = pool.where((c) => c.country == query.country).toList();
  }
  if (query.quality != QualityBand.any) {
    pool = pool.where((c) => matchesQuality(c.quality, query.quality)).toList();
  }
  final needle = query.normalizedSearch;
  if (needle.isNotEmpty) {
    pool = pool.where((c) => c.searchText.contains(needle)).toList();
  }

  return _applySort(pool, query.sort);
}

/// Kategori sayaçları: anahtar → kanal sayısı.
Map<String, int> tallyCategories(List<Channel> channels) {
  final counts = <String, int>{};
  for (final channel in channels) {
    final key = categoryKey(channel.group);
    counts[key] = (counts[key] ?? 0) + 1;
  }
  return counts;
}

/// Ülke sayaçları: kod → kanal sayısı.
Map<String, int> tallyCountries(List<Channel> channels) {
  final counts = <String, int>{};
  for (final channel in channels) {
    if (channel.country.isEmpty) continue;
    counts[channel.country] = (counts[channel.country] ?? 0) + 1;
  }
  return counts;
}
