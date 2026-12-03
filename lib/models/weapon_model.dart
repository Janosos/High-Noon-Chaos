import 'dart:convert';

import 'package:flutter/services.dart';

import '../assets/asset_paths.dart';

/// Broad item classification across starter weapons, combinable weapons,
/// passives, and evolved super-weapons.
enum WeaponCategory {
  starterWeapon('starter_weapon'),
  baseWeapon('base_weapon'),
  evolvedWeapon('evolved_weapon'),
  passive('passive');

  const WeaponCategory(this.jsonValue);

  final String jsonValue;

  static WeaponCategory fromJson(String? raw) {
    for (final value in WeaponCategory.values) {
      if (value.jsonValue == raw) {
        return value;
      }
    }
    return WeaponCategory.baseWeapon;
  }
}

/// Gameplay firing / movement archetype used by `WeaponManager` & projectiles.
enum WeaponTrajectoryType {
  linear('linear'),
  piercing('piercing'),
  orbital('orbital'),
  parabolicAoE('parabolic_aoe'),
  boomerangChain('boomerang_chain'),
  turretDeploy('turret_deploy'),
  tongueWhip('tongue_whip'),
  explosiveRocket('explosive_rocket'),
  shotgunCone('shotgun_cone'),
  sonicNova('sonic_nova'),
  recoilPistols('recoil_pistols'),
  burstLine('burst_line'),
  flashbangAoE('flashbang_aoe'),
  meleeClaws('melee_claws'),
  rapierWhip('rapier_whip'),
  hoverboardAura('hoverboard_aura'),
  trickCoinRicochet('trick_coin_ricochet'),
  homingPhantom('homing_phantom'),
  galacticKickGun('galactic_kick_gun');

  const WeaponTrajectoryType(this.jsonValue);

  final String jsonValue;

  static WeaponTrajectoryType fromJson(String? raw) {
    for (final value in WeaponTrajectoryType.values) {
      if (value.jsonValue == raw) {
        return value;
      }
    }
    return WeaponTrajectoryType.linear;
  }
}

/// Stat modifier domain for each of the 8 passive items.
enum PassiveStatType {
  cooldownReduction('cooldown_reduction'),
  burnDamage('burn_damage'),
  magnetRadius('magnet_radius'),
  extraProjectiles('extra_projectiles'),
  moveSpeed('move_speed'),
  maxHpAndArmor('max_hp_and_armor'),
  damageAndCrit('damage_and_crit'),
  goldAndXp('gold_and_xp');

  const PassiveStatType(this.jsonValue);

  final String jsonValue;

  static PassiveStatType fromJson(String? raw) {
    for (final value in PassiveStatType.values) {
      if (value.jsonValue == raw) {
        return value;
      }
    }
    return PassiveStatType.damageAndCrit;
  }
}

/// Per-level numeric parameters of a weapon (Levels 1..5, or Level 1 for Evolved).
class WeaponLevelStats {
  const WeaponLevelStats({
    required this.level,
    required this.damage,
    required this.cooldown,
    required this.projectileCount,
    required this.projectileSpeed,
    required this.areaRadius,
    required this.duration,
    required this.pierceCount,
    required this.bounceCount,
    required this.description,
  });

  factory WeaponLevelStats.fromJson(Map<String, dynamic> json) {
    return WeaponLevelStats(
      level: (json['level'] as num?)?.toInt() ?? 1,
      damage: (json['damage'] as num?)?.toDouble() ?? 15.0,
      cooldown: (json['cooldown'] as num?)?.toDouble() ?? 1.0,
      projectileCount: (json['projectileCount'] as num?)?.toInt() ?? 1,
      projectileSpeed: (json['projectileSpeed'] as num?)?.toDouble() ?? 400.0,
      areaRadius: (json['areaRadius'] as num?)?.toDouble() ?? 16.0,
      duration: (json['duration'] as num?)?.toDouble() ?? 1.5,
      pierceCount: (json['pierceCount'] as num?)?.toInt() ?? 1,
      bounceCount: (json['bounceCount'] as num?)?.toInt() ?? 0,
      description: json['description'] as String? ?? '',
    );
  }

  final int level;
  final double damage;
  final double cooldown;
  final int projectileCount;
  final double projectileSpeed;
  final double areaRadius;
  final double duration;
  final int pierceCount;
  final int bounceCount;
  final String description;
}

/// Complete definition of a starter, combinable, or evolved weapon.
class WeaponDefinition {
  const WeaponDefinition({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.description,
    required this.category,
    required this.trajectory,
    required this.iconAsset,
    required this.projectileAsset,
    required this.maxLevel,
    required this.levels,
    this.secondaryAsset,
    this.evolvesWithPassiveId,
    this.evolvesIntoWeaponId,
  });

  factory WeaponDefinition.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final rawLevels = json['levels'] as List<dynamic>? ?? const <dynamic>[];
    return WeaponDefinition(
      id: id,
      name: json['name'] as String? ?? id,
      subtitle: json['subtitle'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: WeaponCategory.fromJson(json['category'] as String?),
      trajectory: WeaponTrajectoryType.fromJson(json['trajectory'] as String?),
      iconAsset:
          json['iconAsset'] as String? ?? AssetPaths.weaponOrPassiveIcon(id),
      projectileAsset: json['projectileAsset'] as String? ?? AssetPaths.bullet,
      secondaryAsset: json['secondaryAsset'] as String?,
      maxLevel: (json['maxLevel'] as num?)?.toInt() ?? 5,
      evolvesWithPassiveId: json['evolvesWithPassiveId'] as String?,
      evolvesIntoWeaponId: json['evolvesIntoWeaponId'] as String?,
      levels: rawLevels
          .map(
            (entry) => WeaponLevelStats.fromJson(entry as Map<String, dynamic>),
          )
          .toList(growable: false),
    );
  }

  // Classic Starter weapon IDs (7)
  static const String idRevolverAccionSimple = 'revolver_accion_simple';
  static const String idLazoGiratorio = 'lazo_giratorio';
  static const String idRobleFrancotirador = 'rifle_francotirador';
  static const String idRifleFrancotirador = 'rifle_francotirador';
  static const String idDobleRevolver = 'doble_revolver';
  static const String idLenguetazoRapido = 'lenguetazo_rapido';
  static const String idEstucheLanzacohetes = 'estuche_lanzacohetes';
  static const String idCadenaDeFuego = 'cadena_de_fuego';

  // Expansion Starter weapon IDs (22)
  static const String idEscopetaRecortada = 'escopeta_recortada';
  static const String idGritoYodel = 'grito_yodel';
  static const String idDoblesPistolasRetroceso = 'dobles_pistolas_retroceso';
  static const String idEscopetaAbanico = 'escopeta_abanico';
  static const String idRafagaSeisBalas = 'rafaga_seis_balas';
  static const String idRifleRepeticion = 'rifle_repeticion';
  static const String idDisparoRelampago = 'disparo_relampago';
  static const String idGranadaCegadora = 'granada_cegadora';
  static const String idGarrasMordidas = 'garras_mordidas';
  static const String idGarrasYMordidas = 'garras_mordidas';
  static const String idBolsasDineroExplosivas = 'bolsas_dinero_explosivas';
  static const String idBanjoRevolverEspejo = 'banjo_revolver_espejo';
  static const String idBalasDePlata = 'balas_de_plata';
  static const String idWinchesterGiratorio = 'winchester_giratorio';
  static const String idEspadaYLatigo = 'espada_y_latigo';
  static const String idPatinetaFlotante = 'patineta_flotante';
  static const String idMonedaDeRebote = 'moneda_de_rebote';
  static const String idDobleDerringer = 'doble_derringer';
  static const String idPistolaFantasma = 'pistola_fantasma';
  static const String idRevolverColosal = 'revolver_colosal';
  static const String idCanonBrazoCyborg = 'canon_brazo_cyborg';
  static const String idPistolaGalacticaPatada = 'pistola_galactica_patada';
  static const String idDobleCarrilleraCarabina = 'doble_carrillera_carabina';

  // Base combinable weapon IDs
  static const String idDinamita = 'dinamita';
  static const String idBotellaTequila = 'botella_tequila';
  static const String idHerraduraSuerte = 'herradura_suerte';
  static const String idCactusMaceta = 'cactus_maceta';

  // Evolved weapon IDs
  static const String idC4SigloXix = 'c4_siglo_xix';
  static const String idCoctelMolotov = 'coctel_molotov';
  static const String idHerraduraMagnetica = 'herradura_magnetica';
  static const String idCactusGatling = 'cactus_gatling';

  final String id;
  final String name;
  final String subtitle;
  final String description;
  final WeaponCategory category;
  final WeaponTrajectoryType trajectory;
  final String iconAsset;
  final String projectileAsset;
  final String? secondaryAsset;
  final int maxLevel;
  final String? evolvesWithPassiveId;
  final String? evolvesIntoWeaponId;
  final List<WeaponLevelStats> levels;

  bool get isEvolved => category == WeaponCategory.evolvedWeapon;
  bool get isStarter => category == WeaponCategory.starterWeapon;
  bool get canEvolve =>
      evolvesWithPassiveId != null && evolvesIntoWeaponId != null;

  String get iconFlutterPath => AssetPaths.flutterPath(iconAsset);
  String get projectileFlamePath => AssetPaths.flamePath(projectileAsset);

  WeaponLevelStats statsForLevel(int level) {
    if (levels.isEmpty) {
      return const WeaponLevelStats(
        level: 1,
        damage: 20,
        cooldown: 1.0,
        projectileCount: 1,
        projectileSpeed: 450,
        areaRadius: 16,
        duration: 1.5,
        pierceCount: 1,
        bounceCount: 0,
        description: '',
      );
    }
    final clampedIndex = (level - 1).clamp(0, levels.length - 1);
    return levels[clampedIndex];
  }
}

/// Complete definition of one of the 8 passive relics/upgrades.
class PassiveDefinition {
  const PassiveDefinition({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.description,
    required this.iconAsset,
    required this.statType,
    required this.maxLevel,
    required this.bonusPerLevel,
    required this.secondaryBonusPerLevel,
    required this.levelDescriptions,
    this.evolvesWeaponId,
  });

  factory PassiveDefinition.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final rawDescs =
        json['levelDescriptions'] as List<dynamic>? ?? const <dynamic>[];
    return PassiveDefinition(
      id: id,
      name: json['name'] as String? ?? id,
      subtitle: json['subtitle'] as String? ?? '',
      description: json['description'] as String? ?? '',
      iconAsset:
          json['iconAsset'] as String? ?? AssetPaths.weaponOrPassiveIcon(id),
      statType: PassiveStatType.fromJson(json['statType'] as String?),
      maxLevel: (json['maxLevel'] as num?)?.toInt() ?? 5,
      bonusPerLevel: (json['bonusPerLevel'] as num?)?.toDouble() ?? 0.1,
      secondaryBonusPerLevel:
          (json['secondaryBonusPerLevel'] as num?)?.toDouble() ?? 0.0,
      evolvesWeaponId: json['evolvesWeaponId'] as String?,
      levelDescriptions: rawDescs.map((e) => e.toString()).toList(),
    );
  }

  // Canonical Passive IDs (8)
  static const String idRelojBolsillo = 'reloj_bolsillo';
  static const String idCerillos = 'cerillos';
  static const String idIman = 'iman';
  static const String idFertilizante = 'fertilizante';
  static const String idBotasEspuelas = 'botas_espuelas';
  static const String idPlacaHierro = 'placa_hierro';
  static const String idWhiskyAnejo = 'whisky_anejo';
  static const String idBolsaPepitas = 'bolsa_pepitas';

  final String id;
  final String name;
  final String subtitle;
  final String description;
  final String iconAsset;
  final PassiveStatType statType;
  final int maxLevel;
  final double bonusPerLevel;
  final double secondaryBonusPerLevel;
  final String? evolvesWeaponId;
  final List<String> levelDescriptions;

  String get iconFlutterPath => AssetPaths.flutterPath(iconAsset);

  String descriptionForLevel(int level) {
    if (levelDescriptions.isEmpty) {
      return description;
    }
    final index = (level - 1).clamp(0, levelDescriptions.length - 1);
    return levelDescriptions[index];
  }
}

/// Evolution recipe linking a Level-5 base weapon + passive catalyst -> evolved weapon.
class EvolutionRecipe {
  const EvolutionRecipe({
    required this.evolvedWeaponId,
    required this.baseWeaponId,
    required this.requiredPassiveId,
    required this.requiredWeaponLevel,
    required this.description,
  });

  factory EvolutionRecipe.fromJson(Map<String, dynamic> json) {
    return EvolutionRecipe(
      evolvedWeaponId: json['evolvedWeaponId'] as String,
      baseWeaponId: json['baseWeaponId'] as String,
      requiredPassiveId: json['requiredPassiveId'] as String,
      requiredWeaponLevel: (json['requiredWeaponLevel'] as num?)?.toInt() ?? 5,
      description: json['description'] as String? ?? '',
    );
  }

  final String evolvedWeaponId;
  final String baseWeaponId;
  final String requiredPassiveId;
  final int requiredWeaponLevel;
  final String description;
}

/// Poker-card upgrade option presented in `LevelUpOverlay` or Boss Chests.
class UpgradeChoice {
  const UpgradeChoice({
    required this.itemId,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.iconAsset,
    required this.currentLevel,
    required this.nextLevel,
    required this.category,
    this.replacesWeaponId,
    this.synergyPassiveId,
    this.synergyHint,
    this.hasSynergyOwned = false,
    this.isFallbackReward = false,
    this.fallbackGoldAmount = 0,
    this.fallbackHealAmount = 0.0,
    this.immunitySeconds = 0.0,
    this.instantReloadAll = false,
    this.magnetBurstRadius = 0.0,
    this.bonusCritDamagePercent = 0.0,
    this.bonusArmorPercent = 0.0,
    this.bonusCritChancePercent = 0.0,
  });

  static const String idFallbackGoldPouch = 'fallback_gold_pouch';
  static const String idFallbackSarsaparillaHeal = 'fallback_sarsaparilla_heal';
  static const String idBasicImmunity3s = 'basic_immunity_3s';
  static const String idBasicInstantReload = 'basic_instant_reload';
  static const String idBasicLootPulse = 'basic_loot_pulse';
  static const String idBasicCritDamage1Pct = 'basic_crit_damage_1pct';
  static const String idBasicArmor1Pct = 'basic_armor_1pct';
  static const String idBasicCritChance1Pct = 'basic_crit_chance_1pct';

  final String itemId;
  final String title;
  final String subtitle;
  final String description;
  final String iconAsset;
  final int currentLevel;
  final int nextLevel;
  final WeaponCategory category;
  final String? replacesWeaponId;
  final String? synergyPassiveId;

  /// Human-readable synergy / evolution recipe hint displayed on Poker cards.
  final String? synergyHint;

  /// True when the player already owns the matching partner weapon or catalyst passive.
  final bool hasSynergyOwned;

  /// True for instant basic / fallback cards (*+40 de Vida*, *Inmunidad 3s*, *Oro*, etc.).
  final bool isFallbackReward;
  final int fallbackGoldAmount;
  final double fallbackHealAmount;
  final double immunitySeconds;
  final bool instantReloadAll;
  final double magnetBurstRadius;
  final double bonusCritDamagePercent;
  final double bonusArmorPercent;
  final double bonusCritChancePercent;

  bool get isEvolution => category == WeaponCategory.evolvedWeapon;
  bool get isPassive => category == WeaponCategory.passive;
  bool get isNewAcquisition =>
      currentLevel == 0 && !isEvolution && !isFallbackReward;

  String get iconFlutterPath => AssetPaths.flutterPath(iconAsset);
}

/// Catalog of all weapons, passives, and evolution recipes loaded from
/// `assets/data/weapons_evolutions.json`.
class WeaponCatalog {
  WeaponCatalog({
    required List<WeaponDefinition> weapons,
    required List<PassiveDefinition> passives,
    required List<EvolutionRecipe> evolutions,
  }) : weapons = List<WeaponDefinition>.unmodifiable(weapons),
       passives = List<PassiveDefinition>.unmodifiable(passives),
       evolutions = List<EvolutionRecipe>.unmodifiable(evolutions),
       _weaponsById = <String, WeaponDefinition>{
         for (final w in weapons) w.id: w,
       },
       _passivesById = <String, PassiveDefinition>{
         for (final p in passives) p.id: p,
       };

  factory WeaponCatalog.fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final rawWeapons = decoded['weapons'] as List<dynamic>? ?? const <dynamic>[];
    final rawPassives =
        decoded['passives'] as List<dynamic>? ?? const <dynamic>[];
    final rawEvolutions =
        decoded['evolutions'] as List<dynamic>? ?? const <dynamic>[];
    return WeaponCatalog(
      weapons: rawWeapons
          .map((e) => WeaponDefinition.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      passives: rawPassives
          .map((e) => PassiveDefinition.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
      evolutions: rawEvolutions
          .map((e) => EvolutionRecipe.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  factory WeaponCatalog.empty() => WeaponCatalog(
    weapons: const <WeaponDefinition>[],
    passives: const <PassiveDefinition>[],
    evolutions: const <EvolutionRecipe>[],
  );

  static Future<WeaponCatalog> load({AssetBundle? bundle}) async {
    final assetBundle = bundle ?? rootBundle;
    final data = await assetBundle.load(AssetPaths.weaponsEvolutionsJson);
    final raw = utf8.decode(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    return WeaponCatalog.fromJsonString(raw);
  }

  /// Base number of tactical ability groups available at start (`Grupo 1`, `Grupo 2`).
  static const int baseSkillGroupCount = 2;

  /// Default number of tactical ability groups (`Grupo 1`, `Grupo 2`).
  static const int skillGroupCount = baseSkillGroupCount;

  /// Maximum tactical ability groups unlockable in La Cantina (`Grupo 1`..`Grupo 4`).
  static const int maxSkillGroupCount = 4;

  /// Maximum slots inside each ability group (`4` abilities per group).
  static const int slotsPerSkillGroup = 4;

  /// Default total slotted abilities across base groups (`2 * 4 = 8`).
  static const int maxTotalSlottedSkills =
      baseSkillGroupCount * slotsPerSkillGroup;

  /// Maximum total slotted abilities when all 4 groups are unlocked (`4 * 4 = 16`).
  static const int maxExpandedSlottedSkills =
      maxSkillGroupCount * slotsPerSkillGroup;

  /// Maximum simultaneous weapon slots per active group (`4`).
  static const int maxWeaponSlots = slotsPerSkillGroup;

  /// Maximum simultaneous passive slots per active group (`4`).
  static const int maxPassiveSlots = slotsPerSkillGroup;

  final List<WeaponDefinition> weapons;
  final List<PassiveDefinition> passives;
  final List<EvolutionRecipe> evolutions;
  final Map<String, WeaponDefinition> _weaponsById;
  final Map<String, PassiveDefinition> _passivesById;

  List<WeaponDefinition> get starterWeapons => weapons
      .where((w) => w.category == WeaponCategory.starterWeapon)
      .toList(growable: false);

  List<WeaponDefinition> get combinableBaseWeapons => weapons
      .where((w) => w.category == WeaponCategory.baseWeapon)
      .toList(growable: false);

  List<WeaponDefinition> get evolvedWeapons => weapons
      .where((w) => w.category == WeaponCategory.evolvedWeapon)
      .toList(growable: false);

  WeaponDefinition? weaponById(String id) => _weaponsById[id];
  PassiveDefinition? passiveById(String id) => _passivesById[id];

  /// Returns all evolution recipes currently satisfied by [weaponLevels] and
  /// [passiveLevels] that have not yet been evolved.
  List<EvolutionRecipe> findReadyEvolutions({
    required Map<String, int> weaponLevels,
    required Map<String, int> passiveLevels,
  }) {
    final ready = <EvolutionRecipe>[];
    for (final recipe in evolutions) {
      if (weaponLevels.containsKey(recipe.evolvedWeaponId)) {
        continue;
      }
      final baseLevel = weaponLevels[recipe.baseWeaponId] ?? 0;
      final passiveLevel = passiveLevels[recipe.requiredPassiveId] ?? 0;
      if (baseLevel >= recipe.requiredWeaponLevel && passiveLevel >= 1) {
        ready.add(recipe);
      }
    }
    return ready;
  }
}
