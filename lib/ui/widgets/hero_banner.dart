/// Ana sayfa üst kutusu: vurgulu başlık, eylemler ve sayaçlar.
library;

import 'package:flutter/material.dart';

import '../../core/models.dart';
import '../../core/text.dart';
import '../theme.dart';
import 'channel_card.dart';
import 'surfaces.dart';

class HeroStat {
  const HeroStat(this.value, this.label);

  final String value;
  final String label;
}

class HeroBanner extends StatelessWidget {
  const HeroBanner({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.stats,
    this.primaryLabel,
    this.primaryIcon,
    this.onPrimary,
    this.secondaryLabel,
    this.secondaryIcon,
    this.onSecondary,
    this.logoUrl,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final List<HeroStat> stats;
  final String? primaryLabel;
  final IconData? primaryIcon;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final IconData? secondaryIcon;
  final VoidCallback? onSecondary;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(Tv.radiusLg + 4),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          borderRadius: BorderRadius.circular(Tv.radiusLg + 4),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(const Color(0xFF0D1424), tv.accent, 0.16)!,
              const Color(0xFF070B14),
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -80,
              top: -120,
              child: Container(
                width: 420,
                height: 420,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      tv.accent.withValues(alpha: 0.34),
                      tv.accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: -60,
              bottom: -160,
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      tv.accentAlt.withValues(alpha: 0.22),
                      tv.accentAlt.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(34, 30, 34, 26),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(eyebrow, style: capsStyle.copyWith(color: tv.accent)),
                        const SizedBox(height: 12),
                        Text(title, style: Theme.of(context).textTheme.displayLarge),
                        const SizedBox(height: 12),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: Text(
                            subtitle,
                            style: const TextStyle(
                              fontFamily: Tv.bodyFont,
                              fontSize: 13.5,
                              height: 1.55,
                              color: Tv.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            if (primaryLabel != null)
                              TvButton(
                                label: primaryLabel!,
                                icon: primaryIcon,
                                tone: TvButtonTone.solid,
                                onPressed: onPrimary,
                              ),
                            if (primaryLabel != null && secondaryLabel != null)
                              const SizedBox(width: 10),
                            if (secondaryLabel != null)
                              TvButton(
                                label: secondaryLabel!,
                                icon: secondaryIcon,
                                onPressed: onSecondary,
                              ),
                          ],
                        ),
                        const SizedBox(height: 26),
                        Wrap(
                          spacing: 30,
                          runSpacing: 14,
                          children: [
                            for (final stat in stats)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    stat.value,
                                    style: const TextStyle(
                                      fontFamily: Tv.displayFont,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      color: Tv.text,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(stat.label.toUpperCase(), style: capsStyle),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (logoUrl != null && logoUrl!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 24),
                      child: _HeroArt(url: logoUrl!, name: title),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(left: 24),
                      child: Opacity(
                        opacity: 0.5,
                        child: TvLogo(size: 132),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroArt extends StatelessWidget {
  const _HeroArt({required this.url, required this.name});

  final String url;
  final String name;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 138,
      height: 138,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Text(
        initials(name),
        style: const TextStyle(
          fontFamily: Tv.displayFont,
          fontSize: 40,
          fontWeight: FontWeight.w700,
          color: Tv.text,
        ),
      ),
    );
    return Container(
      width: 138,
      height: 138,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      padding: const EdgeInsets.all(22),
      child: Image.network(
        url,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => fallback,
        loadingBuilder: (context, child, progress) => progress == null ? child : fallback,
      ),
    );
  }
}

/// Başlıklı yatay kanal satırı.
class SectionRow extends StatelessWidget {
  const SectionRow({
    super.key,
    required this.title,
    required this.channels,
    required this.onOpen,
    required this.onMore,
    this.favoriteCheck,
    this.onToggleFavorite,
    this.playingKey,
  });

  final String title;
  final List<Channel> channels;
  final void Function(Channel channel) onOpen;
  final VoidCallback? onMore;
  final bool Function(Channel channel)? favoriteCheck;
  final void Function(Channel channel)? onToggleFavorite;
  final String? playingKey;

  @override
  Widget build(BuildContext context) {
    if (channels.isEmpty) return const SizedBox.shrink();
    final tv = TvTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: Tv.displayFont,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Tv.text,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  formatCount(channels.length),
                  style: monoStyle.copyWith(color: Tv.textMuted),
                ),
              ),
              const Spacer(),
              if (onMore != null) _MoreLink(onTap: onMore!, accent: tv.accent),
            ],
          ),
        ),
        SizedBox(
          height: 206,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: channels.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final channel = channels[index];
              return ChannelCard(
                key: ValueKey('$title-${channel.key}'),
                channel: channel,
                width: 214,
                isFavorite: favoriteCheck?.call(channel) ?? false,
                isPlaying: playingKey != null && playingKey == channel.key,
                onToggleFavorite: onToggleFavorite == null
                    ? null
                    : () => onToggleFavorite!(channel),
                onTap: () => onOpen(channel),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MoreLink extends StatefulWidget {
  const _MoreLink({required this.onTap, required this.accent});

  final VoidCallback onTap;
  final Color accent;

  @override
  State<_MoreLink> createState() => _MoreLinkState();
}

class _MoreLinkState extends State<_MoreLink> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Row(
          children: [
            Text(
              'Tümünü gör',
              style: TextStyle(
                fontFamily: Tv.bodyFont,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _hover ? widget.accent : Tv.textMuted,
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              Icons.chevron_right_rounded,
              size: 17,
              color: _hover ? widget.accent : Tv.textFaint,
            ),
          ],
        ),
      ),
    );
  }
}
