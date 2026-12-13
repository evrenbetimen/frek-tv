/// Kanal kartı — kütüphane ızgarası ve yatay satırlarda kullanılır.
library;

import 'package:flutter/material.dart';

import '../../core/catalog.dart';
import '../../core/models.dart';
import '../../core/text.dart';
import '../theme.dart';
import 'country_badge.dart';
import 'surfaces.dart';

class ChannelCard extends StatefulWidget {
  const ChannelCard({
    super.key,
    required this.channel,
    required this.onTap,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.isPlaying = false,
    this.width,
    this.compact = false,
  });

  final Channel channel;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final bool isPlaying;
  final double? width;
  final bool compact;

  @override
  State<ChannelCard> createState() => _ChannelCardState();
}

class _ChannelCardState extends State<ChannelCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final channel = widget.channel;
    final cat = categoryInfo(channel.group);
    final country = countryName(channel.country);

    final card = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: Duration(milliseconds: tv.motion ? 180 : 0),
          curve: Tv.ease,
          transform: Matrix4.translationValues(0, _hover ? -3 : 0, 0),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Tv.radiusMd + 2),
            color: widget.isPlaying ? tv.accent.withValues(alpha: 0.07) : Colors.transparent,
            border: Border.all(
              color: widget.isPlaying
                  ? tv.accentLine
                  : (_hover ? Colors.white.withValues(alpha: 0.16) : Colors.transparent),
            ),
          ),
          padding: const EdgeInsets.all(5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Tv.radiusMd - 4),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const _CardBackdrop(),
                      Center(child: _ChannelLogo(channel: channel)),
                      if (channel.quality.isNotEmpty)
                        Positioned(
                          left: 8,
                          top: 8,
                          child: _QualityChip(label: channel.quality),
                        ),
                      Positioned(
                        right: 6,
                        top: 6,
                        child: _FavouriteButton(
                          active: widget.isFavorite,
                          visible: _hover || widget.isFavorite,
                          onTap: widget.onToggleFavorite,
                        ),
                      ),
                      if (widget.isPlaying)
                        const Positioned(left: 8, bottom: 8, child: LiveBadge(compact: true)),
                      IgnorePointer(
                        child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 160),
                        opacity: _hover ? 1 : 0,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.1),
                                Colors.black.withValues(alpha: 0.55),
                              ],
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: tv.accent,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: tv.accent.withValues(alpha: 0.45),
                                  blurRadius: 22,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.play_arrow_rounded,
                              color: Color(0xFF09050F),
                              size: 26,
                            ),
                          ),
                        ),
                      ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(7, 10, 7, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channel.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: Tv.bodyFont,
                        fontSize: 13.2,
                        fontWeight: FontWeight.w600,
                        color: Tv.text,
                        letterSpacing: -0.15,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        if (channel.country.isNotEmpty && country.isNotEmpty) ...[
                          CountryBadge(channel.country),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            [
                              cat.label,
                              if (channel.note.isNotEmpty)
                                channel.note
                              else if (country.isNotEmpty)
                                country
                              else
                                'Canlı yayın',
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: Tv.bodyFont,
                              fontSize: 11,
                              color: Tv.textFaint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (widget.width == null) return card;
    return SizedBox(width: widget.width, child: card);
  }
}

class _CardBackdrop extends StatelessWidget {
  const _CardBackdrop();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF121A2B), Color(0xFF080C15)],
        ),
      ),
    );
  }
}

class _ChannelLogo extends StatelessWidget {
  const _ChannelLogo({required this.channel});

  final Channel channel;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: 62,
      height: 62,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Color(hashColor(channel.name)).withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Color(hashColor(channel.name)).withValues(alpha: 0.36)),
      ),
      child: Text(
        initials(channel.name),
        style: TextStyle(
          fontFamily: Tv.displayFont,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: Color(hashColor(channel.name)),
          letterSpacing: -0.4,
        ),
      ),
    );

    if (!channel.hasLogo) return placeholder;
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Image.network(
        channel.logo,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => placeholder,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder,
      ),
    );
  }
}

class _QualityChip extends StatelessWidget {
  const _QualityChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final upper = label.toUpperCase();
    final isUhd = upper.contains('4K') || upper.contains('UHD');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isUhd
            ? tv.accent.withValues(alpha: 0.9)
            : Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: Tv.bodyFont,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: isUhd ? const Color(0xFF09050F) : Tv.text,
        ),
      ),
    );
  }
}

class _FavouriteButton extends StatelessWidget {
  const _FavouriteButton({
    required this.active,
    required this.visible,
    required this.onTap,
  });

  final bool active;
  final bool visible;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 150),
      opacity: visible ? 1 : 0,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 27,
          height: 27,
          decoration: BoxDecoration(
            color: active ? tv.accent : Colors.black.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: active ? tv.accent : Colors.white.withValues(alpha: 0.16),
            ),
          ),
          child: Icon(
            active ? Icons.star_rounded : Icons.star_border_rounded,
            size: 15,
            color: active ? const Color(0xFF09050F) : Tv.text,
          ),
        ),
      ),
    );
  }
}
