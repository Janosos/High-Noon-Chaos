import 'dart:math';
import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/sprite.dart';
import 'package:flutter/painting.dart' show EdgeInsets;
import 'package:flutter/services.dart';

import '../../assets/asset_paths.dart';
import '../../models/character_model.dart';
import '../../models/game_session_state.dart';
import '../../ui/theme/western_cartoon_theme.dart';
import '../high_noon_game.dart';
import 'enemy_component.dart';
import 'floating_text_component.dart';
import 'hazard_component.dart';

class _WesternJoystickBase extends PositionComponent {
  _WesternJoystickBase() : super(size: Vector2.all(120.0));

  static final Paint _fillPaint = Paint()..color = const Color(0x884E2A14);
  static final Paint _innerRingPaint = Paint()
    ..color = const Color(0x55FFC933)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2;
  static final Paint _outlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.5;

  @override
  void render(Canvas canvas) {
    final c = Offset(size.x * 0.5, size.y * 0.5);
    final r = size.x * 0.48;
    canvas.drawCircle(c, r, _fillPaint);
    canvas.drawCircle(c, r * 0.72, _innerRingPaint);
    canvas.drawCircle(c, r, _outlinePaint);
  }
}

class _WesternJoystickKnob extends PositionComponent {
  _WesternJoystickKnob() : super(size: Vector2.all(48.0));

  static final Paint _fillPaint = Paint()
    ..color = const Color(0xDDFFC933);
  static final Paint _hiPaint = Paint()
    ..color = const Color(0xAAFFF3D6);
  static final Paint _outlinePaint = Paint()
    ..color = WesternCartoonTheme.inkBlack
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.2;

  @override
  void render(Canvas canvas) {
    final c = Offset(size.x * 0.5, size.y * 0.5);
    final r = size.x * 0.46;
    canvas.drawCircle(c, r, _fillPaint);
    canvas.drawCircle(Offset(c.dx - 5.0, c.dy - 5.0), r * 0.34, _hiPaint);
    canvas.drawCircle(c, r, _outlinePaint);
  }
}

/// Cartoon Wild West touch joystick mounted in `camera.viewport`.
/// Automatically hides when the run is not in `GameRunPhase.playing` or when
/// `metaProgression.virtualJoystickEnabled` is disabled.
class WesternVirtualJoystick extends JoystickComponent {
  WesternVirtualJoystick({required this.hostGame})
    : super(
        knob: _WesternJoystickKnob(),
        background: _WesternJoystickBase(),
        margin: const EdgeInsets.only(left: 34, bottom: 34),
        priority: 90,
      );

  final HighNoonGame hostGame;

  bool get _isInteractive =>
      hostGame.sessionState.phase.value == GameRunPhase.playing &&
      hostGame.metaProgression.virtualJoystickEnabled;

  @override
  void update(double dt) {
    if (!isMounted) {
      return;
    }
    if (!_isInteractive && !delta.isZero()) {
      onDragStop();
    }
    super.update(dt);
  }

  @override
  void renderTree(Canvas canvas) {
    if (!_isInteractive) {
      return;
    }
    super.renderTree(canvas);
  }
}

/// Active cowboy hero controlled by hybrid WASD/Arrow keys + Virtual Joystick.
///
/// Implements:
/// - Normalized 8-way / analog 360° movement + walking dust particles.
/// - `64x64` x8 cartoon spritesheet animations (`0..3` idle, `4..7` walk, flip).
/// - Contact hitbox, i-frame window, passive HP regeneration, and local HP bar.
/// - Signature passives for `arturo_morgan`, `comisario_leno`, and `tipo_sin_apodo`.
class PlayerComponent extends PositionComponent
    with HasGameReference<HighNoonGame>, KeyboardHandler, CollisionCallbacks {
  PlayerComponent({required this._character})
    : super(
        size: Vector2.all(AssetPaths.standardFrameSize),
        anchor: Anchor.center,
        priority: 20,
      );

  static const double contactInvulnerabilityDuration = 0.46;
  static const double baseHpRegenPerSecond = 0.65;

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
  static final Paint _shadowPaint = Paint()..color = const Color(0x401E120A);

  // Stationary focus ("Mirada de Acero") aura paints
  static final Paint _focusFillPaint = Paint()
    ..color = const Color(0x36FFC933)
    ..style = PaintingStyle.fill;
  static final Paint _focusRingPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.8;
  static final Paint _focusTickPaint = Paint()
    ..color = WesternCartoonTheme.skyTurquoise
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4;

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
  final Vector2 _facingDirection = Vector2(1.0, 0.0);
  final Vector2 _zeroPos = Vector2.zero();

  bool _facingLeft = false;
  bool _isMoving = false;
  bool _isDead = false;

  double _maxHp = 120.0;
  double _currentHp = 120.0;
  double _invulnerabilityTimer = 0.0;
  double _hurtFlashTimer = 0.0;
  double _walkDustTimer = 0.0;
  double _regenHealFeedbackAccumulator = 0.0;

  // Character passive states
  double _stationarySeconds = 0.0;
  double _focusAuraAngle = 0.0;
  double _snakeSummonTimer = 10.0;

  SpriteAnimationTicker? _idleTicker;
  SpriteAnimationTicker? _walkTicker;

  CharacterModel get character => _character;
  Vector2 get facingDirection => _facingDirection;
  bool get facingLeft => _facingLeft;
  bool get isMoving => _isMoving;
  bool get isDead => _isDead;
  double get maxHp => _maxHp;
  double get currentHp => _currentHp;
  double get stationarySeconds => _stationarySeconds;
  bool get isInvulnerable => _invulnerabilityTimer > 0.0;

  /// True when `El Tipo Sin Apodo` has stood still >= 1.0s (*"Mirada de Acero"*).
  bool get isStationaryFocusActive =>
      _character.passive.hasStationaryFocus &&
      _stationarySeconds >= _character.passive.stationaryThresholdSeconds;

  /// Effective enemy spawn density multiplier (`1.10` for Arturo Morgán).
  double get enemyDensityMultiplier =>
      1.0 + _character.passive.enemyDensityBonus;

  /// Effective movement speed combining hero base, Cantina, and `botas_espuelas`.
  double get effectiveMoveSpeed {
    final cantina = game.metaProgression.statBonuses.moveSpeedMultiplierBonus;
    final passiveBoots = game.weaponManager.moveSpeedBonus;
    return _character.stats.moveSpeed * (1.0 + cantina + passiveBoots);
  }

  /// Effective global damage multiplier combining hero, Cantina, and `whisky_anejo`.
  double get effectiveDamageMultiplier {
    final cantina = game.metaProgression.statBonuses.damageMultiplierBonus;
    final passiveWhisky = game.weaponManager.damageBonus;
    return _character.stats.damageMultiplier * (1.0 + cantina + passiveWhisky);
  }

  /// Effective fire-rate multiplier (`x2.0` when *Mirada de Acero* is active).
  double get effectiveFireRateMultiplier {
    final focusMult = isStationaryFocusActive
        ? _character.passive.stationaryFireRateMultiplier
        : 1.0;
    return _character.stats.attackSpeedMultiplier * focusMult;
  }

  /// Effective critical hit probability (`0.0..0.85`).
  double get effectiveCritChance =>
      (_character.stats.critChance + game.weaponManager.critChanceBonus).clamp(
        0.0,
        0.85,
      );

  /// Effective flat armor reducing contact damage.
  double get effectiveArmor =>
      _character.stats.armor + game.weaponManager.flatArmorBonus;

  /// Effective pickup magnet radius (ready for Phase 4 XP stars & gold coins).
  double get effectivePickupRadius {
    final cantina = game.metaProgression.statBonuses.magnetMultiplierBonus;
    final passiveMagnet = game.weaponManager.magnetRadiusBonus;
    return _character.stats.pickupRadius * (1.0 + cantina + passiveMagnet);
  }

  /// Effective gold multiplier (`+15%` for Arturo Morgán + Cantina + `bolsa_pepitas`).
  double get effectiveGoldMultiplier {
    final cantina = game.metaProgression.statBonuses.goldMultiplierBonus;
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
    position.setZero();
    _upPressed = false;
    _downPressed = false;
    _leftPressed = false;
    _rightPressed = false;
    _syntheticInputOverride = null;
    _inputVector.setZero();
    _facingDirection.setValues(1.0, 0.0);
    _facingLeft = false;
    _isMoving = false;
    _isDead = false;
    _invulnerabilityTimer = 0.0;
    _hurtFlashTimer = 0.0;
    _walkDustTimer = 0.0;
    _regenHealFeedbackAccumulator = 0.0;
    _stationarySeconds = 0.0;
    _focusAuraAngle = 0.0;
    _snakeSummonTimer = newCharacter.passive.summonsVenomSnake
        ? newCharacter.passive.snakeSummonIntervalSeconds
        : 0.0;

    final cantinaHp = game.metaProgression.statBonuses.flatMaxHpBonus;
    _maxHp =
        newCharacter.stats.maxHp +
        cantinaHp +
        game.weaponManager.flatMaxHpBonus;
    _currentHp = _maxHp;
    _hitbox.collisionType = CollisionType.active;

    game.sessionState.setStationaryFocus(false);
    game.sessionState.updateHp(current: _currentHp, maximum: _maxHp);
    _bindCharacterAnimations();
  }

  /// Recalculates `maxHp` when `placa_hierro` is upgraded mid-run, healing by
  /// the newly added HP delta.
  void refreshMaxHpFromPassives() {
    final cantinaHp = game.metaProgression.statBonuses.flatMaxHpBonus;
    final updatedMax =
        _character.stats.maxHp + cantinaHp + game.weaponManager.flatMaxHpBonus;
    final delta = updatedMax - _maxHp;
    _maxHp = updatedMax;
    if (delta > 0.0 && !_isDead) {
      _currentHp = (_currentHp + delta).clamp(0.0, _maxHp);
    } else {
      _currentHp = _currentHp.clamp(0.0, _maxHp);
    }
    game.sessionState.updateHp(current: _currentHp, maximum: _maxHp);
  }

  /// Optional test helper to inject deterministic directional movement without
  /// platform keyboard events.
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
    final key = AssetPaths.flamePath(
      AssetPaths.sheetForCharacter(_character.id),
    );
    if (!game.images.containsKey(key)) {
      _idleTicker = null;
      _walkTicker = null;
      return;
    }

    final sheet = game.images.fromCache(key);
    final frameVec = Vector2.all(AssetPaths.standardFrameSize);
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
    _idleTicker = idle.createTicker();
    _walkTicker = walk.createTicker();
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
    if (_isDead || game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    if (_invulnerabilityTimer > 0.0) {
      _invulnerabilityTimer = max(0.0, _invulnerabilityTimer - dt);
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
      if (_inputVector.x.abs() > 0.05) {
        _facingLeft = _inputVector.x < 0.0;
      }

      _stationarySeconds = 0.0;
      _walkDustTimer -= dt;
      if (_walkDustTimer <= 0.0) {
        _walkDustTimer = 0.20;
        game.juiceManager.emitWalkDust(position);
      }
      _walkTicker?.update(dt);
    } else {
      _isMoving = false;
      _walkDustTimer = 0.04;
      _stationarySeconds += dt;
      _idleTicker?.update(dt);
    }

    // Update "Mirada de Acero" (El Tipo Sin Apodo) focus state & aura.
    if (_character.passive.hasStationaryFocus) {
      final active = isStationaryFocusActive;
      game.sessionState.setStationaryFocus(active);
      if (active) {
        _focusAuraAngle += dt * 2.6;
      }
    }

    // Update "Serpiente en la Bota" (El Comisario Leño) 10s ally summon.
    if (_character.passive.summonsVenomSnake) {
      _snakeSummonTimer -= dt;
      if (_snakeSummonTimer <= 0.0) {
        _snakeSummonTimer += _character.passive.snakeSummonIntervalSeconds;
        summonVenomSnake();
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
    if (_currentHp >= _maxHp) {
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
      spawnPosition: Vector2(position.x + (_facingLeft ? -20.0 : 20.0), position.y + 16.0),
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

  /// Applies incoming contact or hazard damage respecting armor and i-frames.
  void takeDamage(
    double rawDamage, {
    bool inflictsVenom = false,
    Vector2? sourcePosition,
  }) {
    if (_isDead ||
        _invulnerabilityTimer > 0.0 ||
        rawDamage <= 0.0 ||
        game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }

    final bonusVenom = inflictsVenom ? 2.5 : 0.0;
    final mitigated = max(1.0, (rawDamage + bonusVenom) - effectiveArmor);
    _currentHp = max(0.0, _currentHp - mitigated);
    _invulnerabilityTimer = contactInvulnerabilityDuration;
    _hurtFlashTimer = 0.12;

    game.sessionState.updateHp(current: _currentHp, maximum: _maxHp);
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

    if (_currentHp <= 0.0) {
      _isDead = true;
      _hitbox.collisionType = CollisionType.inactive;
      game.handlePlayerDeath();
    }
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
    final halfW = size.x * 0.5;

    // 1. "Mirada de Acero" cartoon duelist focus aura beneath boots.
    if (isStationaryFocusActive) {
      final auraCenter = Offset(halfW, size.y * 0.84);
      final pulse = 30.0 + sin(_focusAuraAngle * 3.0) * 3.5;
      canvas.drawCircle(auraCenter, pulse, _focusFillPaint);
      canvas.drawCircle(auraCenter, pulse, _focusRingPaint);

      canvas.save();
      canvas.translate(auraCenter.dx, auraCenter.dy);
      canvas.rotate(_focusAuraAngle);
      for (var i = 0; i < 4; i++) {
        final a = i * (pi * 0.5);
        canvas.drawLine(
          Offset(cos(a) * (pulse - 6.0), sin(a) * (pulse - 6.0)),
          Offset(cos(a) * (pulse + 5.0), sin(a) * (pulse + 5.0)),
          _focusTickPaint,
        );
      }
      canvas.restore();
    }

    // 2. Cartoon ground shadow.
    canvas.save();
    canvas.translate(halfW, size.y * 0.86);
    canvas.scale(20.0, 7.0);
    canvas.drawCircle(Offset.zero, 1.0, _shadowPaint);
    canvas.restore();

    // 3. Cowboy character sprite (idle 0..3 / walk 4..7 + horizontal flip).
    final Paint spritePaint;
    if (_hurtFlashTimer > 0.0) {
      spritePaint = _hurtFlashPaint;
    } else if (_invulnerabilityTimer > 0.0 &&
        ((_invulnerabilityTimer * 24.0).floor().isOdd)) {
      spritePaint = _blinkPaint;
    } else {
      spritePaint = _normalPaint;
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
        position: _zeroPos,
        size: size,
        overridePaint: spritePaint,
      );
      canvas.restore();
    } else {
      final center = Offset(halfW, size.y * 0.52);
      canvas.drawCircle(center, 18.0, _fallbackHeroPaint);
      canvas.drawCircle(center, 18.0, _fallbackOutlinePaint);
    }

    // 4. Crisp local cartoon HP bar under cowboy's boots.
    _renderLocalHpBar(canvas);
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
}
