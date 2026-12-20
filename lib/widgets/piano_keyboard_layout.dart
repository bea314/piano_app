import '../models/piano_keyboard_spec.dart';

/// Layout metrics shared by [PianoKeyboard] on every platform.
class PianoKeyboardLayout {
  PianoKeyboardLayout._();

  /// At least one full octave of white keys (C–B or C–C spans 8 whites).
  static const int minVisibleWhiteKeys = 8;

  static const double minWhiteKeyWidth = 28;
  static const double absoluteMinWhiteKeyWidth = 24;
  static const double maxWhiteKeyWidth = 112;
  static const double preferredWhiteKeyWidthPhone = 50;
  static const double preferredWhiteKeyWidthTablet = 96;
  static const double preferredWhiteKeyWidthDesktop = 100;

  static const double minWhiteKeyHeight = 96;
  /// High enough that tablet/desktop keyboards can fill available height.
  static const double maxWhiteKeyHeight = 2000;

  /// Black keys: ~55–60% of white key height (reference ~58%).
  static const double blackKeyWidthRatio = 0.56;
  static const double blackKeyHeightRatio = 0.58;

  static const double miniMapHeight = 28;
  static const double navStripHeight = 40;

  /// Badge fills most of the white-key face width, but stays compact in height
  /// (tight pill around the letters near the bottom of the key).
  static const double badgeWidthFactor = 0.78;
  static const double badgeFontFactor = 0.32;
  static const double badgeMinFontSize = 13;
  static const double badgeMaxFontSize = 22;
  static const double badgeMinHeight = 28;
  static const double badgeMaxHeight = 44;
  /// Badge must never cover more than this fraction of white-key height.
  static const double badgeMaxHeightFraction = 0.18;

  static bool isPortrait(double width, double height) => height > width;

  static bool isTabletOrLarger(double shortestSide) => shortestSide >= 600;

  /// Portrait + user toggle → rotate the single keyboard 90° so keys run
  /// along the long edge of the phone.
  static bool shouldRotateKeyboard({
    required double width,
    required double height,
    required bool portraitRotationEnabled,
  }) {
    return portraitRotationEnabled && isPortrait(width, height);
  }

  static double preferredWhiteKeyWidth(double maxWidth) {
    if (maxWidth >= 1200) return preferredWhiteKeyWidthDesktop;
    if (maxWidth >= 700) return preferredWhiteKeyWidthTablet;
    return preferredWhiteKeyWidthPhone;
  }

  /// How many white keys fit comfortably in [maxWidth].
  /// Always returns at least [minVisibleWhiteKeys] (one full octave).
  static int visibleWhiteKeyCount(double maxWidth) {
    if (maxWidth <= 0) return minVisibleWhiteKeys;
    final preferred = preferredWhiteKeyWidth(maxWidth);
    var count = (maxWidth / preferred).round().clamp(
          minVisibleWhiteKeys,
          PianoKeyboardSpec.whiteKeyCount,
        );

    // Grow count while keys would exceed the max comfort width.
    while (count < PianoKeyboardSpec.whiteKeyCount &&
        maxWidth / count > maxWhiteKeyWidth) {
      count++;
    }

    // Shrink count while keys would be narrower than preferred min —
    // but never below one full octave.
    while (count > minVisibleWhiteKeys &&
        maxWidth / count < minWhiteKeyWidth) {
      count--;
    }

    // Final clamp: never fewer than one octave of white keys.
    return count.clamp(minVisibleWhiteKeys, PianoKeyboardSpec.whiteKeyCount);
  }

  static double whiteKeyWidth(double maxWidth, int visibleWhiteCount) {
    if (visibleWhiteCount <= 0) return preferredWhiteKeyWidthPhone;
    final raw = maxWidth / visibleWhiteCount;
    // Prefer filling the viewport; only clamp to absolute min on tiny screens.
    if (raw < absoluteMinWhiteKeyWidth) return absoluteMinWhiteKeyWidth;
    return raw.clamp(absoluteMinWhiteKeyWidth, maxWhiteKeyWidth);
  }

  /// Height for white keys given available key-area height.
  /// Uses the full available space so tablet/desktop don't leave a void.
  static double whiteKeyHeight(double availableHeight) {
    if (availableHeight <= 0) return 0;
    return availableHeight.clamp(0.0, maxWhiteKeyHeight);
  }

  static double blackKeyWidth(double whiteWidth) =>
      whiteWidth * blackKeyWidthRatio;

  static double blackKeyHeight(double whiteHeight) =>
      whiteHeight * blackKeyHeightRatio;

  static double badgeWidth(double whiteKeyWidth) =>
      whiteKeyWidth * badgeWidthFactor;

  static double badgeFontSize(double whiteKeyWidth) =>
      (whiteKeyWidth * badgeFontFactor)
          .clamp(badgeMinFontSize, badgeMaxFontSize);

  /// Compact pill height for the note badge (letters + tight padding only).
  static double badgeHeight({
    required double whiteKeyWidth,
    required double whiteKeyHeight,
  }) {
    final fromFont = badgeFontSize(whiteKeyWidth) * 1.55;
    final cappedByKey = whiteKeyHeight * badgeMaxHeightFraction;
    return fromFont
        .clamp(badgeMinHeight, badgeMaxHeight)
        .clamp(0.0, cappedByKey);
  }

  /// Horizontal center of a black key relative to the white-key row origin.
  static double blackKeyLeft({
    required int whiteIndexToRight,
    required double whiteKeyWidth,
    required double blackKeyWidth,
  }) {
    return (whiteIndexToRight * whiteKeyWidth) - (blackKeyWidth / 2);
  }
}
