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
import 'platform/diagnostics.dart';
import 'platform/libmpv_probe.dart';
import 'platform/window_service.dart';
import 'state/app_state.dart';
import 'state/playback_controller.dart';
import 'state/update_watch.dart';

/// Paket doğrulama koşumlarında liste adresini değiştirmek için.
const playlistUrlEnvVar = 'FREK_TV_PLAYLIST_URL';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final libmpv = probeLibmpv(environmentOverride: Platform.environment[libmpvEnvVar]);
  stdoutDiagnostics(
    libmpv.available
        ? 'boot platform=${Platform.operatingSystem} libmpv=${libmpv.path}'
        : 'boot platform=${Platform.operatingSystem} libmpv=missing '
              'attempts=${libmpv.attemptedLabel}',
  );

  final windows = DesktopWindowService();
  try {
    await windows.initialize();
    stdoutDiagnostics('window ready');
  } catch (error) {
    // Pencere yöneticisi olmayan ortamlarda (headless doğrulama) uygulama yine
    // açılmalı: kütüphane ve iletiler görünsün.
    stdoutDiagnostics('window init-failed reason="$error"');
  }

  final support = await getApplicationSupportDirectory();
  final cacheDir = Directory(p.join(support.path, 'cache'));
  final settingsRepository = SettingsRepository(PreferencesStore());
  final settings = await settingsRepository.loadSettings();

  // libmpv yoksa oynatıcı hiç kurulmaz: uygulama açılır, kütüphane çalışır ve
  // kullanıcıya nasıl kuracağını söyleyen bir ileti gösterilir.
  final PlaybackController player;
  if (libmpv.available && _startMediaKit(libmpv)) {
    player = MediaKitPlaybackController(
      autoNext: settings.autoNext,
      bufferSeconds: settings.bufferSeconds,
      initialVolume: settings.volume,
      initialMuted: settings.muted,
    );
  } else {
    if (!libmpv.available) {
      stdoutDiagnostics('player engine=none reason=libmpv-missing');
    }
    player = UnavailablePlaybackController(
      autoNext: settings.autoNext,
      bufferSeconds: settings.bufferSeconds,
      initialVolume: settings.volume,
      initialMuted: settings.muted,
    );
  }

  final state = AppState(
    repository: PlaylistRepository(cacheDir: cacheDir),
    settingsRepository: settingsRepository,
    player: player,
    windows: windows,
    libmpv: libmpv,
    log: stdoutDiagnostics,
    playlistUrlOverride: Platform.environment[playlistUrlEnvVar],
    // Herkese açık sürüm ucunu günde en fazla bir kez okur.
    updates: UpdateWatch(repository: settingsRepository),
  );

  runApp(FrekTvApp(state: state));
  unawaited(state.bootstrap());
}

/// media_kit'i başlatır; kütüphane çalışma anında yüklenemezse `false` döner.
bool _startMediaKit(LibmpvProbeResult libmpv) {
  try {
    MediaKit.ensureInitialized(libmpv: libmpv.path);
    stdoutDiagnostics('player engine=media_kit libmpv=${libmpv.path}');
    return true;
  } catch (error) {
    stdoutDiagnostics('player engine=none reason="$error"');
    return false;
  }
}
