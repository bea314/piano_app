import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/piano_audio.dart';
import 'piano_keyboard_spec.dart';

class PianoState {
  final Set<int> pressedKeys;
  /// White-key index for the single keyboard viewport.
  final int startWhiteIndex;
  /// When true in portrait, the keyboard is rotated 90° to play along the
  /// long edge of the device. Ignored in landscape.
  final bool portraitRotationEnabled;
  final bool showLabels;

  const PianoState({
    required this.pressedKeys,
    this.startWhiteIndex = 16,
    this.portraitRotationEnabled = true,
    this.showLabels = true,
  });

  PianoState copyWith({
    Set<int>? pressedKeys,
    int? startWhiteIndex,
    bool? portraitRotationEnabled,
    bool? showLabels,
  }) {
    return PianoState(
      pressedKeys: pressedKeys ?? this.pressedKeys,
      startWhiteIndex: startWhiteIndex ?? this.startWhiteIndex,
      portraitRotationEnabled:
          portraitRotationEnabled ?? this.portraitRotationEnabled,
      showLabels: showLabels ?? this.showLabels,
    );
  }
}

class PianoController extends StateNotifier<PianoState> {
  PianoController({bool? portraitRotationEnabled})
      : super(_initialState(portraitRotationEnabled: portraitRotationEnabled));

  static PianoState _initialState({bool? portraitRotationEnabled}) {
    final start = PianoKeyboardSpec.nearestWhiteIndexAtOrBelow(60); // C4
    return PianoState(
      pressedKeys: {},
      startWhiteIndex: start,
      portraitRotationEnabled:
          portraitRotationEnabled ?? _rotationFromQueryOrDefault(),
    );
  }

  /// Web screenshot / deep-link hook: `?rotation=off` disables portrait
  /// rotation; otherwise defaults to enabled.
  static bool _rotationFromQueryOrDefault() {
    if (!kIsWeb) return true;
    try {
      final value = Uri.base.queryParameters['rotation']?.toLowerCase();
      if (value == 'off' || value == '0' || value == 'false') return false;
      if (value == 'on' || value == '1' || value == 'true') return true;
    } catch (_) {
      // Ignore malformed URIs and keep the default.
    }
    return true;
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

  void setStartWhiteIndex(int index) {
    final clamped = index.clamp(0, PianoKeyboardSpec.whiteKeyCount - 1);
    if (clamped == state.startWhiteIndex) return;
    state = state.copyWith(startWhiteIndex: clamped);
  }

  void togglePortraitRotation() {
    state = state.copyWith(
      portraitRotationEnabled: !state.portraitRotationEnabled,
    );
  }

  void setPortraitRotationEnabled(bool value) {
    if (value == state.portraitRotationEnabled) return;
    state = state.copyWith(portraitRotationEnabled: value);
  }

  void toggleLabels() {
    state = state.copyWith(showLabels: !state.showLabels);
  }
}

final pianoControllerProvider =
    StateNotifierProvider<PianoController, PianoState>(
  (ref) => PianoController(),
);
