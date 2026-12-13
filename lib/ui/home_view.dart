/// Ana sayfa: kaldığın yerden devam, kategori çipleri ve keşif satırları.
library;

import 'package:flutter/material.dart';

import '../core/catalog.dart';
import '../core/library_query.dart';
import '../core/models.dart';
import '../core/text.dart';
import '../state/app_state.dart';
import 'theme.dart';
import 'widgets/hero_banner.dart';
import 'widgets/surfaces.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final player = state.player;

    if (!state.hasChannels) {
      return _EmptyHome(state: state);
    }

    final recent = state.recentChannels;
    final favorites = state.favoriteChannels;
    final turkish = state.turkishChannels;
    final resume = state.resumeChannel;
    final topCategories = state.categoryOrder
        .where((key) => key != 'Undefined')
        .take(3)
        .toList();

    void open(Channel channel) => state.playChannel(channel);

    return ListView(
      padding: const EdgeInsets.fromLTRB(30, 26, 30, 34),
      children: [
        HeroBanner(
          eyebrow: resume != null ? 'KALDIĞIN YERDEN DEVAM ET' : 'HOŞ GELDİNİZ',
          title: resume?.name ?? 'Binlerce kanal, tek dokunuşla.',
          subtitle: resume != null
              ? 'Son izlediğin kanal hazır. Tek tıkla yayını sürdürebilir, rastgele bir kanalla da keşfe çıkabilirsin.'
              : 'Frek TV, iptv-org açık yayın listesini modern ve hızlı bir izleme deneyimine dönüştürür. Kategorilere göz atın, arayın, favorilerinizi oluşturun.',
          logoUrl: resume?.logo,
          primaryLabel: resume != null ? 'Devam et' : 'Rastgele kanal',
          primaryIcon: resume != null ? Icons.play_arrow_rounded : Icons.shuffle_rounded,
          onPrimary: resume != null ? state.resumeLast : state.randomChannel,
          secondaryLabel: resume != null ? 'Rastgele kanal' : 'Tüm kanallar',
          secondaryIcon: resume != null ? Icons.shuffle_rounded : Icons.grid_view_rounded,
          onSecondary: resume != null
              ? state.randomChannel
              : () => state.openLibrary(category: '', country: ''),
          stats: [
            HeroStat(formatCount(state.channels.length), 'Kanal'),
            HeroStat('${state.categoryOrder.length}', 'Kategori'),
            HeroStat('${state.totalCountries}', 'Ülke'),
            HeroStat(
              resume != null ? formatCount(state.favoriteChannels.length) : (state.libraryMeta.stale ? 'Önbellek' : 'Canlı'),
              resume != null ? 'Favori' : 'Kaynak',
            ),
          ],
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 34,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: state.categoryOrder.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final key = state.categoryOrder[index];
              final info = categoryInfo(key);
              final active = state.query.category == key;
              return _CategoryChip(
                info: info,
                count: state.categoryCounts[key] ?? 0,
                active: active,
                onTap: () => state.selectCategory(key),
              );
            },
          ),
        ),
        const SizedBox(height: 26),
        if (recent.isNotEmpty) ...[
          SectionRow(
            title: 'Son İzlenenler',
            channels: recent.take(14).toList(),
            playingKey: player.current?.key,
            favoriteCheck: state.isFavorite,
            onToggleFavorite: state.toggleFavorite,
            onOpen: open,
            onMore: () => state.openLibrary(mode: LibraryMode.recent),
          ),
          const SizedBox(height: 26),
        ],
        if (favorites.isNotEmpty) ...[
          SectionRow(
            title: 'Favorilerin',
            channels: favorites.take(14).toList(),
            playingKey: player.current?.key,
            favoriteCheck: state.isFavorite,
            onToggleFavorite: state.toggleFavorite,
            onOpen: open,
            onMore: () => state.openLibrary(mode: LibraryMode.favorites),
          ),
          const SizedBox(height: 26),
        ],
        if (turkish.isNotEmpty) ...[
          SectionRow(
            title: 'Türkiye’den kanallar',
            channels: turkish,
            playingKey: player.current?.key,
            favoriteCheck: state.isFavorite,
            onToggleFavorite: state.toggleFavorite,
            onOpen: open,
            onMore: () => state.selectCountry('tr'),
          ),
          const SizedBox(height: 26),
        ],
        for (final key in topCategories) ...[
          SectionRow(
            title: '${categoryInfo(key).label} kanalları',
            channels: state.channelsInCategory(key),
            playingKey: player.current?.key,
            favoriteCheck: state.isFavorite,
            onToggleFavorite: state.toggleFavorite,
            onOpen: open,
            onMore: () => state.selectCategory(key),
          ),
          const SizedBox(height: 26),
        ],
        SectionRow(
          title: 'Rastgele keşfet',
          channels: state.discoveryPicks,
          playingKey: player.current?.key,
          favoriteCheck: state.isFavorite,
          onToggleFavorite: state.toggleFavorite,
          onOpen: open,
          onMore: null,
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Icon(Icons.auto_awesome_rounded, size: 13, color: tv.accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Kanal verileri iptv-org/iptv projesinden alınır (CC0). Frek TV yayın barındırmaz.',
                style: TextStyle(
                  fontFamily: Tv.bodyFont,
                  fontSize: 10.5,
                  color: Tv.textFaint.withValues(alpha: 0.9),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CategoryChip extends StatefulWidget {
  const _CategoryChip({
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
  State<_CategoryChip> createState() => _CategoryChipState();
}

class _CategoryChipState extends State<_CategoryChip> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final color = Color(widget.info.color);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: widget.active
                ? color.withValues(alpha: 0.16)
                : Colors.white.withValues(alpha: _hover ? 0.07 : 0.04),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.active ? color.withValues(alpha: 0.5) : Tv.lineSoft,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                widget.info.label,
                style: TextStyle(
                  fontFamily: Tv.bodyFont,
                  fontSize: 12,
                  fontWeight: widget.active ? FontWeight.w600 : FontWeight.w500,
                  color: widget.active ? Tv.text : (tv.accent == color ? Tv.text : Tv.textMuted),
                ),
              ),
              const SizedBox(width: 8),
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
    );
  }
}

class _EmptyHome extends StatelessWidget {
  const _EmptyHome({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final failed = state.loadError != null;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: GlassPanel(
          padding: const EdgeInsets.all(34),
          highlight: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                failed ? Icons.wifi_off_rounded : Icons.live_tv_rounded,
                size: 40,
                color: failed ? Tv.danger : tv.accent,
              ),
              const SizedBox(height: 18),
              Text(
                failed ? 'Yayın listesi alınamadı' : 'Liste yükleniyor…',
                style: const TextStyle(
                  fontFamily: Tv.displayFont,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: Tv.text,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                failed
                    ? '${state.loadError}\nİnternet bağlantınızı kontrol edin veya Ayarlar’dan farklı bir M3U adresi deneyin.'
                    : 'iptv-org açık listesi indiriliyor. Binlerce kanal birazdan hazır olacak.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: Tv.bodyFont,
                  fontSize: 12.8,
                  height: 1.55,
                  color: Tv.textMuted,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TvButton(
                    label: 'Tekrar dene',
                    icon: Icons.refresh_rounded,
                    tone: TvButtonTone.solid,
                    onPressed: state.loadPlaylist,
                  ),
                  const SizedBox(width: 10),
                  TvButton(
                    label: 'Ayarlar',
                    icon: Icons.tune_rounded,
                    onPressed: () => state.setView(AppView.settings),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
