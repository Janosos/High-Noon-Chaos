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

  /// Synthesizes a rich, atmospheric 12.8-second Spaghetti-Western Showdown loop
  /// (64 eighth-note steps at 150 BPM):
  /// - Driving Andalusian D-minor -> Bb -> Gm -> A7 galloping bass & rhythm guitar
  /// - Crisp train-brush snare & warm frontier kick drum pulse
  /// - Expressive twangy Western guitar lead + high Morricone whistle counter-melody
  /// - Seamless loop cross-alignment with soft saturation so combat SFX stay clear.
  static Float64List _synthesizeDesertShowdownLoop() {
    const stepSec = 0.20;
    const totalSteps = 64;
    final durationSec = totalSteps * stepSec;
    final totalSamples = (durationSec * sampleRate).round();

    // 64-step Spaghetti-Western lead guitar (Section A: brooding duel riff,
    // Section B: soaring Morricone showdown climax & turnaround).
    const leadHz = <double>[
      // Bars 1-2 (Dm): iconic D-A-F-E-D motif
      293.66, 0.0, 440.00, 0.0, 349.23, 329.63, 293.66, 0.0,
      // Bars 3-4 (Bb -> C): rising tension
      233.08, 293.66, 349.23, 0.0, 261.63, 329.63, 392.00, 0.0,
      // Bars 5-6 (Gm -> Dm): outlaw answer phrase
      392.00, 0.0, 466.16, 440.00, 392.00, 349.23, 293.66, 0.0,
      // Bars 7-8 (A7): harmonic minor C# tension resolving to D
      329.63, 349.23, 329.63, 277.18, 220.00, 277.18, 293.66, 0.0,

      // Section B — Bars 9-10 (Dm high): octave climax
      587.33, 0.0, 659.25, 587.33, 523.25, 440.00, 587.33, 0.0,
      // Bars 11-12 (Bb -> F): heroic frontier stride
      466.16, 0.0, 523.25, 466.16, 440.00, 349.23, 440.00, 0.0,
      // Bars 13-14 (Gm -> Edim/A): dramatic descent
      392.00, 440.00, 466.16, 392.00, 349.23, 329.63, 293.66, 261.63,
      // Bars 15-16 (A7 -> Dm turnaround): classic Western cadence
      277.18, 0.0, 329.63, 349.23, 440.00, 277.18, 293.66, 0.0,
    ];

    // High Morricone whistle / harmonica overtones on key held phrases
    const whistleHz = <double>[
      0.0, 0.0, 880.00, 0.0, 0.0, 0.0, 587.33, 0.0,
      0.0, 0.0, 698.46, 0.0, 0.0, 0.0, 783.99, 0.0,
      0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 587.33, 0.0,
      0.0, 0.0, 0.0, 0.0, 554.37, 0.0, 587.33, 0.0,

      1174.66, 0.0, 0.0, 0.0, 1046.50, 0.0, 880.00, 0.0,
      932.33, 0.0, 0.0, 0.0, 880.00, 0.0, 698.46, 0.0,
      783.99, 0.0, 932.33, 0.0, 698.46, 0.0, 587.33, 0.0,
      554.37, 0.0, 659.25, 0.0, 880.00, 0.0, 587.33, 0.0,
    ];

    // Root + fifth galloping upright bass per 8-step bar pair
    const barRootsHz = <double>[
      146.83, 146.83, 116.54, 130.81, 98.00, 146.83, 110.00, 110.00,
      146.83, 146.83, 116.54, 174.61, 98.00, 110.00, 110.00, 146.83,
    ];
    // Chord arpeggio mid-voicings for acoustic rhythm guitar strum
    const barChordMidHz = <double>[
      220.00, 220.00, 174.61, 196.00, 196.00, 220.00, 220.00, 277.18,
      220.00, 293.66, 233.08, 261.63, 196.00, 220.00, 277.18, 220.00,
    ];

    final layers = <_ToneLayer>[];
    for (var i = 0; i < totalSteps; i++) {
      final t0 = i * stepSec;
      final barIdx = i ~/ 4;
      final beatSub = i % 4;
      final root = barRootsHz[barIdx];
      final fifth = root * 1.4983; // Equal-tempered perfect fifth
      final chordMid = barChordMidHz[barIdx];

      // 1. Upright & Galloping Bass (root on 0, fifth on 2, gallop pickup on 3)
      final bassFreq = (beatSub == 2) ? fifth : root;
      layers.add(
        _ToneLayer(
          startSec: t0,
          durSec: stepSec * (beatSub == 0 ? 0.82 : 0.58),
          freqStart: bassFreq,
          freqEnd: bassFreq * 0.996,
          amp: beatSub == 0 ? 0.17 : 0.12,
          wave: _WaveKind.triangle,
        ),
      );
      if (beatSub == 1 || beatSub == 3) {
        // Double-time horse-gallop subdivision ("da-da")
        layers.add(
          _ToneLayer(
            startSec: t0 + stepSec * 0.50,
            durSec: stepSec * 0.42,
            freqStart: root,
            freqEnd: root,
            amp: 0.095,
            wave: _WaveKind.triangle,
          ),
        );
      }

      // 2. Crisp Spaghetti-Western Plucked Rhythm Guitar off-beats
      if (beatSub == 1 || beatSub == 3) {
        layers.add(
          _ToneLayer(
            startSec: t0,
            durSec: stepSec * 0.48,
            freqStart: chordMid,
            freqEnd: chordMid,
            amp: 0.085,
            wave: _WaveKind.saw,
          ),
        );
        layers.add(
          _ToneLayer(
            startSec: t0 + 0.012,
            durSec: stepSec * 0.44,
            freqStart: chordMid * 1.2599,
            freqEnd: chordMid * 1.2599,
            amp: 0.065,
            wave: _WaveKind.triangle,
          ),
        );
      }

      // 3. Twangy Lead Guitar (layered saw + octave body for warm Western twang)
      final lead = leadHz[i];
      if (lead > 0) {
        final nextSilent = (i + 1 < totalSteps) && leadHz[i + 1] == 0.0;
        final noteDur = stepSec * (nextSilent ? 1.78 : 0.92);
        layers.add(
          _ToneLayer(
            startSec: t0,
            durSec: noteDur,
            freqStart: lead * 0.992, // subtle guitar pick bend-in
            freqEnd: lead,
            amp: 0.145,
            wave: _WaveKind.saw,
          ),
        );
        layers.add(
          _ToneLayer(
            startSec: t0,
            durSec: noteDur * 0.95,
            freqStart: lead * 0.5,
            freqEnd: lead * 0.5,
            amp: 0.085,
            wave: _WaveKind.triangle,
          ),
        );
      }

      // 4. Morricone Lone Whistle / Harmonica Counter-Melody
      final whistle = whistleHz[i];
      if (whistle > 0) {
        layers.add(
          _ToneLayer(
            startSec: t0 + 0.015,
            durSec: stepSec * 1.85,
            freqStart: whistle * 0.988,
            freqEnd: whistle,
            amp: 0.095,
            wave: _WaveKind.sine,
          ),
        );
      }
    }

    final out = _mixNotes(durationSec: durationSec, layers: layers);

    // 5. Add subtle train-snare brush & warm frontier kick drum + vibrato polish
    final percRng = Random(1885);
    var brushFilter = 0.0;
    for (var step = 0; step < totalSteps; step++) {
      final stepStart = (step * stepSec * sampleRate).round();
      final beatSub = step % 4;

      // Kick thump on beats 0 and 2
      if (beatSub == 0 || beatSub == 2) {
        final kickLen = (0.085 * sampleRate).round();
        var kPhase = 0.0;
        for (var j = 0; j < kickLen && (stepStart + j) < totalSamples; j++) {
          final u = j / kickLen;
          final kFreq = 112.0 - 68.0 * sqrt(u);
          kPhase += (2.0 * pi * kFreq) / sampleRate;
          final kEnv = pow(1.0 - u, 2.4).toDouble();
          out[stepStart + j] += sin(kPhase) * 0.15 * kEnv;
        }
      }

      // Crisp Western train-brush snare on backbeats (1 and 3) + ghost shuffle
      if (beatSub == 1 || beatSub == 3) {
        final snareLen = (0.070 * sampleRate).round();
        for (var j = 0; j < snareLen && (stepStart + j) < totalSamples; j++) {
          final u = j / snareLen;
          final raw = percRng.nextDouble() * 2.0 - 1.0;
          brushFilter = brushFilter * 0.36 + raw * 0.64;
          final sEnv = pow(1.0 - u, 2.2).toDouble();
          out[stepStart + j] += (raw - brushFilter) * 0.11 * sEnv;
        }
        // Ghost brush tick halfway through step 3 for authentic gallop drive
        if (beatSub == 3) {
          final ghostStart = stepStart + ((stepSec * 0.5) * sampleRate).round();
          final ghostLen = (0.042 * sampleRate).round();
          for (var j = 0; j < ghostLen && (ghostStart + j) < totalSamples; j++) {
            final u = j / ghostLen;
            final raw = percRng.nextDouble() * 2.0 - 1.0;
            out[ghostStart + j] += raw * 0.048 * (1.0 - u);
          }
        }
      }
    }

    // 6. Soft analog limiter + micro fade-in/out at loop boundaries for zero click
    const edgeSamples = 96;
    for (var i = 0; i < totalSamples; i++) {
      final x = out[i];
      // Fast rational soft-clipper: x / (1 + |x| * 0.55)
      var shaped = (x * 1.15) / (1.0 + x.abs() * 0.55);
      if (i < edgeSamples) {
        shaped *= i / edgeSamples;
      } else if (i >= totalSamples - edgeSamples) {
        shaped *= (totalSamples - 1 - i) / edgeSamples;
      }
      out[i] = shaped.clamp(-0.95, 0.95);
    }
    return out;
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
