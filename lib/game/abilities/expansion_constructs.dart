import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../assets/asset_paths.dart';
import '../../models/game_session_state.dart';
import '../../ui/theme/western_cartoon_theme.dart';
import '../components/enemy_component.dart';
import '../components/floating_text_component.dart';
import '../components/hazard_component.dart';
import '../high_noon_game.dart';

/// Base class for all expansion pooled arena constructs (waves, slashes,
/// clones, trick coins, Z-marks, hoverboards, lasers, and stampede horses).
abstract class PooledConstructComponent extends PositionComponent
    with HasGameReference<HighNoonGame> {
  PooledConstructComponent({
    super.position,
    super.size,
    super.anchor = Anchor.center,
    super.priority = 24,
  });

  /// Detaches from `world` and returns this instance to its static free-list.
  void recycleToPool();
}

/// Centralized static pool lifecycle coordinator invoked during arena cleanup
/// (`HighNoonGame._cleanupTransientArenaEntities()`).
abstract final class ExpansionConstructPools {
  static void clearAllPools() {
    SonicNovaWaveComponent.clearPool();
    ShadowCloneComponent.clearPool();
    HighNoonBullseyeComponent.clearPool();
    MeleeClawSlashComponent.clearPool();
    RapierWhipStrikeComponent.clearPool();
    ZorroMarkComponent.clearPool();
    HoverboardOrbitalComponent.clearPool();
    TrickCoinTargetComponent.clearPool();
    AngelArmLaserComponent.clearPool();
    GalacticKickWaveComponent.clearPool();
    StampedeHorseComponent.clearPool();
  }
}

/// Pooled expanding musical/yodel sonic ring (`grito_yodel` for `vaquerita_yodel`).
///
/// Expands radially from its origin, dealing AoE damage and outward knockback
/// once per enemy touched during the wave's lifetime.
class SonicNovaWaveComponent extends PooledConstructComponent {
  SonicNovaWaveComponent() : super(anchor: Anchor.center, priority: 19);

  static final List<SonicNovaWaveComponent> _freeList =
      <SonicNovaWaveComponent>[];

  static SonicNovaWaveComponent spawn({
    required HighNoonGame game,
    required Vector2 origin,
    required double maxRadius,
    required double duration,
    required double damage,
    required bool isCritical,
    double delaySeconds = 0.0,
    double knockbackStrength = 215.0,
  }) {
    final SonicNovaWaveComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = SonicNovaWaveComponent();
    }
    instance.game = game;
    instance._configure(
      origin: origin,
      maxRadius: maxRadius,
      duration: duration,
      damage: damage,
      isCritical: isCritical,
      delaySeconds: delaySeconds,
      knockbackStrength: knockbackStrength,
    );
    game.world.add(instance);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  final Set<int> _hitEnemySerials = <int>{};
  final Vector2 _knockScratch = Vector2.zero();

  double _maxRadius = 115.0;
  double _duration = 0.40;
  double _elapsed = 0.0;
  double _delayRemaining = 0.0;
  double _damage = 22.0;
  bool _isCritical = false;
  double _knockbackStrength = 215.0;

  static final Paint _outerOutlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 6.5;
  static final Paint _primaryWavePaint = Paint()
    ..color = WesternCartoonTheme.skyTurquoise
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.8;
  static final Paint _innerEchoPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;
  static final Paint _glowFillPaint = Paint()
    ..color = const Color(0x244CE8E0)
    ..style = PaintingStyle.fill;

  void _configure({
    required Vector2 origin,
    required double maxRadius,
    required double duration,
    required double damage,
    required bool isCritical,
    required double delaySeconds,
    required double knockbackStrength,
  }) {
    _hitEnemySerials.clear();
    position.setFrom(origin);
    _maxRadius = max(40.0, maxRadius);
    _duration = max(0.18, duration);
    _elapsed = 0.0;
    _delayRemaining = max(0.0, delaySeconds);
    _damage = damage;
    _isCritical = isCritical;
    _knockbackStrength = knockbackStrength;
    size.setAll(_maxRadius * 2.1);
  }

  @override
  void recycleToPool() {
    _hitEnemySerials.clear();
    if (parent != null && !isRemoving) {
      removeFromParent();
    }
    if (_freeList.length < 24 && !_freeList.contains(this)) {
      _freeList.add(this);
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    if (_delayRemaining > 0.0) {
      _delayRemaining -= dt;
      position.setFrom(game.followedTarget.position);
      return;
    }

    // Follow player slightly so expanding yodel rings stay centered on the singer.
    position.setFrom(game.followedTarget.position);

    _elapsed += dt;
    final progress = (_elapsed / _duration).clamp(0.0, 1.0);
    final currentRadius = _maxRadius * (0.22 + progress * 0.78);

    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive || _hitEnemySerials.contains(enemy.spawnSerial)) {
        continue;
      }
      final dx = enemy.position.x - position.x;
      final dy = enemy.position.y - position.y;
      final hitR = currentRadius + enemy.archetype.hitboxRadius;
      final distSq = dx * dx + dy * dy;
      if (distSq <= hitR * hitR) {
        _hitEnemySerials.add(enemy.spawnSerial);
        final dist = sqrt(max(1.0, distSq));
        _knockScratch.setValues(
          (dx / dist) * _knockbackStrength,
          (dy / dist) * _knockbackStrength,
        );
        enemy.takeDamage(
          _damage,
          isCritical: _isCritical,
          knockbackImpulse: _knockScratch,
        );
      }
    }

    if (_elapsed >= _duration) {
      recycleToPool();
    }
  }

  @override
  void render(Canvas canvas) {
    if (_delayRemaining > 0.0) {
      return;
    }
    final progress = (_elapsed / _duration).clamp(0.0, 1.0);
    final curR = _maxRadius * (0.22 + progress * 0.78);
    final center = Offset(size.x * 0.5, size.y * 0.5);

    canvas.drawCircle(center, curR, _glowFillPaint);
    canvas.drawCircle(center, curR, _outerOutlinePaint);
    canvas.drawCircle(center, curR, _primaryWavePaint);
    canvas.drawCircle(center, curR * 0.74, _innerEchoPaint);
  }
}

/// Pooled dark cowboy shadow clone (`mas_rapido_sombra` for `lucas_suertudo`)
/// spawned while moving every `2.4s`, lasting `3.0s` and firing phantom bullets.
class ShadowCloneComponent extends PooledConstructComponent {
  ShadowCloneComponent()
    : super(
        size: Vector2.all(AssetPaths.standardFrameSize),
        anchor: Anchor.center,
        priority: 15,
      );

  static final List<ShadowCloneComponent> _freeList = <ShadowCloneComponent>[];

  static ShadowCloneComponent spawn({
    required HighNoonGame game,
    required Vector2 worldPosition,
    required String characterId,
    required double bulletDamage,
    double lifetime = 3.0,
  }) {
    final ShadowCloneComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = ShadowCloneComponent();
    }
    instance.game = game;
    instance._configure(
      worldPosition: worldPosition,
      characterId: characterId,
      bulletDamage: bulletDamage,
      lifetime: lifetime,
    );
    game.world.add(instance);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  static final Paint _shadowTintPaint = Paint()
    ..colorFilter = const ColorFilter.mode(
      Color(0xD8140E24),
      BlendMode.srcATop,
    )
    ..filterQuality = FilterQuality.low;
  static final Paint _shadowAuraPaint = Paint()
    ..color = const Color(0x365E35B1)
    ..style = PaintingStyle.fill;
  static final Paint _shadowRingPaint = Paint()
    ..color = const Color(0xAAFFD54F)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2;
  static final Paint _fallbackSilhouettePaint = Paint()
    ..color = const Color(0xDD140E24);

  final Vector2 _aimScratch = Vector2.zero();
  final Vector2 _zeroPos = Vector2.zero();

  String _characterId = 'lucas_suertudo';
  double _bulletDamage = 24.0;
  double _lifetime = 3.0;
  double _elapsed = 0.0;
  double _fireCooldown = 0.14;
  Sprite? _silhouetteSprite;

  void _configure({
    required Vector2 worldPosition,
    required String characterId,
    required double bulletDamage,
    required double lifetime,
  }) {
    position.setFrom(worldPosition);
    _characterId = characterId;
    _bulletDamage = bulletDamage;
    _lifetime = lifetime;
    _elapsed = 0.0;
    _fireCooldown = 0.14;
    _silhouetteSprite = null;
    _tryBindSprite();
  }

  void _tryBindSprite() {
    if (_silhouetteSprite != null) {
      return;
    }
    final key = AssetPaths.flamePath(AssetPaths.sheetForCharacter(_characterId));
    if (game.images.containsKey(key)) {
      _silhouetteSprite = Sprite(
        game.images.fromCache(key),
        srcPosition: Vector2.zero(),
        srcSize: Vector2.all(AssetPaths.standardFrameSize),
      );
    }
  }

  @override
  void recycleToPool() {
    if (parent != null && !isRemoving) {
      removeFromParent();
    }
    if (_freeList.length < 16 && !_freeList.contains(this)) {
      _freeList.add(this);
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _elapsed += dt;
    if (_elapsed >= _lifetime) {
      recycleToPool();
      return;
    }

    _fireCooldown -= dt;
    if (_fireCooldown <= 0.0) {
      _fireCooldown = 0.62;
      _firePhantomShot();
    }
  }

  void _firePhantomShot() {
    EnemyComponent? target;
    var bestDistSq = 720.0 * 720.0;
    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - position.x;
      final dy = enemy.position.y - position.y;
      final d2 = dx * dx + dy * dy;
      if (d2 < bestDistSq) {
        bestDistSq = d2;
        target = enemy;
      }
    }
    if (target == null) {
      return;
    }

    _aimScratch
      ..setFrom(target.position)
      ..sub(position);
    if (_aimScratch.length2 < 0.001) {
      _aimScratch.setValues(1.0, 0.0);
    } else {
      _aimScratch.normalize();
    }

    final roll = game.rollCriticalDamage(_bulletDamage);
    game.spawnBallisticProjectile(
      origin: position,
      direction: _aimScratch,
      speed: 880.0,
      damage: roll.$1,
      isCritical: roll.$2,
      spriteAsset: AssetPaths.ghostBullet,
      hitboxRadius: 12.0,
      maxDuration: 1.25,
      pierceCount: 2,
      knockbackStrength: 95.0,
      piercingArchetype: true,
    );
  }

  @override
  void render(Canvas canvas) {
    _tryBindSprite();
    final center = Offset(size.x * 0.5, size.y * 0.54);
    final fadeScale = _elapsed > _lifetime - 0.35
        ? ((_lifetime - _elapsed) / 0.35).clamp(0.25, 1.0)
        : 1.0;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(fadeScale, fadeScale);
    canvas.translate(-center.dx, -center.dy);

    final footCenter = Offset(size.x * 0.5, size.y * 0.84);
    canvas.drawCircle(footCenter, 22.0, _shadowAuraPaint);
    canvas.drawCircle(footCenter, 22.0, _shadowRingPaint);

    final sprite = _silhouetteSprite;
    if (sprite != null) {
      sprite.render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: _shadowTintPaint,
      );
    } else {
      canvas.drawCircle(center, 16.0, _fallbackSilhouettePaint);
      canvas.drawCircle(center, 16.0, _shadowRingPaint);
    }
    canvas.restore();
  }
}

/// Pooled red deadeye bullseye & golden tracer VFX (`es_mediodia` for
/// `jessie_mediodia`) rendered over marked targets during execution.
class HighNoonBullseyeComponent extends PooledConstructComponent {
  HighNoonBullseyeComponent() : super(priority: 45);

  static final List<HighNoonBullseyeComponent> _freeList =
      <HighNoonBullseyeComponent>[];

  static HighNoonBullseyeComponent spawn({
    required HighNoonGame game,
    required Vector2 shooterOrigin,
    required Vector2 targetPosition,
  }) {
    final HighNoonBullseyeComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = HighNoonBullseyeComponent();
    }
    instance.game = game;
    instance._configure(
      shooterOrigin: shooterOrigin,
      targetPosition: targetPosition,
    );
    game.world.add(instance);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  static const double _duration = 0.38;
  final Vector2 _shooterOrigin = Vector2.zero();
  final Vector2 _targetPos = Vector2.zero();
  double _elapsed = 0.0;

  static final Paint _tracerOutlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..strokeWidth = 6.0
    ..strokeCap = StrokeCap.round;
  static final Paint _tracerCorePaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold
    ..strokeWidth = 3.0
    ..strokeCap = StrokeCap.round;
  static final Paint _bullseyeOuterPaint = Paint()
    ..color = const Color(0xEEFF2929)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.4;
  static final Paint _bullseyeInnerPaint = Paint()
    ..color = const Color(0xEEFFE047)
    ..style = PaintingStyle.fill;

  void _configure({
    required Vector2 shooterOrigin,
    required Vector2 targetPosition,
  }) {
    _shooterOrigin.setFrom(shooterOrigin);
    _targetPos.setFrom(targetPosition);
    position.setZero();
    _elapsed = 0.0;
  }

  @override
  void recycleToPool() {
    if (parent != null && !isRemoving) {
      removeFromParent();
    }
    if (_freeList.length < 16 && !_freeList.contains(this)) {
      _freeList.add(this);
    }
  }

  @override
  void update(double dt) {
    _elapsed += dt;
    if (_elapsed >= _duration) {
      recycleToPool();
    }
  }

  @override
  void render(Canvas canvas) {
    final p0 = Offset(_shooterOrigin.x, _shooterOrigin.y - 6.0);
    final p1 = Offset(_targetPos.x, _targetPos.y);
    final progress = (_elapsed / _duration).clamp(0.0, 1.0);
    final r = 24.0 * (1.15 - progress * 0.35);

    if (progress < 0.55) {
      canvas.drawLine(p0, p1, _tracerOutlinePaint);
      canvas.drawLine(p0, p1, _tracerCorePaint);
    }

    canvas.drawCircle(p1, r, _bullseyeOuterPaint);
    canvas.drawCircle(p1, r * 0.45, _bullseyeOuterPaint);
    canvas.drawCircle(p1, 4.5, _bullseyeInnerPaint);
    canvas.drawLine(
      Offset(p1.dx - r - 6.0, p1.dy),
      Offset(p1.dx + r + 6.0, p1.dy),
      _bullseyeOuterPaint,
    );
    canvas.drawLine(
      Offset(p1.dx, p1.dy - r - 6.0),
      Offset(p1.dx, p1.dy + r + 6.0),
      _bullseyeOuterPaint,
    );
  }
}

/// Pooled savage close-range AoE claw slash (`garras_mordidas` for `chupacabras`).
class MeleeClawSlashComponent extends PooledConstructComponent {
  MeleeClawSlashComponent() : super(anchor: Anchor.center, priority: 32);

  static final List<MeleeClawSlashComponent> _freeList =
      <MeleeClawSlashComponent>[];

  static MeleeClawSlashComponent spawn({
    required HighNoonGame game,
    required Vector2 origin,
    required Vector2 direction,
    required double radius,
    required double damage,
    required bool isCritical,
    double delaySeconds = 0.0,
  }) {
    final MeleeClawSlashComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = MeleeClawSlashComponent();
    }
    instance.game = game;
    instance._configure(
      origin: origin,
      direction: direction,
      radius: radius,
      damage: damage,
      isCritical: isCritical,
      delaySeconds: delaySeconds,
    );
    game.world.add(instance);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  static const double _slashDuration = 0.22;
  final Vector2 _dir = Vector2(1.0, 0.0);
  final Vector2 _knockScratch = Vector2.zero();

  double _radius = 92.0;
  double _damage = 32.0;
  bool _isCritical = false;
  double _delayRemaining = 0.0;
  double _elapsed = 0.0;
  bool _appliedDamage = false;

  static final Paint _clawOutlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 7.5
    ..strokeCap = StrokeCap.round;
  static final Paint _clawCrimsonPaint = Paint()
    ..color = const Color(0xFFFF3855)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4.0
    ..strokeCap = StrokeCap.round;
  static final Paint _clawHighlightPaint = Paint()
    ..color = const Color(0xFFB2FF59)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8
    ..strokeCap = StrokeCap.round;

  void _configure({
    required Vector2 origin,
    required Vector2 direction,
    required double radius,
    required double damage,
    required bool isCritical,
    required double delaySeconds,
  }) {
    position.setFrom(origin);
    if (direction.length2 > 0.001) {
      _dir
        ..setFrom(direction)
        ..normalize();
    } else {
      _dir.setValues(1.0, 0.0);
    }
    _radius = max(56.0, radius);
    _damage = damage;
    _isCritical = isCritical;
    _delayRemaining = max(0.0, delaySeconds);
    _elapsed = 0.0;
    _appliedDamage = false;
    size.setAll(_radius * 2.2);
  }

  @override
  void recycleToPool() {
    if (parent != null && !isRemoving) {
      removeFromParent();
    }
    if (_freeList.length < 20 && !_freeList.contains(this)) {
      _freeList.add(this);
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    position.setFrom(game.followedTarget.position);

    if (_delayRemaining > 0.0) {
      _delayRemaining -= dt;
      return;
    }

    if (!_appliedDamage) {
      _appliedDamage = true;
      _applySlashHits();
    }

    _elapsed += dt;
    if (_elapsed >= _slashDuration) {
      recycleToPool();
    }
  }

  void _applySlashHits() {
    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - position.x;
      final dy = enemy.position.y - position.y;
      final hitR = _radius + enemy.archetype.hitboxRadius;
      final distSq = dx * dx + dy * dy;
      if (distSq > hitR * hitR) {
        continue;
      }
      final dist = sqrt(max(1.0, distSq));
      // Close bite range hits 360°, outer claw arc covers wide 170° forward cone!
      final dot = (dx / dist) * _dir.x + (dy / dist) * _dir.y;
      if (dist <= _radius * 0.58 || dot >= -0.18) {
        _knockScratch.setValues((dx / dist) * 195.0, (dy / dist) * 195.0);
        enemy.takeDamage(
          _damage,
          isCritical: _isCritical,
          knockbackImpulse: _knockScratch,
        );
      }
    }
  }

  @override
  void render(Canvas canvas) {
    if (_delayRemaining > 0.0) {
      return;
    }
    final center = Offset(size.x * 0.5, size.y * 0.5);
    final baseAngle = atan2(_dir.y, _dir.x);
    final sweep = 1.95 * ((_elapsed / _slashDuration).clamp(0.25, 1.0));

    for (var k = -1; k <= 1; k++) {
      final r = _radius * (0.68 + k * 0.14);
      final rect = Rect.fromCircle(center: center, radius: r);
      final startA = baseAngle - sweep * 0.5 + k * 0.08;
      canvas.drawArc(rect, startA, sweep, false, _clawOutlinePaint);
      canvas.drawArc(rect, startA, sweep, false, _clawCrimsonPaint);
      canvas.drawArc(rect, startA, sweep * 0.85, false, _clawHighlightPaint);
    }
  }
}

/// Pooled sweeping rapier & whip strike (`espada_y_latigo` for `el_zorrillo`).
class RapierWhipStrikeComponent extends PooledConstructComponent {
  RapierWhipStrikeComponent() : super(priority: 34);

  static final List<RapierWhipStrikeComponent> _freeList =
      <RapierWhipStrikeComponent>[];

  static RapierWhipStrikeComponent spawn({
    required HighNoonGame game,
    required Vector2 tipTarget,
    required double damage,
    required bool isCritical,
    required int maxPierce,
    double delaySeconds = 0.0,
  }) {
    final RapierWhipStrikeComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = RapierWhipStrikeComponent();
    }
    instance.game = game;
    instance._configure(
      tipTarget: tipTarget,
      damage: damage,
      isCritical: isCritical,
      maxPierce: maxPierce,
      delaySeconds: delaySeconds,
    );
    game.world.add(instance);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  static const double _duration = 0.22;
  final Vector2 _tipTarget = Vector2.zero();
  final Vector2 _currentTip = Vector2.zero();
  final Vector2 _knockScratch = Vector2.zero();

  double _damage = 34.0;
  bool _isCritical = false;
  int _maxPierce = 5;
  double _delayRemaining = 0.0;
  double _elapsed = 0.0;
  bool _appliedHits = false;

  static final Paint _whipOutlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..strokeWidth = 9.0
    ..strokeCap = StrokeCap.round;
  static final Paint _whipLeatherPaint = Paint()
    ..color = const Color(0xFFD99438)
    ..strokeWidth = 4.5
    ..strokeCap = StrokeCap.round;
  static final Paint _rapierSilverPaint = Paint()
    ..color = const Color(0xFFEFF6FF)
    ..strokeWidth = 3.2
    ..strokeCap = StrokeCap.round;
  static final Paint _sparkPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold;

  void _configure({
    required Vector2 tipTarget,
    required double damage,
    required bool isCritical,
    required int maxPierce,
    required double delaySeconds,
  }) {
    _tipTarget.setFrom(tipTarget);
    _currentTip.setFrom(game.followedTarget.position);
    position.setZero();
    _damage = damage;
    _isCritical = isCritical;
    _maxPierce = max(1, maxPierce);
    _delayRemaining = max(0.0, delaySeconds);
    _elapsed = 0.0;
    _appliedHits = false;
  }

  @override
  void recycleToPool() {
    if (parent != null && !isRemoving) {
      removeFromParent();
    }
    if (_freeList.length < 20 && !_freeList.contains(this)) {
      _freeList.add(this);
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    if (_delayRemaining > 0.0) {
      _delayRemaining -= dt;
      return;
    }

    _elapsed += dt;
    if (_elapsed >= _duration) {
      recycleToPool();
      return;
    }

    final origin = game.followedTarget.position;
    final half = _duration * 0.50;
    final frac = _elapsed <= half
        ? (_elapsed / half).clamp(0.0, 1.0)
        : (1.0 - ((_elapsed - half) / (_duration - half))).clamp(0.0, 1.0);

    _currentTip.setValues(
      origin.x + (_tipTarget.x - origin.x) * frac,
      origin.y + (_tipTarget.y - origin.y) * frac,
    );

    if (!_appliedHits && _elapsed >= half * 0.60) {
      _appliedHits = true;
      _applyCorridorHits(origin, _tipTarget);
    }
  }

  void _applyCorridorHits(Vector2 a, Vector2 b) {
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
      final corridorW = 28.0 + enemy.archetype.hitboxRadius;
      if (dx * dx + dy * dy <= corridorW * corridorW) {
        _knockScratch.setValues((abx / abLen) * 165.0, (aby / abLen) * 165.0);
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
    game.juiceManager.emitHitSparks(b, isCrit: true);
  }

  @override
  void render(Canvas canvas) {
    if (_delayRemaining > 0.0) {
      return;
    }
    final origin = game.followedTarget.position;
    final p0 = Offset(origin.x, origin.y - 4.0);
    final p1 = Offset(_currentTip.x, _currentTip.y);

    canvas.drawLine(p0, p1, _whipOutlinePaint);
    canvas.drawLine(p0, p1, _whipLeatherPaint);
    canvas.drawLine(p0, p1, _rapierSilverPaint);
    canvas.drawCircle(p1, 6.0, _sparkPaint);
  }
}

/// Pooled glowing `'Z'` mark carved on the desert floor (`la_marca` for `el_zorrillo`)
/// that explodes after `0.45s` with guaranteed critical AoE damage!
class ZorroMarkComponent extends PooledConstructComponent {
  ZorroMarkComponent()
    : super(
        size: Vector2.all(96.0),
        anchor: Anchor.center,
        priority: 17,
      );

  static final List<ZorroMarkComponent> _freeList = <ZorroMarkComponent>[];

  static ZorroMarkComponent spawn({
    required HighNoonGame game,
    required Vector2 worldPosition,
    required double blastRadius,
    required double criticalDamage,
    double fuseSeconds = 0.45,
  }) {
    final ZorroMarkComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = ZorroMarkComponent();
    }
    instance.game = game;
    instance._configure(
      worldPosition: worldPosition,
      blastRadius: blastRadius,
      criticalDamage: criticalDamage,
      fuseSeconds: fuseSeconds,
    );
    game.world.add(instance);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  final Vector2 _knockScratch = Vector2.zero();
  double _blastRadius = 105.0;
  double _criticalDamage = 95.0;
  double _fuseSeconds = 0.45;
  double _elapsed = 0.0;

  static final Paint _zOutlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 9.0
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  static final Paint _zGoldPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4.6
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  static final Paint _zGlowRingPaint = Paint()
    ..color = const Color(0x55FF3B30)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;

  void _configure({
    required Vector2 worldPosition,
    required double blastRadius,
    required double criticalDamage,
    required double fuseSeconds,
  }) {
    position.setFrom(worldPosition);
    _blastRadius = max(60.0, blastRadius);
    _criticalDamage = criticalDamage;
    _fuseSeconds = max(0.15, fuseSeconds);
    _elapsed = 0.0;
    size.setAll(_blastRadius * 1.6);
  }

  @override
  void recycleToPool() {
    if (parent != null && !isRemoving) {
      removeFromParent();
    }
    if (_freeList.length < 16 && !_freeList.contains(this)) {
      _freeList.add(this);
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _elapsed += dt;
    if (_elapsed >= _fuseSeconds) {
      _detonateMark();
      recycleToPool();
    }
  }

  void _detonateMark() {
    ExplosionEffectComponent.spawn(
      game: game,
      worldPosition: position,
      blastRadius: _blastRadius,
    );
    game.juiceManager.emitExplosion(
      position,
      radius: _blastRadius,
      isHeavy: false,
    );
    game.spawnFloatingLabel(
      label: '¡LA MARCA!',
      worldPosition: position,
      kind: FloatingTextKind.critical,
    );

    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - position.x;
      final dy = enemy.position.y - position.y;
      final r = _blastRadius + enemy.archetype.hitboxRadius;
      final distSq = dx * dx + dy * dy;
      if (distSq <= r * r) {
        final dist = sqrt(max(1.0, distSq));
        _knockScratch.setValues((dx / dist) * 230.0, (dy / dist) * 230.0);
        enemy.takeDamage(
          _criticalDamage,
          isCritical: true,
          knockbackImpulse: _knockScratch,
        );
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final progress = (_elapsed / _fuseSeconds).clamp(0.0, 1.0);
    final cx = size.x * 0.5;
    final cy = size.y * 0.5;
    final halfSpan = 22.0 + progress * 5.0;

    canvas.drawCircle(
      Offset(cx, cy),
      _blastRadius * (0.45 + progress * 0.50),
      _zGlowRingPaint,
    );

    final path = Path()
      ..moveTo(cx - halfSpan, cy - halfSpan)
      ..lineTo(cx + halfSpan, cy - halfSpan)
      ..lineTo(cx - halfSpan, cy + halfSpan)
      ..lineTo(cx + halfSpan, cy + halfSpan);

    canvas.drawPath(path, _zOutlinePaint);
    canvas.drawPath(path, _zGoldPaint);
  }
}

/// Pooled neon hoverboard orbiting the player (`patineta_flotante` for `martin_futuro`).
class HoverboardOrbitalComponent extends PooledConstructComponent {
  HoverboardOrbitalComponent()
    : super(
        size: Vector2.all(52.0),
        anchor: Anchor.center,
        priority: 26,
      );

  static final List<HoverboardOrbitalComponent> _freeList =
      <HoverboardOrbitalComponent>[];

  static HoverboardOrbitalComponent acquire({
    required HighNoonGame game,
    required int orbitIndex,
    required int totalOrbits,
  }) {
    final HoverboardOrbitalComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = HoverboardOrbitalComponent();
    }
    instance.game = game;
    instance._resetOrbit(orbitIndex: orbitIndex, totalOrbits: totalOrbits);
    game.world.add(instance);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  int orbitIndex = 0;
  int totalOrbits = 1;
  double damage = 24.0;
  double hitCooldown = 0.50;
  double orbitRadius = 86.0;
  double angularSpeed = 3.6;
  double knockbackStrength = 175.0;

  double _orbitAngle = 0.0;
  double _clock = 0.0;
  double _cleanupTimer = 0.0;
  final Map<int, double> _lastHitTimeBySerial = <int, double>{};

  Sprite? _boardSprite;
  final Vector2 _zeroPos = Vector2.zero();
  final Vector2 _knockVec = Vector2.zero();

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _neonAuraPaint = Paint()
    ..color = const Color(0x4400E5FF)
    ..style = PaintingStyle.fill;
  static final Paint _neonRimPaint = Paint()
    ..color = const Color(0xFFFF4081)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  static final Paint _outlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;

  void _resetOrbit({required int orbitIndex, required int totalOrbits}) {
    this.orbitIndex = orbitIndex;
    this.totalOrbits = totalOrbits;
    _orbitAngle = 0.0;
    _clock = 0.0;
    _cleanupTimer = 0.0;
    _lastHitTimeBySerial.clear();
    angle = 0.0;
    _tryBindSprite();
  }

  void _tryBindSprite() {
    if (_boardSprite != null) {
      return;
    }
    final key = AssetPaths.flamePath(AssetPaths.hoverboardDisc);
    if (game.images.containsKey(key)) {
      _boardSprite = Sprite(game.images.fromCache(key));
    }
  }

  @override
  void recycleToPool() {
    _lastHitTimeBySerial.clear();
    if (parent != null && !isRemoving) {
      removeFromParent();
    }
    if (_freeList.length < 12 && !_freeList.contains(this)) {
      _freeList.add(this);
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _clock += dt;
    _orbitAngle += angularSpeed * dt;

    final phaseOffset =
        (pi * 2.0 * orbitIndex) / (totalOrbits <= 0 ? 1 : totalOrbits);
    final theta = _orbitAngle + phaseOffset;
    final center = game.followedTarget.position;

    position.setValues(
      center.x + cos(theta) * orbitRadius,
      center.y + sin(theta) * orbitRadius,
    );
    angle = theta + pi * 0.5;

    final hitRadius = size.x * 0.46;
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
          final pushLen = sqrt(max(1.0, pushDx * pushDx + pushDy * pushDy));
          _knockVec.setValues(
            (pushDx / pushLen) * knockbackStrength,
            (pushDy / pushLen) * knockbackStrength,
          );

          final roll = game.rollCriticalDamage(damage);
          enemy.takeDamage(
            roll.$1,
            isCritical: roll.$2,
            knockbackImpulse: _knockVec,
          );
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
    final c = Offset(size.x * 0.5, size.y * 0.5);
    canvas.drawCircle(c, 22.0, _neonAuraPaint);

    final sprite = _boardSprite;
    if (sprite != null) {
      sprite.render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: _spritePaint,
      );
    } else {
      final rrect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: 42.0, height: 18.0),
        const Radius.circular(9.0),
      );
      canvas.drawRRect(rrect, _neonRimPaint);
      canvas.drawRRect(rrect, _outlinePaint);
    }
  }
}

/// Pooled spinning golden trick coin (`tiro_con_truco` / `moneda_de_rebote`
/// for `fierro_negro`).
///
/// Projectiles hitting this coin ricochet at high speed with `1.8x` critical
/// damage directly into the active Boss or highest-HP living enemy!
class TrickCoinTargetComponent extends PooledConstructComponent {
  TrickCoinTargetComponent()
    : super(
        size: Vector2.all(34.0),
        anchor: Anchor.center,
        priority: 28,
      );

  static const double coinHitRadius = 26.0;
  static const int maxSimultaneousCoins = 4;

  static final List<TrickCoinTargetComponent> _freeList =
      <TrickCoinTargetComponent>[];
  static final List<TrickCoinTargetComponent> activeCoins =
      <TrickCoinTargetComponent>[];

  static TrickCoinTargetComponent spawn({
    required HighNoonGame game,
    required Vector2 startOrigin,
    required Vector2 targetPosition,
    double lifetime = 4.5,
  }) {
    while (activeCoins.length >= maxSimultaneousCoins) {
      activeCoins.first.recycleToPool();
    }

    final TrickCoinTargetComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = TrickCoinTargetComponent();
    }
    instance.game = game;
    instance._configure(
      startOrigin: startOrigin,
      targetPosition: targetPosition,
      lifetime: lifetime,
    );
    activeCoins.add(instance);
    game.world.add(instance);
    return instance;
  }

  static void clearPool() {
    activeCoins.clear();
    _freeList.clear();
  }

  final Vector2 _startPos = Vector2.zero();
  final Vector2 _targetPos = Vector2.zero();
  final Vector2 _zeroPos = Vector2.zero();

  double _lifetime = 4.5;
  double _elapsed = 0.0;
  double _spinPhase = 0.0;
  bool _isActiveCoin = false;
  Sprite? _coinSprite;

  double get hitRadius => coinHitRadius;
  bool get isCoinLive => _isActiveCoin && isMounted && !isRemoving;

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _glintRingPaint = Paint()
    ..color = const Color(0xAAFFE047)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4;
  static final Paint _coinFillPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold;
  static final Paint _outlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;

  void _configure({
    required Vector2 startOrigin,
    required Vector2 targetPosition,
    required double lifetime,
  }) {
    _startPos.setFrom(startOrigin);
    _targetPos.setFrom(targetPosition);
    position.setFrom(targetPosition);
    _lifetime = lifetime;
    _elapsed = 0.0;
    _spinPhase = 0.0;
    _isActiveCoin = true;
    _tryBindSprite();
  }

  void _tryBindSprite() {
    if (_coinSprite != null) {
      return;
    }
    final key = AssetPaths.flamePath(AssetPaths.trickCoin);
    if (game.images.containsKey(key)) {
      _coinSprite = Sprite(game.images.fromCache(key));
    }
  }

  /// Called when a projectile strikes this coin to trigger a `1.8x` crit ricochet!
  void consumeRicochet() {
    if (!_isActiveCoin) {
      return;
    }
    game.juiceManager.emitHitSparks(position, isCrit: true);
    game.spawnFloatingLabel(
      label: '¡DING!',
      worldPosition: position,
      kind: FloatingTextKind.critical,
    );
    recycleToPool();
  }

  @override
  void recycleToPool() {
    _isActiveCoin = false;
    activeCoins.remove(this);
    if (parent != null && !isRemoving) {
      removeFromParent();
    }
    if (_freeList.length < 16 && !_freeList.contains(this)) {
      _freeList.add(this);
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _elapsed += dt;
    if (_elapsed >= _lifetime) {
      recycleToPool();
      return;
    }

    _spinPhase += dt * 14.0;
    if (_elapsed < 0.16) {
      final t = (_elapsed / 0.16).clamp(0.0, 1.0);
      final arc = -22.0 * sin(t * pi);
      position.setValues(
        _startPos.x + (_targetPos.x - _startPos.x) * t,
        _startPos.y + (_targetPos.y - _startPos.y) * t + arc,
      );
    } else {
      position.setValues(
        _targetPos.x,
        _targetPos.y + sin(_spinPhase * 0.45) * 4.5,
      );
    }
  }

  @override
  void render(Canvas canvas) {
    _tryBindSprite();
    final center = Offset(size.x * 0.5, size.y * 0.5);
    canvas.drawCircle(center, 18.0 + sin(_spinPhase) * 2.0, _glintRingPaint);

    final flipScaleX = cos(_spinPhase).abs().clamp(0.28, 1.0);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(flipScaleX, 1.0);
    canvas.translate(-center.dx, -center.dy);

    final sprite = _coinSprite;
    if (sprite != null) {
      sprite.render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: _spritePaint,
      );
    } else {
      canvas.drawCircle(center, 13.0, _coinFillPaint);
      canvas.drawCircle(center, 13.0, _outlinePaint);
    }
    canvas.restore();
  }
}

/// Pooled colossal beam sweeping across the arena (`brazo_angel` for `tifon_rojo`).
class AngelArmLaserComponent extends PooledConstructComponent {
  AngelArmLaserComponent() : super(priority: 44);

  static final List<AngelArmLaserComponent> _freeList =
      <AngelArmLaserComponent>[];

  static AngelArmLaserComponent spawn({
    required HighNoonGame game,
    required Vector2 origin,
    required Vector2 direction,
    required double damage,
    double beamLength = 1480.0,
    double beamHalfWidth = 54.0,
    double duration = 0.52,
  }) {
    final AngelArmLaserComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = AngelArmLaserComponent();
    }
    instance.game = game;
    instance._configure(
      origin: origin,
      direction: direction,
      damage: damage,
      beamLength: beamLength,
      beamHalfWidth: beamHalfWidth,
      duration: duration,
    );
    game.world.add(instance);
    instance._sweepBeamDamage();
    return instance;
  }

  static void clearPool() => _freeList.clear();

  final Set<int> _hitEnemySerials = <int>{};
  final Vector2 _origin = Vector2.zero();
  final Vector2 _dir = Vector2(1.0, 0.0);
  final Vector2 _endPoint = Vector2.zero();
  final Vector2 _knockScratch = Vector2.zero();

  double _damage = 320.0;
  double _beamLength = 1480.0;
  double _beamHalfWidth = 54.0;
  double _duration = 0.52;
  double _elapsed = 0.0;

  static final Paint _beamOutlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..strokeCap = StrokeCap.round;
  static final Paint _beamOuterCyanPaint = Paint()
    ..color = const Color(0xCC00E5FF)
    ..strokeCap = StrokeCap.round;
  static final Paint _beamGoldPaint = Paint()
    ..color = const Color(0xEEFFE047)
    ..strokeCap = StrokeCap.round;
  static final Paint _beamWhiteCorePaint = Paint()
    ..color = const Color(0xFFFFFFFF)
    ..strokeCap = StrokeCap.round;

  void _configure({
    required Vector2 origin,
    required Vector2 direction,
    required double damage,
    required double beamLength,
    required double beamHalfWidth,
    required double duration,
  }) {
    _hitEnemySerials.clear();
    _origin.setFrom(origin);
    if (direction.length2 > 0.001) {
      _dir
        ..setFrom(direction)
        ..normalize();
    } else {
      _dir.setValues(1.0, 0.0);
    }
    _beamLength = beamLength;
    _beamHalfWidth = beamHalfWidth;
    _damage = damage;
    _duration = max(0.20, duration);
    _elapsed = 0.0;
    position.setZero();
    _recomputeEndPoint();
  }

  void _recomputeEndPoint() {
    _endPoint.setValues(
      _origin.x + _dir.x * _beamLength,
      _origin.y + _dir.y * _beamLength,
    );
  }

  @override
  void recycleToPool() {
    _hitEnemySerials.clear();
    if (parent != null && !isRemoving) {
      removeFromParent();
    }
    if (_freeList.length < 8 && !_freeList.contains(this)) {
      _freeList.add(this);
    }
  }

  void _sweepBeamDamage() {
    final abx = _endPoint.x - _origin.x;
    final aby = _endPoint.y - _origin.y;
    final abLenSq = abx * abx + aby * aby;

    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive || _hitEnemySerials.contains(enemy.spawnSerial)) {
        continue;
      }
      final apx = enemy.position.x - _origin.x;
      final apy = enemy.position.y - _origin.y;
      final t = abLenSq > 0.01
          ? ((apx * abx + apy * aby) / abLenSq).clamp(0.0, 1.0)
          : 0.0;
      final cx = _origin.x + abx * t;
      final cy = _origin.y + aby * t;
      final dx = enemy.position.x - cx;
      final dy = enemy.position.y - cy;
      final hitW = _beamHalfWidth + enemy.archetype.hitboxRadius;
      if (dx * dx + dy * dy <= hitW * hitW) {
        _hitEnemySerials.add(enemy.spawnSerial);
        _knockScratch.setValues(_dir.x * 340.0, _dir.y * 340.0);
        enemy.takeDamage(
          _damage,
          isCritical: true,
          knockbackImpulse: _knockScratch,
        );
      }
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _origin.setFrom(game.followedTarget.position);
    _recomputeEndPoint();
    _sweepBeamDamage();

    _elapsed += dt;
    if (_elapsed >= _duration) {
      recycleToPool();
    }
  }

  @override
  void render(Canvas canvas) {
    final progress = (_elapsed / _duration).clamp(0.0, 1.0);
    final taper = progress < 0.70
        ? 1.0
        : ((1.0 - progress) / 0.30).clamp(0.15, 1.0);
    final widthScale = _beamHalfWidth * 2.0 * taper;

    _beamOutlinePaint.strokeWidth = widthScale + 10.0;
    _beamOuterCyanPaint.strokeWidth = widthScale;
    _beamGoldPaint.strokeWidth = widthScale * 0.56;
    _beamWhiteCorePaint.strokeWidth = widthScale * 0.28;

    final p0 = Offset(_origin.x, _origin.y - 4.0);
    final p1 = Offset(_endPoint.x, _endPoint.y);

    canvas.drawLine(p0, p1, _beamOutlinePaint);
    canvas.drawLine(p0, p1, _beamOuterCyanPaint);
    canvas.drawLine(p0, p1, _beamGoldPaint);
    canvas.drawLine(p0, p1, _beamWhiteCorePaint);
    canvas.drawCircle(p0, widthScale * 0.52, _beamWhiteCorePaint);
  }
}

/// Pooled close-range martial roundhouse kick wave (`pistola_galactica_patada`
/// for `espike_espacial`).
class GalacticKickWaveComponent extends PooledConstructComponent {
  GalacticKickWaveComponent() : super(anchor: Anchor.center, priority: 31);

  static final List<GalacticKickWaveComponent> _freeList =
      <GalacticKickWaveComponent>[];

  static GalacticKickWaveComponent spawn({
    required HighNoonGame game,
    required Vector2 origin,
    required Vector2 direction,
    required double radius,
    required double damage,
    required bool isCritical,
  }) {
    final GalacticKickWaveComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = GalacticKickWaveComponent();
    }
    instance.game = game;
    instance._configure(
      origin: origin,
      direction: direction,
      radius: radius,
      damage: damage,
      isCritical: isCritical,
    );
    game.world.add(instance);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  static const double _duration = 0.24;
  final Vector2 _dir = Vector2(1.0, 0.0);
  final Vector2 _knockScratch = Vector2.zero();

  double _radius = 90.0;
  double _damage = 38.0;
  bool _isCritical = false;
  double _elapsed = 0.0;
  bool _appliedImpact = false;

  static final Paint _kickOutlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 8.0
    ..strokeCap = StrokeCap.round;
  static final Paint _kickArcPaint = Paint()
    ..color = const Color(0xFF00E5FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4.5
    ..strokeCap = StrokeCap.round;
  static final Paint _kickGoldPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4
    ..strokeCap = StrokeCap.round;

  void _configure({
    required Vector2 origin,
    required Vector2 direction,
    required double radius,
    required double damage,
    required bool isCritical,
  }) {
    position.setFrom(origin);
    if (direction.length2 > 0.001) {
      _dir
        ..setFrom(direction)
        ..normalize();
    } else {
      _dir.setValues(1.0, 0.0);
    }
    _radius = max(58.0, radius);
    _damage = damage;
    _isCritical = isCritical;
    _elapsed = 0.0;
    _appliedImpact = false;
    size.setAll(_radius * 2.2);
  }

  @override
  void recycleToPool() {
    if (parent != null && !isRemoving) {
      removeFromParent();
    }
    if (_freeList.length < 16 && !_freeList.contains(this)) {
      _freeList.add(this);
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    position.setFrom(game.followedTarget.position);

    if (!_appliedImpact) {
      _appliedImpact = true;
      for (final enemy in game.enemyPool.activeEntities) {
        if (!enemy.isAlive) {
          continue;
        }
        final dx = enemy.position.x - position.x;
        final dy = enemy.position.y - position.y;
        final hitR = _radius + enemy.archetype.hitboxRadius;
        final distSq = dx * dx + dy * dy;
        if (distSq <= hitR * hitR) {
          final dist = sqrt(max(1.0, distSq));
          final dot = (dx / dist) * _dir.x + (dy / dist) * _dir.y;
          if (dist <= _radius * 0.68 || dot >= -0.35) {
            _knockScratch.setValues((dx / dist) * 245.0, (dy / dist) * 245.0);
            enemy.takeDamage(
              _damage,
              isCritical: _isCritical,
              knockbackImpulse: _knockScratch,
            );
          }
        }
      }
    }

    _elapsed += dt;
    if (_elapsed >= _duration) {
      recycleToPool();
    }
  }

  @override
  void render(Canvas canvas) {
    final center = Offset(size.x * 0.5, size.y * 0.5);
    final baseAngle = atan2(_dir.y, _dir.x);
    final progress = (_elapsed / _duration).clamp(0.0, 1.0);
    final sweep = 2.65 * (0.45 + progress * 0.55);
    final rect = Rect.fromCircle(center: center, radius: _radius * 0.88);
    final startA = baseAngle - sweep * 0.5;

    canvas.drawArc(rect, startA, sweep, false, _kickOutlinePaint);
    canvas.drawArc(rect, startA, sweep, false, _kickArcPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: _radius * 0.68),
      startA + 0.15,
      sweep * 0.78,
      false,
      _kickGoldPaint,
    );
  }
}

/// Pooled cartoon cavalry rider (`la_division` for `don_centauro`) galloping
/// across the viewport width, trampling and knocking back every enemy in path!
class StampedeHorseComponent extends PooledConstructComponent {
  StampedeHorseComponent()
    : super(
        size: Vector2.all(76.0),
        anchor: Anchor.center,
        priority: 35,
      );

  static final List<StampedeHorseComponent> _freeList =
      <StampedeHorseComponent>[];

  static StampedeHorseComponent spawn({
    required HighNoonGame game,
    required Vector2 startPosition,
    required double endWorldX,
    required double speed,
    required double damage,
    double gallopPhaseOffset = 0.0,
  }) {
    final StampedeHorseComponent instance;
    if (_freeList.isNotEmpty &&
        !_freeList.last.isMounted &&
        !_freeList.last.isRemoving) {
      instance = _freeList.removeLast();
    } else {
      instance = StampedeHorseComponent();
    }
    instance.game = game;
    instance._configure(
      startPosition: startPosition,
      endWorldX: endWorldX,
      speed: speed,
      damage: damage,
      gallopPhaseOffset: gallopPhaseOffset,
    );
    game.world.add(instance);
    return instance;
  }

  static void clearPool() => _freeList.clear();

  final Set<int> _trampledEnemySerials = <int>{};
  final Vector2 _knockScratch = Vector2.zero();
  final Vector2 _zeroPos = Vector2.zero();

  double _baseY = 0.0;
  double _endWorldX = 800.0;
  double _speed = 690.0;
  double _damage = 96.0;
  double _gallopPhase = 0.0;
  double _dustTimer = 0.05;
  Sprite? _horseSprite;

  static final Paint _spritePaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _shadowPaint = Paint()..color = const Color(0x441E120A);
  static final Paint _fallbackHorsePaint = Paint()
    ..color = const Color(0xFF9C5A2B);
  static final Paint _outlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.2;

  void _configure({
    required Vector2 startPosition,
    required double endWorldX,
    required double speed,
    required double damage,
    required double gallopPhaseOffset,
  }) {
    _trampledEnemySerials.clear();
    position.setFrom(startPosition);
    _baseY = startPosition.y;
    _endWorldX = endWorldX;
    _speed = max(320.0, speed);
    _damage = damage;
    _gallopPhase = gallopPhaseOffset;
    _dustTimer = 0.04;
    _tryBindSprite();
  }

  void _tryBindSprite() {
    if (_horseSprite != null) {
      return;
    }
    final key = AssetPaths.flamePath(AssetPaths.stampedeHorse);
    if (game.images.containsKey(key)) {
      _horseSprite = Sprite(game.images.fromCache(key));
    }
  }

  @override
  void recycleToPool() {
    _trampledEnemySerials.clear();
    if (parent != null && !isRemoving) {
      removeFromParent();
    }
    if (_freeList.length < 15 && !_freeList.contains(this)) {
      _freeList.add(this);
    }
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    _gallopPhase += dt * 18.0;
    position.x += _speed * dt;
    position.y = _baseY - sin(_gallopPhase).abs() * 8.0;

    _dustTimer -= dt;
    if (_dustTimer <= 0.0) {
      _dustTimer = 0.14;
      game.juiceManager.emitWalkDust(position);
    }

    const trampleRadius = 46.0;
    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive ||
          _trampledEnemySerials.contains(enemy.spawnSerial)) {
        continue;
      }
      final dx = enemy.position.x - position.x;
      final dy = enemy.position.y - position.y;
      final r = trampleRadius + enemy.archetype.hitboxRadius;
      if (dx * dx + dy * dy <= r * r) {
        _trampledEnemySerials.add(enemy.spawnSerial);
        final pushY = dy >= 0.0 ? 85.0 : -85.0;
        _knockScratch.setValues(290.0, pushY);
        enemy.takeDamage(
          _damage,
          isCritical: true,
          knockbackImpulse: _knockScratch,
        );
      }
    }

    if (position.x >= _endWorldX) {
      recycleToPool();
    }
  }

  @override
  void render(Canvas canvas) {
    _tryBindSprite();
    final center = Offset(size.x * 0.5, size.y * 0.5);

    canvas.save();
    canvas.translate(size.x * 0.5, size.y * 0.88);
    canvas.scale(26.0, 7.5);
    canvas.drawCircle(Offset.zero, 1.0, _shadowPaint);
    canvas.restore();

    final sprite = _horseSprite;
    if (sprite != null) {
      sprite.render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: _spritePaint,
      );
    } else {
      final body = RRect.fromRectAndRadius(
        Rect.fromCenter(center: center, width: 52.0, height: 32.0),
        const Radius.circular(10.0),
      );
      canvas.drawRRect(body, _fallbackHorsePaint);
      canvas.drawRRect(body, _outlinePaint);
    }
  }
}
