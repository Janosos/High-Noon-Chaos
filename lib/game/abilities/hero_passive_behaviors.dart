import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../assets/asset_paths.dart';
import '../../models/character_model.dart';
import '../../models/weapon_model.dart';
import '../../ui/theme/western_cartoon_theme.dart';
import '../components/enemy_component.dart';
import '../components/floating_text_component.dart';
import '../components/hazard_component.dart';
import '../components/player_component.dart';
import 'expansion_constructs.dart';

/// Modular Strategy contract for all 29 cowboy signature passives.
///
/// Keeps `PlayerComponent`, `WeaponManager`, and `HighNoonGame` clean and free
/// of character-specific `if/else` chains while running with zero per-frame
/// heap allocations.
abstract class HeroPassiveBehavior {
  HeroPassiveBehavior();

  /// Invoked when `PlayerComponent.resetForRun` initializes a new run.
  void onRunStart(PlayerComponent player) {}

  /// Invoked every frame during `PlayerComponent.update(dt)` while playing.
  void onUpdate(PlayerComponent player, double dt) {}

  /// Multiplicative modifier applied to `effectiveDamageMultiplier` (`1.0` = neutral).
  double modifyDamageMultiplier(PlayerComponent player) => 1.0;

  /// Multiplicative modifier applied to `effectiveFireRateMultiplier` (`1.0` = neutral).
  double modifyFireRateMultiplier(PlayerComponent player) => 1.0;

  /// Multiplicative modifier applied to `effectiveMoveSpeed` (`1.0` = neutral).
  double modifyMoveSpeedMultiplier(PlayerComponent player) => 1.0;

  /// Additive bonus applied to `effectiveCritChance` (`0.0` = neutral).
  double modifyCritChance(PlayerComponent player) => 0.0;

  /// Multiplicative modifier applied to `maxHp` (`1.0` = neutral).
  double modifyMaxHpMultiplier(PlayerComponent player) => 1.0;

  /// Additive flat armor bonus (`0.0` = neutral).
  double modifyFlatArmor(PlayerComponent player) => 0.0;

  /// True when the cowboy floats safely over desert cacti and ground hazards.
  bool get ignoresGroundHazards => false;

  /// True when all ballistic projectiles fired by this cowboy curve mid-air to home in.
  bool get enablesHomingBallistics => false;

  /// Optional high-priority target for `WeaponManager` auto-aim (e.g. 1v1 Duel).
  EnemyComponent? resolvePriorityTarget(PlayerComponent player) => null;

  /// Modifies damage dealt against a specific [enemy].
  double modifyDamageAgainstEnemy(
    PlayerComponent player,
    EnemyComponent enemy,
    double rawDamage,
  ) => rawDamage;

  /// Invoked before armor mitigation in `PlayerComponent.takeDamage`.
  /// Return `true` if the incoming hit was dodged or blocked!
  bool onBeforeTakeDamage(
    PlayerComponent player,
    double rawDamage, {
    required bool allowDodge,
    Vector2? sourcePosition,
  }) => false;

  /// Invoked after the player takes actual HP damage (`mitigatedDamage > 0`).
  void onAfterTakeDamage(
    PlayerComponent player,
    double mitigatedDamage, {
    Vector2? sourcePosition,
  }) {}

  /// Invoked when `currentHp` drops to `<= 0.0`.
  /// Return `true` if lethal damage was intercepted (e.g. extra revive).
  bool onInterceptLethalDamage(PlayerComponent player) => false;

  /// Invoked whenever `WeaponManager` fires an active weapon volley.
  void onWeaponFired(
    PlayerComponent player,
    WeaponDefinition weapon,
    int weaponLevel,
    Vector2 aimDirection,
  ) {}

  /// Invoked whenever an enemy or boss is defeated.
  void onEnemyKilled(PlayerComponent player, EnemyKilledEvent event) {}

  /// Renders passive-specific cartoon ground aura beneath the cowboy's boots.
  void renderUnderlay(Canvas canvas, PlayerComponent player) {}

  /// Renders passive-specific overhead/world indicators above the cowboy.
  void renderOverlay(Canvas canvas, PlayerComponent player) {}

  /// Deterministic trigger hook for `tifon_rojo`'s *Brazo Ángel* laser beam.
  bool triggerAngelArmLaser(PlayerComponent player) => false;
}

/// Factory mapping every playable [CharacterModel] ID to its modular
/// [HeroPassiveBehavior] strategy.
abstract final class HeroPassiveRegistry {
  static HeroPassiveBehavior forCharacter(CharacterModel character) {
    switch (character.id) {
      // Classic 7 Cowboys
      case CharacterModel.idArturoMorgan:
        return NeutralStatPassiveBehavior();
      case CharacterModel.idComisarioLeno:
        return ComisarioLenoPassiveBehavior();
      case CharacterModel.idTipoSinApodo:
        return TipoSinApodoPassiveBehavior();
      case CharacterModel.idYangoDesencadenado:
        return YangoPassiveBehavior();
      case CharacterModel.idGringoCamaleon:
        return GringoCamaleonPassiveBehavior();
      case CharacterModel.idMariachiSolitario:
        return MariachiSolitarioPassiveBehavior();
      case CharacterModel.idJineteCalavera:
        return JineteCalaveraPassiveBehavior();

      // Batch 1 — Comunes (6)
      case CharacterModel.idJuanMarston:
        return JuanMarstonPassiveBehavior();
      case CharacterModel.idVaqueritaYodel:
        return VaqueritaYodelPassiveBehavior();
      case CharacterModel.idSamBigotes:
        return SamBigotesPassiveBehavior();
      case CharacterModel.idCormanoRosa:
        return CormanoRosaPassiveBehavior();
      case CharacterModel.idPoltGalan:
        return PoltGalanPassiveBehavior();
      case CharacterModel.idSaraFuria:
        return SaraFuriaPassiveBehavior();

      // Batch 2 — Raros (7)
      case CharacterModel.idLucasSuertudo:
        return LucasSuertudoPassiveBehavior();
      case CharacterModel.idJessieMediodia:
        return JessieMediodiaPassiveBehavior();
      case CharacterModel.idChupacabras:
        return ChupacabrasPassiveBehavior();
      case CharacterModel.idDonPlanes:
        return DonPlanesPassiveBehavior();
      case CharacterModel.idBusterCantante:
        return BusterCantantePassiveBehavior();
      case CharacterModel.idVaqueroAntifaz:
        return VaqueroAntifazPassiveBehavior();
      case CharacterModel.idGalloTuerto:
        return GalloTuertoPassiveBehavior();

      // Batch 3 — Épicos (5)
      case CharacterModel.idElZorrillo:
        return ElZorrilloPassiveBehavior();
      case CharacterModel.idMartinFuturo:
        return MartinFuturoPassiveBehavior();
      case CharacterModel.idFierroNegro:
        return FierroNegroPassiveBehavior();
      case CharacterModel.idDocFeriado:
        return DocFeriadoPassiveBehavior();
      case CharacterModel.idCaballoEntero:
        return CaballoEnteroPassiveBehavior();

      // Batch 4 — Legendarios (4)
      case CharacterModel.idTifonRojo:
        return TifonRojoPassiveBehavior();
      case CharacterModel.idBotasAcero:
        return BotasAceroPassiveBehavior();
      case CharacterModel.idEspikeEspacial:
        return EspikeEspacialPassiveBehavior();
      case CharacterModel.idDonCentauro:
        return DonCentauroPassiveBehavior();

      default:
        return NeutralStatPassiveBehavior();
    }
  }
}

// =============================================================================
// CLASSIC 7 HERO PASSIVE STRATEGIES
// =============================================================================

/// Used for heroes whose passives are purely stat-metadata driven (such as
/// `arturo_morgan`'s `+15%` gold & `+10%` enemy density on `CharacterPassive`).
class NeutralStatPassiveBehavior extends HeroPassiveBehavior {}

/// `comisario_leno` — **Serpiente en la Bota**: summons an allied `VenomSnakeComponent`
/// every `snakeSummonIntervalSeconds` (`16s`).
class ComisarioLenoPassiveBehavior extends HeroPassiveBehavior {
  double _snakeTimer = 16.0;

  @override
  void onRunStart(PlayerComponent player) {
    final interval = player.character.passive.snakeSummonIntervalSeconds;
    _snakeTimer = interval > 0.0 ? interval : 16.0;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    final interval = player.character.passive.snakeSummonIntervalSeconds;
    if (interval <= 0.0) {
      return;
    }
    _snakeTimer -= dt;
    if (_snakeTimer <= 0.0) {
      _snakeTimer += interval;
      player.summonVenomSnake();
    }
  }
}

/// `tipo_sin_apodo` — **Mirada de Acero**: standing still for `>= 1.0s` grants
/// `x2.0` fire rate and renders a golden sheriff focus ring.
class TipoSinApodoPassiveBehavior extends HeroPassiveBehavior {
  double _auraAngle = 0.0;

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

  @override
  void onRunStart(PlayerComponent player) {
    _auraAngle = 0.0;
    player.game.sessionState.setStationaryFocus(false);
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    final active = player.isStationaryFocusActive;
    player.game.sessionState.setStationaryFocus(active);
    if (active) {
      _auraAngle += dt * 2.6;
    }
  }

  @override
  double modifyFireRateMultiplier(PlayerComponent player) {
    if (player.isStationaryFocusActive) {
      return player.character.passive.stationaryFireRateMultiplier;
    }
    return 1.0;
  }

  @override
  void renderUnderlay(Canvas canvas, PlayerComponent player) {
    if (!player.isStationaryFocusActive) {
      return;
    }
    final auraCenter = Offset(player.size.x * 0.5, player.size.y * 0.84);
    final pulse = 30.0 + sin(_auraAngle * 3.0) * 3.5;
    canvas.drawCircle(auraCenter, pulse, _focusFillPaint);
    canvas.drawCircle(auraCenter, pulse, _focusRingPaint);

    canvas.save();
    canvas.translate(auraCenter.dx, auraCenter.dy);
    canvas.rotate(_auraAngle);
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
}

/// `yango_desencadenado` — **Furia Desencadenada**: missing HP scales fire rate
/// and critical chance.
class YangoPassiveBehavior extends HeroPassiveBehavior {
  double _auraPhase = 0.0;

  static final Paint _furyFillPaint = Paint()
    ..color = const Color(0x34D93228)
    ..style = PaintingStyle.fill;
  static final Paint _furyRingPaint = Paint()
    ..color = WesternCartoonTheme.sunsetOrange
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5;

  @override
  void onRunStart(PlayerComponent player) {
    _auraPhase = 0.0;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    if (player.missingHpRatio >= 0.20) {
      _auraPhase += dt * 3.4;
    }
  }

  @override
  double modifyFireRateMultiplier(PlayerComponent player) {
    final maxBonus = player.character.passive.missingHpMaxFireRateBonus;
    return 1.0 + (player.missingHpRatio * maxBonus);
  }

  @override
  double modifyCritChance(PlayerComponent player) {
    return player.missingHpRatio *
        player.character.passive.missingHpMaxCritBonus;
  }

  @override
  void renderUnderlay(Canvas canvas, PlayerComponent player) {
    if (player.missingHpRatio < 0.20) {
      return;
    }
    final auraCenter = Offset(player.size.x * 0.5, player.size.y * 0.84);
    final pulse =
        26.0 + player.missingHpRatio * 8.0 + sin(_auraPhase * 4.0) * 3.0;
    canvas.drawCircle(auraCenter, pulse, _furyFillPaint);
    canvas.drawCircle(auraCenter, pulse, _furyRingPaint);
  }
}

/// `gringo_camaleon` — **Suerte / Esquiva Alta**: `28%` dodge chance + `+20%` gold.
class GringoCamaleonPassiveBehavior extends HeroPassiveBehavior {
  @override
  bool onBeforeTakeDamage(
    PlayerComponent player,
    double rawDamage, {
    required bool allowDodge,
    Vector2? sourcePosition,
  }) {
    final chance = player.character.passive.dodgeChance;
    if (allowDodge && chance > 0.0 && player.game.rollProbability(chance)) {
      player.recordDodgeTriggered();
      return true;
    }
    return false;
  }
}

/// `mariachi_solitario` — **Serenata Explosiva**: `+25%` area radius and emits
/// a golden `FiestaShockwaveComponent` every N weapon volleys.
class MariachiSolitarioPassiveBehavior extends HeroPassiveBehavior {
  int _volleyCount = 0;

  @override
  void onRunStart(PlayerComponent player) {
    _volleyCount = 0;
  }

  @override
  void onWeaponFired(
    PlayerComponent player,
    WeaponDefinition weapon,
    int weaponLevel,
    Vector2 aimDirection,
  ) {
    final threshold = player.character.passive.fiestaShockwaveEveryNShots;
    if (threshold <= 0) {
      return;
    }
    _volleyCount += 1;
    if (_volleyCount >= threshold) {
      _volleyCount = 0;
      FiestaShockwaveComponent.spawn(
        game: player.game,
        worldPosition: player.position,
        maxRadius: 138.0 * player.game.weaponManager.areaMultiplier,
        damage: 28.0 * player.effectiveDamageMultiplier,
      );
    }
  }
}

/// `jinete_calavera` — **Espíritu de Venganza**: defeated enemies erupt in
/// cursed hellfire embers burning nearby foes.
class JineteCalaveraPassiveBehavior extends HeroPassiveBehavior {
  double _emberCooldown = 0.0;

  @override
  void onRunStart(PlayerComponent player) {
    _emberCooldown = 0.0;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    if (_emberCooldown > 0.0) {
      _emberCooldown = max(0.0, _emberCooldown - dt);
    }
  }

  @override
  void onEnemyKilled(PlayerComponent player, EnemyKilledEvent event) {
    if (_emberCooldown > 0.0) {
      return;
    }
    final baseEmberDmg = player.character.passive.vengeanceEmberExplosionDamage;
    if (baseEmberDmg <= 0.0) {
      return;
    }
    _emberCooldown = 1.35;
    final game = player.game;
    final emberDmg = baseEmberDmg * player.effectiveDamageMultiplier;
    final emberRadius = 76.0 * game.weaponManager.areaMultiplier;
    final deathPos = event.worldPosition;

    game.juiceManager.emitFireEmbers(
      deathPos,
      radius: emberRadius * 0.7,
      count: 5,
    );
    for (final other in game.enemyPool.activeEntities) {
      if (!other.isAlive) {
        continue;
      }
      final dx = other.position.x - deathPos.x;
      final dy = other.position.y - deathPos.y;
      final r = emberRadius + other.archetype.hitboxRadius;
      if (dx * dx + dy * dy <= r * r) {
        other.takeDamage(
          emberDmg,
          textKind: FloatingTextKind.burn,
          triggerFlash: false,
        );
        if (other.isAlive) {
          other.applyBurn(dps: emberDmg * 0.45, duration: 2.0);
        }
      }
    }
  }
}

// =============================================================================
// BATCH 1 — COMUNES (6)
// =============================================================================

/// 1. `juan_marston` — **Venganza**: missing HP grants up to `+75%` damage and
/// up to `+75%` fire rate.
class JuanMarstonPassiveBehavior extends HeroPassiveBehavior {
  double _pulsePhase = 0.0;

  static final Paint _gritFillPaint = Paint()
    ..color = const Color(0x32B82920)
    ..style = PaintingStyle.fill;
  static final Paint _gritRingPaint = Paint()
    ..color = WesternCartoonTheme.banditCrimson
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;

  @override
  void onRunStart(PlayerComponent player) {
    _pulsePhase = 0.0;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    if (player.missingHpRatio >= 0.12) {
      _pulsePhase += dt * 4.2;
    }
  }

  @override
  double modifyDamageMultiplier(PlayerComponent player) {
    final maxDmgBonus = player.character.passive.missingHpMaxDamageBonus > 0.0
        ? player.character.passive.missingHpMaxDamageBonus
        : 0.75;
    return 1.0 + (player.missingHpRatio * maxDmgBonus);
  }

  @override
  double modifyFireRateMultiplier(PlayerComponent player) {
    final maxRateBonus =
        player.character.passive.missingHpMaxFireRateBonus > 0.0
        ? player.character.passive.missingHpMaxFireRateBonus
        : 0.75;
    return 1.0 + (player.missingHpRatio * maxRateBonus);
  }

  @override
  void renderUnderlay(Canvas canvas, PlayerComponent player) {
    if (player.missingHpRatio < 0.12) {
      return;
    }
    final c = Offset(player.size.x * 0.5, player.size.y * 0.84);
    final r = 25.0 + player.missingHpRatio * 9.0 + sin(_pulsePhase) * 2.5;
    canvas.drawCircle(c, r, _gritFillPaint);
    canvas.drawCircle(c, r, _gritRingPaint);
  }
}

/// 2. `vaquerita_yodel` — **Tiro al Blanco**: `16%` dodge chance; whenever she
/// dodges OR an enemy comes within `72px` (near-miss cooldown), gains `+20%`
/// move speed for `2.5s`.
class VaqueritaYodelPassiveBehavior extends HeroPassiveBehavior {
  static const double nearMissRadius = 72.0;
  static const double nearMissCheckCooldown = 1.25;
  static const double speedBoostDuration = 2.5;

  double _speedBoostRemaining = 0.0;
  double _nearMissCooldown = 0.0;

  static final Paint _breezeRingPaint = Paint()
    ..color = WesternCartoonTheme.skyTurquoise
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;

  bool get isSpeedBoostActive => _speedBoostRemaining > 0.0;

  @override
  void onRunStart(PlayerComponent player) {
    _speedBoostRemaining = 0.0;
    _nearMissCooldown = 0.0;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    if (_speedBoostRemaining > 0.0) {
      _speedBoostRemaining = max(0.0, _speedBoostRemaining - dt);
    }
    if (_nearMissCooldown > 0.0) {
      _nearMissCooldown = max(0.0, _nearMissCooldown - dt);
      return;
    }

    // Check if any living enemy comes within 72px near-miss threshold.
    final px = player.position.x;
    final py = player.position.y;
    for (final enemy in player.game.enemyPool.unsafeActiveSet) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - px;
      final dy = enemy.position.y - py;
      final threshold = nearMissRadius + enemy.archetype.hitboxRadius;
      if (dx * dx + dy * dy <= threshold * threshold) {
        _nearMissCooldown = nearMissCheckCooldown;
        _speedBoostRemaining = speedBoostDuration;
        player.game.juiceManager.emitWalkDust(player.position);
        break;
      }
    }
  }

  @override
  bool onBeforeTakeDamage(
    PlayerComponent player,
    double rawDamage, {
    required bool allowDodge,
    Vector2? sourcePosition,
  }) {
    final dodgeChance = player.character.passive.dodgeChance > 0.0
        ? player.character.passive.dodgeChance
        : 0.16;
    if (allowDodge && player.game.rollProbability(dodgeChance)) {
      _speedBoostRemaining = speedBoostDuration;
      player.recordDodgeTriggered();
      return true;
    }
    return false;
  }

  @override
  double modifyMoveSpeedMultiplier(PlayerComponent player) =>
      _speedBoostRemaining > 0.0 ? 1.20 : 1.0;

  @override
  void renderUnderlay(Canvas canvas, PlayerComponent player) {
    if (_speedBoostRemaining <= 0.0) {
      return;
    }
    final c = Offset(player.size.x * 0.5, player.size.y * 0.84);
    canvas.drawCircle(c, 27.0, _breezeRingPaint);
  }
}

/// 3. `sam_bigotes` — **Mecha Corta**: when taking damage, detonates a fiery AoE
/// explosion around himself burning nearby enemies.
class SamBigotesPassiveBehavior extends HeroPassiveBehavior {
  final Vector2 _knockScratch = Vector2.zero();

  @override
  void onAfterTakeDamage(
    PlayerComponent player,
    double mitigatedDamage, {
    Vector2? sourcePosition,
  }) {
    final game = player.game;
    final blastRadius = 132.0 * game.weaponManager.areaMultiplier;
    final blastDamage = 44.0 * player.effectiveDamageMultiplier;
    final burnDps =
        (20.0 * player.effectiveDamageMultiplier) *
        game.weaponManager.burnDamageMultiplier;

    ExplosionEffectComponent.spawn(
      game: game,
      worldPosition: player.position,
      blastRadius: blastRadius,
    );
    game.juiceManager.emitExplosion(
      player.position,
      radius: blastRadius,
      isHeavy: true,
    );
    game.spawnFloatingLabel(
      label: '¡KABOOM!',
      worldPosition: player.position,
      kind: FloatingTextKind.burn,
    );

    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - player.position.x;
      final dy = enemy.position.y - player.position.y;
      final r = blastRadius + enemy.archetype.hitboxRadius;
      final distSq = dx * dx + dy * dy;
      if (distSq <= r * r) {
        final dist = sqrt(max(1.0, distSq));
        _knockScratch.setValues((dx / dist) * 245.0, (dy / dist) * 245.0);
        enemy.takeDamage(
          blastDamage,
          textKind: FloatingTextKind.burn,
          knockbackImpulse: _knockScratch,
        );
        if (enemy.isAlive) {
          enemy.applyBurn(dps: burnDps, duration: 2.8);
        }
      }
    }
  }
}

/// 4. `cormano_rosa` — **Sombrero de la Suerte**: automatically blocks the first
/// incoming hit every `15.0s` with floating `'¡SOMBRERO!'` text.
class CormanoRosaPassiveBehavior extends HeroPassiveBehavior {
  static const double shieldRechargeDuration = 15.0;

  double _rechargeRemaining = 0.0;
  double _pulse = 0.0;

  static final Paint _shieldReadyFill = Paint()
    ..color = const Color(0x28FF5CA8)
    ..style = PaintingStyle.fill;
  static final Paint _shieldReadyStroke = Paint()
    ..color = const Color(0xFFFF66B5)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6;

  bool get isHatShieldReady => _rechargeRemaining <= 0.0;

  @override
  void onRunStart(PlayerComponent player) {
    _rechargeRemaining = 0.0;
    _pulse = 0.0;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    if (_rechargeRemaining > 0.0) {
      _rechargeRemaining = max(0.0, _rechargeRemaining - dt);
    } else {
      _pulse += dt * 3.2;
    }
  }

  @override
  bool onBeforeTakeDamage(
    PlayerComponent player,
    double rawDamage, {
    required bool allowDodge,
    Vector2? sourcePosition,
  }) {
    if (_rechargeRemaining <= 0.0) {
      _rechargeRemaining = shieldRechargeDuration;
      player.grantInvulnerability(0.32);
      player.game.spawnFloatingLabel(
        label: '¡SOMBRERO!',
        worldPosition: player.position,
        kind: FloatingTextKind.critical,
      );
      player.game.juiceManager.emitCelebrationBurst(player.position);
      return true;
    }
    return false;
  }

  @override
  void renderUnderlay(Canvas canvas, PlayerComponent player) {
    if (_rechargeRemaining > 0.0) {
      return;
    }
    final c = Offset(player.size.x * 0.5, player.size.y * 0.84);
    final r = 26.0 + sin(_pulse) * 2.0;
    canvas.drawCircle(c, r, _shieldReadyFill);
    canvas.drawCircle(c, r, _shieldReadyStroke);
  }
}

/// 5. `polt_galan` — **Botas Lustrosas**: if he takes no damage for `5.0s`,
/// activates a golden speed aura granting `+30%` move speed until hit.
class PoltGalanPassiveBehavior extends HeroPassiveBehavior {
  static const double spotlessThresholdSeconds = 5.0;

  double _unharmedSeconds = 0.0;
  double _shinePhase = 0.0;

  static final Paint _shineFill = Paint()
    ..color = const Color(0x32FFD84D)
    ..style = PaintingStyle.fill;
  static final Paint _shineStroke = Paint()
    ..color = WesternCartoonTheme.sheriffGold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.8;

  bool get isShinyBootsActive => _unharmedSeconds >= spotlessThresholdSeconds;

  @override
  void onRunStart(PlayerComponent player) {
    _unharmedSeconds = 0.0;
    _shinePhase = 0.0;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    final wasActive = isShinyBootsActive;
    _unharmedSeconds += dt;
    if (!wasActive && isShinyBootsActive) {
      player.game.spawnFloatingLabel(
        label: '¡BRILLO!',
        worldPosition: player.position,
        kind: FloatingTextKind.heal,
      );
    }
    if (isShinyBootsActive) {
      _shinePhase += dt * 4.5;
    }
  }

  @override
  void onAfterTakeDamage(
    PlayerComponent player,
    double mitigatedDamage, {
    Vector2? sourcePosition,
  }) {
    _unharmedSeconds = 0.0;
  }

  @override
  double modifyMoveSpeedMultiplier(PlayerComponent player) =>
      isShinyBootsActive ? 1.30 : 1.0;

  @override
  void renderUnderlay(Canvas canvas, PlayerComponent player) {
    if (!isShinyBootsActive) {
      return;
    }
    final c = Offset(player.size.x * 0.5, player.size.y * 0.84);
    final r = 27.5 + sin(_shinePhase) * 2.5;
    canvas.drawCircle(c, r, _shineFill);
    canvas.drawCircle(c, r, _shineStroke);
  }
}

/// 6. `sara_furia` — **Sin Piedad**: upon taking damage, enters frenzy for
/// `4.0s` granting `+50%` fire rate and `+50%` move speed.
class SaraFuriaPassiveBehavior extends HeroPassiveBehavior {
  static const double frenzyDuration = 4.0;

  double _frenzyRemaining = 0.0;
  double _auraPhase = 0.0;

  static final Paint _frenzyFill = Paint()
    ..color = const Color(0x38FF3B30)
    ..style = PaintingStyle.fill;
  static final Paint _frenzyStroke = Paint()
    ..color = WesternCartoonTheme.banditCrimson
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;

  bool get isFrenzyActive => _frenzyRemaining > 0.0;

  @override
  void onRunStart(PlayerComponent player) {
    _frenzyRemaining = 0.0;
    _auraPhase = 0.0;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    if (_frenzyRemaining > 0.0) {
      _frenzyRemaining = max(0.0, _frenzyRemaining - dt);
      _auraPhase += dt * 6.0;
    }
  }

  @override
  void onAfterTakeDamage(
    PlayerComponent player,
    double mitigatedDamage, {
    Vector2? sourcePosition,
  }) {
    _frenzyRemaining = frenzyDuration;
    player.game.spawnFloatingLabel(
      label: '¡SIN PIEDAD!',
      worldPosition: player.position,
      kind: FloatingTextKind.critical,
    );
  }

  @override
  double modifyFireRateMultiplier(PlayerComponent player) =>
      _frenzyRemaining > 0.0 ? 1.50 : 1.0;

  @override
  double modifyMoveSpeedMultiplier(PlayerComponent player) =>
      _frenzyRemaining > 0.0 ? 1.50 : 1.0;

  @override
  void renderUnderlay(Canvas canvas, PlayerComponent player) {
    if (_frenzyRemaining <= 0.0) {
      return;
    }
    final c = Offset(player.size.x * 0.5, player.size.y * 0.84);
    final r = 28.0 + sin(_auraPhase) * 3.0;
    canvas.drawCircle(c, r, _frenzyFill);
    canvas.drawCircle(c, r, _frenzyStroke);
  }
}

// =============================================================================
// BATCH 2 — RAROS (7)
// =============================================================================

/// 7. `lucas_suertudo` — **Más Rápido que su Sombra**: while moving, spawns a
/// pooled dark cowboy shadow clone every `2.4s` that fires phantom bullets at
/// nearby enemies for `3.0s`.
class LucasSuertudoPassiveBehavior extends HeroPassiveBehavior {
  static const double cloneSpawnInterval = 2.4;

  double _movingAccumulator = 0.0;

  @override
  void onRunStart(PlayerComponent player) {
    _movingAccumulator = 0.0;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    if (!player.isMoving) {
      return;
    }
    _movingAccumulator += dt;
    while (_movingAccumulator >= cloneSpawnInterval) {
      _movingAccumulator -= cloneSpawnInterval;
      ShadowCloneComponent.spawn(
        game: player.game,
        worldPosition: player.position,
        characterId: player.character.id,
        bulletDamage: 25.0 * player.effectiveDamageMultiplier,
        lifetime: 3.0,
      );
    }
  }
}

/// 8. `jessie_mediodia` — **Es Mediodía**: every `15.0s` marks up to 3 strongest
/// non-boss enemies on screen with a red bullseye and executes them in one
/// high-caliber shot, or deals massive `320 * dmgMult` crit strike to bosses!
class JessieMediodiaPassiveBehavior extends HeroPassiveBehavior {
  static const double highNoonInterval = 15.0;

  double _timer = highNoonInterval;
  final List<EnemyComponent> _nonBossScratch = <EnemyComponent>[];
  final List<EnemyComponent> _bossScratch = <EnemyComponent>[];

  @override
  void onRunStart(PlayerComponent player) {
    _timer = highNoonInterval;
    _nonBossScratch.clear();
    _bossScratch.clear();
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    _timer -= dt;
    if (_timer > 0.0) {
      return;
    }

    final game = player.game;
    _nonBossScratch.clear();
    _bossScratch.clear();

    const maxScreenRangeSq = 880.0 * 880.0;
    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - player.position.x;
      final dy = enemy.position.y - player.position.y;
      if (dx * dx + dy * dy <= maxScreenRangeSq) {
        if (enemy.archetype.isBoss) {
          _bossScratch.add(enemy);
        } else {
          _nonBossScratch.add(enemy);
        }
      }
    }

    if (_nonBossScratch.isEmpty && _bossScratch.isEmpty) {
      // Hold High Noon ready until at least one outlaw steps into view.
      _timer = 0.25;
      return;
    }

    _timer = highNoonInterval;
    _nonBossScratch.sort((a, b) => b.currentHp.compareTo(a.currentHp));

    final execCount = min(3, _nonBossScratch.length);
    for (var i = 0; i < execCount; i++) {
      final target = _nonBossScratch[i];
      if (!target.isAlive) {
        continue;
      }
      HighNoonBullseyeComponent.spawn(
        game: game,
        shooterOrigin: player.position,
        targetPosition: target.position,
      );
      target.takeDamage(
        max(target.currentHp * 2.0 + 100.0, 9999.0),
        isCritical: true,
      );
    }

    final bossStrikeDamage = 320.0 * player.effectiveDamageMultiplier;
    for (final boss in _bossScratch) {
      if (!boss.isAlive) {
        continue;
      }
      HighNoonBullseyeComponent.spawn(
        game: game,
        shooterOrigin: player.position,
        targetPosition: boss.position,
      );
      boss.takeDamage(bossStrikeDamage, isCritical: true);
    }

    game.spawnFloatingLabel(
      label: '¡ES MEDIODÍA!',
      worldPosition: player.position,
      kind: FloatingTextKind.critical,
    );
    game.juiceManager.triggerScreenShake(intensity: 7.5, duration: 0.22);
  }
}

/// 9. `chupacabras` — **Sed Nocturna**: heals `1.0` HP for every `50` enemies defeated.
class ChupacabrasPassiveBehavior extends HeroPassiveBehavior {
  int _killsAccumulator = 0;

  @override
  void onRunStart(PlayerComponent player) {
    _killsAccumulator = 0;
  }

  @override
  void onEnemyKilled(PlayerComponent player, EnemyKilledEvent event) {
    _killsAccumulator += 1;
    if (_killsAccumulator >= 50) {
      _killsAccumulator -= 50;
      player.heal(1.0);
    }
  }
}

/// 10. `don_planes` — **Solo un Golpe Más**: `+25%` damage whenever
/// `(game.metaProgression.totalGold + game.sessionState.runGold.value) > 500`;
/// loses up to `8` run coins when taking damage.
class DonPlanesPassiveBehavior extends HeroPassiveBehavior {
  bool isWealthyActive(PlayerComponent player) {
    final total =
        player.game.metaProgression.totalGold +
        player.game.sessionState.runGold.value;
    return total > 500;
  }

  @override
  double modifyDamageMultiplier(PlayerComponent player) =>
      isWealthyActive(player) ? 1.25 : 1.0;

  @override
  void onAfterTakeDamage(
    PlayerComponent player,
    double mitigatedDamage, {
    Vector2? sourcePosition,
  }) {
    final runGoldNotifier = player.game.sessionState.runGold;
    final currentCoins = runGoldNotifier.value;
    if (currentCoins <= 0) {
      return;
    }
    final lost = min(8, currentCoins);
    runGoldNotifier.value = currentCoins - lost;
    player.game.spawnFloatingLabel(
      label: '-$lost ORO',
      worldPosition: player.position,
      kind: FloatingTextKind.playerHurt,
    );
  }
}

/// 11. `buster_cantante` — **Tiro de Espaldas**: while moving (`player.isMoving`),
/// every weapon volley fires an extra bonus projectile straight backward
/// (`-player.facingDirection`).
class BusterCantantePassiveBehavior extends HeroPassiveBehavior {
  final Vector2 _backDirScratch = Vector2.zero();

  @override
  void onWeaponFired(
    PlayerComponent player,
    WeaponDefinition weapon,
    int weaponLevel,
    Vector2 aimDirection,
  ) {
    if (!player.isMoving) {
      return;
    }

    _backDirScratch.setValues(
      -player.facingDirection.x,
      -player.facingDirection.y,
    );
    if (_backDirScratch.length2 < 0.001) {
      _backDirScratch.setValues(-1.0, 0.0);
    } else {
      _backDirScratch.normalize();
    }

    final stats = weapon.statsForLevel(weaponLevel);
    final baseDmg = stats.damage * player.effectiveDamageMultiplier;
    final roll = player.game.rollCriticalDamage(baseDmg);

    player.game.spawnBallisticProjectile(
      origin: player.position,
      direction: _backDirScratch,
      speed: max(560.0, stats.projectileSpeed),
      damage: roll.$1,
      isCritical: roll.$2,
      spriteAsset: AssetPaths.silverBullet,
      hitboxRadius: 14.0,
      maxDuration: 1.55,
      pierceCount: max(1, stats.pierceCount),
      knockbackStrength: 135.0,
      piercingArchetype: stats.pierceCount > 1,
    );
  }
}

/// 12. `vaquero_antifaz` — **Justicia Plateada**: deals **2x (`2.0x`) damage**
/// to supernatural enemies (`skeletonCowboy`, `mutantCactus`) and all Bosses!
class VaqueroAntifazPassiveBehavior extends HeroPassiveBehavior {
  @override
  double modifyDamageAgainstEnemy(
    PlayerComponent player,
    EnemyComponent enemy,
    double rawDamage,
  ) {
    if (enemy.archetype.isSupernatural || enemy.archetype.isBoss) {
      return rawDamage * 2.0;
    }
    return rawDamage;
  }
}

/// 13. `gallo_tuerto` — **Agallas**: starts each run with `1` free extra revive;
/// upon lethal damage, revives at `60%` Max HP with brief invulnerability,
/// floating `'¡AGALLAS!'`, and pushes/damages all active enemies on screen!
class GalloTuertoPassiveBehavior extends HeroPassiveBehavior {
  int _revivesRemaining = 1;
  final Vector2 _knockScratch = Vector2.zero();

  int get revivesRemaining => _revivesRemaining;

  @override
  void onRunStart(PlayerComponent player) {
    _revivesRemaining = 1;
  }

  @override
  bool onInterceptLethalDamage(PlayerComponent player) {
    if (_revivesRemaining <= 0) {
      return false;
    }
    _revivesRemaining -= 1;
    player.reviveWithFraction(0.60, invulnerabilitySeconds: 2.0);

    final game = player.game;
    game.spawnFloatingLabel(
      label: '¡AGALLAS!',
      worldPosition: player.position,
      kind: FloatingTextKind.critical,
    );
    game.juiceManager.emitExplosion(
      player.position,
      radius: 170.0,
      isHeavy: true,
    );

    final shockDamage = 72.0 * player.effectiveDamageMultiplier;
    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - player.position.x;
      final dy = enemy.position.y - player.position.y;
      final dist = sqrt(max(1.0, dx * dx + dy * dy));
      _knockScratch.setValues((dx / dist) * 320.0, (dy / dist) * 320.0);
      enemy.takeDamage(
        shockDamage,
        isCritical: true,
        knockbackImpulse: _knockScratch,
      );
    }
    return true;
  }
}

// =============================================================================
// BATCH 3 — ÉPICOS (5)
// =============================================================================

/// 14. `el_zorrillo` — **La Marca**: every 3rd weapon attack carves a glowing
/// pooled `'Z'` mark on the desert floor that explodes after `0.45s` with
/// guaranteed critical AoE damage!
class ElZorrilloPassiveBehavior extends HeroPassiveBehavior {
  int _attackCount = 0;
  final Vector2 _markPosScratch = Vector2.zero();

  @override
  void onRunStart(PlayerComponent player) {
    _attackCount = 0;
  }

  @override
  void onWeaponFired(
    PlayerComponent player,
    WeaponDefinition weapon,
    int weaponLevel,
    Vector2 aimDirection,
  ) {
    _attackCount += 1;
    if (_attackCount < 3) {
      return;
    }
    _attackCount = 0;

    final game = player.game;
    final nearest = game.weaponManager.findNearestEnemy(
      player.position,
      maxRange: 340.0,
    );
    if (nearest != null) {
      _markPosScratch.setFrom(nearest.position);
    } else {
      final dir = aimDirection.length2 > 0.001
          ? aimDirection
          : player.facingDirection;
      _markPosScratch.setValues(
        player.position.x + dir.x * 95.0,
        player.position.y + dir.y * 95.0,
      );
    }

    final blastRadius = 108.0 * game.weaponManager.areaMultiplier;
    final critDamage = 62.0 * player.effectiveDamageMultiplier * 1.75;
    ZorroMarkComponent.spawn(
      game: game,
      worldPosition: _markPosScratch,
      blastRadius: blastRadius,
      criticalDamage: critDamage,
      fuseSeconds: 0.45,
    );
  }
}

/// 15. `martin_futuro` — **Placa de Estufa**: `ignoresGroundHazards => true` so
/// he floats safely over desert Saguaro cacti without taking `-10 HP` damage,
/// and starts with `+4` base Armor.
class MartinFuturoPassiveBehavior extends HeroPassiveBehavior {
  double _hoverPhase = 0.0;

  static final Paint _hoverGlowPaint = Paint()
    ..color = const Color(0x3000E5FF)
    ..style = PaintingStyle.fill;
  static final Paint _hoverStrokePaint = Paint()
    ..color = const Color(0xAA00E5FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.2;

  @override
  bool get ignoresGroundHazards => true;

  @override
  double modifyFlatArmor(PlayerComponent player) =>
      player.character.stats.armor >= 4.0
      ? 0.0
      : (4.0 - player.character.stats.armor);

  @override
  void onRunStart(PlayerComponent player) {
    _hoverPhase = 0.0;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    _hoverPhase += dt * 4.0;
  }

  @override
  void renderUnderlay(Canvas canvas, PlayerComponent player) {
    final c = Offset(player.size.x * 0.5, player.size.y * 0.85);
    final r = 24.0 + sin(_hoverPhase) * 2.0;
    canvas.drawCircle(c, r, _hoverGlowPaint);
    canvas.drawCircle(c, r, _hoverStrokePaint);
  }
}

/// 16. `fierro_negro` — **Tiro con Truco**: periodically tosses pooled spinning
/// golden trick coins (`TrickCoinTargetComponent`) into the arena; projectiles
/// hitting a trick coin ricochet at high speed with `1.8x` critical damage
/// directly into the active Boss or highest-HP enemy!
class FierroNegroPassiveBehavior extends HeroPassiveBehavior {
  static const double coinTossInterval = 2.4;

  double _tossTimer = 0.25;
  int _tossIndex = 0;
  final Vector2 _coinTargetScratch = Vector2.zero();
  final Vector2 _dirScratch = Vector2.zero();

  @override
  void onRunStart(PlayerComponent player) {
    _tossTimer = 0.25;
    _tossIndex = 0;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    _tossTimer -= dt;
    if (_tossTimer <= 0.0) {
      _tossTimer = coinTossInterval;
      tossTrickCoin(player);
    }
  }

  TrickCoinTargetComponent tossTrickCoin(PlayerComponent player) {
    final game = player.game;
    final nearest = game.weaponManager.findNearestEnemy(
      player.position,
      maxRange: 640.0,
    );
    if (nearest != null) {
      _dirScratch
        ..setFrom(nearest.position)
        ..sub(player.position);
      if (_dirScratch.length2 > 1.0) {
        _dirScratch.normalize();
      } else {
        _dirScratch.setFrom(player.facingDirection);
      }
    } else {
      _dirScratch.setFrom(player.facingDirection);
      if (_dirScratch.length2 < 0.001) {
        _dirScratch.setValues(1.0, 0.0);
      }
    }

    final baseAngle = atan2(_dirScratch.y, _dirScratch.x);
    final sideOffset = (_tossIndex.isEven ? 0.30 : -0.30);
    _tossIndex += 1;
    final tossAngle = baseAngle + sideOffset;
    const tossDist = 112.0;

    _coinTargetScratch.setValues(
      player.position.x + cos(tossAngle) * tossDist,
      player.position.y + sin(tossAngle) * tossDist,
    );

    return TrickCoinTargetComponent.spawn(
      game: game,
      startOrigin: player.position,
      targetPosition: _coinTargetScratch,
      lifetime: 4.6,
    );
  }
}

/// 17. `doc_feriado` — **Tu Huckleberry**: enforces `-40%` Max HP multiplier
/// (`0.60x` / `72` HP base) and `+50%` bonus critical strike chance so almost
/// every shot crits!
class DocFeriadoPassiveBehavior extends HeroPassiveBehavior {
  @override
  double modifyMaxHpMultiplier(PlayerComponent player) => 0.60;

  @override
  double modifyCritChance(PlayerComponent player) => 0.50;
}

/// 18. `caballo_entero` — **Bala Teledirigida**: all ballistic projectiles use
/// `ProjectileFlightMode.homingPhantom` and curve smoothly mid-air at high turn
/// rate to home in on living enemies!
class CaballoEnteroPassiveBehavior extends HeroPassiveBehavior {
  @override
  bool get enablesHomingBallistics => true;
}

// =============================================================================
// BATCH 4 — LEGENDARIOS (4)
// =============================================================================

/// 19. `tifon_rojo` — **Brazo Ángel**: every `100` kills (or via deterministic
/// `triggerAngelArmLaser()`), fires a massive pooled `AngelArmLaserComponent`
/// beam sweeping a full line across the arena for colossal damage!
class TifonRojoPassiveBehavior extends HeroPassiveBehavior {
  static const int killsPerAngelLaser = 100;

  int _killsSinceLaser = 0;
  final Vector2 _aimScratch = Vector2.zero();

  int get killsSinceLaser => _killsSinceLaser;

  @override
  void onRunStart(PlayerComponent player) {
    _killsSinceLaser = 0;
  }

  @override
  void onEnemyKilled(PlayerComponent player, EnemyKilledEvent event) {
    _killsSinceLaser += 1;
    while (_killsSinceLaser >= killsPerAngelLaser) {
      _killsSinceLaser -= killsPerAngelLaser;
      triggerAngelArmLaser(player);
    }
  }

  @override
  bool triggerAngelArmLaser(PlayerComponent player) {
    final game = player.game;
    final target = game.weaponManager.findNearestEnemy(
      player.position,
      maxRange: 1350.0,
    );
    if (target != null) {
      _aimScratch
        ..setFrom(target.position)
        ..sub(player.position);
      if (_aimScratch.length2 < 0.001) {
        _aimScratch.setFrom(player.facingDirection);
      } else {
        _aimScratch.normalize();
      }
    } else {
      _aimScratch.setFrom(player.facingDirection);
      if (_aimScratch.length2 < 0.001) {
        _aimScratch.setValues(1.0, 0.0);
      }
    }

    final colossalDamage = 320.0 * player.effectiveDamageMultiplier;
    AngelArmLaserComponent.spawn(
      game: game,
      origin: player.position,
      direction: _aimScratch,
      damage: colossalDamage,
      beamLength: 1520.0,
      beamHalfWidth: 56.0 * game.weaponManager.areaMultiplier,
      duration: 0.54,
    );

    game.spawnFloatingLabel(
      label: '¡BRAZO ÁNGEL!',
      worldPosition: player.position,
      kind: FloatingTextKind.critical,
    );
    game.juiceManager.triggerScreenShake(intensity: 13.0, duration: 0.36);
    return true;
  }
}

/// 20. `botas_acero` — **Duelo 1v1**: automatically locks a red laser reticle
/// onto the living enemy with the highest current HP; weapons prioritize aiming
/// at that duel target, and when that marked enemy dies, Botas de Acero heals
/// `12.0` HP and calls `game.weaponManager.resetAllCooldownsInstant()`!
class BotasAceroPassiveBehavior extends HeroPassiveBehavior {
  EnemyComponent? _duelTarget;
  int _duelTargetSerial = -1;
  double _reticleAngle = 0.0;

  static final Paint _laserLinePaint = Paint()
    ..color = const Color(0x88FF1744)
    ..strokeWidth = 2.2
    ..strokeCap = StrokeCap.round;
  static final Paint _reticleRingPaint = Paint()
    ..color = const Color(0xEEFF1744)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  static final Paint _reticleTickPaint = Paint()
    ..color = WesternCartoonTheme.sheriffGold
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4;

  EnemyComponent? get currentDuelTarget =>
      (_duelTarget != null && _duelTarget!.isAlive) ? _duelTarget : null;

  @override
  void onRunStart(PlayerComponent player) {
    _duelTarget = null;
    _duelTargetSerial = -1;
    _reticleAngle = 0.0;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    _reticleAngle += dt * 4.2;
    if (_duelTarget == null ||
        !_duelTarget!.isAlive ||
        _duelTarget!.spawnSerial != _duelTargetSerial) {
      _acquireHighestHpTarget(player);
    }
  }

  @override
  EnemyComponent? resolvePriorityTarget(PlayerComponent player) {
    if (_duelTarget == null ||
        !_duelTarget!.isAlive ||
        _duelTarget!.spawnSerial != _duelTargetSerial) {
      _acquireHighestHpTarget(player);
    }
    return currentDuelTarget;
  }

  void _acquireHighestHpTarget(PlayerComponent player) {
    EnemyComponent? bestInRange;
    var bestInRangeHp = -1.0;
    EnemyComponent? bestAnywhere;
    var bestAnywhereHp = -1.0;

    const maxAimSq = 1150.0 * 1150.0;
    final px = player.position.x;
    final py = player.position.y;

    for (final enemy in player.game.enemyPool.unsafeActiveSet) {
      if (!enemy.isAlive) {
        continue;
      }
      if (enemy.currentHp > bestAnywhereHp) {
        bestAnywhereHp = enemy.currentHp;
        bestAnywhere = enemy;
      }
      final dx = enemy.position.x - px;
      final dy = enemy.position.y - py;
      if (dx * dx + dy * dy <= maxAimSq && enemy.currentHp > bestInRangeHp) {
        bestInRangeHp = enemy.currentHp;
        bestInRange = enemy;
      }
    }

    final chosen = bestInRange ?? bestAnywhere;
    _duelTarget = chosen;
    _duelTargetSerial = chosen?.spawnSerial ?? -1;
  }

  @override
  void onEnemyKilled(PlayerComponent player, EnemyKilledEvent event) {
    if (event.enemySerial != 0 && event.enemySerial == _duelTargetSerial) {
      _duelTarget = null;
      _duelTargetSerial = -1;

      player.heal(12.0);
      player.game.weaponManager.resetAllCooldownsInstant();
      player.game.spawnFloatingLabel(
        label: '¡DUELO 1v1!',
        worldPosition: player.position,
        kind: FloatingTextKind.heal,
      );
      _acquireHighestHpTarget(player);
    }
  }

  @override
  void renderOverlay(Canvas canvas, PlayerComponent player) {
    final target = currentDuelTarget;
    if (target == null) {
      return;
    }

    final localOrigin = Offset(player.size.x * 0.5, player.size.y * 0.45);
    final localTarget = Offset(
      player.size.x * 0.5 + (target.position.x - player.position.x),
      player.size.y * 0.5 + (target.position.y - player.position.y),
    );

    canvas.drawLine(localOrigin, localTarget, _laserLinePaint);

    final r = target.archetype.hitboxRadius + 7.0;
    canvas.drawCircle(localTarget, r, _reticleRingPaint);

    canvas.save();
    canvas.translate(localTarget.dx, localTarget.dy);
    canvas.rotate(_reticleAngle);
    for (var i = 0; i < 4; i++) {
      final a = i * (pi * 0.5);
      canvas.drawLine(
        Offset(cos(a) * (r - 4.0), sin(a) * (r - 4.0)),
        Offset(cos(a) * (r + 5.0), sin(a) * (r + 5.0)),
        _reticleTickPaint,
      );
    }
    canvas.restore();
  }
}

/// 21. `espike_espacial` — **Como el Agua**: every `6.0s` performs an automatic
/// invulnerable dash (`0.28s` burst) along movement/aim direction that slices
/// through and damages all enemies in his path!
class EspikeEspacialPassiveBehavior extends HeroPassiveBehavior {
  static const double dashInterval = 6.0;
  static const double dashDuration = 0.28;
  static const double dashSpeed = 460.0;

  double _dashCooldown = dashInterval;
  double _dashRemaining = 0.0;
  final Vector2 _dashDir = Vector2(1.0, 0.0);
  final Vector2 _knockScratch = Vector2.zero();
  final Set<int> _slicedEnemySerials = <int>{};

  static final Paint _waterFlowFill = Paint()
    ..color = const Color(0x4000E5FF)
    ..style = PaintingStyle.fill;
  static final Paint _waterFlowStroke = Paint()
    ..color = const Color(0xDD40C4FF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.2;

  bool get isDashing => _dashRemaining > 0.0;

  @override
  void onRunStart(PlayerComponent player) {
    _dashCooldown = dashInterval;
    _dashRemaining = 0.0;
    _slicedEnemySerials.clear();
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    if (_dashRemaining > 0.0) {
      _updateActiveDash(player, dt);
      return;
    }

    _dashCooldown -= dt;
    if (_dashCooldown <= 0.0) {
      _dashCooldown = dashInterval;
      triggerWaterDash(player);
    }
  }

  void triggerWaterDash(PlayerComponent player) {
    _slicedEnemySerials.clear();
    _dashRemaining = dashDuration;

    if (player.isMoving && player.facingDirection.length2 > 0.001) {
      _dashDir
        ..setFrom(player.facingDirection)
        ..normalize();
    } else {
      final nearest = player.game.weaponManager.findNearestEnemy(
        player.position,
        maxRange: 560.0,
      );
      if (nearest != null) {
        _dashDir
          ..setFrom(nearest.position)
          ..sub(player.position);
        if (_dashDir.length2 > 0.001) {
          _dashDir.normalize();
        } else {
          _dashDir.setValues(1.0, 0.0);
        }
      } else if (player.facingDirection.length2 > 0.001) {
        _dashDir
          ..setFrom(player.facingDirection)
          ..normalize();
      } else {
        _dashDir.setValues(1.0, 0.0);
      }
    }

    player.grantInvulnerability(dashDuration + 0.08);
    player.game.spawnFloatingLabel(
      label: '¡COMO EL AGUA!',
      worldPosition: player.position,
      kind: FloatingTextKind.heal,
    );
  }

  void _updateActiveDash(PlayerComponent player, double dt) {
    final stepDt = min(dt, _dashRemaining);
    _dashRemaining = max(0.0, _dashRemaining - dt);
    player.grantInvulnerability(0.10);

    player.position.x += _dashDir.x * dashSpeed * stepDt;
    player.position.y += _dashDir.y * dashSpeed * stepDt;

    final sliceDamage = 64.0 * player.effectiveDamageMultiplier;
    const sliceRadius = 48.0;

    for (final enemy in player.game.enemyPool.activeEntities) {
      if (!enemy.isAlive || _slicedEnemySerials.contains(enemy.spawnSerial)) {
        continue;
      }
      final dx = enemy.position.x - player.position.x;
      final dy = enemy.position.y - player.position.y;
      final r = sliceRadius + enemy.archetype.hitboxRadius;
      if (dx * dx + dy * dy <= r * r) {
        _slicedEnemySerials.add(enemy.spawnSerial);
        _knockScratch.setValues(_dashDir.x * 220.0, _dashDir.y * 220.0);
        enemy.takeDamage(
          sliceDamage,
          isCritical: true,
          knockbackImpulse: _knockScratch,
        );
      }
    }
  }

  @override
  void renderUnderlay(Canvas canvas, PlayerComponent player) {
    if (_dashRemaining <= 0.0) {
      return;
    }
    final cx = player.size.x * 0.5;
    final cy = player.size.y * 0.56;
    for (var i = 0; i < 3; i++) {
      final trailOffset = Offset(
        cx - _dashDir.x * (i * 16.0),
        cy - _dashDir.y * (i * 16.0),
      );
      final r = 24.0 - i * 4.5;
      canvas.drawCircle(trailOffset, r, _waterFlowFill);
      canvas.drawCircle(trailOffset, r, _waterFlowStroke);
    }
  }
}

/// 22. `don_centauro` — **La División**: every `30.0s` summons a pooled cartoon
/// cavalry stampede (`5` `StampedeHorseComponent` riders side-by-side) galloping
/// across the entire viewport width, trampling and knocking back every enemy!
class DonCentauroPassiveBehavior extends HeroPassiveBehavior {
  static const double stampedeInterval = 30.0;
  static const int horseCount = 5;

  double _stampedeTimer = stampedeInterval;
  final Vector2 _spawnScratch = Vector2.zero();

  @override
  void onRunStart(PlayerComponent player) {
    _stampedeTimer = stampedeInterval;
  }

  @override
  void onUpdate(PlayerComponent player, double dt) {
    _stampedeTimer -= dt;
    if (_stampedeTimer <= 0.0) {
      _stampedeTimer += stampedeInterval;
      summonCavalryStampede(player);
    }
  }

  void summonCavalryStampede(PlayerComponent player) {
    final game = player.game;
    final visible = game.camera.visibleWorldRect;
    final Rect bounds = (visible.width > 80.0 && visible.height > 80.0)
        ? visible
        : Rect.fromCenter(
            center: Offset(player.position.x, player.position.y),
            width: 1280.0,
            height: 720.0,
          );

    final startX = bounds.left - 96.0;
    final endX = bounds.right + 140.0;
    final centerY = player.position.y;
    final trampleDamage = 98.0 * player.effectiveDamageMultiplier;
    const laneSpacing = 82.0;

    for (var i = 0; i < horseCount; i++) {
      final laneOffset = (i - (horseCount - 1) * 0.5) * laneSpacing;
      final formationBackX = (i - 2).abs() * 18.0;
      _spawnScratch.setValues(startX - formationBackX, centerY + laneOffset);
      StampedeHorseComponent.spawn(
        game: game,
        startPosition: _spawnScratch,
        endWorldX: endX,
        speed: 700.0,
        damage: trampleDamage,
        gallopPhaseOffset: i * 0.9,
      );
    }

    game.spawnFloatingLabel(
      label: '¡LA DIVISIÓN!',
      worldPosition: player.position,
      kind: FloatingTextKind.critical,
    );
    game.juiceManager.triggerScreenShake(intensity: 10.5, duration: 0.36);
  }
}
