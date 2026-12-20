import 'dart:js_interop';

import 'package:web/web.dart';

import 'piano_audio_common.dart';
import 'piano_synthesis.dart';

/// Smaller ScriptProcessor buffer for lower latency (Safari/Chrome/iOS Web).
/// 1024 frames ≈ 23 ms at 44.1 kHz — reliable fallback without AudioWorklet.
const _scriptBufferSize = 1024;

AudioContext? _ctx;
ScriptProcessorNode? _processor;
final PianoSynthesis _synth = PianoSynthesis();

PianoAudioBackend get pianoAudioBackend => PianoAudioBackend.webAudio;

String get pianoAudioBackendLabel => labelForBackend(pianoAudioBackend);

Future<void> pianoInit(int sampleRate) async {
  _synth.sampleRate = sampleRate == 0 ? kPianoSampleRate : sampleRate;
  _synth.clear();
  _ctx = AudioContext();
}

void pianoStart() {
  final ctx = _ctx;
  if (ctx == null) return;

  _processor?.disconnect();
  _processor = ctx.createScriptProcessor(_scriptBufferSize, 0, 1);
  _processor!.onaudioprocess = ((Event event) {
    final output =
        (event as AudioProcessingEvent).outputBuffer.getChannelData(0).toDart;
    for (var i = 0; i < output.length; i++) {
      output[i] = _synth.nextSampleFloat();
    }
  }).toJS;
  _processor!.connect(ctx.destination);
  ctx.resume();
}

void pianoStop() {
  _synth.clear();
  _processor?.disconnect();
  _processor = null;
  _ctx?.close();
  _ctx = null;
}

void _ensureRunning() {
  _ctx?.resume();
}

void pianoNoteOn(int midi) {
  _ensureRunning();
  _synth.noteOn(midi);
}

void pianoNoteOff(int midi) {
  _synth.noteOff(midi);
}
