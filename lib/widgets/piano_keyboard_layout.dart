import '../models/piano_keyboard_spec.dart';

/// Layout metrics shared by [PianoKeyboard] on every platform.
class PianoKeyboardLayout {
  PianoKeyboardLayout._();

  static const double minWhiteKeyWidth = 28;
  static const double maxWhiteKeyWidth = 78;
  static const double preferredWhiteKeyWidth = 48;

  static const double minWhiteKeyHeight = 96;
  static const double maxWhiteKeyHeight = 320;

  /// Black keys: ~55–60% of white key height (reference ~58%).
  static const double blackKeyWidthRatio = 0.56;
  static const double blackKeyHeightRatio = 0.58;

  static const double miniMapHeight = 28;
  static const double navStripHeight = 36;

  static bool isPortrait(double width, double height) => height > width;

  /// Portrait + user toggle → rotate the single keyboard 90° so keys run
  /// along the long edge of the phone.
  static bool shouldRotateKeyboard({
    required double width,
    required double height,
    required bool portraitRotationEnabled,
  }) {
    return portraitRotationEnabled && isPortrait(width, height);
  }

  /// How many white keys fit comfortably in [maxWidth].
  static int visibleWhiteKeyCount(double maxWidth) {
    if (maxWidth <= 0) return 8;
    final byPreferred =
        (maxWidth / preferredWhiteKeyWidth).floor().clamp(6, 18);
    final byMin = (maxWidth / minWhiteKeyWidth).floor().clamp(4, 24);
    // Prefer filling the width with near-preferred key sizes.
    var count = byPreferred;
    while (count < byMin && maxWidth / (count + 1) >= minWhiteKeyWidth) {
      final nextWidth = maxWidth / (count + 1);
      if ((nextWidth - preferredWhiteKeyWidth).abs() <
          (maxWidth / count - preferredWhiteKeyWidth).abs()) {
        count++;
      } else {
        break;
      }
    }
    // If keys would exceed max width, add keys until under max.
    while (count < PianoKeyboardSpec.whiteKeyCount &&
        maxWidth / count > maxWhiteKeyWidth) {
      count++;
    }
    // If keys would be too narrow, reduce count.
    while (count > 4 && maxWidth / count < minWhiteKeyWidth) {
      count--;
    }
    return count.clamp(4, PianoKeyboardSpec.whiteKeyCount);
  }

  static double whiteKeyWidth(double maxWidth, int visibleWhiteCount) {
    if (visibleWhiteCount <= 0) return preferredWhiteKeyWidth;
    return (maxWidth / visibleWhiteCount)
        .clamp(minWhiteKeyWidth, maxWhiteKeyWidth);
  }

  /// Height for one keyboard row given available row height (keys only).
  /// Never exceeds [availableHeight] (avoids overflow in tight layouts).
  static double whiteKeyHeight(double availableHeight) {
    if (availableHeight <= 0) return 0;
    if (availableHeight < minWhiteKeyHeight) return availableHeight;
    return availableHeight.clamp(minWhiteKeyHeight, maxWhiteKeyHeight);
  }

  static double blackKeyWidth(double whiteWidth) =>
      whiteWidth * blackKeyWidthRatio;

  static double blackKeyHeight(double whiteHeight) =>
      whiteHeight * blackKeyHeightRatio;

  /// Horizontal center of a black key relative to the white-key row origin.
  ///
  /// [pos] is the index of the first white key whose MIDI is greater than
  /// the black key (i.e. the white key immediately to its right).
  static double blackKeyLeft({
    required int whiteIndexToRight,
    required double whiteKeyWidth,
    required double blackKeyWidth,
  }) {
    return (whiteIndexToRight * whiteKeyWidth) - (blackKeyWidth / 2);
  }
}
