import 'dart:math' as math;

/// Peak per-voice gain before polyphonic soft-limiting.
const double kPianoNoteAmplitude = 0.22;

/// Default output sample rate for all backends.
const int kPianoSampleRate = 44100;

/// Independent voices in the pool (steal when exceeded).
const int kPianoVoiceCount = 32;

/// Harmonics: fundamental + 2nd–6th partials.
const int kPianoHarmonicCount = 6;

/// Piano-string inharmonicity coefficient B in
/// \( f_n = n f_0 \sqrt{1 + B n^2} \).
const double kPianoInharmonicityB = 0.00018;

/// Soft-clip drive into [tanh] after headroom scaling.
const double kPianoSoftClipDrive = 1.15;

/// Partial amplitude weights (fundamental → 6th).
const List<double> kPianoHarmonicWeights = [
  1.0,
  0.52,
  0.32,
  0.20,
  0.12,
  0.07,
];

/// Click-free attack length (seconds).
const double kPianoAttackSeconds = 0.0035;

/// Release tail after note-off (seconds).
const double kPianoReleaseSeconds = 0.24;

/// Hammer-strike transient length (seconds).
const double kPianoHammerSeconds = 0.010;

double midiToHz(int midi) =>
    440.0 * math.pow(2, (midi - 69) / 12.0).toDouble();

/// Hyperbolic tangent soft-clip (`dart:math` has no [tanh]).
double pianoTanh(double x) {
  // Clamp to avoid overflow in exp for extreme mixes.
  final clamped = x.clamp(-20.0, 20.0);
  final e2 = math.exp(2.0 * clamped);
  return (e2 - 1.0) / (e2 + 1.0);
}

/// Pitch-dependent sustain decay time (seconds) for the fundamental.
/// Bass rings longer; treble dies sooner.
double pianoDecaySecondsForMidi(int midi) {
  final t = ((midi - 21) / 87.0).clamp(0.0, 1.0);
  // ~6.5s at A0 → ~0.35s at C8
  return 6.5 * math.pow(1.0 - 0.92 * t, 1.35).toDouble().clamp(0.35, 6.5);
}

/// Partial frequency with string inharmonicity stretch.
double pianoPartialHz(double f0, int harmonic) {
  final n = harmonic.toDouble();
  return n * f0 * math.sqrt(1.0 + kPianoInharmonicityB * n * n);
}

/// One independent note voice in the polyphonic pool.
class PianoVoice {
  bool active = false;
  int midi = 0;
  double ageSamples = 0;
  bool releasing = false;
  double releaseSamples = 0;
  double envelope = 0;
  double hammerEnv = 0;
  int ageOrder = 0;

  /// Oscillator phases for the primary partials.
  final List<double> phases = List<double>.filled(kPianoHarmonicCount, 0);

  /// Slightly detuned unison for warmth.
  final List<double> detunePhases =
      List<double>.filled(kPianoHarmonicCount, 0);

  /// Per-partial envelope (upper harmonics decay faster).
  final List<double> harmonicEnvs =
      List<double>.filled(kPianoHarmonicCount, 0);

  /// Simple LCG state for hammer noise.
  int noiseState = 1;

  void reset() {
    active = false;
    midi = 0;
    ageSamples = 0;
    releasing = false;
    releaseSamples = 0;
    envelope = 0;
    hammerEnv = 0;
    ageOrder = 0;
    for (var i = 0; i < kPianoHarmonicCount; i++) {
      phases[i] = 0;
      detunePhases[i] = 0;
      harmonicEnvs[i] = 0;
    }
    noiseState = 1;
  }
}

/// Polyphonic acoustic-inspired piano synthesis shared by Web + iOS/Dart PCM.
///
/// Matches the algorithm in `android/app/src/main/cpp/piano_engine.cpp`.
class PianoSynthesis {
  PianoSynthesis({this.voiceCount = kPianoVoiceCount})
      : voices = List<PianoVoice>.generate(voiceCount, (_) => PianoVoice());

  final int voiceCount;
  final List<PianoVoice> voices;

  int sampleRate = kPianoSampleRate;
  int _noteAgeCounter = 0;
  int _noiseSeed = 0xA5A5F00D;

  /// MIDI notes currently held (not yet note-off'd). For tests / diagnostics.
  final Set<int> heldNotes = {};

  /// Backward-compatible alias used by older call sites / tests.
  Set<int> get activeNotes => heldNotes;

  int get soundingVoiceCount => voices.where((v) => v.active).length;

  void clear() {
    heldNotes.clear();
    _noteAgeCounter = 0;
    for (final v in voices) {
      v.reset();
    }
  }

  void noteOn(int midi) {
    heldNotes.add(midi);

    // Retrigger an existing voice for this MIDI (smooth re-attack).
    for (final v in voices) {
      if (v.active && v.midi == midi) {
        _startVoice(v, midi, retrigger: true);
        return;
      }
    }

    PianoVoice? free;
    for (final v in voices) {
      if (!v.active) {
        free = v;
        break;
      }
    }
    free ??= _stealVoice();
    _startVoice(free, midi, retrigger: false);
  }

  void noteOff(int midi) {
    heldNotes.remove(midi);
    for (final v in voices) {
      if (v.active && v.midi == midi && !v.releasing) {
        v.releasing = true;
        v.releaseSamples = 0;
      }
    }
  }

  void releaseAll() {
    for (final midi in heldNotes.toList()) {
      noteOff(midi);
    }
    heldNotes.clear();
  }

  PianoVoice _stealVoice() {
    // Prefer quietest releasing voice; else quietest/oldest overall.
    PianoVoice? best;
    for (final v in voices) {
      if (!v.active) continue;
      if (best == null) {
        best = v;
        continue;
      }
      final preferRelease = v.releasing && !best.releasing;
      final quieter = v.envelope < best.envelope - 1e-6;
      final sameEnvOlder =
          (v.envelope - best.envelope).abs() <= 1e-6 &&
              v.ageOrder < best.ageOrder;
      if (preferRelease || quieter || sameEnvOlder) {
        best = v;
      }
    }
    return best ?? voices.first;
  }

  void _startVoice(PianoVoice v, int midi, {required bool retrigger}) {
    final keepEnv = retrigger ? v.envelope.clamp(0.0, 1.0) : 0.0;
    v.active = true;
    v.midi = midi;
    v.ageSamples = 0;
    v.releasing = false;
    v.releaseSamples = 0;
    v.envelope = keepEnv;
    v.hammerEnv = 1.0;
    v.ageOrder = ++_noteAgeCounter;
    _noiseSeed = (_noiseSeed * 1664525 + 1013904223) & 0x7fffffff;
    v.noiseState = _noiseSeed == 0 ? 1 : _noiseSeed;

    if (!retrigger) {
      for (var i = 0; i < kPianoHarmonicCount; i++) {
        v.phases[i] = 0;
        v.detunePhases[i] = 0;
        v.harmonicEnvs[i] = 1.0;
      }
    } else {
      for (var i = 0; i < kPianoHarmonicCount; i++) {
        v.harmonicEnvs[i] = math.max(v.harmonicEnvs[i], 0.35);
      }
    }
  }

  double nextSampleFloat() {
    var mix = 0.0;
    var activeCount = 0;

    final sr = sampleRate.toDouble();
    final attackSamples = math.max(1.0, kPianoAttackSeconds * sr);
    final releaseSamplesTotal = math.max(1.0, kPianoReleaseSeconds * sr);
    final hammerSamples = math.max(1.0, kPianoHammerSeconds * sr);

    for (final v in voices) {
      if (!v.active) continue;

      final f0 = midiToHz(v.midi);
      final decaySec = pianoDecaySecondsForMidi(v.midi);
      final decaySamples = math.max(1.0, decaySec * sr);

      // ADSR-ish: attack → exponential decay while held → release.
      if (v.releasing) {
        v.releaseSamples += 1;
        // Smooth exponential release tail (~180–300 ms).
        v.envelope *= math.exp(-1.0 / (releaseSamplesTotal * 0.42));
        if (v.releaseSamples >= releaseSamplesTotal || v.envelope < 1e-5) {
          v.reset();
          continue;
        }
      } else if (v.ageSamples < attackSamples) {
        // Click-free attack (~2–5 ms), including soft retrigger ramp.
        v.envelope = math.min(1.0, v.envelope + 1.0 / attackSamples);
      } else {
        // Continuous exponential decay toward silence while held.
        v.envelope *= math.exp(-1.0 / decaySamples);
        if (v.envelope < 1e-5) {
          v.reset();
          continue;
        }
      }

      v.ageSamples += 1;
      activeCount++;

      // Upper harmonics decay faster than the fundamental.
      for (var h = 0; h < kPianoHarmonicCount; h++) {
        final harmDecay =
            decaySamples / (1.0 + 0.85 * h); // h=0 slowest
        v.harmonicEnvs[h] *= math.exp(-1.0 / harmDecay);
      }

      var tone = 0.0;
      for (var h = 0; h < kPianoHarmonicCount; h++) {
        final partial = pianoPartialHz(f0, h + 1);
        final w = kPianoHarmonicWeights[h] * v.harmonicEnvs[h];
        tone += w * math.sin(v.phases[h]);
        // Unison detune ~±5 cents on lower partials for warmth.
        if (h < 4) {
          final detuneRatio = math.pow(2.0, 0.05 / 12.0).toDouble();
          tone += 0.22 * w * math.sin(v.detunePhases[h]);
          v.detunePhases[h] += 2 * math.pi * partial * detuneRatio / sr;
          if (v.detunePhases[h] > 2 * math.pi) {
            v.detunePhases[h] -= 2 * math.pi;
          }
        }
        v.phases[h] += 2 * math.pi * partial / sr;
        if (v.phases[h] > 2 * math.pi) {
          v.phases[h] -= 2 * math.pi;
        }
      }

      // Percussive hammer: short filtered-noise / high-partial burst.
      var hammer = 0.0;
      if (v.ageSamples <= hammerSamples + 1) {
        v.hammerEnv = (1.0 - (v.ageSamples / hammerSamples)).clamp(0.0, 1.0);
        v.noiseState = (v.noiseState * 1103515245 + 12345) & 0x7fffffff;
        final noise = (v.noiseState / 0x40000000) - 1.0;
        // Emphasize high partials for strike character.
        final bright = math.sin(v.phases[kPianoHarmonicCount - 1]) *
            math.sin(v.phases[kPianoHarmonicCount - 2]);
        hammer = (0.55 * noise + 0.45 * bright) * v.hammerEnv * v.hammerEnv;
      } else {
        v.hammerEnv = 0;
      }

      mix += kPianoNoteAmplitude * v.envelope * (tone + 0.85 * hammer);
    }

    if (activeCount == 0) {
      return 0.0;
    }

    // Gentle polyphonic headroom + soft-clip (tanh) — never hard-clip.
    final headroom = 1.0 / (1.0 + 0.12 * (activeCount - 1));
    final driven = mix * headroom * kPianoSoftClipDrive;
    final out = pianoTanh(driven);
    if (out.isNaN || out.isInfinite) {
      return 0.0;
    }
    return out;
  }

  void fillFloat32(List<double> output, {int offset = 0, int? length}) {
    final end = offset + (length ?? output.length - offset);
    for (var i = offset; i < end; i++) {
      output[i] = nextSampleFloat();
    }
  }

  /// Render [count] samples after applying [action] (for tests).
  List<double> render(int count) {
    final out = List<double>.filled(count, 0);
    fillFloat32(out);
    return out;
  }
}
