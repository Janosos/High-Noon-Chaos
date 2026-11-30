import 'dart:math';

import '../assets/asset_paths.dart';

/// Typed identifiers for all 5 regular enemies and 2 bosses.
enum EnemyId {
  bandit('bandit'),
  scorpion('scorpion'),
  mutantCactus('mutant_cactus'),
  vulture('vulture'),
  skeletonCowboy('skeleton_cowboy'),
  bossSheriffSkull('boss_sheriff_skull'),
  bossScorpionKing('boss_scorpion_king');

  const EnemyId(this.key);

  final String key;
}

/// Steering and combat AI behavior used by `EnemyComponent`.
enum EnemyBehaviorType {
  /// Direct pursuit toward the player (`Bandido`, `Esqueleto Vaquero`).
  relentlessChase,

  /// Fast erratic zig-zag swarm with venom bite (`Escorpión Gigante`).
  venomSwarm,

  /// Slow heavy juggernaut with high HP & contact knockback (`Cactus Mutante`).
  armoredBrute,

  /// High-speed aerial dive-bomber ignoring terrain obstacles (`Buitre`).
  aerialDiver,

  /// Boss pattern with periodic charge bursts & radial danger (`Sheriff`, `Rey Escorpión`).
  bossEnforcer,
}

/// Sheriff Star XP pickup tier dropped on enemy defeat.
enum XpStarTier {
  bronze(xpValue: 5, spriteAsset: AssetPaths.xpStarBronze),
  silver(xpValue: 20, spriteAsset: AssetPaths.xpStarSilver),
  gold(xpValue: 80, spriteAsset: AssetPaths.xpStarGold);

  const XpStarTier({required this.xpValue, required this.spriteAsset});

  final int xpValue;
  final String spriteAsset;
}

/// Scaled runtime snapshot of an enemy's stats for a given wave minute.
class ScaledEnemyStats {
  const ScaledEnemyStats({
    required this.maxHp,
    required this.moveSpeed,
    required this.contactDamage,
    required this.xpReward,
    required this.goldDropChance,
    required this.goldAmount,
  });

  final double maxHp;
  final double moveSpeed;
  final double contactDamage;
  final int xpReward;
  final double goldDropChance;
  final int goldAmount;
}

/// Immutable archetype definition for an enemy or boss in High Noon Chaos.
class EnemyArchetype {
  const EnemyArchetype({
    required this.id,
    required this.name,
    required this.spriteSheetAsset,
    required this.frameSize,
    required this.hitboxRadius,
    required this.behavior,
    required this.baseHp,
    required this.baseMoveSpeed,
    required this.baseContactDamage,
    required this.minSpawnMinute,
    required this.spawnWeight,
    required this.xpTier,
    required this.baseXpReward,
    required this.goldDropChance,
    required this.baseGoldAmount,
    this.isBoss = false,
    this.inflictsVenom = false,
    this.dropsBossChest = false,
    this.knockbackResistance = 0.0,
  });

  final EnemyId id;
  final String name;
  final String spriteSheetAsset;
  final double frameSize;
  final double hitboxRadius;
  final EnemyBehaviorType behavior;
  final double baseHp;
  final double baseMoveSpeed;
  final double baseContactDamage;
  final double minSpawnMinute;
  final int spawnWeight;
  final XpStarTier xpTier;
  final int baseXpReward;
  final double goldDropChance;
  final int baseGoldAmount;
  final bool isBoss;
  final bool inflictsVenom;
  final bool dropsBossChest;

  /// `0.0` = full knockback, `1.0` = immune to knockback.
  final double knockbackResistance;

  /// True for supernatural/cursed/mutated enemies (`skeletonCowboy`, `mutantCactus`)
  /// targeted by `El Vaquero Antifaz`'s *Justicia Plateada*.
  bool get isSupernatural =>
      id == EnemyId.skeletonCowboy || id == EnemyId.mutantCactus;

  String get spriteSheetFlamePath => AssetPaths.flamePath(spriteSheetAsset);

  /// Computes scaled stats according to elapsed run minutes (`0.0+`).
  ///
  /// Scales enemy durability progressively faster after minute 3–5 so late-game
  /// evolved builds still face genuine survival tension.
  ScaledEnemyStats scaleForMinute(double elapsedMinutes) {
    final clampedMin = elapsedMinutes < 0 ? 0.0 : elapsedMinutes;
    final lateRamp = clampedMin > 3.5
        ? pow(clampedMin - 3.5, 1.55).toDouble() * 0.28
        : 0.0;
    final hpScale = isBoss
        ? 1.0 +
              (clampedMin * 0.48) +
              (clampedMin * clampedMin * 0.055) +
              lateRamp
        : 1.0 +
              (clampedMin * 0.36) +
              (clampedMin * clampedMin * 0.060) +
              lateRamp;
    final damageScale = 1.0 + (clampedMin * 0.12);
    final speedScale = (1.0 + (clampedMin * 0.022)).clamp(1.0, 1.38);

    return ScaledEnemyStats(
      maxHp: baseHp * hpScale,
      moveSpeed: baseMoveSpeed * speedScale,
      contactDamage: baseContactDamage * damageScale,
      xpReward: (baseXpReward * (1.0 + clampedMin * 0.08)).round(),
      goldDropChance: goldDropChance,
      goldAmount: baseGoldAmount,
    );
  }
}

/// Static registry of all regular enemies and bosses.
abstract final class EnemyCatalog {
  static const EnemyArchetype bandit = EnemyArchetype(
    id: EnemyId.bandit,
    name: 'Bandido Forajido',
    spriteSheetAsset: AssetPaths.banditSheet,
    frameSize: AssetPaths.standardFrameSize,
    hitboxRadius: 18.0,
    behavior: EnemyBehaviorType.relentlessChase,
    baseHp: 32.0,
    baseMoveSpeed: 84.0,
    baseContactDamage: 9.0,
    minSpawnMinute: 0.0,
    spawnWeight: 45,
    xpTier: XpStarTier.bronze,
    baseXpReward: 6,
    goldDropChance: 0.14,
    baseGoldAmount: 3,
    knockbackResistance: 0.10,
  );

  static const EnemyArchetype scorpion = EnemyArchetype(
    id: EnemyId.scorpion,
    name: 'Escorpión Gigante',
    spriteSheetAsset: AssetPaths.scorpionSheet,
    frameSize: AssetPaths.standardFrameSize,
    hitboxRadius: 16.0,
    behavior: EnemyBehaviorType.venomSwarm,
    baseHp: 22.0,
    baseMoveSpeed: 112.0,
    baseContactDamage: 7.0,
    minSpawnMinute: 0.5,
    spawnWeight: 32,
    xpTier: XpStarTier.bronze,
    baseXpReward: 7,
    goldDropChance: 0.10,
    baseGoldAmount: 2,
    inflictsVenom: true,
    knockbackResistance: 0.0,
  );

  static const EnemyArchetype mutantCactus = EnemyArchetype(
    id: EnemyId.mutantCactus,
    name: 'Cactus Mutante',
    spriteSheetAsset: AssetPaths.mutantCactusSheet,
    frameSize: AssetPaths.standardFrameSize,
    hitboxRadius: 23.0,
    behavior: EnemyBehaviorType.armoredBrute,
    baseHp: 96.0,
    baseMoveSpeed: 58.0,
    baseContactDamage: 16.0,
    minSpawnMinute: 1.5,
    spawnWeight: 18,
    xpTier: XpStarTier.silver,
    baseXpReward: 18,
    goldDropChance: 0.25,
    baseGoldAmount: 6,
    knockbackResistance: 0.65,
  );

  static const EnemyArchetype vulture = EnemyArchetype(
    id: EnemyId.vulture,
    name: 'Buitre Carroñero',
    spriteSheetAsset: AssetPaths.vultureSheet,
    frameSize: AssetPaths.standardFrameSize,
    hitboxRadius: 15.0,
    behavior: EnemyBehaviorType.aerialDiver,
    baseHp: 28.0,
    baseMoveSpeed: 138.0,
    baseContactDamage: 11.0,
    minSpawnMinute: 2.0,
    spawnWeight: 22,
    xpTier: XpStarTier.bronze,
    baseXpReward: 10,
    goldDropChance: 0.15,
    baseGoldAmount: 4,
    knockbackResistance: 0.05,
  );

  static const EnemyArchetype skeletonCowboy = EnemyArchetype(
    id: EnemyId.skeletonCowboy,
    name: 'Esqueleto Vaquero',
    spriteSheetAsset: AssetPaths.skeletonCowboySheet,
    frameSize: AssetPaths.standardFrameSize,
    hitboxRadius: 18.0,
    behavior: EnemyBehaviorType.relentlessChase,
    baseHp: 68.0,
    baseMoveSpeed: 102.0,
    baseContactDamage: 15.0,
    minSpawnMinute: 3.5,
    spawnWeight: 26,
    xpTier: XpStarTier.silver,
    baseXpReward: 22,
    goldDropChance: 0.22,
    baseGoldAmount: 7,
    knockbackResistance: 0.35,
  );

  static const EnemyArchetype bossSheriffSkull = EnemyArchetype(
    id: EnemyId.bossSheriffSkull,
    name: 'Sheriff Calavera',
    spriteSheetAsset: AssetPaths.bossSheriffSkullSheet,
    frameSize: AssetPaths.bossFrameSize,
    hitboxRadius: 34.0,
    behavior: EnemyBehaviorType.bossEnforcer,
    baseHp: 1350.0,
    baseMoveSpeed: 92.0,
    baseContactDamage: 26.0,
    minSpawnMinute: 3.0,
    spawnWeight: 0,
    xpTier: XpStarTier.gold,
    baseXpReward: 120,
    goldDropChance: 1.0,
    baseGoldAmount: 75,
    isBoss: true,
    dropsBossChest: true,
    knockbackResistance: 0.92,
  );

  static const EnemyArchetype bossScorpionKing = EnemyArchetype(
    id: EnemyId.bossScorpionKing,
    name: 'Rey Escorpión Dorado',
    spriteSheetAsset: AssetPaths.bossScorpionKingSheet,
    frameSize: AssetPaths.bossFrameSize,
    hitboxRadius: 36.0,
    behavior: EnemyBehaviorType.bossEnforcer,
    baseHp: 2200.0,
    baseMoveSpeed: 98.0,
    baseContactDamage: 32.0,
    minSpawnMinute: 6.0,
    spawnWeight: 0,
    xpTier: XpStarTier.gold,
    baseXpReward: 200,
    goldDropChance: 1.0,
    baseGoldAmount: 125,
    isBoss: true,
    inflictsVenom: true,
    dropsBossChest: true,
    knockbackResistance: 0.95,
  );

  static const List<EnemyArchetype> regularEnemies = <EnemyArchetype>[
    bandit,
    scorpion,
    mutantCactus,
    vulture,
    skeletonCowboy,
  ];

  static const List<EnemyArchetype> bosses = <EnemyArchetype>[
    bossSheriffSkull,
    bossScorpionKing,
  ];

  static const List<EnemyArchetype> all = <EnemyArchetype>[
    ...regularEnemies,
    ...bosses,
  ];

  static EnemyArchetype byId(EnemyId id) {
    switch (id) {
      case EnemyId.bandit:
        return bandit;
      case EnemyId.scorpion:
        return scorpion;
      case EnemyId.mutantCactus:
        return mutantCactus;
      case EnemyId.vulture:
        return vulture;
      case EnemyId.skeletonCowboy:
        return skeletonCowboy;
      case EnemyId.bossSheriffSkull:
        return bossSheriffSkull;
      case EnemyId.bossScorpionKing:
        return bossScorpionKing;
    }
  }

  /// Alternates bosses every 3-minute milestone (3:00 -> Sheriff, 6:00 -> Scorpion King, ...).
  static EnemyArchetype bossForIndex(int bossSpawnIndex) =>
      bosses[bossSpawnIndex % bosses.length];
}
