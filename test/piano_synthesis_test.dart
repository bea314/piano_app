import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:piano_app/audio/piano_synthesis.dart';

void main() {
  const c4 = 60;
  const e4 = 64;
  const g4 = 67;
  const b4 = 71;
  const c2 = 36;
  const c6 = 84;

  test('four simultaneous notes mix within [-1, 1] with no NaN/Inf', () {
    final synth = PianoSynthesis()..sampleRate = kPianoSampleRate;
    for (final m in [c4, e4, g4, b4]) {
      synth.noteOn(m);
    }

    // Skip hammer transient, then sample a chord window.
    synth.render(512);
    final samples = synth.render(4096);

    expect(synth.soundingVoiceCount, greaterThanOrEqualTo(4));
    for (final s in samples) {
      expect(s.isFinite, isTrue);
      expect(s, inInclusiveRange(-1.0, 1.0));
    }

    final peak = samples.map((s) => s.abs()).reduce(math.max);
    expect(peak, greaterThan(0.05));
    expect(peak, lessThanOrEqualTo(1.0));
  });

  test('ten-note chord soft-limits without hard clipping artifacts', () {
    final synth = PianoSynthesis()..sampleRate = kPianoSampleRate;
    // C major-ish cluster across the midrange.
    for (var m = 48; m <= 72; m += 3) {
      synth.noteOn(m);
    }
    expect(synth.heldNotes.length, greaterThanOrEqualTo(8));

    final samples = synth.render(8192);
    for (final s in samples) {
      expect(s.isNaN, isFalse);
      expect(s.isInfinite, isFalse);
      expect(s.abs(), lessThanOrEqualTo(1.0));
    }
  });

  test('voice stealing works cleanly at max polyphony', () {
    final synth = PianoSynthesis(voiceCount: 8)..sampleRate = kPianoSampleRate;

    for (var i = 0; i < 8; i++) {
      synth.noteOn(48 + i);
    }
    // Advance past attack so envelopes are up.
    synth.render(256);
    expect(synth.soundingVoiceCount, 8);

    // Force releases so steal prefers quiet releasing voices.
    for (var i = 0; i < 4; i++) {
      synth.noteOff(48 + i);
    }
    // Advance into release so envelopes drop.
    synth.render(2000);

    final beforeSteal = synth.soundingVoiceCount;
    expect(beforeSteal, lessThanOrEqualTo(8));

    synth.noteOn(72);
    expect(synth.soundingVoiceCount, lessThanOrEqualTo(8));
    expect(synth.heldNotes.contains(72), isTrue);
    expect(
      synth.voices.any((v) => v.active && v.midi == 72 && !v.releasing),
      isTrue,
    );

    final samples = synth.render(2048);
    for (final s in samples) {
      expect(s.isFinite, isTrue);
      expect(s.abs(), lessThanOrEqualTo(1.0));
    }
  });

  test('noteOff produces a smooth non-zero release tail that decays to silence',
      () {
    final synth = PianoSynthesis()..sampleRate = kPianoSampleRate;
    synth.noteOn(c4);
    // Let attack complete and sustain briefly.
    synth.render((kPianoAttackSeconds * kPianoSampleRate).ceil() + 200);

    synth.noteOff(c4);
    expect(synth.heldNotes.contains(c4), isFalse);

    final releaseFrames =
        (kPianoReleaseSeconds * kPianoSampleRate).ceil();
    final tail = synth.render(releaseFrames);

    final earlyPeak =
        tail.take(512).map((s) => s.abs()).reduce(math.max);
    expect(earlyPeak, greaterThan(0.01),
        reason: 'release tail should be audible / non-zero early on');

    final mid = tail.sublist(tail.length ~/ 2, tail.length ~/ 2 + 256);
    final midPeak = mid.map((s) => s.abs()).reduce(math.max);
    expect(midPeak, lessThan(earlyPeak),
        reason: 'release should be decaying through the tail');

    // After the full release window the voice is freed → silence.
    final after = synth.render(512);
    expect(after.every((s) => s.abs() < 1e-4), isTrue);
    expect(synth.soundingVoiceCount, 0);
  });

  test('bass notes ring longer than treble notes', () {
    double energyAfter(int midi, int holdSamples) {
      final synth = PianoSynthesis()..sampleRate = kPianoSampleRate;
      synth.noteOn(midi);
      synth.render(holdSamples);
      final window = synth.render(2048);
      return window.map((s) => s * s).reduce((a, b) => a + b);
    }

    // Same hold duration into the decay curve.
    const hold = 44100; // 1 second
    final bass = energyAfter(c2, hold);
    final treble = energyAfter(c6, hold);

    expect(bass, greaterThan(treble * 2),
        reason: 'C2 should retain more energy than C6 after 1s');
    expect(pianoDecaySecondsForMidi(c2),
        greaterThan(pianoDecaySecondsForMidi(c6)));
  });

  test('waveform has harmonic richness beyond a pure sine', () {
    final synth = PianoSynthesis()..sampleRate = kPianoSampleRate;
    synth.noteOn(c4);
    // Past hammer + attack.
    synth.render(3000);

    final f0 = midiToHz(c4);
    final period = (kPianoSampleRate / f0).round();
    final samples = synth.render(period * 8);

    // Project onto fundamental sine/cosine; residual should be significant.
    var sumSin = 0.0;
    var sumCos = 0.0;
    var energy = 0.0;
    for (var i = 0; i < samples.length; i++) {
      final phase = 2 * math.pi * f0 * i / kPianoSampleRate;
      sumSin += samples[i] * math.sin(phase);
      sumCos += samples[i] * math.cos(phase);
      energy += samples[i] * samples[i];
    }
    final n = samples.length.toDouble();
    final a = 2 * sumSin / n;
    final b = 2 * sumCos / n;

    var residual = 0.0;
    for (var i = 0; i < samples.length; i++) {
      final phase = 2 * math.pi * f0 * i / kPianoSampleRate;
      final approx = a * math.sin(phase) + b * math.cos(phase);
      final err = samples[i] - approx;
      residual += err * err;
    }

    expect(energy, greaterThan(0));
    final residualRatio = residual / energy;
    expect(residualRatio, greaterThan(0.08),
        reason: 'additive partials should leave residual vs pure sine fit');
  });

  test('partial frequencies include inharmonic stretch', () {
    final f0 = 440.0;
    final second = pianoPartialHz(f0, 2);
    expect(second, greaterThan(2 * f0));
    // n=1 is also slightly stretched: f0 * sqrt(1 + B).
    expect(
      pianoPartialHz(f0, 1),
      closeTo(f0 * math.sqrt(1.0 + kPianoInharmonicityB), 1e-9),
    );
    expect(pianoPartialHz(f0, 6) / 6, greaterThan(pianoPartialHz(f0, 2) / 2));
  });

  test('retrigger and overlapping notes stay finite', () {
    final synth = PianoSynthesis()..sampleRate = kPianoSampleRate;
    synth.noteOn(c4);
    synth.render(100);
    synth.noteOff(c4);
    synth.render(50);
    synth.noteOn(c4); // retrigger while releasing
    synth.noteOn(e4);
    synth.noteOn(g4);
    final samples = synth.render(4000);
    for (final s in samples) {
      expect(s.isFinite, isTrue);
      expect(s.abs(), lessThanOrEqualTo(1.0));
    }
  });
}
