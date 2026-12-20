import 'package:flutter_test/flutter_test.dart';
import 'package:piano_app/widgets/piano_keyboard_layout.dart';

void main() {
  group('PianoKeyboardLayout', () {
    test('visibleWhiteKeyCount scales with viewport width', () {
      final phone = PianoKeyboardLayout.visibleWhiteKeyCount(360);
      final tablet = PianoKeyboardLayout.visibleWhiteKeyCount(768);
      final desktop = PianoKeyboardLayout.visibleWhiteKeyCount(1280);

      expect(phone, greaterThanOrEqualTo(6));
      expect(phone, lessThanOrEqualTo(14));
      expect(tablet, greaterThanOrEqualTo(phone));
      expect(desktop, greaterThanOrEqualTo(tablet));
      expect(desktop, lessThanOrEqualTo(24));
    });

    test('whiteKeyWidth stays within comfort bounds', () {
      for (final width in [320.0, 390.0, 768.0, 1024.0, 1440.0]) {
        final count = PianoKeyboardLayout.visibleWhiteKeyCount(width);
        final keyW = PianoKeyboardLayout.whiteKeyWidth(width, count);
        expect(keyW, greaterThanOrEqualTo(PianoKeyboardLayout.minWhiteKeyWidth));
        expect(keyW, lessThanOrEqualTo(PianoKeyboardLayout.maxWhiteKeyWidth));
        // Keys should approximately fill the viewport.
        expect(keyW * count, closeTo(width, width * 0.02 + 1));
      }
    });

    test('black key ratios match reference proportions', () {
      expect(PianoKeyboardLayout.blackKeyHeightRatio, closeTo(0.58, 0.02));
      expect(PianoKeyboardLayout.blackKeyWidthRatio, inInclusiveRange(0.5, 0.65));

      final blackH = PianoKeyboardLayout.blackKeyHeight(200);
      expect(blackH, closeTo(116, 1));

      final blackW = PianoKeyboardLayout.blackKeyWidth(50);
      expect(blackW, closeTo(28, 1));
    });

    test('blackKeyLeft centers on white-key boundary', () {
      final left = PianoKeyboardLayout.blackKeyLeft(
        whiteIndexToRight: 3,
        whiteKeyWidth: 40,
        blackKeyWidth: 20,
      );
      expect(left, 110); // 3*40 - 10
    });

    test('canUseDualRows requires enough vertical space', () {
      expect(PianoKeyboardLayout.canUseDualRows(200), isFalse);
      expect(PianoKeyboardLayout.canUseDualRows(346), isTrue); // phone landscape body
      expect(PianoKeyboardLayout.canUseDualRows(400), isTrue);
    });

    test('preferDualForViewport keeps phone portrait single-row', () {
      expect(
        PianoKeyboardLayout.preferDualForViewport(
          width: 390,
          height: 800,
          userWantsDual: true,
        ),
        isFalse,
      );
      expect(
        PianoKeyboardLayout.preferDualForViewport(
          width: 844,
          height: 346,
          userWantsDual: true,
        ),
        isTrue,
      );
      expect(
        PianoKeyboardLayout.preferDualForViewport(
          width: 768,
          height: 1024,
          userWantsDual: true,
        ),
        isTrue,
      );
    });

    test('whiteKeyHeight clamps to min/max', () {
      expect(
        PianoKeyboardLayout.whiteKeyHeight(50),
        PianoKeyboardLayout.minWhiteKeyHeight,
      );
      expect(
        PianoKeyboardLayout.whiteKeyHeight(900),
        PianoKeyboardLayout.maxWhiteKeyHeight,
      );
      expect(PianoKeyboardLayout.whiteKeyHeight(180), 180);
    });
  });
}
