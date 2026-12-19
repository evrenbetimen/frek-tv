/// Kalıcı ayarlar: varsayılanlar, doğrulama ve JSON (de)serileştirme.
library;

const defaultPlaylistUrl = 'https://iptv-org.github.io/iptv/index.m3u';

/// Vurgu renkleri. Varsayılan marka rengi: mor (uygulama ikonunun moru).
enum Accent {
  violet('Mor', 0xFFBB4DF5, 0xFF34D399),
  cyan('Camgöbeği', 0xFF22D3EE, 0xFF7C5CFF),
  lime('Limon', 0xFFA3E635, 0xFF22D3EE),
  amber('Kehribar', 0xFFFBBF24, 0xFFFB7185),
  rose('Gül', 0xFFFB7185, 0xFFA78BFA);

  const Accent(this.label, this.primary, this.secondary);

  final String label;
  final int primary;
  final int secondary;

  static Accent fromId(String? id) =>
      Accent.values.firstWhere((a) => a.name == id, orElse: () => Accent.violet);
}

class AppSettings {
  const AppSettings({
    this.url = defaultPlaylistUrl,
    this.sourceName = '',
    this.resume = true,
    this.autoNext = true,
    this.rememberVolume = true,
    this.volume = 0.8,
    this.muted = false,
    this.bufferSeconds = 12,
    this.accent = Accent.violet,
    this.glass = true,
    this.motion = true,
    this.updateChecks = true,
  });

  final String url;
  final String sourceName;
  final bool resume;
  final bool autoNext;
  final bool rememberVolume;
  final double volume;
  final bool muted;
  final int bufferSeconds;
  final Accent accent;
  final bool glass;
  final bool motion;

  /// Açılışta güncelleme denetimi (günde en fazla bir kez, açık/kapalı).
  final bool updateChecks;

  static const defaults = AppSettings();

  static const minBuffer = 6;
  static const maxBuffer = 60;

  AppSettings copyWith({
    String? url,
    String? sourceName,
    bool? resume,
    bool? autoNext,
    bool? rememberVolume,
    double? volume,
    bool? muted,
    int? bufferSeconds,
    Accent? accent,
    bool? glass,
    bool? motion,
    bool? updateChecks,
  }) => AppSettings(
    url: url ?? this.url,
    sourceName: sourceName ?? this.sourceName,
    resume: resume ?? this.resume,
    autoNext: autoNext ?? this.autoNext,
    rememberVolume: rememberVolume ?? this.rememberVolume,
    volume: volume ?? this.volume,
    muted: muted ?? this.muted,
    bufferSeconds: bufferSeconds ?? this.bufferSeconds,
    accent: accent ?? this.accent,
    glass: glass ?? this.glass,
    motion: motion ?? this.motion,
    updateChecks: updateChecks ?? this.updateChecks,
  );

  Map<String, dynamic> toJson() => {
    'url': url,
    'sourceName': sourceName,
    'resume': resume,
    'autoNext': autoNext,
    'rememberVolume': rememberVolume,
    'volume': volume,
    'muted': muted,
    'buffer': bufferSeconds,
    'accent': accent.name,
    'glass': glass,
    'motion': motion,
    'updateChecks': updateChecks,
  };

  /// Bozuk ya da eksik alanlar varsayılana düşer; değerler güvenli aralığa çekilir.
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final url = json['url'];
    final volume = _asDouble(json['volume']);
    final buffer = _asInt(json['buffer']);
    return AppSettings(
      url: url is String && url.trim().isNotEmpty ? url.trim() : defaultPlaylistUrl,
      sourceName: json['sourceName'] is String ? json['sourceName'] as String : '',
      resume: _asBool(json['resume'], true),
      autoNext: _asBool(json['autoNext'], true),
      rememberVolume: _asBool(json['rememberVolume'], true),
      volume: volume == null ? 0.8 : volume.clamp(0.0, 1.0),
      muted: _asBool(json['muted'], false),
      bufferSeconds: buffer == null ? 12 : buffer.clamp(minBuffer, maxBuffer),
      accent: Accent.fromId(json['accent'] is String ? json['accent'] as String : null),
      glass: _asBool(json['glass'], true),
      motion: _asBool(json['motion'], true),
      updateChecks: _asBool(json['updateChecks'], true),
    );
  }

  static double? _asDouble(Object? value) => switch (value) {
    final num n => n.toDouble(),
    final String s => double.tryParse(s),
    _ => null,
  };

  static int? _asInt(Object? value) => switch (value) {
    final num n => n.round(),
    final String s => int.tryParse(s),
    _ => null,
  };

  static bool _asBool(Object? value, bool fallback) => switch (value) {
    final bool b => b,
    'true' => true,
    'false' => false,
    _ => fallback,
  };
}
