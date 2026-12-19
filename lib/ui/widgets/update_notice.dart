/// Güncelleme iletisi: yeni sürüm çıktığında kapatılabilir Türkçe kart.
library;

import 'package:flutter/material.dart';

import '../../core/update_check.dart';
import '../theme.dart';
import 'surfaces.dart';

class UpdateNotice extends StatelessWidget {
  const UpdateNotice({
    super.key,
    required this.offer,
    required this.onDownload,
    required this.onSkip,
    required this.onDismiss,
  });

  final UpdateOffer offer;
  final VoidCallback onDownload;
  final VoidCallback onSkip;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return Container(
      width: 360,
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF101725).withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(Tv.radiusMd),
        border: Border.all(color: tv.accentLine),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 34,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: tv.accentSoft,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: tv.accentLine),
                ),
                child: Icon(
                  Icons.system_update_alt_rounded,
                  size: 17,
                  color: tv.accent,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Frek TV ${offer.version} çıktı',
                      style: const TextStyle(
                        fontFamily: Tv.bodyFont,
                        fontSize: 13.2,
                        fontWeight: FontWeight.w700,
                        color: Tv.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      offer.directDownload
                          ? 'Bu platform için hazır paket var.'
                          : 'İndirmeler sürüm sayfasında.',
                      style: const TextStyle(
                        fontFamily: Tv.bodyFont,
                        fontSize: 11.5,
                        height: 1.35,
                        color: Tv.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Kapat',
                onPressed: onDismiss,
                iconSize: 16,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, color: Tv.textFaint),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              TvButton(
                label: 'İndir',
                icon: Icons.download_rounded,
                dense: true,
                tone: TvButtonTone.solid,
                onPressed: onDownload,
              ),
              const SizedBox(width: 8),
              TvButton(
                label: 'Bu sürümü atla',
                dense: true,
                tone: TvButtonTone.quiet,
                onPressed: onSkip,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
