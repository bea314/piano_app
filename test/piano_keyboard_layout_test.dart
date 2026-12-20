import 'package:flutter_test/flutter_test.dart';
import 'package:piano_app/widgets/piano_keyboard_layout.dart';

void main() {
  group('PianoKeyboardLayout', () {
    test('visibleWhiteKeyCount always shows at least one full octave', () {
      for (final width in [200.0, 320.0, 390.0, 768.0, 1024.0, 1440.0]) {
        final count = PianoKeyboardLayout.visibleWhiteKeyCount(width);
        expect(
          count,
          greaterThanOrEqualTo(PianoKeyboardLayout.minVisibleWhiteKeys),
          reason: 'width=$width',
        );
      }
    });

    test('visibleWhiteKeyCount scales with viewport width', () {
      final phone = PianoKeyboardLayout.visibleWhiteKeyCount(360);
      final tablet = PianoKeyboardLayout.visibleWhiteKeyCount(768);
      final ipadLandscape = PianoKeyboardLayout.visibleWhiteKeyCount(1024);
      final desktop = PianoKeyboardLayout.visibleWhiteKeyCount(1440);

      expect(phone, greaterThanOrEqualTo(8));
      expect(phone, lessThanOrEqualTo(14));
      expect(ipadLandscape, inInclusiveRange(10, 16));
      expect(desktop, greaterThanOrEqualTo(ipadLandscape));
      expect(tablet, greaterThanOrEqualTo(8));
    });

    test('tablet/desktop keys are chunkier than phone preferred width', () {
      expect(
        PianoKeyboardLayout.preferredWhiteKeyWidth(1024),
        greaterThan(PianoKeyboardLayout.preferredWhiteKeyWidth(390)),
      );
      expect(
        PianoKeyboardLayout.preferredWhiteKeyWidth(1440),
        greaterThanOrEqualTo(
          PianoKeyboardLayout.preferredWhiteKeyWidth(1024),
        ),
      );
    });

    test('whiteKeyWidth stays within comfort bounds and fills viewport', () {
      for (final width in [390.0, 768.0, 1024.0, 1440.0]) {
        final count = PianoKeyboardLayout.visibleWhiteKeyCount(width);
        final keyW = PianoKeyboardLayout.whiteKeyWidth(width, count);
        expect(
          keyW,
          greaterThanOrEqualTo(PianoKeyboardLayout.absoluteMinWhiteKeyWidth),
        );
        expect(keyW, lessThanOrEqualTo(PianoKeyboardLayout.maxWhiteKeyWidth));
        expect(keyW * count, closeTo(width, width * 0.02 + 1));
      }
    });

    test('iPad landscape yields ~10–14 wide white keys', () {
      const width = 1024.0;
      final count = PianoKeyboardLayout.visibleWhiteKeyCount(width);
      final keyW = PianoKeyboardLayout.whiteKeyWidth(width, count);
      expect(count, inInclusiveRange(10, 14));
      expect(keyW, greaterThanOrEqualTo(85));
    });

    test('whiteKeyHeight fills available space on large screens', () {
      // Previously capped at 320 — tablet/desktop must use full height.
      expect(PianoKeyboardLayout.whiteKeyHeight(700), 700);
      expect(PianoKeyboardLayout.whiteKeyHeight(820), 820);
      expect(PianoKeyboardLayout.whiteKeyHeight(50), 50);
    });

    test('badge sizing scales with key width (~70–80% width)', () {
      for (final keyW in [40.0, 56.0, 78.0, 96.0]) {
        final badgeW = PianoKeyboardLayout.badgeWidth(keyW);
        final font = PianoKeyboardLayout.badgeFontSize(keyW);
        expect(badgeW / keyW, closeTo(0.78, 0.02));
        expect(font, greaterThanOrEqualTo(PianoKeyboardLayout.badgeMinFontSize));
        expect(font, lessThanOrEqualTo(PianoKeyboardLayout.badgeMaxFontSize));
      }
      expect(PianoKeyboardLayout.badgeFontSize(48), greaterThanOrEqualTo(13));
      expect(PianoKeyboardLayout.badgeFontSize(90), greaterThanOrEqualTo(18));
    });

    test('badge height stays compact vs white key height', () {
      for (final entry in [
        (48.0, 200.0),
        (85.0, 600.0),
        (96.0, 700.0),
        (100.0, 820.0),
      ]) {
        final h = PianoKeyboardLayout.badgeHeight(
          whiteKeyWidth: entry.$1,
          whiteKeyHeight: entry.$2,
        );
        expect(h, lessThanOrEqualTo(PianoKeyboardLayout.badgeMaxHeight));
        expect(h, greaterThanOrEqualTo(20));
        expect(
          h / entry.$2,
          lessThanOrEqualTo(PianoKeyboardLayout.badgeMaxHeightFraction + 0.001),
        );
      }
    });

    test('black key ratios match reference proportions', () {
      expect(PianoKeyboardLayout.blackKeyHeightRatio, closeTo(0.58, 0.02));
      expect(PianoKeyboardLayout.blackKeyWidthRatio, inInclusiveRange(0.5, 0.65));
    });

    test('blackKeyLeft centers on white-key boundary', () {
      final left = PianoKeyboardLayout.blackKeyLeft(
        whiteIndexToRight: 3,
        whiteKeyWidth: 40,
        blackKeyWidth: 20,
      );
      expect(left, 110);
    });

    test('shouldRotateKeyboard only in portrait when enabled', () {
      expect(
        PianoKeyboardLayout.shouldRotateKeyboard(
          width: 390,
          height: 800,
          portraitRotationEnabled: true,
        ),
        isTrue,
      );
      expect(
        PianoKeyboardLayout.shouldRotateKeyboard(
          width: 844,
          height: 390,
          portraitRotationEnabled: true,
        ),
        isFalse,
      );
    });
  });
}
