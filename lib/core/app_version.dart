/// Derleme sürümü: `PackageInfo`, okunamazsa derleme zamanı sabitine düşer.
library;

import 'package:package_info_plus/package_info_plus.dart';

/// `pubspec.yaml` sürümüyle aynı tutulur; yalnızca `PackageInfo` okunamadığında
/// (headless koşumlar, eklentisiz testler) kullanılır.
const fallbackAppVersion = '2.0.1';

Future<String> readAppVersion() async {
  try {
    final info = await PackageInfo.fromPlatform();
    final version = info.version.trim();
    if (version.isNotEmpty) return version;
  } catch (_) {
    // Sürüm bilgisi alınamazsa sabit sürüm gösterilir.
  }
  return fallbackAppVersion;
}
