#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>
#include <windows.h>
#include <mmsystem.h>

#include <array>
#include <atomic>
#include <cstdint>
#include <memory>
#include <string>
#include <thread>
#include <unordered_map>
#include <vector>

#include "win32_window.h"

struct DecodedPcmClip {
  uint16_t channels = 1;
  uint32_t sample_rate = 22050;
  std::vector<int16_t> samples;
};

struct SfxVoiceSlot {
  HWAVEOUT handle = nullptr;
  WAVEHDR header{};
  bool prepared = false;
  uint32_t opened_rate = 0;
  uint16_t opened_channels = 0;
  uint64_t play_serial = 0;
  std::vector<int16_t> pcm_buffer;
};

// A window that hosts a Flutter view and native polyphonic WinMM + Media
// Foundation audio engine (`.m4a` + `.wav` BGM streamer & 6-voice SFX pool).
class FlutterWindow : public Win32Window {
 public:
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  static constexpr size_t kMaxSfxVoices = 6;

  void RegisterAudioChannel();
  const DecodedPcmClip* LoadOrGetCachedClip(const std::string& utf8_path);
  void PlaySfxFile(const std::string& utf8_path, double volume);
  void StopAllSfx();
  void PlayOrUpdateBgm(const std::string& utf8_path, double volume);
  void StopBgm();
  void RunBgmStreamThread(const DecodedPcmClip* clip);

  flutter::DartProject project_;
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      audio_channel_;
  bool mf_initialized_ = false;

  std::unordered_map<std::string, std::unique_ptr<DecodedPcmClip>> pcm_cache_;
  std::array<SfxVoiceSlot, kMaxSfxVoices> sfx_voices_{};
  uint64_t next_sfx_serial_ = 1;

  std::string current_bgm_path_;
  std::atomic<bool> bgm_running_{false};
  std::atomic<float> bgm_target_gain_{0.5f};
  HANDLE bgm_wake_event_ = nullptr;
  std::thread bgm_thread_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
