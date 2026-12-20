import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/piano_audio.dart';
import 'piano_keyboard_spec.dart';

class PianoState {
  final Set<int> pressedKeys;
  /// White-key index for the primary (bottom / single) row viewport.
  final int lowerStartWhiteIndex;
  /// White-key index for the upper row in dual-row mode.
  final int upperStartWhiteIndex;
  final bool dualRows;
  final bool showLabels;

  const PianoState({
    required this.pressedKeys,
    this.lowerStartWhiteIndex = 16, // ~C3/C4 area (A0 white index 0)
    this.upperStartWhiteIndex = 33, // higher octave viewport
    this.dualRows = true,
    this.showLabels = true,
  });

  PianoState copyWith({
    Set<int>? pressedKeys,
    int? lowerStartWhiteIndex,
    int? upperStartWhiteIndex,
    bool? dualRows,
    bool? showLabels,
  }) {
    return PianoState(
      pressedKeys: pressedKeys ?? this.pressedKeys,
      lowerStartWhiteIndex:
          lowerStartWhiteIndex ?? this.lowerStartWhiteIndex,
      upperStartWhiteIndex:
          upperStartWhiteIndex ?? this.upperStartWhiteIndex,
      dualRows: dualRows ?? this.dualRows,
      showLabels: showLabels ?? this.showLabels,
    );
  }
}

class PianoController extends StateNotifier<PianoState> {
  PianoController() : super(_initialState());

  static PianoState _initialState() {
    // Bottom ~C4, top ~A5 — matches the reference screenshot ranges.
    final lower = PianoKeyboardSpec.nearestWhiteIndexAtOrBelow(60); // C4
    final upper = PianoKeyboardSpec.nearestWhiteIndexAtOrBelow(81); // A5
    return PianoState(
      pressedKeys: {},
      lowerStartWhiteIndex: lower,
      upperStartWhiteIndex: upper,
    );
  }

  void noteOn(int midi) {
    if (!PianoKeyboardSpec.isInRange(midi)) return;
    if (!state.pressedKeys.contains(midi)) {
      state = state.copyWith(pressedKeys: {...state.pressedKeys, midi});
      pianoNoteOn(midi);
    }
  }

  void noteOff(int midi) {
    if (!PianoKeyboardSpec.isInRange(midi)) return;
    if (state.pressedKeys.contains(midi)) {
      final next = {...state.pressedKeys}..remove(midi);
      state = state.copyWith(pressedKeys: next);
      pianoNoteOff(midi);
    }
  }

  void releaseAll() {
    for (final midi in state.pressedKeys.toList()) {
      pianoNoteOff(midi);
    }
    state = state.copyWith(pressedKeys: {});
  }

  void setLowerStartWhiteIndex(int index) {
    final clamped = index.clamp(0, PianoKeyboardSpec.whiteKeyCount - 1);
    if (clamped == state.lowerStartWhiteIndex) return;
    state = state.copyWith(lowerStartWhiteIndex: clamped);
  }

  void setUpperStartWhiteIndex(int index) {
    final clamped = index.clamp(0, PianoKeyboardSpec.whiteKeyCount - 1);
    if (clamped == state.upperStartWhiteIndex) return;
    state = state.copyWith(upperStartWhiteIndex: clamped);
  }

  void toggleDualRows() {
    state = state.copyWith(dualRows: !state.dualRows);
  }

  void setDualRows(bool value) {
    if (value == state.dualRows) return;
    state = state.copyWith(dualRows: value);
  }

  void toggleLabels() {
    state = state.copyWith(showLabels: !state.showLabels);
  }
}

final pianoControllerProvider =
    StateNotifierProvider<PianoController, PianoState>(
  (ref) => PianoController(),
);
