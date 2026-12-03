import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../models/character_model.dart';
import '../models/meta_progression.dart';
import 'audio_backend_stub.dart'
    if (dart.library.js_interop) 'audio_backend_web.dart'
    if (dart.library.io) 'audio_backend_io.dart';
import 'audio_synthesizer.dart';

export 'audio_synthesizer.dart' show WesternMusicTrack, WesternSfxCue;

enum _SfxPriority { low, normal, high }

/// Centralized Wild West Sound Effects, Saloon/Duel Music, Concentration
/// Ducking, Anti-Saturation SFX Limiter, and Mobile/Web Haptic coordinator.
class WesternAudioService {
  WesternAudioService._();

  static final WesternAudioService instance = WesternAudioService._();

  /// Music multiplier applied while choosing Level-Up / Boss Poker cards so
  /// the player can concentrate without losing atmosphere (`28%` of normal).
  static const double concentrationDuckFactor = 0.28;

  /// Sliding window (`ms`) used to measure real-time combat SFX density and
  /// prevent audio channel clipping/stutter during massive endgame hordes.
  static const int _densityWindowMs = 115;
  static const int _maxCombatCuesPerWindow = 5;

  final AudioPlatformBackend _backend = createAudioPlatformBackend();
  final Map<WesternSfxCue, int> _lastCueMs = <WesternSfxCue, int>{};
  final Map<WesternSfxCue, int> _debugPlayedCounts = <WesternSfxCue, int>{};
  final List<int> _recentCombatSfxTimestamps = <int>[];

  MetaProgression? _boundMeta;
  WesternMusicTrack _activeTrack = WesternMusicTrack.none;
  bool _concentrationDucked = false;
  double _lastEffectiveMusicVolume = -1.0;
  int _debugHapticCount = 0;

  WesternMusicTrack get activeMusicTrack => _activeTrack;
  bool get isConcentrationDucked => _concentrationDucked;
  int get debugHapticCount => _debugHapticCount;
  Map<WesternSfxCue, int> get debugPlayedCounts =>
      Map<WesternSfxCue, int>.unmodifiable(_debugPlayedCounts);

  bool get _isWidgetTest => WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  double get sfxVolume => _boundMeta?.settings.sfxVolume ?? 0.85;
  double get musicVolume => _boundMeta?.settings.musicVolume ?? 0.70;
  double get effectiveMusicVolume => (musicVolume *
          (_concentrationDucked ? concentrationDuckFactor : 1.0))
      .clamp(0.0, 1.0);

  /// Binds [meta] so live changes to `sfxVolume` and `musicVolume` in
  /// `SettingsOverlay` take effect immediately.
  void bindMetaProgression(MetaProgression meta) {
    if (identical(_boundMeta, meta)) {
      return;
    }
    _boundMeta?.removeListener(_handleMetaChanged);
    _boundMeta = meta;
    _lastEffectiveMusicVolume = effectiveMusicVolume;
    meta.addListener(_handleMetaChanged);
  }

  void _handleMetaChanged() {
    _pushEffectiveMusicVolumeIfChanged();
  }

  void _pushEffectiveMusicVolumeIfChanged() {
    final nextVol = effectiveMusicVolume;
    if ((nextVol - _lastEffectiveMusicVolume).abs() > 0.005) {
      _lastEffectiveMusicVolume = nextVol;
      if (!_isWidgetTest && _activeTrack != WesternMusicTrack.none) {
        _backend.updateMusicVolume(nextVol);
      }
    }
  }

  /// Lowers background music volume during Level-Up / Poker Card selection for
  /// concentration, and restores full configured volume when combat resumes.
  void setConcentrationDucking(bool active) {
    if (_concentrationDucked == active) {
      return;
    }
    _concentrationDucked = active;
    _pushEffectiveMusicVolumeIfChanged();
  }

  void resetDebugCounters() {
    _debugPlayedCounts.clear();
    _debugHapticCount = 0;
    _lastCueMs.clear();
    _recentCombatSfxTimestamps.clear();
  }

  /// Switches the looping background music (`saloonMenu`, `desertDuel`, `none`).
  void setMusicTrack(WesternMusicTrack track) {
    _activeTrack = track;
    if (track != WesternMusicTrack.desertDuel) {
      _concentrationDucked = false;
    }
    _lastEffectiveMusicVolume = effectiveMusicVolume;
    if (_isWidgetTest) {
      return;
    }
    if (track == WesternMusicTrack.none) {
      _backend.stopMusic();
    } else {
      _backend.setMusic(track, _lastEffectiveMusicVolume);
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

  static _SfxPriority _priorityOf(WesternSfxCue cue) {
    switch (cue) {
      case WesternSfxCue.buttonClick:
      case WesternSfxCue.bossSpawn:
      case WesternSfxCue.playerHurt:
      case WesternSfxCue.playerDeath:
      case WesternSfxCue.levelUp:
      case WesternSfxCue.evolutionOrChest:
      case WesternSfxCue.cantinaPurchase:
      case WesternSfxCue.achievementUnlock:
      case WesternSfxCue.slotLeverPull:
      case WesternSfxCue.slotReelStop:
      case WesternSfxCue.slotRevealCommon:
      case WesternSfxCue.slotRevealRare:
      case WesternSfxCue.slotRevealEpic:
      case WesternSfxCue.slotRevealLegendary:
        return _SfxPriority.high;
      case WesternSfxCue.gunshot:
      case WesternSfxCue.shotgunBlast:
      case WesternSfxCue.laserZap:
      case WesternSfxCue.whipMelee:
      case WesternSfxCue.explosion:
      case WesternSfxCue.tokenPickup:
      case WesternSfxCue.coinPickup:
        return _SfxPriority.normal;
      case WesternSfxCue.enemyHit:
      case WesternSfxCue.criticalHit:
      case WesternSfxCue.enemyDeath:
      case WesternSfxCue.xpPickup:
        return _SfxPriority.low;
    }
  }

  /// Plays [cue] scaled by `sfxVolume`, enforcing priority-aware per-cue
  /// cooldowns, a global combat concurrency budget, and automatic burst
  /// attenuation so massive hordes + multi-weapon volleys never glitch audio.
  void playSfx(WesternSfxCue cue, {int minIntervalMs = 55, double gain = 1.0}) {
    final baseVol = (sfxVolume * gain).clamp(0.0, 1.0);
    if (baseVol <= 0.005) {
      return;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final priority = _priorityOf(cue);

    // Purge expired timestamps outside the sliding density window.
    while (_recentCombatSfxTimestamps.isNotEmpty &&
        (nowMs - _recentCombatSfxTimestamps.first) > _densityWindowMs) {
      _recentCombatSfxTimestamps.removeAt(0);
    }
    final activeDensity = _recentCombatSfxTimestamps.length;

    // Dynamically stretch cooldowns for repetitive combat sounds during swarms.
    final densityScale = priority == _SfxPriority.low
        ? (1.0 + activeDensity * 0.38)
        : (priority == _SfxPriority.normal
              ? (1.0 + activeDensity * 0.18)
              : 1.0);
    final effectiveInterval = (minIntervalMs * densityScale).round();

    final prevMs = _lastCueMs[cue];
    if (prevMs != null && (nowMs - prevMs) < effectiveInterval) {
      return;
    }

    // Drop low/normal combat micro-cues if voice budget is saturated,
    // preserving headroom for UI, player hurt, level-up, and boss alerts.
    if (priority == _SfxPriority.low && activeDensity >= 3) {
      return;
    }
    if (priority == _SfxPriority.normal &&
        activeDensity >= _maxCombatCuesPerWindow) {
      return;
    }

    var finalVol = baseVol;
    if (priority != _SfxPriority.high) {
      if (activeDensity >= 2) {
        final attenuation = (1.0 - (activeDensity - 1) * 0.11).clamp(0.58, 1.0);
        finalVol = (baseVol * attenuation).clamp(0.01, 1.0);
      }
      _recentCombatSfxTimestamps.add(nowMs);
    }

    _lastCueMs[cue] = nowMs;
    _debugPlayedCounts[cue] = (_debugPlayedCounts[cue] ?? 0) + 1;

    if (_isWidgetTest) {
      return;
    }

    _backend.playSfx(cue, finalVol);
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
      playSfx(WesternSfxCue.shotgunBlast, minIntervalMs: 110, gain: 0.68);
    } else if (weaponId.contains('galactica') ||
        weaponId.contains('cyborg') ||
        weaponId.contains('relampago') ||
        weaponId.contains('fantasma')) {
      playSfx(WesternSfxCue.laserZap, minIntervalMs: 95, gain: 0.60);
    } else if (weaponId.contains('lenguetazo') ||
        weaponId.contains('espada') ||
        weaponId.contains('garras') ||
        weaponId.contains('yodel')) {
      playSfx(WesternSfxCue.whipMelee, minIntervalMs: 100, gain: 0.64);
    } else {
      playSfx(WesternSfxCue.gunshot, minIntervalMs: 85, gain: 0.58);
    }
  }

  void playExplosion({bool heavy = false}) {
    if (heavy) {
      triggerButtonHaptic(heavy: true);
    }
    playSfx(
      WesternSfxCue.explosion,
      minIntervalMs: 115,
      gain: heavy ? 0.90 : 0.72,
    );
  }

  void playEnemyImpact({required bool isCrit}) {
    playSfx(
      isCrit ? WesternSfxCue.criticalHit : WesternSfxCue.enemyHit,
      minIntervalMs: isCrit ? 90 : 120,
      gain: isCrit ? 0.55 : 0.36,
    );
  }

  void playEnemyDefeated({required bool isBoss}) {
    if (isBoss) {
      playExplosion(heavy: true);
    } else {
      playSfx(WesternSfxCue.enemyDeath, minIntervalMs: 105, gain: 0.46);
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
      playSfx(WesternSfxCue.coinPickup, minIntervalMs: 75, gain: 0.58);

  void playXpCollected() =>
      playSfx(WesternSfxCue.xpPickup, minIntervalMs: 95, gain: 0.38);

  void playTokenCollected() {
    triggerButtonHaptic();
    playSfx(WesternSfxCue.tokenPickup, minIntervalMs: 85, gain: 0.85);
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
