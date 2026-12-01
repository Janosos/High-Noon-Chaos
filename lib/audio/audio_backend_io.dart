import 'dart:ffi';
import 'dart:io';

import 'package:flutter/services.dart';

import 'audio_backend_stub.dart';
import 'audio_synthesizer.dart';

export 'audio_backend_stub.dart' show AudioPlatformBackend;

typedef _PlaySoundWNative =
    Int32 Function(Pointer<Uint16> pszSound, IntPtr hmod, Uint32 fdwSound);
typedef _PlaySoundWDart =
    int Function(Pointer<Uint16> pszSound, int hmod, int fdwSound);

typedef _MciSendStringWNative =
    Uint32 Function(
      Pointer<Uint16> lpszCommand,
      Pointer<Uint16> lpszReturnString,
      Uint32 cchReturn,
      IntPtr hwndCallback,
    );
typedef _MciSendStringWDart =
    int Function(
      Pointer<Uint16> lpszCommand,
      Pointer<Uint16> lpszReturnString,
      int cchReturn,
      int hwndCallback,
    );

typedef _LocalAllocNative = Pointer<Void> Function(Uint32 uFlags, IntPtr uBytes);
typedef _LocalAllocDart = Pointer<Void> Function(int uFlags, int uBytes);

typedef _LocalFreeNative = Pointer<Void> Function(Pointer<Void> hMem);
typedef _LocalFreeDart = Pointer<Void> Function(Pointer<Void> hMem);

AudioPlatformBackend createAudioPlatformBackend() => _IoAudioBackend();

/// Native Desktop & Mobile Audio + Haptics backend:
/// - On Windows: uses `winmm.dll` (`PlaySoundW` for async WAV SFX +
///   `mciSendStringW` for simultaneous looping Saloon/Duel music) with zero
///   external C++ CMake plugins.
/// - On Android: uses `MethodChannel('com.highnoonchaos/audio')` backed by
///   native `MediaPlayer` + `Vibrator` in `MainActivity.kt`.
/// - On iOS / other: triggers native `HapticFeedback` + `SystemSound`.
class _IoAudioBackend implements AudioPlatformBackend {
  static const int _sndAsync = 0x0001;
  static const int _sndNoDefault = 0x0002;
  static const int _sndFilename = 0x00020000;
  static const int _lmemZerinit = 0x0040;
  static const MethodChannel _androidAudioChannel = MethodChannel(
    'com.highnoonchaos/audio',
  );

  bool _winInitialized = false;
  bool _tempDirInitialized = false;
  _PlaySoundWDart? _playSoundW;
  _MciSendStringWDart? _mciSendStringW;
  _LocalAllocDart? _localAlloc;
  _LocalFreeDart? _localFree;

  Directory? _tempAudioDir;
  final Map<String, String> _writtenWavPaths = <String, String>{};
  WesternMusicTrack _currentMusicTrack = WesternMusicTrack.none;
  int _lastMusicVolumeStep = -1;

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

  void _initWindowsIfNeeded() {
    if (_winInitialized || !Platform.isWindows) {
      return;
    }
    _winInitialized = true;
    _ensureTempAudioDir();
    try {
      final winmm = DynamicLibrary.open('winmm.dll');
      final kernel32 = DynamicLibrary.open('kernel32.dll');

      _playSoundW = winmm
          .lookupFunction<_PlaySoundWNative, _PlaySoundWDart>('PlaySoundW');
      _mciSendStringW = winmm
          .lookupFunction<_MciSendStringWNative, _MciSendStringWDart>(
            'mciSendStringW',
          );
      _localAlloc = kernel32
          .lookupFunction<_LocalAllocNative, _LocalAllocDart>('LocalAlloc');
      _localFree = kernel32
          .lookupFunction<_LocalFreeNative, _LocalFreeDart>('LocalFree');
    } catch (_) {}
  }

  void _withUtf16(String text, void Function(Pointer<Uint16> ptr) action) {
    final alloc = _localAlloc;
    final free = _localFree;
    if (alloc == null || free == null) {
      return;
    }
    final units = text.codeUnits;
    final byteCount = (units.length + 1) * 2;
    final rawPtr = alloc(_lmemZerinit, byteCount);
    if (rawPtr == nullptr) {
      return;
    }
    final u16Ptr = rawPtr.cast<Uint16>();
    try {
      final view = u16Ptr.asTypedList(units.length + 1);
      for (var i = 0; i < units.length; i++) {
        view[i] = units[i];
      }
      view[units.length] = 0;
      action(u16Ptr);
    } finally {
      free(rawPtr);
    }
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
      _initWindowsIfNeeded();
      final fn = _playSoundW;
      if (fn == null) {
        return;
      }
      final volStep = (volume.clamp(0.0, 1.0) * 5.0).ceil().clamp(1, 5);
      final wavPath = _ensureSfxWavFile(cue, volStep);
      if (wavPath != null) {
        _withUtf16(wavPath, (ptr) {
          fn(ptr, 0, _sndFilename | _sndAsync | _sndNoDefault);
        });
      }
      return;
    }

    if (Platform.isAndroid) {
      final wavPath = _ensureSfxWavFile(cue, 5);
      if (wavPath != null) {
        _androidAudioChannel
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
    if (Platform.isAndroid) {
      if (track == WesternMusicTrack.none || volume <= 0.01) {
        stopMusic();
        return;
      }
      final wavPath = _ensureMusicWavFile(track, 5);
      if (wavPath == null) {
        return;
      }
      _currentMusicTrack = track;
      _androidAudioChannel
          .invokeMethod<void>('setMusic', <String, Object>{
            'path': wavPath,
            'volume': (volume.clamp(0.0, 1.0) * 0.65).clamp(0.0, 1.0),
          })
          .catchError((_) {});
      return;
    }

    if (!Platform.isWindows) {
      _currentMusicTrack = track;
      return;
    }
    _initWindowsIfNeeded();
    final mci = _mciSendStringW;
    if (mci == null) {
      return;
    }

    if (track == WesternMusicTrack.none || volume <= 0.01) {
      stopMusic();
      return;
    }

    final volStep = (volume.clamp(0.0, 1.0) * 5.0).ceil().clamp(1, 5);
    if (_currentMusicTrack == track && _lastMusicVolumeStep == volStep) {
      return;
    }

    final wavPath = _ensureMusicWavFile(track, volStep);
    if (wavPath == null) {
      return;
    }

    _withUtf16('close hnc_bgm', (cmd) => mci(cmd, nullptr, 0, 0));
    _withUtf16(
      'open "$wavPath" type mpegvideo alias hnc_bgm',
      (cmd) => mci(cmd, nullptr, 0, 0),
    );
    _withUtf16('play hnc_bgm repeat', (cmd) => mci(cmd, nullptr, 0, 0));
    _currentMusicTrack = track;
    _lastMusicVolumeStep = volStep;
  }

  @override
  void updateMusicVolume(double volume) {
    if (_currentMusicTrack != WesternMusicTrack.none) {
      setMusic(_currentMusicTrack, volume);
    }
  }

  @override
  void stopMusic() {
    if (Platform.isAndroid) {
      _androidAudioChannel.invokeMethod<void>('stopMusic').catchError((_) {});
    } else if (Platform.isWindows && _mciSendStringW != null) {
      _withUtf16('close hnc_bgm', (cmd) => _mciSendStringW!(cmd, nullptr, 0, 0));
    }
    _currentMusicTrack = WesternMusicTrack.none;
    _lastMusicVolumeStep = -1;
  }

  @override
  void vibrate(int durationMs) {
    if (Platform.isAndroid) {
      _androidAudioChannel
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
