import 'dart:math';
import 'dart:typed_data';

/// Canonical sound effect cues across all UI menus, Slot Machine, Cantina,
/// and Flame Bullet Heaven combat.
enum WesternSfxCue {
  buttonClick,
  gunshot,
  shotgunBlast,
  laserZap,
  whipMelee,
  explosion,
  enemyHit,
  criticalHit,
  enemyDeath,
  bossSpawn,
  playerHurt,
  playerDeath,
  coinPickup,
  xpPickup,
  tokenPickup,
  levelUp,
  evolutionOrChest,
  cantinaPurchase,
  achievementUnlock,
  slotLeverPull,
  slotReelStop,
  slotRevealCommon,
  slotRevealRare,
  slotRevealEpic,
  slotRevealLegendary,
}

/// Looping background music tracks.
enum WesternMusicTrack {
  none,
  saloonMenu,
  desertDuel,
}

/// Pure-Dart procedural 16-bit PCM (`22050 Hz` mono) RIFF `.wav` synthesizer
/// generating crisp, thematic Wild West sound effects and background loops in
/// memory without requiring external binary assets.
abstract final class WesternAudioSynthesizer {
  static const int sampleRate = 22050;

  static final Map<WesternSfxCue, Uint8List> _sfxWavCache =
      <WesternSfxCue, Uint8List>{};
  static final Map<WesternMusicTrack, Uint8List> _musicWavCache =
      <WesternMusicTrack, Uint8List>{};

  /// Returns (and caches) a complete RIFF `.wav` byte buffer for [cue].
  static Uint8List wavForSfx(WesternSfxCue cue, {double volume = 1.0}) {
    if (volume >= 0.99) {
      final cached = _sfxWavCache[cue];
      if (cached != null) {
        return cached;
      }
    }
    final pcm = _synthesizeSfxPcm(cue);
    final wav = _encodeWav(pcm, masterGain: volume.clamp(0.0, 1.0));
    if (volume >= 0.99) {
      _sfxWavCache[cue] = wav;
    }
    return wav;
  }

  /// Returns (and caches) a seamless looping RIFF `.wav` music track.
  static Uint8List wavForMusic(WesternMusicTrack track, {double volume = 1.0}) {
    if (track == WesternMusicTrack.none) {
      return _encodeWav(Float64List(256), masterGain: 0.0);
    }
    if (volume >= 0.99) {
      final cached = _musicWavCache[track];
      if (cached != null) {
        return cached;
      }
    }
    final pcm = track == WesternMusicTrack.saloonMenu
        ? _synthesizeSaloonRagtimeLoop()
        : _synthesizeDesertShowdownLoop();
    final wav = _encodeWav(pcm, masterGain: volume.clamp(0.0, 1.0));
    if (volume >= 0.99) {
      _musicWavCache[track] = wav;
    }
    return wav;
  }

  static Float64List _synthesizeSfxPcm(WesternSfxCue cue) {
    switch (cue) {
      case WesternSfxCue.buttonClick:
        return _mixNotes(
          durationSec: 0.065,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.0,
              durSec: 0.035,
              freqStart: 620,
              freqEnd: 420,
              amp: 0.42,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.015,
              durSec: 0.045,
              freqStart: 920,
              freqEnd: 780,
              amp: 0.28,
              wave: _WaveKind.sine,
            ),
          ],
        );

      case WesternSfxCue.gunshot:
        return _burstWithPitchDrop(
          durationSec: 0.16,
          noiseAmp: 0.68,
          toneStartHz: 340,
          toneEndHz: 75,
          toneAmp: 0.52,
          decayPower: 2.6,
          seed: 101,
        );

      case WesternSfxCue.shotgunBlast:
        return _burstWithPitchDrop(
          durationSec: 0.25,
          noiseAmp: 0.82,
          toneStartHz: 210,
          toneEndHz: 46,
          toneAmp: 0.65,
          decayPower: 2.1,
          seed: 202,
        );

      case WesternSfxCue.laserZap:
        return _mixNotes(
          durationSec: 0.17,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.0,
              durSec: 0.17,
              freqStart: 1380,
              freqEnd: 240,
              amp: 0.48,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.0,
              durSec: 0.12,
              freqStart: 1960,
              freqEnd: 460,
              amp: 0.24,
              wave: _WaveKind.square,
            ),
          ],
        );

      case WesternSfxCue.whipMelee:
        return _burstWithPitchDrop(
          durationSec: 0.13,
          noiseAmp: 0.56,
          toneStartHz: 880,
          toneEndHz: 210,
          toneAmp: 0.34,
          decayPower: 3.1,
          seed: 303,
        );

      case WesternSfxCue.explosion:
        return _burstWithPitchDrop(
          durationSec: 0.44,
          noiseAmp: 0.88,
          toneStartHz: 145,
          toneEndHz: 32,
          toneAmp: 0.72,
          decayPower: 1.65,
          seed: 404,
        );

      case WesternSfxCue.enemyHit:
        return _mixNotes(
          durationSec: 0.06,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.0,
              durSec: 0.06,
              freqStart: 280,
              freqEnd: 135,
              amp: 0.34,
              wave: _WaveKind.triangle,
            ),
          ],
        );

      case WesternSfxCue.criticalHit:
        return _mixNotes(
          durationSec: 0.11,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.0,
              durSec: 0.05,
              freqStart: 540,
              freqEnd: 780,
              amp: 0.36,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.03,
              durSec: 0.08,
              freqStart: 1080,
              freqEnd: 1320,
              amp: 0.32,
              wave: _WaveKind.sine,
            ),
          ],
        );

      case WesternSfxCue.enemyDeath:
        return _mixNotes(
          durationSec: 0.12,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.0,
              durSec: 0.12,
              freqStart: 390,
              freqEnd: 115,
              amp: 0.38,
              wave: _WaveKind.saw,
            ),
          ],
        );

      case WesternSfxCue.bossSpawn:
        return _mixNotes(
          durationSec: 0.72,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.0,
              durSec: 0.70,
              freqStart: 146.8,
              freqEnd: 144.0,
              amp: 0.56,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.0,
              durSec: 0.68,
              freqStart: 220.0,
              freqEnd: 217.0,
              amp: 0.42,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.26,
              durSec: 0.46,
              freqStart: 110.0,
              freqEnd: 98.0,
              amp: 0.52,
              wave: _WaveKind.square,
            ),
          ],
        );

      case WesternSfxCue.playerHurt:
        return _burstWithPitchDrop(
          durationSec: 0.19,
          noiseAmp: 0.52,
          toneStartHz: 220,
          toneEndHz: 72,
          toneAmp: 0.62,
          decayPower: 2.0,
          seed: 505,
        );

      case WesternSfxCue.playerDeath:
        return _mixNotes(
          durationSec: 0.92,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.00,
              durSec: 0.24,
              freqStart: 392.0,
              freqEnd: 370.0,
              amp: 0.48,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.20,
              durSec: 0.24,
              freqStart: 349.2,
              freqEnd: 330.0,
              amp: 0.48,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.40,
              durSec: 0.24,
              freqStart: 311.1,
              freqEnd: 293.7,
              amp: 0.48,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.58,
              durSec: 0.34,
              freqStart: 261.6,
              freqEnd: 130.8,
              amp: 0.58,
              wave: _WaveKind.triangle,
            ),
          ],
        );

      case WesternSfxCue.coinPickup:
        return _mixNotes(
          durationSec: 0.14,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.0,
              durSec: 0.06,
              freqStart: 987.8,
              freqEnd: 987.8,
              amp: 0.36,
              wave: _WaveKind.sine,
            ),
            _ToneLayer(
              startSec: 0.05,
              durSec: 0.09,
              freqStart: 1318.5,
              freqEnd: 1318.5,
              amp: 0.40,
              wave: _WaveKind.sine,
            ),
          ],
        );

      case WesternSfxCue.xpPickup:
        return _mixNotes(
          durationSec: 0.09,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.0,
              durSec: 0.09,
              freqStart: 660.0,
              freqEnd: 880.0,
              amp: 0.26,
              wave: _WaveKind.triangle,
            ),
          ],
        );

      case WesternSfxCue.tokenPickup:
        return _mixNotes(
          durationSec: 0.22,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.00,
              durSec: 0.07,
              freqStart: 784.0,
              freqEnd: 784.0,
              amp: 0.40,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.06,
              durSec: 0.07,
              freqStart: 1046.5,
              freqEnd: 1046.5,
              amp: 0.42,
              wave: _WaveKind.sine,
            ),
            _ToneLayer(
              startSec: 0.12,
              durSec: 0.10,
              freqStart: 1568.0,
              freqEnd: 1568.0,
              amp: 0.44,
              wave: _WaveKind.sine,
            ),
          ],
        );

      case WesternSfxCue.levelUp:
        return _mixNotes(
          durationSec: 0.42,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.00,
              durSec: 0.11,
              freqStart: 523.3,
              freqEnd: 523.3,
              amp: 0.42,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.09,
              durSec: 0.11,
              freqStart: 659.3,
              freqEnd: 659.3,
              amp: 0.42,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.18,
              durSec: 0.11,
              freqStart: 784.0,
              freqEnd: 784.0,
              amp: 0.45,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.27,
              durSec: 0.15,
              freqStart: 1046.5,
              freqEnd: 1046.5,
              amp: 0.50,
              wave: _WaveKind.sine,
            ),
          ],
        );

      case WesternSfxCue.evolutionOrChest:
        return _mixNotes(
          durationSec: 0.62,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.00,
              durSec: 0.13,
              freqStart: 440.0,
              freqEnd: 440.0,
              amp: 0.44,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.11,
              durSec: 0.13,
              freqStart: 554.4,
              freqEnd: 554.4,
              amp: 0.44,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.22,
              durSec: 0.14,
              freqStart: 659.3,
              freqEnd: 659.3,
              amp: 0.46,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.34,
              durSec: 0.28,
              freqStart: 880.0,
              freqEnd: 880.0,
              amp: 0.54,
              wave: _WaveKind.triangle,
            ),
          ],
        );

      case WesternSfxCue.cantinaPurchase:
        return _mixNotes(
          durationSec: 0.24,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.00,
              durSec: 0.08,
              freqStart: 880.0,
              freqEnd: 880.0,
              amp: 0.38,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.07,
              durSec: 0.17,
              freqStart: 1174.7,
              freqEnd: 1174.7,
              amp: 0.44,
              wave: _WaveKind.sine,
            ),
          ],
        );

      case WesternSfxCue.achievementUnlock:
        return _mixNotes(
          durationSec: 0.46,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.00,
              durSec: 0.12,
              freqStart: 659.3,
              freqEnd: 659.3,
              amp: 0.34,
              wave: _WaveKind.sine,
            ),
            _ToneLayer(
              startSec: 0.10,
              durSec: 0.12,
              freqStart: 830.6,
              freqEnd: 830.6,
              amp: 0.36,
              wave: _WaveKind.sine,
            ),
            _ToneLayer(
              startSec: 0.20,
              durSec: 0.26,
              freqStart: 1318.5,
              freqEnd: 1318.5,
              amp: 0.40,
              wave: _WaveKind.sine,
            ),
          ],
        );

      case WesternSfxCue.slotLeverPull:
        return _mixNotes(
          durationSec: 0.22,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.00,
              durSec: 0.07,
              freqStart: 220,
              freqEnd: 340,
              amp: 0.45,
              wave: _WaveKind.square,
            ),
            _ToneLayer(
              startSec: 0.07,
              durSec: 0.07,
              freqStart: 310,
              freqEnd: 460,
              amp: 0.42,
              wave: _WaveKind.square,
            ),
            _ToneLayer(
              startSec: 0.14,
              durSec: 0.08,
              freqStart: 420,
              freqEnd: 260,
              amp: 0.44,
              wave: _WaveKind.triangle,
            ),
          ],
        );

      case WesternSfxCue.slotReelStop:
        return _mixNotes(
          durationSec: 0.09,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.0,
              durSec: 0.09,
              freqStart: 320,
              freqEnd: 145,
              amp: 0.50,
              wave: _WaveKind.triangle,
            ),
          ],
        );

      case WesternSfxCue.slotRevealCommon:
        return _mixNotes(
          durationSec: 0.30,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.00,
              durSec: 0.12,
              freqStart: 523.3,
              freqEnd: 523.3,
              amp: 0.40,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.10,
              durSec: 0.20,
              freqStart: 659.3,
              freqEnd: 659.3,
              amp: 0.44,
              wave: _WaveKind.sine,
            ),
          ],
        );

      case WesternSfxCue.slotRevealRare:
        return _mixNotes(
          durationSec: 0.42,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.00,
              durSec: 0.11,
              freqStart: 587.3,
              freqEnd: 587.3,
              amp: 0.42,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.10,
              durSec: 0.11,
              freqStart: 740.0,
              freqEnd: 740.0,
              amp: 0.44,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.20,
              durSec: 0.22,
              freqStart: 1174.7,
              freqEnd: 1174.7,
              amp: 0.48,
              wave: _WaveKind.sine,
            ),
          ],
        );

      case WesternSfxCue.slotRevealEpic:
        return _mixNotes(
          durationSec: 0.56,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.00,
              durSec: 0.12,
              freqStart: 523.3,
              freqEnd: 523.3,
              amp: 0.44,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.11,
              durSec: 0.12,
              freqStart: 659.3,
              freqEnd: 659.3,
              amp: 0.45,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.22,
              durSec: 0.12,
              freqStart: 784.0,
              freqEnd: 784.0,
              amp: 0.46,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.33,
              durSec: 0.23,
              freqStart: 1046.5,
              freqEnd: 1046.5,
              amp: 0.52,
              wave: _WaveKind.sine,
            ),
          ],
        );

      case WesternSfxCue.slotRevealLegendary:
        return _mixNotes(
          durationSec: 0.78,
          layers: const <_ToneLayer>[
            _ToneLayer(
              startSec: 0.00,
              durSec: 0.12,
              freqStart: 523.3,
              freqEnd: 523.3,
              amp: 0.46,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.11,
              durSec: 0.12,
              freqStart: 659.3,
              freqEnd: 659.3,
              amp: 0.46,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.22,
              durSec: 0.12,
              freqStart: 784.0,
              freqEnd: 784.0,
              amp: 0.48,
              wave: _WaveKind.saw,
            ),
            _ToneLayer(
              startSec: 0.33,
              durSec: 0.14,
              freqStart: 1046.5,
              freqEnd: 1046.5,
              amp: 0.52,
              wave: _WaveKind.triangle,
            ),
            _ToneLayer(
              startSec: 0.47,
              durSec: 0.31,
              freqStart: 1318.5,
              freqEnd: 1568.0,
              amp: 0.58,
              wave: _WaveKind.sine,
            ),
          ],
        );
    }
  }

  /// Synthesizes a cheerful 6.4-second looping Saloon Ragtime Piano phrase.
  static Float64List _synthesizeSaloonRagtimeLoop() {
    const stepSec = 0.20;
    const melodyHz = <double>[
      523.25, 659.25, 783.99, 659.25, 880.00, 783.99, 659.25, 523.25,
      587.33, 698.46, 880.00, 698.46, 783.99, 659.25, 587.33, 493.88,
      523.25, 659.25, 783.99, 987.77, 1046.50, 880.00, 783.99, 659.25,
      587.33, 783.99, 659.25, 587.33, 523.25, 392.00, 523.25, 0.0,
    ];
    const bassHz = <double>[
      130.81, 196.00, 130.81, 196.00, 164.81, 196.00, 130.81, 196.00,
      146.83, 220.00, 146.83, 220.00, 196.00, 246.94, 196.00, 146.83,
      130.81, 196.00, 130.81, 196.00, 174.61, 220.00, 164.81, 196.00,
      146.83, 196.00, 146.83, 196.00, 130.81, 196.00, 130.81, 130.81,
    ];

    final layers = <_ToneLayer>[];
    for (var i = 0; i < melodyHz.length; i++) {
      final t0 = i * stepSec;
      final m = melodyHz[i];
      if (m > 0) {
        layers.add(
          _ToneLayer(
            startSec: t0,
            durSec: stepSec * 0.86,
            freqStart: m,
            freqEnd: m,
            amp: 0.16,
            wave: _WaveKind.triangle,
          ),
        );
      }
      final b = bassHz[i];
      if (b > 0) {
        layers.add(
          _ToneLayer(
            startSec: t0,
            durSec: stepSec * 0.72,
            freqStart: b,
            freqEnd: b,
            amp: 0.14,
            wave: _WaveKind.sine,
          ),
        );
      }
    }
    return _mixNotes(durationSec: melodyHz.length * stepSec, layers: layers);
  }

  /// Synthesizes a driving 6.4-second Spaghetti-Western galloping duel loop.
  static Float64List _synthesizeDesertShowdownLoop() {
    const stepSec = 0.20;
    // Classic D-minor Ennio Morricone / Western gallop feel
    const leadHz = <double>[
      293.66, 0.0, 440.00, 0.0, 349.23, 329.63, 293.66, 0.0,
      261.63, 0.0, 392.00, 0.0, 329.63, 293.66, 220.00, 0.0,
      293.66, 0.0, 587.33, 0.0, 523.25, 440.00, 392.00, 349.23,
      329.63, 0.0, 261.63, 293.66, 220.00, 0.0, 293.66, 0.0,
    ];
    const gallopBassHz = <double>[
      146.83, 146.83, 220.00, 146.83, 146.83, 146.83, 220.00, 146.83,
      130.81, 130.81, 196.00, 130.81, 110.00, 110.00, 164.81, 110.00,
      146.83, 146.83, 220.00, 146.83, 174.61, 174.61, 130.81, 130.81,
      110.00, 110.00, 164.81, 110.00, 146.83, 110.00, 146.83, 146.83,
    ];

    final layers = <_ToneLayer>[];
    for (var i = 0; i < gallopBassHz.length; i++) {
      final t0 = i * stepSec;
      final lead = leadHz[i];
      if (lead > 0) {
        layers.add(
          _ToneLayer(
            startSec: t0,
            durSec: stepSec * 1.65,
            freqStart: lead,
            freqEnd: lead,
            amp: 0.15,
            wave: _WaveKind.saw,
          ),
        );
      }
      layers.add(
        _ToneLayer(
          startSec: t0,
          durSec: stepSec * 0.65,
          freqStart: gallopBassHz[i],
          freqEnd: gallopBassHz[i],
          amp: 0.15,
          wave: _WaveKind.triangle,
        ),
      );
    }
    return _mixNotes(
      durationSec: gallopBassHz.length * stepSec,
      layers: layers,
    );
  }

  static Float64List _burstWithPitchDrop({
    required double durationSec,
    required double noiseAmp,
    required double toneStartHz,
    required double toneEndHz,
    required double toneAmp,
    required double decayPower,
    required int seed,
  }) {
    final totalSamples = max(1, (durationSec * sampleRate).round());
    final out = Float64List(totalSamples);
    final rng = Random(seed);
    var phase = 0.0;
    var filteredNoise = 0.0;

    for (var i = 0; i < totalSamples; i++) {
      final u = i / totalSamples;
      final env = pow(1.0 - u, decayPower).toDouble();
      final attack = i < 48 ? (i / 48.0) : 1.0;

      final rawNoise = rng.nextDouble() * 2.0 - 1.0;
      filteredNoise = filteredNoise * 0.52 + rawNoise * 0.48;

      final freq = toneStartHz + (toneEndHz - toneStartHz) * sqrt(u);
      phase += (2.0 * pi * freq) / sampleRate;
      final tone = sin(phase);

      out[i] =
          ((filteredNoise * noiseAmp) + (tone * toneAmp)) * env * attack;
    }
    return out;
  }

  static Float64List _mixNotes({
    required double durationSec,
    required List<_ToneLayer> layers,
  }) {
    final totalSamples = max(1, (durationSec * sampleRate).round());
    final out = Float64List(totalSamples);

    for (final layer in layers) {
      final startIdx = (layer.startSec * sampleRate).round().clamp(
        0,
        totalSamples - 1,
      );
      final endIdx = ((layer.startSec + layer.durSec) * sampleRate)
          .round()
          .clamp(startIdx + 1, totalSamples);
      final len = endIdx - startIdx;
      var phase = 0.0;

      for (var j = 0; j < len; j++) {
        final u = j / len;
        final attack = j < 64 ? (j / 64.0) : 1.0;
        final release = (1.0 - u).clamp(0.0, 1.0);
        final env = attack * sqrt(release);
        final freq = layer.freqStart + (layer.freqEnd - layer.freqStart) * u;
        phase += (2.0 * pi * freq) / sampleRate;

        double sample;
        switch (layer.wave) {
          case _WaveKind.sine:
            sample = sin(phase);
          case _WaveKind.triangle:
            sample = (2.0 / pi) * asin(sin(phase));
          case _WaveKind.square:
            sample = sin(phase) >= 0.0 ? 0.72 : -0.72;
          case _WaveKind.saw:
            final cyc = (phase / (2.0 * pi)) % 1.0;
            sample = (cyc * 2.0 - 1.0) * 0.68;
        }
        out[startIdx + j] += sample * layer.amp * env;
      }
    }
    return out;
  }

  /// Wraps normalized `-1.0..1.0` samples into a standard 44-byte RIFF PCM WAV.
  static Uint8List _encodeWav(Float64List samples, {double masterGain = 1.0}) {
    final numSamples = samples.length;
    final dataByteLen = numSamples * 2;
    final buffer = ByteData(44 + dataByteLen);

    void writeAscii(int offset, String s) {
      for (var i = 0; i < s.length; i++) {
        buffer.setUint8(offset + i, s.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    buffer.setUint32(4, 36 + dataByteLen, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    buffer.setUint32(16, 16, Endian.little); // PCM chunk size
    buffer.setUint16(20, 1, Endian.little); // AudioFormat = 1 (PCM)
    buffer.setUint16(22, 1, Endian.little); // Mono
    buffer.setUint32(24, sampleRate, Endian.little);
    buffer.setUint32(28, sampleRate * 2, Endian.little); // ByteRate
    buffer.setUint16(32, 2, Endian.little); // BlockAlign
    buffer.setUint16(34, 16, Endian.little); // BitsPerSample
    writeAscii(36, 'data');
    buffer.setUint32(40, dataByteLen, Endian.little);

    for (var i = 0; i < numSamples; i++) {
      final clamped = (samples[i] * masterGain).clamp(-0.98, 0.98);
      final pcm16 = (clamped * 32767.0).round();
      buffer.setInt16(44 + i * 2, pcm16, Endian.little);
    }
    return buffer.buffer.asUint8List();
  }
}

enum _WaveKind { sine, triangle, square, saw }

class _ToneLayer {
  const _ToneLayer({
    required this.startSec,
    required this.durSec,
    required this.freqStart,
    required this.freqEnd,
    required this.amp,
    required this.wave,
  });

  final double startSec;
  final double durSec;
  final double freqStart;
  final double freqEnd;
  final double amp;
  final _WaveKind wave;
}
