@Tags(['golden'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/core/library_query.dart';
import 'package:frek_tv/core/playlist_repository.dart';
import 'package:frek_tv/data/persistence.dart';
import 'package:frek_tv/platform/window_service.dart';
import 'package:frek_tv/state/app_state.dart';
import 'package:frek_tv/state/playback_controller.dart';
import 'package:frek_tv/ui/shell.dart';
import 'package:frek_tv/ui/theme.dart';
import 'package:provider/provider.dart';

import 'support/fakes.dart';
import 'support/sample_library.dart';

const _size = Size(1440, 900);
final _fixedClock = DateTime(2026, 12, 13, 21, 45);

/// Golden verisi: favoriler ve son izlenenler doğrudan depodan tohumlanır ki
/// test sırasında bildirim/zamanlayıcı oluşmasın.
MemoryStore _seededStore() => MemoryStore({
  'frek-tv:settings:v2': jsonEncode({
    'resume': false,
    'accent': 'violet',
    'buffer': 12,
    'volume': 0.8,
  }),
  'frek-tv:favorites:v2': jsonEncode([
    'ATV||http://ornek/atv',
    'beIN Sports||http://ornek/bein1',
    'TRT Çocuk||http://ornek/trtcocuk',
    'TRT Belgesel||http://ornek/trtbelgesel',
  ]),
  'frek-tv:recent:v2': jsonEncode([
    'TRT Haber||http://ornek/trthaber',
    'TRT Spor||http://ornek/trtspor',
    'NTV||http://ornek/ntv',
    'Cartoon Network||http://ornek/cartoon',
    'the beIN Sports||http://ornek/bein1',
  ]),
});

Future<AppState> seededState(WidgetTester tester) async {
  late AppState state;
  await tester.runAsync(() async {
    final dir = await Directory.systemTemp.createTemp('frek-tv-golden-');
    state = AppState(
      repository: PlaylistRepository(cacheDir: dir, client: sampleClient()),
      settingsRepository: SettingsRepository(_seededStore()),
      player: FakePlaybackController(),
      windows: NoopWindowService(),
    );
    await state.bootstrap();
  });
  return state;
}

Widget app(AppState state) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: Consumer<AppState>(
      builder: (context, value, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: buildTvTheme(value.settings),
        home: Shell(clock: () => _fixedClock),
      ),
    ),
  );
}

Future<void> pumpApp(WidgetTester tester, Widget widget) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(widget);
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 400));
}

/// Anti-aliasing farkları (≈%0,1) golden'ları kırmasın; gerçek değişiklikler
/// bu eşiğin çok üzerinde kalır.
class _TolerantGoldenComparator extends LocalFileComparator {
  _TolerantGoldenComparator(super.testFile);

  static const _tolerance = 0.001;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    final passed = result.passed || result.diffPercent <= _tolerance;
    final error = passed ? null : await generateFailureOutput(result, golden, basedir);
    result.dispose();
    if (passed) return true;
    throw FlutterError(error!);
  }
}

void main() {
  setUpAll(() {
    goldenFileComparator = _TolerantGoldenComparator(
      Uri.parse('test/golden_test.dart'),
    );
  });

  testWidgets('ana sayfa — kütüphane ve keşif', (tester) async {
    final state = await seededState(tester);
    await pumpApp(tester, app(state));
    await expectLater(
      find.byType(Shell),
      matchesGoldenFile('goldens/home_view.png'),
    );
    state.dispose();
  });

  testWidgets('kütüphane — haber ızgarası', (tester) async {
    final state = await seededState(tester);
    state.openLibrary(category: 'News');
    state.setSort(SortOrder.az);
    await pumpApp(tester, app(state));
    await expectLater(
      find.byType(Shell),
      matchesGoldenFile('goldens/library_grid.png'),
    );
    state.dispose();
  });

  testWidgets('oynatıcı — sinema görünümü ve yan panel', (tester) async {
    final state = await seededState(tester);
    final channel = state.channels.firstWhere((c) => c.name == 'TRT Spor');
    final playlist = state.channels
        .where((c) => c.group.startsWith('Sports'))
        .toList();
    (state.player as FakePlaybackController).seed(
      channel,
      mode: PlayerMode.theater,
      playlist: playlist,
    );
    await pumpApp(tester, app(state));
    await expectLater(
      find.byType(Shell),
      matchesGoldenFile('goldens/player_theater.png'),
    );
    state.dispose();
  });

  testWidgets('ayarlar — tüm paneller', (tester) async {
    final state = await seededState(tester);
    state.setView(AppView.settings);
    await pumpApp(tester, app(state));
    await expectLater(
      find.byType(Shell),
      matchesGoldenFile('goldens/settings.png'),
    );
    state.dispose();
  });

  testWidgets('oynatıcı — hata kartı', (tester) async {
    final state = await seededState(tester);
    final channel = state.channels[4];
    (state.player as FakePlaybackController).seed(
      channel,
      mode: PlayerMode.theater,
      status: PlaybackStatus.error,
      error: 'Yayın adresi yanıt vermiyor (zaman aşımı).',
      playlist: state.channels,
    );
    await pumpApp(tester, app(state));
    await expectLater(
      find.byType(Shell),
      matchesGoldenFile('goldens/player_error.png'),
    );
    state.dispose();
  });
}
