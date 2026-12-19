/// libmpv tespiti ve dağıtıma uygun kurulum ipucu.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:frek_tv/platform/libmpv_probe.dart';

void main() {
  group('libmpvCandidates', () {
    test('Linux sırası media_kit ile aynı', () {
      expect(libmpvCandidates('linux'), ['libmpv.so.2', 'libmpv.so.1', 'libmpv.so']);
    });

    test('Windows ve macOS adları', () {
      expect(libmpvCandidates('windows').first, 'libmpv-2.dll');
      expect(libmpvCandidates('macos'), ['Mpv.framework/Mpv']);
      expect(libmpvCandidates('fuchsia'), isEmpty);
    });
  });

  group('probeLibmpv', () {
    test('ilk yüklenen adı döndürür', () {
      final result = probeLibmpv(
        operatingSystem: 'linux',
        open: (name) {
          if (name != 'libmpv.so.2') throw ArgumentError('yok');
        },
      );
      expect(result.available, isTrue);
      expect(result.path, 'libmpv.so.2');
    });

    test('hiçbiri yüklenemezse eksik sonucu ve denenen adlar', () {
      final result = probeLibmpv(
        operatingSystem: 'linux',
        open: (name) => throw ArgumentError('yok'),
      );
      expect(result.available, isFalse);
      expect(result.attempted, ['libmpv.so.2', 'libmpv.so.1', 'libmpv.so']);
      expect(result.attemptedLabel, contains('libmpv.so.2'));
      expect(result.failedOverride, isFalse);
    });

    test('FREK_TV_LIBMPV verildiğinde yalnız o yol denenir', () {
      final tries = <String>[];
      final result = probeLibmpv(
        operatingSystem: 'linux',
        environmentOverride: '/opt/mpv/libmpv.so.2',
        open: tries.add,
      );
      expect(result.path, '/opt/mpv/libmpv.so.2');
      expect(tries, ['/opt/mpv/libmpv.so.2']);
    });

    test('bozuk FREK_TV_LIBMPV yolu sessizce yutulmaz', () {
      final result = probeLibmpv(
        operatingSystem: 'linux',
        environmentOverride: '/opt/yok/libmpv.so.2',
        open: (name) => throw ArgumentError('yok'),
      );
      expect(result.available, isFalse);
      expect(result.failedOverride, isTrue);
      expect(result.hint, contains(libmpvEnvVar));
    });
  });

  group('installHintFor', () {
    const ubuntu = 'NAME="Ubuntu"\nID=ubuntu\nID_LIKE=debian\nVERSION_ID="24.04"\n';
    test('Ubuntu için apt komutu', () {
      final hint = installHintFor(ubuntu);
      expect(hint.command, 'sudo apt install libmpv2');
      expect(hint.distro, contains('Ubuntu'));
      expect(hint.alternative, contains('libmpv1'));
    });

    test('Debian ID_LIKE ile tanınır', () {
      expect(
        installHintFor('ID=linuxmint\nID_LIKE="ubuntu debian"\n').command,
        'sudo apt install libmpv2',
      );
    });

    test('Fedora dnf kullanır', () {
      expect(
        installHintFor('ID=fedora\nVERSION_ID=40\n').command,
        'sudo dnf install mpv-libs',
      );
    });

    test('Arch pacman kullanır', () {
      expect(installHintFor('ID=manjaro\nID_LIKE=arch\n').command, 'sudo pacman -S mpv');
    });

    test('bilinmeyen dağıtımda komut yerine açıklama', () {
      final hint = installHintFor('ID=gentoo\n');
      expect(hint.command, isEmpty);
      expect(hint.alternative, contains('libmpv'));
      expect(
        installHintFor(null, operatingSystem: 'linux').alternative,
        contains('libmpv'),
      );
    });

    test('Windows ve macOS komut değil onarım açıklaması verir', () {
      for (final (os, distro) in [('windows', 'Windows'), ('macos', 'macOS')]) {
        final hint = installHintFor(null, operatingSystem: os);
        expect(hint.distro, distro, reason: os);
        expect(hint.command, isEmpty, reason: os);
        expect(hint.message, bundledLibmpvMessage, reason: os);
        expect(hint.message, contains('yeniden kurun'), reason: os);
        expect(hint.alternative, isNull, reason: os);
      }
    });

    test('açık platform os-release içeriğinden önce gelir', () {
      expect(
        installHintFor('ID=fedora\n', operatingSystem: 'windows').command,
        isEmpty,
      );
      expect(
        installHintFor('ID=fedora\n', operatingSystem: 'linux').command,
        'sudo dnf install mpv-libs',
      );
    });

    test('FREK_TV_LIBMPV örneği platforma uygun', () {
      final windows = libmpvOverrideExample(operatingSystem: 'windows');
      expect(windows, contains('set '));
      expect(windows, contains('libmpv-2.dll'));
      expect(
        libmpvOverrideExample(operatingSystem: 'macos'),
        contains('Mpv.framework'),
      );
      expect(
        libmpvOverrideExample(operatingSystem: 'linux'),
        contains('libmpv.so.2'),
      );
    });
  });
}
