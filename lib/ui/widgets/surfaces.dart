/// Ortak yüzeyler: arka plan ışıkları, cam paneller, düğmeler ve rozetler.
library;

import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme.dart';

/// Arka plandaki "aurora" ışıkları ve ince ızgara.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, required this.motion});

  final bool motion;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.55),
                radius: 1.35,
                colors: [Color(0xFF0A1120), Tv.bg],
              ),
            ),
          ),
          Positioned(
            top: -260,
            left: -160,
            child: _Glow(size: 620, color: tv.accent, opacity: 0.36),
          ),
          Positioned(
            bottom: -340,
            right: -200,
            child: _Glow(size: 760, color: tv.accentAlt, opacity: 0.3),
          ),
          Positioned(
            top: 220,
            right: 320,
            child: _Glow(size: 460, color: const Color(0xFF3DDC97), opacity: 0.14),
          ),
          const Positioned.fill(child: _Grid()),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color, required this.opacity});

  final double size;
  final Color color;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: opacity), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GridPainter(), size: Size.infinite);
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..strokeWidth = 1
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white.withValues(alpha: 0.05), Colors.white.withValues(alpha: 0)],
        stops: const [0, 0.82],
      ).createShader(rect);
    const step = 64.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Cam yüzey: ayarlardaki "cam efekti" kapalıyken blur yerine düz panel.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = Tv.radiusLg,
    this.highlight = false,
    this.border = true,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool highlight;
  final bool border;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final decoration = BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: border ? Border.all(color: highlight ? tv.accentLine : Tv.line) : null,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          color ??
              (highlight
                  ? tv.accent.withValues(alpha: 0.12)
                  : const Color(0xFF101827).withValues(alpha: 0.86)),
          const Color(0xFF0A0F1A).withValues(alpha: 0.82),
        ],
      ),
    );
    final content = Padding(padding: padding, child: child);
    if (!tv.glass) {
      return DecoratedBox(
        decoration: decoration.copyWith(
          gradient: null,
          color: const Color(0xFF0C1220),
        ),
        child: content,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: DecoratedBox(decoration: decoration, child: content),
      ),
    );
  }
}

enum TvButtonTone { solid, ghost, danger, quiet }

class TvButton extends StatefulWidget {
  const TvButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.tone = TvButtonTone.ghost,
    this.dense = false,
    this.wide = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final TvButtonTone tone;
  final bool dense;
  final bool wide;

  @override
  State<TvButton> createState() => _TvButtonState();
}

class _TvButtonState extends State<TvButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final solid = widget.tone == TvButtonTone.solid;
    final danger = widget.tone == TvButtonTone.danger;
    final quiet = widget.tone == TvButtonTone.quiet;
    final base = solid
        ? tv.accent
        : danger
        ? Tv.danger
        : Colors.white.withValues(alpha: quiet ? 0.02 : 0.045);
    final background = solid
        ? (_hover ? Color.lerp(tv.accent, Colors.white, 0.12)! : tv.accent)
        : base.withValues(alpha: _hover ? (quiet ? 0.07 : 0.1) : (quiet ? 0.02 : 0.045));
    final foreground = solid && !danger
        ? const Color(0xFF09050F)
        : danger
        ? Tv.danger
        : Tv.text;

    return MouseRegion(
      cursor: widget.onPressed == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Tv.ease,
          padding: EdgeInsets.symmetric(
            horizontal: widget.dense ? 12 : 18,
            vertical: widget.dense ? 8 : 12,
          ),
          width: widget.wide ? double.infinity : null,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(Tv.radiusSm),
            border: solid || danger
                ? Border.all(color: Colors.white.withValues(alpha: _hover ? 0.18 : 0.08))
                : Border.all(color: Tv.line),
            boxShadow: solid
                ? [
                    BoxShadow(
                      color: tv.accent.withValues(alpha: _hover ? 0.4 : 0.22),
                      blurRadius: 26,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: widget.wide ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: widget.dense ? 15 : 17, color: foreground),
                const SizedBox(width: 9),
              ],
              Text(
                widget.label,
                style: TextStyle(
                  fontFamily: Tv.bodyFont,
                  fontSize: widget.dense ? 12 : 13,
                  fontWeight: FontWeight.w600,
                  color: foreground,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yuvarlatılmış kare ikon düğmesi (oynatıcı ve üst çubuk).
class TvIconButton extends StatefulWidget {
  const TvIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.size = 36,
    this.active = false,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double size;
  final bool active;
  final bool filled;

  @override
  State<TvIconButton> createState() => _TvIconButtonState();
}

class _TvIconButtonState extends State<TvIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final color = widget.active
        ? tv.accent
        : (_hover ? Tv.text : Tv.textMuted);
    final button = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: widget.active
                ? tv.accentSoft
                : widget.filled
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.white.withValues(alpha: _hover ? 0.09 : 0.045),
            borderRadius: BorderRadius.circular(widget.size * 0.32),
            border: Border.all(
              color: widget.active ? tv.accentLine : Tv.lineSoft,
            ),
          ),
          child: Icon(widget.icon, size: widget.size * 0.46, color: color),
        ),
      ),
    );
    if (widget.tooltip == null) return button;
    return Tooltip(message: widget.tooltip!, child: button);
  }
}

/// "CANLI" rozeti.
class LiveBadge extends StatelessWidget {
  const LiveBadge({super.key, this.label = 'CANLI', this.compact = false});

  final String label;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 9, vertical: compact ? 3 : 4),
      decoration: BoxDecoration(
        color: Tv.danger.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Tv.danger.withValues(alpha: 0.34)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: Tv.danger,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: Tv.danger.withValues(alpha: 0.6), blurRadius: 8),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontFamily: Tv.bodyFont,
              fontSize: compact ? 9 : 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: const Color(0xFFFFA5B1),
            ),
          ),
        ],
      ),
    );
  }
}

/// Küçük etiket (kategori, kalite, ülke).
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.accent = false, this.icon});

  final String label;
  final bool accent;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: accent ? tv.accentSoft : Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent ? tv.accentLine : Tv.lineSoft),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: accent ? tv.accent : Tv.textMuted),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: Tv.bodyFont,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: accent ? tv.accent : Tv.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Uygulama logosu: yuvarlak köşeli TV gövdesi + oynat üçgeni.
class TvLogo extends StatelessWidget {
  const TvLogo({super.key, this.size = 30});

  final double size;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LogoPainter(tv.accent, tv.accentAlt)),
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.start, this.end);

  final Color start;
  final Color end;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.072;
    final rect = Rect.fromLTWH(
      size.width * 0.06,
      size.height * 0.2,
      size.width * 0.88,
      size.height * 0.62,
    );
    final paint = Paint()
      ..shader = LinearGradient(colors: [start, end]).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(size.width * 0.2)),
      paint,
    );
    final fill = Paint()..shader = LinearGradient(colors: [start, end]).createShader(rect);
    final path = Path()
      ..moveTo(size.width * 0.41, size.height * 0.37)
      ..lineTo(size.width * 0.41, size.height * 0.65)
      ..lineTo(size.width * 0.63, size.height * 0.51)
      ..close();
    canvas.drawPath(path, fill);
    canvas.drawLine(
      Offset(size.width * 0.34, size.height * 0.93),
      Offset(size.width * 0.66, size.height * 0.93),
      paint..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _LogoPainter oldDelegate) =>
      oldDelegate.start != start || oldDelegate.end != end;
}
