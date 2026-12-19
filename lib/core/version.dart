/// Sürüm numarası: `major.minor.patch` karşılaştırması.
library;

/// Basit semantik sürüm. `2.0.10` sayısal olarak `2.0.9`'dan büyüktür.
///
/// Yalnızca kararlı sürümler ayrıştırılır: ön sürüm (`2.1.0-beta.1`) ve
/// tanınmayan etiketler (`nightly`) `null` döner, böylece güncelleme denetimi
/// onları sessizce atlar.
class AppVersion implements Comparable<AppVersion> {
  const AppVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  /// Baştaki `v` ve yapı bilgisi (`+3`) kabul edilir, karşılaştırmaya girmez.
  static final _stable = RegExp(
    r'^[vV]?(\d{1,9})\.(\d{1,9})\.(\d{1,9})(?:\+[0-9A-Za-z.-]+)?$',
  );

  static AppVersion? tryParse(String? raw) {
    final text = raw?.trim();
    if (text == null || text.isEmpty) return null;
    final match = _stable.firstMatch(text);
    if (match == null) return null;
    final major = int.tryParse(match.group(1)!);
    final minor = int.tryParse(match.group(2)!);
    final patch = int.tryParse(match.group(3)!);
    if (major == null || minor == null || patch == null) return null;
    return AppVersion(major, minor, patch);
  }

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion &&
      other.major == major &&
      other.minor == minor &&
      other.patch == patch;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}
