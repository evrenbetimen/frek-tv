/// libmpv bulunamadığında: uygulama ayakta kalır, oynatma kapalıdır ve
/// açıklayıcı Türkçe ileti gösterilir.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/core/library_query.dart';
import 'package:frek_tv/core/playlist_repository.dart';
import 'package:frek_tv/core/settings.dart';
import 'package:frek_tv/data/persistence.dart';
import 'package:frek_tv/platform/libmpv_probe.dart';
import 'package:frek_tv/state/app_state.dart';
import 'package:frek_tv/state/playback_controller.dart';
import 'package:frek_tv/ui/theme.dart';
import 'package:frek_tv/ui/widgets/libmpv_dialog.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _m3u = '''
#EXTM3U
#EXTINF:-1 tvg-id="TRT1.tr@HD" group-title="News",TRT 1 (1080p)
http://x/trt1
#EXTINF:-1 tvg-id="ATV.tr@SD" group-title="News",ATV
http://x/atv
''';

const _missingProbe = LibmpvProbeResult.missing([
  'libmpv.so.2',
  'libmpv.so.1',
  'libmpv.so',
]);

void main() {
  late Directory cacheDir;

  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('frek-tv-libmpv-');
  });

  tearDown(() async {
    if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
  });

  AppState buildState({List<String>? traces}) {
    final client = MockClient(
      (request) async => http.Response.bytes(utf8.encode(_m3u), 200),
    );
    return AppState(
      repository: PlaylistRepository(cacheDir: cacheDir, client: client),
      settingsRepository: SettingsRepository(MemoryStore()),
      player: UnavailablePlaybackController(),
      libmpv: _missingProbe,
      log: traces?.add,
    );
  }

  test('oynatıcı kullanılamıyor ama kütüphane yükleniyor', () async {
    final traces = <String>[];
    final state = buildState(traces: traces);
    await state.bootstrap();

    expect(state.playerAvailable, isFalse);
    expect(state.libmpvMissing, isTrue);
    expect(state.channels, hasLength(2));
    expect(traces, contains('library channels=2 source=https://iptv-org.github.io/iptv/index.m3u'));
  });

  test('kanal açma isteği uyarı verir, ölü oynatıcı göstermez', () async {
    final state = buildState();
    await state.bootstrap();

    await state.playChannel(state.channels.first);

    expect(state.player.current, isNull);
    expect(state.player.status, PlaybackStatus.idle);
    expect(state.toasts.single.kind, ToastKind.warn);
    expect(state.toasts.single.message, contains('libmpv'));
  });

  test('kütüphanede gezinme açık kalır', () async {
    final state = buildState();
    await state.bootstrap();

    state.openLibrary(mode: LibraryMode.all);
    state.setSearch('trt');

    expect(state.view, AppView.library);
    expect(state.filtered, hasLength(1));
  });

  testWidgets('ileti Türkçe metni, kurulum ipucunu ve kaçış yolunu gösterir', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTvTheme(AppSettings.defaults),
        home: Scaffold(
          body: LibmpvDialog(
            probe: _missingProbe,
            osRelease: 'NAME="Ubuntu"\nID=ubuntu\nID_LIKE=debian\n',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bu sistemde libmpv bulunamadı'), findsOneWidget);
    expect(find.textContaining('KURULUM'), findsOneWidget);
    expect(find.text('sudo apt install libmpv2'), findsOneWidget);
    expect(find.textContaining(libmpvEnvVar), findsOneWidget);
    expect(find.textContaining('Kanal listesi'), findsOneWidget);
    expect(find.text('Tamam'), findsOneWidget);
  });

  testWidgets('Windows ipucu kurulum komutu değil onarım metni gösterir', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTvTheme(AppSettings.defaults),
        home: Scaffold(
          body: LibmpvDialog(probe: _missingProbe, operatingSystem: 'windows'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Windows'), findsOneWidget);
    expect(find.textContaining('yeniden kurun'), findsOneWidget);
    expect(find.textContaining('sudo '), findsNothing);
    expect(find.text('mpv.io adresini aç'), findsOneWidget);
    expect(find.byType(SelectableText), findsOneWidget);
  });

  testWidgets('Tamam iletisini kapatır', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTvTheme(AppSettings.defaults),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showLibmpvDialog(
                context,
                probe: _missingProbe,
                osRelease: 'ID=fedora\n',
              ),
              child: const Text('aç'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle();
    expect(find.text('sudo dnf install mpv-libs'), findsOneWidget);

    await tester.tap(find.text('Tamam'));
    await tester.pumpAndSettle();
    expect(find.text('Bu sistemde libmpv bulunamadı'), findsNothing);
  });
}
