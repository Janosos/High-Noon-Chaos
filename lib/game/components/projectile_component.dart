import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import '../../assets/asset_paths.dart';
import '../../models/game_session_state.dart';
import '../../ui/theme/western_cartoon_theme.dart';
import '../abilities/expansion_constructs.dart';
import '../high_noon_game.dart';
import '../pools/object_pool.dart';
import 'enemy_component.dart';
import 'hazard_component.dart';

/// Flight archetype executed by a pooled [ProjectileComponent].
enum ProjectileFlightMode {
  linear,
  piercing,
  parabolicAoE,
  boomerang,
  explosiveRocket,
  homingPhantom,
}

/// Ground impact payload for `parabolicAoE` projectiles.
enum ParabolicPayloadKind {
  none,
  dynamiteExplosion,
  incendiaryPuddle,
  flashbangStun,
}

/// Recycled projectile entity (`PoolRegistry.keyProjectiles`) supporting:
/// - `linear` (revolver lead bullets, cactus turret spines)
/// - `piercing` (high-caliber sniper rounds piercing up to 12 enemies)
/// - `parabolicAoE` (dynamite, 19th-century C4, tequila bottle, Molotov cocktail)
/// - `boomerang` / chain ricochet (Lucky Horseshoe & 10-bounce Magnetic Horseshoe)
class ProjectileComponent extends PositionComponent
    with HasGameReference<HighNoonGame>, CollisionCallbacks, Poolable {
  ProjectileComponent()
    : super(
        size: Vector2.all(32.0),
        anchor: Anchor.center,
        priority: 30,
      );

  static final Map<String, Sprite> _spriteCache = <String, Sprite>{};

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _shadowPaint = Paint()..color = const Color(0x381E120A);
  static final Paint _fallbackBulletPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold;
  static final Paint _outlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4;

  final Paint _tintedSpritePaint = Paint()..filterQuality = FilterQuality.low;
  final Paint _tintedFallbackPaint = Paint();

  late final CircleHitbox _hitbox = CircleHitbox(
    radius: 10.0,
    anchor: Anchor.center,
    position: Vector2.all(16.0),
    collisionType: CollisionType.inactive,
  );

  final Set<int> _hitEnemySerials = <int>{};
  final Vector2 _velocity = Vector2.zero();
  final Vector2 _startPos = Vector2.zero();
  final Vector2 _targetPos = Vector2.zero();
  final Vector2 _groundTrackPos = Vector2.zero();
  final Vector2 _knockbackScratch = Vector2.zero();
  final Vector2 _zeroPos = Vector2.zero();

  ProjectileFlightMode _mode = ProjectileFlightMode.linear;
  ParabolicPayloadKind _payloadKind = ParabolicPayloadKind.none;
  Sprite? _sprite;
  Color? _tintColor;

  double _damage = 20.0;
  bool _isCritical = false;
  double _speed = 500.0;
  double _elapsed = 0.0;
  double _maxDuration = 1.6;
  int _remainingPierce = 1;
  int _remainingBounces = 0;
  double _knockbackStrength = 110.0;

  // Parabolic AoE fields
  double _areaRadius = 68.0;
  double _arcPeakHeight = 76.0;
  double _puddleDuration = 2.5;
  double _burnDps = 0.0;
  double _stunDuration = 0.0;
  bool _isEvolvedPayload = false;

  // Boomerang / Ricochet / Trick Coin fields
  bool _returningToPlayer = false;
  bool _isMagneticEvolution = false;
  bool _hasRicochetedOffCoin = false;
  EnemyComponent? _coinRicochetTarget;
  double _visualSpinAngle = 0.0;

  ProjectileFlightMode get flightMode => _mode;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    if (!_hitbox.isMounted) {
      await add(_hitbox);
    }
  }

  @override
  void onAcquire() {
    _hitEnemySerials.clear();
    _velocity.setZero();
    _elapsed = 0.0;
    _returningToPlayer = false;
    _isMagneticEvolution = false;
    _hasRicochetedOffCoin = false;
    _coinRicochetTarget = null;
    _isEvolvedPayload = false;
    _stunDuration = 0.0;
    _visualSpinAngle = 0.0;
    _tintColor = null;
    angle = 0.0;
  }

  @override
  void onRelease() {
    _hitEnemySerials.clear();
    _velocity.setZero();
    _hitbox.collisionType = CollisionType.inactive;
    _hasRicochetedOffCoin = false;
    _coinRicochetTarget = null;
    _tintColor = null;
    angle = 0.0;
  }

  Sprite? _resolveSprite(String relativeAsset) {
    final key = AssetPaths.flamePath(relativeAsset);
    final cached = _spriteCache[key];
    if (cached != null) {
      return cached;
    }
    if (game.images.containsKey(key)) {
      final sprite = Sprite(game.images.fromCache(key));
      _spriteCache[key] = sprite;
      return sprite;
    }
    return null;
  }

  /// Configures a `linear`, `piercing`, or `homingPhantom` ballistic projectile.
  void configureBallistic({
    required Vector2 origin,
    required Vector2 direction,
    required double speed,
    required double damage,
    required bool isCritical,
    required String spriteAsset,
    required double hitboxRadius,
    required double maxDuration,
    required int pierceCount,
    double knockbackStrength = 115.0,
    bool piercingArchetype = false,
    bool homing = false,
    Color? tintColor,
  }) {
    if (homing) {
      _mode = ProjectileFlightMode.homingPhantom;
    } else {
      _mode = piercingArchetype
          ? ProjectileFlightMode.piercing
          : ProjectileFlightMode.linear;
    }
    _payloadKind = ParabolicPayloadKind.none;
    _damage = damage;
    _isCritical = isCritical;
    _speed = speed;
    _maxDuration = maxDuration;
    _remainingPierce = max(1, pierceCount);
    _knockbackStrength = knockbackStrength;
    _tintColor = tintColor;
    if (tintColor != null) {
      _tintedSpritePaint.colorFilter = ColorFilter.mode(
        tintColor,
        BlendMode.srcATop,
      );
      _tintedFallbackPaint.color = tintColor;
    }
    _sprite = _resolveSprite(spriteAsset);

    if (spriteAsset == AssetPaths.sniperBullet) {
      size.setValues(44.0, 22.0);
    } else if (spriteAsset == AssetPaths.silverBullet ||
        spriteAsset == AssetPaths.ghostBullet ||
        spriteAsset == AssetPaths.plasmaBolt) {
      size.setValues(36.0, 22.0);
    } else if (spriteAsset == AssetPaths.shotgunPellet) {
      size.setAll(24.0);
    } else {
      size.setAll(28.0);
    }

    position.setFrom(origin);
    if (direction.length2 > 0.0001) {
      _velocity
        ..setFrom(direction)
        ..normalize()
        ..scale(speed);
      angle = atan2(_velocity.y, _velocity.x);
    } else {
      _velocity.setValues(speed, 0.0);
      angle = 0.0;
    }

    _hitbox.radius = hitboxRadius;
    _hitbox.position.setValues(size.x * 0.5, size.y * 0.5);
    _hitbox.collisionType = CollisionType.active;
  }

  /// Configures a `parabolicAoE` lobbed explosive, incendiary bottle, or flashbang.
  void configureParabolicAoE({
    required Vector2 origin,
    required Vector2 target,
    required double flightDuration,
    required double damage,
    required bool isCritical,
    required String spriteAsset,
    required double areaRadius,
    required ParabolicPayloadKind payloadKind,
    double puddleDuration = 2.6,
    double burnDps = 14.0,
    double stunDuration = 0.0,
    bool isEvolved = false,
  }) {
    _mode = ProjectileFlightMode.parabolicAoE;
    _payloadKind = payloadKind;
    _damage = damage;
    _isCritical = isCritical;
    _maxDuration = max(0.22, flightDuration);
    _areaRadius = areaRadius;
    _puddleDuration = puddleDuration;
    _burnDps = burnDps;
    _stunDuration = stunDuration;
    _isEvolvedPayload = isEvolved;
    _sprite = _resolveSprite(spriteAsset);

    _startPos.setFrom(origin);
    _targetPos.setFrom(target);
    _groundTrackPos.setFrom(origin);
    position.setFrom(origin);

    final dist = origin.distanceTo(target);
    _arcPeakHeight = (52.0 + dist * 0.22).clamp(48.0, 132.0);

    size.setAll(isEvolved ? 44.0 : 38.0);
    _hitbox.collisionType = CollisionType.inactive;
  }

  /// Configures a `boomerang` / chain-ricochet horseshoe (`herradura_suerte` or
  /// evolved `herradura_magnetica`).
  void configureBoomerang({
    required Vector2 origin,
    required Vector2 direction,
    required double speed,
    required double damage,
    required bool isCritical,
    required String spriteAsset,
    required double hitboxRadius,
    required double maxDuration,
    required int bounceCount,
    required bool isMagneticEvolution,
  }) {
    _mode = ProjectileFlightMode.boomerang;
    _payloadKind = ParabolicPayloadKind.none;
    _damage = damage;
    _isCritical = isCritical;
    _speed = speed;
    _maxDuration = maxDuration;
    _remainingBounces = max(0, bounceCount);
    _returningToPlayer = false;
    _isMagneticEvolution = isMagneticEvolution;
    _knockbackStrength = isMagneticEvolution ? 155.0 : 120.0;
    _sprite = _resolveSprite(spriteAsset);

    size.setAll(isMagneticEvolution ? 44.0 : 38.0);
    position.setFrom(origin);

    if (direction.length2 > 0.0001) {
      _velocity
        ..setFrom(direction)
        ..normalize()
        ..scale(speed);
    } else {
      _velocity.setValues(speed, 0.0);
    }

    _hitbox.radius = hitboxRadius;
    _hitbox.position.setValues(size.x * 0.5, size.y * 0.5);
    _hitbox.collisionType = CollisionType.active;
  }

  /// Configures a direct high-velocity `explosiveRocket` (`estuche_lanzacohetes`
  /// -> `rocket_warhead.png`) that detonates on first enemy impact or max range.
  void configureExplosiveRocket({
    required Vector2 origin,
    required Vector2 direction,
    required double speed,
    required double damage,
    required bool isCritical,
    required String spriteAsset,
    required double blastRadius,
    required double maxDuration,
    double burnDps = 0.0,
  }) {
    _mode = ProjectileFlightMode.explosiveRocket;
    _payloadKind = ParabolicPayloadKind.dynamiteExplosion;
    _damage = damage;
    _isCritical = isCritical;
    _speed = speed;
    _areaRadius = blastRadius;
    _maxDuration = maxDuration;
    _remainingPierce = 1;
    _burnDps = burnDps;
    _knockbackStrength = 225.0;
    _sprite = _resolveSprite(spriteAsset);

    size.setValues(44.0, 22.0);
    position.setFrom(origin);
    if (direction.length2 > 0.0001) {
      _velocity
        ..setFrom(direction)
        ..normalize()
        ..scale(speed);
      angle = atan2(_velocity.y, _velocity.x);
    } else {
      _velocity.setValues(speed, 0.0);
      angle = 0.0;
    }

    _hitbox.radius = 13.0;
    _hitbox.position.setValues(size.x * 0.5, size.y * 0.5);
    _hitbox.collisionType = CollisionType.active;
  }

  @override
  void update(double dt) {
    if (!isPooledActive ||
        game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _elapsed += dt;

    switch (_mode) {
      case ProjectileFlightMode.linear:
      case ProjectileFlightMode.piercing:
      case ProjectileFlightMode.homingPhantom:
        if (_coinRicochetTarget != null) {
          final locked = _coinRicochetTarget!;
          if (locked.isAlive && !_hitEnemySerials.contains(locked.spawnSerial)) {
            _steerVelocityToward(locked.position, turnRateRadPerSec: 18.0, dt: dt);
          } else {
            _coinRicochetTarget = null;
          }
        } else if (_mode == ProjectileFlightMode.homingPhantom) {
          final homingTarget = _findRicochetTarget(maxRange: 760.0);
          if (homingTarget != null) {
            _steerVelocityToward(
              homingTarget.position,
              turnRateRadPerSec: 9.2,
              dt: dt,
            );
          }
        }

        position.x += _velocity.x * dt;
        position.y += _velocity.y * dt;

        if (!_hasRicochetedOffCoin &&
            TrickCoinTargetComponent.activeCoins.isNotEmpty) {
          _checkTrickCoinRicochet();
        }

        if (_elapsed >= _maxDuration) {
          game.projectilePool.release(this);
        }

      case ProjectileFlightMode.explosiveRocket:
        position.x += _velocity.x * dt;
        position.y += _velocity.y * dt;
        if ((_elapsed * 30.0).floor() != ((_elapsed - dt) * 30.0).floor()) {
          game.juiceManager.emitFireEmbers(position, radius: 8.0, count: 1);
        }
        if (_elapsed >= _maxDuration) {
          _targetPos.setFrom(position);
          _detonateParabolicPayload();
          game.projectilePool.release(this);
        }

      case ProjectileFlightMode.parabolicAoE:
        final t = (_elapsed / _maxDuration).clamp(0.0, 1.0);
        final gx = _startPos.x + (_targetPos.x - _startPos.x) * t;
        final gy = _startPos.y + (_targetPos.y - _startPos.y) * t;
        _groundTrackPos.setValues(gx, gy);
        final arcOffset = -4.0 * _arcPeakHeight * t * (1.0 - t);
        position.setValues(gx, gy + arcOffset);
        _visualSpinAngle += 11.5 * dt;

        if (t >= 1.0) {
          _detonateParabolicPayload();
          game.projectilePool.release(this);
        }

      case ProjectileFlightMode.boomerang:
        _visualSpinAngle += (_isMagneticEvolution ? 18.0 : 13.5) * dt;
        if (!_returningToPlayer && _elapsed >= _maxDuration * 0.48) {
          _beginBoomerangReturn();
        }

        if (_returningToPlayer) {
          final heroPos = game.followedTarget.position;
          final dx = heroPos.x - position.x;
          final dy = heroPos.y - position.y;
          final distSq = dx * dx + dy * dy;
          if (distSq <= 26.0 * 26.0 || _elapsed >= _maxDuration * 1.45) {
            game.projectilePool.release(this);
            return;
          }
          final invDist = 1.0 / sqrt(distSq);
          final returnSpeed = _speed * 1.18;
          _velocity.setValues(dx * invDist * returnSpeed, dy * invDist * returnSpeed);
        }

        position.x += _velocity.x * dt;
        position.y += _velocity.y * dt;
    }
  }

  void _beginBoomerangReturn() {
    if (_returningToPlayer) {
      return;
    }
    _returningToPlayer = true;
    // Allow hitting enemies once more on the return leg.
    _hitEnemySerials.clear();
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    _tryHitEnemy(other);
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    _tryHitEnemy(other);
  }

  void _tryHitEnemy(PositionComponent other) {
    if (!isPooledActive || _mode == ProjectileFlightMode.parabolicAoE) {
      return;
    }
    if (other is! EnemyComponent || !other.isAlive) {
      return;
    }
    if (!_hitEnemySerials.add(other.spawnSerial)) {
      return;
    }

    if (_mode == ProjectileFlightMode.explosiveRocket) {
      _targetPos.setFrom(position);
      _detonateParabolicPayload();
      game.projectilePool.release(this);
      return;
    }

    final vLen = _velocity.length;
    if (vLen > 0.01) {
      _knockbackScratch.setValues(
        (_velocity.x / vLen) * _knockbackStrength,
        (_velocity.y / vLen) * _knockbackStrength,
      );
    } else {
      _knockbackScratch.setZero();
    }

    other.takeDamage(
      _damage,
      isCritical: _isCritical,
      knockbackImpulse: _knockbackScratch,
    );

    if (_mode == ProjectileFlightMode.boomerang) {
      // Bouncing horseshoe (including max level & Herradura Magnética) no longer vacuums loot.
      if (!_returningToPlayer && _remainingBounces > 0) {
        final nextTarget = _findRicochetTarget(
          maxRange: _isMagneticEvolution ? 340.0 : 250.0,
        );
        if (nextTarget != null) {
          _remainingBounces -= 1;
          final dx = nextTarget.position.x - position.x;
          final dy = nextTarget.position.y - position.y;
          final len = sqrt(dx * dx + dy * dy);
          if (len > 0.01) {
            _velocity.setValues((dx / len) * _speed, (dy / len) * _speed);
          }
          return;
        }
      }

      if (!_returningToPlayer) {
        _beginBoomerangReturn();
      }
      return;
    }

    // Linear / Piercing consumption.
    _remainingPierce -= 1;
    if (_remainingPierce <= 0) {
      game.projectilePool.release(this);
    }
  }

  EnemyComponent? _findRicochetTarget({required double maxRange}) {
    EnemyComponent? best;
    var bestDistSq = maxRange * maxRange;
    for (final candidate in game.enemyPool.activeEntities) {
      if (!candidate.isAlive ||
          _hitEnemySerials.contains(candidate.spawnSerial)) {
        continue;
      }
      final dx = candidate.position.x - position.x;
      final dy = candidate.position.y - position.y;
      final d2 = dx * dx + dy * dy;
      if (d2 < bestDistSq) {
        bestDistSq = d2;
        best = candidate;
      }
    }
    return best;
  }

  void _steerVelocityToward(
    Vector2 targetWorldPos, {
    required double turnRateRadPerSec,
    required double dt,
  }) {
    final dx = targetWorldPos.x - position.x;
    final dy = targetWorldPos.y - position.y;
    if (dx * dx + dy * dy < 4.0) {
      return;
    }
    final currentAngle = atan2(_velocity.y, _velocity.x);
    final desiredAngle = atan2(dy, dx);
    var deltaAngle = desiredAngle - currentAngle;
    while (deltaAngle > pi) {
      deltaAngle -= pi * 2.0;
    }
    while (deltaAngle < -pi) {
      deltaAngle += pi * 2.0;
    }
    final maxTurn = turnRateRadPerSec * dt;
    final newAngle =
        currentAngle + deltaAngle.clamp(-maxTurn, maxTurn);
    _velocity.setValues(cos(newAngle) * _speed, sin(newAngle) * _speed);
    angle = newAngle;
  }

  void _checkTrickCoinRicochet() {
    for (var i = TrickCoinTargetComponent.activeCoins.length - 1; i >= 0; i--) {
      final coin = TrickCoinTargetComponent.activeCoins[i];
      if (!coin.isCoinLive) {
        continue;
      }
      final dx = coin.position.x - position.x;
      final dy = coin.position.y - position.y;
      final hitR = coin.hitRadius + _hitbox.radius;
      if (dx * dx + dy * dy <= hitR * hitR) {
        _hasRicochetedOffCoin = true;
        position.setFrom(coin.position);
        coin.consumeRicochet();

        _damage *= 1.8;
        _isCritical = true;
        _speed = max(_speed * 1.45, 980.0);
        _maxDuration = max(_maxDuration, _elapsed + 1.65);

        final priorityEnemy = _findBossOrHighestHpEnemy();
        if (priorityEnemy != null) {
          _coinRicochetTarget = priorityEnemy;
          final tx = priorityEnemy.position.x - position.x;
          final ty = priorityEnemy.position.y - position.y;
          final len = sqrt(max(0.01, tx * tx + ty * ty));
          _velocity.setValues((tx / len) * _speed, (ty / len) * _speed);
          angle = atan2(_velocity.y, _velocity.x);
        } else {
          _velocity.scaleTo(_speed);
        }
        return;
      }
    }
  }

  EnemyComponent? _findBossOrHighestHpEnemy() {
    EnemyComponent? bestBoss;
    var bestBossHp = -1.0;
    EnemyComponent? bestRegular;
    var bestRegularHp = -1.0;

    for (final candidate in game.enemyPool.activeEntities) {
      if (!candidate.isAlive) {
        continue;
      }
      if (candidate.archetype.isBoss) {
        if (candidate.currentHp > bestBossHp) {
          bestBossHp = candidate.currentHp;
          bestBoss = candidate;
        }
      } else if (candidate.currentHp > bestRegularHp) {
        bestRegularHp = candidate.currentHp;
        bestRegular = candidate;
      }
    }
    return bestBoss ?? bestRegular;
  }

  void _detonateParabolicPayload() {
    switch (_payloadKind) {
      case ParabolicPayloadKind.none:
        return;

      case ParabolicPayloadKind.dynamiteExplosion:
        ExplosionEffectComponent.spawn(
          game: game,
          worldPosition: _targetPos,
          blastRadius: _areaRadius,
        );
        game.juiceManager.emitExplosion(
          _targetPos,
          radius: _areaRadius,
          isHeavy: _isEvolvedPayload,
        );

        final pushPower = _isEvolvedPayload ? 290.0 : 195.0;
        for (final enemy in game.enemyPool.activeEntities) {
          if (!enemy.isAlive) {
            continue;
          }
          final dx = enemy.position.x - _targetPos.x;
          final dy = enemy.position.y - _targetPos.y;
          final r = _areaRadius + enemy.archetype.hitboxRadius;
          final distSq = dx * dx + dy * dy;
          if (distSq <= r * r) {
            final dist = sqrt(max(1.0, distSq));
            _knockbackScratch.setValues(
              (dx / dist) * pushPower,
              (dy / dist) * pushPower,
            );
            enemy.takeDamage(
              _damage,
              isCritical: _isCritical,
              knockbackImpulse: _knockbackScratch,
            );
            if (_burnDps > 0.0 && enemy.isAlive) {
              enemy.applyBurn(dps: _burnDps, duration: 1.8);
            }
          }
        }

      case ParabolicPayloadKind.incendiaryPuddle:
        game.juiceManager.emitFireEmbers(
          _targetPos,
          radius: _areaRadius,
          count: _isEvolvedPayload ? 8 : 5,
        );
        if (_isEvolvedPayload) {
          game.juiceManager.triggerScreenShake(intensity: 4.5, duration: 0.14);
        }

        // Initial splash damage on impact.
        for (final enemy in game.enemyPool.activeEntities) {
          if (!enemy.isAlive) {
            continue;
          }
          final dx = enemy.position.x - _targetPos.x;
          final dy = enemy.position.y - _targetPos.y;
          final r = _areaRadius * 0.90 + enemy.archetype.hitboxRadius;
          if (dx * dx + dy * dy <= r * r) {
            enemy.takeDamage(_damage, isCritical: _isCritical);
            if (enemy.isAlive && _burnDps > 0.0) {
              enemy.applyBurn(
                dps: _burnDps,
                duration: _isEvolvedPayload ? 2.6 : 1.5,
              );
            }
          }
        }

        FirePuddleComponent.spawn(
          game: game,
          worldPosition: _targetPos,
          radius: _areaRadius,
          duration: _puddleDuration,
          pulseDamage: _damage * 0.55,
          burnDps: _burnDps,
          isMolotov: _isEvolvedPayload,
        );

      case ParabolicPayloadKind.flashbangStun:
        ExplosionEffectComponent.spawn(
          game: game,
          worldPosition: _targetPos,
          blastRadius: _areaRadius * 0.85,
        );
        game.juiceManager.emitCelebrationBurst(_targetPos);

        final effStun = _stunDuration > 0.0 ? _stunDuration : 1.5;
        for (final enemy in game.enemyPool.activeEntities) {
          if (!enemy.isAlive) {
            continue;
          }
          final dx = enemy.position.x - _targetPos.x;
          final dy = enemy.position.y - _targetPos.y;
          final r = _areaRadius + enemy.archetype.hitboxRadius;
          final distSq = dx * dx + dy * dy;
          if (distSq <= r * r) {
            final dist = sqrt(max(1.0, distSq));
            _knockbackScratch.setValues((dx / dist) * 145.0, (dy / dist) * 145.0);
            enemy.takeDamage(
              _damage,
              isCritical: _isCritical,
              knockbackImpulse: _knockbackScratch,
            );
            if (enemy.isAlive) {
              enemy.applyStun(effStun);
            }
          }
        }
    }
  }

  @override
  void render(Canvas canvas) {
    if (!isPooledActive) {
      return;
    }

    final localCenter = Offset(size.x * 0.5, size.y * 0.5);

    if (_mode == ProjectileFlightMode.parabolicAoE) {
      // Ground shadow tracking linear path so parabolic height is readable.
      final groundDy = _groundTrackPos.y - position.y;
      canvas.save();
      canvas.translate(localCenter.dx, localCenter.dy + groundDy + 10.0);
      canvas.scale(13.0, 5.0);
      canvas.drawCircle(Offset.zero, 1.0, _shadowPaint);
      canvas.restore();
    }

    final spin =
        (_mode == ProjectileFlightMode.parabolicAoE ||
            _mode == ProjectileFlightMode.boomerang)
        ? _visualSpinAngle
        : 0.0;

    canvas.save();
    if (spin != 0.0) {
      canvas.translate(localCenter.dx, localCenter.dy);
      canvas.rotate(spin);
      canvas.translate(-localCenter.dx, -localCenter.dy);
    }

    final sprite = _sprite;
    if (sprite != null) {
      sprite.render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: _tintColor != null ? _tintedSpritePaint : _spritePaint,
      );
    } else {
      canvas.drawCircle(
        localCenter,
        size.x * 0.32,
        _tintColor != null ? _tintedFallbackPaint : _fallbackBulletPaint,
      );
      canvas.drawCircle(localCenter, size.x * 0.32, _outlinePaint);
    }
    canvas.restore();
  }
}
