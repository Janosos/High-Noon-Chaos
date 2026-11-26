import 'dart:convert';

import 'package:flutter/services.dart';

import '../assets/asset_paths.dart';

/// Base combat and movement attributes of a cowboy character.
class CharacterStats {
  const CharacterStats({
    required this.maxHp,
    required this.moveSpeed,
    required this.damageMultiplier,
    required this.attackSpeedMultiplier,
    required this.pickupRadius,
    required this.armor,
    required this.critChance,
  });

  factory CharacterStats.fromJson(Map<String, dynamic> json) {
    return CharacterStats(
      maxHp: (json['maxHp'] as num?)?.toDouble() ?? 100.0,
      moveSpeed: (json['moveSpeed'] as num?)?.toDouble() ?? 160.0,
      damageMultiplier: (json['damageMultiplier'] as num?)?.toDouble() ?? 1.0,
      attackSpeedMultiplier:
          (json['attackSpeedMultiplier'] as num?)?.toDouble() ?? 1.0,
      pickupRadius: (json['pickupRadius'] as num?)?.toDouble() ?? 85.0,
      armor: (json['armor'] as num?)?.toDouble() ?? 0.0,
      critChance: (json['critChance'] as num?)?.toDouble() ?? 0.05,
    );
  }

  final double maxHp;
  final double moveSpeed;
  final double damageMultiplier;
  final double attackSpeedMultiplier;
  final double pickupRadius;
  final double armor;
  final double critChance;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'maxHp': maxHp,
    'moveSpeed': moveSpeed,
    'damageMultiplier': damageMultiplier,
    'attackSpeedMultiplier': attackSpeedMultiplier,
    'pickupRadius': pickupRadius,
    'armor': armor,
    'critChance': critChance,
  };
}

/// Signature passive trait unique to each parody Western hero.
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

  /// Arturo Morgán ("Tengo un Plan") & Gringo ("Suerte"): bonus gold earned.
  final double goldMultiplierBonus;

  /// Arturo Morgán ("Tengo un Plan") & Jinete: enemy spawn density modifier.
  final double enemyDensityBonus;

  /// El Comisario Leño ("Serpiente en la Bota"): summons venom snake every 10s.
  final double snakeSummonIntervalSeconds;

  /// El Tipo Sin Apodo ("Mirada de Acero"): seconds standing still (`1.0`).
  final double stationaryThresholdSeconds;

  /// El Tipo Sin Apodo ("Mirada de Acero"): fire-rate multiplier (`2.0`).
  final double stationaryFireRateMultiplier;

  /// Yango el Desencadenado ("Furia Desencadenada"): max bonus fire-rate at low HP.
  final double missingHpMaxFireRateBonus;

  /// Yango el Desencadenado ("Furia Desencadenada"): max bonus crit chance at low HP.
  final double missingHpMaxCritBonus;

  /// Gringo el Camaleón ("Suerte / Esquiva Alta"): chance (`0.0..0.60`) to evade contact hits.
  final double dodgeChance;

  /// El Mariachi Solitario ("Serenata Explosiva"): bonus AoE / orbital radius (`+25%`).
  final double areaRadiusBonus;

  /// El Mariachi Solitario ("Serenata Explosiva"): every N shots triggers a fiesta shockwave.
  final int fiestaShockwaveEveryNShots;

  /// El Jinete Calavera ("Espíritu de Venganza"): AoE fire blast damage when enemies die.
  final double vengeanceEmberExplosionDamage;

  bool get summonsVenomSnake => snakeSummonIntervalSeconds > 0;
  bool get hasStationaryFocus =>
      stationaryThresholdSeconds > 0 && stationaryFireRateMultiplier > 1.0;
  bool get hasUnchainedFury => missingHpMaxFireRateBonus > 0;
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
    'dodgeChance': dodgeChance,
    'areaRadiusBonus': areaRadiusBonus,
    'fiestaShockwaveEveryNShots': fiestaShockwaveEveryNShots,
    'vengeanceEmberExplosionDamage': vengeanceEmberExplosionDamage,
  };
}

/// Complete definition of a playable or expansion Western character.
class CharacterModel {
  const CharacterModel({
    required this.id,
    required this.name,
    required this.title,
    required this.lore,
    required this.isPlayableMvp,
    required this.unlockCost,
    required this.startingWeaponId,
    required this.portraitAsset,
    required this.spriteSheetAsset,
    required this.stats,
    required this.passive,
  });

  factory CharacterModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String;
    return CharacterModel(
      id: id,
      name: json['name'] as String? ?? id,
      title: json['title'] as String? ?? '',
      lore: json['lore'] as String? ?? '',
      isPlayableMvp: json['isPlayableMvp'] as bool? ?? false,
      unlockCost: (json['unlockCost'] as num?)?.toInt() ?? 0,
      startingWeaponId:
          json['startingWeaponId'] as String? ?? 'revolver_accion_simple',
      portraitAsset:
          json['portraitAsset'] as String? ??
          AssetPaths.portraitForCharacter(id),
      spriteSheetAsset:
          json['spriteSheetAsset'] as String? ??
          AssetPaths.sheetForCharacter(id),
      stats: CharacterStats.fromJson(
        json['stats'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
      passive: CharacterPassive.fromJson(
        json['passive'] as Map<String, dynamic>? ?? const <String, dynamic>{},
      ),
    );
  }

  /// Canonical MVP playable IDs.
  static const String idArturoMorgan = 'arturo_morgan';
  static const String idComisarioLeno = 'comisario_leno';
  static const String idTipoSinApodo = 'tipo_sin_apodo';

  /// Expansion roster IDs (`isPlayableMvp == false`).
  static const String idYangoDesencadenado = 'yango_desencadenado';
  static const String idGringoCamaleon = 'gringo_camaleon';
  static const String idMariachiSolitario = 'mariachi_solitario';
  static const String idJineteCalavera = 'jinete_calavera';

  final String id;
  final String name;
  final String title;
  final String lore;
  final bool isPlayableMvp;
  final int unlockCost;
  final String startingWeaponId;
  final String portraitAsset;
  final String spriteSheetAsset;
  final CharacterStats stats;
  final CharacterPassive passive;

  bool get isFreeByDefault => unlockCost <= 0 && isPlayableMvp;

  String get portraitFlutterPath => AssetPaths.flutterPath(portraitAsset);
  String get spriteSheetFlamePath => AssetPaths.flamePath(spriteSheetAsset);

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'name': name,
    'title': title,
    'lore': lore,
    'isPlayableMvp': isPlayableMvp,
    'unlockCost': unlockCost,
    'startingWeaponId': startingWeaponId,
    'portraitAsset': portraitAsset,
    'spriteSheetAsset': spriteSheetAsset,
    'stats': stats.toJson(),
    'passive': passive.toJson(),
  };
}

/// In-memory catalog of all characters loaded from `assets/data/characters.json`.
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
        isPlayableMvp: true,
        unlockCost: 0,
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
    final raw = await assetBundle.loadString(AssetPaths.charactersJson);
    return CharacterCatalog.fromJsonString(raw);
  }

  final List<CharacterModel> all;
  final Map<String, CharacterModel> _byId;

  List<CharacterModel> get playableMvp =>
      all.where((c) => c.isPlayableMvp).toList(growable: false);

  List<CharacterModel> get expansionRoster =>
      all.where((c) => !c.isPlayableMvp).toList(growable: false);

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
