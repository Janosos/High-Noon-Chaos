#include "flutter_window.h"

#include <flutter/standard_method_codec.h>

#include <algorithm>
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

DWORD VolumeToWaveOutWord(double volume) {
  const double clamped = std::clamp(volume, 0.0, 1.0);
  const DWORD ch = static_cast<DWORD>(clamped * 0xFFFF);
  return (ch & 0xFFFF) | ((ch & 0xFFFF) << 16);
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {
  StopBgm();
}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  RegisterAudioChannel();
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  StopBgm();
  ::PlaySoundW(nullptr, nullptr, 0);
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
          if (!path.empty()) {
            PlaySfxFile(path);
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

void FlutterWindow::PlaySfxFile(const std::string& utf8_path) {
  std::wstring wide = Utf16FromUtf8(utf8_path);
  if (wide.empty()) {
    return;
  }
  active_sfx_path_ = std::move(wide);
  ::PlaySoundW(active_sfx_path_.c_str(), nullptr,
               SND_FILENAME | SND_ASYNC | SND_NODEFAULT);
}

void FlutterWindow::PlayOrUpdateBgm(const std::string& utf8_path,
                                    double volume) {
  if (bgm_wave_out_ != nullptr && current_bgm_path_ == utf8_path) {
    ::waveOutSetVolume(bgm_wave_out_, VolumeToWaveOutWord(volume));
    return;
  }

  const std::wstring wide_path = Utf16FromUtf8(utf8_path);
  if (wide_path.empty()) {
    return;
  }

  std::ifstream file(wide_path, std::ios::binary | std::ios::ate);
  if (!file.is_open()) {
    return;
  }
  const std::streamsize total_size = file.tellg();
  if (total_size <= 44) {
    return;
  }
  file.seekg(0, std::ios::beg);
  std::vector<uint8_t> wav_bytes(static_cast<size_t>(total_size));
  if (!file.read(reinterpret_cast<char*>(wav_bytes.data()), total_size)) {
    return;
  }

  if (std::memcmp(wav_bytes.data(), "RIFF", 4) != 0 ||
      std::memcmp(wav_bytes.data() + 8, "WAVE", 4) != 0) {
    return;
  }

  uint16_t audio_format = 1;
  uint16_t channels = 1;
  uint32_t sample_rate = 22050;
  uint32_t byte_rate = 44100;
  uint16_t block_align = 2;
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
      std::memcpy(&byte_rate, wav_bytes.data() + payload_pos + 8, 4);
      std::memcpy(&block_align, wav_bytes.data() + payload_pos + 12, 2);
      std::memcpy(&bits_per_sample, wav_bytes.data() + payload_pos + 14, 2);
    } else if (std::memcmp(wav_bytes.data() + cursor, "data", 4) == 0 &&
               payload_pos <= wav_bytes.size()) {
      data_offset = payload_pos;
      data_size = std::min<size_t>(chunk_len, wav_bytes.size() - payload_pos);
      break;
    }
    cursor = payload_pos + chunk_len + (chunk_len & 1u);
  }

  if (audio_format != WAVE_FORMAT_PCM || data_size == 0) {
    return;
  }

  StopBgm();

  WAVEFORMATEX wfx{};
  wfx.wFormatTag = WAVE_FORMAT_PCM;
  wfx.nChannels = channels;
  wfx.nSamplesPerSec = sample_rate;
  wfx.nAvgBytesPerSec = byte_rate;
  wfx.nBlockAlign = block_align;
  wfx.wBitsPerSample = bits_per_sample;
  wfx.cbSize = 0;

  if (::waveOutOpen(&bgm_wave_out_, WAVE_MAPPER, &wfx, 0, 0, CALLBACK_NULL) !=
      MMSYSERR_NOERROR) {
    bgm_wave_out_ = nullptr;
    return;
  }

  bgm_pcm_buffer_.assign(wav_bytes.begin() + data_offset,
                         wav_bytes.begin() + data_offset + data_size);

  std::memset(&bgm_wave_hdr_, 0, sizeof(WAVEHDR));
  bgm_wave_hdr_.lpData = reinterpret_cast<LPSTR>(bgm_pcm_buffer_.data());
  bgm_wave_hdr_.dwBufferLength = static_cast<DWORD>(bgm_pcm_buffer_.size());
  bgm_wave_hdr_.dwFlags = WHDR_BEGINLOOP | WHDR_ENDLOOP;
  bgm_wave_hdr_.dwLoops = 0xFFFFFFFF;

  if (::waveOutPrepareHeader(bgm_wave_out_, &bgm_wave_hdr_, sizeof(WAVEHDR)) !=
      MMSYSERR_NOERROR) {
    ::waveOutClose(bgm_wave_out_);
    bgm_wave_out_ = nullptr;
    bgm_pcm_buffer_.clear();
    return;
  }
  bgm_header_prepared_ = true;

  ::waveOutSetVolume(bgm_wave_out_, VolumeToWaveOutWord(volume));
  if (::waveOutWrite(bgm_wave_out_, &bgm_wave_hdr_, sizeof(WAVEHDR)) !=
      MMSYSERR_NOERROR) {
    StopBgm();
    return;
  }
  current_bgm_path_ = utf8_path;
}

void FlutterWindow::StopBgm() {
  if (bgm_wave_out_ != nullptr) {
    ::waveOutReset(bgm_wave_out_);
    if (bgm_header_prepared_) {
      ::waveOutUnprepareHeader(bgm_wave_out_, &bgm_wave_hdr_, sizeof(WAVEHDR));
      bgm_header_prepared_ = false;
    }
    ::waveOutClose(bgm_wave_out_);
    bgm_wave_out_ = nullptr;
  }
  current_bgm_path_.clear();
  bgm_pcm_buffer_.clear();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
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
