import 'dart:io';

void main() {
  final baseDir = Directory.current.path;

  // ── Persian Hidden Words ──
  final persianPath = '$baseDir/assets/data/krobo_persian_hidden_words.json';
  var persian = File(persianPath).readAsStringSync();
  persian = persian.replaceAll(
    'Kɔkɔmi Munyuhi - Kɛ Je Persian Gbi Mi',
    'Kɔkɔmi Munyuhi - Enyɔne: Kɛ Je Persian Gbi Mi',
  );
  File(persianPath).writeAsStringSync(persian);
  print('Updated krobo_persian_hidden_words.json');
}
