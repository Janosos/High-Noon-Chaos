import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../assets/asset_paths.dart';
import 'character_model.dart';
import 'weapon_model.dart';

/// Permanent Cantina upgrade categories purchasable **independently per character**
/// with gold between runs.
enum CantinaUpgradeType {
  damage(
    storageKey: 'cantina_damage_lvl',
    title: 'Pólvora Fina',
    statLabel: 'Daño',
    description: '+2.5% daño global por nivel para este vaquero.',
    maxLevel: 10,
    baseCost: 160,
    costStep: 140,
    bonusPerLevel: 0.025,
  ),
  maxHp(
    storageKey: 'cantina_max_hp_lvl',
    title: 'Zarzaparrilla Doble',
    statLabel: 'Vida Máx',
    description: '+8 puntos de vida máxima por nivel para este vaquero.',
    maxLevel: 10,
    baseCost: 140,
    costStep: 120,
    bonusPerLevel: 8.0,
  ),
  moveSpeed(
    storageKey: 'cantina_move_speed_lvl',
    title: 'Espuelas de Plata',
    statLabel: 'Velocidad',
    description: '+2% velocidad de movimiento por nivel para este vaquero.',
    maxLevel: 10,
    baseCost: 150,
    costStep: 130,
    bonusPerLevel: 0.02,
  ),
  magnet(
    storageKey: 'cantina_magnet_lvl',
    title: 'Herradura Imantada',
    statLabel: 'Imán',
    description: '+6% radio de recolección de XP y oro por nivel.',
    maxLevel: 10,
    baseCost: 130,
    costStep: 110,
    bonusPerLevel: 0.06,
  ),
  greed(
    storageKey: 'cantina_greed_lvl',
    title: 'As bajo la Manga',
    statLabel: 'Codicia / Oro',
    description: '+5% oro obtenido por nivel con este vaquero.',
    maxLevel: 10,
    baseCost: 180,
    costStep: 160,
    bonusPerLevel: 0.05,
  );

  const CantinaUpgradeType({
    required this.storageKey,
    required this.title,
    required this.statLabel,
    required this.description,
    required this.maxLevel,
    required this.baseCost,
    required this.costStep,
    required this.bonusPerLevel,
  });

  final String storageKey;
  final String title;
  final String statLabel;
  final String description;
  final int maxLevel;
  final int baseCost;
  final int costStep;
  final double bonusPerLevel;

  int costForNextLevel(int currentLevel) =>
      baseCost + (currentLevel * costStep);
}

/// Signature weapon/ability belonging to any of the 29 cowboys that OTHER
/// cowboys can purchase in their own Cantina so it can appear randomly in
/// Level-Up Poker cards during runs.
class CantinaCrossWeaponOffer {
  const CantinaCrossWeaponOffer({
    required this.weaponId,
    required this.weaponName,
    required this.ownerCharacterId,
    required this.ownerCharacterName,
    required this.description,
    required this.iconAsset,
    required this.goldCost,
  });

  final String weaponId;
  final String weaponName;
  final String ownerCharacterId;
  final String ownerCharacterName;
  final String description;
  final String iconAsset;
  final int goldCost;

  static const List<CantinaCrossWeaponOffer> all = <CantinaCrossWeaponOffer>[
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idRevolverAccionSimple,
      weaponName: 'Revólver de Acción Simple',
      ownerCharacterId: CharacterModel.idArturoMorgan,
      ownerCharacterName: 'Arthur Morgan',
      description: 'Añade el revólver clásico de Arthur Morgan a tus cartas aleatorias.',
      iconAsset: AssetPaths.iconRevolverAccionSimple,
      goldCost: 300,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idLazoGiratorio,
      weaponName: 'Lazo Giratorio',
      ownerCharacterId: CharacterModel.idComisarioLeno,
      ownerCharacterName: 'Woody',
      description: 'Añade el lazo orbital de Woody a tus cartas de nivel.',
      iconAsset: AssetPaths.iconLazoGiratorio,
      goldCost: 350,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idRifleFrancotirador,
      weaponName: 'Rifle de Francotirador',
      ownerCharacterId: CharacterModel.idTipoSinApodo,
      ownerCharacterName: 'Clint Eastwood',
      description: 'Añade el rifle perforante de alto calibre a tu baraja.',
      iconAsset: AssetPaths.iconRifleFrancotirador,
      goldCost: 450,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idDobleRevolver,
      weaponName: 'Doble Revólver',
      ownerCharacterId: CharacterModel.idYangoDesencadenado,
      ownerCharacterName: 'Django',
      description: 'Añade la salva doble de revólveres de Django a tus cartas.',
      iconAsset: AssetPaths.iconDobleRevolver,
      goldCost: 450,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idLenguetazoRapido,
      weaponName: 'Lengüetazo Rápido',
      ownerCharacterId: CharacterModel.idGringoCamaleon,
      ownerCharacterName: 'Rango',
      description: 'Añade el latigazo atrae-botín de Rango a tus cartas.',
      iconAsset: AssetPaths.iconLenguetazoRapido,
      goldCost: 600,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idEstucheLanzacohetes,
      weaponName: 'Estuche Lanzacohetes',
      ownerCharacterId: CharacterModel.idMariachiSolitario,
      ownerCharacterName: 'El Mariachi',
      description: 'Añade los cohetes explosivos de El Mariachi a tu baraja.',
      iconAsset: AssetPaths.iconEstucheLanzacohetes,
      goldCost: 600,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idCadenaDeFuego,
      weaponName: 'Cadena de Fuego',
      ownerCharacterId: CharacterModel.idJineteCalavera,
      ownerCharacterName: 'Ghost Rider',
      description: 'Añade la cadena ígnea orbital de Ghost Rider a tus cartas.',
      iconAsset: AssetPaths.iconCadenaDeFuego,
      goldCost: 800,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idEscopetaRecortada,
      weaponName: 'Escopeta Recortada',
      ownerCharacterId: CharacterModel.idJuanMarston,
      ownerCharacterName: 'John Marston',
      description: 'Perdigonazo corto de alto empuje en tus cartas.',
      iconAsset: AssetPaths.iconEscopetaRecortada,
      goldCost: 300,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idGritoYodel,
      weaponName: 'Grito Yodel',
      ownerCharacterId: CharacterModel.idVaqueritaYodel,
      ownerCharacterName: 'Jessie',
      description: 'Ondas sónicas circulares de Jessie en tu baraja.',
      iconAsset: AssetPaths.iconGritoYodel,
      goldCost: 300,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idDoblesPistolasRetroceso,
      weaponName: 'Dobles Pistolas de Retroceso',
      ownerCharacterId: CharacterModel.idSamBigotes,
      ownerCharacterName: 'Yosemite Sam',
      description: 'Disparos explosivos con impulso de retroceso.',
      iconAsset: AssetPaths.iconDoblesPistolasRetroceso,
      goldCost: 300,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idEscopetaAbanico,
      weaponName: 'Escopeta de Abanico',
      ownerCharacterId: CharacterModel.idCormanoRosa,
      ownerCharacterName: 'Cormano',
      description: 'Abanico ancho de 5 perdigones rosados.',
      iconAsset: AssetPaths.iconEscopetaAbanico,
      goldCost: 300,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idRafagaSeisBalas,
      weaponName: 'Ráfaga de 6 Balas',
      ownerCharacterId: CharacterModel.idPoltGalan,
      ownerCharacterName: 'Colt',
      description: 'Descarga veloz de 6 balas en línea recta.',
      iconAsset: AssetPaths.iconRafagaSeisBalas,
      goldCost: 300,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idRifleRepeticion,
      weaponName: 'Rifle de Repetición',
      ownerCharacterId: CharacterModel.idSaraFuria,
      ownerCharacterName: 'Sadie Adler',
      description: 'Rifle de palanca veloz y perforante.',
      iconAsset: AssetPaths.iconRifleRepeticion,
      goldCost: 300,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idDisparoRelampago,
      weaponName: 'Disparo Relámpago',
      ownerCharacterId: CharacterModel.idLucasSuertudo,
      ownerCharacterName: 'Lucky Luke',
      description: 'Tiro supersónico instantáneo de precisión.',
      iconAsset: AssetPaths.iconDisparoRelampago,
      goldCost: 450,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idGranadaCegadora,
      weaponName: 'Granada Cegadora',
      ownerCharacterId: CharacterModel.idJessieMediodia,
      ownerCharacterName: 'Cole Cassidy',
      description: 'Granada de luz que daña y aturde hordas.',
      iconAsset: AssetPaths.iconGranadaCegadora,
      goldCost: 450,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idGarrasYMordidas,
      weaponName: 'Garras y Mordidas',
      ownerCharacterId: CharacterModel.idChupacabras,
      ownerCharacterName: 'El Chupacabras',
      description: 'Zarpazos feroces cuerpo a cuerpo en área.',
      iconAsset: AssetPaths.iconGarrasMordidas,
      goldCost: 450,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idBolsasDineroExplosivas,
      weaponName: 'Bolsas de Dinero Explosivas',
      ownerCharacterId: CharacterModel.idDonPlanes,
      ownerCharacterName: 'Dutch van der Linde',
      description: 'Bolsas cargadas de monedas y pólvora.',
      iconAsset: AssetPaths.iconBolsasDineroExplosivas,
      goldCost: 450,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idBanjoRevolverEspejo,
      weaponName: 'Banjo y Revólver de Espejo',
      ownerCharacterId: CharacterModel.idBusterCantante,
      ownerCharacterName: 'Buster Scruggs',
      description: 'Balas cantarinas con rebote de espejo.',
      iconAsset: AssetPaths.iconBanjoRevolverEspejo,
      goldCost: 450,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idBalasDePlata,
      weaponName: 'Balas de Plata',
      ownerCharacterId: CharacterModel.idVaqueroAntifaz,
      ownerCharacterName: 'El Llanero Solitario',
      description: 'Proyectiles de plata pura perforantes.',
      iconAsset: AssetPaths.iconBalasDePlata,
      goldCost: 450,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idWinchesterGiratorio,
      weaponName: 'Winchester Giratorio',
      ownerCharacterId: CharacterModel.idGalloTuerto,
      ownerCharacterName: 'Rooster Cogburn',
      description: 'Carabina giratoria de alto impacto.',
      iconAsset: AssetPaths.iconWinchesterGiratorio,
      goldCost: 450,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idEspadaYLatigo,
      weaponName: 'Espada y Látigo',
      ownerCharacterId: CharacterModel.idElZorrillo,
      ownerCharacterName: 'El Zorro',
      description: 'Estocadas de florete y chasquido de látigo.',
      iconAsset: AssetPaths.iconEspadaYLatigo,
      goldCost: 600,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idPatinetaFlotante,
      weaponName: 'Patineta Flotante',
      ownerCharacterId: CharacterModel.idMartinFuturo,
      ownerCharacterName: 'Marty McFly',
      description: 'Tabla futurista orbital con daño de contacto.',
      iconAsset: AssetPaths.iconPatinetaFlotante,
      goldCost: 600,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idMonedaDeRebote,
      weaponName: 'Moneda de Rebote',
      ownerCharacterId: CharacterModel.idFierroNegro,
      ownerCharacterName: 'Erron Black',
      description: 'Monedas aéreas que desvían disparos críticos.',
      iconAsset: AssetPaths.iconMonedaDeRebote,
      goldCost: 600,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idDobleDerringer,
      weaponName: 'Doble Derringer',
      ownerCharacterId: CharacterModel.idDocFeriado,
      ownerCharacterName: 'Doc Holliday',
      description: 'Pistolas de bolsillo ultrarrápidas a quemarropa.',
      iconAsset: AssetPaths.iconDobleDerringer,
      goldCost: 600,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idPistolaFantasma,
      weaponName: 'Pistola Fantasma',
      ownerCharacterId: CharacterModel.idCaballoEntero,
      ownerCharacterName: 'Hol Horse',
      description: 'Balas espectrales con curvatura teledirigida.',
      iconAsset: AssetPaths.iconPistolaFantasma,
      goldCost: 600,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idRevolverColosal,
      weaponName: 'Revólver Colosal',
      ownerCharacterId: CharacterModel.idTifonRojo,
      ownerCharacterName: 'Vash the Stampede',
      description: 'Cañón largo colosal de impacto devastador.',
      iconAsset: AssetPaths.iconRevolverColosal,
      goldCost: 800,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idCanonBrazoCyborg,
      weaponName: 'Cañón de Brazo Cyborg',
      ownerCharacterId: CharacterModel.idBotasAcero,
      ownerCharacterName: 'Boothill',
      description: 'Descargas cibernéticas de energía pesada.',
      iconAsset: AssetPaths.iconCanonBrazoCyborg,
      goldCost: 800,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idPistolaGalacticaPatada,
      weaponName: 'Pistola Galáctica y Patada',
      ownerCharacterId: CharacterModel.idEspikeEspacial,
      ownerCharacterName: 'Spike Spiegel',
      description: 'Ráfaga espacial combinada con patada marcial.',
      iconAsset: AssetPaths.iconPistolaGalacticaPatada,
      goldCost: 800,
    ),
    CantinaCrossWeaponOffer(
      weaponId: WeaponDefinition.idDobleCarrilleraCarabina,
      weaponName: 'Doble Carrillera / Carabina',
      ownerCharacterId: CharacterModel.idDonCentauro,
      ownerCharacterName: 'Pancho Villa',
      description: 'Andanada revolucionaria de carabina pesada.',
      iconAsset: AssetPaths.iconDobleCarrilleraCarabina,
      goldCost: 800,
    ),
  ];

  static CantinaCrossWeaponOffer? byWeaponId(String weaponId) {
    for (final offer in all) {
      if (offer.weaponId == weaponId) {
        return offer;
      }
    }
    return null;
  }
}

/// Aggregated permanent bonuses applied at the start of a run for a specific hero.
class CantinaStatBonuses {
  const CantinaStatBonuses({
    required this.damageMultiplierBonus,
    required this.flatMaxHpBonus,
    required this.moveSpeedMultiplierBonus,
    required this.magnetMultiplierBonus,
    required this.goldMultiplierBonus,
  });

  final double damageMultiplierBonus;
  final double flatMaxHpBonus;
  final double moveSpeedMultiplierBonus;
  final double magnetMultiplierBonus;
  final double goldMultiplierBonus;
}

/// Summary of gold compensation granted when the Slot Machine rolls a repeated cowboy.
class DuplicateSlotReward {
  const DuplicateSlotReward({
    required this.goldAwarded,
  });

  final int goldAwarded;
}

/// Persistent user settings for display, visual juice, and audio.
class DisplayAndAudioSettings {
  const DisplayAndAudioSettings({
    this.screenShakeEnabled = true,
    this.showDamageNumbers = true,
    this.virtualJoystickEnabled = true,
    this.fullscreenEnabled = false,
    this.highContrastOutlines = true,
    this.sfxVolume = 0.85,
    this.musicVolume = 0.70,
  });

  final bool screenShakeEnabled;
  final bool showDamageNumbers;
  final bool virtualJoystickEnabled;
  final bool fullscreenEnabled;
  final bool highContrastOutlines;
  final double sfxVolume;
  final double musicVolume;

  DisplayAndAudioSettings copyWith({
    bool? screenShakeEnabled,
    bool? showDamageNumbers,
    bool? virtualJoystickEnabled,
    bool? fullscreenEnabled,
    bool? highContrastOutlines,
    double? sfxVolume,
    double? musicVolume,
  }) {
    return DisplayAndAudioSettings(
      screenShakeEnabled: screenShakeEnabled ?? this.screenShakeEnabled,
      showDamageNumbers: showDamageNumbers ?? this.showDamageNumbers,
      virtualJoystickEnabled:
          virtualJoystickEnabled ?? this.virtualJoystickEnabled,
      fullscreenEnabled: fullscreenEnabled ?? this.fullscreenEnabled,
      highContrastOutlines: highContrastOutlines ?? this.highContrastOutlines,
      sfxVolume: (sfxVolume ?? this.sfxVolume).clamp(0.0, 1.0),
      musicVolume: (musicVolume ?? this.musicVolume).clamp(0.0, 1.0),
    );
  }
}

/// Persistent meta-progression store backed by `SharedPreferences`.
///
/// Direct per-character gold purchase is **eliminated**: cowboys are unlocked
/// exclusively via `SaloonSlotMachineService` (`unlockCharacterFromSlot`).
class MetaProgression extends ChangeNotifier {
  MetaProgression({SharedPreferences? preferences}) : _prefs = preferences;

  /// Cost in Casino Tokens (`Fichas`) per Saloon Slot Machine pull.
  /// Spins operate **exclusively** with unlimited `Fichas` (never with Gold).
  static const int slotSpinTokenCost = 1;

  /// Welcome Casino Tokens granted on a brand-new profile (`0` — earned in duels).
  static const int defaultInitialCasinoTokens = 0;

  /// Skill Group progression: every cowboy starts with `2` groups (`Grupo 1`,
  /// `Grupo 2`) and can buy up to `2` extra groups in La Cantina (`Grupo 3`,
  /// `Grupo 4`, max `4` total) for `2000` Gold each.
  static const int baseSkillGroups = 2;
  static const int maxExtraSkillGroups = 2;
  static const int maxTotalSkillGroups = baseSkillGroups + maxExtraSkillGroups;
  static const int extraSkillGroupGoldCost = 2000;

  static const String _keyTotalGold = 'hnc_total_gold';
  static const String _keyCasinoTokens = 'hnc_casino_tokens';
  static const String _keyTotalSlotSpins = 'hnc_total_slot_spins';
  static const String _keySlotLegendaryPity = 'hnc_slot_legendary_pity';
  static const int legendaryPityGuaranteeSpins = 100;
  static const String _keyExtraSkillGroups = 'hnc_extra_skill_groups';
  static const String _keyBoundAccountUserId = 'hnc_bound_account_uid';
  static const String _keyUnlockedCharacters = 'hnc_unlocked_characters';
  static const String _keySelectedCharacter = 'hnc_selected_character';
  static const String _keyBestSurvivalSeconds = 'hnc_best_survival_seconds';
  static const String _keyTotalKills = 'hnc_total_kills';
  static const String _keyTotalRuns = 'hnc_total_runs';
  static const String _keyScreenShake = 'hnc_setting_screen_shake';
  static const String _keyDamageNumbers = 'hnc_setting_damage_numbers';
  static const String _keyVirtualJoystick = 'hnc_setting_virtual_joystick';
  static const String _keyFullscreen = 'hnc_setting_fullscreen';
  static const String _keyHighContrast = 'hnc_setting_high_contrast';
  static const String _keySfxVolume = 'hnc_setting_sfx_volume';
  static const String _keyMusicVolume = 'hnc_setting_music_volume';

  static const List<String> _allKnownCharacterIds = <String>[
    CharacterModel.idArturoMorgan,
    CharacterModel.idComisarioLeno,
    CharacterModel.idTipoSinApodo,
    CharacterModel.idYangoDesencadenado,
    CharacterModel.idGringoCamaleon,
    CharacterModel.idMariachiSolitario,
    CharacterModel.idJineteCalavera,
    CharacterModel.idJuanMarston,
    CharacterModel.idVaqueritaYodel,
    CharacterModel.idSamBigotes,
    CharacterModel.idCormanoRosa,
    CharacterModel.idPoltGalan,
    CharacterModel.idSaraFuria,
    CharacterModel.idLucasSuertudo,
    CharacterModel.idJessieMediodia,
    CharacterModel.idChupacabras,
    CharacterModel.idDonPlanes,
    CharacterModel.idBusterCantante,
    CharacterModel.idVaqueroAntifaz,
    CharacterModel.idGalloTuerto,
    CharacterModel.idElZorrillo,
    CharacterModel.idMartinFuturo,
    CharacterModel.idFierroNegro,
    CharacterModel.idDocFeriado,
    CharacterModel.idCaballoEntero,
    CharacterModel.idTifonRojo,
    CharacterModel.idBotasAcero,
    CharacterModel.idEspikeEspacial,
    CharacterModel.idDonCentauro,
  ];

  SharedPreferences? _prefs;
  bool _isLoaded = false;

  int _totalGold = 0;
  int _casinoTokens = defaultInitialCasinoTokens;
  int _totalSlotSpins = 0;
  int _spinsTowardLegendaryPity = 0;
  int _extraSkillGroupsPurchased = 0;
  String? _boundAccountUserId;
  final Set<String> _unlockedCharacterIds = <String>{
    CharacterModel.idArturoMorgan,
  };
  String _selectedCharacterId = CharacterModel.idArturoMorgan;

  final Map<String, Map<CantinaUpgradeType, int>> _cantinaLevelsByChar =
      <String, Map<CantinaUpgradeType, int>>{};
  final Map<String, Set<String>> _unlockedCrossWeaponsByChar =
      <String, Set<String>>{};

  double _bestSurvivalSeconds = 0.0;
  int _totalKills = 0;
  int _totalRuns = 0;
  DisplayAndAudioSettings _settings = const DisplayAndAudioSettings();

  bool get isLoaded => _isLoaded;
  int get totalGold => _totalGold;
  int get casinoTokens => _casinoTokens;
  int get totalSlotSpins => _totalSlotSpins;
  int get spinsTowardLegendaryPity => _spinsTowardLegendaryPity;
  int get extraSkillGroupsPurchased => _extraSkillGroupsPurchased;
  int get unlockedSkillGroupCount =>
      (baseSkillGroups + _extraSkillGroupsPurchased).clamp(
        baseSkillGroups,
        maxTotalSkillGroups,
      );
  bool get isSkillGroupsMaxed =>
      _extraSkillGroupsPurchased >= maxExtraSkillGroups;
  bool get canAffordExtraSkillGroup =>
      !isSkillGroupsMaxed && _totalGold >= extraSkillGroupGoldCost;
  String? get boundAccountUserId => _boundAccountUserId;
  int get spinsUntilGuaranteedLegendary =>
      (legendaryPityGuaranteeSpins - _spinsTowardLegendaryPity).clamp(
        1,
        legendaryPityGuaranteeSpins,
      );
  Set<String> get unlockedCharacterIds =>
      Set<String>.unmodifiable(_unlockedCharacterIds);
  String get selectedCharacterId => _selectedCharacterId;
  double get bestSurvivalSeconds => _bestSurvivalSeconds;
  int get totalKills => _totalKills;
  int get totalRuns => _totalRuns;
  DisplayAndAudioSettings get settings => _settings;
  bool get screenShakeEnabled => _settings.screenShakeEnabled;
  bool get damageNumbersEnabled => _settings.showDamageNumbers;
  bool get virtualJoystickEnabled => _settings.virtualJoystickEnabled;

  bool get canSpinWithTokens => _casinoTokens >= slotSpinTokenCost;
  bool get canAffordSlotSpin => canSpinWithTokens;

  bool canAffordSlotSpins(int spinCount) =>
      spinCount >= 1 && _casinoTokens >= (spinCount * slotSpinTokenCost);

  String get formattedBestTime {
    final totalSecs = _bestSurvivalSeconds.floor();
    final mins = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  static String _charCantinaStatKey(
    String characterId,
    CantinaUpgradeType type,
  ) => 'hnc_cantina_${characterId}_${type.storageKey}';

  static String _charCrossWeaponsKey(String characterId) =>
      'hnc_cantina_weapons_$characterId';

  Map<CantinaUpgradeType, int> _ensureCharStatMap(String characterId) {
    return _cantinaLevelsByChar.putIfAbsent(
      characterId,
      () => <CantinaUpgradeType, int>{
        for (final upgrade in CantinaUpgradeType.values) upgrade: 0,
      },
    );
  }

  /// Loads saved progression from `SharedPreferences`.
  Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
    final prefs = _prefs!;

    _totalGold = prefs.getInt(_keyTotalGold) ?? 0;
    _casinoTokens =
        prefs.getInt(_keyCasinoTokens) ?? defaultInitialCasinoTokens;
    _totalSlotSpins = prefs.getInt(_keyTotalSlotSpins) ?? 0;
    _spinsTowardLegendaryPity = (prefs.getInt(_keySlotLegendaryPity) ??
            (_totalSlotSpins % legendaryPityGuaranteeSpins))
        .clamp(0, legendaryPityGuaranteeSpins - 1);
    _extraSkillGroupsPurchased = (prefs.getInt(_keyExtraSkillGroups) ?? 0)
        .clamp(0, maxExtraSkillGroups);
    final rawBoundUid = prefs.getString(_keyBoundAccountUserId)?.trim();
    _boundAccountUserId =
        (rawBoundUid != null && rawBoundUid.isNotEmpty) ? rawBoundUid : null;

    final savedUnlocked =
        prefs.getStringList(_keyUnlockedCharacters) ?? const <String>[];
    _unlockedCharacterIds
      ..clear()
      ..add(CharacterModel.idArturoMorgan)
      ..addAll(savedUnlocked);

    final candidateSelected =
        prefs.getString(_keySelectedCharacter) ?? CharacterModel.idArturoMorgan;
    _selectedCharacterId = _unlockedCharacterIds.contains(candidateSelected)
        ? candidateSelected
        : CharacterModel.idArturoMorgan;

    _cantinaLevelsByChar.clear();
    _unlockedCrossWeaponsByChar.clear();

    final knownChars = <String>{
      ..._allKnownCharacterIds,
      ..._unlockedCharacterIds,
    };

    for (final charId in knownChars) {
      final charMap = _ensureCharStatMap(charId);
      for (final upgrade in CantinaUpgradeType.values) {
        final scopedKey = _charCantinaStatKey(charId, upgrade);
        var rawLvl = prefs.getInt(scopedKey);
        if (rawLvl == null && charId == CharacterModel.idArturoMorgan) {
          rawLvl = prefs.getInt(upgrade.storageKey);
        }
        charMap[upgrade] = (rawLvl ?? 0).clamp(0, upgrade.maxLevel);
      }

      final savedCross =
          prefs.getStringList(_charCrossWeaponsKey(charId)) ?? const <String>[];
      if (savedCross.isNotEmpty) {
        _unlockedCrossWeaponsByChar[charId] = Set<String>.from(savedCross);
      }
    }

    _bestSurvivalSeconds = prefs.getDouble(_keyBestSurvivalSeconds) ?? 0.0;
    _totalKills = prefs.getInt(_keyTotalKills) ?? 0;
    _totalRuns = prefs.getInt(_keyTotalRuns) ?? 0;

    _settings = DisplayAndAudioSettings(
      screenShakeEnabled: prefs.getBool(_keyScreenShake) ?? true,
      showDamageNumbers: prefs.getBool(_keyDamageNumbers) ?? true,
      virtualJoystickEnabled: prefs.getBool(_keyVirtualJoystick) ?? true,
      fullscreenEnabled: prefs.getBool(_keyFullscreen) ?? false,
      highContrastOutlines: prefs.getBool(_keyHighContrast) ?? true,
      sfxVolume: prefs.getDouble(_keySfxVolume) ?? 0.85,
      musicVolume: prefs.getDouble(_keyMusicVolume) ?? 0.70,
    );

    _isLoaded = true;
    notifyListeners();
  }

  bool isCharacterUnlocked(String characterId) =>
      characterId == CharacterModel.idArturoMorgan ||
      _unlockedCharacterIds.contains(characterId);

  // ---------------------------------------------------------------------------
  // Per-Character Cantina Stat Upgrades
  // ---------------------------------------------------------------------------

  int cantinaLevel(CantinaUpgradeType type, {String? characterId}) {
    final targetId = characterId ?? _selectedCharacterId;
    return _cantinaLevelsByChar[targetId]?[type] ?? 0;
  }

  bool isCantinaMaxed(CantinaUpgradeType type, {String? characterId}) =>
      cantinaLevel(type, characterId: characterId) >= type.maxLevel;

  int nextCantinaUpgradeCost(CantinaUpgradeType type, {String? characterId}) =>
      type.costForNextLevel(cantinaLevel(type, characterId: characterId));

  bool canAffordCantinaUpgrade(
    CantinaUpgradeType type, {
    String? characterId,
  }) =>
      !isCantinaMaxed(type, characterId: characterId) &&
      _totalGold >= nextCantinaUpgradeCost(type, characterId: characterId);

  CantinaStatBonuses statBonusesFor(String characterId) => CantinaStatBonuses(
    damageMultiplierBonus:
        cantinaLevel(CantinaUpgradeType.damage, characterId: characterId) *
        CantinaUpgradeType.damage.bonusPerLevel,
    flatMaxHpBonus:
        cantinaLevel(CantinaUpgradeType.maxHp, characterId: characterId) *
        CantinaUpgradeType.maxHp.bonusPerLevel,
    moveSpeedMultiplierBonus:
        cantinaLevel(CantinaUpgradeType.moveSpeed, characterId: characterId) *
        CantinaUpgradeType.moveSpeed.bonusPerLevel,
    magnetMultiplierBonus:
        cantinaLevel(CantinaUpgradeType.magnet, characterId: characterId) *
        CantinaUpgradeType.magnet.bonusPerLevel,
    goldMultiplierBonus:
        cantinaLevel(CantinaUpgradeType.greed, characterId: characterId) *
        CantinaUpgradeType.greed.bonusPerLevel,
  );

  CantinaStatBonuses get statBonuses => statBonusesFor(_selectedCharacterId);

  Future<bool> upgradeCantinaStat(
    CantinaUpgradeType type, {
    String? characterId,
  }) async {
    final targetId = characterId ?? _selectedCharacterId;
    if (!canAffordCantinaUpgrade(type, characterId: targetId)) {
      return false;
    }
    final cost = nextCantinaUpgradeCost(type, characterId: targetId);
    final nextLvl = cantinaLevel(type, characterId: targetId) + 1;
    _totalGold -= cost;
    _ensureCharStatMap(targetId)[type] = nextLvl;

    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setInt(_keyTotalGold, _totalGold);
      await prefs.setInt(_charCantinaStatKey(targetId, type), nextLvl);
    }
    notifyListeners();
    return true;
  }

  // ---------------------------------------------------------------------------
  // Cantina Extra Skill Groups (Base 2 + up to 2 Extra = Max 4 Groups @ 2000g)
  // ---------------------------------------------------------------------------

  Future<bool> purchaseExtraSkillGroup() async {
    if (!canAffordExtraSkillGroup) {
      return false;
    }
    _totalGold -= extraSkillGroupGoldCost;
    _extraSkillGroupsPurchased =
        (_extraSkillGroupsPurchased + 1).clamp(0, maxExtraSkillGroups);
    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setInt(_keyTotalGold, _totalGold);
      await prefs.setInt(_keyExtraSkillGroups, _extraSkillGroupsPurchased);
    }
    notifyListeners();
    return true;
  }

  /// Binds local progression to [userId] so another account on the same device
  /// can never inherit or re-upload this account's progress.
  Future<void> setBoundAccountUserId(String? userId) async {
    final clean = userId?.trim();
    _boundAccountUserId = (clean != null && clean.isNotEmpty) ? clean : null;
    _prefs ??= await SharedPreferences.getInstance();
    if (_boundAccountUserId == null) {
      await _prefs!.remove(_keyBoundAccountUserId);
    } else {
      await _prefs!.setString(_keyBoundAccountUserId, _boundAccountUserId!);
    }
  }

  // ---------------------------------------------------------------------------
  // Per-Character Cross-Cowboy Ability / Weapon Unlocks for Poker Card Deck
  // ---------------------------------------------------------------------------

  Set<String> unlockedCrossWeaponsFor(String characterId) =>
      Set<String>.unmodifiable(
        _unlockedCrossWeaponsByChar[characterId] ?? const <String>{},
      );

  /// Returns `true` only when the cowboy who owns [weaponId] has already been
  /// unlocked/obtained by the player.
  bool isCrossWeaponOwnerUnlocked(String weaponId) {
    final offer = CantinaCrossWeaponOffer.byWeaponId(weaponId);
    if (offer == null) {
      return true;
    }
    return isCharacterUnlocked(offer.ownerCharacterId);
  }

  bool isCrossWeaponUnlockedFor({
    required String characterId,
    required String weaponId,
    String? nativeStarterWeaponId,
  }) {
    if (nativeStarterWeaponId != null && weaponId == nativeStarterWeaponId) {
      return true;
    }
    return _unlockedCrossWeaponsByChar[characterId]?.contains(weaponId) ??
        false;
  }

  int crossWeaponCost(String weaponId) =>
      CantinaCrossWeaponOffer.byWeaponId(weaponId)?.goldCost ?? 400;

  bool canAffordCrossWeapon({
    required String characterId,
    required String weaponId,
    String? nativeStarterWeaponId,
  }) {
    if (isCrossWeaponUnlockedFor(
      characterId: characterId,
      weaponId: weaponId,
      nativeStarterWeaponId: nativeStarterWeaponId,
    )) {
      return false;
    }
    if (!isCrossWeaponOwnerUnlocked(weaponId)) {
      return false;
    }
    return _totalGold >= crossWeaponCost(weaponId);
  }

  Future<bool> unlockCrossWeapon({
    required String characterId,
    required String weaponId,
    String? nativeStarterWeaponId,
  }) async {
    if (!canAffordCrossWeapon(
      characterId: characterId,
      weaponId: weaponId,
      nativeStarterWeaponId: nativeStarterWeaponId,
    )) {
      return false;
    }

    final cost = crossWeaponCost(weaponId);
    _totalGold -= cost;
    final set = _unlockedCrossWeaponsByChar.putIfAbsent(
      characterId,
      () => <String>{},
    );
    set.add(weaponId);

    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setInt(_keyTotalGold, _totalGold);
      await prefs.setStringList(
        _charCrossWeaponsKey(characterId),
        set.toList(growable: false),
      );
    }
    notifyListeners();
    return true;
  }

  // ---------------------------------------------------------------------------
  // Saloon Slot Machine Unlocks, Unlimited Casino Tokens & Gold Duplicates
  // ---------------------------------------------------------------------------

  /// Deducts [slotSpinTokenCost] (`1 Ficha`) per spin for [spinCount] pulls.
  /// Gold is **never** accepted by the Slot Machine.
  Future<bool> payForSlotSpin({int spinCount = 1}) async {
    if (!canAffordSlotSpins(spinCount)) {
      return false;
    }
    _casinoTokens -= spinCount * slotSpinTokenCost;
    _totalSlotSpins += spinCount;
    await _persistCore();
    notifyListeners();
    return true;
  }

  /// Atomically commits newly unlocked characters, duplicate gold rewards,
  /// bonus Fichas won, and updated 100-spin Legendary pity counter from a batch
  /// (`1`, `5`, `10`, or `100`) of Slot Machine spins.
  Future<void> commitSlotBatchRewards({
    required Iterable<String> newlyUnlockedIds,
    required int totalDuplicateGold,
    int bonusTokensAwarded = 0,
    int? nextLegendaryPityCounter,
  }) async {
    for (final charId in newlyUnlockedIds) {
      _unlockedCharacterIds.add(charId);
      _ensureCharStatMap(charId);
    }
    if (totalDuplicateGold > 0) {
      _totalGold += totalDuplicateGold;
    }
    if (bonusTokensAwarded > 0) {
      _casinoTokens += bonusTokensAwarded;
    }
    if (nextLegendaryPityCounter != null) {
      _spinsTowardLegendaryPity = nextLegendaryPityCounter.clamp(
        0,
        legendaryPityGuaranteeSpins - 1,
      );
    }
    await _persistCore();
    notifyListeners();
  }

  /// Persists a newly won character from the Saloon Slot Machine (zero direct
  /// per-character gold price).
  Future<bool> unlockCharacterFromSlot(String characterId) async {
    final added = _unlockedCharacterIds.add(characterId);
    _ensureCharStatMap(characterId);
    await _persistCore();
    notifyListeners();
    return added;
  }

  /// Grants **gold compensation only** when the Slot Machine lands on an
  /// already-unlocked cowboy (scaled by [hero.rarity.duplicateGoldReward]).
  Future<DuplicateSlotReward> grantDuplicateSlotReward(
    CharacterModel hero,
  ) async {
    final gold = hero.rarity.duplicateGoldReward;
    _totalGold += gold;
    await _persistCore();
    notifyListeners();
    return DuplicateSlotReward(goldAwarded: gold);
  }

  Future<void> addCasinoTokens(int amount) async {
    if (amount <= 0) {
      return;
    }
    _casinoTokens += amount;
    await _prefs?.setInt(_keyCasinoTokens, _casinoTokens);
    notifyListeners();
  }

  Future<void> setCasinoTokens(int amount) async {
    _casinoTokens = max(0, amount);
    await _prefs?.setInt(_keyCasinoTokens, _casinoTokens);
    notifyListeners();
  }

  Future<bool> selectCharacter(String characterId) async {
    if (!isCharacterUnlocked(characterId)) {
      return false;
    }
    if (_selectedCharacterId == characterId) {
      return true;
    }
    _selectedCharacterId = characterId;
    await _prefs?.setString(_keySelectedCharacter, _selectedCharacterId);
    notifyListeners();
    return true;
  }

  Future<void> addGold(int amount) async {
    if (amount <= 0) {
      return;
    }
    _totalGold += amount;
    await _prefs?.setInt(_keyTotalGold, _totalGold);
    notifyListeners();
  }

  Future<void> deductRunGoldPenalty(int amount) async {
    if (amount <= 0 || _totalGold <= 0) {
      return;
    }
    _totalGold = max(0, _totalGold - amount);
    await _prefs?.setInt(_keyTotalGold, _totalGold);
    notifyListeners();
  }

  Future<void> recordRunResult({
    required int goldEarned,
    int tokensEarned = 0,
    required double survivalSeconds,
    required int kills,
  }) async {
    if (goldEarned > 0) {
      _totalGold += goldEarned;
    }
    if (tokensEarned > 0) {
      _casinoTokens += tokensEarned;
    }
    if (survivalSeconds > _bestSurvivalSeconds) {
      _bestSurvivalSeconds = survivalSeconds;
    }
    if (kills > 0) {
      _totalKills += kills;
    }
    _totalRuns += 1;
    await _persistCore();
    notifyListeners();
  }

  Future<void> updateSettings(DisplayAndAudioSettings newSettings) async {
    _settings = newSettings;
    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setBool(_keyScreenShake, _settings.screenShakeEnabled);
      await prefs.setBool(_keyDamageNumbers, _settings.showDamageNumbers);
      await prefs.setBool(
        _keyVirtualJoystick,
        _settings.virtualJoystickEnabled,
      );
      await prefs.setBool(_keyFullscreen, _settings.fullscreenEnabled);
      await prefs.setBool(_keyHighContrast, _settings.highContrastOutlines);
      await prefs.setDouble(_keySfxVolume, _settings.sfxVolume);
      await prefs.setDouble(_keyMusicVolume, _settings.musicVolume);
    }
    notifyListeners();
  }

  Future<void> resetProgress() async {
    final knownChars = <String>{
      ..._allKnownCharacterIds,
      ..._unlockedCharacterIds,
      ..._cantinaLevelsByChar.keys,
      ..._unlockedCrossWeaponsByChar.keys,
    };

    _totalGold = 0;
    _casinoTokens = defaultInitialCasinoTokens;
    _totalSlotSpins = 0;
    _spinsTowardLegendaryPity = 0;
    _extraSkillGroupsPurchased = 0;
    _boundAccountUserId = null;
    _unlockedCharacterIds
      ..clear()
      ..add(CharacterModel.idArturoMorgan);
    _selectedCharacterId = CharacterModel.idArturoMorgan;
    _cantinaLevelsByChar.clear();
    _unlockedCrossWeaponsByChar.clear();
    _bestSurvivalSeconds = 0.0;
    _totalKills = 0;
    _totalRuns = 0;

    _prefs ??= await SharedPreferences.getInstance();
    final prefs = _prefs;
    if (prefs != null) {
      await _persistCore();
      await prefs.remove(_keyBoundAccountUserId);
      for (final upgrade in CantinaUpgradeType.values) {
        await prefs.remove(upgrade.storageKey);
      }
      for (final charId in knownChars) {
        for (final upgrade in CantinaUpgradeType.values) {
          await prefs.remove(_charCantinaStatKey(charId, upgrade));
        }
        await prefs.remove(_charCrossWeaponsKey(charId));
      }
    }
    notifyListeners();
  }

  Future<void> _persistCore() async {
    final prefs = _prefs;
    if (prefs == null) {
      return;
    }
    await prefs.setInt(_keyTotalGold, _totalGold);
    await prefs.setInt(_keyCasinoTokens, _casinoTokens);
    await prefs.setInt(_keyTotalSlotSpins, _totalSlotSpins);
    await prefs.setInt(_keySlotLegendaryPity, _spinsTowardLegendaryPity);
    await prefs.setInt(_keyExtraSkillGroups, _extraSkillGroupsPurchased);
    await prefs.setStringList(
      _keyUnlockedCharacters,
      _unlockedCharacterIds.toList(growable: false),
    );
    await prefs.setString(_keySelectedCharacter, _selectedCharacterId);
    await prefs.setDouble(_keyBestSurvivalSeconds, _bestSurvivalSeconds);
    await prefs.setInt(_keyTotalKills, _totalKills);
    await prefs.setInt(_keyTotalRuns, _totalRuns);
  }

  /// Exports full cross-platform save payload for multi-device Cloud Sync.
  Map<String, dynamic> exportCloudSnapshot({
    List<String> unlockedAchievements = const <String>[],
    int totalBossesDefeated = 0,
    int totalWeaponsEvolved = 0,
  }) {
    final cantinaJson = <String, Map<String, int>>{};
    _cantinaLevelsByChar.forEach((charId, levels) {
      final nonZero = <String, int>{};
      levels.forEach((type, lvl) {
        if (lvl > 0) {
          nonZero[type.storageKey] = lvl;
        }
      });
      if (nonZero.isNotEmpty) {
        cantinaJson[charId] = nonZero;
      }
    });

    final crossJson = <String, List<String>>{};
    _unlockedCrossWeaponsByChar.forEach((charId, weapons) {
      if (weapons.isNotEmpty) {
        crossJson[charId] = weapons.toList(growable: false);
      }
    });

    return <String, dynamic>{
      'totalGold': _totalGold,
      'casinoTokens': _casinoTokens,
      'totalSlotSpins': _totalSlotSpins,
      'spinsTowardLegendaryPity': _spinsTowardLegendaryPity,
      'extraSkillGroups': _extraSkillGroupsPurchased,
      'unlockedCharacters': _unlockedCharacterIds.toList(growable: false),
      'selectedCharacter': _selectedCharacterId,
      'bestSurvivalSeconds': _bestSurvivalSeconds,
      'totalKills': _totalKills,
      'totalRuns': _totalRuns,
      'cantinaByChar': cantinaJson,
      'crossWeaponsByChar': crossJson,
      'unlockedAchievements': unlockedAchievements,
      'totalBossesDefeated': totalBossesDefeated,
      'totalWeaponsEvolved': totalWeaponsEvolved,
    };
  }

  /// Merges a cloud save snapshot into local progression without losing any
  /// unlocks or higher upgrades earned locally.
  Future<void> mergeCloudSnapshot(Map<String, dynamic> cloud) async {
    if (cloud.isEmpty) return;
    _prefs ??= await SharedPreferences.getInstance();
    final prefs = _prefs!;

    int asInt(Object? v, int fallback) {
      if (v is int) return v;
      if (v is num) return v.round();
      if (v is String) return int.tryParse(v) ?? fallback;
      return fallback;
    }

    double asDouble(Object? v, double fallback) {
      if (v is double) return v;
      if (v is num) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? fallback;
      return fallback;
    }

    _totalGold = max(_totalGold, asInt(cloud['totalGold'], _totalGold));
    _casinoTokens = max(
      _casinoTokens,
      asInt(cloud['casinoTokens'], _casinoTokens),
    );
    if (asInt(cloud['totalSlotSpins'], 0) > _totalSlotSpins) {
      _totalSlotSpins = asInt(cloud['totalSlotSpins'], _totalSlotSpins);
      _spinsTowardLegendaryPity = asInt(
        cloud['spinsTowardLegendaryPity'],
        _spinsTowardLegendaryPity,
      ).clamp(0, legendaryPityGuaranteeSpins - 1);
    }
    _extraSkillGroupsPurchased = max(
      _extraSkillGroupsPurchased,
      asInt(cloud['extraSkillGroups'], 0).clamp(0, maxExtraSkillGroups),
    );
    _bestSurvivalSeconds = max(
      _bestSurvivalSeconds,
      asDouble(cloud['bestSurvivalSeconds'], _bestSurvivalSeconds),
    );
    _totalKills = max(_totalKills, asInt(cloud['totalKills'], _totalKills));
    _totalRuns = max(_totalRuns, asInt(cloud['totalRuns'], _totalRuns));

    final cloudUnlocked = cloud['unlockedCharacters'];
    if (cloudUnlocked is List) {
      for (final item in cloudUnlocked) {
        final id = item.toString();
        if (id.isNotEmpty) {
          _unlockedCharacterIds.add(id);
        }
      }
    }

    final cloudSelected = cloud['selectedCharacter']?.toString();
    if (cloudSelected != null &&
        _unlockedCharacterIds.contains(cloudSelected)) {
      _selectedCharacterId = cloudSelected;
    }

    final cantinaRaw = cloud['cantinaByChar'];
    if (cantinaRaw is Map) {
      for (final entry in cantinaRaw.entries) {
        final charId = entry.key.toString();
        final charMap = _ensureCharStatMap(charId);
        final val = entry.value;
        if (val is Map) {
          for (final upgrade in CantinaUpgradeType.values) {
            final cloudLvl = asInt(val[upgrade.storageKey], 0)
                .clamp(0, upgrade.maxLevel);
            if (cloudLvl > (charMap[upgrade] ?? 0)) {
              charMap[upgrade] = cloudLvl;
              await prefs.setInt(_charCantinaStatKey(charId, upgrade), cloudLvl);
            }
          }
        }
      }
    }

    final crossRaw = cloud['crossWeaponsByChar'];
    if (crossRaw is Map) {
      for (final entry in crossRaw.entries) {
        final charId = entry.key.toString();
        final list = entry.value;
        if (list is List && list.isNotEmpty) {
          final set = _unlockedCrossWeaponsByChar.putIfAbsent(
            charId,
            () => <String>{},
          );
          for (final wid in list) {
            set.add(wid.toString());
          }
          await prefs.setStringList(
            _charCrossWeaponsKey(charId),
            set.toList(growable: false),
          );
        }
      }
    }

    await _persistCore();
    notifyListeners();
  }
}
