import 'package:flutter_test/flutter_test.dart';
import 'package:piano_app/models/piano_keyboard_spec.dart';

void main() {
  group('PianoKeyboardSpec', () {
    test('covers full 88-key MIDI range', () {
      expect(PianoKeyboardSpec.firstMidi, 21);
      expect(PianoKeyboardSpec.lastMidi, 108);
      expect(PianoKeyboardSpec.numKeys, 88);
      expect(PianoKeyboardSpec.midiRange.length, 88);
      expect(PianoKeyboardSpec.whiteKeyCount, 52);
      expect(PianoKeyboardSpec.blackMidis.length, 36);
    });

    test('classifies white and black keys', () {
      expect(PianoKeyboardSpec.isWhiteKey(60), isTrue); // C4
      expect(PianoKeyboardSpec.isWhiteKey(61), isFalse); // C#4
      expect(PianoKeyboardSpec.isWhiteKey(21), isTrue); // A0
      expect(PianoKeyboardSpec.isWhiteKey(22), isFalse); // A#0
    });

    test('white key labels are single-line note+octave', () {
      expect(PianoKeyboardSpec.whiteKeyLabel(60), 'C4');
      expect(PianoKeyboardSpec.whiteKeyLabel(64), 'E4');
      expect(PianoKeyboardSpec.whiteKeyLabel(61), isNull);
      expect(PianoKeyboardSpec.noteName(61), 'C#4');
    });

    test('visibleMidiRange includes blacks between whites only', () {
      final start = PianoKeyboardSpec.whiteIndexOf(60); // C4
      final range = PianoKeyboardSpec.visibleMidiRange(
        startWhiteIndex: start,
        visibleWhiteCount: 8, // C4..C5 white span roughly
      );
      expect(range.first, 60);
      expect(range.contains(61), isTrue); // C#
      expect(range.contains(59), isFalse);
    });

    test('maxStartWhiteIndex respects viewport size', () {
      expect(PianoKeyboardSpec.maxStartWhiteIndex(52), 0);
      expect(PianoKeyboardSpec.maxStartWhiteIndex(10), 42);
    });

    test('nearestWhiteIndexAtOrBelow snaps correctly', () {
      final c4 = PianoKeyboardSpec.whiteIndexOf(60);
      expect(PianoKeyboardSpec.nearestWhiteIndexAtOrBelow(60), c4);
      expect(PianoKeyboardSpec.nearestWhiteIndexAtOrBelow(61), c4);
    });
  });
}
