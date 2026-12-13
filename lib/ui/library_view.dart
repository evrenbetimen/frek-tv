/// Kütüphane: filtre çubuğu, sonsuz kaydırmalı kanal ızgarası.
library;

import 'package:flutter/material.dart';

import '../core/catalog.dart';
import '../core/library_query.dart';
import '../core/text.dart';
import '../state/app_state.dart';
import 'theme.dart';
import 'widgets/channel_card.dart';
import 'widgets/surfaces.dart';

class LibraryView extends StatefulWidget {
  const LibraryView({super.key, required this.state});

  final AppState state;

  @override
  State<LibraryView> createState() => _LibraryViewState();
}

class _LibraryViewState extends State<LibraryView> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 700) {
      widget.state.showMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final channels = state.visibleChannels;
    final total = state.filtered.length;
    final remaining = total - channels.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(30, 24, 30, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.libraryTitle,
                          style: const TextStyle(
                            fontFamily: Tv.displayFont,
                            fontSize: 27,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.7,
                            color: Tv.text,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          state.libraryMetaLine,
                          style: const TextStyle(
                            fontFamily: Tv.bodyFont,
                            fontSize: 11.8,
                            color: Tv.textFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _FilterBar(state: state),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: channels.isEmpty
              ? _EmptyLibrary(state: state)
              : Scrollbar(
                  controller: _scroll,
                  child: CustomScrollView(
                    controller: _scroll,
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(30, 4, 30, 8),
                        sliver: SliverGrid(
                          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 250,
                            mainAxisExtent: 212,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 8,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final channel = channels[index];
                              return ChannelCard(
                                key: ValueKey('grid-${channel.key}'),
                                channel: channel,
                                isFavorite: state.isFavorite(channel),
                                onToggleFavorite: () => state.toggleFavorite(channel),
                                isPlaying: state.player.current?.key == channel.key,
                                onTap: () => state.playChannel(channel),
                              );
                            },
                            childCount: channels.length,
                          ),
                        ),
                      ),
                      if (remaining > 0)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(30, 14, 30, 30),
                            child: Center(
                              child: TvButton(
                                label: 'Daha fazla kanal göster (${formatCount(remaining)})',
                                onPressed: state.showMore,
                              ),
                            ),
                          ),
                        )
                      else
                        const SliverToBoxAdapter(child: SizedBox(height: 34)),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final countries = state.countryCounts.keys.where(isKnownCountry).toList()
      ..sort((a, b) => (state.countryCounts[b] ?? 0) - (state.countryCounts[a] ?? 0));

    return Row(
      children: [
        _Dropdown<String>(
          value: state.query.country,
          width: 186,
          items: [
            const DropdownMenuItem(value: '', child: Text('Tüm ülkeler')),
            for (final code in countries.take(90))
              DropdownMenuItem(
                value: code,
                child: Text(
                  '${code.toUpperCase()} · ${countryName(code)} (${formatCount(state.countryCounts[code] ?? 0)})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) => state.selectCountry(value ?? ''),
        ),
        const SizedBox(width: 10),
        _Dropdown<QualityBand>(
          value: state.query.quality,
          width: 148,
          items: [
            for (final band in QualityBand.values)
              DropdownMenuItem(
                value: band,
                child: Text(band == QualityBand.any ? 'Tüm kaliteler' : band.label),
              ),
          ],
          onChanged: (value) => state.setQuality(value ?? QualityBand.any),
        ),
        const SizedBox(width: 10),
        _Dropdown<SortOrder>(
          value: state.query.sort,
          width: 172,
          items: [
            for (final sort in SortOrder.values)
              DropdownMenuItem(value: sort, child: Text(sort.label)),
          ],
          onChanged: (value) => state.setSort(value ?? SortOrder.az),
        ),
        const SizedBox(width: 10),
        TvButton(
          label: 'Sıfırla',
          dense: true,
          onPressed: state.resetFilters,
        ),
      ],
    );
  }
}

class _Dropdown<T> extends StatelessWidget {
  const _Dropdown({
    required this.value,
    required this.items,
    required this.onChanged,
    required this.width,
  });

  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return Container(
      width: width,
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(Tv.radiusSm),
        border: Border.all(color: Tv.line),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          isDense: true,
          borderRadius: BorderRadius.circular(Tv.radiusMd),
          dropdownColor: const Color(0xFF111827),
          icon: const Icon(Icons.expand_more_rounded, size: 16, color: Tv.textFaint),
          style: const TextStyle(
            fontFamily: Tv.bodyFont,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Tv.text,
          ),
          items: items,
          onChanged: onChanged,
          selectedItemBuilder: (context) => [
            for (final item in items)
              Align(
                alignment: Alignment.centerLeft,
                child: DefaultTextStyle.merge(
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                  style: TextStyle(color: tv.accent.withValues(alpha: 0.9)),
                  child: item.child,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, size: 34, color: Tv.textFaint),
          const SizedBox(height: 14),
          const Text(
            'Sonuç bulunamadı',
            style: TextStyle(
              fontFamily: Tv.displayFont,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Tv.text,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Arama terimini veya filtreyi değiştirmeyi deneyin.',
            style: TextStyle(
              fontFamily: Tv.bodyFont,
              fontSize: 12.5,
              color: Tv.textMuted,
            ),
          ),
          const SizedBox(height: 18),
          TvButton(
            label: 'Filtreleri sıfırla',
            icon: Icons.restart_alt_rounded,
            onPressed: state.resetFilters,
          ),
        ],
      ),
    );
  }
}
