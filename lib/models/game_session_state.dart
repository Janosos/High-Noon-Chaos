import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import '../assets/asset_paths.dart';
import 'character_model.dart';
import 'weapon_model.dart';

/// Lifecycle phase of an active or idle High Noon Chaos session.
enum GameRunPhase { menu, playing, levelUp, paused, victory, gameOver }

/// Compact immutable snapshot of an equipped weapon or passive slot for HUD rendering.
class EquippedSlotInfo {
  const EquippedSlotInfo({
    required this.id,
    required this.name,
    required this.iconAsset,
    required this.level,
    required this.maxLevel,
    this.isEvolved = false,
    this.isPassive = false,
    this.groupIndex = 0,
  });

  final String id;
  final String name;
  final String iconAsset;
  final int level;
  final int maxLevel;
  final bool isEvolved;
  final bool isPassive;
  final int groupIndex;

  String get iconFlutterPath => AssetPaths.flutterPath(iconAsset);
}

/// Lightweight reactive bridge between Flame's 60 FPS game loop and Flutter
/// UI Overlays (`HudOverlay`, `LevelUpOverlay`, `PauseOverlay`, `GameOverOverlay`).
///
/// Uses granular [ValueNotifier] fields so high-frequency HUD widgets subscribe
/// only to the exact value they render, preventing full `GameWidget` rebuilds.
class GameSessionState extends ChangeNotifier {
  final ValueNotifier<GameRunPhase> phase = ValueNotifier<GameRunPhase>(
    GameRunPhase.menu,
  );

  final ValueNotifier<double> currentHp = ValueNotifier<double>(120.0);
  final ValueNotifier<double> maxHp = ValueNotifier<double>(120.0);

  final ValueNotifier<int> currentXp = ValueNotifier<int>(0);
  final ValueNotifier<int> xpToNextLevel = ValueNotifier<int>(25);
  final ValueNotifier<int> playerLevel = ValueNotifier<int>(1);

  /// Elapsed run time in seconds (updates throttled to integer second ticks or
  /// smooth HUD reads without rebuilding `GameWidget`).
  final ValueNotifier<int> elapsedWholeSeconds = ValueNotifier<int>(0);
  double _exactElapsedSeconds = 0.0;

  final ValueNotifier<int> runGold = ValueNotifier<int>(0);
  final ValueNotifier<int> bankedRunGold = ValueNotifier<int>(0);
  final ValueNotifier<int> runTokens = ValueNotifier<int>(0);
  final ValueNotifier<int> bankedRunTokens = ValueNotifier<int>(0);
  final ValueNotifier<bool> wasVoluntaryRetreat = ValueNotifier<bool>(false);
  final ValueNotifier<int> runKills = ValueNotifier<int>(0);

  /// Boss banner state (`null` when no boss is alive).
  final ValueNotifier<String?> activeBossName = ValueNotifier<String?>(null);
  final ValueNotifier<double> activeBossHpRatio = ValueNotifier<double>(0.0);

  /// Equipped inventory slots displayed in HUD & Pause screen.
  final ValueNotifier<List<EquippedSlotInfo>> equippedWeapons =
      ValueNotifier<List<EquippedSlotInfo>>(const <EquippedSlotInfo>[]);
  final ValueNotifier<List<EquippedSlotInfo>> equippedPassives =
      ValueNotifier<List<EquippedSlotInfo>>(const <EquippedSlotInfo>[]);

  /// Active 4-slot ability group index (`0` = Grupo 1, `1` = Grupo 2) and
  /// per-group slot contents (`skillGroups.value[0]`, `skillGroups.value[1]`).
  final ValueNotifier<int> activeSkillGroup = ValueNotifier<int>(0);
  final ValueNotifier<List<List<EquippedSlotInfo>>> skillGroups =
      ValueNotifier<List<List<EquippedSlotInfo>>>(
        const <List<EquippedSlotInfo>>[
          <EquippedSlotInfo>[],
          <EquippedSlotInfo>[],
        ],
      );

  /// Pending Poker-card choices when `phase.value == GameRunPhase.levelUp`.
  final ValueNotifier<List<UpgradeChoice>> pendingUpgradeChoices =
      ValueNotifier<List<UpgradeChoice>>(const <UpgradeChoice>[]);
  final ValueNotifier<bool> isBossChestReward = ValueNotifier<bool>(false);

  /// Live count of active pooled entities (enemies + projectiles + pickups + texts).
  final ValueNotifier<int> activePooledEntities = ValueNotifier<int>(0);

  /// Optional input vector pushed by a Flutter virtual joystick overlay if active.
  final ValueNotifier<Offset> virtualJoystickDelta = ValueNotifier<Offset>(
    Offset.zero,
  );

  /// True while `El Tipo Sin Apodo`'s *"Mirada de Acero"* (`x2.0` fire rate)
  /// stationary stance is active.
  final ValueNotifier<bool> stationaryFocusActive = ValueNotifier<bool>(false);

  String _activeCharacterId = CharacterModel.idArturoMorgan;
  String _activeCharacterName = 'Arthur Morgan';

  String get activeCharacterId => _activeCharacterId;
  String get activeCharacterName => _activeCharacterName;
  double get exactElapsedSeconds => _exactElapsedSeconds;
  double get elapsedMinutes => _exactElapsedSeconds / 60.0;

  double get hpRatio {
    final maxVal = maxHp.value;
    if (maxVal <= 0) {
      return 0.0;
    }
    return (currentHp.value / maxVal).clamp(0.0, 1.0);
  }

  double get xpRatio {
    final nextVal = xpToNextLevel.value;
    if (nextVal <= 0) {
      return 0.0;
    }
    return (currentXp.value / nextVal).clamp(0.0, 1.0);
  }

  String get formattedClock {
    final secs = elapsedWholeSeconds.value;
    final mm = (secs ~/ 60).toString().padLeft(2, '0');
    final ss = (secs % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  /// Resets all run metrics for a fresh desert showdown.
  void startNewRun({
    required String characterId,
    required String characterName,
    required double initialMaxHp,
    List<EquippedSlotInfo> starterWeapons = const <EquippedSlotInfo>[],
    int skillGroupCount = WeaponCatalog.baseSkillGroupCount,
  }) {
    _activeCharacterId = characterId;
    _activeCharacterName = characterName;
    _exactElapsedSeconds = 0.0;

    maxHp.value = initialMaxHp;
    currentHp.value = initialMaxHp;
    currentXp.value = 0;
    playerLevel.value = 1;
    xpToNextLevel.value = xpRequiredForLevel(1);
    elapsedWholeSeconds.value = 0;
    runGold.value = 0;
    bankedRunGold.value = 0;
    runTokens.value = 0;
    bankedRunTokens.value = 0;
    wasVoluntaryRetreat.value = false;
    runKills.value = 0;
    activeBossName.value = null;
    activeBossHpRatio.value = 0.0;
    equippedWeapons.value = List<EquippedSlotInfo>.unmodifiable(starterWeapons);
    equippedPassives.value = const <EquippedSlotInfo>[];
    final clampedGroupCount = skillGroupCount.clamp(
      WeaponCatalog.baseSkillGroupCount,
      WeaponCatalog.maxSkillGroupCount,
    );
    activeSkillGroup.value = 0;
    skillGroups.value = List<List<EquippedSlotInfo>>.unmodifiable(
      List<List<EquippedSlotInfo>>.generate(
        clampedGroupCount,
        (index) => index == 0
            ? List<EquippedSlotInfo>.unmodifiable(starterWeapons)
            : const <EquippedSlotInfo>[],
      ),
    );
    pendingUpgradeChoices.value = const <UpgradeChoice>[];
    isBossChestReward.value = false;
    virtualJoystickDelta.value = Offset.zero;
    stationaryFocusActive.value = false;
    phase.value = GameRunPhase.playing;
    notifyListeners();
  }

  void returnToMenu() {
    virtualJoystickDelta.value = Offset.zero;
    stationaryFocusActive.value = false;
    activeBossName.value = null;
    pendingUpgradeChoices.value = const <UpgradeChoice>[];
    phase.value = GameRunPhase.menu;
    notifyListeners();
  }

  /// Advances the survival clock without causing 60 FPS UI rebuilds (notifies
  /// [elapsedWholeSeconds] only once per whole second).
  void advanceClock(double dt) {
    if (dt <= 0) {
      return;
    }
    _exactElapsedSeconds += dt;
    final whole = _exactElapsedSeconds.floor();
    if (whole != elapsedWholeSeconds.value) {
      elapsedWholeSeconds.value = whole;
    }
  }

  void updateHp({required double current, double? maximum}) {
    if (maximum != null && maximum != maxHp.value) {
      maxHp.value = maximum;
    }
    final clamped = current.clamp(0.0, maxHp.value);
    if ((clamped - currentHp.value).abs() >= 0.05 || clamped == 0.0) {
      currentHp.value = clamped;
    }
  }

  /// Adds [amount] XP and returns how many level-ups were triggered.
  int gainXp(int amount) {
    if (amount <= 0) {
      return 0;
    }
    var xp = currentXp.value + amount;
    var level = playerLevel.value;
    var requiredXp = xpToNextLevel.value;
    var levelsGained = 0;

    while (xp >= requiredXp) {
      xp -= requiredXp;
      level += 1;
      levelsGained += 1;
      requiredXp = xpRequiredForLevel(level);
    }

    currentXp.value = xp;
    if (levelsGained > 0) {
      playerLevel.value = level;
      xpToNextLevel.value = requiredXp;
    }
    return levelsGained;
  }

  void recordKill({int count = 1}) {
    if (count > 0) {
      runKills.value += count;
    }
  }

  void addRunGold(int amount) {
    if (amount > 0) {
      runGold.value += amount;
    }
  }

  void addRunTokens(int amount) {
    if (amount > 0) {
      runTokens.value += amount;
    }
  }

  void updateBossHud({String? bossName, double hpRatio = 0.0}) {
    if (activeBossName.value != bossName) {
      activeBossName.value = bossName;
    }
    final clamped = hpRatio.clamp(0.0, 1.0);
    if ((activeBossHpRatio.value - clamped).abs() >= 0.005 ||
        bossName == null) {
      activeBossHpRatio.value = clamped;
    }
  }

  void setEquippedLoadout({
    List<EquippedSlotInfo>? weapons,
    List<EquippedSlotInfo>? passives,
    int? activeGroupIndex,
    List<List<EquippedSlotInfo>>? groups,
  }) {
    if (weapons != null) {
      equippedWeapons.value = List<EquippedSlotInfo>.unmodifiable(weapons);
    }
    if (passives != null) {
      equippedPassives.value = List<EquippedSlotInfo>.unmodifiable(passives);
    }
    if (activeGroupIndex != null &&
        activeSkillGroup.value != activeGroupIndex) {
      activeSkillGroup.value = activeGroupIndex;
    }
    if (groups != null) {
      skillGroups.value = List<List<EquippedSlotInfo>>.unmodifiable(
        groups.map(
          (g) => List<EquippedSlotInfo>.unmodifiable(g),
        ),
      );
    } else if (weapons != null || passives != null) {
      // Synthesize 4-slot groups when populated directly in UI tests
      final combined = <EquippedSlotInfo>[
        ...equippedWeapons.value,
        ...equippedPassives.value,
      ];
      final groupCount = skillGroups.value.length.clamp(
        WeaponCatalog.baseSkillGroupCount,
        WeaponCatalog.maxSkillGroupCount,
      );
      final synthesized = List<List<EquippedSlotInfo>>.generate(
        groupCount,
        (_) => <EquippedSlotInfo>[],
      );
      for (final slot in combined) {
        for (var g = 0; g < groupCount; g++) {
          if (synthesized[g].length < WeaponCatalog.slotsPerSkillGroup) {
            synthesized[g].add(slot);
            break;
          }
        }
      }
      skillGroups.value = List<List<EquippedSlotInfo>>.unmodifiable(
        synthesized.map((g) => List<EquippedSlotInfo>.unmodifiable(g)),
      );
    }
  }

  void presentUpgradeChoices(
    List<UpgradeChoice> choices, {
    bool bossChest = false,
  }) {
    pendingUpgradeChoices.value = List<UpgradeChoice>.unmodifiable(choices);
    isBossChestReward.value = bossChest;
    phase.value = GameRunPhase.levelUp;
    notifyListeners();
  }

  void clearUpgradeChoicesAndResume() {
    pendingUpgradeChoices.value = const <UpgradeChoice>[];
    isBossChestReward.value = false;
    phase.value = GameRunPhase.playing;
    notifyListeners();
  }

  void setPaused(bool paused) {
    if (paused && phase.value == GameRunPhase.playing) {
      virtualJoystickDelta.value = Offset.zero;
      phase.value = GameRunPhase.paused;
      notifyListeners();
    } else if (!paused && phase.value == GameRunPhase.paused) {
      phase.value = GameRunPhase.playing;
      notifyListeners();
    }
  }

  void finishRun({
    required bool victory,
    bool voluntaryRetreat = false,
    int? bankedGold,
    int? bankedTokens,
  }) {
    virtualJoystickDelta.value = Offset.zero;
    stationaryFocusActive.value = false;
    wasVoluntaryRetreat.value = voluntaryRetreat;
    bankedRunGold.value = bankedGold ?? runGold.value;
    bankedRunTokens.value = bankedTokens ?? runTokens.value;
    phase.value = victory ? GameRunPhase.victory : GameRunPhase.gameOver;
    notifyListeners();
  }

  void setStationaryFocus(bool active) {
    if (stationaryFocusActive.value != active) {
      stationaryFocusActive.value = active;
    }
  }

  /// Smooth XP curve tailored for 10–15 minute Bullet Heaven runs.
  static int xpRequiredForLevel(int level) {
    if (level <= 1) {
      return 25;
    }
    return 25 + ((level - 1) * 18) + ((level - 1) * (level - 1) * 3);
  }

  @override
  void dispose() {
    phase.dispose();
    currentHp.dispose();
    maxHp.dispose();
    currentXp.dispose();
    xpToNextLevel.dispose();
    playerLevel.dispose();
    elapsedWholeSeconds.dispose();
    runGold.dispose();
    bankedRunGold.dispose();
    runTokens.dispose();
    bankedRunTokens.dispose();
    wasVoluntaryRetreat.dispose();
    runKills.dispose();
    activeBossName.dispose();
    activeBossHpRatio.dispose();
    equippedWeapons.dispose();
    equippedPassives.dispose();
    activeSkillGroup.dispose();
    skillGroups.dispose();
    pendingUpgradeChoices.dispose();
    isBossChestReward.dispose();
    activePooledEntities.dispose();
    virtualJoystickDelta.dispose();
    stationaryFocusActive.dispose();
    super.dispose();
  }
}
