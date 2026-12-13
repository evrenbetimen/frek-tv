/// libmpv tespiti: oynatıcı kurulmadan önce kütüphanenin yüklenip
/// yüklenemeyeceğine bakılır.
///
/// media_kit kütüphaneyi kendi de arıyor ama bulamayınca yakalanması gereken bir
/// istisna fırlatıyor. Burada önce biz bakıyoruz ki uygulama çökmesin, oynatıcıyı
/// hiç kurmayalım ve kullanıcıya Türkçe bir açıklama gösterebilelim.
library;

import 'dart:ffi';
import 'dart:io';

/// Kütüphaneye açık yol vermek için ortam değişkeni.
const libmpvEnvVar = 'FREK_TV_LIBMPV';

const _osReleasePath = '/etc/os-release';

/// Platforma göre libmpv'nin bilinen adları (media_kit ile aynı sıra).
List<String> libmpvCandidates([String? operatingSystem]) {
  switch (operatingSystem ?? Platform.operatingSystem) {
    case 'linux':
      return const ['libmpv.so.2', 'libmpv.so.1', 'libmpv.so'];
    case 'windows':
      return const ['libmpv-2.dll', 'mpv-2.dll', 'mpv-1.dll'];
    case 'macos':
      return const ['Mpv.framework/Mpv'];
    default:
      return const [];
  }
}

/// Tespit sonucu. [path] `null` ise libmpv yüklenemedi.
class LibmpvProbeResult {
  const LibmpvProbeResult.ready(this.path, {this.attempted = const []})
    : hint = null,
      failedOverride = false;

  const LibmpvProbeResult.missing(
    this.attempted, {
    this.hint,
    this.failedOverride = false,
  }) : path = null;

  /// Yüklenen kütüphanenin adı ya da yolu.
  final String? path;

  /// Denenen adlar (log ve hata metni için).
  final List<String> attempted;

  /// Eksikse kullanıcıya gösterilecek ek açıklama.
  final String? hint;

  /// `FREK_TV_LIBMPV` verilmiş ama açılamamış mı?
  final bool failedOverride;

  bool get available => path != null;

  String get attemptedLabel => attempted.join(', ');
}

/// Kütüphaneleri sırayla açmayı dener; ilk başarılı adı döndürür.
LibmpvProbeResult probeLibmpv({
  String? override,
  String? operatingSystem,
  String? environmentOverride,
  void Function(String name)? open,
}) {
  final loader = open ?? (String name) => DynamicLibrary.open(name);
  final custom = (override ?? environmentOverride)?.trim();
  if (custom != null && custom.isNotEmpty) {
    try {
      loader(custom);
      return LibmpvProbeResult.ready(custom, attempted: [custom]);
    } catch (_) {
      return LibmpvProbeResult.missing(
        [custom],
        failedOverride: true,
        hint: '$libmpvEnvVar=$custom yüklenemedi. Değişkeni gerçek kütüphane yoluna ayarlayın.',
      );
    }
  }

  final candidates = libmpvCandidates(operatingSystem);
  for (final candidate in candidates) {
    try {
      loader(candidate);
      return LibmpvProbeResult.ready(candidate, attempted: candidates);
    } catch (_) {
      // Sıradaki adı dene; hepsi düşerse sonuç aşağıda.
    }
  }
  return LibmpvProbeResult.missing(candidates);
}

/// Kurulum ipucu: dağıtıma uygun paket adı ve komutu.
class LibmpvInstallHint {
  const LibmpvInstallHint({
    required this.distro,
    required this.command,
    this.alternative,
  });

  final String distro;

  /// Kopyalanabilir kurulum komutu; bilinmeyen dağıtımda boş.
  final String command;

  /// Aynı ipucundaki ek seçenek (ör. eski Ubuntu sürümleri).
  final String? alternative;
}

/// `/etc/os-release` içeriğinden dağıtıma uygun ipucu üretir.
LibmpvInstallHint installHintFor(String? osRelease) {
  final id = osReleaseField(osRelease, 'ID').toLowerCase();
  final like = osReleaseField(osRelease, 'ID_LIKE').toLowerCase().split(RegExp(r'\s+'));
  final ids = {id, ...like}..removeWhere((value) => value.isEmpty);

  if (ids.contains('ubuntu') || id == 'linuxmint' || id == 'pop' || id == 'elementary') {
    return const LibmpvInstallHint(
      distro: 'Ubuntu / Debian',
      command: 'sudo apt install libmpv2',
      alternative: 'Ubuntu 22.04 ve öncesi: sudo apt install libmpv1',
    );
  }
  if (ids.contains('debian') || ids.contains('raspbian')) {
    return const LibmpvInstallHint(
      distro: 'Debian',
      command: 'sudo apt install libmpv2',
    );
  }
  if (ids.contains('fedora') || ids.contains('rhel') || ids.contains('centos')) {
    return const LibmpvInstallHint(
      distro: 'Fedora / RHEL',
      command: 'sudo dnf install mpv-libs',
    );
  }
  if (ids.contains('arch') || ids.contains('manjaro')) {
    return const LibmpvInstallHint(distro: 'Arch Linux', command: 'sudo pacman -S mpv');
  }
  if (ids.contains('opensuse') || ids.contains('suse') || ids.contains('sles')) {
    return const LibmpvInstallHint(
      distro: 'openSUSE',
      command: 'sudo zypper install libmpv2',
    );
  }
  return const LibmpvInstallHint(
    distro: 'Linux',
    command: '',
    alternative: 'Dağıtımınızın paket yöneticisiyle libmpv paketini kurun (mpv kütüphanesi).',
  );
}

/// `KEY=value` satırlarından tek bir alanı okur (tırnaklar temizlenir).
String osReleaseField(String? osRelease, String key) {
  if (osRelease == null) return '';
  for (final rawLine in osRelease.split('\n')) {
    final line = rawLine.trim();
    if (!line.startsWith('$key=')) continue;
    return line
        .substring(key.length + 1)
        .trim()
        .replaceAll('"', '')
        .replaceAll("'", '');
  }
  return '';
}

/// Sistemin `/etc/os-release` içeriği; okunamazsa `null`.
String? readOsRelease({String path = _osReleasePath}) {
  try {
    final file = File(path);
    if (!file.existsSync()) return null;
    return file.readAsStringSync();
  } catch (_) {
    return null;
  }
}
