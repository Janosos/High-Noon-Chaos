import 'dart:js_interop';
import 'dart:typed_data';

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
  external _JSAudioNode get destination;
  external JSPromise<JSAny?> resume();
  external JSPromise<_JSAudioBuffer> decodeAudioData(JSArrayBuffer audioData);
  external _JSAudioBufferSourceNode createBufferSource();
  external _JSGainNode createGain();
}

extension type _JSAudioBuffer._(JSObject _) implements JSObject {}

extension type _JSAudioNode._(JSObject _) implements JSObject {
  external _JSAudioNode connect(_JSAudioNode destination);
  external void disconnect();
}

extension type _JSGainNode._(JSObject _) implements _JSAudioNode {
  external _JSAudioParam get gain;
}

extension type _JSAudioParam._(JSObject _) implements JSObject {
  external set value(double v);
}

extension type _JSAudioBufferSourceNode._(JSObject _) implements _JSAudioNode {
  external set buffer(_JSAudioBuffer? b);
  external set loop(bool v);
  external void start([double when]);
  external void stop([double when]);
}

@JS('Reflect.construct')
external JSObject _reflectConstruct(JSFunction target, JSArray<JSAny?> args);

AudioPlatformBackend createAudioPlatformBackend() => _WebAudioBackend();

/// Low-latency Web Audio API + Mobile Web `navigator.vibrate` implementation.
class _WebAudioBackend implements AudioPlatformBackend {
  _JSAudioContext? _ctx;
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
      _ctx = _JSAudioContext._(rawObj);
      if (_ctx!.state == 'suspended') {
        _ctx!.resume();
      }
      return _ctx;
    } catch (_) {
      return null;
    }
  }

  @override
  void playSfx(WesternSfxCue cue, double volume) {
    if (volume <= 0.005) {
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
    try {
      final source = ctx.createBufferSource();
      final gainNode = ctx.createGain();
      gainNode.gain.value = volume.clamp(0.0, 1.0);
      source.buffer = buffer;
      source.connect(gainNode);
      gainNode.connect(ctx.destination);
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

    if (_playingTrack == track && _musicSource != null) {
      _musicGain?.gain.value = _musicVolume * 0.55;
      return;
    }

    final ctx = _ensureContext();
    if (ctx == null) {
      return;
    }

    final cached = _decodedMusic[track];
    if (cached != null) {
      _startMusicLoop(ctx, track, cached);
      return;
    }

    if (_decodingMusic.add(track)) {
      final wavBytes = Uint8List.fromList(
        WesternAudioSynthesizer.wavForMusic(track),
      );
      ctx
          .decodeAudioData(wavBytes.buffer.toJS)
          .toDart
          .then((decoded) {
            _decodingMusic.remove(track);
            _decodedMusic[track] = decoded;
            if (_desiredTrack == track && _musicVolume > 0.005) {
              _startMusicLoop(ctx, track, decoded);
            }
          })
          .catchError((_) {
            _decodingMusic.remove(track);
          });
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
      gain.gain.value = _musicVolume * 0.55;
      src.buffer = buffer;
      src.loop = true;
      src.connect(gain);
      gain.connect(ctx.destination);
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
    } else if (_musicSource != null && _musicGain != null) {
      _musicGain!.gain.value = _musicVolume * 0.55;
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
