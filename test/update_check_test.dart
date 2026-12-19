import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/core/playlist_repository.dart';
import 'package:frek_tv/core/settings.dart';
import 'package:frek_tv/core/update_check.dart';
import 'package:frek_tv/core/version.dart';
import 'package:frek_tv/data/persistence.dart';
import 'package:frek_tv/state/app_state.dart';
import 'package:frek_tv/state/update_watch.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';

const _m3u = '''
#EXTM3U
#EXTINF:-1 tvg-id="TRT1.tr@HD",TRT 1
http://x/trt1
''';

Map<String, dynamic> _release({
  String tag = 'v2.0.2',
  List<Map<String, String>> assets = const [],
  bool draft = false,
  bool prerelease = false,
  String htmlUrl =
      'https://github.com/evrenbetimen/frek-tv/releases/tag/v2.0.2',
}) => {
  'tag_name': tag,
  'html_url': htmlUrl,
  'draft': draft,
  'prerelease': prerelease,
  'assets': [
    for (final asset in assets)
      {'name': asset['name'], 'browser_download_url': asset['url']},
  ],
};

/// Sürüm yanıtı veren istemci; [calls] kaç istek atıldığını sayar.
UpdateChecker _checker(
  Map<String, dynamic> body, {
  int status = 200,
  List<int>? calls,
}) => UpdateChecker(
  client: MockClient((request) async {
    calls?.add(1);
    return http.Response(jsonEncode(body), status);
  }),
);

/// Ağa çıkmayan istemci.
UpdateChecker _offline({List<int>? calls}) => UpdateChecker(
  client: MockClient((request) async {
    calls?.add(1);
    throw http.ClientException('ağ yok');
  }),
);

UpdateWatch _watch({
  required SettingsRepository repository,
  UpdateChecker? checker,
  DateTime Function()? clock,
  UpdatePlatform platform = UpdatePlatform.macosArm64,
  String currentVersion = '2.0.1',
}) => UpdateWatch(
  repository: repository,
  checker: checker ?? _checker(_release()),
  currentVersion: () async => currentVersion,
  platform: () => platform,
  clock: clock,
);

void main() {
  group('AppVersion', () {
    test('sayısal segmentler karşılaştırılır', () {
      final newer = AppVersion.tryParse('v2.0.10');
      final older = AppVersion.tryParse('2.0.9');
      expect(newer, isNotNull);
      expect(older, isNotNull);
      expect(newer!.isNewerThan(older!), isTrue);
      expect(older.isNewerThan(newer), isFalse);
      expect(newer.compareTo(older), greaterThan(0));
    });

    test('eşit sürümler eşittir', () {
      expect(AppVersion.tryParse('v2.0.1'), AppVersion.tryParse('2.0.1'));
      expect(
        AppVersion.tryParse('2.0.1')!.compareTo(AppVersion.tryParse('v2.0.1')!),
        0,
      );
      expect(AppVersion.tryParse('2.0.1'), isNot(AppVersion.tryParse('2.0.2')));
    });

    test('daha eski sürüm yeni sayılmaz', () {
      expect(
        AppVersion.tryParse(
          '1.9.9',
        )!.isNewerThan(AppVersion.tryParse('2.0.0')!),
        isFalse,
      );
    });

    test('yapı bilgisi yok sayılır, baştaki v kabul edilir', () {
      expect(AppVersion.tryParse('v2.0.2+3'), AppVersion.tryParse('2.0.2'));
    });

    test('ön sürüm ve tanınmayan etiketler ayrıştırılmaz', () {
      for (final tag in [
        'v2.1.0-beta.1',
        '2.1.0-rc1',
        'nightly',
        'v2.0',
        'v2.0.1.4',
        '',
        null,
      ]) {
        expect(AppVersion.tryParse(tag), isNull, reason: 'etiket: $tag');
      }
    });
  });

  group('platform paket seçimi', () {
    test('her platform kendi paketini ister', () {
      expect(
        updateAssetName(UpdatePlatform.macosArm64, '2.0.2'),
        'Frek-TV-2.0.2-arm64.dmg',
      );
      expect(
        updateAssetName(UpdatePlatform.macosX64, '2.0.2'),
        'Frek-TV-2.0.2-x64.dmg',
      );
      expect(
        updateAssetName(UpdatePlatform.windowsX64, '2.0.2'),
        'Frek-TV-setup-2.0.2.exe',
      );
      expect(
        updateAssetName(UpdatePlatform.linuxX64, '2.0.2'),
        'Frek-TV-2.0.2-x86_64.AppImage',
      );
      expect(updateAssetName(UpdatePlatform.unsupported, '2.0.2'), isNull);
    });

    test('çalışan sistem hedefe çevrilir', () {
      expect(
        currentUpdatePlatform(operatingSystem: 'macos', abi: Abi.macosArm64),
        UpdatePlatform.macosArm64,
      );
      expect(
        currentUpdatePlatform(operatingSystem: 'macos', abi: Abi.macosX64),
        UpdatePlatform.macosX64,
      );
      expect(
        currentUpdatePlatform(operatingSystem: 'windows', abi: Abi.windowsX64),
        UpdatePlatform.windowsX64,
      );
      expect(
        currentUpdatePlatform(operatingSystem: 'linux', abi: Abi.linuxX64),
        UpdatePlatform.linuxX64,
      );
      expect(
        currentUpdatePlatform(operatingSystem: 'linux', abi: Abi.linuxArm64),
        UpdatePlatform.unsupported,
      );
      expect(
        currentUpdatePlatform(operatingSystem: 'fuchsia', abi: Abi.linuxX64),
        UpdatePlatform.unsupported,
      );
    });
  });

  group('UpdateChecker', () {
    const arm64Asset = {
      'name': 'Frek-TV-2.0.2-arm64.dmg',
      'url':
          'https://github.com/evrenbetimen/frek-tv/releases/download/v2.0.2/Frek-TV-2.0.2-arm64.dmg',
    };
    const otherAsset = {
      'name': 'Frek-TV-2.0.2-x64.dmg',
      'url': 'https://example.invalid/x64.dmg',
    };

    test('yeni sürüm ve platforma uygun paket önerilir', () async {
      final offer =
          await _checker(
            _release(assets: const [arm64Asset, otherAsset]),
          ).fetchLatest(
            currentVersion: '2.0.1',
            platform: UpdatePlatform.macosArm64,
          );

      expect(offer, isNotNull);
      expect(offer!.version.toString(), '2.0.2');
      expect(offer.directDownload, isTrue);
      expect(offer.assetName, 'Frek-TV-2.0.2-arm64.dmg');
      expect(offer.downloadUrl, arm64Asset['url']);
      expect(
        offer.releaseUrl,
        'https://github.com/evrenbetimen/frek-tv/releases/tag/v2.0.2',
      );
    });

    test('paket listede yoksa sürüm sayfasına düşer', () async {
      final offer = await _checker(
        _release(assets: const [otherAsset]),
      ).fetchLatest(currentVersion: '2.0.1', platform: UpdatePlatform.linuxX64);

      expect(offer, isNotNull);
      expect(offer!.directDownload, isFalse);
      expect(offer.assetName, isNull);
      expect(offer.downloadUrl, offer.releaseUrl);
    });

    test('taslak ve ön sürümler yok sayılır', () async {
      for (final body in [
        _release(draft: true, assets: const [arm64Asset]),
        _release(prerelease: true, assets: const [arm64Asset]),
      ]) {
        final offer = await _checker(body).fetchLatest(
          currentVersion: '2.0.1',
          platform: UpdatePlatform.macosArm64,
        );
        expect(offer, isNull);
      }
    });

    test('aynı ya da eski sürüm önerilmez', () async {
      for (final tag in ['v2.0.1', 'v2.0.0']) {
        final offer =
            await _checker(
              _release(tag: tag, assets: const [arm64Asset]),
            ).fetchLatest(
              currentVersion: '2.0.1',
              platform: UpdatePlatform.macosArm64,
            );
        expect(offer, isNull, reason: tag);
      }
    });

    test('ön sürüm etiketi çökertmez, yok sayılır', () async {
      final offer = await _checker(_release(tag: 'v2.1.0-beta.1')).fetchLatest(
        currentVersion: '2.0.1',
        platform: UpdatePlatform.macosArm64,
      );
      expect(offer, isNull);
    });

    test('bozuk JSON ve hata kodları sessizce yok sayılır', () async {
      final broken = UpdateChecker(
        client: MockClient((request) async => http.Response('{bozuk', 200)),
      );
      expect(await broken.fetchLatest(currentVersion: '2.0.1'), isNull);

      final failing = UpdateChecker(
        client: MockClient((request) async => http.Response('{}', 500)),
      );
      expect(await failing.fetchLatest(currentVersion: '2.0.1'), isNull);

      final notAnObject = UpdateChecker(
        client: MockClient((request) async => http.Response('[]', 200)),
      );
      expect(await notAnObject.fetchLatest(currentVersion: '2.0.1'), isNull);
    });

    test('çevrimdışı sessizce null döner', () async {
      final calls = <int>[];
      expect(
        await _offline(calls: calls).fetchLatest(
          currentVersion: '2.0.1',
          platform: UpdatePlatform.macosArm64,
        ),
        isNull,
      );
      expect(calls, hasLength(1));
    });

    test('geçersiz yerel sürümde istek atılmaz', () async {
      final calls = <int>[];
      expect(
        await _checker(
          _release(tag: 'v2.0.2'),
          calls: calls,
        ).fetchLatest(currentVersion: 'geliştirme'),
        isNull,
      );
      expect(calls, isEmpty);
    });
  });

  group('UpdateWatch', () {
    final base = DateTime(2026, 12, 19, 12);

    test('24 saat içinde ikinci kez istek atılmaz', () async {
      final calls = <int>[];
      final repository = SettingsRepository(MemoryStore());
      var now = base;
      final watch = _watch(
        repository: repository,
        checker: _checker(
          _release(
            assets: const [
              {
                'name': 'Frek-TV-2.0.2-arm64.dmg',
                'url': 'https://example.invalid/arm64.dmg',
              },
            ],
          ),
          calls: calls,
        ),
        clock: () => now,
      );

      expect(await watch.check(), isNotNull);
      now = base.add(const Duration(hours: 23));
      expect(await watch.check(), isNull);
      expect(calls, hasLength(1));

      now = base.add(const Duration(hours: 25));
      expect(await watch.check(), isNotNull);
      expect(calls, hasLength(2));
    });

    test('çevrimdışı deneme de sınır penceresine yazılır', () async {
      final calls = <int>[];
      final repository = SettingsRepository(MemoryStore());
      final watch = _watch(
        repository: repository,
        checker: _offline(calls: calls),
        clock: () => base,
      );

      expect(await watch.check(), isNull);
      expect(await watch.check(), isNull);
      expect(calls, hasLength(1), reason: 'ikinci açılış istek atmamalı');
    });

    test('atlanan sürüm yeniden sorulmaz, kalıcıdır', () async {
      final store = MemoryStore();
      final repository = SettingsRepository(store);
      final watch = _watch(
        repository: repository,
        checker: _checker(
          _release(
            assets: const [
              {
                'name': 'Frek-TV-2.0.2-arm64.dmg',
                'url': 'https://example.invalid/arm64.dmg',
              },
            ],
          ),
        ),
        clock: () => base,
      );

      final offer = await watch.check();
      expect(offer, isNotNull);
      await watch.skip(offer!.version);

      // Yeni açılış: aynı sürüm için denetim yapılmaz.
      final later = base.add(const Duration(days: 2));
      final reopened = _watch(
        repository: SettingsRepository(store),
        checker: _checker(_release()),
        clock: () => later,
      );
      expect(await reopened.check(), isNull);

      // Daha yeni bir sürüm yayınlanınca yeniden önerilir.
      final newer = _watch(
        repository: SettingsRepository(store),
        checker: _checker(_release(tag: 'v2.0.3')),
        clock: () => later.add(const Duration(days: 2)),
      );
      final next = await newer.check();
      expect(next?.version.toString(), '2.0.3');
    });

    test('ayar kapalıyken hiç istek atılmaz', () async {
      final calls = <int>[];
      final watch = _watch(
        repository: SettingsRepository(MemoryStore()),
        checker: _checker(_release(), calls: calls),
      );
      expect(await watch.check(enabled: false), isNull);
      expect(calls, isEmpty);
    });

    test('bozuk kayıt sessizce yok sayılır', () async {
      final watch = _watch(
        repository: SettingsRepository(
          MemoryStore({SettingsRepository.updateKey: '{bozuk'}),
        ),
        clock: () => base,
      );
      expect(await watch.check(), isNotNull);
    });
  });

  group('AppState güncelleme akışı', () {
    late Directory cacheDir;

    setUp(() async {
      cacheDir = await Directory.systemTemp.createTemp('frek-tv-update-');
    });

    tearDown(() async {
      if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
    });

    AppState buildState({
      KeyValueStore? store,
      UpdateWatch? watch,
      Future<bool> Function(Uri url)? openUrl,
    }) {
      final client = MockClient(
        (request) async => http.Response.bytes(utf8.encode(_m3u), 200),
      );
      final settingsRepository = SettingsRepository(store ?? MemoryStore());
      return AppState(
        repository: PlaylistRepository(cacheDir: cacheDir, client: client),
        settingsRepository: settingsRepository,
        player: FakePlaybackController(),
        updates:
            watch ??
            _watch(repository: settingsRepository, clock: DateTime.now),
        openUrl: openUrl,
      );
    }

    test('öneriyi yayınlar, bağlantıyı açar, atlamayı yazar', () async {
      final store = MemoryStore();
      final opened = <Uri>[];
      final state = buildState(
        store: store,
        openUrl: (url) async {
          opened.add(url);
          return true;
        },
      );
      await state.bootstrap();

      await state.checkForUpdate();
      final offer = state.updateOffer;
      expect(offer, isNotNull);
      expect(offer!.version.toString(), '2.0.2');
      expect(offer.directDownload, isFalse, reason: 'paket listesi boş');

      await state.openUpdateDownload();
      expect(opened.single, Uri.parse(offer.downloadUrl));

      await state.skipUpdateOffer();
      expect(state.updateOffer, isNull);
      expect(store.values[SettingsRepository.updateKey], contains('2.0.2'));
    });

    test('kapatmak sürümü atlamaz', () async {
      final store = MemoryStore();
      final state = buildState(store: store);
      await state.bootstrap();

      await state.checkForUpdate();
      expect(state.updateOffer, isNotNull);
      state.dismissUpdateOffer();
      expect(state.updateOffer, isNull);
      expect(
        store.values[SettingsRepository.updateKey],
        isNot(contains('2.0.2')),
      );
    });

    test('ayar kapalıysa denetim yapılmaz', () async {
      final calls = <int>[];
      final store = MemoryStore({
        SettingsRepository.settingsKey: jsonEncode(
          const AppSettings(updateChecks: false).toJson(),
        ),
      });
      final settingsRepository = SettingsRepository(store);
      final state = buildState(
        store: store,
        watch: _watch(
          repository: settingsRepository,
          checker: _checker(_release(), calls: calls),
        ),
      );
      await state.bootstrap();

      await state.checkForUpdate();
      expect(state.updateOffer, isNull);
      expect(calls, isEmpty);
    });

    test('ayar açılınca hemen bir kez bakılır', () async {
      final calls = <int>[];
      final store = MemoryStore({
        SettingsRepository.settingsKey: jsonEncode(
          const AppSettings(updateChecks: false).toJson(),
        ),
      });
      final settingsRepository = SettingsRepository(store);
      final state = buildState(
        store: store,
        watch: _watch(
          repository: settingsRepository,
          checker: _checker(_release(), calls: calls),
        ),
      );
      await state.bootstrap();
      expect(calls, isEmpty);

      await state.updateSettings(state.settings.copyWith(updateChecks: true));
      await Future<void>.delayed(Duration.zero);

      expect(calls, hasLength(1));
      expect(state.updateOffer, isNotNull);
    });
  });
}
