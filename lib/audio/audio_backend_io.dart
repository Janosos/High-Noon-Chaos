import 'dart:io';

import 'package:flutter/services.dart';

import 'audio_backend_stub.dart';
import 'audio_synthesizer.dart';

export 'audio_backend_stub.dart' show AudioPlatformBackend;

AudioPlatformBackend createAudioPlatformBackend() => _IoAudioBackend();

/// Native Desktop & Mobile Audio + Haptics backend:
/// - On Windows: uses `MethodChannel('com.highnoonchaos/audio')` backed by
///   native `waveOutOpen` looping PCM BGM + `PlaySoundW` async WAV SFX in
///   `windows/runner/flutter_window.cpp` (zero DirectShow `mpegvideo` / D3D11
///   conflicts and zero raw FFI pointer lifetimes).
/// - On Android: uses `MethodChannel('com.highnoonchaos/audio')` backed by
///   native `MediaPlayer` + `Vibrator` in `MainActivity.kt`.
/// - On iOS / other: triggers native `HapticFeedback` + `SystemSound`.
class _IoAudioBackend implements AudioPlatformBackend {
  static const MethodChannel _nativeAudioChannel = MethodChannel(
    'com.highnoonchaos/audio',
  );

  bool _tempDirInitialized = false;
  Directory? _tempAudioDir;
  final Map<String, String> _writtenWavPaths = <String, String>{};
  WesternMusicTrack _currentMusicTrack = WesternMusicTrack.none;

  void _ensureTempAudioDir() {
    if (_tempDirInitialized) {
      return;
    }
    _tempDirInitialized = true;
    try {
      final dir = Directory(
        '${Directory.systemTemp.path}${Platform.pathSeparator}high_noon_chaos_audio',
      );
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      _tempAudioDir = dir;
    } catch (_) {}
  }

  String? _ensureSfxWavFile(WesternSfxCue cue, int volStep) {
    _ensureTempAudioDir();
    final dir = _tempAudioDir;
    if (dir == null) {
      return null;
    }
    final key = 'sfx_${cue.name}_$volStep';
    final existing = _writtenWavPaths[key];
    if (existing != null) {
      return existing;
    }
    try {
      final path = '${dir.path}${Platform.pathSeparator}$key.wav';
      final file = File(path);
      if (!file.existsSync()) {
        final bytes = WesternAudioSynthesizer.wavForSfx(
          cue,
          volume: (volStep / 5.0).clamp(0.0, 1.0),
        );
        file.writeAsBytesSync(bytes, flush: false);
      }
      _writtenWavPaths[key] = path;
      return path;
    } catch (_) {
      return null;
    }
  }

  String? _ensureMusicWavFile(WesternMusicTrack track, int volStep) {
    _ensureTempAudioDir();
    final dir = _tempAudioDir;
    if (dir == null || track == WesternMusicTrack.none) {
      return null;
    }
    final key = 'bgm_${track.name}_$volStep';
    final existing = _writtenWavPaths[key];
    if (existing != null) {
      return existing;
    }
    try {
      final path = '${dir.path}${Platform.pathSeparator}$key.wav';
      final file = File(path);
      if (!file.existsSync()) {
        final bytes = WesternAudioSynthesizer.wavForMusic(
          track,
          volume: ((volStep / 5.0) * 0.55).clamp(0.0, 1.0),
        );
        file.writeAsBytesSync(bytes, flush: false);
      }
      _writtenWavPaths[key] = path;
      return path;
    } catch (_) {
      return null;
    }
  }

  @override
  void playSfx(WesternSfxCue cue, double volume) {
    if (volume <= 0.01) {
      return;
    }
    if (Platform.isWindows) {
      final volStep = (volume.clamp(0.0, 1.0) * 5.0).ceil().clamp(1, 5);
      final wavPath = _ensureSfxWavFile(cue, volStep);
      if (wavPath != null) {
        _nativeAudioChannel
            .invokeMethod<void>('playSfx', <String, Object>{
              'path': wavPath,
              'volume': volume.clamp(0.0, 1.0),
            })
            .catchError((_) {});
      }
      return;
    }

    if (Platform.isAndroid) {
      final wavPath = _ensureSfxWavFile(cue, 5);
      if (wavPath != null) {
        _nativeAudioChannel
            .invokeMethod<void>('playSfx', <String, Object>{
              'path': wavPath,
              'volume': volume.clamp(0.0, 1.0),
            })
            .catchError((_) {});
      }
      return;
    }

    if (cue == WesternSfxCue.buttonClick) {
      SystemSound.play(SystemSoundType.click);
    }
  }

  @override
  void setMusic(WesternMusicTrack track, double volume) {
    if (Platform.isWindows || Platform.isAndroid) {
      if (track == WesternMusicTrack.none || volume <= 0.01) {
        stopMusic();
        return;
      }
      final wavPath = _ensureMusicWavFile(track, 5);
      if (wavPath == null) {
        return;
      }
      _currentMusicTrack = track;
      _nativeAudioChannel
          .invokeMethod<void>('setMusic', <String, Object>{
            'path': wavPath,
            'volume': (volume.clamp(0.0, 1.0) * 0.65).clamp(0.0, 1.0),
          })
          .catchError((_) {});
      return;
    }

    _currentMusicTrack = track;
  }

  @override
  void updateMusicVolume(double volume) {
    if (_currentMusicTrack != WesternMusicTrack.none) {
      setMusic(_currentMusicTrack, volume);
    }
  }

  @override
  void stopMusic() {
    if (Platform.isWindows || Platform.isAndroid) {
      _nativeAudioChannel.invokeMethod<void>('stopMusic').catchError((_) {});
    }
    _currentMusicTrack = WesternMusicTrack.none;
  }

  @override
  void vibrate(int durationMs) {
    if (Platform.isAndroid) {
      _nativeAudioChannel
          .invokeMethod<void>('vibrate', <String, Object>{
            'durationMs': durationMs,
          })
          .catchError((_) {});
      if (durationMs >= 35) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }
      return;
    }
    if (Platform.isIOS) {
      if (durationMs >= 35) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }
  }
}
