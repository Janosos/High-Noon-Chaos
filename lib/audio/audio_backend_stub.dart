import 'audio_synthesizer.dart';

/// Platform-neutral interface implemented by Web (`dart:js_interop` WebAudio +
/// `navigator.vibrate`) and Native IO (`dart:ffi` Windows `winmm` + Flutter
/// `HapticFeedback`).
abstract class AudioPlatformBackend {
  void playSfx(WesternSfxCue cue, double volume);
  void setMusic(WesternMusicTrack track, double volume);
  void updateMusicVolume(double volume);
  void stopMusic();
  void vibrate(int durationMs);
}

AudioPlatformBackend createAudioPlatformBackend() => _NoopAudioBackend();

class _NoopAudioBackend implements AudioPlatformBackend {
  @override
  void playSfx(WesternSfxCue cue, double volume) {}

  @override
  void setMusic(WesternMusicTrack track, double volume) {}

  @override
  void updateMusicVolume(double volume) {}

  @override
  void stopMusic() {}

  @override
  void vibrate(int durationMs) {}
}
