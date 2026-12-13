import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/core/m3u_parser.dart';

void main() {
  group('M3U ayrıştırma', () {
    test('temel #EXTINF öznitelikleri okunur', () {
      final list = parseM3u(
        '#EXTM3U\n'
        '#EXTINF:-1 tvg-id="TRT1.tr@HD" tvg-name="TRT 1" '
        'tvg-logo="https://x/logo.png" group-title="General",TRT 1 (1080p)\n'
        'https://example.com/trt1.m3u8\n',
      );
      expect(list, hasLength(1));
      final channel = list.first;
      expect(channel.name, 'TRT 1 (1080p)');
      expect(channel.tvgId, 'TRT1.tr@HD');
      expect(channel.tvgName, 'TRT 1');
      expect(channel.logo, 'https://x/logo.png');
      expect(channel.group, 'General');
      expect(channel.url, 'https://example.com/trt1.m3u8');
      expect(channel.userAgent, '');
    });

    test('virgül içeren kanal adı bölünmez', () {
      final list = parseM3u(
        '#EXTINF:-1 group-title="News",Fox 5, New York\nhttp://x/a.m3u8\n',
      );
      expect(list.single.name, 'Fox 5, New York');
    });

    test('tırnaklı öznitelikteki virgül adı bozmaz', () {
      final list = parseM3u(
        '#EXTINF:-1 tvg-name="A, B" group-title="News",Plain\nhttp://x/b.m3u8\n',
      );
      expect(list.single.name, 'Plain');
      expect(list.single.group, 'News');
    });

    test('virgülsüz #EXTINF için varsayılan ad kullanılır', () {
      final list = parseM3u('#EXTINF:-1 group-title="News"\nhttp://x/a.m3u8\n');
      expect(list.single.name, 'İsimsiz Kanal');
      expect(list.single.group, 'News');
    });

    test('group-title yoksa Undefined atanır', () {
      final list = parseM3u('#EXTINF:-1,Kanal\nhttp://x/a.m3u8\n');
      expect(list.single.group, 'Undefined');
    });

    test('User-Agent: http-user-agent özniteliği ve #EXTVLCOPT', () {
      final list = parseM3u(
        '#EXTINF:-1 http-user-agent="Attr/1",A\nhttp://x/a\n'
        '#EXTINF:-1,B\n#EXTVLCOPT:http-user-agent=Vlc/2\nhttp://x/b\n'
        '#EXTINF:-1,C\nhttp://x/c\n',
      );
      expect(list.map((c) => c.userAgent).toList(), ['Attr/1', 'Vlc/2', '']);
    });

    test('#EXTVLCOPT sonraki kanala taşınmaz', () {
      final list = parseM3u(
        '#EXTINF:-1,A\n#EXTVLCOPT:http-user-agent=Vlc/2\nhttp://x/a\n'
        '#EXTINF:-1,B\nhttp://x/b\n',
      );
      expect(list.map((c) => c.userAgent).toList(), ['Vlc/2', '']);
    });

    test('CRLF satır sonları, boş satırlar ve yorumlar desteklenir', () {
      final list = parseM3u('#EXTM3U\r\n\r\n#EXTINF:-1,A\r\n# yorum\r\nhttp://x/a\r\n');
      expect(list, hasLength(1));
      expect(list.single.url, 'http://x/a');
    });

    test('http(s) olmayan ve adressiz girdiler atlanır, sıra bozulmaz', () {
      final list = parseM3u(
        '#EXTINF:-1,Rtmp\nrtmp://x/a\n'
        '#EXTINF:-1,Adressiz\n'
        '#EXTINF:-1,Geçerli\nhttps://x/ok\n'
        'http://x/sahipsiz\n',
      );
      expect(list.map((c) => c.name).toList(), ['Geçerli']);
    });

    test('boş veya geçersiz girdi boş liste döner', () {
      expect(parseM3u(''), isEmpty);
      expect(parseM3u(null), isEmpty);
    });

    test('öznitelik adları büyük harf olsa da okunur', () {
      final list = parseM3u(
        '#EXTINF:-1 TVG-LOGO="https://x/l.png" GROUP-TITLE="Sports",Kanal\nhttp://x/a\n',
      );
      expect(list.single.logo, 'https://x/l.png');
      expect(list.single.group, 'Sports');
    });
  });
}
