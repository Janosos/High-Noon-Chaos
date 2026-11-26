import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'character_model.dart';

/// Permanent Cantina upgrade categories purchasable with gold between runs.
enum CantinaUpgradeType {
  damage(
    storageKey: 'cantina_damage_lvl',
    title: 'Pólvora Fina',
    statLabel: 'Daño',
    description: '+5% daño global por nivel.',
    maxLevel: 5,
    baseCost: 80,
    costStep: 70,
    bonusPerLevel: 0.05,
  ),
  maxHp(
    storageKey: 'cantina_max_hp_lvl',
    title: 'Zarzaparrilla Doble',
    statLabel: 'Vida Máx',
    description: '+15 puntos de vida máxima por nivel.',
    maxLevel: 5,
    baseCost: 70,
    costStep: 60,
    bonusPerLevel: 15.0,
  ),
  moveSpeed(
    storageKey: 'cantina_move_speed_lvl',
    title: 'Espuelas de Plata',
    statLabel: 'Velocidad',
    description: '+4% velocidad de movimiento por nivel.',
    maxLevel: 5,
    baseCost: 75,
    costStep: 65,
    bonusPerLevel: 0.04,
  ),
  magnet(
    storageKey: 'cantina_magnet_lvl',
    title: 'Herradura Imantada',
    statLabel: 'Imán',
    description: '+12% radio de recolección de XP y oro por nivel.',
    maxLevel: 5,
    baseCost: 65,
    costStep: 55,
    bonusPerLevel: 0.12,
  ),
  greed(
    storageKey: 'cantina_greed_lvl',
    title: 'As bajo la Manga',
    statLabel: 'Codicia / Oro',
    description: '+10% oro obtenido en cada partida por nivel.',
    maxLevel: 5,
    baseCost: 90,
    costStep: 80,
    bonusPerLevel: 0.10,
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

  /// Cost to upgrade from [currentLevel] to `currentLevel + 1`.
  int costForNextLevel(int currentLevel) =>
      baseCost + (currentLevel * costStep);
}

/// Aggregated permanent bonuses applied at the start of every run.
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
/// Tracks accumulated gold, unlocked characters, selected cowboy, permanent
/// Cantina upgrades, career records (best survival time, total kills), and
/// display/audio settings.
class MetaProgression extends ChangeNotifier {
  MetaProgression({SharedPreferences? preferences}) : _prefs = preferences;

  static const String _keyTotalGold = 'hnc_total_gold';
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

  SharedPreferences? _prefs;
  bool _isLoaded = false;

  int _totalGold = 0;
  final Set<String> _unlockedCharacterIds = <String>{
    CharacterModel.idArturoMorgan,
  };
  String _selectedCharacterId = CharacterModel.idArturoMorgan;
  final Map<CantinaUpgradeType, int> _cantinaLevels = <CantinaUpgradeType, int>{
    for (final upgrade in CantinaUpgradeType.values) upgrade: 0,
  };
  double _bestSurvivalSeconds = 0.0;
  int _totalKills = 0;
  int _totalRuns = 0;
  DisplayAndAudioSettings _settings = const DisplayAndAudioSettings();

  bool get isLoaded => _isLoaded;
  int get totalGold => _totalGold;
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

  String get formattedBestTime {
    final totalSecs = _bestSurvivalSeconds.floor();
    final mins = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  /// Loads saved progression from `SharedPreferences`.
  Future<void> load() async {
    _prefs ??= await SharedPreferences.getInstance();
    final prefs = _prefs!;

    _totalGold = prefs.getInt(_keyTotalGold) ?? 0;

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

    for (final upgrade in CantinaUpgradeType.values) {
      final rawLvl = prefs.getInt(upgrade.storageKey) ?? 0;
      _cantinaLevels[upgrade] = rawLvl.clamp(0, upgrade.maxLevel);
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

  int cantinaLevel(CantinaUpgradeType type) => _cantinaLevels[type] ?? 0;

  bool isCantinaMaxed(CantinaUpgradeType type) =>
      cantinaLevel(type) >= type.maxLevel;

  int nextCantinaUpgradeCost(CantinaUpgradeType type) =>
      type.costForNextLevel(cantinaLevel(type));

  bool canAffordCantinaUpgrade(CantinaUpgradeType type) =>
      !isCantinaMaxed(type) && _totalGold >= nextCantinaUpgradeCost(type);

  /// Computes aggregated stat bonuses from all Cantina levels.
  CantinaStatBonuses get statBonuses => CantinaStatBonuses(
    damageMultiplierBonus:
        cantinaLevel(CantinaUpgradeType.damage) *
        CantinaUpgradeType.damage.bonusPerLevel,
    flatMaxHpBonus:
        cantinaLevel(CantinaUpgradeType.maxHp) *
        CantinaUpgradeType.maxHp.bonusPerLevel,
    moveSpeedMultiplierBonus:
        cantinaLevel(CantinaUpgradeType.moveSpeed) *
        CantinaUpgradeType.moveSpeed.bonusPerLevel,
    magnetMultiplierBonus:
        cantinaLevel(CantinaUpgradeType.magnet) *
        CantinaUpgradeType.magnet.bonusPerLevel,
    goldMultiplierBonus:
        cantinaLevel(CantinaUpgradeType.greed) *
        CantinaUpgradeType.greed.bonusPerLevel,
  );

  /// Unlocks [character] if playable and affordable, deducting its gold cost.
  /// Selection remains explicit via [selectCharacter] (`ELEGIR`).
  Future<bool> unlockCharacter(CharacterModel character) async {
    if (!character.isPlayableMvp) {
      return false;
    }
    if (isCharacterUnlocked(character.id)) {
      return true;
    }
    if (_totalGold < character.unlockCost) {
      return false;
    }
    _totalGold -= character.unlockCost;
    _unlockedCharacterIds.add(character.id);
    await _persistCore();
    notifyListeners();
    return true;
  }

  /// Selects an already unlocked character for the next run.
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

  /// Purchases one permanent Cantina level for [type] if affordable.
  Future<bool> upgradeCantinaStat(CantinaUpgradeType type) async {
    if (!canAffordCantinaUpgrade(type)) {
      return false;
    }
    final cost = nextCantinaUpgradeCost(type);
    final nextLvl = cantinaLevel(type) + 1;
    _totalGold -= cost;
    _cantinaLevels[type] = nextLvl;

    final prefs = _prefs;
    if (prefs != null) {
      await prefs.setInt(_keyTotalGold, _totalGold);
      await prefs.setInt(type.storageKey, nextLvl);
    }
    notifyListeners();
    return true;
  }

  /// Grants [amount] gold directly (e.g. rewards, chests).
  Future<void> addGold(int amount) async {
    if (amount <= 0) {
      return;
    }
    _totalGold += amount;
    await _prefs?.setInt(_keyTotalGold, _totalGold);
    notifyListeners();
  }

  /// Records end-of-run gold, survival record, and total kills.
  Future<void> recordRunResult({
    required int goldEarned,
    required double survivalSeconds,
    required int kills,
  }) async {
    if (goldEarned > 0) {
      _totalGold += goldEarned;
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

  /// Saves updated screen / audio settings.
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

  /// Resets all saved career & Cantina progress back to initial defaults.
  Future<void> resetProgress() async {
    _totalGold = 0;
    _unlockedCharacterIds
      ..clear()
      ..add(CharacterModel.idArturoMorgan);
    _selectedCharacterId = CharacterModel.idArturoMorgan;
    for (final upgrade in CantinaUpgradeType.values) {
      _cantinaLevels[upgrade] = 0;
    }
    _bestSurvivalSeconds = 0.0;
    _totalKills = 0;
    _totalRuns = 0;

    final prefs = _prefs;
    if (prefs != null) {
      await _persistCore();
      for (final upgrade in CantinaUpgradeType.values) {
        await prefs.setInt(upgrade.storageKey, 0);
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
    await prefs.setStringList(
      _keyUnlockedCharacters,
      _unlockedCharacterIds.toList(growable: false),
    );
    await prefs.setString(_keySelectedCharacter, _selectedCharacterId);
    await prefs.setDouble(_keyBestSurvivalSeconds, _bestSurvivalSeconds);
    await prefs.setInt(_keyTotalKills, _totalKills);
    await prefs.setInt(_keyTotalRuns, _totalRuns);
  }
}
