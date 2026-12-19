/// Güncelleme denetimi: günde en fazla bir kez, atlanan sürümü susturur.
library;

import '../core/app_version.dart';
import '../core/update_check.dart';
import '../core/version.dart';
import '../data/persistence.dart';

class UpdateWatch {
  UpdateWatch({
    required this.repository,
    UpdateChecker? checker,
    Future<String> Function()? currentVersion,
    UpdatePlatform Function()? platform,
    DateTime Function()? clock,
  }) : checker = checker ?? UpdateChecker(),
       _currentVersion = currentVersion ?? readAppVersion,
       _platform = platform ?? currentUpdatePlatform,
       _clock = clock ?? DateTime.now;

  /// İki denetim arasındaki en kısa süre.
  static const interval = Duration(hours: 24);

  final SettingsRepository repository;
  final UpdateChecker checker;

  final Future<String> Function() _currentVersion;
  final UpdatePlatform Function() _platform;
  final DateTime Function() _clock;

  /// Yeni sürüm varsa öneriyi döndürür; aksi hâlde `null`.
  ///
  /// [enabled] kapalıysa hiç ağ isteği yapılmaz. Sınır penceresi içindeki
  /// çağrılar da istek üretmez.
  Future<UpdateOffer?> check({bool enabled = true}) async {
    if (!enabled) return null;
    final state = await repository.loadUpdateState();
    final now = _clock();
    final last = state.checkedAt;
    if (last != null && !last.isAfter(now) && now.difference(last) < interval) {
      return null;
    }

    final offer = await checker.fetchLatest(
      currentVersion: await _currentVersion(),
      platform: _platform(),
    );
    // Denetim denemesi çevrimdışı olsa da sayılır: her açılışta yeniden
    // denenmesin.
    await repository.saveUpdateState(
      UpdateState(checkedAt: now, skippedVersion: state.skippedVersion),
    );
    if (offer == null) return null;
    if (state.skippedVersion == offer.version.toString()) return null;
    return offer;
  }

  /// "Bu sürümü atla": aynı sürüm bir daha önerilmez.
  Future<void> skip(AppVersion version) async {
    final state = await repository.loadUpdateState();
    await repository.saveUpdateState(
      state.copyWith(skippedVersion: version.toString()),
    );
  }
}
