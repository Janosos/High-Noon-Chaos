import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/sprite.dart';

import '../../assets/asset_paths.dart';
import '../../models/enemy_model.dart';
import '../../models/game_session_state.dart';
import '../../ui/theme/western_cartoon_theme.dart';
import '../high_noon_game.dart';
import '../pools/object_pool.dart';
import 'floating_text_component.dart';

/// Event payload emitted via `HighNoonGame.onEnemyKilled` whenever an enemy or
/// boss is defeated (ready for Phase 4 XP stars, gold coins, and boss chests).
class EnemyKilledEvent {
  const EnemyKilledEvent({
    required this.archetype,
    required this.worldPosition,
    required this.xpReward,
    required this.xpTier,
    required this.goldDropChance,
    required this.goldAmount,
    required this.isBoss,
    required this.dropsBossChest,
    this.enemySerial = 0,
  });

  final EnemyArchetype archetype;
  final Vector2 worldPosition;
  final int xpReward;
  final XpStarTier xpTier;
  final double goldDropChance;
  final int goldAmount;
  final bool isBoss;
  final bool dropsBossChest;
  final int enemySerial;
}

class _CachedEnemyAnimations {
  _CachedEnemyAnimations({required this.idle, required this.walk});

  final SpriteAnimation idle;
  final SpriteAnimation walk;
}

/// Pooled enemy & boss actor (`PoolRegistry.keyEnemies`).
///
/// Supports all 5 regular enemies (`64x64` x8) and 2 bosses (`96x96` x8),
/// steering AI with soft neighbor separation, knockback physics, burn/venom
/// DoT ticks, and an allocation-free 90ms white hit-flash.
class EnemyComponent extends PositionComponent
    with HasGameReference<HighNoonGame>, CollisionCallbacks, Poolable {
  EnemyComponent()
    : super(
        size: Vector2.all(AssetPaths.standardFrameSize),
        anchor: Anchor.center,
        priority: 10,
      );

  static const double hitFlashDurationSeconds = 0.09;
  static int _globalSpawnSerial = 0;

  static final Map<EnemyId, _CachedEnemyAnimations> _animationCache =
      <EnemyId, _CachedEnemyAnimations>{};

  static final Paint _normalPaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _whiteFlashPaint = Paint()
    ..colorFilter = const ColorFilter.mode(
      Color(0xEBFFFFFF),
      BlendMode.srcATop,
    )
    ..filterQuality = FilterQuality.low;
  static final Paint _venomTintPaint = Paint()
    ..colorFilter = const ColorFilter.mode(
      Color(0x584CE84C),
      BlendMode.srcATop,
    )
    ..filterQuality = FilterQuality.low;
  static final Paint _burnTintPaint = Paint()
    ..colorFilter = const ColorFilter.mode(
      Color(0x5CFF6A1A),
      BlendMode.srcATop,
    )
    ..filterQuality = FilterQuality.low;
  static final Paint _bossWindupPaint = Paint()
    ..colorFilter = const ColorFilter.mode(
      Color(0x66FF2929),
      BlendMode.srcATop,
    )
    ..filterQuality = FilterQuality.low;
  static final Paint _stunTintPaint = Paint()
    ..colorFilter = const ColorFilter.mode(
      Color(0x70FFF066),
      BlendMode.srcATop,
    )
    ..filterQuality = FilterQuality.low;
  static final Paint _stunHaloPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;
  static final Paint _stunStarPaint = Paint()
    ..color = const Color(0xFFFFF799);

  static final Paint _shadowPaint = Paint()..color = const Color(0x3D1E120A);
  static final Paint _fallbackFillPaint = Paint()
    ..color = WesternCartoonTheme.banditCrimson;
  static final Paint _fallbackBossPaint = Paint()
    ..color = WesternCartoonTheme.evolvedViolet;
  static final Paint _outlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  static final Paint _hpBgPaint = Paint()..color = const Color(0xCC1E120A);
  static final Paint _hpFillPaint = Paint()
    ..color = WesternCartoonTheme.banditCrimson;

  late final CircleHitbox _hitbox = CircleHitbox(
    radius: 18.0,
    anchor: Anchor.center,
    position: Vector2.all(32.0),
    collisionType: CollisionType.inactive,
  );

  EnemyArchetype _archetype = EnemyCatalog.bandit;
  int _spawnSerial = 0;
  bool _isAlive = false;
  bool _facingLeft = false;

  double _maxHp = 32.0;
  double _currentHp = 32.0;
  double _moveSpeed = 84.0;
  double _contactDamage = 9.0;
  int _xpReward = 6;
  double _goldDropChance = 0.14;
  int _goldAmount = 3;

  double _hitFlashTimer = 0.0;
  double _aiTime = 0.0;
  double _weavePhase = 0.0;

  // Boss charge state
  double _bossChargeCooldown = 3.8;
  double _bossWindupTimer = 0.0;
  double _bossDashTimer = 0.0;
  final Vector2 _bossDashDir = Vector2(1.0, 0.0);

  // Knockback & steering scratch vectors (zero per-frame allocations)
  final Vector2 _knockbackVelocity = Vector2.zero();
  final Vector2 _desiredDir = Vector2.zero();
  final Vector2 _separationPush = Vector2.zero();
  final Vector2 _renderZeroPos = Vector2.zero();

  // Status DoTs (Burn & Venom)
  double _burnRemaining = 0.0;
  double _burnDps = 0.0;
  double _burnTickAccumulator = 0.0;

  double _venomRemaining = 0.0;
  double _venomDps = 0.0;
  double _venomTickAccumulator = 0.0;

  double _stunRemaining = 0.0;

  SpriteAnimationTicker? _idleTicker;
  SpriteAnimationTicker? _walkTicker;
  bool _isMoving = true;

  EnemyArchetype get archetype => _archetype;
  int get spawnSerial => _spawnSerial;
  bool get isAlive => _isAlive && isPooledActive;
  double get maxHp => _maxHp;
  double get currentHp => _currentHp;
  double get hpRatio => _maxHp <= 0 ? 0.0 : (_currentHp / _maxHp).clamp(0.0, 1.0);
  double get moveSpeed => _moveSpeed;
  double get contactDamage => _contactDamage;
  int get xpReward => _xpReward;
  double get goldDropChance => _goldDropChance;
  int get goldAmount => _goldAmount;
  bool get isFlashingWhite => _hitFlashTimer > 0.0;
  bool get isPoisoned => _venomRemaining > 0.0;
  bool get isBurning => _burnRemaining > 0.0;
  bool get isStunned => _stunRemaining > 0.0;
  double get stunRemaining => _stunRemaining;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    if (!_hitbox.isMounted) {
      await add(_hitbox);
    }
  }

  @override
  void onAcquire() {
    _spawnSerial = ++_globalSpawnSerial;
    _isAlive = true;
    _hitFlashTimer = 0.0;
    _aiTime = 0.0;
    _bossChargeCooldown = 3.6;
    _bossWindupTimer = 0.0;
    _bossDashTimer = 0.0;
    _knockbackVelocity.setZero();
    _burnRemaining = 0.0;
    _burnDps = 0.0;
    _burnTickAccumulator = 0.0;
    _venomRemaining = 0.0;
    _venomDps = 0.0;
    _venomTickAccumulator = 0.0;
    _stunRemaining = 0.0;
  }

  @override
  void onRelease() {
    _isAlive = false;
    _hitFlashTimer = 0.0;
    _burnRemaining = 0.0;
    _venomRemaining = 0.0;
    _stunRemaining = 0.0;
    _knockbackVelocity.setZero();
    _hitbox.collisionType = CollisionType.inactive;
  }

  /// Configures this pooled instance for a specific [EnemyArchetype] and wave minute.
  void spawn({
    required EnemyArchetype archetype,
    required Vector2 spawnPosition,
    required double elapsedMinutes,
    double weavePhase = 0.0,
  }) {
    _archetype = archetype;
    _weavePhase = weavePhase;
    priority = archetype.isBoss ? 12 : 10;

    final scaled = archetype.scaleForMinute(elapsedMinutes);
    _maxHp = scaled.maxHp;
    _currentHp = scaled.maxHp;
    _moveSpeed = scaled.moveSpeed;
    _contactDamage = scaled.contactDamage;
    _xpReward = scaled.xpReward;
    _goldDropChance = scaled.goldDropChance;
    _goldAmount = scaled.goldAmount;

    size.setAll(archetype.frameSize);
    position.setFrom(spawnPosition);

    _hitbox.radius = archetype.hitboxRadius;
    _hitbox.position.setValues(
      archetype.frameSize * 0.5,
      archetype.frameSize * 0.54,
    );
    _hitbox.collisionType = CollisionType.passive;

    _bindAnimationsFor(archetype);

    if (archetype.isBoss) {
      game.sessionState.updateBossHud(bossName: archetype.name, hpRatio: 1.0);
    }
  }

  void _bindAnimationsFor(EnemyArchetype targetArchetype) {
    var cached = _animationCache[targetArchetype.id];
    if (cached == null) {
      final key = targetArchetype.spriteSheetFlamePath;
      if (game.images.containsKey(key)) {
        final image = game.images.fromCache(key);
        final frameVec = Vector2.all(targetArchetype.frameSize);
        final idleAnim = SpriteAnimation.fromFrameData(
          image,
          SpriteAnimationData.sequenced(
            amount: AssetPaths.idleFrameCount,
            stepTime: 0.16,
            textureSize: frameVec,
          ),
        );
        final walkAnim = SpriteAnimation.fromFrameData(
          image,
          SpriteAnimationData.sequenced(
            amount: AssetPaths.walkFrameCount,
            stepTime: 0.11,
            textureSize: frameVec,
            texturePosition: Vector2(
              AssetPaths.walkStartFrame * targetArchetype.frameSize,
              0.0,
            ),
          ),
        );
        cached = _CachedEnemyAnimations(idle: idleAnim, walk: walkAnim);
        _animationCache[targetArchetype.id] = cached;
      }
    }

    if (cached != null) {
      _idleTicker = cached.idle.createTicker();
      _walkTicker = cached.walk.createTicker();
    } else {
      _idleTicker = null;
      _walkTicker = null;
    }
  }

  /// Applies direct or DoT damage to this enemy.
  void takeDamage(
    double rawDamage, {
    bool isCritical = false,
    FloatingTextKind textKind = FloatingTextKind.normal,
    Vector2? knockbackImpulse,
    bool triggerFlash = true,
  }) {
    if (!isAlive || rawDamage <= 0.0) {
      return;
    }

    final effectiveDamage =
        game.playerComponent?.modifyDamageAgainstEnemy(this, rawDamage) ??
        rawDamage;

    _currentHp = max(0.0, _currentHp - effectiveDamage);
    if (triggerFlash) {
      _hitFlashTimer = hitFlashDurationSeconds;
    }

    if (knockbackImpulse != null) {
      applyKnockback(knockbackImpulse);
    }

    final effectiveKind = isCritical ? FloatingTextKind.critical : textKind;
    game.spawnFloatingDamage(
      amount: effectiveDamage,
      worldPosition: position,
      kind: effectiveKind,
    );

    if (triggerFlash &&
        (effectiveKind == FloatingTextKind.normal ||
            effectiveKind == FloatingTextKind.critical)) {
      game.juiceManager.emitHitSparks(position, isCrit: isCritical);
    }

    if (_archetype.isBoss && _currentHp > 0.0) {
      game.sessionState.updateBossHud(
        bossName: _archetype.name,
        hpRatio: hpRatio,
      );
    }

    if (_currentHp <= 0.0) {
      _die();
    }
  }

  void applyKnockback(Vector2 impulse) {
    if (!isAlive) {
      return;
    }
    final factor = (1.0 - _archetype.knockbackResistance).clamp(0.0, 1.0);
    if (factor <= 0.0) {
      return;
    }
    _knockbackVelocity.x += impulse.x * factor;
    _knockbackVelocity.y += impulse.y * factor;
  }

  void applyBurn({required double dps, required double duration}) {
    if (!isAlive || dps <= 0.0 || duration <= 0.0) {
      return;
    }
    _burnDps = max(_burnDps, dps);
    _burnRemaining = max(_burnRemaining, duration);
  }

  void applyVenom({required double dps, required double duration}) {
    if (!isAlive || dps <= 0.0 || duration <= 0.0) {
      return;
    }
    _venomDps = max(_venomDps, dps);
    _venomRemaining = max(_venomRemaining, duration);
  }

  /// Stuns this enemy for [duration] seconds (e.g. `jessie_mediodia` flashbang).
  void applyStun(double duration) {
    if (!isAlive || duration <= 0.0) {
      return;
    }
    _stunRemaining = max(_stunRemaining, duration);
  }

  void _die() {
    if (!_isAlive) {
      return;
    }
    _isAlive = false;
    _hitbox.collisionType = CollisionType.inactive;
    game.handleEnemyKilled(this);
  }

  @override
  void update(double dt) {
    if (!isAlive || game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _aiTime += dt;
    if (_hitFlashTimer > 0.0) {
      _hitFlashTimer = max(0.0, _hitFlashTimer - dt);
    }

    _updateStatusEffects(dt);
    if (!isAlive) {
      return;
    }

    _updateMovementAndSteering(dt);

    if (_isMoving) {
      _walkTicker?.update(dt);
    } else {
      _idleTicker?.update(dt);
    }
  }

  void _updateStatusEffects(double dt) {
    if (_stunRemaining > 0.0) {
      _stunRemaining = max(0.0, _stunRemaining - dt);
    }

    if (_burnRemaining > 0.0) {
      _burnRemaining = max(0.0, _burnRemaining - dt);
      _burnTickAccumulator += dt;
      if (_burnTickAccumulator >= 0.45) {
        final tickDamage = _burnDps * _burnTickAccumulator;
        _burnTickAccumulator = 0.0;
        game.juiceManager.emitFireEmbers(
          position,
          radius: _archetype.hitboxRadius,
          count: 1,
        );
        takeDamage(
          tickDamage,
          textKind: FloatingTextKind.burn,
          triggerFlash: false,
        );
        if (!isAlive) {
          return;
        }
      }
    }

    if (_venomRemaining > 0.0) {
      _venomRemaining = max(0.0, _venomRemaining - dt);
      _venomTickAccumulator += dt;
      if (_venomTickAccumulator >= 0.50) {
        final tickDamage = _venomDps * _venomTickAccumulator;
        _venomTickAccumulator = 0.0;
        game.juiceManager.emitVenomBubbles(position, count: 1);
        takeDamage(
          tickDamage,
          textKind: FloatingTextKind.venom,
          triggerFlash: false,
        );
      }
    }
  }

  void _updateMovementAndSteering(double dt) {
    final targetPos = game.followedTarget.position;
    final dx = targetPos.x - position.x;
    final dy = targetPos.y - position.y;
    final distSq = dx * dx + dy * dy;

    if (_stunRemaining > 0.0) {
      // Stunned enemies cannot advance or wind up dashes; only residual knockback decays.
      position.x += _knockbackVelocity.x * dt;
      position.y += _knockbackVelocity.y * dt;
      _knockbackVelocity.scale(exp(-10.0 * dt));
      _isMoving = false;
      return;
    }

    var speedMultiplier = _venomRemaining > 0.0 ? 0.82 : 1.0;

    if (distSq > 1.0) {
      final invDist = 1.0 / sqrt(distSq);
      _desiredDir.setValues(dx * invDist, dy * invDist);
    } else {
      _desiredDir.setZero();
    }

    switch (_archetype.behavior) {
      case EnemyBehaviorType.relentlessChase:
      case EnemyBehaviorType.armoredBrute:
        break;
      case EnemyBehaviorType.venomSwarm:
        // Skittering perpendicular zig-zag.
        final perpX = -_desiredDir.y;
        final perpY = _desiredDir.x;
        final wave = sin(_aiTime * 6.8 + _weavePhase) * 0.46;
        _desiredDir.x += perpX * wave;
        _desiredDir.y += perpY * wave;
        if (_desiredDir.length2 > 0.001) {
          _desiredDir.normalize();
        }
      case EnemyBehaviorType.aerialDiver:
        // Periodic aerial swoop speed bursts.
        final swoop = max(0.0, sin(_aiTime * 3.4 + _weavePhase));
        speedMultiplier *= 1.0 + swoop * 0.38;
      case EnemyBehaviorType.bossEnforcer:
        if (_bossDashTimer > 0.0) {
          _bossDashTimer -= dt;
          _desiredDir.setFrom(_bossDashDir);
          speedMultiplier *= 2.25;
        } else if (_bossWindupTimer > 0.0) {
          _bossWindupTimer -= dt;
          if (_bossWindupTimer <= 0.0) {
            _bossDashDir.setFrom(_desiredDir);
            if (_bossDashDir.isZero()) {
              _bossDashDir.setValues(1.0, 0.0);
            }
            _bossDashTimer = 0.65;
            game.juiceManager.triggerScreenShake(
              intensity: 5.5,
              duration: 0.18,
            );
          } else {
            speedMultiplier *= 0.22;
          }
        } else {
          _bossChargeCooldown -= dt;
          if (_bossChargeCooldown <= 0.0 && distSq < 520.0 * 520.0) {
            _bossWindupTimer = 0.42;
            _bossChargeCooldown = 4.4;
          }
        }
    }

    // Lightweight soft separation from nearby active enemies (capped scan for O(1) bound).
    _computeSoftSeparation();

    final moveVx =
        (_desiredDir.x + _separationPush.x) * (_moveSpeed * speedMultiplier) +
        _knockbackVelocity.x;
    final moveVy =
        (_desiredDir.y + _separationPush.y) * (_moveSpeed * speedMultiplier) +
        _knockbackVelocity.y;

    position.x += moveVx * dt;
    position.y += moveVy * dt;

    final damp = exp(-10.0 * dt);
    _knockbackVelocity.scale(damp);

    if (dx.abs() > 2.5) {
      _facingLeft = dx < 0.0;
    }
    _isMoving = (moveVx * moveVx + moveVy * moveVy) > 16.0;
  }

  void _computeSoftSeparation() {
    _separationPush.setZero();
    if (_archetype.behavior == EnemyBehaviorType.aerialDiver) {
      return;
    }

    final myRadius = _archetype.hitboxRadius;
    var checked = 0;
    for (final other in game.enemyPool.unsafeActiveSet) {
      if (identical(other, this) || !other.isAlive) {
        continue;
      }
      final ox = position.x - other.position.x;
      final oy = position.y - other.position.y;
      final minSep = (myRadius + other.archetype.hitboxRadius) * 0.92;
      final distSq = ox * ox + oy * oy;
      if (distSq > 0.01 && distSq < minSep * minSep) {
        final dist = sqrt(distSq);
        final strength = (minSep - dist) / minSep;
        _separationPush.x += (ox / dist) * strength * 0.75;
        _separationPush.y += (oy / dist) * strength * 0.75;
      }
      checked += 1;
      if (checked >= 18) {
        break;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (!isAlive) {
      return;
    }

    final halfW = size.x * 0.5;
    final shadowWidth = size.x * 0.34;
    final shadowHeight = size.y * 0.11;

    // Cartoon ground shadow oval.
    canvas.save();
    canvas.translate(halfW, size.y * 0.86);
    canvas.scale(shadowWidth, shadowHeight);
    canvas.drawCircle(Offset.zero, 1.0, _shadowPaint);
    canvas.restore();

    final Paint activePaint;
    if (_hitFlashTimer > 0.0) {
      activePaint = _whiteFlashPaint;
    } else if (_stunRemaining > 0.0) {
      activePaint = _stunTintPaint;
    } else if (_bossWindupTimer > 0.0) {
      activePaint = _bossWindupPaint;
    } else if (_burnRemaining > 0.0) {
      activePaint = _burnTintPaint;
    } else if (_venomRemaining > 0.0) {
      activePaint = _venomTintPaint;
    } else {
      activePaint = _normalPaint;
    }

    final ticker = _isMoving
        ? (_walkTicker ?? _idleTicker)
        : (_idleTicker ?? _walkTicker);

    if (ticker != null) {
      final sprite = ticker.getSprite();
      canvas.save();
      if (_facingLeft) {
        canvas.translate(size.x, 0.0);
        canvas.scale(-1.0, 1.0);
      }
      sprite.render(
        canvas,
        position: _renderZeroPos,
        size: size,
        overridePaint: activePaint,
      );
      canvas.restore();
    } else {
      final center = Offset(halfW, size.y * 0.52);
      final fill = _hitFlashTimer > 0.0
          ? (Paint()..color = const Color(0xFFFFFFFF))
          : (_archetype.isBoss ? _fallbackBossPaint : _fallbackFillPaint);
      canvas.drawCircle(center, _archetype.hitboxRadius, fill);
      canvas.drawCircle(center, _archetype.hitboxRadius, _outlinePaint);
    }

    // Mini overhead HP bar for damaged elites / bosses.
    if (_archetype.isBoss || _currentHp < _maxHp * 0.99) {
      final barW = _archetype.isBoss ? 58.0 : 34.0;
      final barH = _archetype.isBoss ? 6.5 : 4.5;
      final barX = (size.x - barW) * 0.5;
      final barY = -6.0;
      canvas.drawRect(Rect.fromLTWH(barX, barY, barW, barH), _hpBgPaint);
      canvas.drawRect(
        Rect.fromLTWH(barX + 1.0, barY + 1.0, (barW - 2.0) * hpRatio, barH - 2.0),
        _hpFillPaint,
      );
    }

    if (_stunRemaining > 0.0) {
      final haloY = 4.0;
      canvas.save();
      canvas.translate(halfW, haloY);
      canvas.scale(14.0, 5.0);
      canvas.drawCircle(Offset.zero, 1.0, _stunHaloPaint);
      canvas.restore();
      for (var i = 0; i < 3; i++) {
        final a = _aiTime * 7.5 + (i * pi * 2.0 / 3.0);
        final sx = halfW + cos(a) * 14.0;
        final sy = haloY + sin(a) * 5.0;
        canvas.drawCircle(Offset(sx, sy), 2.8, _stunStarPaint);
      }
    }
  }
}
