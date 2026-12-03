import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/sprite.dart';
import 'package:flutter/services.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../models/character_model.dart';
import '../../models/game_session_state.dart';
import '../../models/weapon_model.dart';
import '../../ui/theme/western_cartoon_theme.dart';
import '../abilities/hero_passive_behaviors.dart';
import '../high_noon_game.dart';
import '../world/infinite_desert_map.dart';
import 'enemy_component.dart';
import 'floating_text_component.dart';
import 'hazard_component.dart';

/// 8-directional compass orientation matching the 8 rows (`0..7`) of each
/// `512x512` playable cowboy spritesheet (`64x64` cells x 8 frames per row).
enum FacingDirection8 {
  down(0),
  downRight(1),
  right(2),
  upRight(3),
  up(4),
  upLeft(5),
  left(6),
  downLeft(7);

  const FacingDirection8(this.rowIndex);

  final int rowIndex;

  /// Resolves the closest 45-degree octant for any 2D movement vector [dir].
  static FacingDirection8 fromVector(Vector2 dir) {
    if (dir.length2 < 0.0001) {
      return FacingDirection8.down;
    }
    final angle = atan2(dir.y, dir.x);
    final octant = (angle / (pi / 4.0)).round();
    switch (octant) {
      case 0:
        return FacingDirection8.right;
      case 1:
        return FacingDirection8.downRight;
      case 2:
        return FacingDirection8.down;
      case 3:
        return FacingDirection8.downLeft;
      case 4:
      case -4:
        return FacingDirection8.left;
      case -3:
        return FacingDirection8.upLeft;
      case -2:
        return FacingDirection8.up;
      case -1:
        return FacingDirection8.upRight;
      default:
        return FacingDirection8.down;
    }
  }
}

/// Dynamic floating Wild West virtual joystick mounted across `camera.viewport`.
///
/// Appears directly under the player's finger/pointer wherever they press on
/// the gameplay screen, tracks 360° drag movement relative to that touch point,
/// and hides cleanly when released or when outside `GameRunPhase.playing`.
class WesternVirtualJoystick extends PositionComponent
    with HasGameReference<HighNoonGame>, DragCallbacks {
  WesternVirtualJoystick({
    required this.hostGame,
    this.knobRadius = 56.0,
  }) : super(
         position: Vector2.zero(),
         size: Vector2(1280.0, 720.0),
         priority: 90,
       );

  final HighNoonGame hostGame;
  final double knobRadius;

  static const double _baseVisualRadius = 56.0;
  static const double _knobVisualRadius = 23.0;

  static final Paint _baseFillPaint = Paint()..color = const Color(0x804E2A14);
  static final Paint _baseInnerRingPaint = Paint()
    ..color = const Color(0x55FFC933)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2;
  static final Paint _baseOutlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.4;
  static final Paint _tetherPaint = Paint()
    ..color = const Color(0x88FFC933)
    ..strokeWidth = 3.0
    ..strokeCap = StrokeCap.round;
  static final Paint _knobFillPaint = Paint()..color = const Color(0xDDFFC933);
  static final Paint _knobHiPaint = Paint()..color = const Color(0xAAFFF3D6);
  static final Paint _knobOutlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.2;

  /// Current clamped knob offset (`<= knobRadius`) from [touchOrigin].
  final Vector2 delta = Vector2.zero();

  final Vector2 _unscaledDelta = Vector2.zero();
  final Vector2 _relativeDeltaScratch = Vector2.zero();
  final Vector2 _touchOrigin = Vector2.zero();

  int? _activePointerId;
  bool _isDragging = false;

  /// Normalized `-1..1` displacement vector consumed by [PlayerComponent].
  Vector2 get relativeDelta {
    if (knobRadius <= 0.0001) {
      _relativeDeltaScratch.setZero();
      return _relativeDeltaScratch;
    }
    _relativeDeltaScratch
      ..setFrom(delta)
      ..scale(1.0 / knobRadius);
    return _relativeDeltaScratch;
  }

  /// True while an active touch/pointer is steering on screen.
  bool get isActiveTouch => _isDragging;

  /// Screen/viewport coordinate where the active finger pressed down.
  Vector2 get touchOrigin => _touchOrigin;

  bool get _isInteractive =>
      hostGame.sessionState.phase.value == GameRunPhase.playing &&
      hostGame.metaProgression.virtualJoystickEnabled;

  void _syncViewportBounds() {
    if (hostGame.hasLayout) {
      final gs = hostGame.size;
      if (gs.x > 0 && gs.y > 0 && (size.x != gs.x || size.y != gs.y)) {
        size.setFrom(gs);
      }
    }
  }

  @override
  void onMount() {
    super.onMount();
    _syncViewportBounds();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x > 0 && size.y > 0) {
      this.size.setFrom(size);
    }
  }

  @override
  bool containsLocalPoint(Vector2 point) {
    _syncViewportBounds();
    return _isInteractive &&
        point.x >= 0.0 &&
        point.y >= 0.0 &&
        point.x <= size.x &&
        point.y <= size.y;
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    if (!_isInteractive || _activePointerId != null) {
      return;
    }
    _activePointerId = event.pointerId;
    _isDragging = true;
    _touchOrigin.setFrom(event.localPosition);
    _unscaledDelta.setZero();
    delta.setZero();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (!_isInteractive || event.pointerId != _activePointerId) {
      return;
    }
    _unscaledDelta.add(event.localDelta);
    _recomputeClampedDelta();
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    if (event.pointerId == _activePointerId) {
      onDragStop();
    }
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    if (event.pointerId == _activePointerId) {
      onDragStop();
    }
  }

  void _recomputeClampedDelta() {
    delta.setFrom(_unscaledDelta);
    final maxR2 = knobRadius * knobRadius;
    if (delta.length2 > maxR2) {
      delta.scaleTo(knobRadius);
    }
  }

  /// Clears active drag state and hides the floating joystick.
  void onDragStop() {
    _activePointerId = null;
    _isDragging = false;
    _unscaledDelta.setZero();
    delta.setZero();
  }

  @override
  void update(double dt) {
    if (!isMounted) {
      return;
    }
    _syncViewportBounds();
    if (!_isInteractive && (_isDragging || !delta.isZero())) {
      onDragStop();
    }
  }

  @override
  void render(Canvas canvas) {
    if (!_isInteractive || !_isDragging) {
      return;
    }
    final baseCenter = Offset(_touchOrigin.x, _touchOrigin.y);
    final knobCenter = Offset(
      _touchOrigin.x + delta.x,
      _touchOrigin.y + delta.y,
    );

    canvas.drawCircle(baseCenter, _baseVisualRadius, _baseFillPaint);
    canvas.drawCircle(
      baseCenter,
      _baseVisualRadius * 0.70,
      _baseInnerRingPaint,
    );
    canvas.drawCircle(baseCenter, _baseVisualRadius, _baseOutlinePaint);

    if (!delta.isZero()) {
      canvas.drawLine(baseCenter, knobCenter, _tetherPaint);
    }

    canvas.drawCircle(knobCenter, _knobVisualRadius, _knobFillPaint);
    canvas.drawCircle(
      Offset(knobCenter.dx - 4.5, knobCenter.dy - 4.5),
      _knobVisualRadius * 0.34,
      _knobHiPaint,
    );
    canvas.drawCircle(knobCenter, _knobVisualRadius, _knobOutlinePaint);
  }
}

/// Active cowboy hero controlled by hybrid WASD/Arrow keys + Virtual Joystick.
///
/// Implements:
/// - Normalized 8-way / analog 360° movement + walking dust particles.
/// - True 8-directional `512x512` (`8x8` `64x64` cells) cartoon spritesheet
///   animations (`down`, `downRight`, `right`, `upRight`, `up`, `upLeft`,
///   `left`, `downLeft`, with 4 idle + 4 walk frames per direction).
/// - Contact hitbox, i-frame window, passive HP regeneration, and local HP bar.
/// - Signature passives for all 7 playable cowboys (`arturo_morgan`,
///   `comisario_leno`, `tipo_sin_apodo`, `yango_desencadenado`,
///   `gringo_camaleon`, `mariachi_solitario`, `jinete_calavera`).
class PlayerComponent extends PositionComponent
    with HasGameReference<HighNoonGame>, KeyboardHandler, CollisionCallbacks {
  PlayerComponent({required this._character})
    : super(
        size: Vector2.all(AssetPaths.standardFrameSize),
        anchor: Anchor.center,
        priority: 20,
      );

  static const double contactInvulnerabilityDuration = 0.46;
  static const double dodgeInvulnerabilityDuration = 0.28;
  static const double cactusDamageCooldownDuration = 0.65;
  static const double baseHpRegenPerSecond = 0.65;
  static const double deathAnimationDuration = 1.05;

  static final Paint _normalPaint = Paint()..filterQuality = FilterQuality.low;
  static final Paint _hurtFlashPaint = Paint()
    ..colorFilter = const ColorFilter.mode(
      Color(0xEBFFFFFF),
      BlendMode.srcATop,
    )
    ..filterQuality = FilterQuality.low;
  static final Paint _blinkPaint = Paint()
    ..color = const Color(0x99FFFFFF)
    ..filterQuality = FilterQuality.low;
  static final Paint _immunityBlinkPaint = Paint()
    ..color = const Color(0x30FFF3B0)
    ..filterQuality = FilterQuality.low;
  static final Paint _deathFadePaint = Paint()
    ..colorFilter = const ColorFilter.mode(
      Color(0x664E2A14),
      BlendMode.srcATop,
    )
    ..filterQuality = FilterQuality.low;
  static final Paint _shadowPaint = Paint()..color = const Color(0x401E120A);
  static final Paint _hatCrownPaint = Paint()
    ..color = WesternCartoonTheme.saloonWoodMid;
  static final Paint _hatBandPaint = Paint()
    ..color = WesternCartoonTheme.banditCrimson;
  static final Paint _dizzyStarPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold;
  static final Paint _soulHaloPaint = Paint()
    ..color = const Color(0xB8FFF3D6)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2;

  // Local cartoon HP bar paints
  static final Paint _hpFramePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack;
  static final Paint _hpMissingPaint = Paint()
    ..color = const Color(0xFF4A1814);
  static final Paint _hpGreenPaint = Paint()
    ..color = WesternCartoonTheme.cactusGreen;
  static final Paint _hpGoldPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold;
  static final Paint _hpCrimsonPaint = Paint()
    ..color = WesternCartoonTheme.banditCrimson;

  static final Paint _fallbackHeroPaint = Paint()
    ..color = WesternCartoonTheme.skyTurquoise;
  static final Paint _fallbackOutlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  static final Paint _fallbackDirPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold
    ..strokeWidth = 3.2
    ..strokeCap = StrokeCap.round;

  late final CircleHitbox _hitbox = CircleHitbox(
    radius: 17.0,
    anchor: Anchor.center,
    position: Vector2(32.0, 36.0),
    collisionType: CollisionType.active,
  );

  CharacterModel _character;
  WesternVirtualJoystick? virtualJoystick;

  // Keyboard directional flags
  bool _upPressed = false;
  bool _downPressed = false;
  bool _leftPressed = false;
  bool _rightPressed = false;
  Vector2? _syntheticInputOverride;

  final Vector2 _inputVector = Vector2.zero();
  final Vector2 _facingDirection = Vector2(0.0, 1.0);
  final Vector2 _zeroPos = Vector2.zero();

  FacingDirection8 _facingDirection8 = FacingDirection8.down;
  bool _facingLeft = false;
  bool _isMoving = false;
  bool _isDead = false;
  double _deathAnimElapsed = 0.0;
  bool _deathSequenceCompleted = false;
  bool _deathGroundImpactEmitted = false;

  double _maxHp = 120.0;
  double _currentHp = 120.0;
  double _invulnerabilityTimer = 0.0;
  double _immunityTimer = 0.0;
  double _cactusHurtCooldown = 0.0;
  double _hurtFlashTimer = 0.0;
  double _walkDustTimer = 0.0;
  double _regenHealFeedbackAccumulator = 0.0;

  // Character passive state & strategy
  late HeroPassiveBehavior _passiveBehavior = HeroPassiveRegistry.forCharacter(
    _character,
  );
  double _stationarySeconds = 0.0;
  int _dodgesTriggered = 0;

  // Stackable basic level-up card bonuses (reset each run)
  double _bonusCritDamageFraction = 0.0;
  double _bonusArmorReductionFraction = 0.0;
  double _bonusCritChanceFraction = 0.0;

  // 8-directional animation tickers (index = FacingDirection8.rowIndex 0..7)
  final List<SpriteAnimationTicker> _idleTickers8 = <SpriteAnimationTicker>[];
  final List<SpriteAnimationTicker> _walkTickers8 = <SpriteAnimationTicker>[];
  bool _has8DirectionalSheet = false;

  // Legacy 1-row fallback tickers (if a 512x64 test sheet is used)
  SpriteAnimationTicker? _legacyIdleTicker;
  SpriteAnimationTicker? _legacyWalkTicker;

  CharacterModel get character => _character;
  HeroPassiveBehavior get passiveBehavior => _passiveBehavior;
  Vector2 get facingDirection => _facingDirection;
  FacingDirection8 get facingDirection8 => _facingDirection8;
  bool get facingLeft => _facingLeft;
  bool get isMoving => _isMoving;
  bool get isDead => _isDead;
  bool get isPlayingDeathAnimation => _isDead && !_deathSequenceCompleted;
  double get deathAnimationProgress => !_isDead
      ? 0.0
      : (_deathAnimElapsed / deathAnimationDuration).clamp(0.0, 1.0);
  double get maxHp => _maxHp;
  double get currentHp => _currentHp;
  double get stationarySeconds => _stationarySeconds;
  bool get isInvulnerable => _invulnerabilityTimer > 0.0 || _immunityTimer > 0.0;
  bool get hasDamageImmunity => _immunityTimer > 0.0;
  double get immunityRemainingSeconds => _immunityTimer;
  bool get isBlinkingFromImmunity {
    final activeTimer = _immunityTimer > 0.0
        ? _immunityTimer
        : _invulnerabilityTimer;
    return activeTimer > 0.0 && ((activeTimer * 16.0).floor().isOdd);
  }
  int get dodgesTriggered => _dodgesTriggered;
  bool get ignoresGroundHazards => _passiveBehavior.ignoresGroundHazards;
  bool get enablesHomingBallistics => _passiveBehavior.enablesHomingBallistics;
  EnemyComponent? get priorityTarget =>
      _passiveBehavior.resolvePriorityTarget(this);

  /// Missing HP fraction (`0.0` at full HP -> `1.0` near zero HP).
  double get missingHpRatio =>
      _maxHp <= 0.0 ? 0.0 : (1.0 - (_currentHp / _maxHp)).clamp(0.0, 1.0);

  /// True when `El Tipo Sin Apodo` has stood still >= 1.0s (*"Mirada de Acero"*).
  bool get isStationaryFocusActive =>
      _character.passive.hasStationaryFocus &&
      _stationarySeconds >= _character.passive.stationaryThresholdSeconds;

  /// Effective enemy spawn density multiplier (`1.10` for Arturo, `1.08` for Jinete).
  double get enemyDensityMultiplier =>
      1.0 + _character.passive.enemyDensityBonus;

  /// Character passive bonus to AoE & orbital radii (`+0.25` for Mariachi).
  double get characterAreaBonus => _character.passive.areaRadiusBonus;

  /// Effective movement speed combining hero base, Cantina, `botas_espuelas`, and hero passive.
  double get effectiveMoveSpeed {
    final cantina = game.metaProgression
        .statBonusesFor(_character.id)
        .moveSpeedMultiplierBonus;
    final passiveBoots = game.weaponManager.moveSpeedBonus;
    return _character.stats.moveSpeed *
        (1.0 + cantina + passiveBoots) *
        _passiveBehavior.modifyMoveSpeedMultiplier(this);
  }

  /// Effective global damage multiplier combining hero, Cantina, `whisky_anejo`, and hero passive.
  double get effectiveDamageMultiplier {
    final cantina = game.metaProgression
        .statBonusesFor(_character.id)
        .damageMultiplierBonus;
    final passiveWhisky = game.weaponManager.damageBonus;
    return _character.stats.damageMultiplier *
        (1.0 + cantina + passiveWhisky) *
        _passiveBehavior.modifyDamageMultiplier(this);
  }

  /// Effective fire-rate multiplier delegating to active `HeroPassiveBehavior`.
  double get effectiveFireRateMultiplier =>
      _character.stats.attackSpeedMultiplier *
      _passiveBehavior.modifyFireRateMultiplier(this);

  /// Effective critical hit probability (`0.0..0.90`), delegating to active `HeroPassiveBehavior`.
  double get effectiveCritChance =>
      (_character.stats.critChance +
              game.weaponManager.critChanceBonus +
              _bonusCritChanceFraction +
              _passiveBehavior.modifyCritChance(this))
          .clamp(0.0, 0.90);

  /// Effective critical damage multiplier (`1.75` base + stackable `+1%` basic cards).
  double get effectiveCritDamageMultiplier => 1.75 + _bonusCritDamageFraction;
  double get bonusCritDamageFraction => _bonusCritDamageFraction;
  double get bonusArmorReductionFraction => _bonusArmorReductionFraction;
  double get bonusCritChanceFraction => _bonusCritChanceFraction;

  /// Effective flat armor reducing contact damage.
  double get effectiveArmor =>
      _character.stats.armor +
      game.weaponManager.flatArmorBonus +
      _passiveBehavior.modifyFlatArmor(this);

  /// Effective pickup magnet radius.
  double get effectivePickupRadius {
    final cantina = game.metaProgression
        .statBonusesFor(_character.id)
        .magnetMultiplierBonus;
    final passiveMagnet = game.weaponManager.magnetRadiusBonus;
    return _character.stats.pickupRadius * (1.0 + cantina + passiveMagnet);
  }

  /// Effective gold multiplier (Arturo `+15%`, Gringo `+20%`, per-hero Cantina, `bolsa_pepitas`).
  double get effectiveGoldMultiplier {
    final cantina = game.metaProgression
        .statBonusesFor(_character.id)
        .goldMultiplierBonus;
    final passiveGold = game.weaponManager.goldBonus;
    return 1.0 +
        _character.passive.goldMultiplierBonus +
        cantina +
        passiveGold;
  }

  /// Effective XP gain multiplier (`1.0 + bolsa_pepitas`).
  double get effectiveXpMultiplier => 1.0 + game.weaponManager.xpBonus;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    if (!_hitbox.isMounted) {
      await add(_hitbox);
    }
    _bindCharacterAnimations();
  }

  /// Resets the cowboy at `(0, 0)` for a new run with [newCharacter].
  void resetForRun(CharacterModel newCharacter) {
    _character = newCharacter;
    _passiveBehavior = HeroPassiveRegistry.forCharacter(newCharacter);
    position.setZero();
    _upPressed = false;
    _downPressed = false;
    _leftPressed = false;
    _rightPressed = false;
    _syntheticInputOverride = null;
    _inputVector.setZero();
    _facingDirection.setValues(0.0, 1.0);
    _facingDirection8 = FacingDirection8.down;
    _facingLeft = false;
    _isMoving = false;
    _isDead = false;
    _deathAnimElapsed = 0.0;
    _deathSequenceCompleted = false;
    _deathGroundImpactEmitted = false;
    _invulnerabilityTimer = 0.0;
    _immunityTimer = 0.0;
    _cactusHurtCooldown = 0.0;
    _hurtFlashTimer = 0.0;
    _walkDustTimer = 0.0;
    _regenHealFeedbackAccumulator = 0.0;
    _stationarySeconds = 0.0;
    _dodgesTriggered = 0;
    _bonusCritDamageFraction = 0.0;
    _bonusArmorReductionFraction = 0.0;
    _bonusCritChanceFraction = 0.0;

    game.sessionState.setStationaryFocus(false);
    _passiveBehavior.onRunStart(this);

    _maxHp = _computeEffectiveMaxHp();
    _currentHp = _maxHp;
    _hitbox.collisionType = CollisionType.active;

    game.sessionState.updateHp(current: _currentHp, maximum: _maxHp);
    _bindCharacterAnimations();
  }

  double _computeEffectiveMaxHp() {
    final cantinaHp = game.metaProgression
        .statBonusesFor(_character.id)
        .flatMaxHpBonus;
    final hpMult = _passiveBehavior.modifyMaxHpMultiplier(this);
    final baseHp = _character.stats.maxHp;
    final bonusHp = cantinaHp + game.weaponManager.flatMaxHpBonus;
    if (hpMult < 0.99 && baseHp <= 80.0) {
      return max(1.0, baseHp + (bonusHp * hpMult));
    }
    return max(1.0, (baseHp + bonusHp) * hpMult);
  }

  /// Recalculates `maxHp` when `placa_hierro` is upgraded mid-run.
  void refreshMaxHpFromPassives() {
    final updatedMax = _computeEffectiveMaxHp();
    final delta = updatedMax - _maxHp;
    _maxHp = updatedMax;
    if (delta > 0.0 && !_isDead) {
      _currentHp = (_currentHp + delta).clamp(0.0, _maxHp);
    } else {
      _currentHp = _currentHp.clamp(0.0, _maxHp);
    }
    game.sessionState.updateHp(current: _currentHp, maximum: _maxHp);
  }

  /// Delegates per-target damage scaling (e.g. `vaquero_antifaz` 2x vs supernatural/bosses).
  double modifyDamageAgainstEnemy(EnemyComponent enemy, double rawDamage) =>
      _passiveBehavior.modifyDamageAgainstEnemy(this, enemy, rawDamage);

  /// Delegates deterministic Angel Arm Laser trigger (`tifon_rojo`).
  bool triggerAngelArmLaser() => _passiveBehavior.triggerAngelArmLaser(this);

  /// Notifies active passive strategy that a weapon volley just fired.
  void notifyWeaponFired(
    WeaponDefinition weapon,
    int level,
    Vector2 aimDirection,
  ) {
    WesternAudioService.instance.playWeaponVolley(weapon.id);
    _passiveBehavior.onWeaponFired(this, weapon, level, aimDirection);
  }

  /// Notifies active passive strategy that an enemy was defeated.
  void notifyEnemyKilled(EnemyKilledEvent event) {
    _passiveBehavior.onEnemyKilled(this, event);
  }

  /// Records a successful dodge and plays cartoon feedback.
  void recordDodgeTriggered({String label = '¡ESQUIVA!'}) {
    _dodgesTriggered += 1;
    _invulnerabilityTimer = max(
      _invulnerabilityTimer,
      dodgeInvulnerabilityDuration,
    );
    game.spawnFloatingLabel(
      label: label,
      worldPosition: position,
      kind: FloatingTextKind.heal,
    );
    game.juiceManager.emitHitSparks(position, isCrit: true);
  }

  /// Grants temporary invulnerability frames (e.g. lucky hat shield or martial dash).
  void grantInvulnerability(double seconds) {
    if (seconds > 0.0) {
      _invulnerabilityTimer = max(_invulnerabilityTimer, seconds);
    }
  }

  /// Grants complete blinking damage immunity (e.g. "Inmunidad durante 3 segundos" card)
  /// protecting against all enemy, boss, projectile, and cactus damage while blinking.
  void grantDamageImmunity(double seconds) {
    if (seconds <= 0.0 || _isDead) {
      return;
    }
    _immunityTimer = max(_immunityTimer, seconds);
    _invulnerabilityTimer = max(_invulnerabilityTimer, seconds);
    game.spawnFloatingLabel(
      label: '¡INMUNIDAD ${seconds.round()}S!',
      worldPosition: position,
      kind: FloatingTextKind.heal,
    );
  }

  /// Grants stackable critical damage bonus (e.g. `0.01` = `+1%` crit damage).
  void addBonusCritDamagePercent(double fraction) {
    if (fraction <= 0.0) return;
    _bonusCritDamageFraction += fraction;
    final totalPct = (_bonusCritDamageFraction * 100.0).round();
    game.spawnFloatingLabel(
      label: '+1% DAÑO CRÍTICO (+$totalPct%)',
      worldPosition: position,
      kind: FloatingTextKind.critical,
    );
  }

  /// Grants stackable percentage armor damage reduction (e.g. `0.01` = `+1%`, max `70%`).
  void addBonusArmorPercent(double fraction) {
    if (fraction <= 0.0) return;
    _bonusArmorReductionFraction = (_bonusArmorReductionFraction + fraction)
        .clamp(0.0, 0.70);
    final totalPct = (_bonusArmorReductionFraction * 100.0).round();
    game.spawnFloatingLabel(
      label: '+1% ARMADURA (+$totalPct%)',
      worldPosition: position,
      kind: FloatingTextKind.heal,
    );
  }

  /// Grants stackable critical strike probability bonus (e.g. `0.01` = `+1%`).
  void addBonusCritChancePercent(double fraction) {
    if (fraction <= 0.0) return;
    _bonusCritChanceFraction += fraction;
    final totalPct = (_bonusCritChanceFraction * 100.0).round();
    game.spawnFloatingLabel(
      label: '+1% PROB. CRÍTICA (+$totalPct%)',
      worldPosition: position,
      kind: FloatingTextKind.critical,
    );
  }

  /// Restores the cowboy from lethal damage at [hpFraction] of `maxHp`.
  void reviveWithFraction(
    double hpFraction, {
    double invulnerabilitySeconds = 1.8,
  }) {
    _isDead = false;
    _deathAnimElapsed = 0.0;
    _deathSequenceCompleted = false;
    _deathGroundImpactEmitted = false;
    _currentHp = (_maxHp * hpFraction).clamp(1.0, _maxHp);
    _invulnerabilityTimer = max(_invulnerabilityTimer, invulnerabilitySeconds);
    _immunityTimer = 0.0;
    _hurtFlashTimer = 0.0;
    _hitbox.collisionType = CollisionType.active;
    game.sessionState.updateHp(current: _currentHp, maximum: _maxHp);
  }

  /// Optional test helper to inject deterministic directional movement.
  void setSyntheticInput(Vector2? direction) {
    _syntheticInputOverride = direction?.clone();
  }

  void clearInputState() {
    _upPressed = false;
    _downPressed = false;
    _leftPressed = false;
    _rightPressed = false;
    _syntheticInputOverride = null;
    virtualJoystick?.onDragStop();
  }

  void _bindCharacterAnimations() {
    _idleTickers8.clear();
    _walkTickers8.clear();
    _has8DirectionalSheet = false;
    _legacyIdleTicker = null;
    _legacyWalkTicker = null;

    final key = AssetPaths.flamePath(
      AssetPaths.sheetForCharacter(_character.id),
    );
    if (!game.images.containsKey(key)) {
      return;
    }

    final sheet = game.images.fromCache(key);
    final frameVec = Vector2.all(AssetPaths.standardFrameSize);
    final required8DirHeight =
        (AssetPaths.standardFrameSize * AssetPaths.characterDirectionRows)
            .round();

    if (sheet.height >= required8DirHeight) {
      for (var row = 0; row < AssetPaths.characterDirectionRows; row++) {
        final rowY = row * AssetPaths.standardFrameSize;
        final idleAnim = SpriteAnimation.fromFrameData(
          sheet,
          SpriteAnimationData.sequenced(
            amount: AssetPaths.idleFrameCount,
            stepTime: 0.16,
            textureSize: frameVec,
            texturePosition: Vector2(0.0, rowY),
          ),
        );
        final walkAnim = SpriteAnimation.fromFrameData(
          sheet,
          SpriteAnimationData.sequenced(
            amount: AssetPaths.walkFrameCount,
            stepTime: 0.10,
            textureSize: frameVec,
            texturePosition: Vector2(
              AssetPaths.walkStartFrame * AssetPaths.standardFrameSize,
              rowY,
            ),
          ),
        );
        _idleTickers8.add(idleAnim.createTicker());
        _walkTickers8.add(walkAnim.createTicker());
      }
      _has8DirectionalSheet = true;
    } else {
      final idle = SpriteAnimation.fromFrameData(
        sheet,
        SpriteAnimationData.sequenced(
          amount: AssetPaths.idleFrameCount,
          stepTime: 0.16,
          textureSize: frameVec,
        ),
      );
      final walk = SpriteAnimation.fromFrameData(
        sheet,
        SpriteAnimationData.sequenced(
          amount: AssetPaths.walkFrameCount,
          stepTime: 0.10,
          textureSize: frameVec,
          texturePosition: Vector2(
            AssetPaths.walkStartFrame * AssetPaths.standardFrameSize,
            0.0,
          ),
        ),
      );
      _legacyIdleTicker = idle.createTicker();
      _legacyWalkTicker = walk.createTicker();
    }
  }

  @override
  bool onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    _upPressed =
        keysPressed.contains(LogicalKeyboardKey.keyW) ||
        keysPressed.contains(LogicalKeyboardKey.arrowUp);
    _downPressed =
        keysPressed.contains(LogicalKeyboardKey.keyS) ||
        keysPressed.contains(LogicalKeyboardKey.arrowDown);
    _leftPressed =
        keysPressed.contains(LogicalKeyboardKey.keyA) ||
        keysPressed.contains(LogicalKeyboardKey.arrowLeft);
    _rightPressed =
        keysPressed.contains(LogicalKeyboardKey.keyD) ||
        keysPressed.contains(LogicalKeyboardKey.arrowRight);
    return false;
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }
    if (_isDead) {
      if (!_deathSequenceCompleted) {
        _deathAnimElapsed += dt;
        if (_hurtFlashTimer > 0.0) {
          _hurtFlashTimer = max(0.0, _hurtFlashTimer - dt);
        }
        if (!_deathGroundImpactEmitted && _deathAnimElapsed >= 0.42) {
          _deathGroundImpactEmitted = true;
          game.juiceManager.emitWalkDust(position);
          game.juiceManager.emitEnemyDeathBurst(position);
        }
        if (_deathAnimElapsed >= deathAnimationDuration) {
          _deathSequenceCompleted = true;
          game.handlePlayerDeath();
        }
      }
      return;
    }

    if (_invulnerabilityTimer > 0.0) {
      _invulnerabilityTimer = max(0.0, _invulnerabilityTimer - dt);
    }
    if (_immunityTimer > 0.0) {
      _immunityTimer = max(0.0, _immunityTimer - dt);
    }
    if (_cactusHurtCooldown > 0.0) {
      _cactusHurtCooldown = max(0.0, _cactusHurtCooldown - dt);
    }
    if (_hurtFlashTimer > 0.0) {
      _hurtFlashTimer = max(0.0, _hurtFlashTimer - dt);
    }

    _resolveInputVector();

    if (_inputVector.length2 > 0.0036) {
      _isMoving = true;
      final speed = effectiveMoveSpeed;
      position.x += _inputVector.x * speed * dt;
      position.y += _inputVector.y * speed * dt;

      _facingDirection
        ..setFrom(_inputVector)
        ..normalize();
      _facingDirection8 = FacingDirection8.fromVector(_facingDirection);
      if (_inputVector.x.abs() > 0.05) {
        _facingLeft = _inputVector.x < 0.0;
      }

      _stationarySeconds = 0.0;
      _walkDustTimer -= dt;
      if (_walkDustTimer <= 0.0) {
        _walkDustTimer = 0.20;
        game.juiceManager.emitWalkDust(position);
      }
      if (_has8DirectionalSheet) {
        _walkTickers8[_facingDirection8.rowIndex].update(dt);
      } else {
        _legacyWalkTicker?.update(dt);
      }
    } else {
      _isMoving = false;
      _walkDustTimer = 0.04;
      _stationarySeconds += dt;
      if (_has8DirectionalSheet) {
        _idleTickers8[_facingDirection8.rowIndex].update(dt);
      } else {
        _legacyIdleTicker?.update(dt);
      }
    }

    // Delegate active passive behavior update.
    _passiveBehavior.onUpdate(this, dt);
    if (_isDead) {
      return;
    }

    // Desert Saguaro Cactus environmental hazard (-10 HP when walking over a cactus).
    if (!ignoresGroundHazards &&
        _cactusHurtCooldown <= 0.0 &&
        game.desertMap.isMounted) {
      final cactusPos = game.desertMap.findCollidingCactus(
        position,
        actorRadius: _hitbox.radius,
      );
      if (cactusPos != null) {
        takeCactusDamage(cactusPos);
        if (_isDead) {
          return;
        }
      }
    }

    // Smooth passive health regeneration.
    _updateHealthRegeneration(dt);
  }

  void _resolveInputVector() {
    _inputVector.setZero();

    final overrideVec = _syntheticInputOverride;
    if (overrideVec != null) {
      _inputVector.setFrom(overrideVec);
    } else {
      if (_leftPressed) _inputVector.x -= 1.0;
      if (_rightPressed) _inputVector.x += 1.0;
      if (_upPressed) _inputVector.y -= 1.0;
      if (_downPressed) _inputVector.y += 1.0;
    }

    if (_inputVector.length2 > 1.0) {
      _inputVector.normalize();
    }

    if (game.metaProgression.virtualJoystickEnabled) {
      final joy = virtualJoystick;
      if (joy != null && !joy.delta.isZero()) {
        _inputVector.add(joy.relativeDelta);
      }
    }

    final externalDelta = game.sessionState.virtualJoystickDelta.value;
    if (externalDelta != Offset.zero) {
      _inputVector.x += externalDelta.dx;
      _inputVector.y += externalDelta.dy;
    }

    if (_inputVector.length2 > 1.0) {
      _inputVector.normalize();
    }
  }

  void _updateHealthRegeneration(double dt) {
    if (_currentHp >= _maxHp || _hurtFlashTimer > 0.0) {
      _regenHealFeedbackAccumulator = 0.0;
      return;
    }
    final regenRate =
        baseHpRegenPerSecond + (game.weaponManager.flatArmorBonus * 0.22);
    final healed = min(_maxHp - _currentHp, regenRate * dt);
    if (healed <= 0.0) {
      return;
    }
    _currentHp += healed;
    _regenHealFeedbackAccumulator += healed;
    game.sessionState.updateHp(current: _currentHp, maximum: _maxHp);

    if (_regenHealFeedbackAccumulator >= 5.0) {
      final shown = _regenHealFeedbackAccumulator;
      _regenHealFeedbackAccumulator = 0.0;
      game.spawnFloatingDamage(
        amount: shown,
        worldPosition: position,
        kind: FloatingTextKind.heal,
      );
    }
  }

  /// Summons an allied `VenomSnakeComponent` (`venom_snake.png`) near the sheriff's boots.
  VenomSnakeComponent summonVenomSnake() {
    final mult = effectiveDamageMultiplier;
    final snake = VenomSnakeComponent(
      spawnPosition: Vector2(
        position.x + (_facingLeft ? -20.0 : 20.0),
        position.y + 16.0,
      ),
      biteDamage: 18.0 * mult,
      venomDps: 14.0 * mult,
    )..game = game;
    game.world.add(snake);
    game.juiceManager.emitVenomBubbles(snake.position, count: 4);
    return snake;
  }

  /// Heals the cowboy immediately (e.g. pickup or level-up perk).
  void heal(double amount) {
    if (_isDead || amount <= 0.0) {
      return;
    }
    final actual = min(_maxHp - _currentHp, amount);
    if (actual <= 0.0) {
      return;
    }
    _currentHp += actual;
    game.sessionState.updateHp(current: _currentHp, maximum: _maxHp);
    game.spawnFloatingDamage(
      amount: actual,
      worldPosition: position,
      kind: FloatingTextKind.heal,
    );
  }

  /// Applies incoming contact or hazard damage respecting passive dodge/blocks, armor, and i-frames.
  void takeDamage(
    double rawDamage, {
    bool inflictsVenom = false,
    Vector2? sourcePosition,
    bool allowDodge = true,
  }) {
    if (_isDead ||
        _immunityTimer > 0.0 ||
        _invulnerabilityTimer > 0.0 ||
        rawDamage <= 0.0 ||
        game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    if (_passiveBehavior.onBeforeTakeDamage(
      this,
      rawDamage,
      allowDodge: allowDodge,
      sourcePosition: sourcePosition,
    )) {
      return;
    }

    final bonusVenom = inflictsVenom ? 2.5 : 0.0;
    final afterFlat = max(1.0, (rawDamage + bonusVenom) - effectiveArmor);
    final mitigated = max(
      1.0,
      afterFlat * (1.0 - _bonusArmorReductionFraction.clamp(0.0, 0.70)),
    );
    _currentHp = max(0.0, _currentHp - mitigated);
    _invulnerabilityTimer = contactInvulnerabilityDuration;
    _hurtFlashTimer = 0.12;

    game.sessionState.updateHp(current: _currentHp, maximum: _maxHp);
    WesternAudioService.instance.playPlayerHurt();
    game.spawnFloatingDamage(
      amount: mitigated,
      worldPosition: position,
      kind: FloatingTextKind.playerHurt,
    );
    game.juiceManager.triggerScreenShake(intensity: 6.0, duration: 0.18);

    if (sourcePosition != null) {
      final pushX = position.x - sourcePosition.x;
      final pushY = position.y - sourcePosition.y;
      final len = sqrt(pushX * pushX + pushY * pushY);
      if (len > 0.01) {
        position.x += (pushX / len) * 12.0;
        position.y += (pushY / len) * 12.0;
      }
    }

    _passiveBehavior.onAfterTakeDamage(
      this,
      mitigated,
      sourcePosition: sourcePosition,
    );

    if (_currentHp <= 0.0) {
      if (_passiveBehavior.onInterceptLethalDamage(this)) {
        return;
      }
      _beginDeathSequence();
    }
  }

  /// Applies exact `-10` HP spine damage when the player walks over a desert cactus.
  void takeCactusDamage(Vector2 cactusPosition) {
    if (ignoresGroundHazards ||
        _isDead ||
        _immunityTimer > 0.0 ||
        _cactusHurtCooldown > 0.0 ||
        game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    const dmg = InfiniteDesertMap.cactusDamageAmount; // Exact 10.0 HP
    _currentHp = max(0.0, _currentHp - dmg);
    _cactusHurtCooldown = cactusDamageCooldownDuration;
    _hurtFlashTimer = 0.12;

    game.sessionState.updateHp(current: _currentHp, maximum: _maxHp);
    WesternAudioService.instance.playPlayerHurt();
    game.spawnFloatingDamage(
      amount: dmg,
      worldPosition: position,
      kind: FloatingTextKind.playerHurt,
    );
    game.juiceManager.triggerScreenShake(intensity: 4.5, duration: 0.14);

    final pushX = position.x - cactusPosition.x;
    final pushY = position.y - cactusPosition.y;
    final len = sqrt(pushX * pushX + pushY * pushY);
    if (len > 0.01) {
      position.x += (pushX / len) * 14.0;
      position.y += (pushY / len) * 14.0;
    } else {
      position.y += 14.0;
    }

    _passiveBehavior.onAfterTakeDamage(
      this,
      dmg,
      sourcePosition: cactusPosition,
    );

    if (_currentHp <= 0.0) {
      if (_passiveBehavior.onInterceptLethalDamage(this)) {
        return;
      }
      _beginDeathSequence();
    }
  }

  void _beginDeathSequence() {
    _isDead = true;
    _deathAnimElapsed = 0.0;
    _deathSequenceCompleted = false;
    _deathGroundImpactEmitted = false;
    _hurtFlashTimer = 0.18;
    _hitbox.collisionType = CollisionType.inactive;
    clearInputState();
    WesternAudioService.instance.playPlayerDeathCollapse();
    game.juiceManager.triggerScreenShake(intensity: 10.5, duration: 0.36);
    game.juiceManager.emitExplosion(position, radius: 64.0, isHeavy: false);
    game.spawnFloatingLabel(
      label: '¡CAÍDO!',
      worldPosition: position,
      kind: FloatingTextKind.playerHurt,
    );
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    _handleEnemyContact(other);
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollision(intersectionPoints, other);
    _handleEnemyContact(other);
  }

  void _handleEnemyContact(PositionComponent other) {
    if (other is EnemyComponent && other.isAlive) {
      takeDamage(
        other.contactDamage,
        inflictsVenom: other.archetype.inflictsVenom,
        sourcePosition: other.position,
      );
    }
  }

  @override
  void render(Canvas canvas) {
    if (_isDead) {
      _renderDeathAnimation(canvas);
      return;
    }

    final halfW = size.x * 0.5;

    // 1. Modular hero passive aura beneath boots.
    _passiveBehavior.renderUnderlay(canvas, this);

    // 2. Cartoon ground shadow.
    canvas.save();
    canvas.translate(halfW, size.y * 0.86);
    canvas.scale(20.0, 7.0);
    canvas.drawCircle(Offset.zero, 1.0, _shadowPaint);
    canvas.restore();

    // 3. Cowboy character sprite (8-directional rows 0..7, or legacy 1-row fallback).
    final Paint spritePaint;
    if (_hurtFlashTimer > 0.0) {
      spritePaint = _hurtFlashPaint;
    } else if (_immunityTimer > 0.0) {
      spritePaint = isBlinkingFromImmunity ? _immunityBlinkPaint : _normalPaint;
    } else if (_invulnerabilityTimer > 0.0 &&
        ((_invulnerabilityTimer * 24.0).floor().isOdd)) {
      spritePaint = _blinkPaint;
    } else {
      spritePaint = _normalPaint;
    }

    if (_has8DirectionalSheet) {
      final rowIdx = _facingDirection8.rowIndex;
      final ticker = _isMoving ? _walkTickers8[rowIdx] : _idleTickers8[rowIdx];
      ticker.getSprite().render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: spritePaint,
      );
    } else {
      final ticker = _isMoving
          ? (_legacyWalkTicker ?? _legacyIdleTicker)
          : (_legacyIdleTicker ?? _legacyWalkTicker);
      if (ticker != null) {
        canvas.save();
        if (_facingLeft) {
          canvas.translate(size.x, 0.0);
          canvas.scale(-1.0, 1.0);
        }
        ticker.getSprite().render(
          canvas,
          position: _zeroPos,
          size: size,
          overridePaint: spritePaint,
        );
        canvas.restore();
      } else {
        final center = Offset(halfW, size.y * 0.52);
        canvas.drawCircle(center, 18.0, _fallbackHeroPaint);
        canvas.drawCircle(center, 18.0, _fallbackOutlinePaint);
        canvas.drawLine(
          center,
          Offset(
            center.dx + _facingDirection.x * 16.0,
            center.dy + _facingDirection.y * 16.0,
          ),
          _fallbackDirPaint,
        );
      }
    }

    // 4. Crisp local cartoon HP bar under cowboy's boots.
    _renderLocalHpBar(canvas);

    // 5. Modular hero passive overhead/world overlay (e.g. cyborg duel reticle).
    _passiveBehavior.renderOverlay(canvas, this);
  }

  void _renderLocalHpBar(Canvas canvas) {
    const barW = 48.0;
    const barH = 7.5;
    final left = (size.x - barW) * 0.5;
    final top = size.y + 4.0;
    final ratio = _maxHp <= 0 ? 0.0 : (_currentHp / _maxHp).clamp(0.0, 1.0);

    final outerRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, barW, barH),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(outerRRect, _hpFramePaint);

    canvas.drawRect(
      Rect.fromLTWH(left + 1.5, top + 1.5, barW - 3.0, barH - 3.0),
      _hpMissingPaint,
    );

    final Paint fillPaint;
    if (ratio > 0.55) {
      fillPaint = _hpGreenPaint;
    } else if (ratio > 0.28) {
      fillPaint = _hpGoldPaint;
    } else {
      fillPaint = _hpCrimsonPaint;
    }

    final fillWidth = (barW - 3.0) * ratio;
    if (fillWidth > 0.5) {
      canvas.drawRect(
        Rect.fromLTWH(left + 1.5, top + 1.5, fillWidth, barH - 3.0),
        fillPaint,
      );
    }
  }

  /// Renders the cartoon cowboy collapse sequence (`~1.05s`) before `GameOverOverlay`
  /// opens: upward knockback hop -> `90°` fall onto the sand with bounce ->
  /// spinning cowboy hat flying off -> dizzy sheriff stars orbiting overhead.
  void _renderDeathAnimation(Canvas canvas) {
    final t = deathAnimationProgress;
    final halfW = size.x * 0.5;
    final halfH = size.y * 0.5;
    final fallSign = _facingLeft ? -1.0 : 1.0;

    // 1. Widening ground shadow as the cowboy collapses flat onto the sand.
    final shadowWidthScale = 20.0 + (8.0 * min(1.0, t / 0.45));
    canvas.save();
    canvas.translate(halfW + fallSign * 6.0 * min(1.0, t / 0.45), size.y * 0.88);
    canvas.scale(shadowWidthScale, 7.0);
    canvas.drawCircle(Offset.zero, 1.0, _shadowPaint);
    canvas.restore();

    // 2. Compute knockback hop, sand bounce, and 90-degree tilt.
    double hopDy = 0.0;
    double tiltAngle;
    if (t < 0.42) {
      final u = (t / 0.42).clamp(0.0, 1.0);
      hopDy = -sin(u * pi) * 16.0 + (u * 10.0);
      tiltAngle = fallSign * (pi * 0.5) * Curves.easeInQuadCubic(u);
    } else if (t < 0.64) {
      final b = ((t - 0.42) / 0.22).clamp(0.0, 1.0);
      hopDy = 10.0 - sin(b * pi) * 5.5;
      tiltAngle = fallSign * (pi * 0.5);
    } else {
      hopDy = 10.0;
      tiltAngle = fallSign * (pi * 0.5);
    }

    final Paint spritePaint = _hurtFlashTimer > 0.0
        ? _hurtFlashPaint
        : _deathFadePaint;

    canvas.save();
    canvas.translate(halfW + fallSign * 5.0 * min(1.0, t / 0.42), halfH + hopDy);
    canvas.rotate(tiltAngle);
    canvas.translate(-halfW, -halfH);

    if (_has8DirectionalSheet) {
      final rowIdx = _facingDirection8.rowIndex;
      _idleTickers8[rowIdx].getSprite().render(
        canvas,
        position: _zeroPos,
        size: size,
        overridePaint: spritePaint,
      );
    } else {
      final ticker = _legacyIdleTicker ?? _legacyWalkTicker;
      if (ticker != null) {
        ticker.getSprite().render(
          canvas,
          position: _zeroPos,
          size: size,
          overridePaint: spritePaint,
        );
      } else {
        final center = Offset(halfW, size.y * 0.52);
        canvas.drawCircle(center, 18.0, _fallbackHeroPaint);
        canvas.drawCircle(center, 18.0, _fallbackOutlinePaint);
      }
    }
    canvas.restore();

    // 3. Cartoon Cowboy Hat flying off in a spinning arc (for hatted cowboys)!
    if (_character.id != CharacterModel.idChupacabras &&
        _character.id != CharacterModel.idTifonRojo &&
        _character.id != CharacterModel.idEspikeEspacial) {
      final hatT = (t / 0.68).clamp(0.0, 1.0);
      final hatX = halfW - fallSign * (24.0 * hatT);
      final hatY = (size.y * 0.22) - sin(hatT * pi) * 26.0 + (hatT * 52.0);
      final hatSpin = -fallSign * hatT * pi * 2.4;
      canvas.save();
      canvas.translate(hatX, hatY);
      canvas.rotate(hatSpin);
      final brimRect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-11.0, 1.0, 22.0, 5.0),
        const Radius.circular(3.0),
      );
      final crownRect = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-6.5, -6.0, 13.0, 8.0),
        const Radius.circular(3.0),
      );
      canvas.drawRRect(brimRect, _hatCrownPaint);
      canvas.drawRRect(brimRect, _fallbackOutlinePaint);
      canvas.drawRRect(crownRect, _hatCrownPaint);
      canvas.drawRect(
        const Rect.fromLTWH(-6.0, -0.5, 12.0, 2.2),
        _hatBandPaint,
      );
      canvas.drawRRect(crownRect, _fallbackOutlinePaint);
      canvas.restore();
    }

    // 4. Orbiting dizzy sheriff stars + rising halo above the fallen cowboy!
    if (t >= 0.34) {
      final dizzyT = ((t - 0.34) / 0.66).clamp(0.0, 1.0);
      final haloCenter = Offset(
        halfW + fallSign * 8.0,
        size.y * 0.38 - dizzyT * 10.0,
      );
      canvas.save();
      canvas.translate(haloCenter.dx, haloCenter.dy);
      canvas.scale(1.0, 0.42);
      canvas.drawCircle(Offset.zero, 15.0, _soulHaloPaint);
      canvas.restore();

      for (var i = 0; i < 3; i++) {
        final orbitAngle = (dizzyT * pi * 4.5) + (i * (pi * 2.0 / 3.0));
        final sx = haloCenter.dx + cos(orbitAngle) * 15.0;
        final sy = haloCenter.dy + sin(orbitAngle) * 6.0;
        canvas.drawCircle(Offset(sx, sy), 3.6, _dizzyStarPaint);
        canvas.drawCircle(Offset(sx, sy), 3.6, _fallbackOutlinePaint);
      }
    }
  }
}

abstract final class Curves {
  static double easeInQuadCubic(double t) => t * t * (1.2 - 0.2 * t);
}
