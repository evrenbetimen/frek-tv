import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/core/settings.dart';
import 'package:frek_tv/data/persistence.dart';

void main() {
  group('AppSettings varsayılanları', () {
    test('varsayılan değerler', () {
      const settings = AppSettings.defaults;
      expect(settings.url, defaultPlaylistUrl);
      expect(settings.resume, isTrue);
      expect(settings.autoNext, isTrue);
      expect(settings.rememberVolume, isTrue);
      expect(settings.volume, closeTo(0.8, 1e-9));
      expect(settings.muted, isFalse);
      expect(settings.bufferSeconds, 12);
      expect(settings.accent, Accent.violet);
      expect(settings.glass, isTrue);
      expect(settings.motion, isTrue);
      expect(settings.sourceName, isEmpty);
    });

    test('varsayılan vurgu rengi marka moru', () {
      expect(AppSettings.defaults.accent.label, 'Mor');
      expect(AppSettings.defaults.accent.primary, 0xFFBB4DF5);
    });

    test('boş JSON varsayılanları verir', () {
      final settings = AppSettings.fromJson({});
      expect(settings.url, defaultPlaylistUrl);
      expect(settings.accent, Accent.violet);
      expect(settings.bufferSeconds, 12);
    });

    test('bozuk değerler güvenli aralığa çekilir', () {
      final settings = AppSettings.fromJson({
        'volume': 4.2,
        'buffer': 400,
        'accent': 'bilinmeyen',
        'url': 42,
        'resume': 'evet',
      });
      expect(settings.volume, 1.0);
      expect(settings.bufferSeconds, AppSettings.maxBuffer);
      expect(settings.accent, Accent.violet);
      expect(settings.url, defaultPlaylistUrl);
      expect(settings.resume, isTrue);
    });

    test('alt sınır tampon', () {
      expect(AppSettings.fromJson({'buffer': 1}).bufferSeconds, AppSettings.minBuffer);
    });

    test('JSON gidiş-dönüş', () {
      const original = AppSettings(
        url: 'https://x/list.m3u',
        sourceName: 'listem.m3u',
        resume: false,
        autoNext: false,
        rememberVolume: false,
        volume: 0.35,
        muted: true,
        bufferSeconds: 30,
        accent: Accent.lime,
        glass: false,
        motion: false,
      );
      final restored = AppSettings.fromJson(original.toJson());
      expect(restored.url, original.url);
      expect(restored.sourceName, original.sourceName);
      expect(restored.resume, isFalse);
      expect(restored.autoNext, isFalse);
      expect(restored.rememberVolume, isFalse);
      expect(restored.volume, closeTo(0.35, 1e-9));
      expect(restored.muted, isTrue);
      expect(restored.bufferSeconds, 30);
      expect(restored.accent, Accent.lime);
      expect(restored.glass, isFalse);
      expect(restored.motion, isFalse);
    });
  });

  group('SettingsRepository', () {
    test('ayarlar, favoriler ve son izlenenler kalıcı', () async {
      final store = MemoryStore();
      final repo = SettingsRepository(store);

      expect((await repo.loadSettings()).bufferSeconds, 12);
      await repo.saveSettings(
        AppSettings.defaults.copyWith(bufferSeconds: 24, accent: Accent.amber),
      );
      final reloaded = SettingsRepository(store);
      final settings = await reloaded.loadSettings();
      expect(settings.bufferSeconds, 24);
      expect(settings.accent, Accent.amber);

      await repo.saveFavorites(['a||b', 'c||d']);
      await repo.saveRecent(['c||d']);
      expect(await reloaded.loadFavorites(), ['a||b', 'c||d']);
      expect(await reloaded.loadRecent(), ['c||d']);
    });

    test('bozuk JSON varsayılana düşer', () async {
      final store = MemoryStore({SettingsRepository.settingsKey: '{bozuk'});
      final settings = await SettingsRepository(store).loadSettings();
      expect(settings.url, defaultPlaylistUrl);
    });

    test('favori listesi bozuksa boş döner', () async {
      final store = MemoryStore({SettingsRepository.favoritesKey: '"metin"'});
      expect(await SettingsRepository(store).loadFavorites(), isEmpty);
    });
  });

  group('Accent', () {
    test('kimlik ile çözülür, bilinmeyen mor olur', () {
      expect(Accent.fromId('cyan'), Accent.cyan);
      expect(Accent.fromId('yok'), Accent.violet);
      expect(Accent.fromId(null), Accent.violet);
    });

    test('beş vurgu rengi var', () {
      expect(Accent.values, hasLength(5));
      expect(Accent.values.map((a) => a.label).toSet(), {
        'Mor',
        'Camgöbeği',
        'Limon',
        'Kehribar',
        'Gül',
      });
    });
  });
}
