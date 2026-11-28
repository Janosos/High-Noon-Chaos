import 'dart:convert';

import 'package:flutter/services.dart';

import '../assets/asset_paths.dart';

/// Character rarity tiers used by the Vintage Saloon Slot Machine and Wanted
/// Poster frames, with exact weighted gacha probabilities:
/// - Común (`common`): 50%
/// - Raro (`rare`): 30%
/// - Épico (`epic`): 15%
/// - Legendario (`legendary`): 5%
enum CharacterRarity {
  common(
    jsonKey: 'common',
    displayLabel: 'COMÚN',
    dropWeight: 0.50,
    duplicateGoldReward: 100,
    crossWeaponGoldCost: 300,
  ),
  rare(
    jsonKey: 'rare',
    displayLabel: 'RARO',
    dropWeight: 0.30,
    duplicateGoldReward: 200,
    crossWeaponGoldCost: 450,
  ),
  epic(
    jsonKey: 'epic',
    displayLabel: 'ÉPICO',
    dropWeight: 0.15,
    duplicateGoldReward: 350,
    crossWeaponGoldCost: 600,
  ),
  legendary(
    jsonKey: 'legendary',
    displayLabel: 'LEGENDARIO',
    dropWeight: 0.05,
    duplicateGoldReward: 600,
    crossWeaponGoldCost: 800,
  );

  const CharacterRarity({
    required this.jsonKey,
    required this.displayLabel,
    required this.dropWeight,
    required this.duplicateGoldReward,
    required this.crossWeaponGoldCost,
  });

  final String jsonKey;
  final String displayLabel;
  final double dropWeight;
  final int duplicateGoldReward;
  final int crossWeaponGoldCost;

  String get wantedFrameAsset => AssetPaths.wantedFrameForRarity(jsonKey);

  static CharacterRarity fromJson(String? raw) {
    for (final value in CharacterRarity.values) {
      if (value.jsonKey == raw) {
        return value;
      }
    }
    return CharacterRarity.common;
  }
}

/// Canonical `baseStats` schema (`hp`, `speed`, `luck`, `armor`, `might`) plus
/// combat attributes consumed by `PlayerComponent` and `WeaponManager`.
class CharacterStats {
  const CharacterStats({
    required this.maxHp,
    required this.moveSpeed,
    required this.damageMultiplier,
    required this.attackSpeedMultiplier,
    required this.pickupRadius,
    required this.armor,
    required this.critChance,
    this.luck = 0.0,
  });

  factory CharacterStats.fromJson(Map<String, dynamic> json) {
    final hp =
        (json['hp'] as num?)?.toDouble() ??
        (json['maxHp'] as num?)?.toDouble() ??
        100.0;
    final speed =
        (json['speed'] as num?)?.toDouble() ??
        (json['moveSpeed'] as num?)?.toDouble() ??
        165.0;
    final might =
        (json['might'] as num?)?.toDouble() ??
        (json['damageMultiplier'] as num?)?.toDouble() ??
        1.0;
    final luck = (json['luck'] as num?)?.toDouble() ?? 0.0;
    final armor = (json['armor'] as num?)?.toDouble() ?? 0.0;
    final attackSpeed =
        (json['attackSpeed'] as num?)?.toDouble() ??
        (json['attackSpeedMultiplier'] as num?)?.toDouble() ??
        1.0;
    final pickupRadius = (json['pickupRadius'] as num?)?.toDouble() ?? 88.0;
    final crit =
        (json['critChance'] as num?)?.toDouble() ??
        (0.06 + luck * 0.12).clamp(0.04, 0.65);

    return CharacterStats(
      maxHp: hp,
      moveSpeed: speed,
      damageMultiplier: might,
      attackSpeedMultiplier: attackSpeed,
      pickupRadius: pickupRadius,
      armor: armor,
      critChance: crit,
      luck: luck,
    );
  }

  final double maxHp;
  final double moveSpeed;
  final double damageMultiplier;
  final double attackSpeedMultiplier;
  final double pickupRadius;
  final double armor;
  final double critChance;
  final double luck;

  /// Canonical aliases matching the expansion data contract (`hp`, `speed`, `might`).
  double get hp => maxHp;
  double get speed => moveSpeed;
  double get might => damageMultiplier;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'hp': maxHp,
    'speed': moveSpeed,
    'luck': luck,
    'armor': armor,
    'might': damageMultiplier,
    'attackSpeedMultiplier': attackSpeedMultiplier,
    'pickupRadius': pickupRadius,
    'critChance': critChance,
  };
}

/// Signature passive trait metadata & numeric parameters for modular
/// `HeroPassiveBehavior` strategies.
class CharacterPassive {
  const CharacterPassive({
    required this.id,
    required this.name,
    required this.description,
    this.goldMultiplierBonus = 0.0,
    this.enemyDensityBonus = 0.0,
    this.snakeSummonIntervalSeconds = 0.0,
    this.stationaryThresholdSeconds = 0.0,
    this.stationaryFireRateMultiplier = 1.0,
    this.missingHpMaxFireRateBonus = 0.0,
    this.missingHpMaxCritBonus = 0.0,
    this.missingHpMaxDamageBonus = 0.0,
    this.dodgeChance = 0.0,
    this.areaRadiusBonus = 0.0,
    this.fiestaShockwaveEveryNShots = 0,
    this.vengeanceEmberExplosionDamage = 0.0,
  });

  factory CharacterPassive.fromJson(Map<String, dynamic> json) {
    return CharacterPassive(
      id: json['id'] as String? ?? 'unknown_passive',
      name: json['name'] as String? ?? 'Pasiva',
      description: json['description'] as String? ?? '',
      goldMultiplierBonus:
          (json['goldMultiplierBonus'] as num?)?.toDouble() ?? 0.0,
      enemyDensityBonus: (json['enemyDensityBonus'] as num?)?.toDouble() ?? 0.0,
      snakeSummonIntervalSeconds:
          (json['snakeSummonIntervalSeconds'] as num?)?.toDouble() ?? 0.0,
      stationaryThresholdSeconds:
          (json['stationaryThresholdSeconds'] as num?)?.toDouble() ?? 0.0,
      stationaryFireRateMultiplier:
          (json['stationaryFireRateMultiplier'] as num?)?.toDouble() ?? 1.0,
      missingHpMaxFireRateBonus:
          (json['missingHpMaxFireRateBonus'] as num?)?.toDouble() ?? 0.0,
      missingHpMaxCritBonus:
          (json['missingHpMaxCritBonus'] as num?)?.toDouble() ?? 0.0,
      missingHpMaxDamageBonus:
          (json['missingHpMaxDamageBonus'] as num?)?.toDouble() ?? 0.0,
      dodgeChance: (json['dodgeChance'] as num?)?.toDouble() ?? 0.0,
      areaRadiusBonus: (json['areaRadiusBonus'] as num?)?.toDouble() ?? 0.0,
      fiestaShockwaveEveryNShots:
          (json['fiestaShockwaveEveryNShots'] as num?)?.toInt() ?? 0,
      vengeanceEmberExplosionDamage:
          (json['vengeanceEmberExplosionDamage'] as num?)?.toDouble() ?? 0.0,
    );
  }

  final String id;
  final String name;
  final String description;
  final double goldMultiplierBonus;
  final double enemyDensityBonus;
  final double snakeSummonIntervalSeconds;
  final double stationaryThresholdSeconds;
  final double stationaryFireRateMultiplier;
  final double missingHpMaxFireRateBonus;
  final double missingHpMaxCritBonus;
  final double missingHpMaxDamageBonus;
  final double dodgeChance;
  final double areaRadiusBonus;
  final int fiestaShockwaveEveryNShots;
  final double vengeanceEmberExplosionDamage;

  bool get summonsVenomSnake => snakeSummonIntervalSeconds > 0;
  bool get hasStationaryFocus =>
      stationaryThresholdSeconds > 0 && stationaryFireRateMultiplier > 1.0;
  bool get hasUnchainedFury =>
      missingHpMaxFireRateBonus > 0 || missingHpMaxDamageBonus > 0;
  bool get hasDodge => dodgeChance > 0;
  bool get hasFiestaShockwave => fiestaShockwaveEveryNShots > 0;
  bool get hasVengeanceEmbers => vengeanceEmberExplosionDamage > 0;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'description': description,
    'goldMultiplierBonus': goldMultiplierBonus,
    'enemyDensityBonus': enemyDensityBonus,
    'snakeSummonIntervalSeconds': snakeSummonIntervalSeconds,
    'stationaryThresholdSeconds': stationaryThresholdSeconds,
    'stationaryFireRateMultiplier': stationaryFireRateMultiplier,
    'missingHpMaxFireRateBonus': missingHpMaxFireRateBonus,
    'missingHpMaxCritBonus': missingHpMaxCritBonus,
    'missingHpMaxDamageBonus': missingHpMaxDamageBonus,
    'dodgeChance': dodgeChance,
    'areaRadiusBonus': areaRadiusBonus,
    'fiestaShockwaveEveryNShots': fiestaShockwaveEveryNShots,
    'vengeanceEmberExplosionDamage': vengeanceEmberExplosionDamage,
  };
}

/// Complete definition of one of the 29 playable Western characters.
///
/// **No individual gold price (`unlockCost` removed):** `arturo_morgan` is
/// unlocked by default, while all other cowboys are unlocked exclusively via
/// the Vintage Saloon Slot Machine (`SaloonSlotMachineService`).
class CharacterModel {
  const CharacterModel({
    required this.id,
    required this.name,
    required this.title,
    required this.lore,
    required this.rarity,
    required this.startingWeaponId,
    required this.portraitAsset,
    required this.spriteSheetAsset,
    required this.stats,
    required this.passive,
    this.isUnlockedByDefault = false,
  });

  factory CharacterModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final rawBaseStats =
        (json['baseStats'] as Map<String, dynamic>?) ??
        (json['stats'] as Map<String, dynamic>?) ??
        const <String, dynamic>{};

    final rawPassiveMap = json['passive'] as Map<String, dynamic>?;
    final CharacterPassive resolvedPassive;
    if (rawPassiveMap != null) {
      resolvedPassive = CharacterPassive.fromJson(<String, dynamic>{
        'id': json['passiveId'] ?? rawPassiveMap['id'] ?? 'unknown_passive',
        'name': json['passiveName'] ?? rawPassiveMap['name'] ?? 'Pasiva',
        'description':
            json['passiveDescription'] ?? rawPassiveMap['description'] ?? '',
        ...rawPassiveMap,
      });
    } else {
      resolvedPassive = CharacterPassive(
        id: json['passiveId'] as String? ?? 'unknown_passive',
        name: json['passiveName'] as String? ?? 'Pasiva',
        description: json['passiveDescription'] as String? ?? '',
      );
    }

    final resolvedSheet =
        (json['spritePath'] as String?) ??
        (json['spriteSheetAsset'] as String?) ??
        AssetPaths.sheetForCharacter(id);

    return CharacterModel(
      id: id,
      name: json['name'] as String? ?? id,
      title: json['title'] as String? ?? '',
      lore: json['lore'] as String? ?? '',
      rarity: CharacterRarity.fromJson(json['rarity'] as String?),
      isUnlockedByDefault:
          (json['isUnlockedByDefault'] as bool?) ?? (id == idArturoMorgan),
      startingWeaponId:
          json['startingWeaponId'] as String? ?? 'revolver_accion_simple',
      portraitAsset:
          json['portraitAsset'] as String? ??
          AssetPaths.portraitForCharacter(id),
      spriteSheetAsset: resolvedSheet,
      stats: CharacterStats.fromJson(rawBaseStats),
      passive: resolvedPassive,
    );
  }

  // Classic 7 Cowboy IDs
  static const String idArturoMorgan = 'arturo_morgan';
  static const String idComisarioLeno = 'comisario_leno';
  static const String idTipoSinApodo = 'tipo_sin_apodo';
  static const String idYangoDesencadenado = 'yango_desencadenado';
  static const String idGringoCamaleon = 'gringo_camaleon';
  static const String idMariachiSolitario = 'mariachi_solitario';
  static const String idJineteCalavera = 'jinete_calavera';

  // Common Batch (6)
  static const String idJuanMarston = 'juan_marston';
  static const String idVaqueritaYodel = 'vaquerita_yodel';
  static const String idSamBigotes = 'sam_bigotes';
  static const String idCormanoRosa = 'cormano_rosa';
  static const String idPoltGalan = 'polt_galan';
  static const String idSaraFuria = 'sara_furia';

  // Rare Batch (7)
  static const String idLucasSuertudo = 'lucas_suertudo';
  static const String idJessieMediodia = 'jessie_mediodia';
  static const String idChupacabras = 'chupacabras';
  static const String idDonPlanes = 'don_planes';
  static const String idBusterCantante = 'buster_cantante';
  static const String idVaqueroAntifaz = 'vaquero_antifaz';
  static const String idGalloTuerto = 'gallo_tuerto';

  // Epic Batch (5)
  static const String idElZorrillo = 'el_zorrillo';
  static const String idMartinFuturo = 'martin_futuro';
  static const String idFierroNegro = 'fierro_negro';
  static const String idDocFeriado = 'doc_feriado';
  static const String idCaballoEntero = 'caballo_entero';

  // Legendary Batch (4)
  static const String idTifonRojo = 'tifon_rojo';
  static const String idBotasAcero = 'botas_acero';
  static const String idEspikeEspacial = 'espike_espacial';
  static const String idDonCentauro = 'don_centauro';

  final String id;
  final String name;
  final String title;
  final String lore;
  final CharacterRarity rarity;
  final bool isUnlockedByDefault;
  final String startingWeaponId;
  final String portraitAsset;
  final String spriteSheetAsset;
  final CharacterStats stats;
  final CharacterPassive passive;

  /// Canonical field aliases matching expansion contract.
  CharacterStats get baseStats => stats;
  String get passiveId => passive.id;
  String get passiveDescription => passive.description;
  String get spritePath => spriteSheetAsset;

  /// Every cowboy in the 29-hero roster is playable once unlocked.
  bool get isPlayableMvp => true;
  bool get isFreeByDefault => isUnlockedByDefault;

  String get portraitFlutterPath => AssetPaths.flutterPath(portraitAsset);
  String get spriteSheetFlamePath => AssetPaths.flamePath(spriteSheetAsset);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'title': title,
    'lore': lore,
    'rarity': rarity.jsonKey,
    'isUnlockedByDefault': isUnlockedByDefault,
    'baseStats': stats.toJson(),
    'startingWeaponId': startingWeaponId,
    'passiveId': passive.id,
    'passiveName': passive.name,
    'passiveDescription': passive.description,
    'spritePath': spriteSheetAsset,
    'portraitAsset': portraitAsset,
    'passive': passive.toJson(),
  };
}

/// In-memory catalog of all 29 characters loaded from `assets/data/characters.json`.
class CharacterCatalog {
  CharacterCatalog(List<CharacterModel> characters)
    : all = List<CharacterModel>.unmodifiable(characters),
      _byId = <String, CharacterModel>{
        for (final character in characters) character.id: character,
      };

  factory CharacterCatalog.fromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    final list = decoded['characters'] as List<dynamic>? ?? const <dynamic>[];
    return CharacterCatalog(
      list
          .map((item) => CharacterModel.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  /// Fallback single-hero catalog before async asset bundle load completes.
  factory CharacterCatalog.fallback() {
    return CharacterCatalog(const <CharacterModel>[
      CharacterModel(
        id: CharacterModel.idArturoMorgan,
        name: 'Arturo Morgán',
        title: 'El Forajido con un Plan',
        lore:
            'Siempre jura que solo falta un último golpe antes de retirarse a sembrar mangos en Tahití.',
        rarity: CharacterRarity.common,
        isUnlockedByDefault: true,
        startingWeaponId: 'revolver_accion_simple',
        portraitAsset: AssetPaths.portraitArturoMorgan,
        spriteSheetAsset: AssetPaths.arturoMorganSheet,
        stats: CharacterStats(
          maxHp: 120.0,
          moveSpeed: 165.0,
          damageMultiplier: 1.0,
          attackSpeedMultiplier: 1.0,
          pickupRadius: 85.0,
          armor: 0.0,
          critChance: 0.08,
        ),
        passive: CharacterPassive(
          id: 'tengo_un_plan',
          name: 'Tengo un Plan',
          description: '+15% oro ganado y +10% densidad de enemigos.',
          goldMultiplierBonus: 0.15,
          enemyDensityBonus: 0.10,
        ),
      ),
    ]);
  }

  static Future<CharacterCatalog> load({AssetBundle? bundle}) async {
    final assetBundle = bundle ?? rootBundle;
    final data = await assetBundle.load(AssetPaths.charactersJson);
    final raw = utf8.decode(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    return CharacterCatalog.fromJsonString(raw);
  }

  final List<CharacterModel> all;
  final Map<String, CharacterModel> _byId;

  List<CharacterModel> get playableMvp => all;

  /// Characters obtainable through the Saloon Slot Machine (`28` unlockable + duplicates).
  List<CharacterModel> get slotMachinePool =>
      all.where((c) => !c.isUnlockedByDefault).toList(growable: false);

  List<CharacterModel> byRarity(CharacterRarity rarity) =>
      all.where((c) => c.rarity == rarity).toList(growable: false);

  CharacterModel? maybeById(String id) {
    if (id == 'yango') {
      return _byId[CharacterModel.idYangoDesencadenado];
    }
    return _byId[id];
  }

  CharacterModel byId(String id) =>
      maybeById(id) ??
      _byId[CharacterModel.idArturoMorgan] ??
      CharacterCatalog.fallback().all.first;
}
