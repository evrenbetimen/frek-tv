/// Güncelleme denetimi: GitHub sürümler API'si, platforma uygun paket seçimi.
///
/// Hesap, jeton ve telemetri yok: yalnızca herkese açık sürüm ucu okunur,
/// kullanıcıya dair hiçbir veri gönderilmez.
library;

import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'version.dart';

const releasesApiUrl =
    'https://api.github.com/repos/evrenbetimen/frek-tv/releases/latest';
const releasesPageUrl =
    'https://github.com/evrenbetimen/frek-tv/releases/latest';

/// Yayınlanan paketlerin hedef platformu.
enum UpdatePlatform { macosArm64, macosX64, windowsX64, linuxX64, unsupported }

/// Çalışan sürecin hedefi; yayınlanmayan mimariler `unsupported`.
UpdatePlatform currentUpdatePlatform({String? operatingSystem, Abi? abi}) {
  final os = operatingSystem ?? Platform.operatingSystem;
  final arch = abi ?? Abi.current();
  switch (os) {
    case 'macos':
      return arch == Abi.macosArm64
          ? UpdatePlatform.macosArm64
          : UpdatePlatform.macosX64;
    case 'windows':
      return arch == Abi.windowsX64
          ? UpdatePlatform.windowsX64
          : UpdatePlatform.unsupported;
    case 'linux':
      return arch == Abi.linuxX64
          ? UpdatePlatform.linuxX64
          : UpdatePlatform.unsupported;
    default:
      return UpdatePlatform.unsupported;
  }
}

/// Yayın varlığının adı; listede yoksa indirme sayfasına düşülür.
String? updateAssetName(UpdatePlatform platform, String version) =>
    switch (platform) {
      UpdatePlatform.macosArm64 => 'Frek-TV-$version-arm64.dmg',
      UpdatePlatform.macosX64 => 'Frek-TV-$version-x64.dmg',
      UpdatePlatform.windowsX64 => 'Frek-TV-setup-$version.exe',
      UpdatePlatform.linuxX64 => 'Frek-TV-$version-x86_64.AppImage',
      UpdatePlatform.unsupported => null,
    };

/// Kullanıcıya sunulan güncelleme.
class UpdateOffer {
  const UpdateOffer({
    required this.version,
    required this.downloadUrl,
    required this.releaseUrl,
    this.assetName,
  });

  final AppVersion version;

  /// Doğrudan paket adresi; paket bulunamadıysa sürüm sayfası.
  final String downloadUrl;

  /// Sürümün GitHub sayfası (yayın notları).
  final String releaseUrl;

  /// Seçilen paket; `null` ise indirme sürüm sayfasına yönlenir.
  final String? assetName;

  bool get directDownload => assetName != null;
}

/// Herkese açık sürüm ucunu okuyup yeni sürüm varsa [UpdateOffer] üretir.
///
/// Ağ, HTTP ve ayrıştırma hatalarında sessizce `null` döner: çevrimdışı bir
/// makinede güncelleme denetimi görünmez bir işlemdir.
class UpdateChecker {
  UpdateChecker({
    http.Client? client,
    String apiUrl = releasesApiUrl,
    this.timeout = const Duration(seconds: 8),
  }) : _client = client ?? http.Client(),
       _apiUrl = apiUrl;

  final http.Client _client;
  final String _apiUrl;
  final Duration timeout;

  Future<UpdateOffer?> fetchLatest({
    required String currentVersion,
    UpdatePlatform? platform,
  }) async {
    final current = AppVersion.tryParse(currentVersion);
    if (current == null) return null;

    final json = await _getJson();
    if (json == null) return null;
    // Taslak ve ön sürümler kullanıcıya sunulmaz.
    if (json['draft'] == true || json['prerelease'] == true) return null;

    final tag = json['tag_name'];
    final version = AppVersion.tryParse(tag is String ? tag : null);
    if (version == null || !version.isNewerThan(current)) return null;

    final releaseUrl = switch (json['html_url']) {
      final String url when url.startsWith('https://') => url,
      _ => releasesPageUrl,
    };
    final assetName = updateAssetName(
      platform ?? currentUpdatePlatform(),
      version.toString(),
    );
    final assetUrl = _assetUrl(json['assets'], assetName);

    return UpdateOffer(
      version: version,
      downloadUrl: assetUrl ?? releaseUrl,
      releaseUrl: releaseUrl,
      assetName: assetUrl == null ? null : assetName,
    );
  }

  String? _assetUrl(Object? assets, String? name) {
    if (name == null || assets is! List) return null;
    for (final asset in assets) {
      if (asset is! Map) continue;
      if (asset['name'] != name) continue;
      if (asset['browser_download_url'] case final String url) return url;
    }
    return null;
  }

  Future<Map<String, dynamic>?> _getJson() async {
    try {
      final response = await _client
          .get(
            Uri.parse(_apiUrl),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'Frek-TV-update-check',
            },
          )
          .timeout(timeout);
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}
