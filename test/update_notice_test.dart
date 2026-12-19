import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/core/settings.dart';
import 'package:frek_tv/core/update_check.dart';
import 'package:frek_tv/core/version.dart';
import 'package:frek_tv/ui/theme.dart';
import 'package:frek_tv/ui/widgets/update_notice.dart';

UpdateOffer _offer({String? assetName}) => UpdateOffer(
  version: AppVersion.tryParse('2.0.2')!,
  downloadUrl: assetName == null
      ? 'https://github.com/evrenbetimen/frek-tv/releases/tag/v2.0.2'
      : 'https://github.com/evrenbetimen/frek-tv/releases/download/v2.0.2/$assetName',
  releaseUrl: 'https://github.com/evrenbetimen/frek-tv/releases/tag/v2.0.2',
  assetName: assetName,
);

Future<void> _pump(
  WidgetTester tester,
  UpdateOffer offer, {
  VoidCallback? onDownload,
  VoidCallback? onSkip,
  VoidCallback? onDismiss,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTvTheme(AppSettings.defaults),
      home: Scaffold(
        backgroundColor: Tv.bg,
        body: Center(
          child: UpdateNotice(
            offer: offer,
            onDownload: onDownload ?? () {},
            onSkip: onSkip ?? () {},
            onDismiss: onDismiss ?? () {},
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('güncelleme iletisi Türkçe metni ve eylemleri gösterir', (
    tester,
  ) async {
    var downloads = 0;
    var skips = 0;
    var dismissals = 0;
    await _pump(
      tester,
      _offer(assetName: 'Frek-TV-2.0.2-arm64.dmg'),
      onDownload: () => downloads++,
      onSkip: () => skips++,
      onDismiss: () => dismissals++,
    );

    expect(find.text('Frek TV 2.0.2 çıktı'), findsOneWidget);
    expect(find.text('Bu platform için hazır paket var.'), findsOneWidget);
    expect(find.text('İndir'), findsOneWidget);
    expect(find.text('Bu sürümü atla'), findsOneWidget);

    await tester.tap(find.text('İndir'));
    await tester.tap(find.text('Bu sürümü atla'));
    await tester.pumpAndSettle();
    expect(downloads, 1);
    expect(skips, 1);

    await tester.tap(find.byTooltip('Kapat'));
    await tester.pumpAndSettle();
    expect(dismissals, 1);
  });

  testWidgets('paket yoksa sürüm sayfası metni gösterilir', (tester) async {
    await _pump(tester, _offer());
    expect(find.text('İndirmeler sürüm sayfasında.'), findsOneWidget);
    expect(find.text('Frek TV 2.0.2 çıktı'), findsOneWidget);
  });
}
