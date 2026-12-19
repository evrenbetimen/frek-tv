/// Ayarlar: yayın kaynağı, oynatma, görünüm, kısayollar ve hakkında.
library;

import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import '../core/app_version.dart';

import '../core/settings.dart';
import '../state/app_state.dart';
import 'theme.dart';
import 'widgets/surfaces.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({super.key, required this.state});

  final AppState state;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final TextEditingController _url;
  final FocusNode _urlFocus = FocusNode(debugLabel: 'frek-tv-url');
  String _version = fallbackAppVersion;
  String? _cacheHint;

  @override
  void initState() {
    super.initState();
    _url = TextEditingController(text: widget.state.settings.url);
    _urlFocus.addListener(_onUrlFocus);
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final version = await readAppVersion();
    if (!mounted) return;
    setState(() => _version = version);
  }

  void _onUrlFocus() {
    if (_urlFocus.hasFocus) {
      widget.state.beginEditing();
    } else {
      widget.state.endEditing();
    }
  }

  @override
  void dispose() {
    _urlFocus.removeListener(_onUrlFocus);
    _urlFocus.dispose();
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final settings = state.settings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(30, 24, 30, 40),
      children: [
        const Text(
          'Ayarlar',
          style: TextStyle(
            fontFamily: Tv.displayFont,
            fontSize: 27,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.7,
            color: Tv.text,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Frek TV’yi kendi izleme alışkanlıklarınıza göre uyarlayın.',
          style: TextStyle(fontFamily: Tv.bodyFont, fontSize: 12, color: Tv.textFaint),
        ),
        const SizedBox(height: 22),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 880 ? 2 : 1;
            final panels = [
              _sourcePanel(state, settings),
              _playbackPanel(state, settings),
              _appearancePanel(state, settings),
              const _ShortcutsPanel(),
              _aboutPanel(state),
            ];
            if (columns == 1) {
              return Column(
                children: [
                  for (final panel in panels)
                    Padding(padding: const EdgeInsets.only(bottom: 16), child: panel),
                ],
              );
            }
            return Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: panels[0]),
                    const SizedBox(width: 16),
                    Expanded(flex: 1, child: panels[2]),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: panels[1]),
                    const SizedBox(width: 16),
                    Expanded(child: panels[3]),
                  ],
                ),
                const SizedBox(height: 16),
                panels[4],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _sourcePanel(AppState state, AppSettings settings) {
    return _Panel(
      icon: Icons.language_rounded,
      title: 'Yayın kaynağı',
      description: 'M3U playlist adresi veya yerel dosya',
      children: [
        const _FieldLabel('M3U adresi'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _TextField(
                controller: _url,
                focusNode: _urlFocus,
                hint: defaultPlaylistUrl,
                onSubmitted: state.setSourceUrl,
              ),
            ),
            const SizedBox(width: 8),
            TvButton(
              label: 'Kaydet',
              dense: true,
              onPressed: () => state.setSourceUrl(_url.text),
            ),
            const SizedBox(width: 8),
            TvButton(
              label: 'Yenile',
              dense: true,
              tone: TvButtonTone.solid,
              onPressed: state.refreshPlaylist,
            ),
          ],
        ),
        const SizedBox(height: 18),
        const _FieldLabel('Yerel liste'),
        const SizedBox(height: 8),
        Row(
          children: [
            TvButton(
              label: 'Dosya seç…',
              icon: Icons.folder_open_rounded,
              dense: true,
              onPressed: _pickLocalFile,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                settings.sourceName.isEmpty ? 'iptv-org açık listesi' : settings.sourceName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: Tv.bodyFont,
                  fontSize: 11.5,
                  color: Tv.textFaint,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            TvButton(
              label: 'Önbelleği temizle',
              dense: true,
              tone: TvButtonTone.danger,
              onPressed: () async {
                await state.clearPlaylistCache();
                if (mounted) setState(() => _cacheHint = 'Temizlendi');
              },
            ),
            const SizedBox(width: 10),
            if (_cacheHint != null)
              Text(
                _cacheHint!,
                style: const TextStyle(
                  fontFamily: Tv.bodyFont,
                  fontSize: 11.5,
                  color: Tv.textFaint,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _playbackPanel(AppState state, AppSettings settings) {
    return _Panel(
      icon: Icons.play_circle_outline_rounded,
      title: 'Oynatma',
      description: 'Kanal geçişleri ve tampon davranışı',
      children: [
        _ToggleRow(
          label: 'Açılışta son kanalı devam ettir',
          value: settings.resume,
          onChanged: (value) =>
              state.updateSettings(settings.copyWith(resume: value)),
        ),
        _ToggleRow(
          label: 'Hatalı kanalda otomatik sonrakine geç',
          value: settings.autoNext,
          onChanged: (value) =>
              state.updateSettings(settings.copyWith(autoNext: value)),
        ),
        _ToggleRow(
          label: 'Ses seviyesini hatırla',
          value: settings.rememberVolume,
          onChanged: (value) =>
              state.updateSettings(settings.copyWith(rememberVolume: value)),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const _FieldLabel('Canlı tampon'),
            const Spacer(),
            Text(
              '${settings.bufferSeconds} sn',
              style: monoStyle.copyWith(color: Tv.text, fontSize: 12),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            activeTrackColor: TvTheme.of(context).accent,
            inactiveTrackColor: Colors.white.withValues(alpha: 0.1),
            thumbColor: TvTheme.of(context).accent,
            overlayColor: TvTheme.of(context).accent.withValues(alpha: 0.14),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
          ),
          child: Slider(
            min: AppSettings.minBuffer.toDouble(),
            max: AppSettings.maxBuffer.toDouble(),
            divisions: (AppSettings.maxBuffer - AppSettings.minBuffer) ~/ 2,
            value: settings.bufferSeconds.toDouble(),
            onChanged: (value) => state.updateSettings(
              settings.copyWith(bufferSeconds: value.round()),
            ),
          ),
        ),
        const Text(
          'Tampon büyüdükçe yayın daha kararlı olur, gecikme artar.',
          style: TextStyle(fontFamily: Tv.bodyFont, fontSize: 11, color: Tv.textFaint),
        ),
      ],
    );
  }

  Widget _appearancePanel(AppState state, AppSettings settings) {
    return _Panel(
      icon: Icons.auto_awesome_rounded,
      title: 'Görünüm',
      description: 'Tema ve vurgu rengi',
      children: [
        const _FieldLabel('Vurgu rengi'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final accent in Accent.values)
              _AccentSwatch(
                accent: accent,
                active: settings.accent == accent,
                onTap: () => state.updateSettings(settings.copyWith(accent: accent)),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _ToggleRow(
          label: 'Cam (blur) efekti',
          value: settings.glass,
          onChanged: (value) =>
              state.updateSettings(settings.copyWith(glass: value)),
        ),
        _ToggleRow(
          label: 'Animasyonlar',
          value: settings.motion,
          onChanged: (value) =>
              state.updateSettings(settings.copyWith(motion: value)),
        ),
      ],
    );
  }

  Widget _aboutPanel(AppState state) {
    final platform = Platform.operatingSystem;
    return _Panel(
      icon: Icons.info_outline_rounded,
      title: 'Hakkında',
      description: 'Sürüm ve lisans bilgileri',
      children: [
        _AboutLine('Frek TV sürüm', _version),
        _AboutLine('Platform', platform),
        _AboutLine('Önbellek', state.repository.cacheFile.path),
        _AboutLine('Kaynak', state.libraryMeta.source.isEmpty ? defaultPlaylistUrl : state.libraryMeta.source),
        const SizedBox(height: 14),
        _ToggleRow(
          label: 'Güncellemeleri denetle',
          value: state.settings.updateChecks,
          onChanged: (value) => state.updateSettings(
            state.settings.copyWith(updateChecks: value),
          ),
        ),
        const Text(
          'Açılışta günde en fazla bir kez, herkese açık GitHub sürümlerine bakılır; '
          'hiçbir veri gönderilmez.',
          style: TextStyle(
            fontFamily: Tv.bodyFont,
            fontSize: 11,
            height: 1.45,
            color: Tv.textFaint,
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Kod MIT lisanslıdır. Kanal listesi iptv-org/iptv projesinden alınır (CC0). '
          'Frek TV herhangi bir yayın barındırmaz; yayın hakları ilgili yayıncılara aittir.',
          style: TextStyle(
            fontFamily: Tv.bodyFont,
            fontSize: 11,
            height: 1.5,
            color: Tv.textFaint,
          ),
        ),
      ],
    );
  }

  Future<void> _pickLocalFile() async {
    const group = XTypeGroup(
      label: 'M3U listeleri',
      extensions: ['m3u', 'm3u8', 'txt'],
    );
    final file = await openFile(acceptedTypeGroups: const [group]);
    if (file == null) return;
    await widget.state.importPlaylistFile(File(file.path));
    if (mounted) setState(() => _url.text = widget.state.settings.url);
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.icon,
    required this.title,
    required this.description,
    required this.children,
  });

  final IconData icon;
  final String title;
  final String description;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return GlassPanel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tv.accentSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: tv.accentLine),
                ),
                child: Icon(icon, size: 17, color: tv.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: Tv.bodyFont,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Tv.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      description,
                      style: const TextStyle(
                        fontFamily: Tv.bodyFont,
                        fontSize: 11,
                        color: Tv.textFaint,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...children,
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: Tv.bodyFont,
                fontSize: 12.5,
                color: Tv.textMuted,
              ),
            ),
          ),
          Transform.scale(
            scale: 0.78,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: const Color(0xFF0A0D14),
              activeTrackColor: tv.accent,
              inactiveThumbColor: Tv.textMuted,
              inactiveTrackColor: Colors.white.withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccentSwatch extends StatefulWidget {
  const _AccentSwatch({
    required this.accent,
    required this.active,
    required this.onTap,
  });

  final Accent accent;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_AccentSwatch> createState() => _AccentSwatchState();
}

class _AccentSwatchState extends State<_AccentSwatch> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final color = Color(widget.accent.primary);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: widget.active
                ? color.withValues(alpha: 0.14)
                : Colors.white.withValues(alpha: _hover ? 0.06 : 0.03),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: widget.active ? color.withValues(alpha: 0.55) : Tv.lineSoft,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, Color(widget.accent.secondary)],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 8)],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                widget.accent.label,
                style: TextStyle(
                  fontFamily: Tv.bodyFont,
                  fontSize: 11.5,
                  fontWeight: widget.active ? FontWeight.w600 : FontWeight.w500,
                  color: widget.active ? Tv.text : Tv.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShortcutsPanel extends StatelessWidget {
  const _ShortcutsPanel();

  static const _rows = [
    ('Space', 'Oynat / Duraklat'),
    ('F', 'Tam ekran'),
    ('M', 'Sesi kapat / aç'),
    ('↑ / ↓', 'Önceki / Sonraki kanal'),
    ('← / →', 'Ses seviyesi'),
    ('Esc', 'Oynatıcıyı küçült'),
    ('⌘K', 'Kanal ara'),
    ('R', 'Yayını yeniden yükle'),
  ];

  @override
  Widget build(BuildContext context) {
    return _Panel(
      icon: Icons.keyboard_rounded,
      title: 'Klavye kısayolları',
      description: 'Uzaktan kumanda gibi kullanın',
      children: [
        for (final row in _rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              children: [
                Container(
                  width: 74,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.055),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Tv.lineSoft),
                  ),
                  child: Text(
                    row.$1,
                    style: const TextStyle(
                      fontFamily: Tv.bodyFont,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Tv.text,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    row.$2,
                    style: const TextStyle(
                      fontFamily: Tv.bodyFont,
                      fontSize: 11.8,
                      color: Tv.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AboutLine extends StatelessWidget {
  const _AboutLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: Tv.bodyFont,
                fontSize: 11.5,
                color: Tv.textFaint,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: Tv.bodyFont,
                fontSize: 11.5,
                color: Tv.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: capsStyle);
  }
}

class _TextField extends StatelessWidget {
  const _TextField({
    required this.controller,
    required this.hint,
    this.focusNode,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String hint;
  final FocusNode? focusNode;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final tv = TvTheme.of(context);
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Tv.line),
      ),
      child: Center(
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          onSubmitted: onSubmitted,
          cursorColor: tv.accent,
          style: const TextStyle(
            fontFamily: Tv.bodyFont,
            fontSize: 11.8,
            color: Tv.text,
          ),
          decoration: InputDecoration(
            isDense: true,
            border: InputBorder.none,
            hintText: hint,
            hintStyle: const TextStyle(
              fontFamily: Tv.bodyFont,
              fontSize: 11.5,
              color: Tv.textFaint,
            ),
          ),
        ),
      ),
    );
  }
}
