/// Bildirimler, açılış perdesi ve pencere düğmeleri.
library;

import 'package:flutter/material.dart';

import '../../state/app_state.dart';
import '../theme.dart';
import 'surfaces.dart';

class ToastLayer extends StatelessWidget {
  const ToastLayer({
    super.key,
    required this.toasts,
    required this.onDismiss,
    this.notice,
  });

  final List<ToastItem> toasts;
  final void Function(int id) onDismiss;

  /// Bildirimlerin üstünde duran kalıcı kart (ör. güncelleme iletisi).
  final Widget? notice;

  @override
  Widget build(BuildContext context) {
    final card = notice;
    if (toasts.isEmpty && card == null) return const SizedBox.shrink();
    return Positioned(
      right: 22,
      bottom: Tv.statusBarHeight + 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (card != null)
            Padding(padding: const EdgeInsets.only(top: 8), child: card),
          for (final toast in toasts)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _ToastCard(toast: toast, onDismiss: () => onDismiss(toast.id)),
            ),
        ],
      ),
    );
  }
}

class _ToastCard extends StatelessWidget {
  const _ToastCard({required this.toast, required this.onDismiss});

  final ToastItem toast;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final (icon, color) = switch (toast.kind) {
      ToastKind.ok => (Icons.check_circle_outline_rounded, Tv.ok),
      ToastKind.warn => (Icons.info_outline_rounded, const Color(0xFFFBBF24)),
      ToastKind.error => (Icons.error_outline_rounded, Tv.danger),
      ToastKind.info => (Icons.bolt_rounded, tv.accent),
    };
    return GestureDetector(
      onTap: onDismiss,
      child: Container(
        width: 330,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF101725).withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(Tv.radiusMd),
          border: Border.all(color: color.withValues(alpha: 0.32)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.55),
              blurRadius: 30,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                toast.message,
                style: const TextStyle(
                  fontFamily: Tv.bodyFont,
                  fontSize: 12.2,
                  height: 1.35,
                  color: Tv.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Açılış perdesi: liste indirilirken gösterilir, bitince yumuşakça kaybolur.
class BootCurtain extends StatelessWidget {
  const BootCurtain({
    super.key,
    required this.progress,
    required this.message,
    required this.done,
  });

  final double progress;
  final String message;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return IgnorePointer(
      ignoring: done,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 520),
        curve: Tv.ease,
        opacity: done ? 0 : 1,
        child: Container(
          color: const Color(0xFF05070D),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TvLogo(size: 62),
              const SizedBox(height: 18),
              Text(
                'Frek TV',
                style: TextStyle(
                  fontFamily: Tv.displayFont,
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.6,
                  color: tv.accent,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: 240,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.02, 1),
                    minHeight: 3,
                    backgroundColor: Colors.white.withValues(alpha: 0.08),
                    valueColor: AlwaysStoppedAnimation(tv.accent),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(message, style: monoStyle.copyWith(color: Tv.textFaint)),
            ],
          ),
        ),
      ),
    );
  }
}

/// macOS/Windows penceresi için özel düğmeler (başlık çubuğu gizli).
class WindowControls extends StatelessWidget {
  const WindowControls({
    super.key,
    required this.onMinimize,
    required this.onMaximize,
    required this.onClose,
  });

  final VoidCallback onMinimize;
  final VoidCallback onMaximize;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Dot(color: const Color(0xFF3DDC97), onTap: onMinimize, icon: Icons.remove_rounded),
        const SizedBox(width: 6),
        _Dot(color: tv.accent, onTap: onMaximize, icon: Icons.crop_square_rounded),
        const SizedBox(width: 6),
        _Dot(color: Tv.danger, onTap: onClose, icon: Icons.close_rounded),
      ],
    );
  }
}

class _Dot extends StatefulWidget {
  const _Dot({required this.color, required this.onTap, required this.icon});

  final Color color;
  final VoidCallback onTap;
  final IconData icon;

  @override
  State<_Dot> createState() => _DotState();
}

class _DotState extends State<_Dot> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          width: 15,
          height: 15,
          decoration: BoxDecoration(
            color: _hover ? widget.color : widget.color.withValues(alpha: 0.42),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: _hover
              ? Icon(widget.icon, size: 9, color: const Color(0xFF080B12))
              : null,
        ),
      ),
    );
  }
}
