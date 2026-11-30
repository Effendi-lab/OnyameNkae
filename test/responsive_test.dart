import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:onyame_nkae/utils/responsive.dart';

void main() {
  group('shouldUseSplitLayout', () {
    test('phone portrait uses single pane', () {
      expect(shouldUseSplitLayout(const Size(390, 844)), isFalse);
    });

    test('phone landscape uses single pane', () {
      expect(shouldUseSplitLayout(const Size(844, 390)), isFalse);
      expect(shouldUseSplitLayout(const Size(932, 430)), isFalse);
    });

    test('tablet portrait uses single pane', () {
      expect(shouldUseSplitLayout(const Size(800, 1280)), isFalse);
      expect(shouldUseSplitLayout(const Size(1024, 1366)), isFalse);
    });

    test('tablet landscape uses split layout', () {
      expect(shouldUseSplitLayout(const Size(1280, 800)), isTrue);
      expect(shouldUseSplitLayout(const Size(1024, 600)), isTrue);
    });

    test('tablet landscape with inset window still splits', () {
      // Height reported without status/navigation bars.
      expect(shouldUseSplitLayout(const Size(1024, 528)), isTrue);
    });

    test('split requires the width breakpoint', () {
      expect(shouldUseSplitLayout(const Size(839, 600)), isFalse);
      expect(shouldUseSplitLayout(const Size(840, 600)), isTrue);
    });
  });
}
