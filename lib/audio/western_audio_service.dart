import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../models/character_model.dart';
import '../models/meta_progression.dart';
import 'audio_backend_stub.dart'
    if (dart.library.js_interop) 'audio_backend_web.dart'
    if (dart.library.io) 'audio_backend_io.dart';
import 'audio_synthesizer.dart';

export 'audio_synthesizer.dart' show WesternMusicTrack, WesternSfxCue;

/// Centralized Wild West Sound Effects, Saloon/Duel Music, and Mobile/Web
/// Haptic Vibration coordinator.
class WesternAudioService {
  WesternAudioService._();

  static final WesternAudioService instance = WesternAudioService._();

  final AudioPlatformBackend _backend = createAudioPlatformBackend();
  final Map<WesternSfxCue, int> _lastCueMs = <WesternSfxCue, int>{};
  final Map<WesternSfxCue, int> _debugPlayedCounts = <WesternSfxCue, int>{};

  MetaProgression? _boundMeta;
  WesternMusicTrack _activeTrack = WesternMusicTrack.none;
  double _lastMusicVolume = -1.0;
  int _debugHapticCount = 0;

  WesternMusicTrack get activeMusicTrack => _activeTrack;
  int get debugHapticCount => _debugHapticCount;
  Map<WesternSfxCue, int> get debugPlayedCounts =>
      Map<WesternSfxCue, int>.unmodifiable(_debugPlayedCounts);

  bool get _isWidgetTest => WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  double get sfxVolume => _boundMeta?.settings.sfxVolume ?? 0.85;
  double get musicVolume => _boundMeta?.settings.musicVolume ?? 0.70;

  /// Binds [meta] so live changes to `sfxVolume` and `musicVolume` in
  /// `SettingsOverlay` take effect immediately.
  void bindMetaProgression(MetaProgression meta) {
    if (identical(_boundMeta, meta)) {
      return;
    }
    _boundMeta?.removeListener(_handleMetaChanged);
    _boundMeta = meta;
    _lastMusicVolume = meta.settings.musicVolume;
    meta.addListener(_handleMetaChanged);
  }

  void _handleMetaChanged() {
    final nextVol = musicVolume;
    if ((nextVol - _lastMusicVolume).abs() > 0.005) {
      _lastMusicVolume = nextVol;
      if (!_isWidgetTest) {
        _backend.updateMusicVolume(nextVol);
      }
    }
  }

  void resetDebugCounters() {
    _debugPlayedCounts.clear();
    _debugHapticCount = 0;
    _lastCueMs.clear();
  }

  /// Switches the looping background music (`saloonMenu`, `desertDuel`, `none`).
  void setMusicTrack(WesternMusicTrack track) {
    _activeTrack = track;
    if (_isWidgetTest) {
      return;
    }
    if (track == WesternMusicTrack.none) {
      _backend.stopMusic();
    } else {
      _backend.setMusic(track, musicVolume);
    }
  }

  /// Triggers crisp tactile haptic feedback on Mobile Apps (iOS/Android) AND
  /// Mobile Web browsers (`navigator.vibrate`).
  void triggerButtonHaptic({bool heavy = false}) {
    _debugHapticCount += 1;
    if (_isWidgetTest) {
      return;
    }
    if (heavy) {
      HapticFeedback.mediumImpact();
      _backend.vibrate(28);
    } else {
      HapticFeedback.selectionClick();
      _backend.vibrate(14);
    }
  }

  /// Plays [cue] scaled by `sfxVolume`, enforcing a short per-cue cooldown so
  /// high-speed 60 FPS Bullet Heaven volleys never clip or flood audio channels.
  void playSfx(WesternSfxCue cue, {int minIntervalMs = 55, double gain = 1.0}) {
    final vol = (sfxVolume * gain).clamp(0.0, 1.0);
    if (vol <= 0.005) {
      return;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final prevMs = _lastCueMs[cue];
    if (!_isWidgetTest && prevMs != null && (nowMs - prevMs) < minIntervalMs) {
      return;
    }
    _lastCueMs[cue] = nowMs;
    _debugPlayedCounts[cue] = (_debugPlayedCounts[cue] ?? 0) + 1;

    if (_isWidgetTest) {
      return;
    }
    _backend.playSfx(cue, vol);
  }

  // ---------------------------------------------------------------------------
  // Semantic Game & UI Audio Helpers
  // ---------------------------------------------------------------------------

  void playButtonTap({bool heavyHaptic = false}) {
    triggerButtonHaptic(heavy: heavyHaptic);
    playSfx(WesternSfxCue.buttonClick, minIntervalMs: 30);
  }

  void playWeaponVolley(String weaponId) {
    if (weaponId.contains('escopeta') || weaponId.contains('colosal')) {
      playSfx(WesternSfxCue.shotgunBlast, minIntervalMs: 85, gain: 0.72);
    } else if (weaponId.contains('galactica') ||
        weaponId.contains('cyborg') ||
        weaponId.contains('relampago') ||
        weaponId.contains('fantasma')) {
      playSfx(WesternSfxCue.laserZap, minIntervalMs: 75, gain: 0.65);
    } else if (weaponId.contains('lenguetazo') ||
        weaponId.contains('espada') ||
        weaponId.contains('garras') ||
        weaponId.contains('yodel')) {
      playSfx(WesternSfxCue.whipMelee, minIntervalMs: 80, gain: 0.68);
    } else {
      playSfx(WesternSfxCue.gunshot, minIntervalMs: 65, gain: 0.62);
    }
  }

  void playExplosion({bool heavy = false}) {
    if (heavy) {
      triggerButtonHaptic(heavy: true);
    }
    playSfx(
      WesternSfxCue.explosion,
      minIntervalMs: 90,
      gain: heavy ? 0.95 : 0.78,
    );
  }

  void playEnemyImpact({required bool isCrit}) {
    playSfx(
      isCrit ? WesternSfxCue.criticalHit : WesternSfxCue.enemyHit,
      minIntervalMs: isCrit ? 55 : 70,
      gain: isCrit ? 0.65 : 0.45,
    );
  }

  void playEnemyDefeated({required bool isBoss}) {
    if (isBoss) {
      playExplosion(heavy: true);
    } else {
      playSfx(WesternSfxCue.enemyDeath, minIntervalMs: 75, gain: 0.52);
    }
  }

  void playBossSpawnAlert() {
    triggerButtonHaptic(heavy: true);
    playSfx(WesternSfxCue.bossSpawn, minIntervalMs: 250);
  }

  void playPlayerHurt() {
    triggerButtonHaptic(heavy: true);
    playSfx(WesternSfxCue.playerHurt, minIntervalMs: 120, gain: 0.88);
  }

  void playPlayerDeathCollapse() {
    triggerButtonHaptic(heavy: true);
    playSfx(WesternSfxCue.playerDeath, minIntervalMs: 300);
  }

  void playCoinCollected() =>
      playSfx(WesternSfxCue.coinPickup, minIntervalMs: 45, gain: 0.65);

  void playXpCollected() =>
      playSfx(WesternSfxCue.xpPickup, minIntervalMs: 55, gain: 0.45);

  void playTokenCollected() {
    triggerButtonHaptic();
    playSfx(WesternSfxCue.tokenPickup, minIntervalMs: 80, gain: 0.85);
  }

  void playLevelUpDraft() {
    triggerButtonHaptic();
    playSfx(WesternSfxCue.levelUp, minIntervalMs: 150);
  }

  void playEvolutionOrChestFanfare() {
    triggerButtonHaptic(heavy: true);
    playSfx(WesternSfxCue.evolutionOrChest, minIntervalMs: 200);
  }

  void playCantinaPurchase() {
    triggerButtonHaptic();
    playSfx(WesternSfxCue.cantinaPurchase, minIntervalMs: 60);
  }

  void playAchievementUnlocked() {
    triggerButtonHaptic();
    playSfx(WesternSfxCue.achievementUnlock, minIntervalMs: 180, gain: 0.85);
  }

  void playSlotLeverPull() {
    triggerButtonHaptic(heavy: true);
    playSfx(WesternSfxCue.slotLeverPull, minIntervalMs: 80);
  }

  void playSlotReelLocked() {
    triggerButtonHaptic();
    playSfx(WesternSfxCue.slotReelStop, minIntervalMs: 50, gain: 0.80);
  }

  void playSlotRevealByRarity(CharacterRarity rarity) {
    triggerButtonHaptic(
      heavy:
          rarity == CharacterRarity.epic ||
          rarity == CharacterRarity.legendary,
    );
    switch (rarity) {
      case CharacterRarity.common:
        playSfx(WesternSfxCue.slotRevealCommon, minIntervalMs: 100);
      case CharacterRarity.rare:
        playSfx(WesternSfxCue.slotRevealRare, minIntervalMs: 100);
      case CharacterRarity.epic:
        playSfx(WesternSfxCue.slotRevealEpic, minIntervalMs: 100);
      case CharacterRarity.legendary:
        playSfx(WesternSfxCue.slotRevealLegendary, minIntervalMs: 100);
    }
  }
}
