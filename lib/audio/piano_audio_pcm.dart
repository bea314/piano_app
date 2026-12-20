import 'dart:async';

import 'package:flutter_pcm_sound/flutter_pcm_sound.dart';

import 'piano_synthesis.dart';

/// Smaller feed chunks / threshold for snappier note response without starvation.
const _feedThreshold = 2048;
const _feedSize = 1024;

final PianoSynthesis _synth = PianoSynthesis();

Future<void> pcmPianoInit(
  int sampleRate, {
  bool preferIosPlayback = false,
}) async {
  _synth.sampleRate = sampleRate;
  _synth.clear();
  await FlutterPcmSound.setLogLevel(LogLevel.error);
  await FlutterPcmSound.setup(
    sampleRate: sampleRate,
    channelCount: 1,
    iosAudioCategory: preferIosPlayback
        ? IosAudioCategory.playback
        : IosAudioCategory.soloAmbient,
    iosAllowBackgroundAudio: false,
  );
  await FlutterPcmSound.setFeedThreshold(_feedThreshold);
  FlutterPcmSound.setFeedCallback(_onFeed);
}

void pcmPianoStart() {
  FlutterPcmSound.start();
}

void pcmPianoStop() {
  _synth.clear();
  unawaited(FlutterPcmSound.release());
}

void pcmPianoNoteOn(int midi) {
  _synth.noteOn(midi);
}

void pcmPianoNoteOff(int midi) {
  _synth.noteOff(midi);
}

void _onFeed(int remainingFrames) {
  final buffer = PcmArrayInt16.zeros(count: _feedSize);
  for (var i = 0; i < buffer.count; i++) {
    final s = _synth.nextSampleFloat();
    buffer[i] = (s * 32767).round().clamp(-32768, 32767);
  }
  unawaited(FlutterPcmSound.feed(buffer));
}
