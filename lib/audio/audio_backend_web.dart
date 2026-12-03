import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import '../assets/asset_paths.dart';
import 'audio_backend_stub.dart';
import 'audio_synthesizer.dart';

export 'audio_backend_stub.dart' show AudioPlatformBackend;

@JS('AudioContext')
external JSFunction? get _audioContextCtor;

@JS('webkitAudioContext')
external JSFunction? get _webkitAudioContextCtor;

@JS('navigator')
external _JSNavigator get _navigator;

extension type _JSNavigator._(JSObject _) implements JSObject {
  external bool vibrate(JSAny pattern);
}

extension type _JSAudioContext._(JSObject _) implements JSObject {
  external String get state;
  external double get currentTime;
  external _JSAudioNode get destination;
  external JSPromise<JSAny?> resume();
  external JSPromise<_JSAudioBuffer> decodeAudioData(JSArrayBuffer audioData);
  external _JSAudioBufferSourceNode createBufferSource();
  external _JSGainNode createGain();
  external _JSDynamicsCompressorNode createDynamicsCompressor();
}

extension type _JSAudioBuffer._(JSObject _) implements JSObject {
  external double get duration;
}

extension type _JSAudioNode._(JSObject _) implements JSObject {
  external _JSAudioNode connect(_JSAudioNode destination);
  external void disconnect();
}

extension type _JSGainNode._(JSObject _) implements _JSAudioNode {
  external _JSAudioParam get gain;
}

extension type _JSDynamicsCompressorNode._(JSObject _) implements _JSAudioNode {
  external _JSAudioParam get threshold;
  external _JSAudioParam get knee;
  external _JSAudioParam get ratio;
  external _JSAudioParam get attack;
  external _JSAudioParam get release;
}

extension type _JSAudioParam._(JSObject _) implements JSObject {
  external set value(double v);
  external void setTargetAtTime(
    double target,
    double startTime,
    double timeConstant,
  );
}

extension type _JSAudioBufferSourceNode._(JSObject _) implements _JSAudioNode {
  external set buffer(_JSAudioBuffer? b);
  external set loop(bool v);
  external set onended(JSFunction? handler);
  external void start([double when]);
  external void stop([double when]);
}

@JS('Reflect.construct')
external JSObject _reflectConstruct(JSFunction target, JSArray<JSAny?> args);

AudioPlatformBackend createAudioPlatformBackend() => _WebAudioBackend();

/// Low-latency Web Audio API + DynamicsCompressor limiter + `background.m4a`
/// streaming/decoding + Mobile Web `navigator.vibrate`.
class _WebAudioBackend implements AudioPlatformBackend {
  static const int _maxConcurrentSfxNodes = 8;

  _JSAudioContext? _ctx;
  _JSDynamicsCompressorNode? _masterCompressor;
  int _activeSfxNodes = 0;

  final Map<WesternSfxCue, _JSAudioBuffer> _decodedSfx =
      <WesternSfxCue, _JSAudioBuffer>{};
  final Set<WesternSfxCue> _decodingSfx = <WesternSfxCue>{};

  final Map<WesternMusicTrack, _JSAudioBuffer> _decodedMusic =
      <WesternMusicTrack, _JSAudioBuffer>{};
  final Set<WesternMusicTrack> _decodingMusic = <WesternMusicTrack>{};

  WesternMusicTrack _desiredTrack = WesternMusicTrack.none;
  WesternMusicTrack _playingTrack = WesternMusicTrack.none;
  double _musicVolume = 0.7;
  _JSAudioBufferSourceNode? _musicSource;
  _JSGainNode? _musicGain;

  _JSAudioContext? _ensureContext() {
    if (_ctx != null) {
      if (_ctx!.state == 'suspended') {
        try {
          _ctx!.resume();
        } catch (_) {}
      }
      return _ctx;
    }
    try {
      final ctor = _audioContextCtor ?? _webkitAudioContextCtor;
      if (ctor == null) {
        return null;
      }
      final rawObj = _reflectConstruct(ctor, <JSAny?>[].toJS);
      final created = _JSAudioContext._(rawObj);
      _ctx = created;
      try {
        final comp = created.createDynamicsCompressor();
        comp.threshold.value = -14.0;
        comp.knee.value = 18.0;
        comp.ratio.value = 6.0;
        comp.attack.value = 0.003;
        comp.release.value = 0.14;
        comp.connect(created.destination);
        _masterCompressor = comp;
      } catch (_) {}
      if (created.state == 'suspended') {
        created.resume();
      }
      return created;
    } catch (_) {
      return null;
    }
  }

  _JSAudioNode _outputSink(_JSAudioContext ctx) =>
      _masterCompressor ?? ctx.destination;

  double _gainScaleForTrack(WesternMusicTrack track) =>
      track == WesternMusicTrack.saloonMenu ? 0.72 : 0.56;

  @override
  void playSfx(WesternSfxCue cue, double volume) {
    if (volume <= 0.005 || _activeSfxNodes >= _maxConcurrentSfxNodes) {
      return;
    }
    final ctx = _ensureContext();
    if (ctx == null) {
      return;
    }

    final cached = _decodedSfx[cue];
    if (cached != null) {
      _playBuffer(ctx, cached, volume);
      return;
    }

    if (_decodingSfx.add(cue)) {
      final wavBytes = Uint8List.fromList(WesternAudioSynthesizer.wavForSfx(cue));
      ctx
          .decodeAudioData(wavBytes.buffer.toJS)
          .toDart
          .then((decoded) {
            _decodingSfx.remove(cue);
            _decodedSfx[cue] = decoded;
            _playBuffer(ctx, decoded, volume);
          })
          .catchError((_) {
            _decodingSfx.remove(cue);
          });
    }
  }

  void _playBuffer(_JSAudioContext ctx, _JSAudioBuffer buffer, double volume) {
    if (_activeSfxNodes >= _maxConcurrentSfxNodes) {
      return;
    }
    try {
      final source = ctx.createBufferSource();
      final gainNode = ctx.createGain();
      gainNode.gain.value = volume.clamp(0.0, 1.0);
      source.buffer = buffer;
      source.connect(gainNode);
      gainNode.connect(_outputSink(ctx));
      _activeSfxNodes += 1;
      var released = false;
      source.onended = (() {
        if (!released) {
          released = true;
          if (_activeSfxNodes > 0) {
            _activeSfxNodes -= 1;
          }
          try {
            source.disconnect();
            gainNode.disconnect();
          } catch (_) {}
        }
      }).toJS;
      source.start(0);
    } catch (_) {}
  }

  @override
  void setMusic(WesternMusicTrack track, double volume) {
    _desiredTrack = track;
    _musicVolume = volume.clamp(0.0, 1.0);

    if (track == WesternMusicTrack.none || _musicVolume <= 0.005) {
      _stopMusicSourceOnly();
      return;
    }

    final ctx = _ensureContext();
    if (ctx == null) {
      return;
    }

    if (_playingTrack == track && _musicSource != null && _musicGain != null) {
      _applySmoothMusicGain(ctx, track);
      return;
    }

    final cached = _decodedMusic[track];
    if (cached != null) {
      _startMusicLoop(ctx, track, cached);
      return;
    }

    if (_decodingMusic.add(track)) {
      _loadAndDecodeMusicTrack(ctx, track);
    }
  }

  Future<void> _loadAndDecodeMusicTrack(
    _JSAudioContext ctx,
    WesternMusicTrack track,
  ) async {
    try {
      Uint8List rawBytes;
      if (track == WesternMusicTrack.saloonMenu) {
        try {
          final data = await rootBundle.load(AssetPaths.menuBackgroundMusic);
          rawBytes = Uint8List.fromList(
            data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          );
        } catch (_) {
          rawBytes = Uint8List.fromList(
            WesternAudioSynthesizer.wavForMusic(track),
          );
        }
      } else {
        rawBytes = Uint8List.fromList(
          WesternAudioSynthesizer.wavForMusic(track),
        );
      }

      final decoded = await ctx.decodeAudioData(rawBytes.buffer.toJS).toDart;
      _decodingMusic.remove(track);
      _decodedMusic[track] = decoded;
      if (_desiredTrack == track && _musicVolume > 0.005) {
        _startMusicLoop(ctx, track, decoded);
      }
    } catch (_) {
      _decodingMusic.remove(track);
      if (track == WesternMusicTrack.saloonMenu) {
        try {
          final fallbackWav = Uint8List.fromList(
            WesternAudioSynthesizer.wavForMusic(track),
          );
          final decoded =
              await ctx.decodeAudioData(fallbackWav.buffer.toJS).toDart;
          _decodedMusic[track] = decoded;
          if (_desiredTrack == track && _musicVolume > 0.005) {
            _startMusicLoop(ctx, track, decoded);
          }
        } catch (_) {}
      }
    }
  }

  void _applySmoothMusicGain(_JSAudioContext ctx, WesternMusicTrack track) {
    final gain = _musicGain;
    if (gain == null) return;
    final target = (_musicVolume * _gainScaleForTrack(track)).clamp(0.0, 1.0);
    try {
      gain.gain.setTargetAtTime(target, ctx.currentTime, 0.055);
    } catch (_) {
      gain.gain.value = target;
    }
  }

  void _startMusicLoop(
    _JSAudioContext ctx,
    WesternMusicTrack track,
    _JSAudioBuffer buffer,
  ) {
    _stopMusicSourceOnly();
    try {
      final src = ctx.createBufferSource();
      final gain = ctx.createGain();
      gain.gain.value =
          (_musicVolume * _gainScaleForTrack(track)).clamp(0.0, 1.0);
      src.buffer = buffer;
      src.loop = true;
      src.connect(gain);
      gain.connect(_outputSink(ctx));
      src.start(0);
      _musicSource = src;
      _musicGain = gain;
      _playingTrack = track;
    } catch (_) {}
  }

  @override
  void updateMusicVolume(double volume) {
    _musicVolume = volume.clamp(0.0, 1.0);
    if (_musicVolume <= 0.005) {
      _stopMusicSourceOnly();
      return;
    }
    final ctx = _ctx;
    if (_musicSource != null && _musicGain != null && ctx != null) {
      _applySmoothMusicGain(ctx, _playingTrack);
    } else if (_desiredTrack != WesternMusicTrack.none) {
      setMusic(_desiredTrack, _musicVolume);
    }
  }

  @override
  void stopMusic() {
    _desiredTrack = WesternMusicTrack.none;
    _stopMusicSourceOnly();
  }

  void _stopMusicSourceOnly() {
    try {
      _musicSource?.stop(0);
      _musicSource?.disconnect();
      _musicGain?.disconnect();
    } catch (_) {}
    _musicSource = null;
    _musicGain = null;
    _playingTrack = WesternMusicTrack.none;
  }

  @override
  void vibrate(int durationMs) {
    if (durationMs <= 0) {
      return;
    }
    try {
      _navigator.vibrate(durationMs.toJS);
    } catch (_) {}
  }
}
