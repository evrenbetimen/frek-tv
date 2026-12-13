import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/core/channels.dart';
import 'package:frek_tv/core/library_query.dart';
import 'package:frek_tv/core/models.dart';

const _playlist = '''
#EXTM3U
#EXTINF:-1 tvg-id="TRT1.tr@HD" group-title="News",TRT 1 (1080p)
http://x/trt1
#EXTINF:-1 tvg-id="ATV.tr@SD" group-title="News",ATV
http://x/atv
#EXTINF:-1 tvg-id="beIN.us@4K" group-title="Sports",beIN Sports 4K
http://x/bein
#EXTINF:-1 tvg-id="Cartoon.us@720p" group-title="Kids",Cartoon Network (720p)
http://x/cartoon
#EXTINF:-1 tvg-id="Cagri.tr@HD" group-title="Series",Çağrı Televizyonu (1080p)
http://x/cagri
#EXTINF:-1 tvg-id="Film.de@HD" group-title="Movies",Kino HD
http://x/kino
''';

List<Channel> get _channels => parseChannels(_playlist);

LibraryQuery _query({
  String search = '',
  String category = '',
  String country = '',
  QualityBand quality = QualityBand.any,
  SortOrder sort = SortOrder.az,
  LibraryMode mode = LibraryMode.all,
}) => LibraryQuery(
  search: search,
  category: category,
  country: country,
  quality: quality,
  sort: sort,
  mode: mode,
);

List<Channel> _select(LibraryQuery query, {List<Channel>? favorites, List<Channel>? recent}) =>
    selectChannels(
      channels: _channels,
      favorites: favorites ?? const [],
      recent: recent ?? const [],
      query: query,
    );

void main() {
  group('arama', () {
    test('"cagri" Türkçe karakterli "Çağrı"yı bulur', () {
      final result = _select(_query(search: 'cagri'));
      expect(result.map((c) => c.name), ['Çağrı Televizyonu']);
    });

    test('aksanlı arama da aynı sonucu verir', () {
      final result = _select(_query(search: 'çağrı'));
      expect(result.map((c) => c.name), ['Çağrı Televizyonu']);
    });

    test('büyük harf duyarsız', () {
      final result = _select(_query(search: 'TRT'));
      expect(result, hasLength(1));
    });

    test('kategori ve ülke adıyla arama', () {
      expect(_select(_query(search: 'spor')).map((c) => c.name), ['beIN Sports']);
      expect(_select(_query(search: 'almanya')).map((c) => c.name), ['Kino']);
    });

    test('boş arama tüm listeyi döner', () {
      expect(_select(_query()), hasLength(6));
      expect(_select(_query(search: '   ')), hasLength(6));
    });
  });

  group('filtreler', () {
    test('kategori', () {
      final result = _select(_query(category: 'News'));
      expect(result.map((c) => c.name).toSet(), {'ATV', 'TRT 1'});
    });

    test('ülke', () {
      final result = _select(_query(country: 'tr'));
      expect(result.map((c) => c.name).toSet(), {'ATV', 'TRT 1', 'Çağrı Televizyonu'});
    });

    test('kalite bandı: 4K yalnızca UHD kanalları getirir', () {
      expect(_select(_query(quality: QualityBand.uhd)).map((c) => c.name), ['beIN Sports']);
    });

    test('kalite bandı: 1080p ve HD', () {
      expect(
        _select(_query(quality: QualityBand.fullHd)).map((c) => c.name).toSet(),
        {'TRT 1', 'Çağrı Televizyonu'},
      );
      expect(
        _select(_query(quality: QualityBand.hd)).map((c) => c.name).toSet(),
        {'Cartoon Network', 'Kino'},
      );
    });

    test('kalite bandı: SD', () {
      expect(_select(_query(quality: QualityBand.sd)), isEmpty);
    });

    test('filtreler birleşir', () {
      final result = _select(_query(category: 'News', quality: QualityBand.fullHd));
      expect(result.map((c) => c.name), ['TRT 1']);
    });
  });

  group('sıralama', () {
    test('A → Z Türkçe sıralama', () {
      final result = _select(_query(sort: SortOrder.az));
      expect(result.map((c) => c.name).toList(), [
        'ATV',
        'beIN Sports',
        'Cartoon Network',
        'Çağrı Televizyonu',
        'Kino',
        'TRT 1',
      ]);
    });

    test('Z → A', () {
      final result = _select(_query(sort: SortOrder.za));
      expect(result.first.name, 'TRT 1');
      expect(result.last.name, 'ATV');
    });

    test('kategoriye göre', () {
      final result = _select(_query(sort: SortOrder.category));
      expect(result.map((c) => c.name).toList(), [
        'Cartoon Network',
        'Çağrı Televizyonu',
        'Kino',
        'ATV',
        'TRT 1',
        'beIN Sports',
      ]);
    });

    test('ülkeye göre', () {
      final result = _select(_query(sort: SortOrder.country));
      expect(result.map((c) => c.country).toList(), ['de', 'tr', 'tr', 'tr', 'us', 'us']);
    });
  });

  group('modlar', () {
    test('favoriler yalnızca favori listesini döner (sıra korunur)', () {
      final favorites = _channels.where((c) => c.name == 'Kino' || c.name == 'ATV').toList();
      final result = _select(_query(mode: LibraryMode.favorites), favorites: favorites);
      expect(result.map((c) => c.name).toList(), ['ATV', 'Kino']);
    });

    test('son izlenenler', () {
      final recent = [_channels[2]];
      final result = _select(_query(mode: LibraryMode.recent), recent: recent);
      expect(result.map((c) => c.name), ['beIN Sports']);
    });

    test('mod içinde arama ve filtre uygulanır', () {
      final favorites = _channels.where((c) => c.name == 'Kino' || c.name == 'ATV').toList();
      final result = _select(
        _query(mode: LibraryMode.favorites, search: 'atv'),
        favorites: favorites,
      );
      expect(result.map((c) => c.name), ['ATV']);
    });
  });

  group('sayaçlar', () {
    test('kategori sayaçları', () {
      final counts = tallyCategories(_channels);
      expect(counts['News'], 2);
      expect(counts['Sports'], 1);
      expect(counts.values.reduce((a, b) => a + b), 6);
    });

    test('ülke sayaçları', () {
      final counts = tallyCountries(_channels);
      expect(counts['tr'], 3);
      expect(counts['us'], 2);
      expect(counts['de'], 1);
    });
  });
}
