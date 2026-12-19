import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/core/playlist_repository.dart';
import 'package:frek_tv/core/settings.dart';
import 'package:frek_tv/data/persistence.dart';
import 'package:frek_tv/state/app_state.dart';
import 'package:frek_tv/ui/settings_view.dart';
import 'package:frek_tv/ui/theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';

void main() {
  late Directory cacheDir;

  setUp(() async {
    cacheDir = await Directory.systemTemp.createTemp('frek-tv-update-settings-');
  });

  tearDown(() async {
    if (await cacheDir.exists()) await cacheDir.delete(recursive: true);
  });

  testWidgets('Hakkında panelinde güncelleme anahtarı açılıp kapanır', (
    tester,
  ) async {
    final store = MemoryStore();
    final repository = SettingsRepository(store);
    final state = AppState(
      repository: PlaylistRepository(
        cacheDir: cacheDir,
        client: MockClient((request) async => http.Response('', 404)),
      ),
      settingsRepository: repository,
      player: FakePlaybackController(),
    );
    addTearDown(state.dispose);

    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: buildTvTheme(AppSettings.defaults),
        home: Scaffold(body: SettingsView(state: state)),
      ),
    );
    await tester.pumpAndSettle();

    final toggle = find.text('Güncellemeleri denetle');
    await tester.scrollUntilVisible(
      toggle,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(toggle, findsOneWidget);
    expect(
      find.textContaining('hiçbir veri gönderilmez'),
      findsOneWidget,
      reason: 'gizlilik açıklaması görünmeli',
    );
    expect(state.settings.updateChecks, isTrue);

    final row = find.ancestor(of: toggle, matching: find.byType(Row)).first;
    final toggleSwitch = find.descendant(of: row, matching: find.byType(Switch));
    expect(toggleSwitch, findsOneWidget);
    await tester.ensureVisible(toggleSwitch);
    await tester.pumpAndSettle();
    await tester.tap(toggleSwitch);
    await tester.pumpAndSettle();

    expect(state.settings.updateChecks, isFalse);
    expect(
      store.values[SettingsRepository.settingsKey],
      contains('"updateChecks":false'),
    );
  });
}
