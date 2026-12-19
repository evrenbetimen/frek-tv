/// Uygulama durumu: liste, filtreler, favoriler, ayarlar ve oynatıcı bağlantısı.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/catalog.dart';
import '../core/channels.dart';
import '../core/library_query.dart';
import '../core/models.dart';
import '../core/playlist_repository.dart';
import '../core/text.dart';
import '../core/settings.dart';
import '../core/update_check.dart';
import '../data/persistence.dart';
import '../platform/diagnostics.dart';
import '../platform/libmpv_probe.dart';
import '../platform/window_service.dart';
import 'playback_controller.dart';
import 'update_watch.dart';

enum AppView { home, library, settings }

enum ToastKind { info, ok, warn, error }

class ToastItem {
  const ToastItem({required this.id, required this.kind, required this.message});

  final int id;
  final ToastKind kind;
  final String message;
}

class LibraryMeta {
  const LibraryMeta({
    this.at,
    this.cached = false,
    this.stale = false,
    this.source = '',
  });

  final DateTime? at;
  final bool cached;
  final bool stale;
  final String source;
}

class AppState extends ChangeNotifier {
  AppState({
    required this.repository,
    required this.settingsRepository,
    required this.player,
    WindowService? windows,
    this.libmpv,
    this.log,
    this.playlistUrlOverride,
    this.updates,
    this.openUrl,
  }) : windows = windows ?? NoopWindowService() {
    player.onChannelOpened = _onChannelOpened;
    player.onNotice = (message) => toast(ToastKind.warn, message);
  }

  final PlaylistRepository repository;
  final SettingsRepository settingsRepository;
  final PlaybackController player;
  final WindowService windows;

  /// libmpv tespiti; `null` ise tespit yapılmadı (testler).
  final LibmpvProbeResult? libmpv;

  /// Açılış izleri (smoke testleri okur).
  final Diagnostics? log;

  /// Yalnızca paket doğrulama koşumları için liste adresi (ayarları ezmez).
  final String? playlistUrlOverride;

  /// Güncelleme denetimi; `null` ise denetim yapılmaz (testler).
  final UpdateWatch? updates;

  /// Bağlantı açma; testlerde eklenti gerektirmemesi için değiştirilebilir.
  final Future<bool> Function(Uri url)? openUrl;

  final FocusNode searchFocus = FocusNode(debugLabel: 'frek-tv-search');

  int _editingFields = 0;

  AppSettings settings = AppSettings.defaults;

  List<Channel> _channels = const [];
  Map<String, Channel> _byKey = const {};
  List<String> _favoriteKeys = const [];
  List<String> _recentKeys = const [];
  Map<String, int> _categoryCounts = const {};
  Map<String, int> _countryCounts = const {};
  List<String> _categoryOrder = const [];
  List<Channel>? _filteredCache;

  LibraryQuery _query = const LibraryQuery();
  LibraryMeta meta = const LibraryMeta();
  AppView _view = AppView.home;
  int _visibleCount = 60;
  bool _loading = false;
  String? _loadError;
  double _bootProgress = 0;
  String _bootMessage = 'Yayın motoru hazırlanıyor…';
  bool _bootDone = false;
  String _status = 'Bağlanıyor…';
  String _searchDraft = '';
  AppView _viewBeforeSearch = AppView.home;
  bool _compactWindow = false;
  bool _fullscreen = false;
  bool _disposed = false;
  int _toastSeed = 0;
  Timer? _volumeSaveTimer;
  final List<ToastItem> _toasts = [];
  UpdateOffer? _updateOffer;

  // --------------------------------------------------------------- getters

  List<Channel> get channels => _channels;

  LibraryQuery get query => _query;

  LibraryMeta get libraryMeta => meta;

  AppView get view => _view;

  int get visibleCount => _visibleCount;

  bool get loading => _loading;

  String? get loadError => _loadError;

  double get bootProgress => _bootProgress;

  String get bootMessage => _bootMessage;

  bool get bootDone => _bootDone;

  String get status => _status;

  String get searchDraft => _searchDraft;

  bool get compactWindow => _compactWindow;

  /// Bir metin alanı odaktayken tek tuşlu oynatıcı kısayolları devre dışı kalır.
  bool get isEditing => _editingFields > 0;

  void beginEditing() {
    _editingFields++;
    _notify();
  }

  void endEditing() {
    if (_editingFields == 0) return;
    _editingFields--;
    _notify();
  }

  bool get fullscreen => _fullscreen;

  List<ToastItem> get toasts => List.unmodifiable(_toasts);

  Map<String, int> get categoryCounts => _categoryCounts;

  Map<String, int> get countryCounts => _countryCounts;

  List<String> get categoryOrder => _categoryOrder;

  bool get hasChannels => _channels.isNotEmpty;

  int get totalCountries => _countryCounts.keys.where(isKnownCountry).length;

  LibraryMode get mode => _query.mode;

  /// Filtrelenmiş, sıralanmış kütüphane listesi (önbellekli).
  List<Channel> get filtered =>
      _filteredCache ??= selectChannels(
        channels: _channels,
        favorites: favoriteChannels,
        recent: recentChannels,
        query: _query,
      );

  List<Channel> get visibleChannels {
    final list = filtered;
    final end = min(_visibleCount, list.length);
    return list.sublist(0, end);
  }

  List<Channel> get favoriteChannels {
    final out = <Channel>[];
    for (final key in _favoriteKeys) {
      final channel = _byKey[key];
      if (channel != null) out.add(channel);
    }
    return out;
  }

  List<Channel> get recentChannels {
    final out = <Channel>[];
    for (final key in _recentKeys) {
      final channel = _byKey[key];
      if (channel != null) out.add(channel);
    }
    return out;
  }

  Channel? get resumeChannel =>
      recentChannels.isEmpty ? null : recentChannels.first;

  List<Channel> get turkishChannels =>
      _channels.where((c) => c.country == 'tr').take(14).toList();

  List<Channel> channelsInCategory(String key, {int limit = 14}) => _channels
      .where((c) => categoryKey(c.group) == key)
      .take(limit)
      .toList();

  /// Ana sayfadaki "Rastgele keşfet" satırı: her oturumda aynı, dengeli seçki.
  List<Channel> get discoveryPicks {
    if (_channels.length <= 14) return _channels;
    final step = max(1, _channels.length ~/ 14);
    return [for (var i = 0; i < 14; i++) _channels[(i * step) % _channels.length]];
  }

  /// Oyuncu yan panelindeki "aynı kategoriden" listesi.
  List<Channel> sidePanelChannels(Channel channel) {
    final key = categoryKey(channel.group);
    final source = player.playlist.isEmpty ? _channels : player.playlist;
    final list = source.where((c) => categoryKey(c.group) == key).toList();
    return list.isEmpty ? source : list;
  }

  String get libraryTitle {
    if (_query.search.trim().isNotEmpty) return 'Arama sonuçları';
    switch (_query.mode) {
      case LibraryMode.favorites:
        return 'Favoriler';
      case LibraryMode.recent:
        return 'Son İzlenenler';
      case LibraryMode.all:
        break;
    }
    if (_query.category.isNotEmpty) {
      return '${categoryInfo(_query.category).label} kanalları';
    }
    return 'Tüm Kanallar';
  }

  String get libraryMetaLine {
    final parts = <String>['${formatCount(filtered.length)} kanal'];
    if (_query.country.isNotEmpty) {
      final name = countryName(_query.country);
      if (name.isNotEmpty) parts.add('${flag(_query.country)} $name');
    }
    if (_query.quality != QualityBand.any) parts.add(_query.quality.label);
    if (_query.search.trim().isNotEmpty) {
      parts.add('“${_query.search.trim()}” için arama');
    }
    final at = meta.at;
    if (at != null) parts.add('Güncelleme: ${formatStamp(at)}');
    return parts.join(' · ');
  }

  /// libmpv bulunamadı: oynatma kapalı, kütüphane kullanılabilir.
  bool get libmpvMissing => libmpv != null && !libmpv!.available;

  bool get playerAvailable => player.available;

  /// Sunulmayı bekleyen güncelleme; `null` ise ileti gösterilmez.
  UpdateOffer? get updateOffer => _updateOffer;

  bool get updateChecksEnabled => settings.updateChecks;

  /// Açılış izi yaz (yalnızca smoke koşumlarında dinleyici vardır).
  void trace(String message) => log?.call(message);

  // ---------------------------------------------------------------- yaşam

  Future<void> bootstrap() async {
    settings = await settingsRepository.loadSettings();
    final override = playlistUrlOverride?.trim();
    if (override != null && override.isNotEmpty) {
      settings = settings.copyWith(url: override);
    }
    _favoriteKeys = await settingsRepository.loadFavorites();
    _recentKeys = await settingsRepository.loadRecent();
    player.autoNext = settings.autoNext;
    player.bufferSeconds = settings.bufferSeconds;
    await player.setVolume(settings.volume, remember: false);
    if (settings.muted && !player.muted) await player.toggleMute();
    _notify();
    await loadPlaylist();
  }

  Future<void> loadPlaylist({bool silent = false}) async {
    if (_loading) return;
    _loading = true;
    _loadError = null;
    if (!silent) {
      _bootProgress = 0.08;
      _bootMessage = 'Yayın listesi indiriliyor…';
    }
    _status = 'Liste getiriliyor…';
    _notify();

    final result = await repository.fetch(settings.url);
    if (!result.ok) {
      _loading = false;
      _loadError = result.error ?? 'Liste alınamadı';
      _status = 'Liste alınamadı';
      _bootDone = true;
      _notify();
      trace('library channels=0 error="${_loadError ?? ''}"');
      toast(ToastKind.error, 'Liste yüklenemedi: $_loadError');
      return;
    }

    if (!silent) {
      _bootProgress = 0.48;
      _bootMessage = 'Kanallar ayrıştırılıyor…';
      _notify();
    }
    final parsed = parseChannels(result.text);

    if (!silent) {
      _bootProgress = 0.74;
      _bootMessage = 'Kategoriler hazırlanıyor…';
      _notify();
    }
    _applyChannels(parsed);

    meta = LibraryMeta(
      at: result.at,
      cached: result.cached,
      stale: result.stale,
      source: result.source,
    );
    _status = result.stale ? 'Önbellek kullanılıyor' : 'Güncel';
    _bootProgress = 1;
    _bootDone = true;
    _loading = false;
    _notify();
    trace(
      'library channels=${_channels.length} source=${result.source}'
      '${result.cached ? ' cached=true' : ''}',
    );

    if (silent) {
      toast(ToastKind.ok, '${formatCount(_channels.length)} kanal yüklendi');
    } else {
      await _maybeResume();
    }
  }

  void _applyChannels(List<Channel> channels) {
    _channels = channels;
    _byKey = {for (final channel in channels) channel.key: channel};
    _categoryCounts = tallyCategories(channels);
    _countryCounts = tallyCountries(channels);
    _categoryOrder = _categoryCounts.keys.toList()
      ..sort((a, b) {
        final diff = _categoryCounts[b]! - _categoryCounts[a]!;
        return diff != 0 ? diff : compareTr(categoryInfo(a).label, categoryInfo(b).label);
      });
    _favoriteKeys = _favoriteKeys.where(_byKey.containsKey).toList();
    _recentKeys = _recentKeys.where(_byKey.containsKey).take(30).toList();
    _invalidate();
    _syncPlayerPlaylist();
  }

  Future<void> _maybeResume() async {
    if (!settings.resume) return;
    if (!player.available) return;
    final channel = resumeChannel;
    if (channel == null) return;
    await player.open(channel, mode: PlayerMode.mini);
    toast(ToastKind.info, 'Kaldığın yerden: ${channel.name}');
  }

  Future<void> refreshPlaylist() async {
    toast(ToastKind.info, 'Liste yenileniyor…');
    await loadPlaylist(silent: true);
  }

  Future<void> setSourceUrl(String url) async {
    final trimmed = url.trim();
    if (!RegExp(r'^https?://', caseSensitive: false).hasMatch(trimmed)) {
      toast(ToastKind.error, 'Geçerli bir http(s) adresi girin');
      return;
    }
    settings = settings.copyWith(url: trimmed, sourceName: '');
    await _persistSettings();
    toast(ToastKind.ok, 'Liste adresi kaydedildi');
    _bootDone = false;
    _bootProgress = 0.05;
    await loadPlaylist();
  }

  Future<void> importPlaylistFile(File file) async {
    final result = await repository.fromFile(file);
    if (!result.ok) {
      toast(ToastKind.error, result.error ?? 'Dosya okunamadı');
      return;
    }
    final parsed = parseChannels(result.text);
    if (parsed.isEmpty) {
      toast(ToastKind.error, 'Dosyada kanal bulunamadı');
      return;
    }
    _applyChannels(parsed);
    meta = LibraryMeta(at: DateTime.now(), source: result.source);
    settings = settings.copyWith(sourceName: result.source);
    await _persistSettings();
    _status = 'Yerel liste';
    _invalidate();
    _notify();
    toast(
      ToastKind.ok,
      '${result.source} yüklendi · ${formatCount(parsed.length)} kanal',
    );
    openLibrary(mode: LibraryMode.all);
  }

  Future<void> clearPlaylistCache() async {
    await repository.clearCache();
    toast(ToastKind.ok, 'Önbellek temizlendi');
  }

  // -------------------------------------------------------------- gezinme

  void setView(AppView next) {
    if (_view == next) return;
    _view = next;
    _visibleCount = max(60, _visibleCount);
    _notify();
  }

  void openLibrary({
    LibraryMode mode = LibraryMode.all,
    String? category,
    String? country,
  }) {
    _searchDraft = '';
    _query = _query.copyWith(
      mode: mode,
      category: category ?? _query.category,
      country: country ?? _query.country,
      search: '',
    );
    if (category != null || country != null) {
      _query = _query.copyWith(category: category, country: country);
    }
    _view = AppView.library;
    _visibleCount = 60;
    _invalidate();
    _syncPlayerPlaylist();
    _notify();
  }

  void selectCategory(String key) => openLibrary(category: key);

  /// Ana sayfadan gelen "o ülkenin kanalları" gezinmesi.
  void selectCountry(String code) => openLibrary(country: code);

  /// Kütüphanedeki ülke filtresi: mod, arama ve diğer filtreler korunur.
  void setCountry(String code) {
    _query = _query.copyWith(country: code, mode: _query.mode);
    _visibleCount = 60;
    _invalidate();
    _syncPlayerPlaylist();
    _notify();
  }

  void setQuality(QualityBand band) {
    _query = _query.copyWith(quality: band);
    _visibleCount = 60;
    _invalidate();
    _notify();
  }

  void setSort(SortOrder sort) {
    _query = _query.copyWith(sort: sort);
    _visibleCount = 60;
    _invalidate();
    _notify();
  }

  void resetFilters() {
    _query = _query.copyWith(
      search: '',
      category: '',
      country: '',
      quality: QualityBand.any,
      mode: LibraryMode.all,
    );
    _searchDraft = '';
    _visibleCount = 60;
    _invalidate();
    _notify();
  }

  void setSearch(String raw) {
    _searchDraft = raw;
    final normalized = raw.trim();
    if (normalized.isEmpty) {
      _query = _query.copyWith(search: '');
      _invalidate();
      _notify();
      return;
    }
    if (_query.search.trim().isEmpty) _viewBeforeSearch = _view;
    _query = _query.copyWith(search: normalized, mode: LibraryMode.all, category: '');
    _view = AppView.library;
    _visibleCount = 60;
    _invalidate();
    _syncPlayerPlaylist();
    _notify();
  }

  void clearSearch() {
    if (_searchDraft.isEmpty && _query.search.isEmpty) return;
    _searchDraft = '';
    _query = _query.copyWith(search: '');
    if (_query.mode != LibraryMode.all || _query.category.isEmpty) {
      _view = _viewBeforeSearch;
    }
    _invalidate();
    _notify();
  }

  void focusSearch() => searchFocus.requestFocus();

  void showMore() {
    final total = filtered.length;
    if (_visibleCount >= total) return;
    _visibleCount = min(total, _visibleCount + 60);
    _notify();
  }

  // ------------------------------------------------------------ favoriler

  bool isFavorite(Channel channel) => _favoriteKeys.contains(channel.key);

  void toggleFavorite(Channel channel) {
    final keys = [..._favoriteKeys];
    if (keys.remove(channel.key)) {
      _favoriteKeys = keys;
      toast(ToastKind.info, 'Favorilerden çıkarıldı');
    } else {
      keys.insert(0, channel.key);
      _favoriteKeys = keys.take(500).toList();
      toast(ToastKind.ok, 'Favorilere eklendi');
    }
    _invalidate();
    unawaited(settingsRepository.saveFavorites(_favoriteKeys));
    _notify();
  }

  void _onChannelOpened(Channel channel) {
    trace('player open="${channel.name}"');
    final keys = [..._recentKeys]..remove(channel.key);
    keys.insert(0, channel.key);
    _recentKeys = keys.take(30).toList();
    unawaited(settingsRepository.saveRecent(_recentKeys));
    _invalidate();
    _syncPlayerPlaylist();
    _notify();
  }

  // ------------------------------------------------------------- oynatma

  Future<void> playChannel(
    Channel channel, {
    PlayerMode mode = PlayerMode.theater,
  }) async {
    if (!player.available) {
      _notifyPlayerUnavailable();
      return;
    }
    await player.open(channel, mode: mode);
  }

  void _notifyPlayerUnavailable() {
    toast(
      ToastKind.warn,
      'Bu sistemde libmpv yok — yayınlar oynatılamıyor. Kurulum için açılıştaki uyarıya bakın.',
    );
  }

  Future<void> playIndex(int index) async {
    if (index < 0 || index >= _channels.length) return;
    await playChannel(_channels[index]);
  }

  Future<void> randomChannel() async {
    if (!player.available) {
      _notifyPlayerUnavailable();
      return;
    }
    final pool = _playbackPool();
    if (pool.isEmpty) return;
    final channel = pool[Random().nextInt(pool.length)];
    await playChannel(channel);
    toast(ToastKind.ok, 'Rastgele: ${channel.name}');
  }

  Future<void> playFirst() async {
    final pool = _playbackPool();
    if (pool.isEmpty) return;
    await playChannel(pool.first);
  }

  Future<void> resumeLast() async {
    final channel = resumeChannel;
    if (channel == null) return;
    await playChannel(channel);
  }

  Future<void> closePlayer() async {
    if (_compactWindow) await toggleCompactWindow();
    await player.close();
    _notify();
  }

  List<Channel> _playbackPool() {
    if (_view == AppView.library && filtered.isNotEmpty) return filtered;
    return _channels;
  }

  void _syncPlayerPlaylist() {
    player.setPlaylist(_playbackPool());
  }

  // ------------------------------------------------------------ pencereler

  Future<void> toggleFullscreen() async {
    await windows.toggleFullscreen();
    _fullscreen = await windows.isFullscreen();
    _notify();
  }

  Future<void> toggleCompactWindow() async {
    if (!windows.supportsMiniWindow) {
      toast(ToastKind.warn, 'Mini pencere bu platformda kullanılamıyor');
      return;
    }
    if (_compactWindow) {
      await windows.exitCompact();
      _compactWindow = false;
    } else {
      await windows.enterCompact();
      _compactWindow = true;
    }
    _notify();
  }

  Future<void> startWindowDrag() async {
    if (_compactWindow) await windows.startDragging();
  }

  // ------------------------------------------------------------ güncelleme

  /// İlk kareden sonra bir kez çağrılır; hiçbir hata açılışı etkilemez.
  Future<void> checkForUpdate() async {
    final watch = updates;
    if (watch == null || _updateOffer != null) return;
    try {
      final offer = await watch.check(enabled: settings.updateChecks);
      if (offer == null || _disposed) return;
      _updateOffer = offer;
      trace('update offer=${offer.version} asset=${offer.assetName ?? 'page'}');
      _notify();
    } catch (_) {
      // Çevrimdışı ya da beklenmeyen yanıt: sessizce vazgeç.
    }
  }

  void dismissUpdateOffer() {
    if (_updateOffer == null) return;
    _updateOffer = null;
    _notify();
  }

  /// "Bu sürümü atla": sürüm kalıcı olarak susturulur.
  Future<void> skipUpdateOffer() async {
    final offer = _updateOffer;
    if (offer == null) return;
    _updateOffer = null;
    _notify();
    try {
      await updates?.skip(offer.version);
    } catch (_) {
      // Yazılamazsa ileti yine kapandı; sonraki açılışta yeniden sorulur.
    }
  }

  /// Platforma uygun paketi (yoksa sürüm sayfasını) tarayıcıda açar.
  Future<void> openUpdateDownload() async {
    final offer = _updateOffer;
    if (offer == null) return;
    final uri = Uri.tryParse(offer.downloadUrl);
    if (uri == null) return;
    var opened = false;
    try {
      opened = await (openUrl ?? _launchExternal)(uri);
    } catch (_) {
      opened = false;
    }
    if (!opened) toast(ToastKind.warn, 'İndirme bağlantısı açılamadı');
  }

  static Future<bool> _launchExternal(Uri url) =>
      launchUrl(url, mode: LaunchMode.externalApplication);

  // --------------------------------------------------------------- ayarlar

  Future<void> updateSettings(AppSettings next) async {
    final wasEnabled = settings.updateChecks;
    settings = next;
    player.autoNext = next.autoNext;
    player.bufferSeconds = next.bufferSeconds;
    _notify();
    await _persistSettings();
    // Kullanıcı denetimi yeniden açtıysa hemen bir kez bakılır.
    if (!wasEnabled && next.updateChecks) unawaited(checkForUpdate());
  }

  void setVolume(double value) {
    final clamped = value.clamp(0.0, 1.0);
    unawaited(player.setVolume(clamped));
    if (settings.rememberVolume) {
      settings = settings.copyWith(volume: clamped, muted: player.muted);
      _scheduleVolumeSave();
    }
    _notify();
  }

  Future<void> toggleMute() async {
    await player.toggleMute();
    if (settings.rememberVolume) {
      settings = settings.copyWith(muted: player.muted, volume: player.volume);
      _scheduleVolumeSave();
    }
    _notify();
  }

  Future<void> changeVolume(double delta) async {
    await player.changeVolume(delta);
    if (settings.rememberVolume) {
      settings = settings.copyWith(volume: player.volume, muted: player.muted);
      _scheduleVolumeSave();
    }
    _notify();
  }

  void _scheduleVolumeSave() {
    _volumeSaveTimer?.cancel();
    _volumeSaveTimer = Timer(const Duration(milliseconds: 600), () {
      unawaited(_persistSettings());
    });
  }

  Future<void> _persistSettings() => settingsRepository.saveSettings(settings);

  // ---------------------------------------------------------------- bildirim

  void toast(ToastKind kind, String message) {
    final item = ToastItem(id: _toastSeed++, kind: kind, message: message);
    _toasts.add(item);
    while (_toasts.length > 4) {
      _toasts.removeAt(0);
    }
    _notify();
    Timer(const Duration(seconds: 4), () {
      _toasts.removeWhere((t) => t.id == item.id);
      _notify();
    });
  }

  void dismissToast(int id) {
    _toasts.removeWhere((t) => t.id == id);
    _notify();
  }

  void _invalidate() => _filteredCache = null;

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _volumeSaveTimer?.cancel();
    searchFocus.dispose();
    player.dispose();
    super.dispose();
  }
}
