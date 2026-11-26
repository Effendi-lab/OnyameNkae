import 'dart:io';

void main() {
  final baseDir = Directory.current.path;
  final filepath = '$baseDir/assets/data/krobo_hidden_words_arabic.json';
  final file = File(filepath);
  final bytes = file.readAsBytesSync();

  // Print first 100 bytes as hex
  final hexParts = bytes
      .take(100)
      .map((b) => b.toRadixString(16).padLeft(2, '0'));
  print('Hex: ${hexParts.join(" ")}');

  // Try decoding as various encodings
  print('UTF-8: ${String.fromCharCodes(bytes.take(100))}');

  // Print character codes
  final chars = String.fromCharCodes(bytes.take(100));
  for (int i = 0; i < chars.length && i < 20; i++) {
    print(
      'char[$i] = U+${chars.codeUnitAt(i).toRadixString(16).padLeft(4, '0')} = ${chars[i]}',
    );
  }
}
