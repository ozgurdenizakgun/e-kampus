/// Türkçe karakterleri sadeleştirip küçük harfe çevirir (arama için).
String fold(String input) {
  const from = 'İIıŞşĞğÜüÖöÇç';
  const to = 'iiissgguuoocc';
  final buf = StringBuffer();
  for (final r in input.runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    buf.write(i >= 0 ? to[i] : ch.toLowerCase());
  }
  return buf.toString();
}

String two(int v) => v.toString().padLeft(2, '0');

/// Gün içi dakikayı "08:30" biçimine çevirir.
String fmtMin(int minutes) => '${two(minutes ~/ 60)}:${two(minutes % 60)}';

/// 3.0 -> "3", 1.5 -> "1.5"
String fmtNum(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
