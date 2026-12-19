/// Uygulama kabuğu: sol ray, üst çubuk, durum çubuğu ve kısayollar.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:window_manager/window_manager.dart';

import '../core/catalog.dart';
import '../core/library_query.dart';
import '../core/text.dart';
import '../platform/libmpv_probe.dart';
import '../state/app_state.dart';
import '../state/playback_controller.dart';
import 'home_view.dart';
import 'library_view.dart';
import 'player_stage.dart';
import 'settings_view.dart';
import 'theme.dart';
import 'widgets/libmpv_dialog.dart';
import 'widgets/overlays.dart';
import 'widgets/surfaces.dart';
import 'widgets/update_notice.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, this.clock});

  /// Testlerde saat göstergesini sabitlemek için (golden testleri).
  final DateTime Function()? clock;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WindowListener {
  Timer? _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _now = widget.clock?.call() ?? DateTime.now();
    if (widget.clock == null) {
      _clock = Timer.periodic(const Duration(seconds: 10), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _afterFirstFrame());
  }

  /// İlk kare çizildikten sonra: açılışı bekletmeden eksik kütüphaneyi duyur ve
  /// güncelleme denetimini başlat.
  void _afterFirstFrame() {
    _announceMissingLibmpv();
    final state = readState();
    if (state != null) unawaited(state.checkForUpdate());
  }

  /// libmpv yoksa çökmeden, açıklayıcı Türkçe iletiyi göster.
  void _announceMissingLibmpv() {
    if (!mounted) return;
    final state = readState();
    final probe = state?.libmpv;
    if (state == null || probe == null || probe.available) return;
    final hint = installHintFor(readOsRelease());
    state.trace(
      'libmpv dialog=shown platform=${Platform.operatingSystem} '
      'distro="${hint.distro}" hint="${hint.command}" '
      'message="${hint.message ?? ''}"',
    );
    showLibmpvDialog(context, probe: probe, osRelease: readOsRelease());
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    _clock?.cancel();
    super.dispose();
  }

  /// Pencere kapanırken oynatıcıyı düzgünce durdur; libmpv sonlandırması
  /// tamamlanmadan süreç kapatılırsa çökme görülüyordu.
  @override
  void onWindowClose() async {
    final state = readState();
    await state?.player
        .close()
        .timeout(const Duration(seconds: 2), onTimeout: () {});
    await state?.windows.destroy();
  }

  AppState? readState() {
    try {
      return context.read<AppState>();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final listenable = Listenable.merge([state, state.player]);

    return CallbackShortcuts(
      bindings: _shortcuts(state),
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: Tv.bg,
          body: ListenableBuilder(
            listenable: listenable,
            builder: (context, _) {
              if (state.compactWindow) {
                return CompactPlayer(player: state.player, state: state);
              }
              return Stack(
                children: [
                  AuroraBackground(motion: state.settings.motion),
                  Column(
                    children: [
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Rail(state: state),
                            Expanded(
                              child: Column(
                                children: [
                                  _TopBar(state: state, now: _now),
                                  Expanded(child: _content(state)),
                                  _StatusBar(state: state),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  PlayerLayer(state: state),
                  ToastLayer(
                    toasts: state.toasts,
                    onDismiss: state.dismissToast,
                    notice: _updateNotice(state),
                  ),
                  BootCurtain(
                    progress: state.bootProgress,
                    message: state.bootMessage,
                    done: state.bootDone,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Yeni sürüm varsa bildirim alanında kapatılabilir kart gösterilir.
  Widget? _updateNotice(AppState state) {
    final offer = state.updateOffer;
    if (offer == null) return null;
    return UpdateNotice(
      offer: offer,
      onDownload: state.openUpdateDownload,
      onSkip: state.skipUpdateOffer,
      onDismiss: state.dismissUpdateOffer,
    );
  }

  Widget _content(AppState state) {
    return switch (state.view) {
      AppView.home => HomeView(state: state),
      AppView.library => LibraryView(state: state),
      AppView.settings => SettingsView(state: state),
    };
  }

  Map<ShortcutActivator, VoidCallback> _shortcuts(AppState state) {
    final player = state.player;

    /// Metin alanında yazarken tek tuşlu kısayollar metin girişini yemesin.
    void guarded(VoidCallback action) {
      if (state.isEditing) return;
      action();
    }

    return {
      const SingleActivator(LogicalKeyboardKey.keyK, meta: true): state.focusSearch,
      const SingleActivator(LogicalKeyboardKey.keyK, control: true): state.focusSearch,
      const SingleActivator(LogicalKeyboardKey.space): () {
        if (state.isEditing) return;
        if (player.current != null) {
          player.togglePlay();
        } else {
          state.randomChannel();
        }
      },
      const SingleActivator(LogicalKeyboardKey.keyF): () => guarded(() async {
        if (player.mode != PlayerMode.theater) player.setMode(PlayerMode.theater);
        await state.toggleFullscreen();
      }),
      const SingleActivator(LogicalKeyboardKey.keyM): () => guarded(state.toggleMute),
      const SingleActivator(LogicalKeyboardKey.keyR): () => guarded(player.reload),
      const SingleActivator(LogicalKeyboardKey.arrowUp): () => guarded(() async {
        if (player.current != null) {
          await player.previous();
        } else {
          await state.playFirst();
        }
      }),
      const SingleActivator(LogicalKeyboardKey.arrowDown): () => guarded(() async {
        if (player.current != null) {
          await player.next();
        } else {
          await state.playFirst();
        }
      }),
      const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
          guarded(() => state.changeVolume(-0.05)),
      const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
          guarded(() => state.changeVolume(0.05)),
      const SingleActivator(LogicalKeyboardKey.escape): () => _escape(state),
    };
  }

  Future<void> _escape(AppState state) async {
    if (state.compactWindow) {
      await state.toggleCompactWindow();
      return;
    }
    final player = state.player;
    if (player.mode == PlayerMode.theater) {
      player.setMode(PlayerMode.mini);
      return;
    }
    state.searchFocus.unfocus();
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return Container(
      width: Tv.railWidth,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        border: const Border(right: BorderSide(color: Tv.lineSoft)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
            child: Row(
              children: [
                const TvLogo(size: 30),
                const SizedBox(width: 11),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Frek TV',
                      maxLines: 1,
                      style: TextStyle(
                        fontFamily: Tv.displayFont,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        height: 1,
                        letterSpacing: -0.8,
                        color: Tv.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'frek.org',
                      style: capsStyle.copyWith(
                        fontSize: 8.5,
                        letterSpacing: 0.9,
                        color: tv.accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          _NavItem(
            icon: Icons.home_rounded,
            label: 'Ana Sayfa',
            active: state.view == AppView.home,
            onTap: () => state.setView(AppView.home),
          ),
          _NavItem(
            icon: Icons.grid_view_rounded,
            label: 'Tüm Kanallar',
            count: state.channels.length,
            active:
                state.view == AppView.library &&
                state.mode == LibraryMode.all &&
                state.query.search.trim().isEmpty,
            onTap: () => state.openLibrary(mode: LibraryMode.all, category: '', country: ''),
          ),
          _NavItem(
            icon: Icons.star_rounded,
            label: 'Favoriler',
            count: state.favoriteChannels.length,
            active: state.view == AppView.library && state.mode == LibraryMode.favorites,
            onTap: () => state.openLibrary(mode: LibraryMode.favorites, category: ''),
          ),
          _NavItem(
            icon: Icons.history_rounded,
            label: 'Son İzlenenler',
            count: state.recentChannels.length,
            active: state.view == AppView.library && state.mode == LibraryMode.recent,
            onTap: () => state.openLibrary(mode: LibraryMode.recent, category: ''),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 16, 8),
            child: Row(
              children: [
                const Text('KATEGORİLER', style: capsStyle),
                const Spacer(),
                GestureDetector(
                  onTap: () => state.openLibrary(category: '', country: ''),
                  child: Text(
                    'Tümü',
                    style: TextStyle(
                      fontFamily: Tv.bodyFont,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: tv.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Scrollbar(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                itemCount: state.categoryOrder.length,
                itemBuilder: (context, index) {
                  final key = state.categoryOrder[index];
                  final info = categoryInfo(key);
                  final active =
                      state.view == AppView.library && state.query.category == key;
                  return _CategoryRow(
                    info: info,
                    count: state.categoryCounts[key] ?? 0,
                    active: active,
                    onTap: () => state.selectCategory(key),
                  );
                },
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: state.libraryMeta.stale
                        ? const Color(0xFFFBBF24)
                        : state.loadError != null
                        ? Tv.danger
                        : Tv.ok,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (state.libraryMeta.stale
                                ? const Color(0xFFFBBF24)
                                : Tv.ok)
                            .withValues(alpha: 0.6),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    state.status,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: Tv.bodyFont,
                      fontSize: 11.5,
                      color: Tv.textFaint,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _NavItem(
            icon: Icons.tune_rounded,
            label: 'Ayarlar',
            active: state.view == AppView.settings,
            onTap: () => state.setView(AppView.settings),
            bottomPadding: 14,
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
    this.count,
    this.bottomPadding = 2,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final int? count;
  final double bottomPadding;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 2, 12, widget.bottomPadding),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Tv.ease,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: widget.active
                  ? tv.accentSoft
                  : Colors.white.withValues(alpha: _hover ? 0.05 : 0),
              borderRadius: BorderRadius.circular(Tv.radiusSm),
              border: Border.all(
                color: widget.active ? tv.accentLine : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  widget.icon,
                  size: 17,
                  color: widget.active
                      ? tv.accent
                      : (_hover ? Tv.text : Tv.textMuted),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      fontFamily: Tv.bodyFont,
                      fontSize: 12.8,
                      fontWeight: widget.active ? FontWeight.w600 : FontWeight.w500,
                      color: widget.active ? Tv.text : Tv.textMuted,
                    ),
                  ),
                ),
                if (widget.count != null)
                  Text(
                    formatCount(widget.count!),
                    style: monoStyle.copyWith(
                      color: widget.active ? tv.accent : Tv.textFaint,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryRow extends StatefulWidget {
  const _CategoryRow({
    required this.info,
    required this.count,
    required this.active,
    required this.onTap,
  });

  final CategoryInfo info;
  final int count;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_CategoryRow> createState() => _CategoryRowState();
}

class _CategoryRowState extends State<_CategoryRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final color = Color(widget.info.color);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: widget.active
                  ? color.withValues(alpha: 0.12)
                  : Colors.white.withValues(alpha: _hover ? 0.04 : 0),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: color.withValues(alpha: 0.55), blurRadius: 7)],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.info.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: Tv.bodyFont,
                      fontSize: 12,
                      fontWeight: widget.active ? FontWeight.w600 : FontWeight.w400,
                      color: widget.active ? Tv.text : Tv.textMuted,
                    ),
                  ),
                ),
                Text(
                  formatCount(widget.count),
                  style: monoStyle.copyWith(
                    fontSize: 10,
                    color: widget.active ? color : Tv.textFaint,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.state, required this.now});

  final AppState state;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final crumb = switch (state.view) {
      AppView.home => 'Ana Sayfa',
      AppView.settings => 'Ayarlar',
      AppView.library => state.libraryTitle,
    };
    return DragToMoveArea(
      child: Container(
        height: Tv.topBarHeight,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05))),
          color: Colors.black.withValues(alpha: 0.16),
        ),
        child: Row(
          children: [
            Row(
              children: [
                Text(
                  'frek.tv',
                  style: monoStyle.copyWith(color: Tv.textFaint, fontSize: 12),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text('/', style: monoStyle.copyWith(color: Tv.textFaint)),
                ),
                Text(
                  crumb,
                  style: const TextStyle(
                    fontFamily: Tv.bodyFont,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Tv.text,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 24),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: _SearchField(state: state),
                ),
              ),
            ),
            const SizedBox(width: 16),
            TvIconButton(
              icon: Icons.refresh_rounded,
              tooltip: 'Listeyi yenile',
              onPressed: state.loading ? null : state.refreshPlaylist,
            ),
            const SizedBox(width: 8),
            TvIconButton(
              icon: Icons.keyboard_rounded,
              tooltip: 'Klavye kısayolları',
              onPressed: () => showShortcutsDialog(context),
            ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Tv.lineSoft),
              ),
              child: Row(
                children: [
                  Text(
                    formatClock(now),
                    style: const TextStyle(
                      fontFamily: Tv.bodyFont,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Tv.text,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatShortDate(now),
                    style: const TextStyle(
                      fontFamily: Tv.bodyFont,
                      fontSize: 10.5,
                      color: Tv.textFaint,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            WindowControls(
              onMinimize: state.windows.minimize,
              onMaximize: state.windows.toggleMaximize,
              onClose: state.windows.closeWindow,
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({required this.state});

  final AppState state;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final TextEditingController _controller;
  FocusNode get _focus => widget.state.searchFocus;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.state.searchDraft);
    _controller.addListener(_sync);
    _focus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (_focus.hasFocus) {
      widget.state.beginEditing();
    } else {
      widget.state.endEditing();
    }
    setState(() {});
  }

  void _sync() {
    if (_controller.text != widget.state.searchDraft) {
      widget.state.setSearch(_controller.text);
    } else {
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(covariant _SearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text != widget.state.searchDraft) {
      _controller.text = widget.state.searchDraft;
      _controller.selection = TextSelection.collapsed(offset: _controller.text.length);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_sync);
    _controller.dispose();
    _focus.removeListener(_onFocusChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final hasText = _controller.text.isNotEmpty;
    return ListenableBuilder(
      listenable: _focus,
      builder: (context, _) => Container(
        height: 38,
        padding: const EdgeInsets.only(left: 12, right: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: _focus.hasFocus ? 0.07 : 0.045),
          borderRadius: BorderRadius.circular(Tv.radiusSm),
          border: Border.all(
            color: _focus.hasFocus ? tv.accentLine : Tv.line,
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.search_rounded, size: 16, color: Tv.textFaint),
            const SizedBox(width: 9),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                style: const TextStyle(
                  fontFamily: Tv.bodyFont,
                  fontSize: 12.5,
                  color: Tv.text,
                ),
                cursorColor: tv.accent,
                cursorHeight: 15,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  hintText: 'Kanal ara… (örn. TRT, beIN, CNN)',
                  hintStyle: const TextStyle(
                    fontFamily: Tv.bodyFont,
                    fontSize: 12.5,
                    color: Tv.textFaint,
                  ),
                ),
                onSubmitted: (_) => _focus.unfocus(),
              ),
            ),
            if (hasText)
              GestureDetector(
                onTap: () {
                  _controller.clear();
                  widget.state.clearSearch();
                },
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded, size: 14, color: Tv.textFaint),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: Tv.lineSoft),
                ),
                child: Text(
                  '⌘K',
                  style: monoStyle.copyWith(fontSize: 9.5, color: Tv.textMuted),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final player = state.player;
    final channel = player.current;
    return Container(
      height: Tv.statusBarHeight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        border: const Border(top: BorderSide(color: Tv.lineSoft)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              if (channel != null) {
                player.setMode(PlayerMode.theater);
              } else {
                state.toast(ToastKind.info, 'Önce bir kanal seçin');
              }
            },
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Container(
                padding: const EdgeInsets.fromLTRB(6, 5, 14, 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Tv.lineSoft),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: channel == null
                            ? Colors.white.withValues(alpha: 0.05)
                            : tv.accent.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: channel == null ? Tv.line : tv.accentLine,
                        ),
                      ),
                      child: Icon(
                        channel == null ? Icons.tv_rounded : Icons.graphic_eq_rounded,
                        size: 17,
                        color: channel == null ? Tv.textFaint : tv.accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          channel?.name ?? 'Kanal seçilmedi',
                          style: const TextStyle(
                            fontFamily: Tv.bodyFont,
                            fontSize: 12.2,
                            fontWeight: FontWeight.w600,
                            color: Tv.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          channel == null
                              ? 'Bir kanala tıklayın'
                              : '${categoryInfo(channel.group).label}'
                                    '${channel.quality.isEmpty ? '' : ' · ${channel.quality}'}',
                          style: const TextStyle(
                            fontFamily: Tv.bodyFont,
                            fontSize: 10.5,
                            color: Tv.textFaint,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          if (channel != null) ...[
            const LiveBadge(compact: true),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              state.status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: Tv.bodyFont,
                fontSize: 11.5,
                color: Tv.textFaint,
              ),
            ),
          ),
          _VolumeControl(state: state),
          const SizedBox(width: 18),
          Container(width: 1, height: 18, color: Tv.lineSoft),
          const SizedBox(width: 18),
          Text(
            '${formatCount(state.channels.length)} kanal',
            style: monoStyle.copyWith(color: Tv.textMuted),
          ),
        ],
      ),
    );
  }
}

class _VolumeControl extends StatelessWidget {
  const _VolumeControl({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final player = state.player;
    final muted = player.muted || player.volume == 0;
    return Row(
      children: [
        TvIconButton(
          icon: muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          size: 30,
          active: muted,
          tooltip: muted ? 'Sesi aç' : 'Sessize al',
          onPressed: state.toggleMute,
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 92,
          child: SliderTheme(
            data: SliderThemeData(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
              activeTrackColor: tv.accent,
              inactiveTrackColor: Colors.white.withValues(alpha: 0.1),
              thumbColor: tv.accent,
              overlayColor: tv.accent.withValues(alpha: 0.14),
            ),
            child: Slider(
              value: player.volume.clamp(0.0, 1.0),
              onChanged: state.setVolume,
            ),
          ),
        ),
      ],
    );
  }
}

Future<void> showShortcutsDialog(BuildContext context) {
  final tv = TvTheme.of(context);
  const rows = [
    ('Space', 'Oynat / Duraklat (kanal yoksa rastgele açar)'),
    ('F', 'Tam ekran'),
    ('M', 'Sesi kapat / aç'),
    ('↑ / ↓', 'Önceki / Sonraki kanal'),
    ('← / →', 'Ses seviyesi'),
    ('R', 'Yayını yeniden yükle'),
    ('Esc', 'Oynatıcıyı küçült / pencereyi geri aç'),
    ('⌘K / Ctrl+K', 'Aramaya odaklan'),
  ];
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 520,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF0C1220),
          borderRadius: BorderRadius.circular(Tv.radiusLg),
          border: Border.all(color: Tv.line),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 60)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  'Klavye kısayolları',
                  style: TextStyle(
                    fontFamily: Tv.displayFont,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: Tv.text,
                  ),
                ),
                const Spacer(),
                TvIconButton(
                  icon: Icons.close_rounded,
                  size: 30,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 18),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Container(
                      width: 118,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: Tv.lineSoft),
                      ),
                      child: Text(
                        row.$1,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: Tv.bodyFont,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: tv.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        row.$2,
                        style: const TextStyle(
                          fontFamily: Tv.bodyFont,
                          fontSize: 12.5,
                          color: Tv.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
