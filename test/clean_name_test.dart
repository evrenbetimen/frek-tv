import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/core/catalog.dart';
import 'package:frek_tv/core/channels.dart';
import 'package:frek_tv/core/clean_name.dart';
import 'package:frek_tv/core/m3u_parser.dart';
import 'package:frek_tv/core/text.dart';

void main() {
  group('cleanName', () {
    test('kalite ve köşeli parantez notları ayrılır', () {
      final clean = cleanName('Kanal D (1080p) [Not 24/7]');
      expect(clean.name, 'Kanal D');
      expect(clean.quality, '1080p');
      expect(clean.note, 'Not 24/7');
    });

    test('birden çok not noktayla birleşir', () {
      final clean = cleanName('Show TV HD [Geo-blocked] [Not 24/7]');
      expect(clean.name, 'Show TV');
      expect(clean.quality, 'HD');
      expect(clean.note, 'Geo-blocked · Not 24/7');
    });

    test('addaki 4K kelimesi kalite olarak okunur', () {
      expect(cleanName('beIN SPORTS 4K').quality, '4K');
      expect(cleanName('beIN SPORTS 4K').name, 'beIN SPORTS');
    });

    test('addaki "HD" kelimesi sondaki etiketle karıştırılmaz', () {
      final clean = cleanName('HD Life');
      expect(clean.name, 'HD Life');
      expect(clean.quality, '');
      expect(clean.note, '');
    });

    test('boş ad için varsayılan döner', () {
      expect(cleanName('').name, 'İsimsiz Kanal');
      expect(cleanName('(720p)').name, 'İsimsiz Kanal');
    });

    test('sondaki ayırıcı temizlenir', () {
      expect(cleanName('CNN Türk -').name, 'CNN Türk');
    });
  });

  group('norm — Türkçe duyarsız arama', () {
    test('Türkçe karakterler ve büyük harfler sadeleşir', () {
      expect(norm('İSTANBUL Işık Çağ'), 'istanbul isik cag');
      expect(norm('ŞÖĞÜ'), 'sogu');
      expect(norm('  TRT-1 / HD '), 'trt 1 hd');
      expect(norm(null), '');
    });

    test('Türkçe I/İ ayrımı doğru küçültülür', () {
      expect(trLower('IĞDIR'), 'ığdır');
      expect(trLower('İzmir'), 'izmir');
    });
  });

  group('Türkçe sözlük sırası', () {
    test('ç harfi c ile d arasında sıralanır', () {
      final names = ['Çağrı', 'Ceylan', 'Deniz', 'Cem'];
      names.sort(compareTr);
      expect(names, ['Cem', 'Ceylan', 'Çağrı', 'Deniz']);
    });

    test('ğ, ı, ö, ş, ü doğru yerde', () {
      final names = ['Zeynep', 'Şule', 'Suna', 'Özlem', 'Onur', 'Işık', 'Ilgaz', 'Gül', 'Gülşen'];
      names.sort(compareTr);
      expect(names, ['Gül', 'Gülşen', 'Ilgaz', 'Işık', 'Onur', 'Özlem', 'Suna', 'Şule', 'Zeynep']);
    });
  });

  group('countryCode', () {
    test('tvg-id içinden ülke kodu', () {
      expect(countryCode('TRT1.tr@HD'), 'tr');
      expect(countryCode('00sReplay.US@SD'), 'us');
      expect(countryCode(''), '');
    });
  });

  group('kategoriler', () {
    test('catKey bilinmeyen grupları Undefined yapar', () {
      expect(categoryKey('News;Sports'), 'News');
      expect(categoryKey('Bilinmeyen'), 'Undefined');
      expect(categoryKey(''), 'Undefined');
    });

    test('catInfo Türkçe etiket ve tüm parçaları döner', () {
      final info = categoryInfo('Sports;Kids');
      expect(info.key, 'Sports');
      expect(info.label, 'Spor');
      expect(info.all, ['Spor', 'Çocuk']);
    });

    test('ülke adları Türkçe', () {
      expect(countryName('tr'), 'Türkiye');
      expect(countryName('de'), 'Almanya');
      expect(isKnownCountry('zz'), isFalse);
    });
  });

  group('görsel yardımcılar', () {
    test('initials yalnızca harf/rakam kullanır', () {
      expect(initials('TRT Haber'), 'TH');
      expect(initials('ntv'), 'NT');
      expect(initials("a'); alert(1); ('"), 'AA');
      expect(initials('---'), '?');
    });

    test('flag iki harfli kodu bayrağa çevirir', () {
      expect(flag('tr'), '🇹🇷');
      expect(flag(''), '');
      expect(flag('usa'), '');
      expect(flag('1a'), '');
    });

    test('hashColor kararlı', () {
      expect(hashColor('TRT 1'), hashColor('TRT 1'));
      expect(hashColor('TRT 1'), isA<int>());
    });

    test('formatCount binlik ayırıcı ekler', () {
      expect(formatCount(11234), '11.234');
      expect(formatCount(0), '0');
      expect(formatCount(999), '999');
    });
  });

  group('buildChannels', () {
    test('ham kayıtları zenginleştirir', () {
      final entries = parseM3u(
        '#EXTINF:-1 tvg-id="TRT1.tr@HD" group-title="News;General",TRT 1 (1080p) [Not 24/7]\n'
        'http://x/trt1\n',
      );
      final channels = buildChannels(entries);
      final channel = channels.single;
      expect(channel.index, 0);
      expect(channel.name, 'TRT 1');
      expect(channel.quality, '1080p');
      expect(channel.note, 'Not 24/7');
      expect(channel.country, 'tr');
      expect(channel.key, 'TRT 1||http://x/trt1');
      expect(channel.searchText.contains('turkiye'), isTrue);
    });
  });
}
