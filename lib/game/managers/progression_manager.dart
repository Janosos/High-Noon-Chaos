import 'dart:math';

import 'package:flame/components.dart';

import '../../assets/asset_paths.dart';
import '../../audio/western_audio_service.dart';
import '../../models/enemy_model.dart';
import '../../models/game_session_state.dart';
import '../../models/weapon_model.dart';
import '../components/enemy_component.dart';
import '../components/floating_text_component.dart';
import '../components/pickup_component.dart';
import '../high_noon_game.dart';

class _WeightedChoiceCandidate {
  const _WeightedChoiceCandidate({
    required this.choice,
    required this.weight,
  });

  final UpgradeChoice choice;
  final int weight;
}

/// Manages in-run progression, pooled loot drops, magnetic collection,
/// XP curve & multi-level queues, Poker-card upgrade drafts, Boss Chests,
/// and the 4 Weapon Evolutions.
class ProgressionManager extends Component with HasGameReference<HighNoonGame> {
  ProgressionManager({Random? rng}) : _rng = rng ?? Random(1901);

  /// Active pickup count above which off-screen XP stars merge automatically.
  static const int offscreenMergeThreshold = 115;
  static const int bossChestTokenReward = 5;
  static const int fallbackGoldPouchReward = 50;
  static const double fallbackHealReward = 40.0;
  static const double basicImmunityDuration = 3.0;
  static const double basicLootPulseRadius = 520.0;

  final Random _rng;
  final Vector2 _scatterScratch = Vector2.zero();
  final Vector2 _dropPosScratch = Vector2.zero();

  int _pendingLevelUps = 0;
  double _compactionTimer = 0.0;

  int get pendingLevelUps => _pendingLevelUps;

  void resetForRun() {
    _pendingLevelUps = 0;
    _compactionTimer = 0.0;
  }

  @override
  void update(double dt) {
    if (game.sessionState.phase.value != GameRunPhase.playing ||
        (game.playerComponent?.isDead ?? false)) {
      return;
    }

    // If queued level-ups accumulated while an overlay closed or mid-tick, open next draft.
    if (_pendingLevelUps > 0) {
      _presentNextQueuedLevelUp();
      return;
    }

    _compactionTimer += dt;
    if (_compactionTimer >= 1.0) {
      _compactionTimer = 0.0;
      if (game.pickupPool.activeCount > offscreenMergeThreshold) {
        compactOffscreenXpStars();
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Loot Spawning, Magnetic Pulse & Pickup Resolution
  // ---------------------------------------------------------------------------

  /// Spawns pooled Sheriff XP Stars, Gold Coins, and Boss Chests on enemy defeat.
  void handleEnemyKilled(EnemyKilledEvent event) {
    // 1. Always drop a Sheriff XP Star matching `xpTier`.
    final angleA = _rng.nextDouble() * pi * 2.0;
    _scatterScratch.setValues(cos(angleA) * 58.0, sin(angleA) * 58.0);
    spawnXpStar(
      worldPosition: event.worldPosition,
      xpAmount: event.xpReward,
      tier: event.xpTier,
      scatterImpulse: _scatterScratch,
    );

    // 2. Roll Gold Coin drop (`gold_coin_pickup.png`).
    if (event.goldAmount > 0 && _rng.nextDouble() < event.goldDropChance) {
      final angleB = angleA + pi * 0.75;
      _scatterScratch.setValues(cos(angleB) * 76.0, sin(angleB) * 76.0);
      _dropPosScratch.setValues(
        event.worldPosition.x + cos(angleB) * 10.0,
        event.worldPosition.y + sin(angleB) * 10.0,
      );
      spawnGoldCoin(
        worldPosition: _dropPosScratch,
        goldAmount: event.goldAmount,
        scatterImpulse: _scatterScratch,
      );
    }

    // 3. Roll rare Saloon Casino Token (`icon_casino_token.png`) drop (~14x rarer so 5m runs yield ~4-8 fichas, not 100+)!
    final tokenChance = event.isBoss
        ? 0.0
        : (event.archetype.isSupernatural ? 0.0045 : 0.0018);
    if (tokenChance > 0.0 && _rng.nextDouble() < tokenChance) {
      final angleT = angleA + pi * 1.35;
      _scatterScratch.setValues(cos(angleT) * 72.0, sin(angleT) * 72.0);
      _dropPosScratch.setValues(
        event.worldPosition.x + cos(angleT) * 12.0,
        event.worldPosition.y + sin(angleT) * 12.0,
      );
      spawnCasinoToken(
        worldPosition: _dropPosScratch,
        scatterImpulse: _scatterScratch,
      );
    }

    // 4. Bosses drop a special Boss Chest (`boss_chest.png`).
    if (event.dropsBossChest) {
      _dropPosScratch.setValues(
        event.worldPosition.x,
        event.worldPosition.y - 8.0,
      );
      spawnBossChest(worldPosition: _dropPosScratch);
    }
  }

  PickupComponent spawnXpStar({
    required Vector2 worldPosition,
    required int xpAmount,
    XpStarTier tier = XpStarTier.bronze,
    Vector2? scatterImpulse,
  }) {
    final pickup = game.pickupPool.acquire(mountTo: game.world);
    pickup.configureXpStar(
      worldPosition: worldPosition,
      xpAmount: xpAmount,
      initialTier: tier,
      scatterImpulse: scatterImpulse,
      bobPhase: _rng.nextDouble() * pi * 2.0,
    );
    return pickup;
  }

  PickupComponent spawnGoldCoin({
    required Vector2 worldPosition,
    required int goldAmount,
    Vector2? scatterImpulse,
  }) {
    final pickup = game.pickupPool.acquire(mountTo: game.world);
    pickup.configureGoldCoin(
      worldPosition: worldPosition,
      goldAmount: goldAmount,
      scatterImpulse: scatterImpulse,
      bobPhase: _rng.nextDouble() * pi * 2.0,
    );
    return pickup;
  }

  PickupComponent spawnCasinoToken({
    required Vector2 worldPosition,
    int tokenAmount = 1,
    Vector2? scatterImpulse,
  }) {
    final pickup = game.pickupPool.acquire(mountTo: game.world);
    pickup.configureCasinoToken(
      worldPosition: worldPosition,
      tokenAmount: tokenAmount,
      scatterImpulse: scatterImpulse,
      bobPhase: _rng.nextDouble() * pi * 2.0,
    );
    return pickup;
  }

  PickupComponent spawnBossChest({required Vector2 worldPosition}) {
    final pickup = game.pickupPool.acquire(mountTo: game.world);
    pickup.configureBossChest(
      worldPosition: worldPosition,
      bobPhase: _rng.nextDouble() * pi * 2.0,
    );
    return pickup;
  }

  /// Triggered on every bounce of `Herradura Magnética`: magnetizes all XP
  /// stars and gold coins within [radius] of [center] straight toward the cowboy.
  int handleMagneticPulse(Vector2 center, double radius) {
    final radiusSq = radius * radius;
    var affected = 0;
    for (final pickup in game.pickupPool.activeEntities) {
      if (!pickup.isActivePickup || pickup.kind == PickupKind.bossChest) {
        continue;
      }
      final dx = pickup.position.x - center.x;
      final dy = pickup.position.y - center.y;
      if (dx * dx + dy * dy <= radiusSq) {
        pickup.magnetizeTowardPlayer(fromPulse: true);
        affected += 1;
      }
    }
    return affected;
  }

  /// Merges dense clusters of off-screen, unmagnetized XP stars so 0 XP is ever
  /// lost while keeping `PickupPool` entity counts low for 60 FPS combat.
  int compactOffscreenXpStars() {
    final heroPos = game.followedTarget.position;
    const offscreenDistSq = 480.0 * 480.0;
    const clusterRadiusSq = 150.0 * 150.0;

    final candidates = <PickupComponent>[];
    for (final p in game.pickupPool.activeEntities) {
      if (!p.isActivePickup ||
          p.isMagnetized ||
          p.kind != PickupKind.xpStar) {
        continue;
      }
      final dx = p.position.x - heroPos.x;
      final dy = p.position.y - heroPos.y;
      if (dx * dx + dy * dy >= offscreenDistSq) {
        candidates.add(p);
      }
    }

    var mergedCount = 0;
    for (var i = 0; i < candidates.length; i++) {
      final anchor = candidates[i];
      if (!anchor.isActivePickup) {
        continue;
      }
      for (var j = i + 1; j < candidates.length; j++) {
        final other = candidates[j];
        if (!other.isActivePickup) {
          continue;
        }
        final dx = anchor.position.x - other.position.x;
        final dy = anchor.position.y - other.position.y;
        if (dx * dx + dy * dy <= clusterRadiusSq) {
          anchor.absorbMergedXp(other.amount);
          game.pickupPool.release(other);
          mergedCount += 1;
        }
      }
    }
    return mergedCount;
  }

  /// Processes a collected [PickupComponent] and recycles it into `pickupPool`.
  void handlePickupCollected(PickupComponent pickup) {
    final kind = pickup.kind;
    final rawAmount = pickup.amount;
    final collectPos = pickup.position.clone();

    game.pickupPool.release(pickup);

    switch (kind) {
      case PickupKind.xpStar:
        WesternAudioService.instance.playXpCollected();
        collectXp(rawAmount);

      case PickupKind.goldCoin:
        WesternAudioService.instance.playCoinCollected();
        final awarded = game.awardRunGold(rawAmount);
        game.juiceManager.emitHitSparks(collectPos, isCrit: true);
        if (awarded >= 10) {
          game.spawnFloatingLabel(
            label: '+$awarded ORO',
            worldPosition: collectPos,
            kind: FloatingTextKind.critical,
          );
        }

      case PickupKind.casinoToken:
        WesternAudioService.instance.playTokenCollected();
        final awardedTokens = game.awardRunTokens(rawAmount);
        game.juiceManager.emitCelebrationBurst(collectPos);
        game.spawnFloatingLabel(
          label: awardedTokens == 1 ? '+1 FICHA' : '+$awardedTokens FICHAS',
          worldPosition: collectPos,
          kind: FloatingTextKind.critical,
        );

      case PickupKind.bossChest:
        openBossChest(collectPos);
    }
  }

  // ---------------------------------------------------------------------------
  // XP Curve, Queued Level-Ups & Boss Chest Resolution
  // ---------------------------------------------------------------------------

  /// Grants [rawXp] (scaled by `player.effectiveXpMultiplier`) and triggers or
  /// queues level-up card drafts when crossing level thresholds.
  int collectXp(int rawXp) {
    if (rawXp <= 0) {
      return 0;
    }
    final xpMult = game.playerComponent?.effectiveXpMultiplier ?? 1.0;
    final scaledXp = max(1, (rawXp * xpMult).round());
    final levelsGained = game.sessionState.gainXp(scaledXp);

    if (levelsGained > 0) {
      _pendingLevelUps += levelsGained;
      final heroPos = game.followedTarget.position;
      game.juiceManager.emitCelebrationBurst(heroPos);

      if (game.sessionState.phase.value == GameRunPhase.playing) {
        _presentNextQueuedLevelUp();
      }
    }
    return levelsGained;
  }

  void _presentNextQueuedLevelUp() {
    if (_pendingLevelUps <= 0) {
      return;
    }
    _pendingLevelUps -= 1;
    WesternAudioService.instance.playLevelUpDraft();
    final choices = generateUpgradeChoices(maxCards: 3);
    game.presentLevelUp(choices, isBossChest: false);
  }

  /// Resolves a collected Boss Chest (`boss_chest.png`):
  /// - Automatically evolves a ready weapon if any of the 4 Evolution recipes
  ///   is satisfied!
  /// - Otherwise grants an instant upgrade to an equipped weapon/passive!
  /// - Always awards festive gold loot + healing + celebratory VFX & floating text!
  void openBossChest(Vector2 chestPosition) {
    final player = game.playerComponent;
    final readyEvolutions = findReadyEvolutionRecipes();

    String bannerLabel;
    if (readyEvolutions.isNotEmpty) {
      final recipe = readyEvolutions.first;
      final evolvedDef = game.weaponManager.resolveWeaponDefinition(
        recipe.evolvedWeaponId,
      );
      game.weaponManager.evolveWeapon(
        baseWeaponId: recipe.baseWeaponId,
        evolvedWeaponId: recipe.evolvedWeaponId,
      );
      game.achievementService.recordWeaponEvolved();
      bannerLabel = '¡${evolvedDef?.name.toUpperCase() ?? "EVOLUCIÓN"}!';
    } else {
      final upgradedName = _grantInstantOwnedUpgrade();
      bannerLabel = upgradedName != null
          ? '¡COFRE: $upgradedName!'
          : '¡BOTÍN DE JEFE!';
    }

    WesternAudioService.instance.playEvolutionOrChestFanfare();

    // Festive boss gold, 5 guaranteed Saloon Casino Tokens, & healing.
    final goldAwarded = game.awardRunGold(65);
    game.awardRunTokens(bossChestTokenReward);
    if (player != null && !player.isDead) {
      player.heal(max(35.0, player.maxHp * 0.35));
    }

    game.juiceManager.emitCelebrationBurst(
      chestPosition,
      isEvolutionOrChest: true,
    );
    game.spawnFloatingLabel(
      label: '$bannerLabel +$goldAwarded ORO • +$bossChestTokenReward FICHAS',
      worldPosition: chestPosition,
      kind: FloatingTextKind.critical,
    );
  }

  String? _grantInstantOwnedUpgrade() {
    // Prefer upgrading an owned non-maxed weapon first, then owned passive.
    for (final entry in game.weaponManager.weaponLevels.entries) {
      final def = game.weaponManager.resolveWeaponDefinition(entry.key);
      if (def != null && entry.value < def.maxLevel) {
        game.weaponManager.equipOrUpgradeWeapon(def.id);
        return '${def.name} Nvl ${entry.value + 1}';
      }
    }
    for (final entry in game.weaponManager.passiveLevels.entries) {
      final def = game.weaponManager.resolvePassiveDefinition(entry.key);
      final maxLvl = def?.maxLevel ?? 5;
      if (entry.value < maxLvl) {
        game.weaponManager.equipOrUpgradePassive(entry.key);
        return '${def?.name ?? entry.key} Nvl ${entry.value + 1}';
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Poker-Card Draft Generation & Choice Application
  // ---------------------------------------------------------------------------

  /// Applies the player's selected [UpgradeChoice] and advances or closes the
  /// `LevelUpOverlay` depending on remaining [pendingLevelUps].
  void applySelectedChoice(UpgradeChoice choice, {int? targetGroup}) {
    final heroPos = game.followedTarget.position;

    if (choice.isFallbackReward) {
      if (choice.fallbackGoldAmount > 0) {
        final gold = game.awardRunGold(choice.fallbackGoldAmount);
        game.spawnFloatingLabel(
          label: '+$gold ORO',
          worldPosition: heroPos,
          kind: FloatingTextKind.critical,
        );
      }
      if (choice.fallbackHealAmount > 0.0) {
        game.playerComponent?.heal(choice.fallbackHealAmount);
      }
      if (choice.immunitySeconds > 0.0) {
        game.playerComponent?.grantDamageImmunity(choice.immunitySeconds);
      }
      if (choice.bonusCritDamagePercent > 0.0) {
        game.playerComponent?.addBonusCritDamagePercent(
          choice.bonusCritDamagePercent,
        );
      }
      if (choice.bonusArmorPercent > 0.0) {
        game.playerComponent?.addBonusArmorPercent(choice.bonusArmorPercent);
      }
      if (choice.bonusCritChancePercent > 0.0) {
        game.playerComponent?.addBonusCritChancePercent(
          choice.bonusCritChancePercent,
        );
      }
      if (choice.instantReloadAll) {
        game.weaponManager.resetAllCooldownsInstant();
        game.spawnFloatingLabel(
          label: '¡RECARGA TOTAL!',
          worldPosition: heroPos,
          kind: FloatingTextKind.critical,
        );
      }
      if (choice.magnetBurstRadius > 0.0) {
        handleMagneticPulse(heroPos, choice.magnetBurstRadius);
        game.spawnFloatingLabel(
          label: '¡PULSO IMANTADO!',
          worldPosition: heroPos,
          kind: FloatingTextKind.critical,
        );
      }
      WesternAudioService.instance.playButtonTap();
      game.juiceManager.emitCelebrationBurst(heroPos);
    } else {
      game.weaponManager.applyUpgradeChoice(choice, targetGroup: targetGroup);
      if (choice.isEvolution) {
        game.achievementService.recordWeaponEvolved();
        WesternAudioService.instance.playEvolutionOrChestFanfare();
      } else {
        WesternAudioService.instance.playButtonTap();
      }
      game.juiceManager.emitCelebrationBurst(
        heroPos,
        isEvolutionOrChest: choice.isEvolution,
      );
      if (choice.isEvolution) {
        game.spawnFloatingLabel(
          label: '¡${choice.title.toUpperCase()}!',
          worldPosition: heroPos,
          kind: FloatingTextKind.critical,
        );
      }
    }
  }

  /// Continues to the next queued level-up draft if `_pendingLevelUps > 0`;
  /// returns `true` if another level-up draft was immediately presented.
  bool advanceQueuedLevelUpIfAny() {
    if (_pendingLevelUps <= 0) {
      return false;
    }
    _pendingLevelUps -= 1;
    final nextChoices = generateUpgradeChoices(maxCards: 3);
    game.sessionState.presentUpgradeChoices(nextChoices, bossChest: false);
    return true;
  }

  /// Finds all currently satisfied Weapon Evolution recipes (Base Weapon Lvl 5
  /// + Catalyst Passive >= Lvl 1) not yet evolved.
  List<EvolutionRecipe> findReadyEvolutionRecipes() {
    final weaponLevels = game.weaponManager.weaponLevels;
    final passiveLevels = game.weaponManager.passiveLevels;
    final recipes = game.weaponManager.allEvolutionRecipes;

    final ready = <EvolutionRecipe>[];
    for (final recipe in recipes) {
      if (weaponLevels.containsKey(recipe.evolvedWeaponId)) {
        continue;
      }
      final baseLvl = weaponLevels[recipe.baseWeaponId] ?? 0;
      final passLvl = passiveLevels[recipe.requiredPassiveId] ?? 0;
      if (baseLvl >= recipe.requiredWeaponLevel && passLvl >= 1) {
        ready.add(recipe);
      }
    }
    return ready;
  }

  /// Generates up to [maxCards] (`3`) unique Poker-card upgrade options:
  /// - Guarantees golden **Evolution** cards whenever a recipe is satisfied.
  /// - Strictly enforces max 6 equipped weapons and max 6 equipped passives.
  /// - Attaches rich Spanish `synergyHint` & `hasSynergyOwned` metadata.
  /// - Fills with fallback Gold Pouch / Sarsaparilla Heal cards when maxed.
  List<UpgradeChoice> generateUpgradeChoices({int maxCards = 3}) {
    final weaponLevels = game.weaponManager.weaponLevels;
    final passiveLevels = game.weaponManager.passiveLevels;
    final allGroupsFull = !game.weaponManager.hasAnyFreeGroupSlot;
    final weaponSlotsFull = allGroupsFull;
    final passiveSlotsFull = allGroupsFull;

    final drafted = <UpgradeChoice>[];
    final draftedIds = <String>{};

    // 1. Guaranteed Golden Evolution Cards first!
    final readyEvolutions = findReadyEvolutionRecipes();
    for (final recipe in readyEvolutions) {
      if (drafted.length >= maxCards) {
        break;
      }
      final evoDef = game.weaponManager.resolveWeaponDefinition(
        recipe.evolvedWeaponId,
      );
      final baseDef = game.weaponManager.resolveWeaponDefinition(
        recipe.baseWeaponId,
      );
      final passDef = game.weaponManager.resolvePassiveDefinition(
        recipe.requiredPassiveId,
      );
      if (evoDef == null) {
        continue;
      }
      final stats = evoDef.statsForLevel(1);
      drafted.add(
        UpgradeChoice(
          itemId: evoDef.id,
          title: evoDef.name,
          subtitle: evoDef.subtitle.isNotEmpty
              ? evoDef.subtitle
              : '¡EVOLUCIÓN DE ARMA!',
          description: stats.description.isNotEmpty
              ? stats.description
              : evoDef.description,
          iconAsset: evoDef.iconAsset,
          currentLevel: recipe.requiredWeaponLevel,
          nextLevel: 1,
          category: WeaponCategory.evolvedWeapon,
          replacesWeaponId: recipe.baseWeaponId,
          synergyPassiveId: recipe.requiredPassiveId,
          hasSynergyOwned: true,
          synergyHint:
              'Reemplaza ${baseDef?.name ?? recipe.baseWeaponId} (Nvl 5 + ${passDef?.name ?? recipe.requiredPassiveId})',
        ),
      );
      draftedIds.add(evoDef.id);
    }

    // 2. Collect eligible Weapon & Passive candidates respecting 6+6 slot caps
    //    and per-character Cantina cross-weapon unlocks.
    final pool = <_WeightedChoiceCandidate>[];
    final activeHero = game.characterCatalog.byId(
      game.sessionState.activeCharacterId,
    );

    for (final def in game.weaponManager.allStandardWeapons) {
      if (draftedIds.contains(def.id)) {
        continue;
      }
      // Never re-offer a base weapon that already evolved in this run!
      if (def.evolvesIntoWeaponId != null &&
          weaponLevels.containsKey(def.evolvesIntoWeaponId)) {
        continue;
      }
      // Also skip if this weapon is currently being evolved by a card already in `drafted`.
      if (drafted.any((c) => c.replacesWeaponId == def.id)) {
        continue;
      }

      final currentLvl = weaponLevels[def.id] ?? 0;
      if (currentLvl >= def.maxLevel) {
        continue;
      }
      if (currentLvl == 0 && weaponSlotsFull) {
        continue;
      }
      // Other cowboys' signature starter weapons ONLY appear randomly in Poker
      // cards if unlocked for the active cowboy in their personal Cantina!
      if (currentLvl == 0 &&
          def.isStarter &&
          !game.metaProgression.isCrossWeaponUnlockedFor(
            characterId: activeHero.id,
            weaponId: def.id,
            nativeStarterWeaponId: activeHero.startingWeaponId,
          )) {
        continue;
      }

      final nextLvl = currentLvl + 1;
      final nextStats = def.statsForLevel(nextLvl);
      final partnerPassiveId = def.evolvesWithPassiveId;
      final partnerOwned =
          partnerPassiveId != null && (passiveLevels[partnerPassiveId] ?? 0) > 0;
      final hint = _buildWeaponSynergyHint(def, partnerOwned: partnerOwned);

      var weight = currentLvl > 0 ? 34 : 20;
      if (partnerOwned) {
        weight += 12;
      }

      pool.add(
        _WeightedChoiceCandidate(
          weight: weight,
          choice: UpgradeChoice(
            itemId: def.id,
            title: def.name,
            subtitle: currentLvl == 0
                ? 'Nueva Arma (Nvl 1)'
                : 'Mejora Arma (Nvl $currentLvl → $nextLvl)',
            description: nextStats.description.isNotEmpty
                ? nextStats.description
                : def.description,
            iconAsset: def.iconAsset,
            currentLevel: currentLvl,
            nextLevel: nextLvl,
            category: def.category,
            synergyPassiveId: partnerPassiveId,
            hasSynergyOwned: partnerOwned,
            synergyHint: hint,
          ),
        ),
      );
    }

    for (final passDef in game.weaponManager.allPassives) {
      if (draftedIds.contains(passDef.id)) {
        continue;
      }
      final currentLvl = passiveLevels[passDef.id] ?? 0;
      if (currentLvl >= passDef.maxLevel) {
        continue;
      }
      if (currentLvl == 0 && passiveSlotsFull) {
        continue;
      }

      final nextLvl = currentLvl + 1;
      final partnerWeaponId = passDef.evolvesWeaponId;
      final partnerWeaponDef = partnerWeaponId != null
          ? game.weaponManager.resolveWeaponDefinition(partnerWeaponId)
          : null;
      final partnerOwned =
          partnerWeaponId != null &&
          ((weaponLevels[partnerWeaponId] ?? 0) > 0 ||
              (partnerWeaponDef?.evolvesIntoWeaponId != null &&
                  weaponLevels.containsKey(
                    partnerWeaponDef!.evolvesIntoWeaponId,
                  )));
      final hint = _buildPassiveSynergyHint(
        passDef,
        partnerOwned: partnerOwned,
      );

      var weight = currentLvl > 0 ? 26 : 18;
      if (partnerOwned && currentLvl == 0) {
        weight += 16;
      }

      pool.add(
        _WeightedChoiceCandidate(
          weight: weight,
          choice: UpgradeChoice(
            itemId: passDef.id,
            title: passDef.name,
            subtitle: currentLvl == 0
                ? 'Nueva Pasiva (Nvl 1)'
                : 'Mejora Pasiva (Nvl $currentLvl → $nextLvl)',
            description: passDef.descriptionForLevel(nextLvl),
            iconAsset: passDef.iconAsset,
            currentLevel: currentLvl,
            nextLevel: nextLvl,
            category: WeaponCategory.passive,
            hasSynergyOwned: partnerOwned,
            synergyHint: hint,
          ),
        ),
      );
    }

    // Mix tactical Basic Cards (+40 de Vida, Inmunidad durante 3 segundos, Oro,
    // Recarga Instantánea, Pulso Imantado) into normal level-up drafts when
    // weapon/passive upgrades exist in `pool`!
    if (pool.isNotEmpty) {
      final isInjured =
          (game.playerComponent != null) &&
          (game.playerComponent!.currentHp <
              game.playerComponent!.maxHp * 0.85);
      for (final basic in _buildFallbackChoices()) {
        if (draftedIds.contains(basic.itemId)) {
          continue;
        }
        var basicWeight = 7;
        if (basic.itemId == UpgradeChoice.idFallbackSarsaparillaHeal) {
          basicWeight = isInjured ? 14 : 8;
        } else if (basic.itemId == UpgradeChoice.idBasicImmunity3s) {
          basicWeight = 9;
        }
        pool.add(
          _WeightedChoiceCandidate(weight: basicWeight, choice: basic),
        );
      }
    }

    // Weighted random draw without replacement.
    while (drafted.length < maxCards && pool.isNotEmpty) {
      var totalWeight = 0;
      for (final item in pool) {
        totalWeight += item.weight;
      }
      var roll = _rng.nextInt(max(1, totalWeight));
      var pickedIndex = 0;
      for (var i = 0; i < pool.length; i++) {
        if (roll < pool[i].weight) {
          pickedIndex = i;
          break;
        }
        roll -= pool[i].weight;
      }
      final selected = pool.removeAt(pickedIndex);
      drafted.add(selected.choice);
      draftedIds.add(selected.choice.itemId);
    }

    // 3. Fallback & stackable micro-stat rewards when all group slots are maxed
    //    (shuffled so maxed-out level-ups always offer fresh stackable upgrades).
    final fallbacks = List<UpgradeChoice>.of(_buildFallbackChoices())
      ..shuffle(_rng);
    for (final fallback in fallbacks) {
      if (drafted.length >= maxCards) {
        break;
      }
      if (draftedIds.add(fallback.itemId)) {
        drafted.add(fallback);
      }
    }

    return drafted;
  }

  String? _buildWeaponSynergyHint(
    WeaponDefinition def, {
    required bool partnerOwned,
  }) {
    final passiveId = def.evolvesWithPassiveId;
    final evoId = def.evolvesIntoWeaponId;
    if (passiveId == null || evoId == null) {
      return null;
    }
    final passiveName =
        game.weaponManager.resolvePassiveDefinition(passiveId)?.name ??
        passiveId;
    final evoName =
        game.weaponManager.resolveWeaponDefinition(evoId)?.name ?? evoId;
    if (partnerOwned) {
      return '✓ Sinergia activa ($passiveName) → Evoluciona al Nvl 5 en $evoName';
    }
    return 'Evoluciona al Nvl 5 + $passiveName → $evoName';
  }

  String? _buildPassiveSynergyHint(
    PassiveDefinition passDef, {
    required bool partnerOwned,
  }) {
    final baseWeaponId = passDef.evolvesWeaponId;
    if (baseWeaponId == null) {
      return null;
    }
    final baseWeapon = game.weaponManager.resolveWeaponDefinition(baseWeaponId);
    final weaponName = baseWeapon?.name ?? baseWeaponId;
    final evoId = baseWeapon?.evolvesIntoWeaponId;
    final evoName = evoId != null
        ? (game.weaponManager.resolveWeaponDefinition(evoId)?.name ?? evoId)
        : 'Arma Evolucionada';
    if (partnerOwned) {
      return '✓ Catalizador activo para $weaponName → $evoName';
    }
    return 'Catalizador de $weaponName → $evoName';
  }

  List<UpgradeChoice> _buildFallbackChoices() {
    final critDmgPct =
        ((game.playerComponent?.bonusCritDamageFraction ?? 0.0) * 100.0)
            .round();
    final armorPct =
        ((game.playerComponent?.bonusArmorReductionFraction ?? 0.0) * 100.0)
            .round();
    final critChancePct =
        ((game.playerComponent?.bonusCritChanceFraction ?? 0.0) * 100.0)
            .round();

    return <UpgradeChoice>[
      UpgradeChoice(
        itemId: UpgradeChoice.idBasicCritDamage1Pct,
        title: '+1% Daño Crítico',
        subtitle: 'Pólvora Refinada (Acumulable)',
        description:
            'Aumenta permanentemente tu daño crítico en +1% durante toda la partida.',
        iconAsset: AssetPaths.iconWhiskyAnejo,
        currentLevel: 0,
        nextLevel: 0,
        category: WeaponCategory.passive,
        isFallbackReward: true,
        bonusCritDamagePercent: 0.01,
        synergyHint: 'Acumulado actual: +$critDmgPct% daño crítico',
      ),
      UpgradeChoice(
        itemId: UpgradeChoice.idBasicArmor1Pct,
        title: '+1% Armadura',
        subtitle: 'Placa Templada (Acumulable)',
        description:
            'Reduce el daño recibido un +1% adicional de forma acumulable en este duelo.',
        iconAsset: AssetPaths.iconPlacaHierro,
        currentLevel: 0,
        nextLevel: 0,
        category: WeaponCategory.passive,
        isFallbackReward: true,
        bonusArmorPercent: 0.01,
        synergyHint: 'Acumulado actual: +$armorPct% armadura',
      ),
      UpgradeChoice(
        itemId: UpgradeChoice.idBasicCritChance1Pct,
        title: '+1% Prob. Crítica',
        subtitle: 'Ojo de Halcón (Acumulable)',
        description:
            'Incrementa +1% la probabilidad de asestar golpes críticos en esta partida.',
        iconAsset: AssetPaths.iconHerraduraSuerte,
        currentLevel: 0,
        nextLevel: 0,
        category: WeaponCategory.passive,
        isFallbackReward: true,
        bonusCritChancePercent: 0.01,
        synergyHint: 'Acumulado actual: +$critChancePct% prob. crítica',
      ),
      const UpgradeChoice(
        itemId: UpgradeChoice.idFallbackSarsaparillaHeal,
        title: '+40 de Vida',
        subtitle: 'Tónico del Saloon',
        description:
            'Recupera +40 puntos de vida al instante para resistir el tiroteo.',
        iconAsset: AssetPaths.iconPlacaHierro,
        currentLevel: 0,
        nextLevel: 0,
        category: WeaponCategory.passive,
        isFallbackReward: true,
        fallbackHealAmount: fallbackHealReward,
        synergyHint: 'Curación directa inmediata (+40 HP)',
      ),
      const UpgradeChoice(
        itemId: UpgradeChoice.idBasicImmunity3s,
        title: 'Inmunidad durante 3 segundos',
        subtitle: 'Poncho Bendito',
        description:
            'Durante 3 segundos tu personaje no recibe ningún daño y parpadea.',
        iconAsset: AssetPaths.iconRelojBolsillo,
        currentLevel: 0,
        nextLevel: 0,
        category: WeaponCategory.passive,
        isFallbackReward: true,
        immunitySeconds: basicImmunityDuration,
        synergyHint: 'Escudo temporal total de 3s al cerrar este menú',
      ),
      const UpgradeChoice(
        itemId: UpgradeChoice.idFallbackGoldPouch,
        title: 'Bolsa de Pepitas de Oro',
        subtitle: 'Botín de Forajido',
        description:
            'Otorga +50 monedas de oro al instante (escaladas por tu codicia).',
        iconAsset: AssetPaths.iconGoldCoin,
        currentLevel: 0,
        nextLevel: 0,
        category: WeaponCategory.passive,
        isFallbackReward: true,
        fallbackGoldAmount: fallbackGoldPouchReward,
        synergyHint: 'Oro instantáneo para La Cantina',
      ),
      const UpgradeChoice(
        itemId: UpgradeChoice.idBasicInstantReload,
        title: 'Tambor Recargado',
        subtitle: 'Manos Rápidas',
        description:
            'Reinicia al instante el enfriamiento de todas tus armas equipadas.',
        iconAsset: AssetPaths.iconRevolverAccionSimple,
        currentLevel: 0,
        nextLevel: 0,
        category: WeaponCategory.passive,
        isFallbackReward: true,
        instantReloadAll: true,
        synergyHint: 'Descarga inmediata de todo tu arsenal',
      ),
      const UpgradeChoice(
        itemId: UpgradeChoice.idBasicLootPulse,
        title: 'Pulso de Botín',
        subtitle: 'Viento del Cañón',
        description:
            'Atrae hacia ti todas las estrellas de XP y monedas cercanas del mapa.',
        iconAsset: AssetPaths.iconIman,
        currentLevel: 0,
        nextLevel: 0,
        category: WeaponCategory.passive,
        isFallbackReward: true,
        magnetBurstRadius: basicLootPulseRadius,
        synergyHint: 'Recolección magnética instantánea en gran radio',
      ),
    ];
  }
}
