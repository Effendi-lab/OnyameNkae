import 'dart:convert';
import 'dart:io';

/// Fix the corrupted UTF-8 files by reversing the double encoding.
///
/// Original UTF-8 bytes like C9 94 (ɔ) were read as Windows-1252
/// producing characters É (U+00C9) and " (U+201D), then those
/// were written as UTF-8: C3 89 E2 80 9D.
///
/// Fix: read as UTF-8, convert each char back to Windows-1252 byte,
/// then interpret those bytes as UTF-8.
void main() {
  final baseDir = Directory.current.path;

  // Build Windows-1252 reverse mapping
  // code_point -> byte_value
  final Map<int, int> cp1252 = {
    // 0x80-0x9F range specific to Windows-1252
    0x20AC: 0x80, 0x201A: 0x82, 0x0192: 0x83, 0x201E: 0x84,
    0x2026: 0x85, 0x2020: 0x86, 0x2021: 0x87, 0x02C6: 0x88,
    0x2030: 0x89, 0x0160: 0x8A, 0x2039: 0x8B, 0x0152: 0x8C,
    0x017D: 0x8E, 0x2018: 0x91, 0x2019: 0x92, 0x201C: 0x93,
    0x201D: 0x94, 0x2022: 0x95, 0x2013: 0x96, 0x2014: 0x97,
    0x02DC: 0x98, 0x2122: 0x99, 0x0161: 0x9A, 0x203A: 0x9B,
    0x0153: 0x9C, 0x017E: 0x9E, 0x0178: 0x9F,
  };

  for (final fname in [
    'krobo_hidden_words_arabic.json',
    'krobo_persian_hidden_words.json',
  ]) {
    final filepath = '$baseDir/assets/data/$fname';
    final file = File(filepath);

    // Read current bytes
    final bytes = file.readAsBytesSync();

    // Try: interpret as UTF-8, get characters
    final currentStr = utf8.decode(bytes);

    // Convert each character back to bytes using Windows-1252 mapping
    final originalBytes = <int>[];

    for (final rune in currentStr.runes) {
      if (rune < 0x80) {
        // ASCII - same in both encodings
        originalBytes.add(rune);
      } else if (rune >= 0x80 && rune <= 0xFF) {
        // Latin-1 supplement - these ARE the byte values from Windows-1252
        // For 0xC0-0xFF range, these are valid UTF-8 lead bytes that were
        // misinterpreted as Windows-1252 chars
        originalBytes.add(rune);
      } else if (cp1252.containsKey(rune)) {
        // Windows-1252 special character in 0x80-0x9F range
        originalBytes.add(cp1252[rune]!);
      } else {
        // Not mappable to a single byte - keep as UTF-8
        originalBytes.addAll(utf8.encode(String.fromCharCode(rune)));
      }
    }

    // Now interpret these bytes as UTF-8
    try {
      final fixedStr = utf8.decode(originalBytes);

      // Verify by checking for known Dangme characters
      if (fixedStr.contains('ɔ') ||
          fixedStr.contains('ɛ') ||
          fixedStr.contains('ŋ')) {
        file.writeAsBytesSync(originalBytes);
        // ignore: avoid_print
        print('FIXED $fname');
      } else {
        final preview = fixedStr.length > 200
            ? fixedStr.substring(0, 200)
            : fixedStr;
        // ignore: avoid_print
        print('FAILED $fname - still no Dangme characters');
        // ignore: avoid_print
        print('First 200 chars: $preview');
      }
    } catch (e) {
      // ignore: avoid_print
      print('FAILED $fname - UTF-8 decode error: $e');
    }
  }
}
