/// Playlist indirme + disk önbelleği. Ağ yoksa son indirilen liste kullanılır.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

const appUserAgent = 'frek-tv/2.0 (+flutter)';

class PlaylistException implements Exception {
  PlaylistException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PlaylistResult {
  const PlaylistResult({
    required this.ok,
    required this.source,
    this.text,
    this.cached = false,
    this.stale = false,
    this.error,
    this.at,
  });

  final bool ok;
  final String source;
  final String? text;
  final bool cached;
  final bool stale;
  final String? error;
  final DateTime? at;
}

class _Meta {
  const _Meta(this.url, this.at);

  final String url;
  final DateTime at;
}

/// `http.Client` enjekte edilebilir; testler sahte yanıtla çalışır.
class PlaylistRepository {
  PlaylistRepository({
    required this.cacheDir,
    http.Client? client,
    this.timeout = const Duration(seconds: 60),
  }) : _client = client ?? http.Client();

  final Directory cacheDir;
  final Duration timeout;
  final http.Client _client;

  File get cacheFile => File(p.join(cacheDir.path, 'playlist.m3u'));
  File get metaFile => File(p.join(cacheDir.path, 'playlist.meta.json'));

  static final _extM3u = RegExp(r'#EXTM3U', caseSensitive: false);

  Future<PlaylistResult> fetch(String url) async {
    try {
      final request = http.Request('GET', Uri.parse(url))
        ..headers['User-Agent'] = appUserAgent;
      final streamed = await _client.send(request).timeout(timeout);
      // `send()` zaman aşımı yalnızca başlıkları kapsar; gövde de sınırlanır.
      final response = await http.Response.fromStream(streamed).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw PlaylistException('Sunucu ${response.statusCode} döndü');
      }
      final body = utf8.decode(response.bodyBytes, allowMalformed: true);
      if (!_extM3u.hasMatch(body)) {
        throw PlaylistException('Geçersiz M3U listesi');
      }
      final at = DateTime.now();
      await _writeCache(url, body, at);
      return PlaylistResult(ok: true, text: body, source: url, at: at);
    } catch (error) {
      // Önbellek yalnızca aynı adresten indirildiyse kullanılır; başka bir
      // listenin içeriği yeni adresin içeriğiymiş gibi gösterilmez.
      final cached = await _readCached(url);
      if (cached != null) {
        return PlaylistResult(
          ok: true,
          text: cached.$1,
          cached: true,
          stale: true,
          error: _describe(error),
          source: url,
          at: cached.$2,
        );
      }
      return PlaylistResult(ok: false, error: _describe(error), source: url);
    }
  }

  /// Yerel dosyadan (ya da kullanıcı seçiminden) liste okur.
  Future<PlaylistResult> fromFile(File file) async {
    try {
      final text = await file.readAsString();
      if (!_extM3u.hasMatch(text)) {
        throw PlaylistException('Geçersiz M3U listesi');
      }
      return PlaylistResult(
        ok: true,
        text: text,
        source: p.basename(file.path),
        at: DateTime.now(),
      );
    } catch (error) {
      return PlaylistResult(
        ok: false,
        error: _describe(error),
        source: p.basename(file.path),
      );
    }
  }

  Future<void> clearCache() async {
    for (final file in [cacheFile, metaFile]) {
      try {
        if (await file.exists()) await file.delete();
      } catch (_) {
        // Önbellek silinemese de uygulama çalışmaya devam eder.
      }
    }
  }

  Future<(String, DateTime)?> _readCached(String url) async {
    try {
      if (!await cacheFile.exists()) return null;
      final meta = await _readMeta();
      if (meta == null || meta.url != url) return null;
      return (await cacheFile.readAsString(), meta.at);
    } catch (_) {
      return null;
    }
  }

  Future<_Meta?> _readMeta() async {
    try {
      if (!await metaFile.exists()) return null;
      final json = jsonDecode(await metaFile.readAsString());
      if (json is! Map) return null;
      final url = json['url'];
      final at = json['at'];
      if (url is! String) return null;
      return _Meta(
        url,
        at is num ? DateTime.fromMillisecondsSinceEpoch(at.toInt()) : DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeCache(String url, String body, DateTime at) async {
    try {
      await cacheDir.create(recursive: true);
      await cacheFile.writeAsString(body);
      await metaFile.writeAsString(
        jsonEncode({
          'url': url,
          'at': at.millisecondsSinceEpoch,
          'bytes': utf8.encode(body).length,
        }),
      );
    } catch (_) {
      // Yazma başarısız olsa da indirilen liste bu oturumda kullanılabilir.
    }
  }

  String _describe(Object error) {
    if (error is PlaylistException) return error.message;
    if (error is TimeoutException) return 'Bağlantı zaman aşımına uğradı';
    if (error is SocketException) return 'Ağ bağlantısı kurulamadı';
    if (error is http.ClientException) return 'Ağ bağlantısı kurulamadı';
    return 'Liste alınamadı';
  }
}
