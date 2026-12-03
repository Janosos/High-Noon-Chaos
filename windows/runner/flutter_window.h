#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/encodable_value.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>
#include <windows.h>
#include <mmsystem.h>

#include <cstdint>
#include <memory>
#include <string>
#include <vector>

#include "win32_window.h"

// A window that hosts a Flutter view and native WinMM audio channel.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  void RegisterAudioChannel();
  void PlaySfxFile(const std::string& utf8_path);
  void PlayOrUpdateBgm(const std::string& utf8_path, double volume);
  void StopBgm();

  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // Native Windows audio channel & waveOut looping BGM state.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      audio_channel_;
  std::wstring active_sfx_path_;
  std::string current_bgm_path_;
  HWAVEOUT bgm_wave_out_ = nullptr;
  WAVEHDR bgm_wave_hdr_{};
  bool bgm_header_prepared_ = false;
  std::vector<uint8_t> bgm_pcm_buffer_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
