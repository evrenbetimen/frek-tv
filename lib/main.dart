/// Frek TV — 2027 nesil, tamamen Türkçe masaüstü IPTV oynatıcı.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/playlist_repository.dart';
import 'data/persistence.dart';
import 'platform/window_service.dart';
import 'state/app_state.dart';
import 'state/playback_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  final windows = DesktopWindowService();
  await windows.initialize();

  final support = await getApplicationSupportDirectory();
  final cacheDir = Directory(p.join(support.path, 'cache'));
  final settingsRepository = SettingsRepository(PreferencesStore());
  final settings = await settingsRepository.loadSettings();

  final player = MediaKitPlaybackController(
    autoNext: settings.autoNext,
    bufferSeconds: settings.bufferSeconds,
    initialVolume: settings.volume,
    initialMuted: settings.muted,
  );

  final state = AppState(
    repository: PlaylistRepository(cacheDir: cacheDir),
    settingsRepository: settingsRepository,
    player: player,
    windows: windows,
  );

  runApp(FrekTvApp(state: state));
  unawaited(state.bootstrap());
}
