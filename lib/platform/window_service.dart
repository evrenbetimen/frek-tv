/// Masaüstü pencere denetimi (mini pencere, tam ekran, sürükleme).
library;

import 'dart:io';
import 'dart:ui';

import 'package:window_manager/window_manager.dart';

/// Arayüzün pencereye bağımlı işler için gördüğü sözleşme. Testlerde ve
/// pencere yöneticisinin olmadığı ortamlarda `NoopWindowService` kullanılır.
abstract class WindowService {
  Future<void> initialize();

  Future<void> enterCompact();

  Future<void> exitCompact();

  Future<void> toggleFullscreen();

  Future<bool> isCompact();

  Future<bool> isFullscreen();

  Future<void> startDragging();

  Future<void> minimize();

  Future<void> toggleMaximize();

  Future<void> closeWindow();

  /// Oynatıcı kapatıldıktan sonra pencereyi gerçekten sonlandırır.
  Future<void> destroy();

  bool get supportsMiniWindow;
}

class DesktopWindowService implements WindowService {
  DesktopWindowService({
    this.mainSize = const Size(1320, 860),
    this.mainMinSize = const Size(1040, 680),
    this.compactSize = const Size(430, 260),
  });

  final Size mainSize;
  final Size mainMinSize;
  final Size compactSize;

  Size? _restoreSize;
  Offset? _restorePosition;

  bool get _supported => Platform.isMacOS || Platform.isWindows || Platform.isLinux;

  @override
  bool get supportsMiniWindow => _supported;

  @override
  Future<void> initialize() async {
    if (!_supported) return;
    await windowManager.ensureInitialized();
    final options = WindowOptions(
      size: mainSize,
      minimumSize: mainMinSize,
      center: true,
      title: 'Frek TV',
      titleBarStyle: TitleBarStyle.hidden,
      windowButtonVisibility: false,
      backgroundColor: const Color(0xFF05070D),
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      await windowManager.show();
      await windowManager.focus();
    });
    // Kapanışı biz yönetiyoruz: önce libmpv durdurulur, sonra pencere yok edilir
    // (oynatma sırasında sert sonlandırma mpv çekirdeğinde çökme yaratıyordu).
    await windowManager.setPreventClose(true);
  }

  @override
  Future<void> enterCompact() async {
    if (!_supported) return;
    final bounds = await windowManager.getBounds();
    if (_restoreSize == null) {
      _restoreSize = bounds.size;
      _restorePosition = bounds.topLeft;
    }
    await windowManager.setMinimumSize(const Size(320, 180));
    await windowManager.setResizable(false);
    await windowManager.setAlwaysOnTop(true);
    await windowManager.setSize(compactSize);
    // Ana pencerenin bulunduğu alanın sağ alt köşesine yerleş: ekran koordinatı
    // sorgulamadan da görünür kalır.
    final x = (bounds.right - compactSize.width - 24).clamp(0.0, double.infinity);
    final y = (bounds.bottom - compactSize.height - 24).clamp(0.0, double.infinity);
    await windowManager.setPosition(Offset(x, y));
  }

  @override
  Future<void> exitCompact() async {
    if (!_supported) return;
    await windowManager.setAlwaysOnTop(false);
    await windowManager.setResizable(true);
    await windowManager.setMinimumSize(mainMinSize);
    await windowManager.setSize(_restoreSize ?? mainSize);
    if (_restorePosition != null) {
      await windowManager.setPosition(_restorePosition!);
    }
    _restoreSize = null;
    _restorePosition = null;
  }

  @override
  Future<void> toggleFullscreen() async {
    if (!_supported) return;
    await windowManager.setFullScreen(!await windowManager.isFullScreen());
  }

  @override
  Future<bool> isCompact() async => _supported && _restoreSize != null;

  @override
  Future<bool> isFullscreen() async => _supported && await windowManager.isFullScreen();

  @override
  Future<void> startDragging() async {
    if (!_supported) return;
    await windowManager.startDragging();
  }

  @override
  Future<void> minimize() async {
    if (!_supported) return;
    await windowManager.minimize();
  }

  @override
  Future<void> toggleMaximize() async {
    if (!_supported) return;
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
  }

  @override
  Future<void> closeWindow() async {
    if (!_supported) return;
    await windowManager.close();
  }

  @override
  Future<void> destroy() async {
    if (!_supported) return;
    await windowManager.setPreventClose(false);
    await windowManager.destroy();
  }
}

class NoopWindowService implements WindowService {
  NoopWindowService({this.compactEnabled = false});

  final bool compactEnabled;
  bool _compact = false;
  bool _fullscreen = false;

  @override
  bool get supportsMiniWindow => compactEnabled;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> enterCompact() async => _compact = compactEnabled;

  @override
  Future<void> exitCompact() async => _compact = false;

  @override
  Future<void> toggleFullscreen() async => _fullscreen = !_fullscreen;

  @override
  Future<bool> isCompact() async => _compact;

  @override
  Future<bool> isFullscreen() async => _fullscreen;

  @override
  Future<void> startDragging() async {}

  @override
  Future<void> minimize() async {}

  @override
  Future<void> toggleMaximize() async {}

  @override
  Future<void> closeWindow() async {}

  @override
  Future<void> destroy() async {}
}
