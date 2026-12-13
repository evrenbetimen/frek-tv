/// Testlerde kullanılan sahte oynatıcı: media_kit/libmpv gerektirmez.
library;

import 'package:flutter/widgets.dart';
import 'package:frek_tv/core/models.dart';
import 'package:frek_tv/state/playback_controller.dart';

class FakePlaybackController extends PlaybackController {
  Channel? _current;
  PlayerMode _mode = PlayerMode.hidden;
  PlaybackStatus _status = PlaybackStatus.idle;
  String? _errorMessage;
  bool _buffering = false;
  bool _playing = false;
  double _volume = 0.8;
  bool _muted = false;
  List<Channel> _playlist = const [];

  @override
  bool autoNext = true;

  @override
  int bufferSeconds = 12;

  int openCount = 0;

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

  @override
  Widget? buildVideoSurface(BuildContext context) => null;

  @override
  Future<void> open(
    Channel channel, {
    PlayerMode mode = PlayerMode.theater,
    bool autoplay = true,
  }) async {
    openCount++;
    _current = channel;
    _mode = mode == PlayerMode.hidden ? PlayerMode.theater : mode;
    _status = PlaybackStatus.playing;
    _playing = true;
    _buffering = false;
    _errorMessage = null;
    onChannelOpened?.call(channel);
    notifyListeners();
  }

  /// Golden testlerinde sahneyi doğrudan kurmak için.
  void seed(
    Channel channel, {
    PlayerMode mode = PlayerMode.theater,
    PlaybackStatus status = PlaybackStatus.playing,
    String? error,
    List<Channel> playlist = const [],
  }) {
    _current = channel;
    _mode = mode;
    _status = status;
    _errorMessage = error;
    _playing = status == PlaybackStatus.playing;
    _playlist = List<Channel>.unmodifiable(playlist);
    notifyListeners();
  }

  @override
  Future<void> togglePlay() async {
    _playing = !_playing;
    _status = _playing ? PlaybackStatus.playing : PlaybackStatus.paused;
    notifyListeners();
  }

  @override
  Future<void> play() async {
    _playing = true;
    _status = PlaybackStatus.playing;
    notifyListeners();
  }

  @override
  Future<void> pause() async {
    _playing = false;
    _status = PlaybackStatus.paused;
    notifyListeners();
  }

  @override
  Future<void> close() async {
    _current = null;
    _mode = PlayerMode.hidden;
    _status = PlaybackStatus.idle;
    _playing = false;
    notifyListeners();
  }

  @override
  Future<void> next({bool autoSkip = false}) async {
    if (_playlist.isEmpty) return;
    final index = _current == null
        ? 0
        : _playlist.indexWhere((c) => c.key == _current!.key);
    await open(_playlist[(index + 1) % _playlist.length], mode: _mode);
  }

  @override
  Future<void> previous() async {
    if (_playlist.isEmpty) return;
    final index = _current == null
        ? 0
        : _playlist.indexWhere((c) => c.key == _current!.key);
    await open(_playlist[(index - 1 + _playlist.length) % _playlist.length], mode: _mode);
  }

  @override
  Future<void> reload() async {
    if (_current != null) await open(_current!, mode: _mode);
  }

  @override
  Future<void> setVolume(double value, {bool remember = true}) async {
    _volume = value.clamp(0.0, 1.0);
    notifyListeners();
  }

  @override
  Future<void> toggleMute() async {
    _muted = !_muted;
    notifyListeners();
  }

  @override
  Future<void> changeVolume(double delta) async {
    await setVolume(_volume + delta);
  }

  @override
  void setMode(PlayerMode mode) {
    _mode = mode;
    notifyListeners();
  }

  @override
  void setPlaylist(List<Channel> channels) {
    _playlist = List<Channel>.unmodifiable(channels);
  }
}
