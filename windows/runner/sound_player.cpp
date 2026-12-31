#include "sound_player.h"

#include <xaudio2.h>

#include <array>
#include <cstring>

namespace {

// Сколько звуков слышно сразу. Следующий занимает место самого старого.
constexpr size_t kVoices = 8;

// Тишина, после которой движок закрывается.
constexpr UINT kIdleMilliseconds = 20000;

// Все звуки приложения записаны одинаково, см. tool/sounds/taps.py.
constexpr WAVEFORMATEX kFormat = {WAVE_FORMAT_PCM, 1, 48000, 96000, 2, 16, 0};

IXAudio2* engine = nullptr;
std::array<IXAudio2SourceVoice*, kVoices> voices = {};
size_t next_voice = 0;
UINT_PTR idle_timer = 0;

void Close() {
  if (idle_timer != 0) ::KillTimer(nullptr, idle_timer);
  idle_timer = 0;
  voices.fill(nullptr);
  // Вместе с движком уходят и его голоса.
  if (engine != nullptr) engine->Release();
  engine = nullptr;
}

void CALLBACK OnIdle(HWND, UINT, UINT_PTR, DWORD) { Close(); }

// Нет звукового устройства, и играть не на чем: тогда вернётся false.
bool Open() {
  if (engine != nullptr) return true;
  IXAudio2MasteringVoice* output = nullptr;
  if (FAILED(::XAudio2Create(&engine)) ||
      FAILED(engine->CreateMasteringVoice(&output))) {
    Close();
    return false;
  }
  for (auto& voice : voices) {
    if (FAILED(engine->CreateSourceVoice(&voice, &kFormat))) {
      Close();
      return false;
    }
  }
  return true;
}

// Где в файле лежит сам звук.
bool FindSamples(const std::vector<char>& wav, XAUDIO2_BUFFER* buffer) {
  constexpr size_t kChunkHeader = 8;
  size_t at = 12;
  while (at + kChunkHeader <= wav.size()) {
    UINT32 size = 0;
    std::memcpy(&size, wav.data() + at + 4, sizeof(size));
    const size_t body = at + kChunkHeader;
    if (size > wav.size() - body) return false;
    if (std::memcmp(wav.data() + at, "data", 4) == 0) {
      buffer->AudioBytes = size;
      buffer->pAudioData = reinterpret_cast<const BYTE*>(wav.data() + body);
      buffer->Flags = XAUDIO2_END_OF_STREAM;
      return size > 0;
    }
    at = body + size + size % 2;
  }
  return false;
}

}  // namespace

void PlayWave(const std::vector<char>& wav, float volume) {
  XAUDIO2_BUFFER buffer = {};
  if (!FindSamples(wav, &buffer) || !Open()) return;
  IXAudio2SourceVoice* voice = voices[next_voice];
  next_voice = (next_voice + 1) % kVoices;
  voice->Stop();
  voice->FlushSourceBuffers();
  voice->SetVolume(volume);
  if (FAILED(voice->SubmitSourceBuffer(&buffer)) || FAILED(voice->Start())) {
    // Устройство отключили: следующий звук откроет движок заново.
    Close();
    return;
  }
  idle_timer = ::SetTimer(nullptr, idle_timer, kIdleMilliseconds, OnIdle);
}
