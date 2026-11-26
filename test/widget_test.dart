import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:onyame_nkae/main.dart';

void main() {
  test('PrayerApp can be instantiated', () {
    expect(const PrayerApp(), isA<StatelessWidget>());
  });

  test('DbReadyProvider completes from a future', () async {
    final provider = DbReadyProvider(Future.value());
    // After a microtask tick, the future should complete.
    await Future<void>.delayed(Duration.zero);
    expect(provider.isReady, isTrue);
    expect(provider.error, isNull);
  });

  test('DbReadyProvider captures errors', () async {
    final provider = DbReadyProvider(Future.error('test error'));
    await Future<void>.delayed(Duration.zero);
    expect(provider.isReady, isTrue);
    expect(provider.error, isNotNull);
  });
}
