/// Oynatıcı sözleşmesi ve media_kit (libmpv) uygulaması.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import '../core/models.dart';

enum PlayerMode { hidden, theater, mini }

enum PlaybackStatus { idle, loading, playing, paused, error }

/// Arayüzün oynatıcıdan beklediği her şey. Golden/widget testleri sahte bir
/// uygulama ile çalışır; media_kit bu sözleşmenin arkasında kalır.
abstract class PlaybackController extends ChangeNotifier {
  /// Oynatıcı bu sistemde kullanılabilir mi? libmpv bulunamadığında `false`;
  /// arayüz oynatma düğmelerini bu duruma göre karşılar.
  bool get available => true;

  Channel? get current;

  PlayerMode get mode;

  PlaybackStatus get status;

  String? get errorMessage;

  bool get buffering;

  bool get playing;

  /// 0..1
  double get volume;

  bool get muted;

  List<Channel> get playlist;

  bool get autoNext;

  set autoNext(bool value);

  int get bufferSeconds;

  set bufferSeconds(int value);

  /// Varsa gerçek video yüzeyi; testlerde `null` yer tutucu çizilir.
  Widget? buildVideoSurface(BuildContext context);

  Future<void> open(
    Channel channel, {
    PlayerMode mode = PlayerMode.theater,
    bool autoplay = true,
  });

  Future<void> togglePlay();

  Future<void> play();

  Future<void> pause();

  Future<void> close();

  Future<void> next({bool autoSkip = false});

  Future<void> previous();

  Future<void> reload();

  Future<void> setVolume(double value, {bool remember = true});

  Future<void> toggleMute();

  Future<void> changeVolume(double delta);

  void setMode(PlayerMode mode);

  void setPlaylist(List<Channel> channels);

  /// Bir kanal gerçekten açıldığında tetiklenir (son izlenenler için).
  void Function(Channel channel)? onChannelOpened;

  /// Hata sonrası otomatik geçiş anında bilgilendirme.
  void Function(String message)? onNotice;
}

/// libmpv bulunamadığında oynatıcının yerine geçen uygulama.
///
/// Hiçbir şey açmaz, hiçbir yayını oynatmaya çalışmaz; kütüphane, arama,
/// favoriler ve ayarlar çalışmaya devam etsin diye sessiz durur.
class UnavailablePlaybackController extends PlaybackController {
  UnavailablePlaybackController({
    this.autoNext = true,
    this.bufferSeconds = 12,
    double initialVolume = 0.8,
    bool initialMuted = false,
  }) : _volume = initialVolume.clamp(0.0, 1.0),
       _muted = initialMuted;

  @override
  bool get available => false;

  @override
  bool autoNext;

  @override
  int bufferSeconds;

  @override
  Channel? get current => null;

  @override
  PlayerMode get mode => PlayerMode.hidden;

  @override
  PlaybackStatus get status => PlaybackStatus.idle;

  @override
  String? get errorMessage => null;

  @override
  bool get buffering => false;

  @override
  bool get playing => false;

  @override
  double get volume => _muted ? 0 : _volume;

  @override
  bool get muted => _muted;

  @override
  List<Channel> get playlist => const [];

  double _volume;
  bool _muted;

  @override
  Widget? buildVideoSurface(BuildContext context) => null;

  @override
  Future<void> open(
    Channel channel, {
    PlayerMode mode = PlayerMode.theater,
    bool autoplay = true,
  }) async {}

  @override
  Future<void> togglePlay() async {}

  @override
  Future<void> play() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> close() async {}

  @override
  Future<void> next({bool autoSkip = false}) async {}

  @override
  Future<void> previous() async {}

  @override
  Future<void> reload() async {}

  @override
  Future<void> setVolume(double value, {bool remember = true}) async {
    _volume = value.clamp(0.0, 1.0);
    if (_volume > 0) _muted = false;
    notifyListeners();
  }

  @override
  Future<void> toggleMute() async {
    _muted = !_muted;
    notifyListeners();
  }

  @override
  Future<void> changeVolume(double delta) async {
    if (_muted && delta > 0) _muted = false;
    await setVolume((_muted ? 0 : _volume) + delta);
  }

  @override
  void setMode(PlayerMode mode) {}

  @override
  void setPlaylist(List<Channel> channels) {}
}

/// media_kit + libmpv: HLS, MP4/WebM, kanal bazlı User-Agent ve akıllı kurtarma.
class MediaKitPlaybackController extends PlaybackController {
  MediaKitPlaybackController({
    this.autoNext = true,
    this.bufferSeconds = 12,
    double initialVolume = 0.8,
    bool initialMuted = false,
  }) : _volume = initialVolume.clamp(0.0, 1.0),
       _muted = initialMuted,
       _player = Player() {
    _subscriptions.addAll([
      _player.stream.playing.listen(_onPlaying),
      _player.stream.buffering.listen(_onBuffering),
      _player.stream.error.listen(_onError),
      // Gerçek oynatma başlangıcı yalnızca konum ilerlemesiyle doğrulanır:
      // media_kit `playing: true` olayını çözümleme tamamlanmadan yayınlayabiliyor.
      _player.stream.position.listen(_onPosition),
    ]);
    _player.setVolume(_muted ? 0 : _volume * 100);
  }

  final Player _player;
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  VideoController? _video;

  Channel? _current;
  PlayerMode _mode = PlayerMode.hidden;
  PlaybackStatus _status = PlaybackStatus.idle;
  String? _errorMessage;
  bool _buffering = false;
  bool _playing = false;
  double _volume;
  bool _muted;
  List<Channel> _playlist = const [];

  int _retry = 0;
  int _generation = 0;

  /// `_player.open` tamamlanan nesil; eski yayının konum olayları yok sayılır.
  int _openGeneration = -1;
  int _autoSkips = 0;
  Timer? _retryTimer;
  Timer? _watchdog;
  Timer? _autoNextTimer;

  @override
  bool autoNext;

  @override
  int bufferSeconds;

  @override
  Channel? get current => _current;

  @override
  PlayerMode get mode => _mode;

  @override
  PlaybackStatus get status => _status;

  @override
  String? get errorMessage => _errorMessage;

  @override
  bool get buffering => _buffering;

  @override
  bool get playing => _playing;

  @override
  double get volume => _volume;

  @override
  bool get muted => _muted;

  @override
  List<Channel> get playlist => _playlist;

  static const _loadingTimeout = Duration(seconds: 22);
  static const _maxRetries = 2;
  static const _maxAutoSkips = 3;
  static const _autoNextDelay = Duration(milliseconds: 3200);

  @override
  Widget? buildVideoSurface(BuildContext context) {
    final video = _video;
    if (video == null) return null;
    return Video(
      controller: video,
      controls: NoVideoControls,
      fit: BoxFit.contain,
      fill: const Color(0xFF04060B),
    );
  }

  @override
  Future<void> open(
    Channel channel, {
    PlayerMode mode = PlayerMode.theater,
    bool autoplay = true,
  }) async {
    _current = channel;
    _mode = mode == PlayerMode.hidden ? PlayerMode.theater : mode;
    _retry = 0;
    _generation++;
    final generation = _generation;
    _cancelTimers();
    _video ??= VideoController(_player);
    onChannelOpened?.call(channel);
    await _start(channel, autoplay: autoplay, generation: generation);
  }

  Future<void> _start(
    Channel channel, {
    bool autoplay = true,
    required int generation,
  }) async {
    _status = PlaybackStatus.loading;
    _errorMessage = null;
    _buffering = true;
    notifyListeners();

    _watchdog?.cancel();
    _watchdog = Timer(_loadingTimeout, () {
      if (_status == PlaybackStatus.playing || _status == PlaybackStatus.error) return;
      _fail('Yayın adresi yanıt vermiyor (zaman aşımı).');
    });

    try {
      await _applyStreamSettings(channel);
      // Kullanıcı bu arada oynatıcıyı kapatmış ya da kanal değiştirmiş olabilir.
      if (generation != _generation) return;
      await _player.open(_mediaFor(channel), play: autoplay);
      if (generation != _generation) return;
      _openGeneration = generation;
    } catch (_) {
      if (generation != _generation) return;
      _fail('Yayın açılamadı. Kaynak şu anda yanıt vermiyor olabilir.');
    }
  }

  Media _mediaFor(Channel channel) => Media(
    channel.url,
    httpHeaders: channel.userAgent.isEmpty
        ? null
        : {
            'User-Agent': channel.userAgent,
            'X-Requested-With': 'XMLHttpRequest',
          },
  );

  Future<void> _applyStreamSettings(Channel channel) async {
    final platform = _player.platform;
    if (platform is! NativePlayer) return;
    try {
      await platform.setProperty('cache', 'yes');
      await platform.setProperty('cache-secs', '$bufferSeconds');
      await platform.setProperty('demuxer-readahead-secs', '$bufferSeconds');
      await platform.setProperty('demuxer-max-buffer', '${bufferSeconds * 4}MiB');
      await platform.setProperty('demuxer-max-back-buffer', '48MiB');
      await platform.setProperty(
        'http-header-fields',
        channel.userAgent.isEmpty ? '' : 'User-Agent: ${channel.userAgent}',
      );
    } catch (_) {
      // Bazı mpv sürümleri bu özellikleri tanımayabilir; oynatma sürer.
    }
  }

  void _onPlaying(bool value) {
    _playing = value;
    if (value) {
      // Yalnızca duraklatılmış bir yayının devamı burada işaretlenir; ilk
      // başlangıç `_onPosition` ile doğrulanır.
      if (_status == PlaybackStatus.paused) _status = PlaybackStatus.playing;
    } else if (_status == PlaybackStatus.playing) {
      _status = PlaybackStatus.paused;
    }
    notifyListeners();
  }

  void _onPosition(Duration position) {
    if (position <= Duration.zero) return;
    if (_current == null) return;
    // Yalnızca bu nesilin medyası açıldıktan sonraki konumlar sayılır; aksi
    // hâlde önceki kanalın olayları yeni kanalı "oynuyor" gösterebilir.
    if (_generation != _openGeneration) return;
    // Gözcü hata verdikten sonra geç gelen ilk kare de kurtarılmalı; aksi hâlde
    // oynayan yayının üstünde hata kartı kalır ve otomatik geçiş devreye girer.
    if (_status != PlaybackStatus.loading && _status != PlaybackStatus.error) {
      return;
    }
    _watchdog?.cancel();
    _autoNextTimer?.cancel();
    _status = PlaybackStatus.playing;
    _errorMessage = null;
    _buffering = false;
    _autoSkips = 0;
    notifyListeners();
  }

  void _onBuffering(bool value) {
    if (_buffering == value) return;
    _buffering = value;
    notifyListeners();
  }

  void _onError(String message) {
    if (_status == PlaybackStatus.error) return;
    _handleFailure(message);
  }

  void _handleFailure(String reason) {
    if (_retry < _maxRetries) {
      _retry++;
      _status = PlaybackStatus.loading;
      _buffering = true;
      notifyListeners();
      _retryTimer?.cancel();
      final generation = _generation;
      _retryTimer = Timer(Duration(milliseconds: 700 * _retry), () {
        final channel = _current;
        if (channel == null || generation != _generation) return;
        _watchdog?.cancel();
        _player.open(_mediaFor(channel));
        _watchdog = Timer(_loadingTimeout, () => _fail(_messageFor(reason)));
      });
      return;
    }
    _fail(_messageFor(reason));
  }

  void _fail(String message) {
    _watchdog?.cancel();
    _status = PlaybackStatus.error;
    _errorMessage = message;
    _buffering = false;
    notifyListeners();
    if (autoNext && _autoSkips < _maxAutoSkips) {
      _autoNextTimer?.cancel();
      _autoNextTimer = Timer(_autoNextDelay, () {
        if (_status != PlaybackStatus.error) return;
        _autoSkips++;
        onNotice?.call('Kanal açılamadı, sonrakine geçiliyor…');
        next(autoSkip: true);
      });
    }
  }

  String _messageFor(String reason) {
    final lower = reason.toLowerCase();
    if (lower.contains('timeout') || lower.contains('timed out')) {
      return 'Yayın adresi yanıt vermiyor (zaman aşımı).';
    }
    if (lower.contains('404') || lower.contains('not found')) {
      return 'Kanal yayınına ulaşılamadı (sunucu yanıt vermiyor).';
    }
    if (lower.contains('403') || lower.contains('forbidden')) {
      return 'Yayın coğrafi olarak kısıtlı ya da erişim kapalı.';
    }
    return 'Yayın açılamadı. Kaynak şu anda yanıt vermiyor olabilir.';
  }

  @override
  Future<void> togglePlay() async {
    if (_current == null) return;
    if (_playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> close() async {
    _generation++;
    _cancelTimers();
    _current = null;
    _status = PlaybackStatus.idle;
    _errorMessage = null;
    _buffering = false;
    _playing = false;
    _mode = PlayerMode.hidden;
    notifyListeners();
    try {
      await _player.stop();
    } catch (_) {}
  }

  @override
  Future<void> next({bool autoSkip = false}) async {
    if (_playlist.isEmpty) return;
    if (!autoSkip) _autoSkips = 0;
    final index = _indexOfCurrent();
    final target = index < 0 ? 0 : (index + 1) % _playlist.length;
    await open(_playlist[target], mode: _restoredMode());
  }

  @override
  Future<void> previous() async {
    if (_playlist.isEmpty) return;
    _autoSkips = 0;
    final index = _indexOfCurrent();
    final target = index < 0 ? 0 : (index - 1 + _playlist.length) % _playlist.length;
    await open(_playlist[target], mode: _restoredMode());
  }

  PlayerMode _restoredMode() =>
      _mode == PlayerMode.mini ? PlayerMode.mini : PlayerMode.theater;

  @override
  Future<void> reload() async {
    final channel = _current;
    if (channel == null) return;
    _retry = 0;
    _autoSkips = 0;
    _generation++;
    await _start(channel, generation: _generation);
  }

  @override
  Future<void> setVolume(double value, {bool remember = true}) async {
    _volume = value.clamp(0.0, 1.0);
    if (_volume > 0 && _muted) _muted = false;
    await _player.setVolume(_muted ? 0 : _volume * 100);
    notifyListeners();
  }

  @override
  Future<void> toggleMute() async {
    _muted = !_muted;
    await _player.setVolume(_muted ? 0 : _volume * 100);
    notifyListeners();
  }

  @override
  Future<void> changeVolume(double delta) async {
    if (_muted && delta > 0) _muted = false;
    await setVolume((_muted ? 0 : _volume) + delta);
  }

  @override
  void setMode(PlayerMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
  }

  @override
  void setPlaylist(List<Channel> channels) {
    _playlist = List<Channel>.unmodifiable(channels);
  }

  int _indexOfCurrent() {
    final channel = _current;
    if (channel == null) return -1;
    return _playlist.indexWhere((c) => c.key == channel.key);
  }

  void _cancelTimers() {
    _retryTimer?.cancel();
    _watchdog?.cancel();
    _autoNextTimer?.cancel();
  }

  @override
  void dispose() {
    _cancelTimers();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _player.dispose();
    _video = null;
    super.dispose();
  }
}
