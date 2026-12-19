/// libmpv bulunamadığında gösterilen açıklama: ne olduğu, nasıl kurulacağı ve
/// kütüphanenin başka bir yoldan verilmesi.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../platform/libmpv_probe.dart';
import '../theme.dart';

const _mpvInstallUrl = 'https://mpv.io/installation/';

Future<void> showLibmpvDialog(
  BuildContext context, {
  required LibmpvProbeResult probe,
  required String? osRelease,
  String? operatingSystem,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.62),
    builder: (context) => LibmpvDialog(
      probe: probe,
      osRelease: osRelease,
      operatingSystem: operatingSystem,
    ),
  );
}

class LibmpvDialog extends StatefulWidget {
  const LibmpvDialog({
    super.key,
    required this.probe,
    this.osRelease,
    this.operatingSystem,
  });

  final LibmpvProbeResult probe;
  final String? osRelease;

  /// Testlerde platformu sabitlemek için; varsayılan çalışan sistem.
  final String? operatingSystem;

  @override
  State<LibmpvDialog> createState() => _LibmpvDialogState();
}

class _LibmpvDialogState extends State<LibmpvDialog> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    final hint = installHintFor(
      widget.osRelease,
      operatingSystem: widget.operatingSystem,
    );
    final detail = widget.probe.hint;

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 560,
        padding: const EdgeInsets.all(26),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Tv.danger.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(Tv.radiusSm),
                    border: Border.all(color: Tv.danger.withValues(alpha: 0.36)),
                  ),
                  child: const Icon(
                    Icons.volume_off_rounded,
                    size: 21,
                    color: Tv.danger,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bu sistemde libmpv bulunamadı',
                        style: TextStyle(
                          fontFamily: Tv.displayFont,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                          color: Tv.text,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Frek TV yayınları libmpv kütüphanesiyle oynatıyor. '
                        'Kütüphane yüklü olmadığı için oynatıcı başlatılmadı.',
                        style: TextStyle(
                          fontFamily: Tv.bodyFont,
                          fontSize: 12.8,
                          height: 1.5,
                          color: Tv.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.045),
                borderRadius: BorderRadius.circular(Tv.radiusMd),
                border: Border.all(color: Tv.lineSoft),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('KURULUM', style: capsStyle),
                      const SizedBox(width: 10),
                      Text(
                        hint.distro,
                        style: const TextStyle(
                          fontFamily: Tv.bodyFont,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Tv.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (hint.command.isNotEmpty)
                    _Command(
                      command: hint.command,
                      copied: _copied,
                      onCopy: _copy(hint.command),
                    )
                  else
                    Text(
                      hint.message ??
                          hint.alternative ??
                          'Dağıtımınızın paket yöneticisiyle libmpv kurun.',
                      style: const TextStyle(
                        fontFamily: Tv.bodyFont,
                        fontSize: 12.4,
                        height: 1.5,
                        color: Tv.textMuted,
                      ),
                    ),
                  if (hint.alternative != null && hint.command.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      hint.alternative!,
                      style: const TextStyle(
                        fontFamily: Tv.bodyFont,
                        fontSize: 11.5,
                        height: 1.4,
                        color: Tv.textFaint,
                      ),
                    ),
                  ],
                  if (detail != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      detail,
                      style: const TextStyle(
                        fontFamily: Tv.bodyFont,
                        fontSize: 11.5,
                        height: 1.4,
                        color: Tv.danger,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Kütüphane başka bir konumdaysa:',
              style: const TextStyle(
                fontFamily: Tv.bodyFont,
                fontSize: 11.5,
                color: Tv.textFaint,
              ),
            ),
            const SizedBox(height: 7),
            _Command(
              command: _overrideExample,
              copied: _copied,
              onCopy: _copy(_overrideExample),
            ),
            const SizedBox(height: 16),
            const Text(
              'Kanal listesi, arama, favoriler ve ayarlar bu sırada kullanılmaya devam eder.',
              style: TextStyle(
                fontFamily: Tv.bodyFont,
                fontSize: 11.8,
                height: 1.45,
                color: Tv.textMuted,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                TextButton(
                  onPressed: () => launchUrl(Uri.parse(_mpvInstallUrl)),
                  child: Text(
                    'mpv.io adresini aç',
                    style: TextStyle(
                      fontFamily: Tv.bodyFont,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: tv.accent,
                    ),
                  ),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: tv.accent,
                    foregroundColor: const Color(0xFF06070C),
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                  ),
                  child: const Text(
                    'Tamam',
                    style: TextStyle(
                      fontFamily: Tv.bodyFont,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String get _overrideExample =>
      libmpvOverrideExample(operatingSystem: widget.operatingSystem);

  VoidCallback _copy(String text) => () async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    setState(() => _copied = true);
  };
}

class _Command extends StatelessWidget {
  const _Command({required this.command, required this.copied, required this.onCopy});

  final String command;
  final bool copied;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.36),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Tv.lineSoft),
      ),
      child: Row(
        children: [
          Expanded(
            child: SelectableText(
              command,
              style: monoStyle.copyWith(fontSize: 12, color: Tv.text),
            ),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: onCopy,
            icon: Icon(
              copied ? Icons.check_rounded : Icons.copy_rounded,
              size: 14,
              color: Tv.textFaint,
            ),
            label: Text(
              copied ? 'Kopyalandı' : 'Kopyala',
              style: const TextStyle(
                fontFamily: Tv.bodyFont,
                fontSize: 11,
                color: Tv.textFaint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
