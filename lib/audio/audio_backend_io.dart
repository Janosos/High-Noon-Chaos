import 'dart:async' show unawaited;
import 'dart:io';

import 'package:flutter/services.dart';

import '../assets/asset_paths.dart';
import 'audio_backend_stub.dart';
import 'audio_synthesizer.dart';

export 'audio_backend_stub.dart' show AudioPlatformBackend;

AudioPlatformBackend createAudioPlatformBackend() => _IoAudioBackend();

/// Native Desktop & Mobile Audio + Haptics backend:
/// - On Windows: uses `MethodChannel('com.highnoonchaos/audio')` backed by
///   native Media Foundation `.m4a` CPU decoding + `waveOutOpen` looping BGM +
///   6-voice polyphonic `waveOut` SFX pool in `windows/runner/flutter_window.cpp`.
/// - On Android: uses `MethodChannel('com.highnoonchaos/audio')` backed by
///   native `MediaPlayer` looping BGM (`.m4a` & `.wav`) + low-latency 8-stream
///   `SoundPool` SFX + `Vibrator` in `MainActivity.kt`.
/// - On iOS / other: triggers native `HapticFeedback` + `SystemSound`.
class _IoAudioBackend implements AudioPlatformBackend {
  static const MethodChannel _nativeAudioChannel = MethodChannel(
    'com.highnoonchaos/audio',
  );

  bool _tempDirInitialized = false;
  Directory? _tempAudioDir;
  final Map<String, String> _writtenAudioPaths = <String, String>{};
  Future<String?>? _extractingMenuM4a;

  WesternMusicTrack _desiredMusicTrack = WesternMusicTrack.none;
  double _desiredMusicVolume = 0.70;

  void _ensureTempAudioDir() {
    if (_tempDirInitialized) {
      return;
    }
    _tempDirInitialized = true;
    try {
      final dir = Directory(
        '${Directory.systemTemp.path}${Platform.pathSeparator}high_noon_chaos_audio_v2',
      );
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      _tempAudioDir = dir;
    } catch (_) {}
  }

  /// Writes a single unit-volume WAV per [cue] so native Windows/Android voice
  /// pools apply real-time per-play volume without generating 5 duplicate files.
  String? _ensureSfxWavFile(WesternSfxCue cue) {
    _ensureTempAudioDir();
    final dir = _tempAudioDir;
    if (dir == null) {
      return null;
    }
    final key = 'sfx_${cue.name}';
    final existing = _writtenAudioPaths[key];
    if (existing != null) {
      return existing;
    }
    try {
      final path = '${dir.path}${Platform.pathSeparator}$key.wav';
      final file = File(path);
      if (!file.existsSync()) {
        final bytes = WesternAudioSynthesizer.wavForSfx(cue, volume: 1.0);
        file.writeAsBytesSync(bytes, flush: false);
      }
      _writtenAudioPaths[key] = path;
      return path;
    } catch (_) {
      return null;
    }
  }

  Future<String?> _ensureMenuM4aFile() {
    final cached = _writtenAudioPaths['bgm_menu_m4a'];
    if (cached != null) {
      return Future<String?>.value(cached);
    }
    if (_extractingMenuM4a != null) {
      return _extractingMenuM4a!;
    }
    _extractingMenuM4a = () async {
      _ensureTempAudioDir();
      final dir = _tempAudioDir;
      if (dir == null) {
        return null;
      }
      try {
        final path =
            '${dir.path}${Platform.pathSeparator}bgm_saloon_background.m4a';
        final file = File(path);
        if (!file.existsSync() || file.lengthSync() < 1024) {
          final bd = await rootBundle.load(AssetPaths.menuBackgroundMusic);
          final bytes = bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes);
          await file.writeAsBytes(bytes, flush: true);
        }
        _writtenAudioPaths['bgm_menu_m4a'] = path;
        return path;
      } catch (_) {
        return null;
      } finally {
        _extractingMenuM4a = null;
      }
    }();
    return _extractingMenuM4a!;
  }

  String? _ensureSynthMusicWavFile(WesternMusicTrack track) {
    _ensureTempAudioDir();
    final dir = _tempAudioDir;
    if (dir == null || track == WesternMusicTrack.none) {
      return null;
    }
    final key = 'bgm_${track.name}_v2';
    final existing = _writtenAudioPaths[key];
    if (existing != null) {
      return existing;
    }
    try {
      final path = '${dir.path}${Platform.pathSeparator}$key.wav';
      final file = File(path);
      if (!file.existsSync()) {
        final bytes = WesternAudioSynthesizer.wavForMusic(track, volume: 0.90);
        file.writeAsBytesSync(bytes, flush: false);
      }
      _writtenAudioPaths[key] = path;
      return path;
    } catch (_) {
      return null;
    }
  }

  double _scaledMusicGain(WesternMusicTrack track, double volume) {
    final scale = track == WesternMusicTrack.saloonMenu ? 0.78 : 0.65;
    return (volume.clamp(0.0, 1.0) * scale).clamp(0.0, 1.0);
  }

  @override
  void playSfx(WesternSfxCue cue, double volume) {
    if (volume <= 0.008) {
      return;
    }
    if (Platform.isWindows || Platform.isAndroid) {
      final wavPath = _ensureSfxWavFile(cue);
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
    _desiredMusicTrack = track;
    _desiredMusicVolume = volume.clamp(0.0, 1.0);

    if (Platform.isWindows || Platform.isAndroid) {
      if (track == WesternMusicTrack.none || _desiredMusicVolume <= 0.005) {
        _nativeAudioChannel.invokeMethod<void>('stopMusic').catchError((_) {});
        return;
      }

      if (track == WesternMusicTrack.saloonMenu) {
        unawaited(_startOrUpdateSaloonM4a());
        return;
      }

      final wavPath = _ensureSynthMusicWavFile(track);
      if (wavPath == null) {
        return;
      }
      _nativeAudioChannel
          .invokeMethod<void>('setMusic', <String, Object>{
            'path': wavPath,
            'volume': _scaledMusicGain(track, _desiredMusicVolume),
          })
          .catchError((_) {});
    }
  }

  Future<void> _startOrUpdateSaloonM4a() async {
    final m4aPath = await _ensureMenuM4aFile();
    if (_desiredMusicTrack != WesternMusicTrack.saloonMenu ||
        _desiredMusicVolume <= 0.005) {
      return;
    }
    final resolvedPath =
        m4aPath ?? _ensureSynthMusicWavFile(WesternMusicTrack.saloonMenu);
    if (resolvedPath == null) {
      return;
    }
    unawaited(
      _nativeAudioChannel
          .invokeMethod<void>('setMusic', <String, Object>{
            'path': resolvedPath,
            'volume': _scaledMusicGain(
              WesternMusicTrack.saloonMenu,
              _desiredMusicVolume,
            ),
          })
          .catchError((_) {}),
    );
  }

  @override
  void updateMusicVolume(double volume) {
    _desiredMusicVolume = volume.clamp(0.0, 1.0);
    if (_desiredMusicTrack != WesternMusicTrack.none) {
      setMusic(_desiredMusicTrack, _desiredMusicVolume);
    }
  }

  @override
  void stopMusic() {
    _desiredMusicTrack = WesternMusicTrack.none;
    if (Platform.isWindows || Platform.isAndroid) {
      _nativeAudioChannel.invokeMethod<void>('stopMusic').catchError((_) {});
    }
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
