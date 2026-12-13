/// Oynatıcı sahnesi: sinema görünümü, yüzen mini oynatıcı ve yan panel.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/catalog.dart';
import '../core/models.dart';
import '../core/text.dart';
import '../state/app_state.dart';
import '../state/playback_controller.dart';
import 'theme.dart';
import 'widgets/surfaces.dart';

class PlayerLayer extends StatelessWidget {
  const PlayerLayer({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final player = state.player;
    return switch (player.mode) {
      PlayerMode.hidden => const SizedBox.shrink(),
      PlayerMode.theater => TheaterStage(state: state),
      PlayerMode.mini => MiniPlayer(state: state),
    };
  }
}

class _VideoSurface extends StatelessWidget {
  const _VideoSurface({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final surface = state.player.buildVideoSurface(context);
    if (surface != null) return surface;
    final channel = state.player.current;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF10182A), Color(0xFF04060B)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tv.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: tv.accentLine),
              ),
              child: Text(
                channel == null ? 'Frek TV' : initials(channel.name),
                style: TextStyle(
                  fontFamily: Tv.displayFont,
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: tv.accent,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              channel?.name ?? 'Yayın yok',
              style: const TextStyle(
                fontFamily: Tv.bodyFont,
                fontSize: 12,
                color: Tv.textFaint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TheaterStage extends StatelessWidget {
  const TheaterStage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final player = state.player;
    final channel = player.current;
    if (channel == null) return const SizedBox.shrink();

    return Positioned.fill(
      child: Container(
        color: const Color(0xFF03050A),
        child: Row(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _VideoSurface(state: state),
                  const _Vignette(),
                  _StageTopBar(state: state),
                  _StageCenter(state: state),
                  _StageBottomBar(state: state),
                ],
              ),
            ),
            _SidePanel(state: state, channel: channel),
          ],
        ),
      ),
    );
  }
}

class _Vignette extends StatelessWidget {
  const _Vignette();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.6),
              Colors.transparent,
              Colors.transparent,
              Colors.black.withValues(alpha: 0.72),
            ],
            stops: const [0, 0.22, 0.6, 1],
          ),
        ),
      ),
    );
  }
}

class _StageTopBar extends StatelessWidget {
  const _StageTopBar({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final player = state.player;
    final channel = player.current!;
    final info = categoryInfo(channel.group);
    final country = countryName(channel.country);
    final favorite = state.isFavorite(channel);

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 18, 0),
        child: Row(
          children: [
            _ChannelAvatar(channel: channel, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    channel.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: Tv.displayFont,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      info.label,
                      if (country.isNotEmpty) country,
                      if (channel.quality.isNotEmpty) channel.quality,
                      if (channel.note.isNotEmpty) channel.note,
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: Tv.bodyFont,
                      fontSize: 11,
                      color: Color(0xFF9AA4BD),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const LiveBadge(),
            const SizedBox(width: 12),
            TvIconButton(
              icon: favorite ? Icons.star_rounded : Icons.star_border_rounded,
              active: favorite,
              tooltip: favorite ? 'Favorilerden çıkar' : 'Favorilere ekle',
              onPressed: () => state.toggleFavorite(channel),
            ),
            const SizedBox(width: 8),
            TvIconButton(
              icon: Icons.picture_in_picture_alt_rounded,
              tooltip: 'Mini pencere (her zaman üstte)',
              onPressed: state.toggleCompactWindow,
            ),
            const SizedBox(width: 8),
            TvIconButton(
              icon: state.fullscreen
                  ? Icons.close_fullscreen_rounded
                  : Icons.open_in_full_rounded,
              active: state.fullscreen,
              tooltip: state.fullscreen ? 'Tam ekrandan çık' : 'Tam ekran',
              onPressed: state.toggleFullscreen,
            ),
            const SizedBox(width: 8),
            TvIconButton(
              icon: Icons.close_rounded,
              tooltip: 'Oynatıcıyı kapat',
              onPressed: state.closePlayer,
            ),
          ],
        ),
      ),
    );
  }
}

class _StageCenter extends StatelessWidget {
  const _StageCenter({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final player = state.player;
    final tv = TvTheme.of(context);
    if (player.status == PlaybackStatus.error) {
      return Center(
        child: Container(
          width: 420,
          padding: const EdgeInsets.all(26),
          decoration: BoxDecoration(
            color: const Color(0xFF0B111C).withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(Tv.radiusLg),
            border: Border.all(color: Tv.danger.withValues(alpha: 0.34)),
            boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 60)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Tv.danger.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(color: Tv.danger.withValues(alpha: 0.4)),
                ),
                child: const Icon(Icons.error_outline_rounded, color: Tv.danger, size: 24),
              ),
              const SizedBox(height: 16),
              const Text(
                'Yayın açılamadı',
                style: TextStyle(
                  fontFamily: Tv.displayFont,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: Tv.text,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                player.errorMessage ??
                    'Kaynak şu anda yanıt vermiyor olabilir.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: Tv.bodyFont,
                  fontSize: 12.5,
                  height: 1.5,
                  color: Tv.textMuted,
                ),
              ),
              if (state.settings.autoNext)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Otomatik geçiş açık: 3 saniye içinde sıradaki kanal denenecek.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: Tv.bodyFont,
                      fontSize: 10.5,
                      color: tv.accent.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TvButton(
                    label: 'Tekrar dene',
                    icon: Icons.refresh_rounded,
                    tone: TvButtonTone.solid,
                    onPressed: player.reload,
                  ),
                  const SizedBox(width: 10),
                  TvButton(
                    label: 'Sonraki kanal',
                    icon: Icons.skip_next_rounded,
                    onPressed: player.next,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    if (player.status == PlaybackStatus.loading || player.buffering) {
      return const Center(child: _Spinner());
    }

    if (player.status == PlaybackStatus.paused) {
      return Center(
        child: GestureDetector(
          onTap: player.togglePlay,
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              size: 44,
              color: Colors.white,
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return SizedBox(
      width: 46,
      height: 46,
      child: CircularProgressIndicator(
        strokeWidth: 3,
        color: tv.accent,
        backgroundColor: Colors.white.withValues(alpha: 0.08),
      ),
    );
  }
}

class _StageBottomBar extends StatelessWidget {
  const _StageBottomBar({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final player = state.player;
    final tv = TvTheme.of(context);
    final list = player.playlist;
    final index = player.current == null
        ? -1
        : list.indexWhere((c) => c.key == player.current!.key);
    final nextChannel = index >= 0 && list.isNotEmpty
        ? list[(index + 1) % list.length]
        : null;
    final muted = player.muted || player.volume == 0;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              TvIconButton(
                icon: Icons.keyboard_arrow_up_rounded,
                tooltip: 'Önceki kanal',
                onPressed: player.previous,
              ),
              const SizedBox(width: 4),
              TvIconButton(
                icon: player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 40,
                filled: true,
                active: player.playing,
                tooltip: 'Oynat / Duraklat',
                onPressed: player.togglePlay,
              ),
              const SizedBox(width: 4),
              TvIconButton(
                icon: Icons.keyboard_arrow_down_rounded,
                tooltip: 'Sonraki kanal',
                onPressed: player.next,
              ),
              const SizedBox(width: 10),
              TvIconButton(
                icon: muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                tooltip: muted ? 'Sesi aç' : 'Sessize al',
                active: muted,
                onPressed: state.toggleMute,
              ),
              SizedBox(
                width: 96,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
                    activeTrackColor: tv.accent,
                    inactiveTrackColor: Colors.white.withValues(alpha: 0.14),
                    thumbColor: tv.accent,
                  ),
                  child: Slider(
                    value: player.volume.clamp(0.0, 1.0),
                    onChanged: state.setVolume,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${(player.volume * 100).round()}%',
                style: monoStyle.copyWith(color: Tv.textMuted),
              ),
              const SizedBox(width: 14),
              Container(width: 1, height: 18, color: Colors.white.withValues(alpha: 0.1)),
              const SizedBox(width: 14),
              TvIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'Yayını yeniden yükle (R)',
                onPressed: player.reload,
              ),
              const Spacer(),
              if (nextChannel != null)
                Row(
                  children: [
                    Text('SIRADAKİ', style: capsStyle.copyWith(fontSize: 9)),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 200),
                      child: Text(
                        nextChannel.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: Tv.bodyFont,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Tv.text,
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(width: 14),
              TvIconButton(
                icon: Icons.close_fullscreen_rounded,
                tooltip: 'Küçült (boşluk: mini oynatıcı)',
                onPressed: () => player.setMode(PlayerMode.mini),
              ),
              const SizedBox(width: 4),
              TvIconButton(
                icon: Icons.close_rounded,
                tooltip: 'Kapat',
                onPressed: state.closePlayer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidePanel extends StatelessWidget {
  const _SidePanel({required this.state, required this.channel});

  final AppState state;
  final Channel channel;

  @override
  Widget build(BuildContext context) {
    final player = state.player;
    final tv = TvTheme.of(context);
    final info = categoryInfo(channel.group);
    final country = countryName(channel.country);
    final favorite = state.isFavorite(channel);
    final side = state.sidePanelChannels(channel);

    return Container(
      width: 336,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0C1220), Color(0xFF070A12)],
        ),
        border: Border(left: BorderSide(color: Color(0x24FFFFFF))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ChannelAvatar(channel: channel, size: 58),
                const SizedBox(height: 14),
                Text(
                  channel.name,
                  style: const TextStyle(
                    fontFamily: Tv.displayFont,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                    color: Tv.text,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Tag(info.label, accent: true),
                    if (country.isNotEmpty) Tag(country),
                    if (channel.quality.isNotEmpty) Tag(channel.quality),
                    for (final extra in info.all.skip(1)) Tag(extra),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  channel.note.isNotEmpty
                      ? 'Not: ${channel.note}. Yayın sağlayıcısına göre kalite ve kararlılık değişebilir.'
                      : 'Canlı yayın · ${info.all.join(', ')}',
                  style: const TextStyle(
                    fontFamily: Tv.bodyFont,
                    fontSize: 11.5,
                    height: 1.55,
                    color: Tv.textFaint,
                  ),
                ),
                const SizedBox(height: 16),
                TvButton(
                  label: favorite ? 'Favorilerden çıkar' : 'Favorilere ekle',
                  icon: favorite ? Icons.star_rounded : Icons.star_border_rounded,
                  tone: favorite ? TvButtonTone.ghost : TvButtonTone.solid,
                  wide: true,
                  onPressed: () => state.toggleFavorite(channel),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TvButton(
                        label: 'Tarayıcıda',
                        icon: Icons.open_in_new_rounded,
                        dense: true,
                        onPressed: () => launchUrl(
                          Uri.parse(channel.url),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TvButton(
                        label: 'Kopyala',
                        icon: Icons.copy_rounded,
                        dense: true,
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: channel.url));
                          state.toast(ToastKind.ok, 'Bağlantı panoya kopyalandı');
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 8),
            child: Row(
              children: [
                Text(
                  'AYNI KATEGORİDEN',
                  style: capsStyle.copyWith(fontSize: 9.5),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    formatCount(side.length),
                    style: monoStyle.copyWith(fontSize: 9.5, color: tv.accent),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Scrollbar(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                itemCount: side.length,
                itemBuilder: (context, index) {
                  final item = side[index];
                  final playing = item.key == channel.key;
                  return _SideRow(
                    channel: item,
                    playing: playing,
                    onTap: () => player.open(item, mode: PlayerMode.theater),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideRow extends StatefulWidget {
  const _SideRow({
    required this.channel,
    required this.playing,
    required this.onTap,
  });

  final Channel channel;
  final bool playing;
  final VoidCallback onTap;

  @override
  State<_SideRow> createState() => _SideRowState();
}

class _SideRowState extends State<_SideRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          margin: const EdgeInsets.only(bottom: 3),
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: BoxDecoration(
            color: widget.playing
                ? tv.accentSoft
                : Colors.white.withValues(alpha: _hover ? 0.05 : 0),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: widget.playing ? tv.accentLine : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              _ChannelAvatar(channel: widget.channel, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.channel.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: Tv.bodyFont,
                        fontSize: 12,
                        fontWeight: widget.playing ? FontWeight.w600 : FontWeight.w500,
                        color: widget.playing ? Tv.text : Tv.textMuted,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      widget.channel.quality.isEmpty
                          ? categoryInfo(widget.channel.group).label
                          : widget.channel.quality,
                      style: const TextStyle(
                        fontFamily: Tv.bodyFont,
                        fontSize: 10,
                        color: Tv.textFaint,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.playing)
                Icon(Icons.graphic_eq_rounded, size: 15, color: tv.accent),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChannelAvatar extends StatelessWidget {
  const _ChannelAvatar({required this.channel, required this.size});

  final Channel channel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Color(hashColor(channel.name));
    final placeholder = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: color.withValues(alpha: 0.34)),
      ),
      child: Text(
        initials(channel.name),
        style: TextStyle(
          fontFamily: Tv.displayFont,
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
    if (!channel.hasLogo) return placeholder;
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Image.network(
        channel.logo,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => placeholder,
        loadingBuilder: (context, child, progress) => progress == null ? child : placeholder,
      ),
    );
  }
}

/// Uygulama içinde sürüklenebilen yüzen mini oynatıcı.
class MiniPlayer extends StatefulWidget {
  const MiniPlayer({super.key, required this.state});

  final AppState state;

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  Offset? _offset;
  bool _hover = false;

  static const _width = 372.0;
  static const _height = 232.0;

  @override
  Widget build(BuildContext context) {
    final player = widget.state.player;
    final channel = player.current;
    if (channel == null) return const SizedBox.shrink();

    final media = MediaQuery.sizeOf(context);
    final defaultOffset = Offset(
      media.width - _width - 26,
      media.height - _height - Tv.statusBarHeight - 22,
    );
    final base = _offset ?? defaultOffset;
    final clamped = Offset(
      base.dx.clamp(12.0, (media.width - _width - 12).clamp(12.0, double.infinity)),
      base.dy.clamp(76.0, (media.height - _height - Tv.statusBarHeight).clamp(76.0, double.infinity)),
    );

    return Positioned(
      left: clamped.dx,
      top: clamped.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() => _offset = clamped + details.delta);
        },
        onDoubleTap: () => player.setMode(PlayerMode.theater),
        child: MouseRegion(
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: Container(
            width: _width,
            height: _height,
            decoration: BoxDecoration(
              color: const Color(0xFF070B13),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.6),
                  blurRadius: 40,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _VideoSurface(state: widget.state),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: _hover ? 1 : 0,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.55),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.7),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: _hover ? 1 : 0,
                    child: Row(
                      children: [
                        TvIconButton(
                          icon: Icons.open_in_full_rounded,
                          size: 28,
                          tooltip: 'Sinema görünümü',
                          onPressed: () => player.setMode(PlayerMode.theater),
                        ),
                        const SizedBox(width: 6),
                        TvIconButton(
                          icon: Icons.close_rounded,
                          size: 28,
                          tooltip: 'Kapat',
                          onPressed: widget.state.closePlayer,
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 10,
                  child: Row(
                    children: [
                      const LiveBadge(compact: true),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          channel.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: Tv.bodyFont,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: player.togglePlay,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            size: 19,
                            color: Colors.white,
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
      ),
    );
  }
}

/// Küçük "her zaman üstte" pencerede gösterilen kompakt oynatıcı.
class CompactPlayer extends StatelessWidget {
  const CompactPlayer({super.key, required this.player, required this.state});

  final PlaybackController player;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final channel = player.current;
    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: const Color(0xFF03050A), child: _VideoSurface(state: state)),
        Positioned(
          top: 8,
          right: 8,
          child: Row(
            children: [
              TvIconButton(
                icon: Icons.open_in_full_rounded,
                size: 28,
                tooltip: 'Geri aç',
                onPressed: state.toggleCompactWindow,
              ),
              const SizedBox(width: 6),
              TvIconButton(
                icon: Icons.close_rounded,
                size: 28,
                tooltip: 'Kapat',
                onPressed: state.closePlayer,
              ),
            ],
          ),
        ),
        Positioned(
          left: 10,
          right: 10,
          bottom: 8,
          child: Row(
            children: [
              const LiveBadge(compact: true),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  channel?.name ?? 'Frek TV',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: Tv.bodyFont,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              GestureDetector(
                onTap: player.togglePlay,
                child: Icon(
                  player.playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 20,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        // Pencereyi sürüklemek için şeffaf üst şerit.
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 26,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onPanStart: (_) => state.startWindowDrag(),
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }
}
