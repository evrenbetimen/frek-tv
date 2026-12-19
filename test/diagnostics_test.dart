import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/platform/diagnostics.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('frek-tv-diag-');
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('iz satırı hem stdout biçiminde hem dosyada', () {
    final file = File('${dir.path}/boot.log');
    appendDiagnosticLine(diagnosticLine('boot platform=windows'), path: file.path);
    appendDiagnosticLine(diagnosticLine('window ready'), path: file.path);

    expect(file.existsSync(), isTrue);
    final lines = file.readAsLinesSync();
    expect(lines, [
      '[frek-tv] boot platform=windows',
      '[frek-tv] window ready',
    ]);
  });

  test('dosya verilmezse sessizce yutulur', () {
    expect(
      () => appendDiagnosticLine(diagnosticLine('x'), path: ''),
      returnsNormally,
    );
  });

  test('açılamayan günlük yolu uygulamayı düşürmez', () {
    expect(
      () => appendDiagnosticLine(
        diagnosticLine('x'),
        path: '${dir.path}/yok/boot.log',
      ),
      returnsNormally,
    );
  });
}
