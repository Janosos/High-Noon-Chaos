import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/sprite.dart';

import '../../assets/asset_paths.dart';
import '../../models/game_session_state.dart';
import '../../ui/theme/western_cartoon_theme.dart';
import '../high_noon_game.dart';
import 'enemy_component.dart';
import 'floating_text_component.dart';

/// Persistent orbital lasso (`lazo_giratorio`) or blazing hellfire chain
/// (`cadena_de_fuego` for `El Jinete Calavera`), rotating around the active
/// cowboy, damaging, knocking back, and (for hellfire chains) igniting enemies.
class SpinningLassoComponent extends PositionComponent
    with HasGameReference<HighNoonGame> {
  SpinningLassoComponent({
    required this.orbitIndex,
    required this.totalOrbits,
    this.isHellfireChain = false,
  }) : super(
         size: Vector2.all(64.0),
         anchor: Anchor.center,
         priority: 25,
       );

  int orbitIndex;
  int totalOrbits;
  final bool isHellfireChain;

  double damage = 16.0;
  double burnDps = 0.0;
  double hitCooldown = 0.50;
  double orbitRadius = 82.0;
  double angularSpeed = 3.2;
  double knockbackStrength = 175.0;

  double _orbitAngle = 0.0;
  double _selfSpinAngle = 0.0;
  double _clock = 0.0;
  double _emberTimer = 0.0;
  double _cleanupTimer = 0.0;
  final Map<int, double> _lastHitTimeBySerial = <int, double>{};

  Sprite? _lassoSprite;
  final Vector2 _zeroPos = Vector2.zero();
  final Vector2 _knockVec = Vector2.zero();

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _hellfireTintPaint = Paint()
    ..colorFilter = const ColorFilter.mode(
      Color(0x99FF5511),
      BlendMode.srcATop,
    )
    ..filterQuality = FilterQuality.low;
  static final Paint _ropeOutlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..strokeWidth = 4.6
    ..strokeCap = StrokeCap.round;
  static final Paint _ropeCorePaint = Paint()
    ..color = const Color(0xFFD9A85B)
    ..strokeWidth = 2.4
    ..strokeCap = StrokeCap.round;
  static final Paint _fireChainGlowPaint = Paint()
    ..color = const Color(0x88FF6B1A)
    ..strokeWidth = 9.0
    ..strokeCap = StrokeCap.round;
  static final Paint _fireChainCorePaint = Paint()
    ..color = const Color(0xFFFFD83B)
    ..strokeWidth = 3.2
    ..strokeCap = StrokeCap.round;
  static final Paint _fireWeightPaint = Paint()
    ..color = const Color(0xFFFF6E27);
  static final Paint _fireWeightCorePaint = Paint()
    ..color = const Color(0xFFFFEE55);
  static final Paint _fireOutlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  static final Paint _fallbackRingPaint = Paint()
    ..color = const Color(0xFFD9A85B)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5.0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _tryBindSprite();
  }

  void _tryBindSprite() {
    if (_lassoSprite != null) {
      return;
    }
    final key = AssetPaths.flamePath(AssetPaths.lassoRing);
    if (game.images.containsKey(key)) {
      _lassoSprite = Sprite(game.images.fromCache(key));
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _clock += dt;
    _orbitAngle += angularSpeed * dt;
    _selfSpinAngle += angularSpeed * 2.2 * dt;

    final phaseOffset =
        (pi * 2.0 * orbitIndex) / (totalOrbits <= 0 ? 1 : totalOrbits);
    final theta = _orbitAngle + phaseOffset + (isHellfireChain ? pi * 0.5 : 0.0);
    final center = game.followedTarget.position;

    position.setValues(
      center.x + cos(theta) * orbitRadius,
      center.y + sin(theta) * orbitRadius,
    );

    if (isHellfireChain) {
      _emberTimer -= dt;
      if (_emberTimer <= 0.0) {
        _emberTimer = 0.16;
        game.juiceManager.emitFireEmbers(position, radius: 18.0, count: 1);
      }
    }

    final hitRadius = size.x * 0.44;
    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - position.x;
      final dy = enemy.position.y - position.y;
      final combinedR = hitRadius + enemy.archetype.hitboxRadius;
      if (dx * dx + dy * dy <= combinedR * combinedR) {
        final lastHit = _lastHitTimeBySerial[enemy.spawnSerial];
        if (lastHit == null || (_clock - lastHit) >= hitCooldown) {
          _lastHitTimeBySerial[enemy.spawnSerial] = _clock;

          final pushDx = enemy.position.x - center.x;
          final pushDy = enemy.position.y - center.y;
          final pushLen = sqrt(pushDx * pushDx + pushDy * pushDy);
          if (pushLen > 0.01) {
            _knockVec.setValues(
              (pushDx / pushLen) * knockbackStrength,
              (pushDy / pushLen) * knockbackStrength,
            );
          } else {
            _knockVec.setValues(knockbackStrength, 0.0);
          }

          final roll = game.rollCriticalDamage(damage);
          enemy.takeDamage(
            roll.$1,
            isCritical: roll.$2,
            textKind: isHellfireChain && !roll.$2
                ? FloatingTextKind.burn
                : FloatingTextKind.normal,
            knockbackImpulse: _knockVec,
          );
          if (isHellfireChain && burnDps > 0.0 && enemy.isAlive) {
            enemy.applyBurn(dps: burnDps, duration: 2.3);
          }
        }
      }
    }

    _cleanupTimer += dt;
    if (_cleanupTimer >= 2.0) {
      _cleanupTimer = 0.0;
      _lastHitTimeBySerial.removeWhere(
        (_, hitTime) => (_clock - hitTime) > hitCooldown * 2.0,
      );
    }
  }

  @override
  void render(Canvas canvas) {
    _tryBindSprite();

    final playerCenter = game.followedTarget.position;
    final relPlayer = Offset(
      size.x * 0.5 + (playerCenter.x - position.x),
      size.y * 0.5 + (playerCenter.y - position.y),
    );
    final localCenter = Offset(size.x * 0.5, size.y * 0.5);

    if (isHellfireChain) {
      canvas.drawLine(relPlayer, localCenter, _fireChainGlowPaint);
      canvas.drawLine(relPlayer, localCenter, _ropeOutlinePaint);
      const links = 6;
      for (var i = 1; i < links; i++) {
        final t = i / links;
        final lx = relPlayer.dx + (localCenter.dx - relPlayer.dx) * t;
        final ly = relPlayer.dy + (localCenter.dy - relPlayer.dy) * t;
        canvas.drawCircle(Offset(lx, ly), 4.2, _fireChainCorePaint);
        canvas.drawCircle(Offset(lx, ly), 4.2, _fireOutlinePaint);
      }

      canvas.save();
      canvas.translate(localCenter.dx, localCenter.dy);
      canvas.rotate(_selfSpinAngle);
      canvas.drawCircle(Offset.zero, 19.0, _fireWeightPaint);
      canvas.drawCircle(Offset.zero, 11.0, _fireWeightCorePaint);
      canvas.drawCircle(Offset.zero, 19.0, _fireOutlinePaint);
      final sprite = _lassoSprite;
      if (sprite != null) {
        canvas.translate(-localCenter.dx, -localCenter.dy);
        sprite.render(
          canvas,
          position: _zeroPos,
          size: size,
          overridePaint: _hellfireTintPaint,
        );
      }
      canvas.restore();
      return;
    }

    // Taut cartoon rope tether back to the cowboy.
    canvas.drawLine(relPlayer, localCenter, _ropeOutlinePaint);
    canvas.drawLine(relPlayer, localCenter, _ropeCorePaint);

    canvas.save();
    canvas.translate(localCenter.dx, localCenter.dy);
    canvas.rotate(_selfSpinAngle);
    canvas.translate(-localCenter.dx, -localCenter.dy);

    final sprite = _lassoSprite;
    if (sprite != null) {
      sprite.render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: _spritePaint,
      );
    } else {
      canvas.drawCircle(localCenter, size.x * 0.40, _fallbackRingPaint);
    }
    canvas.restore();
  }
}

/// Deployable potted cactus turret (`cactus_maceta` -> `cactus_turret.png`,
/// evolved `cactus_gatling` -> `cactus_gatling.png`) firing pooled spines.
class CactusTurretComponent extends PositionComponent
    with HasGameReference<HighNoonGame> {
  CactusTurretComponent({
    required Vector2 worldPosition,
    required this.spineDamage,
    required this.spinesPerVolley,
    required this.spineSpeed,
    required this.spinePierce,
    required this.lifetime,
    required this.isGatling,
  }) : super(
         position: worldPosition.clone(),
         size: Vector2.all(64.0),
         anchor: Anchor.center,
         priority: 4,
       );

  final double spineDamage;
  final int spinesPerVolley;
  final double spineSpeed;
  final int spinePierce;
  final double lifetime;
  final bool isGatling;

  double _elapsed = 0.0;
  double _fireTimer = 0.15;
  double _volleyRotation = 0.0;
  double _recoilSquash = 0.0;

  Sprite? _turretSprite;
  final Vector2 _zeroPos = Vector2.zero();
  final Vector2 _dirScratch = Vector2.zero();

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _shadowPaint = Paint()..color = const Color(0x3D1E120A);
  static final Paint _fallbackPaint = Paint()
    ..color = WesternCartoonTheme.cactusGreen;
  static final Paint _outlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  static final Paint _timerBarBg = Paint()..color = const Color(0xAA1E120A);
  static final Paint _timerBarFill = Paint()
    ..color = WesternCartoonTheme.cactusGreen;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _tryBindSprite();
  }

  void _tryBindSprite() {
    if (_turretSprite != null) {
      return;
    }
    final asset = isGatling
        ? AssetPaths.cactusGatling
        : AssetPaths.cactusTurret;
    final key = AssetPaths.flamePath(asset);
    if (game.images.containsKey(key)) {
      _turretSprite = Sprite(game.images.fromCache(key));
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _elapsed += dt;
    if (_elapsed >= lifetime) {
      removeFromParent();
      return;
    }

    if (_recoilSquash > 0.0) {
      _recoilSquash = max(0.0, _recoilSquash - dt * 5.0);
    }

    _fireTimer -= dt;
    if (_fireTimer <= 0.0) {
      final volleyInterval = isGatling ? 0.34 : 1.05;
      _fireTimer = volleyInterval;
      _fireSpineVolley();
    }
  }

  void _fireSpineVolley() {
    final count = max(1, spinesPerVolley);
    _volleyRotation += isGatling ? 0.24 : 0.39;
    _recoilSquash = 1.0;

    for (var i = 0; i < count; i++) {
      final angle = _volleyRotation + (pi * 2.0 * i) / count;
      _dirScratch.setValues(cos(angle), sin(angle));
      final roll = game.rollCriticalDamage(spineDamage);
      game.spawnBallisticProjectile(
        origin: position,
        direction: _dirScratch,
        speed: spineSpeed,
        damage: roll.$1,
        isCritical: roll.$2,
        spriteAsset: AssetPaths.cactusSpine,
        hitboxRadius: 9.0,
        maxDuration: 1.35,
        pierceCount: spinePierce,
        knockbackStrength: isGatling ? 95.0 : 75.0,
      );
    }
  }

  @override
  void render(Canvas canvas) {
    _tryBindSprite();

    final popScale = _elapsed < 0.16 ? (0.45 + (_elapsed / 0.16) * 0.55) : 1.0;
    final sx = popScale * (1.0 + _recoilSquash * 0.14);
    final sy = popScale * (1.0 - _recoilSquash * 0.12);

    canvas.save();
    canvas.translate(size.x * 0.5, size.y * 0.88);
    canvas.scale(22.0, 7.0);
    canvas.drawCircle(Offset.zero, 1.0, _shadowPaint);
    canvas.restore();

    canvas.save();
    canvas.translate(size.x * 0.5, size.y * 0.85);
    canvas.scale(sx, sy);
    canvas.translate(-size.x * 0.5, -size.y * 0.85);

    final sprite = _turretSprite;
    if (sprite != null) {
      sprite.render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: _spritePaint,
      );
    } else {
      final c = Offset(size.x * 0.5, size.y * 0.5);
      canvas.drawCircle(c, 22.0, _fallbackPaint);
      canvas.drawCircle(c, 22.0, _outlinePaint);
    }
    canvas.restore();

    final remainRatio = (1.0 - (_elapsed / lifetime)).clamp(0.0, 1.0);
    canvas.drawRect(const Rect.fromLTWH(14.0, 62.0, 36.0, 4.5), _timerBarBg);
    canvas.drawRect(
      Rect.fromLTWH(15.0, 63.0, 34.0 * remainRatio, 2.5),
      _timerBarFill,
    );
  }
}

/// Animated burning desert ground puddle (`fire_puddle_sheet.png`, 4x `64x64`)
/// spawned by `Botella de Tequila` and `Cóctel Molotov`.
class FirePuddleComponent extends PositionComponent
    with HasGameReference<HighNoonGame> {
  FirePuddleComponent()
    : super(
        anchor: Anchor.center,
        priority: -20,
      );

  static final List<FirePuddleComponent> _freeList = <FirePuddleComponent>[];
  static SpriteAnimation? _cachedPuddleAnimation;

  static FirePuddleComponent spawn({
    required HighNoonGame game,
    required Vector2 worldPosition,
    required double radius,
    required double duration,
    required double pulseDamage,
    required double burnDps,
    required bool isMolotov,
  }) {
    FirePuddleComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = FirePuddleComponent();
    }
    instance.game = game;
    instance._configure(
      worldPosition: worldPosition,
      radius: radius,
      duration: duration,
      pulseDamage: pulseDamage,
      burnDps: burnDps,
      isMolotov: isMolotov,
    );
    game.world.add(instance);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  double _radius = 64.0;
  double _duration = 2.5;
  double _elapsed = 0.0;
  double _pulseDamage = 18.0;
  double _burnDps = 12.0;
  bool _isMolotov = false;
  double _pulseTimer = 0.10;
  SpriteAnimationTicker? _ticker;
  final Vector2 _zeroPos = Vector2.zero();

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _ringPaint = Paint()
    ..color = const Color(0x55FF6B1A)
    ..style = PaintingStyle.fill;
  static final Paint _ringBorderPaint = Paint()
    ..color = const Color(0xAAFFAE2B)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5;

  void _configure({
    required Vector2 worldPosition,
    required double radius,
    required double duration,
    required double pulseDamage,
    required double burnDps,
    required bool isMolotov,
  }) {
    position.setFrom(worldPosition);
    _radius = radius;
    _duration = duration;
    _elapsed = 0.0;
    _pulseDamage = pulseDamage;
    _burnDps = burnDps;
    _isMolotov = isMolotov;
    _pulseTimer = 0.08;
    size.setAll(radius * 2.0);
    _ticker?.reset();
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _ensureAnimation();
  }

  void _ensureAnimation() {
    if (_cachedPuddleAnimation == null) {
      final key = AssetPaths.flamePath(AssetPaths.firePuddleSheet);
      if (game.images.containsKey(key)) {
        final image = game.images.fromCache(key);
        _cachedPuddleAnimation = SpriteAnimation.fromFrameData(
          image,
          SpriteAnimationData.sequenced(
            amount: AssetPaths.firePuddleFrameCount,
            stepTime: 0.11,
            textureSize: Vector2.all(AssetPaths.firePuddleFrameSize),
          ),
        );
      }
    }
    if (_cachedPuddleAnimation != null && _ticker == null) {
      _ticker = _cachedPuddleAnimation!.createTicker();
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _elapsed += dt;
    if (_elapsed >= _duration) {
      removeFromParent();
      if (_freeList.length < 24) {
        _freeList.add(this);
      }
      return;
    }

    _ensureAnimation();
    _ticker?.update(dt);

    _pulseTimer -= dt;
    if (_pulseTimer <= 0.0) {
      _pulseTimer = 0.42;
      _applyFlamePulse();
    }
  }

  void _applyFlamePulse() {
    game.juiceManager.emitFireEmbers(
      position,
      radius: _radius,
      count: _isMolotov ? 3 : 2,
    );

    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - position.x;
      final dy = enemy.position.y - position.y;
      final r = _radius + enemy.archetype.hitboxRadius * 0.65;
      if (dx * dx + dy * dy <= r * r) {
        enemy.takeDamage(
          _pulseDamage,
          textKind: FloatingTextKind.burn,
          triggerFlash: false,
        );
        if (enemy.isAlive && _burnDps > 0.0) {
          enemy.applyBurn(dps: _burnDps, duration: _isMolotov ? 2.4 : 1.4);
        }
      }
    }
  }

  @override
  void render(Canvas canvas) {
    _ensureAnimation();
    final fadeScale = _elapsed > _duration - 0.35
        ? ((_duration - _elapsed) / 0.35).clamp(0.25, 1.0)
        : 1.0;

    final center = Offset(size.x * 0.5, size.y * 0.5);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(fadeScale, fadeScale);
    canvas.translate(-center.dx, -center.dy);

    canvas.drawCircle(center, _radius * 0.92, _ringPaint);
    canvas.drawCircle(center, _radius * 0.92, _ringBorderPaint);

    final ticker = _ticker;
    if (ticker != null) {
      ticker.getSprite().render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: _spritePaint,
      );
    }
    canvas.restore();
  }
}

/// Recycled 4-frame cartoon explosion VFX (`explosion_sheet.png`, `4x 96x96`).
class ExplosionEffectComponent extends PositionComponent
    with HasGameReference<HighNoonGame> {
  ExplosionEffectComponent()
    : super(
        anchor: Anchor.center,
        priority: 42,
      );

  static final List<ExplosionEffectComponent> _freeList =
      <ExplosionEffectComponent>[];
  static SpriteAnimation? _cachedExplosionAnim;

  static ExplosionEffectComponent spawn({
    required HighNoonGame game,
    required Vector2 worldPosition,
    required double blastRadius,
  }) {
    ExplosionEffectComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = ExplosionEffectComponent();
    }
    instance.game = game;
    instance._configure(worldPosition: worldPosition, blastRadius: blastRadius);
    game.world.add(instance);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  static const double _totalDuration = 0.30;
  double _elapsed = 0.0;
  double _blastRadius = 72.0;
  SpriteAnimationTicker? _ticker;
  final Vector2 _zeroPos = Vector2.zero();

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _shockwavePaint = Paint()
    ..color = const Color(0x99FFE047)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4.0;

  void _configure({
    required Vector2 worldPosition,
    required double blastRadius,
  }) {
    position.setFrom(worldPosition);
    _blastRadius = blastRadius;
    _elapsed = 0.0;
    size.setAll(blastRadius * 2.1);
    _ticker?.reset();
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _ensureAnimation();
  }

  void _ensureAnimation() {
    if (_cachedExplosionAnim == null) {
      final key = AssetPaths.flamePath(AssetPaths.explosionSheet);
      if (game.images.containsKey(key)) {
        final image = game.images.fromCache(key);
        _cachedExplosionAnim = SpriteAnimation.fromFrameData(
          image,
          SpriteAnimationData.sequenced(
            amount: AssetPaths.explosionFrameCount,
            stepTime: _totalDuration / AssetPaths.explosionFrameCount,
            textureSize: Vector2.all(AssetPaths.explosionFrameSize),
            loop: false,
          ),
        );
      }
    }
    if (_cachedExplosionAnim != null && _ticker == null) {
      _ticker = _cachedExplosionAnim!.createTicker();
    }
  }

  @override
  void update(double dt) {
    _elapsed += dt;
    if (_elapsed >= _totalDuration) {
      removeFromParent();
      if (_freeList.length < 24) {
        _freeList.add(this);
      }
      return;
    }
    _ensureAnimation();
    _ticker?.update(dt);
  }

  @override
  void render(Canvas canvas) {
    _ensureAnimation();
    final progress = (_elapsed / _totalDuration).clamp(0.0, 1.0);
    final center = Offset(size.x * 0.5, size.y * 0.5);

    canvas.drawCircle(center, _blastRadius * (0.45 + progress * 0.55), _shockwavePaint);

    final ticker = _ticker;
    if (ticker != null) {
      ticker.getSprite().render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: _spritePaint,
      );
    }
  }
}

/// Allied venom snake (`venom_snake.png`) summoned every 10s by
/// `El Comisario Leño` (*"Serpiente en la Bota"*), pursuing and poisoning enemies.
class VenomSnakeComponent extends PositionComponent
    with HasGameReference<HighNoonGame> {
  VenomSnakeComponent({
    required Vector2 spawnPosition,
    required this.biteDamage,
    required this.venomDps,
    this.lifetime = 6.5,
  }) : super(
         position: spawnPosition.clone(),
         size: Vector2.all(48.0),
         anchor: Anchor.center,
         priority: 8,
       );

  final double biteDamage;
  final double venomDps;
  final double lifetime;

  static const double _moveSpeed = 225.0;
  static const double _venomPulseRadius = 68.0;

  double _elapsed = 0.0;
  double _biteTimer = 0.12;
  bool _facingLeft = false;
  Sprite? _snakeSprite;
  final Vector2 _zeroPos = Vector2.zero();

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _shadowPaint = Paint()..color = const Color(0x361E120A);
  static final Paint _venomAuraPaint = Paint()
    ..color = const Color(0x345CE65C)
    ..style = PaintingStyle.fill;
  static final Paint _fallbackPaint = Paint()
    ..color = const Color(0xFF5CE65C);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _tryBindSprite();
  }

  void _tryBindSprite() {
    if (_snakeSprite != null) {
      return;
    }
    final key = AssetPaths.flamePath(AssetPaths.venomSnake);
    if (game.images.containsKey(key)) {
      _snakeSprite = Sprite(game.images.fromCache(key));
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _elapsed += dt;
    if (_elapsed >= lifetime) {
      removeFromParent();
      return;
    }

    final target = _findNearestEnemy();
    if (target != null) {
      final dx = target.position.x - position.x;
      final dy = target.position.y - position.y;
      final distSq = dx * dx + dy * dy;
      if (distSq > 9.0) {
        final dist = sqrt(distSq);
        final nx = dx / dist;
        final ny = dy / dist;
        final slither = sin(_elapsed * 14.0) * 0.35;
        position.x += (nx - ny * slither) * _moveSpeed * dt;
        position.y += (ny + nx * slither) * _moveSpeed * dt;
        if (dx.abs() > 2.0) {
          _facingLeft = dx < 0.0;
        }
      }
    } else {
      // Orbit near the sheriff's boots while waiting for targets.
      final heroPos = game.followedTarget.position;
      final orbitX = heroPos.x + cos(_elapsed * 3.0) * 58.0;
      final orbitY = heroPos.y + sin(_elapsed * 3.0) * 58.0;
      position.x += (orbitX - position.x) * min(1.0, dt * 5.0);
      position.y += (orbitY - position.y) * min(1.0, dt * 5.0);
    }

    _biteTimer -= dt;
    if (_biteTimer <= 0.0) {
      _biteTimer = 0.62;
      _pulseVenomBite();
    }
  }

  EnemyComponent? _findNearestEnemy() {
    EnemyComponent? best;
    var bestDistSq = 650.0 * 650.0;
    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - position.x;
      final dy = enemy.position.y - position.y;
      final d2 = dx * dx + dy * dy;
      if (d2 < bestDistSq) {
        bestDistSq = d2;
        best = enemy;
      }
    }
    return best;
  }

  void _pulseVenomBite() {
    var hitAny = false;
    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - position.x;
      final dy = enemy.position.y - position.y;
      final r = _venomPulseRadius + enemy.archetype.hitboxRadius;
      if (dx * dx + dy * dy <= r * r) {
        hitAny = true;
        enemy.takeDamage(
          biteDamage,
          textKind: FloatingTextKind.venom,
        );
        if (enemy.isAlive) {
          enemy.applyVenom(dps: venomDps, duration: 3.6);
        }
      }
    }
    if (hitAny) {
      game.juiceManager.emitVenomBubbles(position, count: 4);
    }
  }

  @override
  void render(Canvas canvas) {
    _tryBindSprite();
    final center = Offset(size.x * 0.5, size.y * 0.5);

    canvas.drawCircle(center, _venomPulseRadius * 0.48, _venomAuraPaint);

    canvas.save();
    canvas.translate(size.x * 0.5, size.y * 0.84);
    canvas.scale(15.0, 5.0);
    canvas.drawCircle(Offset.zero, 1.0, _shadowPaint);
    canvas.restore();

    final wobble = sin(_elapsed * 16.0) * 0.14;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (_facingLeft) {
      canvas.scale(-1.0, 1.0);
    }
    canvas.rotate(wobble);
    canvas.translate(-center.dx, -center.dy);

    final sprite = _snakeSprite;
    if (sprite != null) {
      sprite.render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: _spritePaint,
      );
    } else {
      canvas.drawCircle(center, 14.0, _fallbackPaint);
    }
    canvas.restore();
  }
}

/// Elastic cartoon chameleon tongue lash (`lenguetazo_rapido` for
/// `Gringo el Camaleón`) that snaps from the hero to [tipTarget], damaging up
/// to [maxPierce] enemies along the segment AND pulsing magnetic loot pull!
class ChameleonTongueWhipComponent extends PositionComponent
    with HasGameReference<HighNoonGame> {
  ChameleonTongueWhipComponent() : super(priority: 34);

  static final List<ChameleonTongueWhipComponent> _freeList =
      <ChameleonTongueWhipComponent>[];

  static ChameleonTongueWhipComponent spawn({
    required HighNoonGame game,
    required Vector2 tipTarget,
    required double damage,
    required bool isCritical,
    required int maxPierce,
    required double magnetRadius,
  }) {
    ChameleonTongueWhipComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = ChameleonTongueWhipComponent();
    }
    instance.game = game;
    instance._configure(
      tipTarget: tipTarget,
      damage: damage,
      isCritical: isCritical,
      maxPierce: maxPierce,
      magnetRadius: magnetRadius,
    );
    game.world.add(instance);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  static const double _totalDuration = 0.20;
  final Vector2 _tipTarget = Vector2.zero();
  final Vector2 _currentTip = Vector2.zero();
  final Vector2 _knockScratch = Vector2.zero();

  double _elapsed = 0.0;
  double _damage = 26.0;
  bool _isCritical = false;
  int _maxPierce = 3;
  double _magnetRadius = 115.0;
  bool _appliedImpact = false;

  static final Paint _outlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..strokeWidth = 11.5
    ..strokeCap = StrokeCap.round;
  static final Paint _tonguePaint = Paint()
    ..color = const Color(0xFFFF6EA0)
    ..strokeWidth = 6.8
    ..strokeCap = StrokeCap.round;
  static final Paint _highlightPaint = Paint()
    ..color = const Color(0xFFFFB8D0)
    ..strokeWidth = 2.4
    ..strokeCap = StrokeCap.round;
  static final Paint _tipFillPaint = Paint()..color = const Color(0xFFFF528C);
  static final Paint _tipBorderPaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;

  void _configure({
    required Vector2 tipTarget,
    required double damage,
    required bool isCritical,
    required int maxPierce,
    required double magnetRadius,
  }) {
    _tipTarget.setFrom(tipTarget);
    _currentTip.setFrom(game.followedTarget.position);
    _elapsed = 0.0;
    _damage = damage;
    _isCritical = isCritical;
    _maxPierce = max(1, maxPierce);
    _magnetRadius = magnetRadius;
    _appliedImpact = false;
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _elapsed += dt;
    if (_elapsed >= _totalDuration) {
      removeFromParent();
      if (_freeList.length < 16) {
        _freeList.add(this);
      }
      return;
    }

    final origin = game.followedTarget.position;
    final halfDur = _totalDuration * 0.45;
    final double extendFrac;
    if (_elapsed <= halfDur) {
      extendFrac = (_elapsed / halfDur).clamp(0.0, 1.0);
    } else {
      extendFrac =
          (1.0 - ((_elapsed - halfDur) / (_totalDuration - halfDur))).clamp(
            0.0,
            1.0,
          );
    }

    _currentTip.setValues(
      origin.x + (_tipTarget.x - origin.x) * extendFrac,
      origin.y + (_tipTarget.y - origin.y) * extendFrac,
    );

    if (!_appliedImpact && _elapsed >= halfDur * 0.65) {
      _appliedImpact = true;
      _applySegmentHitsAndLootPull(origin, _tipTarget);
    }
  }

  void _applySegmentHitsAndLootPull(Vector2 a, Vector2 b) {
    final abx = b.x - a.x;
    final aby = b.y - a.y;
    final abLenSq = abx * abx + aby * aby;
    final abLen = sqrt(max(1.0, abLenSq));

    var hits = 0;
    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final apx = enemy.position.x - a.x;
      final apy = enemy.position.y - a.y;
      final t = abLenSq > 0.01
          ? ((apx * abx + apy * aby) / abLenSq).clamp(0.0, 1.0)
          : 0.0;
      final cx = a.x + abx * t;
      final cy = a.y + aby * t;
      final dx = enemy.position.x - cx;
      final dy = enemy.position.y - cy;
      final hitWidth = 22.0 + enemy.archetype.hitboxRadius;
      if (dx * dx + dy * dy <= hitWidth * hitWidth) {
        _knockScratch.setValues((abx / abLen) * 145.0, (aby / abLen) * 145.0);
        enemy.takeDamage(
          _damage,
          isCritical: _isCritical,
          knockbackImpulse: _knockScratch,
        );
        hits += 1;
        if (hits >= _maxPierce) {
          break;
        }
      }
    }

    game.juiceManager.emitHitSparks(b, isCrit: _isCritical);
    game.triggerMagneticPulse(b, _magnetRadius);
  }

  @override
  void render(Canvas canvas) {
    final origin = game.followedTarget.position;
    final p0 = Offset(origin.x, origin.y - 4.0);
    final p1 = Offset(_currentTip.x, _currentTip.y);

    canvas.drawLine(p0, p1, _outlinePaint);
    canvas.drawLine(p0, p1, _tonguePaint);
    canvas.drawLine(p0, p1, _highlightPaint);
    canvas.drawCircle(p1, 7.5, _tipFillPaint);
    canvas.drawCircle(p1, 7.5, _tipBorderPaint);
  }
}

/// Festive golden musical shockwave (`serenata_explosiva` for
/// `El Mariachi Solitario`) emitted every N volleys!
class FiestaShockwaveComponent extends PositionComponent
    with HasGameReference<HighNoonGame> {
  FiestaShockwaveComponent() : super(anchor: Anchor.center, priority: 18);

  static final List<FiestaShockwaveComponent> _freeList =
      <FiestaShockwaveComponent>[];

  static FiestaShockwaveComponent spawn({
    required HighNoonGame game,
    required Vector2 worldPosition,
    required double maxRadius,
    required double damage,
  }) {
    FiestaShockwaveComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = FiestaShockwaveComponent();
    }
    instance.game = game;
    instance._configure(worldPosition: worldPosition, maxRadius: maxRadius);
    game.world.add(instance);
    instance._applyImmediateWaveDamage(worldPosition, maxRadius, damage);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  static const double _duration = 0.28;
  double _elapsed = 0.0;
  double _maxRadius = 135.0;
  final Vector2 _knockScratch = Vector2.zero();

  static final Paint _outerRingPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5.0;
  static final Paint _innerRingPaint = Paint()
    ..color = WesternCartoonTheme.banditCrimson
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  static final Paint _fillGlowPaint = Paint()
    ..color = const Color(0x2EFFC933)
    ..style = PaintingStyle.fill;

  void _configure({
    required Vector2 worldPosition,
    required double maxRadius,
  }) {
    position.setFrom(worldPosition);
    _maxRadius = maxRadius;
    _elapsed = 0.0;
    size.setAll(maxRadius * 2.0);
  }

  void _applyImmediateWaveDamage(
    Vector2 center,
    double radius,
    double damage,
  ) {
    game.juiceManager.emitCelebrationBurst(center);
    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - center.x;
      final dy = enemy.position.y - center.y;
      final r = radius + enemy.archetype.hitboxRadius;
      final distSq = dx * dx + dy * dy;
      if (distSq <= r * r) {
        final dist = sqrt(max(1.0, distSq));
        _knockScratch.setValues((dx / dist) * 190.0, (dy / dist) * 190.0);
        enemy.takeDamage(damage, knockbackImpulse: _knockScratch);
      }
    }
  }

  @override
  void update(double dt) {
    _elapsed += dt;
    if (_elapsed >= _duration) {
      removeFromParent();
      if (_freeList.length < 12) {
        _freeList.add(this);
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final progress = (_elapsed / _duration).clamp(0.0, 1.0);
    final curR = _maxRadius * (0.30 + progress * 0.70);
    final center = Offset(size.x * 0.5, size.y * 0.5);
    canvas.drawCircle(center, curR, _fillGlowPaint);
    canvas.drawCircle(center, curR, _outerRingPaint);
    canvas.drawCircle(center, curR * 0.76, _innerRingPaint);
  }
}
