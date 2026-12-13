/// Frek TV görsel dili — koyu sinematik tema, cam yüzeyler, vurgu renkleri.
library;

import 'package:flutter/material.dart';

import '../core/settings.dart';

abstract final class Tv {
  static const bg = Color(0xFF05070D);
  static const bgSoft = Color(0xFF090D17);
  static const panel = Color(0x0BFFFFFF);
  static const panelStrong = Color(0x13FFFFFF);
  static const line = Color(0x17FFFFFF);
  static const lineSoft = Color(0x0DFFFFFF);
  static const text = Color(0xFFE9EEFB);
  static const textMuted = Color(0xFF9AA4BD);
  static const textFaint = Color(0xFF6C7590);
  static const danger = Color(0xFFFF5C72);
  static const ok = Color(0xFF3DDC97);

  static const railWidth = 250.0;
  static const topBarHeight = 66.0;
  static const statusBarHeight = 58.0;

  static const radiusLg = 22.0;
  static const radiusMd = 16.0;
  static const radiusSm = 11.0;

  static const displayFont = 'SpaceGrotesk';
  static const bodyFont = 'Inter';

  static const ease = Cubic(0.22, 1, 0.36, 1);
}

/// Tema uzantısı: vurgu rengi ve cam/animasyon tercihleri tek yerden okunur.
@immutable
class TvTheme extends ThemeExtension<TvTheme> {
  const TvTheme({
    required this.accent,
    required this.accentAlt,
    required this.glass,
    required this.motion,
  });

  final Color accent;
  final Color accentAlt;
  final bool glass;
  final bool motion;

  Color get accentSoft => accent.withValues(alpha: 0.16);
  Color get accentLine => accent.withValues(alpha: 0.34);

  static TvTheme of(BuildContext context) =>
      Theme.of(context).extension<TvTheme>() ??
      TvTheme(
        accent: Color(Accent.violet.primary),
        accentAlt: Color(Accent.violet.secondary),
        glass: true,
        motion: true,
      );

  @override
  TvTheme copyWith({Color? accent, Color? accentAlt, bool? glass, bool? motion}) =>
      TvTheme(
        accent: accent ?? this.accent,
        accentAlt: accentAlt ?? this.accentAlt,
        glass: glass ?? this.glass,
        motion: motion ?? this.motion,
      );

  @override
  TvTheme lerp(ThemeExtension<TvTheme>? other, double t) {
    if (other is! TvTheme) return this;
    return TvTheme(
      accent: Color.lerp(accent, other.accent, t)!,
      accentAlt: Color.lerp(accentAlt, other.accentAlt, t)!,
      glass: t < 0.5 ? glass : other.glass,
      motion: t < 0.5 ? motion : other.motion,
    );
  }
}

ThemeData buildTvTheme(AppSettings settings) {
  final accent = Color(settings.accent.primary);
  final accentAlt = Color(settings.accent.secondary);
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    fontFamily: Tv.bodyFont,
    scaffoldBackgroundColor: Tv.bg,
    canvasColor: Tv.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.white.withValues(alpha: 0.03),
    colorScheme: ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
      primary: accent,
      secondary: accentAlt,
      surface: Tv.bgSoft,
      error: Tv.danger,
    ),
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        fontFamily: Tv.displayFont,
        fontSize: 46,
        fontWeight: FontWeight.w700,
        height: 1.04,
        letterSpacing: -1.4,
        color: Tv.text,
      ),
      displayMedium: TextStyle(
        fontFamily: Tv.displayFont,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        color: Tv.text,
      ),
      headlineMedium: TextStyle(
        fontFamily: Tv.displayFont,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: Tv.text,
      ),
      titleLarge: TextStyle(
        fontFamily: Tv.bodyFont,
        fontSize: 17,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: Tv.text,
      ),
      titleMedium: TextStyle(
        fontFamily: Tv.bodyFont,
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        color: Tv.text,
      ),
      bodyMedium: TextStyle(
        fontFamily: Tv.bodyFont,
        fontSize: 13,
        height: 1.45,
        color: Tv.textMuted,
      ),
      bodySmall: TextStyle(
        fontFamily: Tv.bodyFont,
        fontSize: 11.5,
        height: 1.4,
        color: Tv.textFaint,
      ),
      labelLarge: TextStyle(
        fontFamily: Tv.bodyFont,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
        color: Tv.text,
      ),
    ),
    iconTheme: const IconThemeData(color: Tv.textMuted, size: 18),
    dividerTheme: const DividerThemeData(color: Tv.lineSoft, thickness: 1, space: 1),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: const Color(0xFF131A2A),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Tv.line),
      ),
      textStyle: const TextStyle(
        fontFamily: Tv.bodyFont,
        fontSize: 11.5,
        color: Tv.text,
      ),
      waitDuration: const Duration(milliseconds: 420),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStateProperty.all(const Color(0x24FFFFFF)),
      thickness: WidgetStateProperty.all(6),
      radius: const Radius.circular(20),
    ),
    extensions: [
      TvTheme(accent: accent, accentAlt: accentAlt, glass: settings.glass, motion: settings.motion),
    ],
  );
  return base;
}

/// Yazı tipi ağırlıklı küçük başlık (rail bölüm etiketleri, "SIRADAKİ" gibi).
const capsStyle = TextStyle(
  fontFamily: Tv.bodyFont,
  fontSize: 10.5,
  fontWeight: FontWeight.w600,
  letterSpacing: 1.2,
  color: Tv.textFaint,
);

const monoStyle = TextStyle(
  fontFamily: Tv.bodyFont,
  fontSize: 11,
  letterSpacing: 0.2,
  color: Tv.textFaint,
  fontFeatures: [FontFeature.tabularFigures()],
);
