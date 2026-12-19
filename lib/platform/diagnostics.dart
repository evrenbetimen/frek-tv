/// Açılış izleri: paket doğrulama testleri (smoke) bu satırları okur.
library;

import 'dart:io';

/// `[frek-tv] ...` biçiminde tek satır yazar.
typedef Diagnostics = void Function(String message);

/// Paket doğrulama koşumlarında izleri dosyaya da yazar.
///
/// Windows'ta pencere uygulamasının kendine ait konsolu yoktur; süreç çıktısı
/// yönlendirilse bile Dart'ın stdout'u boş kalabilir. Bu ortam değişkeni
/// verildiğinde her iz satırı dosyaya da eklenir.
const diagnosticsFileEnvVar = 'FREK_TV_LOG_FILE';

String diagnosticLine(String message) => '[frek-tv] $message';

/// Standart çıktıya yazar; konsolu olmayan platformlarda sessizce yutulur.
void stdoutDiagnostics(String message) {
  final line = diagnosticLine(message);
  try {
    stdout.writeln(line);
  } catch (_) {
    // Pencere uygulamasında stdout kapalı olabilir.
  }
  appendDiagnosticLine(line);
}

/// Satırı, verilen dosyaya (yoksa ortam değişkenindeki dosyaya) ekler.
void appendDiagnosticLine(String line, {String? path}) {
  final target = path ?? Platform.environment[diagnosticsFileEnvVar];
  if (target == null || target.trim().isEmpty) return;
  try {
    File(
      target.trim(),
    ).writeAsStringSync('$line\n', mode: FileMode.append, flush: true);
  } catch (_) {
    // Günlük yazılamazsa uygulama yine çalışır.
  }
}
