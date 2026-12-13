import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/core/library_query.dart';
import 'package:frek_tv/core/playlist_repository.dart';
import 'package:frek_tv/core/settings.dart';
import 'package:frek_tv/data/persistence.dart';
import 'package:frek_tv/platform/window_service.dart';
import 'package:frek_tv/state/app_state.dart';
import 'package:frek_tv/state/playback_controller.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';

const _m3u = '''
#EXTM3U
#EXTINF:-1 tvg-id="TRT1.tr@HD" group-title="News",TRT 1 (1080p)
http://x/trt1
#EXTINF:-1 tvg-id="ATV.tr@SD" group-title="News",ATV
http://x/atv
#EXTINF:-1 tvg-id="Cagri.tr@HD" group-title="Series",Çağrı Televizyonu (1080p)
http://x/cagri
#EXTINF:-1 tvg-id="beIN.us@4K" group-title="Sports",beIN Sports 4K
http://x/bein
''';

void main() {
  late Directory cacheDir;
  late MemoryStore store;
  late FakePlaybackController player;

  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('frek-tv-state-');
    store = MemoryStore();
  });

  tearDown(() async {
    if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
  });

  AppState buildState({bool online = true, MemoryStore? withStore}) {
    player = FakePlaybackController();
    final client = MockClient((request) async {
      if (!online) throw const SocketException('ağ yok');
      return http.Response.bytes(utf8.encode(_m3u), 200);
    });
    return AppState(
      repository: PlaylistRepository(cacheDir: cacheDir, client: client),
      settingsRepository: SettingsRepository(withStore ?? store),
      player: player,
      windows: NoopWindowService(),
    );
  }

  test('bootstrap listeyi yükler ve durumu günceller', () async {
    final state = buildState();
    await state.bootstrap();
    expect(state.channels, hasLength(4));
    expect(state.bootDone, isTrue);
    expect(state.bootProgress, 1);
    expect(state.status, 'Güncel');
    expect(state.loadError, isNull);
    expect(state.libraryMeta.stale, isFalse);
    expect(state.categoryOrder.first, 'News');
    expect(state.totalCountries, 2);
    state.dispose();
  });

  test('ayarlar açılışta uygulanır', () async {
    await SettingsRepository(store).saveSettings(
      AppSettings.defaults.copyWith(autoNext: false, bufferSeconds: 24, volume: 0.4),
    );
    final state = buildState();
    await state.bootstrap();
    expect(state.settings.autoNext, isFalse);
    expect(player.autoNext, isFalse);
    expect(player.bufferSeconds, 24);
    expect(player.volume, closeTo(0.4, 1e-9));
    state.dispose();
  });

  test('çevrimdışıyken önbellekten yüklenir ve "stale" işaretlenir', () async {
    final online = buildState();
    await online.bootstrap();
    online.dispose();

    final offline = buildState(online: false);
    await offline.bootstrap();
    expect(offline.channels, hasLength(4));
    expect(offline.libraryMeta.stale, isTrue);
    expect(offline.status, 'Önbellek kullanılıyor');
    offline.dispose();
  });

  test('liste hiç yüklenemezse hata ve perde kapanır', () async {
    final state = buildState(online: false);
    await state.bootstrap();
    expect(state.loadError, isNotNull);
    expect(state.bootDone, isTrue);
    expect(state.channels, isEmpty);
    expect(state.status, 'Liste alınamadı');
    state.dispose();
  });

  test('favoriler kalıcıdır ve filtre olarak çalışır', () async {
    final state = buildState();
    await state.bootstrap();
    final trt = state.channels.firstWhere((c) => c.name == 'TRT 1');
    state.toggleFavorite(trt);
    expect(state.isFavorite(trt), isTrue);
    expect(await SettingsRepository(store).loadFavorites(), [trt.key]);

    state.openLibrary(mode: LibraryMode.favorites);
    expect(state.filtered.map((c) => c.name), ['TRT 1']);

    state.toggleFavorite(trt);
    expect(state.isFavorite(trt), isFalse);
    expect(state.filtered, isEmpty);
    state.dispose();
  });

  test('kanal açılışı son izlenenlere yazılır', () async {
    final state = buildState();
    await state.bootstrap();
    final atv = state.channels.firstWhere((c) => c.name == 'ATV');
    await state.playChannel(atv);
    expect(state.recentChannels.map((c) => c.name), ['ATV']);
    expect(await SettingsRepository(store).loadRecent(), [atv.key]);
    expect(player.mode, PlayerMode.theater);
    state.dispose();
  });

  test('Türkçe duyarsız arama kütüphaneye geçer', () async {
    final state = buildState();
    await state.bootstrap();
    state.setSearch('cagri');
    expect(state.view, AppView.library);
    expect(state.filtered.map((c) => c.name), ['Çağrı Televizyonu']);
    expect(state.libraryTitle, 'Arama sonuçları');

    state.clearSearch();
    expect(state.filtered, hasLength(4));
    state.dispose();
  });

  test('kategori seçimi ve sıfırlama', () async {
    final state = buildState();
    await state.bootstrap();
    state.selectCategory('News');
    expect(state.view, AppView.library);
    expect(state.filtered.map((c) => c.name).toSet(), {'ATV', 'TRT 1'});
    expect(state.libraryTitle, 'Haber kanalları');

    state.setQuality(QualityBand.fullHd);
    expect(state.filtered.map((c) => c.name), ['TRT 1']);

    state.resetFilters();
    expect(state.filtered, hasLength(4));
    expect(state.query.category, isEmpty);
    expect(state.query.quality, QualityBand.any);
    state.dispose();
  });

  test('ayar değişiklikleri kaydedilir ve oynatıcıya geçer', () async {
    final state = buildState();
    await state.bootstrap();
    await state.updateSettings(
      state.settings.copyWith(autoNext: false, bufferSeconds: 36, accent: Accent.rose),
    );
    expect(player.autoNext, isFalse);
    expect(player.bufferSeconds, 36);
    final stored = await SettingsRepository(store).loadSettings();
    expect(stored.bufferSeconds, 36);
    expect(stored.accent, Accent.rose);
    state.dispose();
  });

  test('geçersiz adres reddedilir', () async {
    final state = buildState();
    await state.bootstrap();
    await state.setSourceUrl('merhaba');
    expect(state.settings.url, defaultPlaylistUrl);
    expect(state.toasts.last.kind, ToastKind.error);
    state.dispose();
  });

  test('yerel liste içe aktarılır', () async {
    final state = buildState();
    await state.bootstrap();
    final file = File('${cacheDir.path}/listem.m3u');
    await file.writeAsString('#EXTM3U\n#EXTINF:-1,Deneme\nhttp://x/deneme\n');
    await state.importPlaylistFile(file);
    expect(state.channels.map((c) => c.name), ['Deneme']);
    expect(state.settings.sourceName, 'listem.m3u');
    expect(state.view, AppView.library);
    state.dispose();
  });

  test('boş liste dosyası reddedilir', () async {
    final state = buildState();
    await state.bootstrap();
    final file = File('${cacheDir.path}/bos.m3u');
    await file.writeAsString('#EXTM3U\n');
    await state.importPlaylistFile(file);
    expect(state.channels, hasLength(4));
    expect(state.toasts.last.message, 'Dosyada kanal bulunamadı');
    state.dispose();
  });

  test('açılışta son kanal devam eder', () async {
    await SettingsRepository(store).saveRecent(['ATV||http://x/atv']);
    final state = buildState();
    await state.bootstrap();
    expect(player.current?.name, 'ATV');
    expect(player.mode, PlayerMode.mini);
    state.dispose();
  });

  test('devam etme kapalıysa oynatıcı açılmaz', () async {
    await SettingsRepository(store).saveRecent(['ATV||http://x/atv']);
    await SettingsRepository(store).saveSettings(
      AppSettings.defaults.copyWith(resume: false),
    );
    final state = buildState();
    await state.bootstrap();
    expect(player.current, isNull);
    state.dispose();
  });

  test('sessize alma doğru durumu kaydeder', () async {
    final state = buildState();
    await state.bootstrap();
    await state.toggleMute();
    expect(player.muted, isTrue);
    expect(state.settings.muted, isTrue);

    await state.toggleMute();
    expect(player.muted, isFalse);
    expect(state.settings.muted, isFalse);

    await Future<void>.delayed(const Duration(milliseconds: 750));
    final stored = await SettingsRepository(store).loadSettings();
    expect(stored.muted, isFalse);
    state.dispose();
  });

  test('ülke filtresi aramayı ve modu korur', () async {
    final state = buildState();
    await state.bootstrap();
    state.setSearch('trt');
    expect(state.filtered, hasLength(1));

    state.setCountry('tr');
    expect(state.query.search, 'trt');
    expect(state.query.country, 'tr');
    expect(state.filtered.map((c) => c.name), ['TRT 1']);

    state.setCountry('');
    expect(state.filtered.map((c) => c.name), ['TRT 1']);
    state.dispose();
  });

  test('son izlenen boşken açılan kanal listeyi tazeler', () async {
    final state = buildState();
    await state.bootstrap();
    state.openLibrary(mode: LibraryMode.recent);
    expect(state.filtered, isEmpty);

    await state.playChannel(state.channels.first);
    expect(state.filtered, hasLength(1));
    expect(state.filtered.first.name, state.channels.first.name);
    state.dispose();
  });

  test('metin alanı odağı kısayolları bloke eder', () async {
    final state = buildState();
    await state.bootstrap();
    expect(state.isEditing, isFalse);
    state.beginEditing();
    expect(state.isEditing, isTrue);
    state.beginEditing();
    state.endEditing();
    expect(state.isEditing, isTrue);
    state.endEditing();
    expect(state.isEditing, isFalse);
    state.dispose();
  });

  test('sayfalama 60 kanalla sınırlı başlar', () async {
    final state = buildState();
    await state.bootstrap();
    state.openLibrary();
    expect(state.visibleCount, 60);
    expect(state.visibleChannels, hasLength(4));
    state.showMore();
    expect(state.visibleCount, 60);
    state.dispose();
  });
}
