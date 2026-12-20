#include <android/log.h>
#include "piano_engine.h"
#include "android_audio.h"
#include <mutex>
#include <cmath>
#include <atomic>
#include <algorithm>
#include <cstdint>

namespace {

constexpr int kVoiceCount = 32;
constexpr int kHarmonicCount = 6;
constexpr float kNoteAmplitude = 0.22f;
constexpr float kInharmonicityB = 0.00018f;
constexpr float kSoftClipDrive = 1.15f;
constexpr float kAttackSeconds = 0.0035f;
constexpr float kReleaseSeconds = 0.24f;
constexpr float kHammerSeconds = 0.010f;

constexpr float kHarmonicWeights[kHarmonicCount] = {
    1.0f, 0.52f, 0.32f, 0.20f, 0.12f, 0.07f,
};

struct PianoVoice {
    bool active = false;
    int midi = 0;
    double ageSamples = 0.0;
    bool releasing = false;
    double releaseSamples = 0.0;
    float envelope = 0.0f;
    float hammerEnv = 0.0f;
    int ageOrder = 0;
    double phases[kHarmonicCount] = {};
    double detunePhases[kHarmonicCount] = {};
    float harmonicEnvs[kHarmonicCount] = {};
    uint32_t noiseState = 1;
};

std::atomic<bool> running{false};
int s_sampleRate = 44100;
std::mutex notesMutex;
PianoVoice voices[kVoiceCount];
int noteAgeCounter = 0;
uint32_t noiseSeed = 0xA5A5F00Du;

double midiToHz(int midi) {
    return 440.0 * std::pow(2.0, (midi - 69) / 12.0);
}

float decaySecondsForMidi(int midi) {
    const float t = std::clamp((midi - 21) / 87.0f, 0.0f, 1.0f);
    const float d = 6.5f * std::pow(1.0f - 0.92f * t, 1.35f);
    return std::clamp(d, 0.35f, 6.5f);
}

double partialHz(double f0, int harmonic) {
    const double n = static_cast<double>(harmonic);
    return n * f0 * std::sqrt(1.0 + kInharmonicityB * n * n);
}

void resetVoice(PianoVoice& v) {
    v = PianoVoice{};
    v.noiseState = 1;
}

PianoVoice& stealVoice() {
    PianoVoice* best = nullptr;
    for (int i = 0; i < kVoiceCount; ++i) {
        PianoVoice& v = voices[i];
        if (!v.active) continue;
        if (best == nullptr) {
            best = &v;
            continue;
        }
        const bool preferRelease = v.releasing && !best->releasing;
        const bool quieter = v.envelope < best->envelope - 1e-6f;
        const bool sameEnvOlder =
            std::fabs(v.envelope - best->envelope) <= 1e-6f &&
            v.ageOrder < best->ageOrder;
        if (preferRelease || quieter || sameEnvOlder) {
            best = &v;
        }
    }
    return best != nullptr ? *best : voices[0];
}

void startVoice(PianoVoice& v, int midi, bool retrigger) {
    const float keepEnv = retrigger ? std::clamp(v.envelope, 0.0f, 1.0f) : 0.0f;
    v.active = true;
    v.midi = midi;
    v.ageSamples = 0.0;
    v.releasing = false;
    v.releaseSamples = 0.0;
    v.envelope = keepEnv;
    v.hammerEnv = 1.0f;
    v.ageOrder = ++noteAgeCounter;
    noiseSeed = (noiseSeed * 1664525u + 1013904223u) & 0x7fffffffu;
    v.noiseState = noiseSeed == 0 ? 1u : noiseSeed;

    if (!retrigger) {
        for (int i = 0; i < kHarmonicCount; ++i) {
            v.phases[i] = 0.0;
            v.detunePhases[i] = 0.0;
            v.harmonicEnvs[i] = 1.0f;
        }
    } else {
        for (int i = 0; i < kHarmonicCount; ++i) {
            v.harmonicEnvs[i] = std::max(v.harmonicEnvs[i], 0.35f);
        }
    }
}

float nextSampleUnlocked() {
    float mix = 0.0f;
    int activeCount = 0;

    const double sr = static_cast<double>(s_sampleRate);
    const double attackSamples = std::max(1.0, kAttackSeconds * sr);
    const double releaseSamplesTotal = std::max(1.0, kReleaseSeconds * sr);
    const double hammerSamples = std::max(1.0, kHammerSeconds * sr);
    const double twoPi = 2.0 * M_PI;
    const double detuneRatio = std::pow(2.0, 0.05 / 12.0);

    for (int i = 0; i < kVoiceCount; ++i) {
        PianoVoice& v = voices[i];
        if (!v.active) continue;

        const double f0 = midiToHz(v.midi);
        const double decaySec = decaySecondsForMidi(v.midi);
        const double decaySamples = std::max(1.0, decaySec * sr);

        if (v.releasing) {
            v.releaseSamples += 1.0;
            v.envelope *= static_cast<float>(
                std::exp(-1.0 / (releaseSamplesTotal * 0.42)));
            if (v.releaseSamples >= releaseSamplesTotal || v.envelope < 1e-5f) {
                resetVoice(v);
                continue;
            }
        } else if (v.ageSamples < attackSamples) {
            v.envelope = std::min(1.0f, v.envelope + static_cast<float>(1.0 / attackSamples));
        } else {
            v.envelope *= static_cast<float>(std::exp(-1.0 / decaySamples));
            if (v.envelope < 1e-5f) {
                resetVoice(v);
                continue;
            }
        }

        v.ageSamples += 1.0;
        ++activeCount;

        for (int h = 0; h < kHarmonicCount; ++h) {
            const double harmDecay = decaySamples / (1.0 + 0.85 * h);
            v.harmonicEnvs[h] *= static_cast<float>(std::exp(-1.0 / harmDecay));
        }

        float tone = 0.0f;
        for (int h = 0; h < kHarmonicCount; ++h) {
            const double partial = partialHz(f0, h + 1);
            const float w = kHarmonicWeights[h] * v.harmonicEnvs[h];
            tone += w * static_cast<float>(std::sin(v.phases[h]));
            if (h < 4) {
                tone += 0.22f * w * static_cast<float>(std::sin(v.detunePhases[h]));
                v.detunePhases[h] += twoPi * partial * detuneRatio / sr;
                if (v.detunePhases[h] > twoPi) {
                    v.detunePhases[h] -= twoPi;
                }
            }
            v.phases[h] += twoPi * partial / sr;
            if (v.phases[h] > twoPi) {
                v.phases[h] -= twoPi;
            }
        }

        float hammer = 0.0f;
        if (v.ageSamples <= hammerSamples + 1.0) {
            v.hammerEnv = static_cast<float>(
                std::clamp(1.0 - (v.ageSamples / hammerSamples), 0.0, 1.0));
            v.noiseState = v.noiseState * 1103515245u + 12345u;
            const float noise =
                (static_cast<float>(v.noiseState & 0x7fffffffu) / 1073741824.0f) - 1.0f;
            const float bright = static_cast<float>(
                std::sin(v.phases[kHarmonicCount - 1]) *
                std::sin(v.phases[kHarmonicCount - 2]));
            hammer = (0.55f * noise + 0.45f * bright) * v.hammerEnv * v.hammerEnv;
        } else {
            v.hammerEnv = 0.0f;
        }

        mix += kNoteAmplitude * v.envelope * (tone + 0.85f * hammer);
    }

    if (activeCount == 0) {
        return 0.0f;
    }

    const float headroom = 1.0f / (1.0f + 0.12f * static_cast<float>(activeCount - 1));
    const float driven = mix * headroom * kSoftClipDrive;
    const float out = std::tanh(driven);
    if (!std::isfinite(out)) {
        return 0.0f;
    }
    return out;
}

}  // namespace

float nextSample() {
    std::lock_guard<std::mutex> lock(notesMutex);
    return nextSampleUnlocked();
}

void piano_init(int sampleRate) {
    s_sampleRate = sampleRate;
    {
        std::lock_guard<std::mutex> lock(notesMutex);
        noteAgeCounter = 0;
        for (int i = 0; i < kVoiceCount; ++i) {
            resetVoice(voices[i]);
        }
    }
    android_audio_set_callback(nextSample);
    android_audio_init(sampleRate);
}

void piano_start() {
    running = true;
    android_audio_start();
}

void piano_stop() {
    running = false;
    android_audio_stop();
    std::lock_guard<std::mutex> lock(notesMutex);
    for (int i = 0; i < kVoiceCount; ++i) {
        resetVoice(voices[i]);
    }
}

void piano_note_on(int midi) {
    __android_log_print(ANDROID_LOG_INFO, "PianoApp", "note_on: %d", midi);
    std::lock_guard<std::mutex> lock(notesMutex);

    for (int i = 0; i < kVoiceCount; ++i) {
        if (voices[i].active && voices[i].midi == midi) {
            startVoice(voices[i], midi, true);
            return;
        }
    }

    PianoVoice* free = nullptr;
    for (int i = 0; i < kVoiceCount; ++i) {
        if (!voices[i].active) {
            free = &voices[i];
            break;
        }
    }
    if (free == nullptr) {
        free = &stealVoice();
    }
    startVoice(*free, midi, false);
}

void piano_note_off(int midi) {
    std::lock_guard<std::mutex> lock(notesMutex);
    for (int i = 0; i < kVoiceCount; ++i) {
        PianoVoice& v = voices[i];
        if (v.active && v.midi == midi && !v.releasing) {
            v.releasing = true;
            v.releaseSamples = 0.0;
        }
    }
}
