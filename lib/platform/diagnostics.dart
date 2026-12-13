/// Açılış izleri: paket doğrulama testleri (smoke) bu satırları okur.
library;

import 'dart:io';

/// `[frek-tv] ...` biçiminde tek satır yazar.
typedef Diagnostics = void Function(String message);

String diagnosticLine(String message) => '[frek-tv] $message';

/// Standart çıktıya yazar; konsolu olmayan platformlarda sessizce yutulur.
void stdoutDiagnostics(String message) {
  try {
    stdout.writeln(diagnosticLine(message));
  } catch (_) {
    // Pencere uygulamasında stdout kapalı olabilir.
  }
}
