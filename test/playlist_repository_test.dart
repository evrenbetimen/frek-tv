import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/core/playlist_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _m3u = '#EXTM3U\n#EXTINF:-1,A\nhttp://x/a\n';
const _urlA = 'https://a.example/list.m3u';
const _urlB = 'https://b.example/list.m3u';

void main() {
  late Directory cacheDir;

  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('frek-tv-test-');
  });

  tearDown(() async {
    if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
  });

  PlaylistRepository repositoryWith(MockClient client) =>
      PlaylistRepository(cacheDir: cacheDir, client: client);

  test('başarılı indirme önbelleğe yazılır', () async {
    final repo = repositoryWith(
      MockClient((request) async => http.Response(_m3u, 200)),
    );
    final result = await repo.fetch(_urlA);
    expect(result.ok, isTrue);
    expect(result.cached, isFalse);
    expect(result.stale, isFalse);
    expect(result.text, _m3u);
    expect(await repo.cacheFile.exists(), isTrue);
    expect(await repo.metaFile.exists(), isTrue);
  });

  test('istek User-Agent başlığı taşır', () async {
    String? agent;
    final repo = repositoryWith(
      MockClient((request) async {
        agent = request.headers['User-Agent'];
        return http.Response(_m3u, 200);
      }),
    );
    await repo.fetch(_urlA);
    expect(agent, appUserAgent);
  });

  test('HTTP hatası reddedilir', () async {
    final repo = repositoryWith(MockClient((request) async => http.Response('', 404)));
    final result = await repo.fetch(_urlA);
    expect(result.ok, isFalse);
    expect(result.error, contains('404'));
  });

  test('geçersiz içerik reddedilir', () async {
    final repo = repositoryWith(
      MockClient((request) async => http.Response('<html>', 200)),
    );
    final result = await repo.fetch(_urlA);
    expect(result.ok, isFalse);
    expect(result.error, contains('Geçersiz M3U'));
  });

  test('aynı adres erişilemezse eski önbellek "stale" olarak döner', () async {
    final online = repositoryWith(MockClient((request) async => http.Response(_m3u, 200)));
    await online.fetch(_urlA);

    final offline = repositoryWith(
      MockClient((request) async => throw const SocketException('ağ yok')),
    );
    final result = await offline.fetch(_urlA);
    expect(result.ok, isTrue);
    expect(result.cached, isTrue);
    expect(result.stale, isTrue);
    expect(result.text, _m3u);
  });

  test('farklı adresin önbelleği yeni adresin içeriği gibi sunulmaz', () async {
    final online = repositoryWith(MockClient((request) async => http.Response(_m3u, 200)));
    await online.fetch(_urlA);

    final offline = repositoryWith(
      MockClient((request) async => throw const SocketException('ağ yok')),
    );
    final result = await offline.fetch(_urlB);
    expect(result.ok, isFalse);
    expect(result.source, _urlB);
  });

  test('önbellek temizlenebilir', () async {
    final repo = repositoryWith(MockClient((request) async => http.Response(_m3u, 200)));
    await repo.fetch(_urlA);
    await repo.clearCache();
    expect(await repo.cacheFile.exists(), isFalse);
    expect(await repo.metaFile.exists(), isFalse);
  });

  test('yerel dosyadan okuma', () async {
    final file = File('${cacheDir.path}/listem.m3u');
    await file.writeAsString(_m3u);
    final repo = repositoryWith(MockClient((request) async => http.Response('', 500)));
    final result = await repo.fromFile(file);
    expect(result.ok, isTrue);
    expect(result.source, 'listem.m3u');
    expect(result.text, _m3u);
  });

  test('yerel geçersiz dosya hata döner', () async {
    final file = File('${cacheDir.path}/bozuk.txt');
    await file.writeAsString('merhaba');
    final repo = repositoryWith(MockClient((request) async => http.Response('', 500)));
    final result = await repo.fromFile(file);
    expect(result.ok, isFalse);
    expect(result.error, contains('Geçersiz M3U'));
  });
}
