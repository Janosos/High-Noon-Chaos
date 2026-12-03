import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../assets/asset_paths.dart';
import '../../models/character_model.dart';
import '../../models/game_session_state.dart';
import '../../models/weapon_model.dart';
import '../abilities/expansion_constructs.dart';
import '../components/enemy_component.dart';
import '../components/hazard_component.dart';
import '../components/projectile_component.dart';
import '../high_noon_game.dart';

/// Auto-Attack / Auto-Aim arsenal & passive relic coordinator.
///
/// Supports:
/// - All 7 Starter weapons: `revolver_accion_simple`, `lazo_giratorio`,
///   `rifle_francotirador`, `doble_revolver`, `lenguetazo_rapido`,
///   `estuche_lanzacohetes`, `cadena_de_fuego`
/// - Combinable base weapons: `dinamita`, `botella_tequila`, `herradura_suerte`, `cactus_maceta`
/// - Evolved super-weapons: `c4_siglo_xix`, `coctel_molotov`, `herradura_magnetica`, `cactus_gatling`
/// - All 8 passive relics (`reloj_bolsillo`, `cerillos`, `iman`, `fertilizante`,
///   `botas_espuelas`, `placa_hierro`, `whisky_anejo`, `bolsa_pepitas`).
class WeaponManager extends Component with HasGameReference<HighNoonGame> {
  WeaponManager({Random? rng}) : _rng = rng ?? Random(1899);

  static const double autoAimMaxRange = 1150.0;
  static const int maxDeployedTurrets = 3;

  final Random _rng;
  final Map<String, int> _weaponLevels = <String, int>{};
  final Map<String, int> _passiveLevels = <String, int>{};
  final Map<String, int> _itemGroupIndex = <String, int>{};
  final Map<String, double> _cooldownTimers = <String, double>{};
  int _activeGroupIndex = 0;

  final List<SpinningLassoComponent> _activeLassos = <SpinningLassoComponent>[];
  final List<SpinningLassoComponent> _activeHellfireChains =
      <SpinningLassoComponent>[];
  final List<HoverboardOrbitalComponent> _activeHoverboards =
      <HoverboardOrbitalComponent>[];
  final List<CactusTurretComponent> _activeTurrets = <CactusTurretComponent>[];

  final Vector2 _aimScratch = Vector2.zero();
  final Vector2 _spreadDirScratch = Vector2.zero();
  final Vector2 _muzzleOriginScratch = Vector2.zero();
  final Vector2 _targetScratch = Vector2.zero();
  final Vector2 _lastVolleyAim = Vector2(1.0, 0.0);

  Map<String, int> get weaponLevels =>
      Map<String, int>.unmodifiable(_weaponLevels);
  Map<String, int> get passiveLevels =>
      Map<String, int>.unmodifiable(_passiveLevels);
  Map<String, int> get itemGroupIndex =>
      Map<String, int>.unmodifiable(_itemGroupIndex);
  int get activeGroupIndex => _activeGroupIndex;

  /// Number of 4-slot tactical groups currently unlocked for this cowboy (`2..4`).
  int get unlockedGroupCount => game.metaProgression.unlockedSkillGroupCount
      .clamp(WeaponCatalog.baseSkillGroupCount, WeaponCatalog.maxSkillGroupCount);

  int groupSize(int groupIndex) {
    var count = 0;
    for (final g in _itemGroupIndex.values) {
      if (g == groupIndex) {
        count += 1;
      }
    }
    return count;
  }

  bool canAssignNewItemToGroup(int groupIndex) =>
      groupIndex >= 0 &&
      groupIndex < unlockedGroupCount &&
      groupSize(groupIndex) < WeaponCatalog.slotsPerSkillGroup;

  int? firstAvailableGroupIndex() {
    if (canAssignNewItemToGroup(_activeGroupIndex)) {
      return _activeGroupIndex;
    }
    final groupCount = unlockedGroupCount;
    for (var g = 0; g < groupCount; g++) {
      if (canAssignNewItemToGroup(g)) {
        return g;
      }
    }
    return null;
  }

  bool get hasAnyFreeGroupSlot => firstAvailableGroupIndex() != null;

  int _activePassiveLevel(String passiveId) {
    if (_itemGroupIndex[passiveId] != _activeGroupIndex) {
      return 0;
    }
    return _passiveLevels[passiveId] ?? 0;
  }

  int _activeWeaponLevel(String weaponId) {
    if (_itemGroupIndex[weaponId] != _activeGroupIndex) {
      return 0;
    }
    return _weaponLevels[weaponId] ?? 0;
  }

  void setActiveGroup(int groupIndex) {
    final clamped = groupIndex.clamp(0, unlockedGroupCount - 1);
    if (_activeGroupIndex == clamped) {
      return;
    }
    _activeGroupIndex = clamped;
    _syncOrbitalWeapons();
    game.playerComponent?.refreshMaxHpFromPassives();
    _syncSessionLoadout();
  }

  void toggleActiveGroup() {
    setActiveGroup((_activeGroupIndex + 1) % unlockedGroupCount);
  }

  // ---------------------------------------------------------------------------
  // Aggregated Passive Relic Modifiers (Evaluated from Active 4-Slot Group)
  // ---------------------------------------------------------------------------

  double get cooldownReduction {
    final lvl = _activePassiveLevel(PassiveDefinition.idRelojBolsillo);
    return (lvl * 0.04).clamp(0.0, 0.25);
  }

  double get burnDamageMultiplier {
    final lvl = _activePassiveLevel(PassiveDefinition.idCerillos);
    return 1.0 + (lvl * 0.15);
  }

  double get areaMultiplier {
    final lvl = _activePassiveLevel(PassiveDefinition.idCerillos);
    final heroArea = game.playerComponent?.characterAreaBonus ?? 0.0;
    return 1.0 + (lvl * 0.05) + heroArea;
  }

  double get magnetRadiusBonus {
    final lvl = _activePassiveLevel(PassiveDefinition.idIman);
    return lvl * 0.25;
  }

  int get extraProjectilesBonus {
    final lvl = _activePassiveLevel(PassiveDefinition.idFertilizante);
    if (lvl <= 1) return 0;
    if (lvl <= 4) return 1;
    return 2;
  }

  double get durationMultiplier {
    final lvl = _activePassiveLevel(PassiveDefinition.idFertilizante);
    return 1.0 + (lvl * 0.06);
  }

  double get moveSpeedBonus {
    final lvl = _activePassiveLevel(PassiveDefinition.idBotasEspuelas);
    return lvl * 0.08;
  }

  double get flatMaxHpBonus {
    final lvl = _activePassiveLevel(PassiveDefinition.idPlacaHierro);
    return lvl * 20.0;
  }

  double get flatArmorBonus {
    final lvl = _activePassiveLevel(PassiveDefinition.idPlacaHierro);
    return lvl * 1.0;
  }

  double get damageBonus {
    final lvl = _activePassiveLevel(PassiveDefinition.idWhiskyAnejo);
    return lvl * 0.10;
  }

  double get critChanceBonus {
    final lvl = _activePassiveLevel(PassiveDefinition.idWhiskyAnejo);
    return lvl * 0.03;
  }

  double get goldBonus {
    final lvl = _activePassiveLevel(PassiveDefinition.idBolsaPepitas);
    return lvl * 0.12;
  }

  double get xpBonus {
    final lvl = _activePassiveLevel(PassiveDefinition.idBolsaPepitas);
    return lvl * 0.08;
  }

  // ---------------------------------------------------------------------------
  // Loadout & Evolution Lifecycle
  // ---------------------------------------------------------------------------

  /// Immediately resets all active weapon cooldowns to `0.0` so every equipped
  /// weapon fires on the next frame (used by `botas_acero`'s *Duelo 1v1*).
  void resetAllCooldownsInstant() {
    for (final weaponId in _weaponLevels.keys) {
      _cooldownTimers[weaponId] = 0.0;
    }
  }

  void clearAllActiveConstructs() {
    for (final lasso in _activeLassos) {
      if (!lasso.isRemoving) {
        lasso.removeFromParent();
      }
    }
    _activeLassos.clear();

    for (final chain in _activeHellfireChains) {
      if (!chain.isRemoving) {
        chain.removeFromParent();
      }
    }
    _activeHellfireChains.clear();

    for (final board in _activeHoverboards) {
      board.recycleToPool();
    }
    _activeHoverboards.clear();

    for (final turret in _activeTurrets) {
      if (!turret.isRemoving) {
        turret.removeFromParent();
      }
    }
    _activeTurrets.clear();
  }

  void resetForHero(CharacterModel hero) {
    clearAllActiveConstructs();
    _weaponLevels.clear();
    _passiveLevels.clear();
    _itemGroupIndex.clear();
    _cooldownTimers.clear();
    _activeGroupIndex = 0;
    _lastVolleyAim.setValues(1.0, 0.0);

    final starterDef =
        resolveWeaponDefinition(hero.startingWeaponId) ??
        resolveWeaponDefinition(WeaponDefinition.idRevolverAccionSimple)!;

    _weaponLevels[starterDef.id] = 1;
    _itemGroupIndex[starterDef.id] = 0;
    _cooldownTimers[starterDef.id] = 0.12;

    _syncOrbitalWeapons();
    _syncSessionLoadout();
  }

  bool equipOrUpgradeWeapon(String weaponId, {int? targetGroup}) {
    final def = resolveWeaponDefinition(weaponId);
    if (def == null) {
      return false;
    }

    final current = _weaponLevels[weaponId] ?? 0;
    if (current == 0) {
      final int? chosenGroup;
      if (targetGroup != null) {
        if (!canAssignNewItemToGroup(targetGroup)) {
          return false;
        }
        chosenGroup = targetGroup;
      } else {
        chosenGroup = firstAvailableGroupIndex();
      }
      if (chosenGroup == null) {
        return false;
      }
      _itemGroupIndex[weaponId] = chosenGroup;
    }
    final nextLevel = (current + 1).clamp(1, def.maxLevel);
    _weaponLevels[weaponId] = nextLevel;
    _cooldownTimers.putIfAbsent(weaponId, () => 0.10);

    _syncOrbitalWeapons();
    _syncSessionLoadout();
    return true;
  }

  bool equipOrUpgradePassive(String passiveId, {int? targetGroup}) {
    final def = resolvePassiveDefinition(passiveId);
    final maxLvl = def?.maxLevel ?? 5;
    final current = _passiveLevels[passiveId] ?? 0;
    if (current == 0) {
      final int? chosenGroup;
      if (targetGroup != null) {
        if (!canAssignNewItemToGroup(targetGroup)) {
          return false;
        }
        chosenGroup = targetGroup;
      } else {
        chosenGroup = firstAvailableGroupIndex();
      }
      if (chosenGroup == null) {
        return false;
      }
      _itemGroupIndex[passiveId] = chosenGroup;
    }
    _passiveLevels[passiveId] = (current + 1).clamp(1, maxLvl);

    if (passiveId == PassiveDefinition.idPlacaHierro) {
      game.playerComponent?.refreshMaxHpFromPassives();
    }
    _syncOrbitalWeapons();
    _syncSessionLoadout();
    return true;
  }

  /// Replaces a Level-5 base weapon with its evolved super-weapon in place
  /// inside the same 4-slot group.
  bool evolveWeapon({
    required String baseWeaponId,
    required String evolvedWeaponId,
  }) {
    final evolvedDef = resolveWeaponDefinition(evolvedWeaponId);
    if (evolvedDef == null) {
      return false;
    }

    final preservedGroup =
        _itemGroupIndex.remove(baseWeaponId) ??
        firstAvailableGroupIndex() ??
        _activeGroupIndex;
    _itemGroupIndex[evolvedWeaponId] = preservedGroup;

    final snapshot = _weaponLevels.entries.toList(growable: false);
    _weaponLevels.clear();
    var replacedInPlace = false;
    for (final entry in snapshot) {
      if (entry.key == baseWeaponId) {
        _weaponLevels[evolvedWeaponId] = 1;
        replacedInPlace = true;
      } else if (entry.key != evolvedWeaponId) {
        _weaponLevels[entry.key] = entry.value;
      }
    }
    if (!replacedInPlace) {
      _weaponLevels[evolvedWeaponId] = 1;
    }

    _cooldownTimers.remove(baseWeaponId);
    _cooldownTimers[evolvedWeaponId] = 0.08;

    _syncOrbitalWeapons();
    _syncSessionLoadout();
    return true;
  }

  /// Applies a Poker-card [UpgradeChoice] selected from `LevelUpOverlay`.
  void applyUpgradeChoice(UpgradeChoice choice, {int? targetGroup}) {
    if (choice.isEvolution && choice.replacesWeaponId != null) {
      evolveWeapon(
        baseWeaponId: choice.replacesWeaponId!,
        evolvedWeaponId: choice.itemId,
      );
      return;
    }
    if (choice.isPassive) {
      equipOrUpgradePassive(choice.itemId, targetGroup: targetGroup);
    } else {
      equipOrUpgradeWeapon(choice.itemId, targetGroup: targetGroup);
    }
  }

  void _syncSessionLoadout() {
    final groupCount = unlockedGroupCount;
    final groups = List<List<EquippedSlotInfo>>.generate(
      groupCount,
      (_) => <EquippedSlotInfo>[],
    );
    final activeWeapons = <EquippedSlotInfo>[];
    final activePassives = <EquippedSlotInfo>[];

    _weaponLevels.forEach((id, lvl) {
      final def = resolveWeaponDefinition(id);
      if (def != null) {
        final gIdx = (_itemGroupIndex[id] ?? 0).clamp(0, groupCount - 1);
        final info = EquippedSlotInfo(
          id: def.id,
          name: def.name,
          iconAsset: def.iconAsset,
          level: lvl,
          maxLevel: def.maxLevel,
          isEvolved: def.isEvolved,
          isPassive: false,
          groupIndex: gIdx,
        );
        groups[gIdx].add(info);
        if (gIdx == _activeGroupIndex) {
          activeWeapons.add(info);
        }
      }
    });

    _passiveLevels.forEach((id, lvl) {
      final def = resolvePassiveDefinition(id);
      final gIdx = (_itemGroupIndex[id] ?? 0).clamp(0, groupCount - 1);
      final info = EquippedSlotInfo(
        id: id,
        name: def?.name ?? id,
        iconAsset: def?.iconAsset ?? AssetPaths.weaponOrPassiveIcon(id),
        level: lvl,
        maxLevel: def?.maxLevel ?? 5,
        isPassive: true,
        groupIndex: gIdx,
      );
      groups[gIdx].add(info);
      if (gIdx == _activeGroupIndex) {
        activePassives.add(info);
      }
    });

    game.sessionState.setEquippedLoadout(
      weapons: activeWeapons,
      passives: activePassives,
      activeGroupIndex: _activeGroupIndex,
      groups: groups,
    );
  }

  // ---------------------------------------------------------------------------
  // Auto-Attack / Auto-Aim Tick
  // ---------------------------------------------------------------------------

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing) {
      return;
    }
    final player = game.playerComponent;
    if (player == null || player.isDead) {
      return;
    }

    if (_activeLassos.isNotEmpty ||
        _activeHellfireChains.isNotEmpty ||
        _activeHoverboards.isNotEmpty) {
      _refreshActiveLassoStats();
    }

    _activeTurrets.removeWhere((t) => !t.isMounted || t.isRemoving);

    for (final entry in _weaponLevels.entries.toList(growable: false)) {
      final weaponId = entry.key;
      if (_itemGroupIndex[weaponId] != _activeGroupIndex) {
        continue;
      }
      final level = entry.value;
      final def = resolveWeaponDefinition(weaponId);
      if (def == null ||
          def.trajectory == WeaponTrajectoryType.orbital ||
          def.trajectory == WeaponTrajectoryType.hoverboardAura) {
        continue;
      }

      final remaining = (_cooldownTimers[weaponId] ?? 0.0) - dt;
      if (remaining > 0.0) {
        _cooldownTimers[weaponId] = remaining;
        continue;
      }

      final fired = _tryFireWeapon(def, level);
      if (fired) {
        final baseCooldown = def.statsForLevel(level).cooldown;
        final cdrFactor = 1.0 - cooldownReduction;
        final fireRate = max(0.25, player.effectiveFireRateMultiplier);
        final effectiveCd = max(0.08, (baseCooldown * cdrFactor) / fireRate);
        _cooldownTimers[weaponId] = effectiveCd;
        player.notifyWeaponFired(def, level, _lastVolleyAim);
      } else {
        _cooldownTimers[weaponId] = 0.08;
      }
    }
  }

  void _syncOrbitalWeapons() {
    _syncSingleOrbitalGroup(
      weaponId: WeaponDefinition.idLazoGiratorio,
      list: _activeLassos,
      isHellfireChain: false,
    );
    _syncSingleOrbitalGroup(
      weaponId: WeaponDefinition.idCadenaDeFuego,
      list: _activeHellfireChains,
      isHellfireChain: true,
    );
    _syncHoverboardGroup();
    _refreshActiveLassoStats();
  }

  void _syncHoverboardGroup() {
    final level = _activeWeaponLevel(WeaponDefinition.idPatinetaFlotante);
    if (level <= 0) {
      for (final board in _activeHoverboards) {
        board.recycleToPool();
      }
      _activeHoverboards.clear();
      return;
    }

    final def = resolveWeaponDefinition(WeaponDefinition.idPatinetaFlotante);
    if (def == null) {
      return;
    }
    final stats = def.statsForLevel(level);
    final desiredCount = stats.projectileCount + extraProjectilesBonus;

    while (_activeHoverboards.length > desiredCount) {
      _activeHoverboards.removeLast().recycleToPool();
    }
    while (_activeHoverboards.length < desiredCount) {
      final board = HoverboardOrbitalComponent.acquire(
        game: game,
        orbitIndex: _activeHoverboards.length,
        totalOrbits: desiredCount,
      );
      _activeHoverboards.add(board);
    }
    for (var i = 0; i < _activeHoverboards.length; i++) {
      _activeHoverboards[i].orbitIndex = i;
      _activeHoverboards[i].totalOrbits = desiredCount;
    }
  }

  void _syncSingleOrbitalGroup({
    required String weaponId,
    required List<SpinningLassoComponent> list,
    required bool isHellfireChain,
  }) {
    final level = _activeWeaponLevel(weaponId);
    if (level <= 0) {
      for (final item in list) {
        item.removeFromParent();
      }
      list.clear();
      return;
    }

    final def = resolveWeaponDefinition(weaponId);
    if (def == null) {
      return;
    }
    final stats = def.statsForLevel(level);
    final desiredCount = stats.projectileCount + extraProjectilesBonus;

    while (list.length > desiredCount) {
      list.removeLast().removeFromParent();
    }
    while (list.length < desiredCount) {
      final orbital = SpinningLassoComponent(
        orbitIndex: list.length,
        totalOrbits: desiredCount,
        isHellfireChain: isHellfireChain,
      )..game = game;
      list.add(orbital);
      game.world.add(orbital);
    }
    for (var i = 0; i < list.length; i++) {
      list[i].orbitIndex = i;
      list[i].totalOrbits = desiredCount;
    }
  }

  void _refreshActiveLassoStats() {
    _refreshOrbitalGroupStats(
      weaponId: WeaponDefinition.idLazoGiratorio,
      list: _activeLassos,
      isHellfireChain: false,
    );
    _refreshOrbitalGroupStats(
      weaponId: WeaponDefinition.idCadenaDeFuego,
      list: _activeHellfireChains,
      isHellfireChain: true,
    );
    _refreshHoverboardStats();
  }

  void _refreshHoverboardStats() {
    if (_activeHoverboards.isEmpty) {
      return;
    }
    final level = _weaponLevels[WeaponDefinition.idPatinetaFlotante] ?? 0;
    final def = resolveWeaponDefinition(WeaponDefinition.idPatinetaFlotante);
    if (level <= 0 || def == null) {
      return;
    }
    final stats = def.statsForLevel(level);
    final player = game.playerComponent;
    final dmgMult = player?.effectiveDamageMultiplier ?? 1.0;
    final fireRate = player?.effectiveFireRateMultiplier ?? 1.0;
    final orbitR = stats.areaRadius * areaMultiplier;
    final angVel =
        (stats.projectileSpeed / max(45.0, orbitR)) * (0.85 + 0.15 * fireRate);
    final hitCd = max(
      0.36,
      (stats.cooldown * (1.0 - cooldownReduction)) / max(0.5, fireRate),
    );
    final effectiveDmg = stats.damage * dmgMult;

    for (final board in _activeHoverboards) {
      board.damage = effectiveDmg;
      board.orbitRadius = orbitR;
      board.angularSpeed = angVel;
      board.hitCooldown = hitCd;
    }
  }

  void _refreshOrbitalGroupStats({
    required String weaponId,
    required List<SpinningLassoComponent> list,
    required bool isHellfireChain,
  }) {
    if (list.isEmpty) {
      return;
    }
    final level = _weaponLevels[weaponId] ?? 0;
    final def = resolveWeaponDefinition(weaponId);
    if (level <= 0 || def == null) {
      return;
    }

    final stats = def.statsForLevel(level);
    final player = game.playerComponent;
    final dmgMult = player?.effectiveDamageMultiplier ?? 1.0;
    final fireRate = player?.effectiveFireRateMultiplier ?? 1.0;
    final orbitR = stats.areaRadius * areaMultiplier;
    final angVel =
        (stats.projectileSpeed / max(45.0, orbitR)) * (0.85 + 0.15 * fireRate);
    final hitCd = max(
      isHellfireChain ? 0.48 : 0.52,
      (stats.cooldown * (1.0 - cooldownReduction)) / max(0.5, fireRate),
    );
    final effectiveDmg = stats.damage * dmgMult;
    final chainBurnDps = isHellfireChain
        ? (effectiveDmg * 0.48) * burnDamageMultiplier
        : 0.0;

    for (final orbital in list) {
      orbital.damage = effectiveDmg;
      orbital.burnDps = chainBurnDps;
      orbital.orbitRadius = orbitR;
      orbital.angularSpeed = angVel;
      orbital.hitCooldown = hitCd;
    }
  }

  bool _tryFireWeapon(WeaponDefinition def, int level) {
    final player = game.playerComponent;
    if (player == null) {
      return false;
    }

    final stats = def.statsForLevel(level);
    final dmgMult = player.effectiveDamageMultiplier;
    final baseDamage = stats.damage * dmgMult;
    final totalProjectiles = stats.projectileCount + extraProjectilesBonus;
    final origin = player.position;

    switch (def.trajectory) {
      case WeaponTrajectoryType.orbital:
        return true;

      case WeaponTrajectoryType.linear:
      case WeaponTrajectoryType.piercing:
        final nearest = findNearestEnemy(origin, maxRange: autoAimMaxRange);
        if (nearest == null) {
          return false;
        }
        _aimScratch
          ..setFrom(nearest.position)
          ..sub(origin);
        if (_aimScratch.length2 < 0.001) {
          _aimScratch.setFrom(player.facingDirection);
        } else {
          _aimScratch.normalize();
        }
        _lastVolleyAim.setFrom(_aimScratch);

        final isPiercingSniper =
            def.trajectory == WeaponTrajectoryType.piercing;
        final isColossalRevolver = def.id == WeaponDefinition.idRevolverColosal;
        final isDualRevolver = def.id == WeaponDefinition.idDobleRevolver;
        final baseAngle = atan2(_aimScratch.y, _aimScratch.x);
        final fanStepRad = isDualRevolver ? 0.08 : 0.13;
        final perpX = -_aimScratch.y;
        final perpY = _aimScratch.x;

        for (var i = 0; i < totalProjectiles; i++) {
          final centeredOffset =
              (i - (totalProjectiles - 1) * 0.5) * fanStepRad;
          final shotAngle = baseAngle + centeredOffset;
          _spreadDirScratch.setValues(cos(shotAngle), sin(shotAngle));

          if (isDualRevolver) {
            final handSign = i.isEven ? -1.0 : 1.0;
            _muzzleOriginScratch.setValues(
              origin.x + perpX * 9.0 * handSign,
              origin.y + perpY * 9.0 * handSign,
            );
          } else {
            _muzzleOriginScratch.setFrom(origin);
          }

          final roll = game.rollCriticalDamage(baseDamage);

          game.spawnBallisticProjectile(
            origin: _muzzleOriginScratch,
            direction: _spreadDirScratch,
            speed: stats.projectileSpeed,
            damage: roll.$1,
            isCritical: roll.$2,
            spriteAsset: def.projectileAsset,
            hitboxRadius: stats.areaRadius,
            maxDuration: stats.duration * durationMultiplier,
            pierceCount: stats.pierceCount,
            knockbackStrength: isColossalRevolver
                ? 245.0
                : (isPiercingSniper ? 185.0 : 110.0),
            piercingArchetype: isPiercingSniper,
          );
        }

        game.juiceManager.emitGunSmoke(
          origin,
          _aimScratch,
          heavy: isPiercingSniper || isDualRevolver,
        );
        return true;

      case WeaponTrajectoryType.tongueWhip:
        final reach = max(145.0, stats.areaRadius * areaMultiplier);
        final candidates = _collectNearbyEnemies(
          origin,
          maxCount: max(4, totalProjectiles),
          maxRange: reach + 42.0,
        );
        if (candidates.isEmpty) {
          return false;
        }

        for (var i = 0; i < totalProjectiles; i++) {
          final targetEnemy = candidates[i % candidates.length];
          _aimScratch
            ..setFrom(targetEnemy.position)
            ..sub(origin);
          final dist = _aimScratch.length;
          if (dist > 0.01) {
            _aimScratch.scale(1.0 / dist);
          } else {
            _aimScratch.setFrom(player.facingDirection);
          }
          final tipDist = min(reach, max(76.0, dist + 14.0));
          _targetScratch.setValues(
            origin.x + _aimScratch.x * tipDist,
            origin.y + _aimScratch.y * tipDist,
          );

          final roll = game.rollCriticalDamage(baseDamage);
          ChameleonTongueWhipComponent.spawn(
            game: game,
            tipTarget: _targetScratch,
            damage: roll.$1,
            isCritical: roll.$2,
            maxPierce: stats.pierceCount,
            magnetRadius: 118.0 * areaMultiplier,
          );
        }
        return true;

      case WeaponTrajectoryType.explosiveRocket:
        final nearest = findNearestEnemy(origin, maxRange: autoAimMaxRange);
        if (nearest == null) {
          return false;
        }
        _aimScratch
          ..setFrom(nearest.position)
          ..sub(origin);
        if (_aimScratch.length2 < 0.001) {
          _aimScratch.setFrom(player.facingDirection);
        } else {
          _aimScratch.normalize();
        }
        _lastVolleyAim.setFrom(_aimScratch);

        final baseAngle = atan2(_aimScratch.y, _aimScratch.x);
        final blastRadius = stats.areaRadius * areaMultiplier;
        final burnDps = (baseDamage * 0.35) * burnDamageMultiplier;

        for (var i = 0; i < totalProjectiles; i++) {
          final spread = (i - (totalProjectiles - 1) * 0.5) * 0.16;
          final shotAngle = baseAngle + spread;
          _spreadDirScratch.setValues(cos(shotAngle), sin(shotAngle));
          final roll = game.rollCriticalDamage(baseDamage);

          final proj = game.projectilePool.acquire(mountTo: game.world);
          proj.configureExplosiveRocket(
            origin: origin,
            direction: _spreadDirScratch,
            speed: stats.projectileSpeed,
            damage: roll.$1,
            isCritical: roll.$2,
            spriteAsset: def.projectileAsset,
            blastRadius: blastRadius,
            maxDuration: stats.duration * durationMultiplier,
            burnDps: (_passiveLevels[PassiveDefinition.idCerillos] ?? 0) > 0
                ? burnDps
                : 0.0,
          );
        }
        game.juiceManager.emitGunSmoke(origin, _aimScratch, heavy: true);
        return true;

      case WeaponTrajectoryType.parabolicAoE:
        final isIncendiary =
            def.id == WeaponDefinition.idBotellaTequila ||
            def.id == WeaponDefinition.idCoctelMolotov;
        final payloadKind = isIncendiary
            ? ParabolicPayloadKind.incendiaryPuddle
            : ParabolicPayloadKind.dynamiteExplosion;
        final effectiveArea = stats.areaRadius * areaMultiplier;
        final effectiveDamage = isIncendiary
            ? baseDamage * burnDamageMultiplier
            : baseDamage;
        final burnDps = (effectiveDamage * 0.42) * burnDamageMultiplier;

        final candidates = _collectNearbyEnemies(origin, maxCount: 8);
        for (var i = 0; i < totalProjectiles; i++) {
          if (candidates.isNotEmpty) {
            final targetEnemy = candidates[i % candidates.length];
            final jitterAngle = _rng.nextDouble() * pi * 2.0;
            final jitterDist = i == 0 ? 0.0 : (18.0 + _rng.nextDouble() * 34.0);
            _targetScratch.setValues(
              targetEnemy.position.x + cos(jitterAngle) * jitterDist,
              targetEnemy.position.y + sin(jitterAngle) * jitterDist,
            );
          } else {
            final angle =
                (pi * 2.0 * i / max(1, totalProjectiles)) +
                _rng.nextDouble() * 0.5;
            final dist = 120.0 + _rng.nextDouble() * 95.0;
            _targetScratch.setValues(
              origin.x + cos(angle) * dist,
              origin.y + sin(angle) * dist,
            );
          }

          final dist = origin.distanceTo(_targetScratch);
          final flightSecs = (dist / max(180.0, stats.projectileSpeed)).clamp(
            0.34,
            0.88,
          );
          final roll = game.rollCriticalDamage(effectiveDamage);

          final proj = game.projectilePool.acquire(mountTo: game.world);
          proj.configureParabolicAoE(
            origin: origin,
            target: _targetScratch,
            flightDuration: flightSecs,
            damage: roll.$1,
            isCritical: roll.$2,
            spriteAsset: def.projectileAsset,
            areaRadius: effectiveArea,
            payloadKind: payloadKind,
            puddleDuration: stats.duration * durationMultiplier,
            burnDps: burnDps,
            isEvolved: def.isEvolved,
          );
        }
        return true;

      case WeaponTrajectoryType.boomerangChain:
        final nearest = findNearestEnemy(origin, maxRange: autoAimMaxRange);
        if (nearest != null) {
          _aimScratch
            ..setFrom(nearest.position)
            ..sub(origin);
        } else {
          _aimScratch.setFrom(player.facingDirection);
        }
        if (_aimScratch.length2 < 0.001) {
          _aimScratch.setValues(1.0, 0.0);
        } else {
          _aimScratch.normalize();
        }

        final baseAngle = atan2(_aimScratch.y, _aimScratch.x);
        final isMagnetic = def.id == WeaponDefinition.idHerraduraMagnetica;

        for (var i = 0; i < totalProjectiles; i++) {
          final spread = (i - (totalProjectiles - 1) * 0.5) * 0.28;
          final a = baseAngle + spread;
          _spreadDirScratch.setValues(cos(a), sin(a));
          final roll = game.rollCriticalDamage(baseDamage);

          final proj = game.projectilePool.acquire(mountTo: game.world);
          proj.configureBoomerang(
            origin: origin,
            direction: _spreadDirScratch,
            speed: stats.projectileSpeed,
            damage: roll.$1,
            isCritical: roll.$2,
            spriteAsset: def.projectileAsset,
            hitboxRadius: stats.areaRadius,
            maxDuration: stats.duration * durationMultiplier,
            bounceCount: stats.bounceCount,
            isMagneticEvolution: isMagnetic,
          );
        }
        return true;

      case WeaponTrajectoryType.turretDeploy:
        final isGatling = def.id == WeaponDefinition.idCactusGatling;
        final nearest = findNearestEnemy(origin, maxRange: 500.0);
        if (nearest != null) {
          _aimScratch
            ..setFrom(nearest.position)
            ..sub(origin);
          if (_aimScratch.length2 > 1.0) {
            _aimScratch.normalize();
          } else {
            _aimScratch.setValues(1.0, 0.0);
          }
          _targetScratch.setValues(
            origin.x + _aimScratch.x * 68.0,
            origin.y + _aimScratch.y * 68.0,
          );
        } else {
          final a = _rng.nextDouble() * pi * 2.0;
          _targetScratch.setValues(
            origin.x + cos(a) * 58.0,
            origin.y + sin(a) * 58.0,
          );
        }

        while (_activeTurrets.length >= maxDeployedTurrets) {
          _activeTurrets.removeAt(0).removeFromParent();
        }

        final turret = CactusTurretComponent(
          worldPosition: _targetScratch,
          spineDamage: baseDamage,
          spinesPerVolley: totalProjectiles,
          spineSpeed: stats.projectileSpeed,
          spinePierce: stats.pierceCount,
          lifetime: stats.duration * durationMultiplier,
          isGatling: isGatling,
        )..game = game;
        _activeTurrets.add(turret);
        game.world.add(turret);
        return true;

      case WeaponTrajectoryType.shotgunCone:
        final nearest = findNearestEnemy(origin, maxRange: autoAimMaxRange);
        if (nearest == null) {
          return false;
        }
        _aimScratch
          ..setFrom(nearest.position)
          ..sub(origin);
        if (_aimScratch.length2 < 0.001) {
          _aimScratch.setFrom(player.facingDirection);
        } else {
          _aimScratch.normalize();
        }
        _lastVolleyAim.setFrom(_aimScratch);

        final isFanShotgun = def.id == WeaponDefinition.idEscopetaAbanico;
        final isSawedOff = def.id == WeaponDefinition.idEscopetaRecortada;
        final isSpinningWinchester =
            def.id == WeaponDefinition.idWinchesterGiratorio;
        final coneArc = isFanShotgun ? 0.96 : 0.62;
        final knockback = isSawedOff
            ? 260.0
            : (isSpinningWinchester ? 210.0 : 175.0);
        final tint = isFanShotgun ? const Color(0x8CFF4FA3) : null;
        final baseAngle = atan2(_aimScratch.y, _aimScratch.x);
        final step = totalProjectiles <= 1
            ? 0.0
            : coneArc / (totalProjectiles - 1);

        for (var i = 0; i < totalProjectiles; i++) {
          final double shotAngle;
          if (isSpinningWinchester && totalProjectiles > 1) {
            // Shot 0 locks onto primary target; extra shots spin radially across all angles!
            shotAngle = baseAngle + (pi * 2.0 * i) / totalProjectiles;
          } else {
            final offset = totalProjectiles <= 1
                ? 0.0
                : -coneArc * 0.5 + (i * step);
            shotAngle = baseAngle + offset;
          }
          _spreadDirScratch.setValues(cos(shotAngle), sin(shotAngle));
          final roll = game.rollCriticalDamage(baseDamage);

          game.spawnBallisticProjectile(
            origin: origin,
            direction: _spreadDirScratch,
            speed: stats.projectileSpeed,
            damage: roll.$1,
            isCritical: roll.$2,
            spriteAsset: def.projectileAsset,
            hitboxRadius: stats.areaRadius,
            maxDuration: stats.duration * durationMultiplier,
            pierceCount: stats.pierceCount,
            knockbackStrength: knockback,
            piercingArchetype: stats.pierceCount > 1,
            tintColor: tint,
          );
        }
        game.juiceManager.emitGunSmoke(origin, _aimScratch, heavy: true);
        return true;

      case WeaponTrajectoryType.sonicNova:
        final novaRadius = stats.areaRadius * areaMultiplier;
        final nearest = findNearestEnemy(
          origin,
          maxRange: max(novaRadius + 160.0, 420.0),
        );
        if (nearest == null) {
          return false;
        }
        _lastVolleyAim.setFrom(player.facingDirection);
        final waveDur = max(0.26, stats.duration * durationMultiplier);

        for (var i = 0; i < totalProjectiles; i++) {
          final roll = game.rollCriticalDamage(baseDamage);
          SonicNovaWaveComponent.spawn(
            game: game,
            origin: origin,
            maxRadius: novaRadius * (1.0 + i * 0.08),
            duration: waveDur,
            damage: roll.$1,
            isCritical: roll.$2,
            delaySeconds: i * 0.11,
            knockbackStrength: 220.0,
          );
        }
        return true;

      case WeaponTrajectoryType.recoilPistols:
        final nearest = findNearestEnemy(origin, maxRange: autoAimMaxRange);
        if (nearest == null) {
          return false;
        }
        _aimScratch
          ..setFrom(nearest.position)
          ..sub(origin);
        if (_aimScratch.length2 < 0.001) {
          _aimScratch.setFrom(player.facingDirection);
        } else {
          _aimScratch.normalize();
        }
        _lastVolleyAim.setFrom(_aimScratch);

        final baseAngle = atan2(_aimScratch.y, _aimScratch.x);
        final perpX = -_aimScratch.y;
        final perpY = _aimScratch.x;

        for (var i = 0; i < totalProjectiles; i++) {
          final spread = (i - (totalProjectiles - 1) * 0.5) * 0.12;
          final a = baseAngle + spread;
          _spreadDirScratch.setValues(cos(a), sin(a));
          final side = i.isEven ? -1.0 : 1.0;
          _muzzleOriginScratch.setValues(
            origin.x + perpX * 8.5 * side,
            origin.y + perpY * 8.5 * side,
          );
          final roll = game.rollCriticalDamage(baseDamage);

          game.spawnBallisticProjectile(
            origin: _muzzleOriginScratch,
            direction: _spreadDirScratch,
            speed: stats.projectileSpeed,
            damage: roll.$1,
            isCritical: roll.$2,
            spriteAsset: def.projectileAsset,
            hitboxRadius: stats.areaRadius,
            maxDuration: stats.duration * durationMultiplier,
            pierceCount: stats.pierceCount,
            knockbackStrength: 185.0,
            piercingArchetype: stats.pierceCount > 1,
          );
        }

        // Push Sam Bigotes backward ~14px from black-powder recoil!
        player.position.x -= _aimScratch.x * 14.0;
        player.position.y -= _aimScratch.y * 14.0;
        game.juiceManager.emitGunSmoke(origin, _aimScratch, heavy: true);
        return true;

      case WeaponTrajectoryType.burstLine:
        final nearest = findNearestEnemy(origin, maxRange: autoAimMaxRange);
        if (nearest == null) {
          return false;
        }
        _aimScratch
          ..setFrom(nearest.position)
          ..sub(origin);
        if (_aimScratch.length2 < 0.001) {
          _aimScratch.setFrom(player.facingDirection);
        } else {
          _aimScratch.normalize();
        }
        _lastVolleyAim.setFrom(_aimScratch);

        final perpX = -_aimScratch.y;
        final perpY = _aimScratch.x;
        final isTwinStream =
            def.id == WeaponDefinition.idDobleDerringer ||
            def.id == WeaponDefinition.idDobleCarrilleraCarabina;
        final spacingPx = 18.0;
        final baseDur = stats.duration * durationMultiplier;
        final safeSpeed = max(220.0, stats.projectileSpeed);

        for (var i = 0; i < totalProjectiles; i++) {
          final lateral = isTwinStream ? (i.isEven ? -5.0 : 5.0) : 0.0;
          final backStep = i * spacingPx;
          _muzzleOriginScratch.setValues(
            origin.x - _aimScratch.x * backStep + perpX * lateral,
            origin.y - _aimScratch.y * backStep + perpY * lateral,
          );
          final roll = game.rollCriticalDamage(baseDamage);

          game.spawnBallisticProjectile(
            origin: _muzzleOriginScratch,
            direction: _aimScratch,
            speed: safeSpeed,
            damage: roll.$1,
            isCritical: roll.$2,
            spriteAsset: def.projectileAsset,
            hitboxRadius: stats.areaRadius,
            maxDuration: baseDur + (backStep / safeSpeed),
            pierceCount: stats.pierceCount,
            knockbackStrength: 115.0,
            piercingArchetype: stats.pierceCount > 1,
          );
        }
        game.juiceManager.emitGunSmoke(origin, _aimScratch, heavy: false);
        return true;

      case WeaponTrajectoryType.flashbangAoE:
        final effectiveArea = stats.areaRadius * areaMultiplier;
        final candidates = _collectNearbyEnemies(origin, maxCount: 8);
        if (candidates.isEmpty) {
          return false;
        }
        _aimScratch
          ..setFrom(candidates.first.position)
          ..sub(origin);
        if (_aimScratch.length2 < 0.001) {
          _aimScratch.setFrom(player.facingDirection);
        } else {
          _aimScratch.normalize();
        }
        _lastVolleyAim.setFrom(_aimScratch);

        for (var i = 0; i < totalProjectiles; i++) {
          final targetEnemy = candidates[i % candidates.length];
          final jitterAngle = _rng.nextDouble() * pi * 2.0;
          final jitterDist = i == 0 ? 0.0 : (16.0 + _rng.nextDouble() * 28.0);
          _targetScratch.setValues(
            targetEnemy.position.x + cos(jitterAngle) * jitterDist,
            targetEnemy.position.y + sin(jitterAngle) * jitterDist,
          );

          final dist = origin.distanceTo(_targetScratch);
          final flightSecs = (dist / max(220.0, stats.projectileSpeed)).clamp(
            0.28,
            0.72,
          );
          final roll = game.rollCriticalDamage(baseDamage);

          final proj = game.projectilePool.acquire(mountTo: game.world);
          proj.configureParabolicAoE(
            origin: origin,
            target: _targetScratch,
            flightDuration: flightSecs,
            damage: roll.$1,
            isCritical: roll.$2,
            spriteAsset: def.projectileAsset,
            areaRadius: effectiveArea,
            payloadKind: ParabolicPayloadKind.flashbangStun,
            stunDuration: 1.5,
          );
        }
        return true;

      case WeaponTrajectoryType.meleeClaws:
        final slashRadius = stats.areaRadius * areaMultiplier;
        final nearest = findNearestEnemy(
          origin,
          maxRange: max(slashRadius + 95.0, 260.0),
        );
        if (nearest == null) {
          return false;
        }
        _aimScratch
          ..setFrom(nearest.position)
          ..sub(origin);
        if (_aimScratch.length2 < 0.001) {
          _aimScratch.setFrom(player.facingDirection);
        } else {
          _aimScratch.normalize();
        }
        _lastVolleyAim.setFrom(_aimScratch);

        final baseAngle = atan2(_aimScratch.y, _aimScratch.x);
        for (var i = 0; i < totalProjectiles; i++) {
          final arcAngle = baseAngle + (i.isEven ? 0.0 : (i == 1 ? 0.55 : -0.55));
          _spreadDirScratch.setValues(cos(arcAngle), sin(arcAngle));
          final roll = game.rollCriticalDamage(baseDamage);
          MeleeClawSlashComponent.spawn(
            game: game,
            origin: origin,
            direction: _spreadDirScratch,
            radius: slashRadius,
            damage: roll.$1,
            isCritical: roll.$2,
            delaySeconds: i * 0.07,
          );
        }
        return true;

      case WeaponTrajectoryType.rapierWhip:
        final reach = max(130.0, stats.areaRadius * areaMultiplier);
        final candidates = _collectNearbyEnemies(
          origin,
          maxCount: max(4, totalProjectiles),
          maxRange: reach + 56.0,
        );
        if (candidates.isEmpty) {
          return false;
        }

        for (var i = 0; i < totalProjectiles; i++) {
          final targetEnemy = candidates[i % candidates.length];
          _aimScratch
            ..setFrom(targetEnemy.position)
            ..sub(origin);
          final dist = _aimScratch.length;
          if (dist > 0.01) {
            _aimScratch.scale(1.0 / dist);
          } else {
            _aimScratch.setFrom(player.facingDirection);
          }
          if (i == 0) {
            _lastVolleyAim.setFrom(_aimScratch);
          }
          final tipDist = min(reach, max(78.0, dist + 18.0));
          _targetScratch.setValues(
            origin.x + _aimScratch.x * tipDist,
            origin.y + _aimScratch.y * tipDist,
          );

          final roll = game.rollCriticalDamage(baseDamage);
          RapierWhipStrikeComponent.spawn(
            game: game,
            tipTarget: _targetScratch,
            damage: roll.$1,
            isCritical: roll.$2,
            maxPierce: stats.pierceCount,
            delaySeconds: i * 0.06,
          );
        }
        return true;

      case WeaponTrajectoryType.hoverboardAura:
        return true;

      case WeaponTrajectoryType.trickCoinRicochet:
        final nearest = findNearestEnemy(origin, maxRange: autoAimMaxRange);
        if (nearest == null && TrickCoinTargetComponent.activeCoins.isEmpty) {
          return false;
        }

        // Ensure at least one spinning trick coin is active for the ricochet shot!
        if (TrickCoinTargetComponent.activeCoins.isEmpty && nearest != null) {
          _aimScratch
            ..setFrom(nearest.position)
            ..sub(origin);
          if (_aimScratch.length2 > 1.0) {
            _aimScratch.normalize();
          } else {
            _aimScratch.setValues(1.0, 0.0);
          }
          _targetScratch.setValues(
            origin.x + _aimScratch.x * 96.0,
            origin.y + _aimScratch.y * 96.0,
          );
          TrickCoinTargetComponent.spawn(
            game: game,
            startOrigin: origin,
            targetPosition: _targetScratch,
            lifetime: 4.5,
          );
        }

        final coins = TrickCoinTargetComponent.activeCoins;
        for (var i = 0; i < totalProjectiles; i++) {
          if (i < coins.length && coins[i].isCoinLive) {
            _aimScratch
              ..setFrom(coins[i].position)
              ..sub(origin);
          } else if (nearest != null) {
            _aimScratch
              ..setFrom(nearest.position)
              ..sub(origin);
          } else {
            _aimScratch.setFrom(player.facingDirection);
          }

          if (_aimScratch.length2 < 0.001) {
            _aimScratch.setValues(1.0, 0.0);
          } else {
            _aimScratch.normalize();
          }
          if (i == 0) {
            _lastVolleyAim.setFrom(_aimScratch);
          }

          final roll = game.rollCriticalDamage(baseDamage);
          game.spawnBallisticProjectile(
            origin: origin,
            direction: _aimScratch,
            speed: stats.projectileSpeed,
            damage: roll.$1,
            isCritical: roll.$2,
            spriteAsset: def.projectileAsset,
            hitboxRadius: stats.areaRadius,
            maxDuration: stats.duration * durationMultiplier,
            pierceCount: stats.pierceCount,
            knockbackStrength: 150.0,
            piercingArchetype: stats.pierceCount > 1,
          );
        }
        game.juiceManager.emitGunSmoke(origin, _lastVolleyAim, heavy: false);
        return true;

      case WeaponTrajectoryType.homingPhantom:
        final nearest = findNearestEnemy(origin, maxRange: autoAimMaxRange);
        if (nearest == null) {
          return false;
        }
        _aimScratch
          ..setFrom(nearest.position)
          ..sub(origin);
        if (_aimScratch.length2 < 0.001) {
          _aimScratch.setFrom(player.facingDirection);
        } else {
          _aimScratch.normalize();
        }
        _lastVolleyAim.setFrom(_aimScratch);

        final baseAngle = atan2(_aimScratch.y, _aimScratch.x);
        for (var i = 0; i < totalProjectiles; i++) {
          final spread = (i - (totalProjectiles - 1) * 0.5) * 0.24;
          final shotAngle = baseAngle + spread;
          _spreadDirScratch.setValues(cos(shotAngle), sin(shotAngle));
          final roll = game.rollCriticalDamage(baseDamage);

          game.spawnBallisticProjectile(
            origin: origin,
            direction: _spreadDirScratch,
            speed: stats.projectileSpeed,
            damage: roll.$1,
            isCritical: roll.$2,
            spriteAsset: def.projectileAsset,
            hitboxRadius: stats.areaRadius,
            maxDuration: stats.duration * durationMultiplier,
            pierceCount: stats.pierceCount,
            knockbackStrength: 120.0,
            piercingArchetype: stats.pierceCount > 1,
            homing: true,
          );
        }
        game.juiceManager.emitGunSmoke(origin, _aimScratch, heavy: false);
        return true;

      case WeaponTrajectoryType.galacticKickGun:
        final nearest = findNearestEnemy(origin, maxRange: autoAimMaxRange);
        if (nearest == null) {
          return false;
        }
        _aimScratch
          ..setFrom(nearest.position)
          ..sub(origin);
        if (_aimScratch.length2 < 0.001) {
          _aimScratch.setFrom(player.facingDirection);
        } else {
          _aimScratch.normalize();
        }
        _lastVolleyAim.setFrom(_aimScratch);

        // 1. Fire galactic plasma bolts along aim fan.
        final baseAngle = atan2(_aimScratch.y, _aimScratch.x);
        for (var i = 0; i < totalProjectiles; i++) {
          final spread = (i - (totalProjectiles - 1) * 0.5) * 0.14;
          final shotAngle = baseAngle + spread;
          _spreadDirScratch.setValues(cos(shotAngle), sin(shotAngle));
          final roll = game.rollCriticalDamage(baseDamage);

          game.spawnBallisticProjectile(
            origin: origin,
            direction: _spreadDirScratch,
            speed: stats.projectileSpeed,
            damage: roll.$1,
            isCritical: roll.$2,
            spriteAsset: def.projectileAsset,
            hitboxRadius: 14.0,
            maxDuration: stats.duration * durationMultiplier,
            pierceCount: stats.pierceCount,
            knockbackStrength: 145.0,
            piercingArchetype: stats.pierceCount > 1,
          );
        }

        // 2. Unleash close-range roundhouse kick shockwave around Espike!
        final kickRadius = max(84.0, stats.areaRadius * areaMultiplier);
        final kickRoll = game.rollCriticalDamage(baseDamage * 1.15);
        GalacticKickWaveComponent.spawn(
          game: game,
          origin: origin,
          direction: _aimScratch,
          radius: kickRadius,
          damage: kickRoll.$1,
          isCritical: kickRoll.$2,
        );
        game.juiceManager.emitGunSmoke(origin, _aimScratch, heavy: false);
        return true;
    }
  }

  /// Finds the priority duel target (if alive & within [maxRange]) or the
  /// nearest living [EnemyComponent] within [maxRange] of [origin].
  EnemyComponent? findNearestEnemy(
    Vector2 origin, {
    double maxRange = autoAimMaxRange,
  }) {
    final priority = game.playerComponent?.priorityTarget;
    if (priority != null && priority.isAlive) {
      final pdx = priority.position.x - origin.x;
      final pdy = priority.position.y - origin.y;
      if (pdx * pdx + pdy * pdy <= maxRange * maxRange) {
        return priority;
      }
    }

    EnemyComponent? closest;
    var bestDistSq = maxRange * maxRange;
    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive) {
        continue;
      }
      final dx = enemy.position.x - origin.x;
      final dy = enemy.position.y - origin.y;
      final d2 = dx * dx + dy * dy;
      if (d2 < bestDistSq) {
        bestDistSq = d2;
        closest = enemy;
      }
    }
    return closest;
  }

  List<EnemyComponent> _collectNearbyEnemies(
    Vector2 origin, {
    required int maxCount,
    double maxRange = 680.0,
  }) {
    final list = <EnemyComponent>[];
    final rangeSq = maxRange * maxRange;
    final priority = game.playerComponent?.priorityTarget;
    if (priority != null && priority.isAlive) {
      final pdx = priority.position.x - origin.x;
      final pdy = priority.position.y - origin.y;
      if (pdx * pdx + pdy * pdy <= rangeSq) {
        list.add(priority);
      }
    }

    for (final enemy in game.enemyPool.activeEntities) {
      if (!enemy.isAlive || identical(enemy, priority)) {
        continue;
      }
      final dx = enemy.position.x - origin.x;
      final dy = enemy.position.y - origin.y;
      if (dx * dx + dy * dy <= rangeSq) {
        list.add(enemy);
        if (list.length >= maxCount) {
          break;
        }
      }
    }
    return list;
  }

  WeaponDefinition? resolveWeaponDefinition(String weaponId) {
    final fromCatalog = game.weaponCatalog.weaponById(weaponId);
    if (fromCatalog != null) {
      return fromCatalog;
    }
    return _fallbackWeapons[weaponId];
  }

  PassiveDefinition? resolvePassiveDefinition(String passiveId) {
    final fromCatalog = game.weaponCatalog.passiveById(passiveId);
    if (fromCatalog != null) {
      return fromCatalog;
    }
    return _fallbackPassives[passiveId];
  }

  /// All non-evolved weapons (starter + combinable base weapons).
  Iterable<WeaponDefinition> get allStandardWeapons {
    if (game.weaponCatalog.weapons.isNotEmpty) {
      return game.weaponCatalog.weapons.where((w) => !w.isEvolved);
    }
    return _fallbackWeapons.values.where((w) => !w.isEvolved);
  }

  /// All 8 passive relics.
  Iterable<PassiveDefinition> get allPassives {
    if (game.weaponCatalog.passives.isNotEmpty) {
      return game.weaponCatalog.passives;
    }
    return _fallbackPassives.values;
  }

  /// All 4 weapon evolution recipes.
  List<EvolutionRecipe> get allEvolutionRecipes {
    if (game.weaponCatalog.evolutions.isNotEmpty) {
      return game.weaponCatalog.evolutions;
    }
    return _fallbackEvolutions;
  }

  static const List<EvolutionRecipe> _fallbackEvolutions = <EvolutionRecipe>[
    EvolutionRecipe(
      evolvedWeaponId: WeaponDefinition.idC4SigloXix,
      baseWeaponId: WeaponDefinition.idDinamita,
      requiredPassiveId: PassiveDefinition.idRelojBolsillo,
      requiredWeaponLevel: 5,
      description: 'Dinamita (Nvl 5) + Reloj de Bolsillo -> C4 del Siglo XIX',
    ),
    EvolutionRecipe(
      evolvedWeaponId: WeaponDefinition.idCoctelMolotov,
      baseWeaponId: WeaponDefinition.idBotellaTequila,
      requiredPassiveId: PassiveDefinition.idCerillos,
      requiredWeaponLevel: 5,
      description: 'Botella de Tequila (Nvl 5) + Cerillos -> Cóctel Molotov',
    ),
    EvolutionRecipe(
      evolvedWeaponId: WeaponDefinition.idHerraduraMagnetica,
      baseWeaponId: WeaponDefinition.idHerraduraSuerte,
      requiredPassiveId: PassiveDefinition.idIman,
      requiredWeaponLevel: 5,
      description:
          'Herradura de la Suerte (Nvl 5) + Imán -> Herradura Magnética',
    ),
    EvolutionRecipe(
      evolvedWeaponId: WeaponDefinition.idCactusGatling,
      baseWeaponId: WeaponDefinition.idCactusMaceta,
      requiredPassiveId: PassiveDefinition.idFertilizante,
      requiredWeaponLevel: 5,
      description: 'Cactus en Maceta (Nvl 5) + Fertilizante -> Cactus Gatling',
    ),
  ];

  static final Map<String, PassiveDefinition> _fallbackPassives =
      <String, PassiveDefinition>{
        PassiveDefinition.idRelojBolsillo: const PassiveDefinition(
          id: PassiveDefinition.idRelojBolsillo,
          name: 'Reloj de Bolsillo',
          subtitle: 'Catalizador de Dinamita',
          description: '-8% tiempo de recarga por nivel.',
          iconAsset: AssetPaths.iconRelojBolsillo,
          statType: PassiveStatType.cooldownReduction,
          maxLevel: 5,
          bonusPerLevel: 0.08,
          secondaryBonusPerLevel: 0.0,
          evolvesWeaponId: WeaponDefinition.idDinamita,
          levelDescriptions: <String>['-8% tiempo de recarga global.'],
        ),
        PassiveDefinition.idCerillos: const PassiveDefinition(
          id: PassiveDefinition.idCerillos,
          name: 'Cerillos',
          subtitle: 'Catalizador de Botella de Tequila',
          description: '+15% daño ígneo y +5% área por nivel.',
          iconAsset: AssetPaths.iconCerillos,
          statType: PassiveStatType.burnDamage,
          maxLevel: 5,
          bonusPerLevel: 0.15,
          secondaryBonusPerLevel: 0.05,
          evolvesWeaponId: WeaponDefinition.idBotellaTequila,
          levelDescriptions: <String>['+15% daño ígneo y +5% área.'],
        ),
        PassiveDefinition.idIman: const PassiveDefinition(
          id: PassiveDefinition.idIman,
          name: 'Imán',
          subtitle: 'Catalizador de Herradura de la Suerte',
          description: '+25% radio magnético por nivel.',
          iconAsset: AssetPaths.iconIman,
          statType: PassiveStatType.magnetRadius,
          maxLevel: 5,
          bonusPerLevel: 0.25,
          secondaryBonusPerLevel: 0.0,
          evolvesWeaponId: WeaponDefinition.idHerraduraSuerte,
          levelDescriptions: <String>['+25% rango magnético de recolección.'],
        ),
        PassiveDefinition.idFertilizante: const PassiveDefinition(
          id: PassiveDefinition.idFertilizante,
          name: 'Fertilizante',
          subtitle: 'Catalizador de Cactus en Maceta',
          description: 'Añade proyectiles extra y duración.',
          iconAsset: AssetPaths.iconFertilizante,
          statType: PassiveStatType.extraProjectiles,
          maxLevel: 5,
          bonusPerLevel: 1.0,
          secondaryBonusPerLevel: 0.10,
          evolvesWeaponId: WeaponDefinition.idCactusMaceta,
          levelDescriptions: <String>['+1 proyectil en ráfagas principales.'],
        ),
        PassiveDefinition.idBotasEspuelas: const PassiveDefinition(
          id: PassiveDefinition.idBotasEspuelas,
          name: 'Botas con Espuelas',
          subtitle: 'Paso ligero en la arena',
          description: '+8% velocidad de movimiento por nivel.',
          iconAsset: AssetPaths.iconBotasEspuelas,
          statType: PassiveStatType.moveSpeed,
          maxLevel: 5,
          bonusPerLevel: 0.08,
          secondaryBonusPerLevel: 0.0,
          levelDescriptions: <String>['+8% velocidad de movimiento.'],
        ),
        PassiveDefinition.idPlacaHierro: const PassiveDefinition(
          id: PassiveDefinition.idPlacaHierro,
          name: 'Placa de Hierro',
          subtitle: 'Blindaje bajo el poncho',
          description: '+20 Vida Máx y +1 Armadura por nivel.',
          iconAsset: AssetPaths.iconPlacaHierro,
          statType: PassiveStatType.maxHpAndArmor,
          maxLevel: 5,
          bonusPerLevel: 20.0,
          secondaryBonusPerLevel: 1.0,
          levelDescriptions: <String>['+20 Vida Máx y +1 Armadura.'],
        ),
        PassiveDefinition.idWhiskyAnejo: const PassiveDefinition(
          id: PassiveDefinition.idWhiskyAnejo,
          name: 'Whisky Añejo',
          subtitle: 'Coraje líquido',
          description: '+10% Daño global y +3% Crítico por nivel.',
          iconAsset: AssetPaths.iconWhiskyAnejo,
          statType: PassiveStatType.damageAndCrit,
          maxLevel: 5,
          bonusPerLevel: 0.10,
          secondaryBonusPerLevel: 0.03,
          levelDescriptions: <String>['+10% Daño global y +3% Crítico.'],
        ),
        PassiveDefinition.idBolsaPepitas: const PassiveDefinition(
          id: PassiveDefinition.idBolsaPepitas,
          name: 'Bolsa de Pepitas',
          subtitle: 'Fiebre del oro portátil',
          description: '+12% Oro y +8% Experiencia por nivel.',
          iconAsset: AssetPaths.iconBolsaPepitas,
          statType: PassiveStatType.goldAndXp,
          maxLevel: 5,
          bonusPerLevel: 0.12,
          secondaryBonusPerLevel: 0.08,
          levelDescriptions: <String>['+12% Oro y +8% Experiencia.'],
        ),
      };

  static final Map<String, WeaponDefinition> _fallbackWeapons =
      <String, WeaponDefinition>{
        WeaponDefinition.idRevolverAccionSimple: const WeaponDefinition(
          id: WeaponDefinition.idRevolverAccionSimple,
          name: 'Revólver de Acción Simple',
          subtitle: 'Seis tiros de justicia rápida',
          description: 'Dispara balas veloces al enemigo más cercano.',
          category: WeaponCategory.starterWeapon,
          trajectory: WeaponTrajectoryType.linear,
          iconAsset: AssetPaths.iconRevolverAccionSimple,
          projectileAsset: AssetPaths.bullet,
          maxLevel: 5,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 22.0,
              cooldown: 0.85,
              projectileCount: 1,
              projectileSpeed: 520.0,
              areaRadius: 12.0,
              duration: 1.6,
              pierceCount: 1,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idLazoGiratorio: const WeaponDefinition(
          id: WeaponDefinition.idLazoGiratorio,
          name: 'Lazo Giratorio',
          subtitle: 'Control de ganado salvaje',
          description: 'Órbita cercana que daña y empuja enemigos.',
          category: WeaponCategory.starterWeapon,
          trajectory: WeaponTrajectoryType.orbital,
          iconAsset: AssetPaths.iconLazoGiratorio,
          projectileAsset: AssetPaths.lassoRing,
          maxLevel: 5,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 16.0,
              cooldown: 0.55,
              projectileCount: 1,
              projectileSpeed: 210.0,
              areaRadius: 78.0,
              duration: 999.0,
              pierceCount: 99,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idRifleFrancotirador: const WeaponDefinition(
          id: WeaponDefinition.idRifleFrancotirador,
          name: 'Rifle de Francotirador',
          subtitle: 'Un tiro, tres tumbas',
          description: 'Disparo perforante de altísimo calibre.',
          category: WeaponCategory.starterWeapon,
          trajectory: WeaponTrajectoryType.piercing,
          iconAsset: AssetPaths.iconRifleFrancotirador,
          projectileAsset: AssetPaths.sniperBullet,
          maxLevel: 5,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 52.0,
              cooldown: 1.55,
              projectileCount: 1,
              projectileSpeed: 860.0,
              areaRadius: 14.0,
              duration: 1.8,
              pierceCount: 4,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idDobleRevolver: const WeaponDefinition(
          id: WeaponDefinition.idDobleRevolver,
          name: 'Doble Revólver',
          subtitle: 'Doble cañón de justicia',
          description: 'Dispara ráfagas dobles con ambos revólveres.',
          category: WeaponCategory.starterWeapon,
          trajectory: WeaponTrajectoryType.linear,
          iconAsset: AssetPaths.iconDobleRevolver,
          projectileAsset: AssetPaths.bullet,
          maxLevel: 5,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 18.0,
              cooldown: 0.68,
              projectileCount: 2,
              projectileSpeed: 560.0,
              areaRadius: 12.0,
              duration: 1.6,
              pierceCount: 1,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idLenguetazoRapido: const WeaponDefinition(
          id: WeaponDefinition.idLenguetazoRapido,
          name: 'Lengüetazo Rápido',
          subtitle: 'Latigazo reptiliano',
          description: 'Lengüetazo elástico que daña y atrae botín.',
          category: WeaponCategory.starterWeapon,
          trajectory: WeaponTrajectoryType.tongueWhip,
          iconAsset: AssetPaths.iconLenguetazoRapido,
          projectileAsset: AssetPaths.lassoRing,
          maxLevel: 5,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 26.0,
              cooldown: 0.72,
              projectileCount: 1,
              projectileSpeed: 640.0,
              areaRadius: 165.0,
              duration: 0.22,
              pierceCount: 3,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idEstucheLanzacohetes: const WeaponDefinition(
          id: WeaponDefinition.idEstucheLanzacohetes,
          name: 'Estuche Lanzacohetes',
          subtitle: 'Serenata de pólvora pesada',
          description: 'Dispara cohetes explosivos directos.',
          category: WeaponCategory.starterWeapon,
          trajectory: WeaponTrajectoryType.explosiveRocket,
          iconAsset: AssetPaths.iconEstucheLanzacohetes,
          projectileAsset: AssetPaths.rocketWarhead,
          secondaryAsset: AssetPaths.explosionSheet,
          maxLevel: 5,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 46.0,
              cooldown: 1.45,
              projectileCount: 1,
              projectileSpeed: 490.0,
              areaRadius: 72.0,
              duration: 1.6,
              pierceCount: 1,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idCadenaDeFuego: const WeaponDefinition(
          id: WeaponDefinition.idCadenaDeFuego,
          name: 'Cadena de Fuego',
          subtitle: 'Hierro infernal del más allá',
          description: 'Cadena incandescente en órbita que incinera enemigos.',
          category: WeaponCategory.starterWeapon,
          trajectory: WeaponTrajectoryType.orbital,
          iconAsset: AssetPaths.iconCadenaDeFuego,
          projectileAsset: AssetPaths.lassoRing,
          maxLevel: 5,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 20.0,
              cooldown: 0.48,
              projectileCount: 1,
              projectileSpeed: 245.0,
              areaRadius: 88.0,
              duration: 999.0,
              pierceCount: 99,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idDinamita: const WeaponDefinition(
          id: WeaponDefinition.idDinamita,
          name: 'Dinamita',
          subtitle: 'Minería aplicada a bandidos',
          description: 'Arroja cartuchos en parábola que detonan en área.',
          category: WeaponCategory.baseWeapon,
          trajectory: WeaponTrajectoryType.parabolicAoE,
          iconAsset: AssetPaths.iconDinamita,
          projectileAsset: AssetPaths.dynamite,
          secondaryAsset: AssetPaths.explosionSheet,
          evolvesWithPassiveId: PassiveDefinition.idRelojBolsillo,
          evolvesIntoWeaponId: WeaponDefinition.idC4SigloXix,
          maxLevel: 5,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 40.0,
              cooldown: 2.20,
              projectileCount: 1,
              projectileSpeed: 310.0,
              areaRadius: 68.0,
              duration: 0.85,
              pierceCount: 99,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idBotellaTequila: const WeaponDefinition(
          id: WeaponDefinition.idBotellaTequila,
          name: 'Botella de Tequila',
          subtitle: 'Trago ardiente de cantina',
          description: 'Estalla contra el suelo creando charcos ardientes.',
          category: WeaponCategory.baseWeapon,
          trajectory: WeaponTrajectoryType.parabolicAoE,
          iconAsset: AssetPaths.iconBotellaTequila,
          projectileAsset: AssetPaths.tequilaBottle,
          secondaryAsset: AssetPaths.firePuddleSheet,
          evolvesWithPassiveId: PassiveDefinition.idCerillos,
          evolvesIntoWeaponId: WeaponDefinition.idCoctelMolotov,
          maxLevel: 5,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 18.0,
              cooldown: 2.10,
              projectileCount: 1,
              projectileSpeed: 290.0,
              areaRadius: 58.0,
              duration: 2.2,
              pierceCount: 99,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idHerraduraSuerte: const WeaponDefinition(
          id: WeaponDefinition.idHerraduraSuerte,
          name: 'Herradura de la Suerte',
          subtitle: 'Lo que va, rebota en la cara',
          description: 'Proyectil búmeran con rebotes encadenados.',
          category: WeaponCategory.baseWeapon,
          trajectory: WeaponTrajectoryType.boomerangChain,
          iconAsset: AssetPaths.iconHerraduraSuerte,
          projectileAsset: AssetPaths.horseshoe,
          evolvesWithPassiveId: PassiveDefinition.idIman,
          evolvesIntoWeaponId: WeaponDefinition.idHerraduraMagnetica,
          maxLevel: 5,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 24.0,
              cooldown: 1.45,
              projectileCount: 1,
              projectileSpeed: 430.0,
              areaRadius: 18.0,
              duration: 2.2,
              pierceCount: 1,
              bounceCount: 3,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idCactusMaceta: const WeaponDefinition(
          id: WeaponDefinition.idCactusMaceta,
          name: 'Cactus en Maceta',
          subtitle: 'Jardinería defensiva espinosa',
          description: 'Torreta vegetal desplegable.',
          category: WeaponCategory.baseWeapon,
          trajectory: WeaponTrajectoryType.turretDeploy,
          iconAsset: AssetPaths.iconCactusMaceta,
          projectileAsset: AssetPaths.cactusTurret,
          secondaryAsset: AssetPaths.cactusSpine,
          evolvesWithPassiveId: PassiveDefinition.idFertilizante,
          evolvesIntoWeaponId: WeaponDefinition.idCactusGatling,
          maxLevel: 5,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 15.0,
              cooldown: 4.20,
              projectileCount: 4,
              projectileSpeed: 390.0,
              areaRadius: 28.0,
              duration: 6.0,
              pierceCount: 1,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idC4SigloXix: const WeaponDefinition(
          id: WeaponDefinition.idC4SigloXix,
          name: 'C4 del Siglo XIX',
          subtitle: 'EVOLUCIÓN: Dinamita + Reloj de Bolsillo',
          description: 'Explosiones masivas cuádruples.',
          category: WeaponCategory.evolvedWeapon,
          trajectory: WeaponTrajectoryType.parabolicAoE,
          iconAsset: AssetPaths.iconC4SigloXix,
          projectileAsset: AssetPaths.c4Pack,
          secondaryAsset: AssetPaths.explosionSheet,
          maxLevel: 1,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 165.0,
              cooldown: 0.92,
              projectileCount: 4,
              projectileSpeed: 430.0,
              areaRadius: 148.0,
              duration: 0.55,
              pierceCount: 99,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idCoctelMolotov: const WeaponDefinition(
          id: WeaponDefinition.idCoctelMolotov,
          name: 'Cóctel Molotov',
          subtitle: 'EVOLUCIÓN: Botella de Tequila + Cerillos',
          description: 'Charcos de fuego persistentes.',
          category: WeaponCategory.evolvedWeapon,
          trajectory: WeaponTrajectoryType.parabolicAoE,
          iconAsset: AssetPaths.iconCoctelMolotov,
          projectileAsset: AssetPaths.molotovBottle,
          secondaryAsset: AssetPaths.firePuddleSheet,
          maxLevel: 1,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 62.0,
              cooldown: 1.10,
              projectileCount: 4,
              projectileSpeed: 370.0,
              areaRadius: 122.0,
              duration: 5.5,
              pierceCount: 99,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idHerraduraMagnetica: const WeaponDefinition(
          id: WeaponDefinition.idHerraduraMagnetica,
          name: 'Herradura Magnética',
          subtitle: 'EVOLUCIÓN: Herradura de la Suerte + Imán',
          description: 'Rebota entre 10 enemigos y arrastra botín.',
          category: WeaponCategory.evolvedWeapon,
          trajectory: WeaponTrajectoryType.boomerangChain,
          iconAsset: AssetPaths.iconHerraduraMagnetica,
          projectileAsset: AssetPaths.magnetHorseshoe,
          maxLevel: 1,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 88.0,
              cooldown: 0.78,
              projectileCount: 3,
              projectileSpeed: 660.0,
              areaRadius: 28.0,
              duration: 3.2,
              pierceCount: 1,
              bounceCount: 10,
              description: '',
            ),
          ],
        ),
        WeaponDefinition.idCactusGatling: const WeaponDefinition(
          id: WeaponDefinition.idCactusGatling,
          name: 'Cactus Gatling',
          subtitle: 'EVOLUCIÓN: Cactus en Maceta + Fertilizante',
          description: 'Torreta Gatling en 8 direcciones.',
          category: WeaponCategory.evolvedWeapon,
          trajectory: WeaponTrajectoryType.turretDeploy,
          iconAsset: AssetPaths.iconCactusGatling,
          projectileAsset: AssetPaths.cactusGatling,
          secondaryAsset: AssetPaths.cactusSpine,
          maxLevel: 1,
          levels: <WeaponLevelStats>[
            WeaponLevelStats(
              level: 1,
              damage: 54.0,
              cooldown: 2.30,
              projectileCount: 8,
              projectileSpeed: 580.0,
              areaRadius: 38.0,
              duration: 11.0,
              pierceCount: 3,
              bounceCount: 0,
              description: '',
            ),
          ],
        ),
      };
}
