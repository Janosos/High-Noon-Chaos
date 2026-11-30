import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../audio/western_audio_service.dart';
import '../../models/enemy_model.dart';
import '../../models/game_session_state.dart';
import '../components/enemy_component.dart';
import '../high_noon_game.dart';

/// Orchestrates Bullet Heaven horde pressure strictly via `EnemyPool`:
/// - Spawns enemies just outside `camera.visibleWorldRect`.
/// - Scales spawn rate & enemy stats every minute while progressively unlocking
///   Bandidos -> Escorpiones -> Cactus Mutantes -> Buitres -> Esqueletos Vaqueros.
/// - Spawns a Boss (`boss_sheriff_skull` / `boss_scorpion_king`) every 3 minutes
///   (`3:00`, `6:00`, `9:00`...).
/// - Relocates stranded enemies far behind the viewport to sustain relentless pressure.
class WaveDirector extends Component with HasGameReference<HighNoonGame> {
  WaveDirector({Random? rng}) : _rng = rng ?? Random(1873);

  static const double bossIntervalSeconds = 180.0;
  static const double spawnPerimeterMargin = 76.0;
  static const int maxActiveRegularEnemies = 220;

  final Random _rng;
  final Vector2 _spawnScratch = Vector2.zero();

  double _spawnAccumulator = 0.0;
  double _relocateCheckTimer = 0.0;
  double _nextBossMilestoneSeconds = bossIntervalSeconds;
  int _bossesSpawned = 0;
  int _lastWholeMinute = 0;

  int get bossesSpawned => _bossesSpawned;
  double get nextBossMilestoneSeconds => _nextBossMilestoneSeconds;

  /// Resets wave timers and spawns a small opening welcoming party of outlaws.
  void resetForRun({bool spawnInitialSkirmish = true}) {
    _spawnAccumulator = 0.0;
    _relocateCheckTimer = 0.0;
    _nextBossMilestoneSeconds = bossIntervalSeconds;
    _bossesSpawned = 0;
    _lastWholeMinute = 0;

    if (spawnInitialSkirmish) {
      for (var i = 0; i < 4; i++) {
        spawnRegularEnemy(overrideArchetype: EnemyCatalog.bandit);
      }
    }
  }

  /// Returns regular enemy archetypes unlocked at [elapsedMinutes].
  List<EnemyArchetype> unlockedArchetypesForMinute(double elapsedMinutes) {
    final unlocked = <EnemyArchetype>[];
    for (final archetype in EnemyCatalog.regularEnemies) {
      if (elapsedMinutes >= archetype.minSpawnMinute) {
        unlocked.add(archetype);
      }
    }
    if (unlocked.isEmpty) {
      unlocked.add(EnemyCatalog.bandit);
    }
    return unlocked;
  }

  /// Effective enemies-per-second rate at [elapsedMinutes]:
  /// - Applies a gentler opening pace (`0.55x -> 0.72x`) strictly during the
  ///   first `1.5` minutes (`0:00` to `01:30`), returning to `1.0x` afterward.
  /// - Incorporates hero density passives (e.g. Arturo `+10%`).
  double currentSpawnRatePerSecond(double elapsedMinutes) {
    final clampedMin = max(0.0, elapsedMinutes);
    final minuteIdx = clampedMin.floor();
    final baseRate =
        2.35 + (minuteIdx * 1.20) + (minuteIdx * minuteIdx * 0.14);
    final earlyPacingFactor = clampedMin < 1.5
        ? (0.55 + (clampedMin / 1.5) * 0.17)
        : 1.0;
    final densityMult = game.playerComponent?.enemyDensityMultiplier ?? 1.0;
    return baseRate * earlyPacingFactor * densityMult;
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing ||
        (game.playerComponent?.isDead ?? false)) {
      return;
    }

    final elapsedSeconds = game.sessionState.exactElapsedSeconds;
    final elapsedMinutes = elapsedSeconds / 60.0;

    // 1. Check 3-minute Boss milestones (3:00, 6:00, 9:00, ...).
    while (elapsedSeconds >= _nextBossMilestoneSeconds) {
      spawnMilestoneBoss(atElapsedMinutes: elapsedMinutes);
      WesternAudioService.instance.playBossSpawnAlert();
      _nextBossMilestoneSeconds += bossIntervalSeconds;
    }

    // 2. Minute-transition surge wave (gentler at minute 1:00 inside early 1.5m window).
    final wholeMinute = elapsedMinutes.floor();
    if (wholeMinute > _lastWholeMinute) {
      _lastWholeMinute = wholeMinute;
      final burstCount = wholeMinute == 1
          ? 3
          : min(14, 4 + wholeMinute * 2);
      for (var i = 0; i < burstCount; i++) {
        if (game.enemyPool.activeCount >= maxActiveRegularEnemies) {
          break;
        }
        spawnRegularEnemy(atElapsedMinutes: elapsedMinutes);
      }
    }

    // 3. Continuous perimeter horde spawning.
    final rate = currentSpawnRatePerSecond(elapsedMinutes);
    _spawnAccumulator += rate * dt;
    while (_spawnAccumulator >= 1.0) {
      _spawnAccumulator -= 1.0;
      if (game.enemyPool.activeCount < maxActiveRegularEnemies) {
        spawnRegularEnemy(atElapsedMinutes: elapsedMinutes);
      }
    }

    // 4. Relocate enemies stranded far behind the camera viewport.
    _relocateCheckTimer += dt;
    if (_relocateCheckTimer >= 0.40) {
      _relocateCheckTimer = 0.0;
      _relocateFarEnemies();
    }
  }

  /// Acquires and spawns a regular enemy just outside the camera viewport.
  EnemyComponent spawnRegularEnemy({
    EnemyArchetype? overrideArchetype,
    double? atElapsedMinutes,
  }) {
    final minutes = atElapsedMinutes ?? game.sessionState.elapsedMinutes;
    final chosen = overrideArchetype ?? _pickWeightedArchetype(minutes);
    _computeOffscreenPerimeterPoint(_spawnScratch);

    final enemy = game.enemyPool.acquire(mountTo: game.world);
    enemy.spawn(
      archetype: chosen,
      spawnPosition: _spawnScratch,
      elapsedMinutes: minutes,
      weavePhase: _rng.nextDouble() * pi * 2.0,
    );
    return enemy;
  }

  /// Acquires and spawns the next 3-minute Boss outside the camera viewport.
  EnemyComponent spawnMilestoneBoss({
    EnemyArchetype? overrideBoss,
    double? atElapsedMinutes,
  }) {
    final minutes = atElapsedMinutes ?? game.sessionState.elapsedMinutes;
    final bossArchetype =
        overrideBoss ?? EnemyCatalog.bossForIndex(_bossesSpawned);
    _bossesSpawned += 1;

    _computeOffscreenPerimeterPoint(_spawnScratch);
    final boss = game.enemyPool.acquire(mountTo: game.world);
    boss.spawn(
      archetype: bossArchetype,
      spawnPosition: _spawnScratch,
      elapsedMinutes: minutes,
      weavePhase: _rng.nextDouble() * pi * 2.0,
    );

    game.juiceManager.triggerScreenShake(intensity: 10.5, duration: 0.34);
    return boss;
  }

  EnemyArchetype _pickWeightedArchetype(double elapsedMinutes) {
    var totalWeight = 0;
    for (final arch in EnemyCatalog.regularEnemies) {
      if (elapsedMinutes >= arch.minSpawnMinute) {
        totalWeight += arch.spawnWeight;
      }
    }
    if (totalWeight <= 0) {
      return EnemyCatalog.bandit;
    }

    var roll = _rng.nextInt(totalWeight);
    for (final arch in EnemyCatalog.regularEnemies) {
      if (elapsedMinutes < arch.minSpawnMinute) {
        continue;
      }
      if (roll < arch.spawnWeight) {
        return arch;
      }
      roll -= arch.spawnWeight;
    }
    return EnemyCatalog.bandit;
  }

  Rect _effectiveViewportWorldRect() {
    final visible = game.camera.visibleWorldRect;
    if (visible.width > 80.0 && visible.height > 80.0) {
      return visible;
    }
    final center = game.followedTarget.position;
    return Rect.fromCenter(
      center: Offset(center.x, center.y),
      width: 1280.0,
      height: 720.0,
    );
  }

  void _computeOffscreenPerimeterPoint(Vector2 out) {
    final rect = _effectiveViewportWorldRect();
    final left = rect.left - spawnPerimeterMargin;
    final right = rect.right + spawnPerimeterMargin;
    final top = rect.top - spawnPerimeterMargin;
    final bottom = rect.bottom + spawnPerimeterMargin;

    final side = _rng.nextInt(4);
    final t = _rng.nextDouble();
    switch (side) {
      case 0: // Top edge
        out.setValues(left + (right - left) * t, top);
      case 1: // Bottom edge
        out.setValues(left + (right - left) * t, bottom);
      case 2: // Left edge
        out.setValues(left, top + (bottom - top) * t);
      default: // Right edge
        out.setValues(right, top + (bottom - top) * t);
    }
  }

  void _relocateFarEnemies() {
    final rect = _effectiveViewportWorldRect();
    final halfDiag =
        sqrt(rect.width * rect.width + rect.height * rect.height) * 0.5;
    final maxDist = max(halfDiag + 340.0, 1040.0);
    final maxDistSq = maxDist * maxDist;
    final center = game.followedTarget.position;

    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - center.x;
      final dy = enemy.position.y - center.y;
      if (dx * dx + dy * dy > maxDistSq) {
        _computeOffscreenPerimeterPoint(_spawnScratch);
        enemy.position.setFrom(_spawnScratch);
      }
    }
  }
}
