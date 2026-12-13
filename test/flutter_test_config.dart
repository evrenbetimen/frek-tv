/// Golden testleri için gerçek tipografiyi yükler (ağ erişimi yok).
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _loadFamily('Inter', [400, 500, 600, 700, 800]);
  await _loadFamily('SpaceGrotesk', [500, 600, 700]);
  await _loadMaterialIcons();
  await testMain();
}

Future<void> _loadFamily(String family, List<int> weights) async {
  final loader = FontLoader(family);
  var loaded = false;
  for (final weight in weights) {
    final name = family.toLowerCase().replaceAll(' ', '').replaceAll('spacegrotesk', 'spacegrotesk');
    final file = File('assets/fonts/$name-$weight.ttf');
    if (!await file.exists()) continue;
    final bytes = await file.readAsBytes();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    loaded = true;
  }
  if (loaded) await loader.load();
}

Future<void> _loadMaterialIcons() async {
  for (final candidate in _iconFontCandidates()) {
    final file = File(candidate);
    if (!await file.exists()) continue;
    final bytes = await file.readAsBytes();
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
    return;
  }
}

Iterable<String> _iconFontCandidates() sync* {
  final executable = Platform.resolvedExecutable;
  var dir = Directory(executable).parent;
  for (var i = 0; i < 6; i++) {
    yield '${dir.path}/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
    yield '${dir.path}/artifacts/material_fonts/MaterialIcons-Regular.otf';
    dir = dir.parent;
  }
}
