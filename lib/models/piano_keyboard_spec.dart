import 'package:flutter/material.dart';

import '../theme/piano_theme.dart';

/// Shared keyboard layout and note naming — same on web, Android, and iOS.
///
/// Full 88-key acoustic range: A0 (MIDI 21) through C8 (MIDI 108).
class PianoKeyboardSpec {
  PianoKeyboardSpec._();

  static const int firstMidi = 21; // A0
  static const int lastMidi = 108; // C8
  static const int numKeys = lastMidi - firstMidi + 1; // 88

  static const List<int> _whitePitchClasses = [0, 2, 4, 5, 7, 9, 11];

  static List<int> get midiRange =>
      List.generate(numKeys, (i) => firstMidi + i);

  static final List<int> whiteMidis =
      midiRange.where(isWhiteKey).toList(growable: false);

  static final List<int> blackMidis =
      midiRange.where((m) => !isWhiteKey(m)).toList(growable: false);

  static int get whiteKeyCount => whiteMidis.length; // 52

  static bool isWhiteKey(int midi) =>
      _whitePitchClasses.contains(midi % 12);

  static bool isInRange(int midi) => midi >= firstMidi && midi <= lastMidi;

  static int octaveOf(int midi) => (midi ~/ 12) - 1;

  static int whiteIndexOf(int midi) {
    final idx = whiteMidis.indexOf(midi);
    if (idx < 0) {
      throw ArgumentError.value(midi, 'midi', 'not a white key in range');
    }
    return idx;
  }

  /// Nearest white-key index at or below [midi] (for viewport starts).
  static int nearestWhiteIndexAtOrBelow(int midi) {
    final clamped = midi.clamp(firstMidi, lastMidi);
    for (var i = whiteMidis.length - 1; i >= 0; i--) {
      if (whiteMidis[i] <= clamped) return i;
    }
    return 0;
  }

  /// Short label for white keys (e.g. `C4`). Black keys return null.
  static String? whiteKeyLabel(int midi) {
    if (!isWhiteKey(midi)) return null;
    const names = ['C', 'D', 'E', 'F', 'G', 'A', 'B'];
    final whiteIndex = _whitePitchClasses.indexOf(midi % 12);
    return '${names[whiteIndex]}${octaveOf(midi)}';
  }

  /// Compact name for any key (e.g. `F#4`).
  static String noteName(int midi) {
    const names = [
      'C',
      'C#',
      'D',
      'D#',
      'E',
      'F',
      'F#',
      'G',
      'G#',
      'A',
      'A#',
      'B',
    ];
    return '${names[midi % 12]}${octaveOf(midi)}';
  }

  /// Deprecated alias kept for older call sites / tests.
  static String midiLabel(int midi) => noteName(midi);

  static Color octaveBadgeColor(int midi) =>
      PianoTheme.octaveBadgeColor(octaveOf(midi));

  /// MIDI notes (inclusive) covered by [visibleWhiteCount] white keys
  /// starting at white-key index [startWhiteIndex].
  static List<int> visibleMidiRange({
    required int startWhiteIndex,
    required int visibleWhiteCount,
  }) {
    final start = startWhiteIndex.clamp(0, whiteKeyCount - 1);
    final count = visibleWhiteCount.clamp(1, whiteKeyCount - start);
    final firstWhite = whiteMidis[start];
    final lastWhite = whiteMidis[start + count - 1];
    // Include black keys that sit between the first and last white key.
    final firstMidiVisible = firstWhite;
    var lastMidiVisible = lastWhite;
    // If there is a black key immediately after the last white (before next
    // white outside the viewport), keep it out — only blacks between whites.
    final blacksBetween = blackMidis.where(
      (m) => m > firstMidiVisible && m < lastMidiVisible,
    );
    if (blacksBetween.isNotEmpty) {
      lastMidiVisible = lastMidiVisible; // whites bound the range
    }
    return List.generate(
      lastMidiVisible - firstMidiVisible + 1,
      (i) => firstMidiVisible + i,
    );
  }

  static int maxStartWhiteIndex(int visibleWhiteCount) {
    final count = visibleWhiteCount.clamp(1, whiteKeyCount);
    return (whiteKeyCount - count).clamp(0, whiteKeyCount - 1);
  }
}
