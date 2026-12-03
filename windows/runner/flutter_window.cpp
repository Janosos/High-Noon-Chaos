#include "flutter_window.h"

#include <flutter/standard_method_codec.h>
#include <mfapi.h>
#include <mfidl.h>
#include <mfreadwrite.h>

#include <algorithm>
#include <cmath>
#include <cstring>
#include <fstream>
#include <optional>

#include "flutter/generated_plugin_registrant.h"

namespace {

std::wstring Utf16FromUtf8(const std::string& utf8) {
  if (utf8.empty()) {
    return std::wstring();
  }
  const int target_len = ::MultiByteToWideChar(
      CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()), nullptr, 0);
  if (target_len <= 0) {
    return std::wstring();
  }
  std::wstring wide(static_cast<size_t>(target_len), L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()),
                        wide.data(), target_len);
  return wide;
}

std::unique_ptr<DecodedPcmClip> DecodeRiffWav(
    const std::vector<uint8_t>& wav_bytes) {
  if (wav_bytes.size() <= 44 ||
      std::memcmp(wav_bytes.data(), "RIFF", 4) != 0 ||
      std::memcmp(wav_bytes.data() + 8, "WAVE", 4) != 0) {
    return nullptr;
  }

  uint16_t audio_format = 1;
  uint16_t channels = 1;
  uint32_t sample_rate = 22050;
  uint16_t bits_per_sample = 16;
  size_t data_offset = 44;
  size_t data_size = wav_bytes.size() - 44;

  size_t cursor = 12;
  while (cursor + 8 <= wav_bytes.size()) {
    uint32_t chunk_len = 0;
    std::memcpy(&chunk_len, wav_bytes.data() + cursor + 4, sizeof(uint32_t));
    const size_t payload_pos = cursor + 8;
    if (std::memcmp(wav_bytes.data() + cursor, "fmt ", 4) == 0 &&
        chunk_len >= 16 && payload_pos + 16 <= wav_bytes.size()) {
      std::memcpy(&audio_format, wav_bytes.data() + payload_pos, 2);
      std::memcpy(&channels, wav_bytes.data() + payload_pos + 2, 2);
      std::memcpy(&sample_rate, wav_bytes.data() + payload_pos + 4, 4);
      std::memcpy(&bits_per_sample, wav_bytes.data() + payload_pos + 14, 2);
    } else if (std::memcmp(wav_bytes.data() + cursor, "data", 4) == 0 &&
               payload_pos <= wav_bytes.size()) {
      data_offset = payload_pos;
      data_size = std::min<size_t>(chunk_len, wav_bytes.size() - payload_pos);
      break;
    }
    cursor = payload_pos + chunk_len + (chunk_len & 1u);
  }

  if (audio_format != WAVE_FORMAT_PCM || bits_per_sample != 16 ||
      channels == 0 || data_size < 2) {
    return nullptr;
  }

  auto clip = std::make_unique<DecodedPcmClip>();
  clip->channels = channels;
  clip->sample_rate = sample_rate;
  const size_t sample_count = data_size / sizeof(int16_t);
  clip->samples.resize(sample_count);
  std::memcpy(clip->samples.data(), wav_bytes.data() + data_offset,
              sample_count * sizeof(int16_t));
  return clip;
}

// Decodes compressed audio (e.g. `.m4a` AAC) purely on CPU into 16-bit PCM
// via Windows Media Foundation SourceReader without touching GPU/video paths.
std::unique_ptr<DecodedPcmClip> DecodeWithMediaFoundation(
    const std::wstring& wide_path) {
  IMFSourceReader* reader = nullptr;
  HRESULT hr =
      ::MFCreateSourceReaderFromURL(wide_path.c_str(), nullptr, &reader);
  if (FAILED(hr) || !reader) {
    return nullptr;
  }

  reader->SetStreamSelection(
      static_cast<DWORD>(MF_SOURCE_READER_ALL_STREAMS), FALSE);
  hr = reader->SetStreamSelection(
      static_cast<DWORD>(MF_SOURCE_READER_FIRST_AUDIO_STREAM), TRUE);
  if (FAILED(hr)) {
    reader->Release();
    return nullptr;
  }

  IMFMediaType* pcm_type = nullptr;
  hr = ::MFCreateMediaType(&pcm_type);
  if (FAILED(hr) || !pcm_type) {
    reader->Release();
    return nullptr;
  }
  pcm_type->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Audio);
  pcm_type->SetGUID(MF_MT_SUBTYPE, MFAudioFormat_PCM);
  pcm_type->SetUINT32(MF_MT_AUDIO_BITS_PER_SAMPLE, 16);

  hr = reader->SetCurrentMediaType(
      static_cast<DWORD>(MF_SOURCE_READER_FIRST_AUDIO_STREAM), nullptr,
      pcm_type);
  pcm_type->Release();
  if (FAILED(hr)) {
    reader->Release();
    return nullptr;
  }

  IMFMediaType* actual_type = nullptr;
  hr = reader->GetCurrentMediaType(
      static_cast<DWORD>(MF_SOURCE_READER_FIRST_AUDIO_STREAM), &actual_type);
  if (FAILED(hr) || !actual_type) {
    reader->Release();
    return nullptr;
  }

  UINT32 channels = 2;
  UINT32 sample_rate = 44100;
  actual_type->GetUINT32(MF_MT_AUDIO_NUM_CHANNELS, &channels);
  actual_type->GetUINT32(MF_MT_AUDIO_SAMPLES_PER_SECOND, &sample_rate);
  actual_type->Release();

  auto clip = std::make_unique<DecodedPcmClip>();
  clip->channels = static_cast<uint16_t>(std::clamp<UINT32>(channels, 1, 2));
  clip->sample_rate = std::clamp<UINT32>(sample_rate, 8000, 96000);

  while (true) {
    DWORD flags = 0;
    IMFSample* sample = nullptr;
    hr = reader->ReadSample(
        static_cast<DWORD>(MF_SOURCE_READER_FIRST_AUDIO_STREAM), 0, nullptr,
        &flags, nullptr, &sample);
    if (FAILED(hr) || (flags & MF_SOURCE_READERF_ENDOFSTREAM)) {
      if (sample) sample->Release();
      break;
    }
    if (!sample) {
      continue;
    }
    IMFMediaBuffer* media_buf = nullptr;
    if (SUCCEEDED(sample->ConvertToContiguousBuffer(&media_buf)) && media_buf) {
      BYTE* raw_ptr = nullptr;
      DWORD cur_len = 0;
      if (SUCCEEDED(media_buf->Lock(&raw_ptr, nullptr, &cur_len)) && raw_ptr &&
          cur_len >= 2) {
        const size_t n16 = cur_len / sizeof(int16_t);
        const size_t prev = clip->samples.size();
        clip->samples.resize(prev + n16);
        std::memcpy(clip->samples.data() + prev, raw_ptr, n16 * sizeof(int16_t));
        media_buf->Unlock();
      }
      media_buf->Release();
    }
    sample->Release();
  }

  reader->Release();
  if (clip->samples.empty()) {
    return nullptr;
  }
  return clip;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {
  StopBgm();
  StopAllSfx();
  if (bgm_wake_event_ != nullptr) {
    ::CloseHandle(bgm_wake_event_);
    bgm_wake_event_ = nullptr;
  }
  if (mf_initialized_) {
    ::MFShutdown();
    mf_initialized_ = false;
  }
}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  if (!mf_initialized_) {
    if (SUCCEEDED(::MFStartup(MF_VERSION, MFSTARTUP_LITE))) {
      mf_initialized_ = true;
    }
  }
  if (bgm_wake_event_ == nullptr) {
    bgm_wake_event_ = ::CreateEventW(nullptr, FALSE, FALSE, nullptr);
  }

  RECT frame = GetClientArea();

  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  RegisterAudioChannel();
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  StopBgm();
  StopAllSfx();
  audio_channel_.reset();

  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

void FlutterWindow::RegisterAudioChannel() {
  audio_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "com.highnoonchaos/audio",
          &flutter::StandardMethodCodec::GetInstance());

  audio_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        const auto& method = call.method_name();
        const auto* args =
            std::get_if<flutter::EncodableMap>(call.arguments());

        auto get_string = [&](const char* key) -> std::string {
          if (!args) return {};
          auto it = args->find(flutter::EncodableValue(key));
          if (it == args->end()) return {};
          if (const auto* s = std::get_if<std::string>(&it->second)) {
            return *s;
          }
          return {};
        };

        auto get_double = [&](const char* key, double fallback) -> double {
          if (!args) return fallback;
          auto it = args->find(flutter::EncodableValue(key));
          if (it == args->end()) return fallback;
          if (const auto* d = std::get_if<double>(&it->second)) {
            return *d;
          }
          if (const auto* i = std::get_if<int32_t>(&it->second)) {
            return static_cast<double>(*i);
          }
          if (const auto* i64 = std::get_if<int64_t>(&it->second)) {
            return static_cast<double>(*i64);
          }
          return fallback;
        };

        if (method == "playSfx") {
          const std::string path = get_string("path");
          const double volume = get_double("volume", 0.8);
          if (!path.empty() && volume > 0.005) {
            PlaySfxFile(path, volume);
          }
          result->Success();
          return;
        }
        if (method == "setMusic") {
          const std::string path = get_string("path");
          const double volume = get_double("volume", 0.5);
          if (path.empty() || volume <= 0.005) {
            StopBgm();
          } else {
            PlayOrUpdateBgm(path, volume);
          }
          result->Success();
          return;
        }
        if (method == "stopMusic") {
          StopBgm();
          result->Success();
          return;
        }
        if (method == "vibrate") {
          result->Success();
          return;
        }
        result->NotImplemented();
      });
}

const DecodedPcmClip* FlutterWindow::LoadOrGetCachedClip(
    const std::string& utf8_path) {
  auto found = pcm_cache_.find(utf8_path);
  if (found != pcm_cache_.end()) {
    return found->second.get();
  }

  const std::wstring wide_path = Utf16FromUtf8(utf8_path);
  if (wide_path.empty()) {
    return nullptr;
  }

  std::unique_ptr<DecodedPcmClip> decoded;
  {
    std::ifstream file(wide_path, std::ios::binary | std::ios::ate);
    if (file.is_open()) {
      const std::streamsize sz = file.tellg();
      if (sz > 44) {
        file.seekg(0, std::ios::beg);
        std::vector<uint8_t> bytes(static_cast<size_t>(sz));
        if (file.read(reinterpret_cast<char*>(bytes.data()), sz)) {
          decoded = DecodeRiffWav(bytes);
        }
      }
    }
  }

  if (!decoded && mf_initialized_) {
    decoded = DecodeWithMediaFoundation(wide_path);
  }
  if (!decoded || decoded->samples.empty()) {
    return nullptr;
  }

  const DecodedPcmClip* raw_ptr = decoded.get();
  pcm_cache_.emplace(utf8_path, std::move(decoded));
  return raw_ptr;
}

void FlutterWindow::PlaySfxFile(const std::string& utf8_path, double volume) {
  const DecodedPcmClip* clip = LoadOrGetCachedClip(utf8_path);
  if (!clip || clip->samples.empty()) {
    return;
  }

  // Pick a free voice slot (or steal the oldest playing slot if all 6 are busy).
  size_t chosen_idx = 0;
  bool found_free = false;
  uint64_t oldest_serial = UINT64_MAX;
  for (size_t i = 0; i < kMaxSfxVoices; ++i) {
    auto& slot = sfx_voices_[i];
    if (slot.handle == nullptr || !slot.prepared ||
        (slot.header.dwFlags & WHDR_DONE) != 0) {
      chosen_idx = i;
      found_free = true;
      break;
    }
    if (slot.play_serial < oldest_serial) {
      oldest_serial = slot.play_serial;
      chosen_idx = i;
    }
  }

  auto& voice = sfx_voices_[chosen_idx];
  if (voice.handle != nullptr &&
      (voice.opened_rate != clip->sample_rate ||
       voice.opened_channels != clip->channels)) {
    ::waveOutReset(voice.handle);
    if (voice.prepared) {
      ::waveOutUnprepareHeader(voice.handle, &voice.header, sizeof(WAVEHDR));
      voice.prepared = false;
    }
    ::waveOutClose(voice.handle);
    voice.handle = nullptr;
  }

  if (voice.handle == nullptr) {
    WAVEFORMATEX wfx{};
    wfx.wFormatTag = WAVE_FORMAT_PCM;
    wfx.nChannels = clip->channels;
    wfx.nSamplesPerSec = clip->sample_rate;
    wfx.wBitsPerSample = 16;
    wfx.nBlockAlign = static_cast<WORD>(clip->channels * sizeof(int16_t));
    wfx.nAvgBytesPerSec = clip->sample_rate * wfx.nBlockAlign;
    wfx.cbSize = 0;

    if (::waveOutOpen(&voice.handle, WAVE_MAPPER, &wfx, 0, 0, CALLBACK_NULL) !=
        MMSYSERR_NOERROR) {
      voice.handle = nullptr;
      return;
    }
    voice.opened_rate = clip->sample_rate;
    voice.opened_channels = clip->channels;
  } else {
    if (!found_free) {
      ::waveOutReset(voice.handle);
    }
    if (voice.prepared) {
      ::waveOutUnprepareHeader(voice.handle, &voice.header, sizeof(WAVEHDR));
      voice.prepared = false;
    }
  }

  const float gain = static_cast<float>(std::clamp(volume, 0.0, 1.0));
  const size_t n = clip->samples.size();
  voice.pcm_buffer.resize(n);
  const int16_t* src = clip->samples.data();
  int16_t* dst = voice.pcm_buffer.data();
  for (size_t i = 0; i < n; ++i) {
    const float v = static_cast<float>(src[i]) * gain;
    dst[i] = static_cast<int16_t>(std::clamp(v, -32767.0f, 32767.0f));
  }

  std::memset(&voice.header, 0, sizeof(WAVEHDR));
  voice.header.lpData = reinterpret_cast<LPSTR>(voice.pcm_buffer.data());
  voice.header.dwBufferLength =
      static_cast<DWORD>(voice.pcm_buffer.size() * sizeof(int16_t));

  if (::waveOutPrepareHeader(voice.handle, &voice.header, sizeof(WAVEHDR)) !=
      MMSYSERR_NOERROR) {
    return;
  }
  voice.prepared = true;
  voice.play_serial = next_sfx_serial_++;
  ::waveOutWrite(voice.handle, &voice.header, sizeof(WAVEHDR));
}

void FlutterWindow::StopAllSfx() {
  for (auto& voice : sfx_voices_) {
    if (voice.handle != nullptr) {
      ::waveOutReset(voice.handle);
      if (voice.prepared) {
        ::waveOutUnprepareHeader(voice.handle, &voice.header, sizeof(WAVEHDR));
        voice.prepared = false;
      }
      ::waveOutClose(voice.handle);
      voice.handle = nullptr;
    }
    voice.pcm_buffer.clear();
  }
}

void FlutterWindow::PlayOrUpdateBgm(const std::string& utf8_path,
                                    double volume) {
  const float clamped_gain = static_cast<float>(std::clamp(volume, 0.0, 1.0));
  bgm_target_gain_.store(clamped_gain, std::memory_order_relaxed);

  // Instant zero-glitch volume update (e.g. Level-Up concentration ducking!)
  if (bgm_running_.load(std::memory_order_acquire) &&
      current_bgm_path_ == utf8_path) {
    return;
  }

  const DecodedPcmClip* clip = LoadOrGetCachedClip(utf8_path);
  if (!clip || clip->samples.empty()) {
    return;
  }

  StopBgm();
  current_bgm_path_ = utf8_path;
  bgm_target_gain_.store(clamped_gain, std::memory_order_relaxed);
  bgm_running_.store(true, std::memory_order_release);
  bgm_thread_ = std::thread(&FlutterWindow::RunBgmStreamThread, this, clip);
}

void FlutterWindow::RunBgmStreamThread(const DecodedPcmClip* clip) {
  WAVEFORMATEX wfx{};
  wfx.wFormatTag = WAVE_FORMAT_PCM;
  wfx.nChannels = clip->channels;
  wfx.nSamplesPerSec = clip->sample_rate;
  wfx.wBitsPerSample = 16;
  wfx.nBlockAlign = static_cast<WORD>(clip->channels * sizeof(int16_t));
  wfx.nAvgBytesPerSec = clip->sample_rate * wfx.nBlockAlign;
  wfx.cbSize = 0;

  HWAVEOUT hwo = nullptr;
  if (::waveOutOpen(&hwo, WAVE_MAPPER, &wfx,
                    reinterpret_cast<DWORD_PTR>(bgm_wake_event_), 0,
                    CALLBACK_EVENT) != MMSYSERR_NOERROR ||
      hwo == nullptr) {
    bgm_running_.store(false, std::memory_order_release);
    return;
  }

  constexpr size_t kNumBlocks = 3;
  const size_t block_samples =
      std::max<size_t>(2048, (clip->sample_rate / 18) * clip->channels);
  std::array<std::vector<int16_t>, kNumBlocks> buffers;
  std::array<WAVEHDR, kNumBlocks> headers{};

  size_t cursor = 0;
  const size_t total_samples = clip->samples.size();
  float smooth_gain = bgm_target_gain_.load(std::memory_order_relaxed);

  auto fill_and_queue = [&](size_t idx) -> bool {
    auto& buf = buffers[idx];
    auto& hdr = headers[idx];
    const float target = bgm_target_gain_.load(std::memory_order_relaxed);
    for (size_t i = 0; i < block_samples; ++i) {
      smooth_gain += (target - smooth_gain) * 0.0025f;
      const float sample =
          static_cast<float>(clip->samples[cursor]) * smooth_gain;
      buf[i] = static_cast<int16_t>(std::clamp(sample, -32767.0f, 32767.0f));
      cursor += 1;
      if (cursor >= total_samples) {
        cursor = 0;
      }
    }
    hdr.dwFlags &= ~WHDR_DONE;
    return ::waveOutWrite(hwo, &hdr, sizeof(WAVEHDR)) == MMSYSERR_NOERROR;
  };

  for (size_t b = 0; b < kNumBlocks; ++b) {
    buffers[b].resize(block_samples);
    std::memset(&headers[b], 0, sizeof(WAVEHDR));
    headers[b].lpData = reinterpret_cast<LPSTR>(buffers[b].data());
    headers[b].dwBufferLength =
        static_cast<DWORD>(block_samples * sizeof(int16_t));
    ::waveOutPrepareHeader(hwo, &headers[b], sizeof(WAVEHDR));
    fill_and_queue(b);
  }

  while (bgm_running_.load(std::memory_order_acquire)) {
    ::WaitForSingleObject(bgm_wake_event_, 45);
    if (!bgm_running_.load(std::memory_order_acquire)) {
      break;
    }
    for (size_t b = 0; b < kNumBlocks; ++b) {
      if ((headers[b].dwFlags & WHDR_DONE) != 0) {
        fill_and_queue(b);
      }
    }
  }

  ::waveOutReset(hwo);
  for (size_t b = 0; b < kNumBlocks; ++b) {
    ::waveOutUnprepareHeader(hwo, &headers[b], sizeof(WAVEHDR));
  }
  ::waveOutClose(hwo);
}

void FlutterWindow::StopBgm() {
  bgm_running_.store(false, std::memory_order_release);
  if (bgm_wake_event_ != nullptr) {
    ::SetEvent(bgm_wake_event_);
  }
  if (bgm_thread_.joinable()) {
    bgm_thread_.join();
  }
  current_bgm_path_.clear();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      if (flutter_controller_ && flutter_controller_->engine()) {
        flutter_controller_->engine()->ReloadSystemFonts();
      }
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
