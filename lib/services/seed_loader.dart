import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/prayer.dart';

/// Loads the seed prayer data from JSON asset files.
///
/// Returns all prayers merged into a single list, in the same order they
/// were defined in the original Dart seed files.
///
/// The optional [bundle] parameter allows injecting a custom asset bundle
/// for testing. Defaults to [rootBundle].
Future<List<Prayer>> loadSeedPrayers({AssetBundle? bundle}) async {
  final b = bundle ?? rootBundle;
  const files = [
    'assets/data/akuapem_twi_prayers.json',
    'assets/data/akuapem_twi_hidden_words.json',
    'assets/data/krobo_prayers.json',
    'assets/data/krobo_hidden_words_arabic.json',
    'assets/data/krobo_persian_hidden_words.json',
  ];

  final prayers = <Prayer>[];
  for (final file in files) {
    final json = await b.loadString(file);
    final list = jsonDecode(json) as List<dynamic>;
    for (final item in list) {
      prayers.add(Prayer.fromJson(item as Map<String, dynamic>));
    }
  }
  return prayers;
}
