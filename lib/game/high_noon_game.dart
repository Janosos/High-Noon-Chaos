import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../assets/asset_paths.dart';
import '../models/character_model.dart';
import '../models/game_session_state.dart';
import '../models/meta_progression.dart';
import '../models/weapon_model.dart';
import '../ui/theme/western_cartoon_theme.dart';
import 'pools/object_pool.dart';

/// Canonical overlay keys shared across `HighNoonGame`, `main.dart`, and all
/// Flutter UI overlays in `lib/ui/overlays/`.
abstract final class HighNoonOverlays {
  static const String mainMenu = 'MainMenu';
  static const String characterSelect = 'CharacterSelect';
  static const String cantina = 'Cantina';
  static const String settings = 'Settings';
  static const String hud = 'Hud';
  static const String levelUp = 'LevelUp';
  static const String pause = 'Pause';
  static const String gameOver = 'GameOver';

  static const List<String> all = <String>[
    mainMenu,
    characterSelect,
    cantina,
    settings,
    hud,
    levelUp,
    pause,
    gameOver,
  ];
}

/// Core `FlameGame` host for **High Noon Chaos**.
///
/// Configured with:
/// - [HasCollisionDetection] for high-density projectile/enemy/pickup hitboxes.
/// - [HasKeyboardHandlerComponents] for hybrid WASD/Arrow + Virtual Joystick input,
///   plus `Escape` pause toggling.
/// - Fixed [CameraComponent] centered on the active cowboy (`camera.follow`).
/// - Centralized [PoolRegistry] (`EnemyPool`, `ProjectilePool`, `PickupPool`,
///   `FloatingTextPool`) to sustain 60 FPS with hundreds of entities.
/// - Reactive [GameSessionState] & persistent [MetaProgression] bridges.
class HighNoonGame extends FlameGame
    with HasCollisionDetection, HasKeyboardHandlerComponents {
  HighNoonGame({
    required this.metaProgression,
    required this.sessionState,
    World? gameWorld,
    CameraComponent? gameCamera,
  }) : super(world: gameWorld ?? World(), camera: gameCamera);

  final MetaProgression metaProgression;
  final GameSessionState sessionState;
  final PoolRegistry pools = PoolRegistry();

  CharacterCatalog characterCatalog = CharacterCatalog.fallback();
  WeaponCatalog weaponCatalog = WeaponCatalog.empty();

  /// Fallback camera target positioned at the origin until `PlayerComponent`
  /// mounts and binds via [followPlayer].
  final PositionComponent playerCameraAnchor = PositionComponent(
    position: Vector2.zero(),
    anchor: Anchor.center,
  );

  PositionComponent? _followedTarget;

  /// Callback hook invoked when a new run begins so `Agent_Gameplay_Flame`
  /// managers (`InfiniteDesertMap`, `PlayerComponent`, `WeaponManager`,
  /// `WaveDirector`, `JuiceManager`) can reset and spawn cleanly.
  void Function(CharacterModel selectedHero)? onRunStarted;

  /// Callback hook invoked when the player chooses an [UpgradeChoice] poker card.
  void Function(UpgradeChoice selectedChoice)? onUpgradeSelected;

  @override
  Color backgroundColor() => WesternCartoonTheme.desertSandLight;

  /// Currently followed player component (or [playerCameraAnchor] if idle).
  PositionComponent get followedTarget => _followedTarget ?? playerCameraAnchor;

  /// Selected [CharacterModel] resolved against [characterCatalog].
  CharacterModel get selectedCharacter =>
      characterCatalog.byId(metaProgression.selectedCharacterId);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    images.prefix = AssetPaths.flameImagesPrefix;

    // Configure fixed camera centered on the player.
    camera.viewfinder.anchor = Anchor.center;
    camera.viewfinder.zoom = 1.0;

    if (!playerCameraAnchor.isMounted) {
      await world.add(playerCameraAnchor);
    }
    followPlayer(playerCameraAnchor, snap: true);

    // Load data catalogs and preload any generated spritesheets/projectiles.
    try {
      characterCatalog = await CharacterCatalog.load();
    } catch (err) {
      debugPrint('[HighNoonGame] CharacterCatalog fallback active: $err');
    }

    try {
      weaponCatalog = await WeaponCatalog.load();
    } catch (err) {
      debugPrint('[HighNoonGame] WeaponCatalog empty fallback active: $err');
    }

    await AssetPaths.preloadAvailableFlameImages(images);
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (sessionState.phase.value == GameRunPhase.playing) {
      sessionState.advanceClock(dt);
      final pooledCount = pools.totalActiveEntities;
      if (sessionState.activePooledEntities.value != pooledCount) {
        sessionState.activePooledEntities.value = pooledCount;
      }
    }
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    final childResult = super.onKeyEvent(event, keysPressed);
    if (childResult == KeyEventResult.handled) {
      return KeyEventResult.handled;
    }

    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      final currentPhase = sessionState.phase.value;
      if (currentPhase == GameRunPhase.playing) {
        pauseRun();
        return KeyEventResult.handled;
      } else if (currentPhase == GameRunPhase.paused) {
        resumeRun();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  /// Locks [camera] onto [playerTarget] so the player remains centered on screen.
  void followPlayer(PositionComponent playerTarget, {bool snap = true}) {
    _followedTarget = playerTarget;
    camera.follow(playerTarget, snap: snap);
  }

  // ---------------------------------------------------------------------------
  // Overlay & Run State Transitions
  // ---------------------------------------------------------------------------

  void showMainMenu() {
    pauseEngine();
    pools.releaseAll();
    sessionState.returnToMenu();
    _setExclusiveOverlays(const <String>[HighNoonOverlays.mainMenu]);
  }

  void openCharacterSelect() {
    _setExclusiveOverlays(const <String>[HighNoonOverlays.characterSelect]);
  }

  void openCantina() {
    _setExclusiveOverlays(const <String>[HighNoonOverlays.cantina]);
  }

  void openSettings({bool fromPause = false}) {
    if (fromPause) {
      overlays.add(HighNoonOverlays.settings);
    } else {
      _setExclusiveOverlays(const <String>[HighNoonOverlays.settings]);
    }
  }

  void closeSubMenuOverlay() {
    if (sessionState.phase.value == GameRunPhase.paused) {
      overlays.remove(HighNoonOverlays.settings);
      if (!overlays.isActive(HighNoonOverlays.pause)) {
        overlays.add(HighNoonOverlays.pause);
      }
    } else {
      showMainMenu();
    }
  }

  /// Starts a new Bullet Heaven run with [characterId] (or current selection).
  void startRun({String? characterId}) {
    final hero = characterCatalog.byId(
      characterId ?? metaProgression.selectedCharacterId,
    );
    final bonuses = metaProgression.statBonuses;
    final initialMaxHp = hero.stats.maxHp + bonuses.flatMaxHpBonus;

    final starterWeapon = weaponCatalog.weaponById(hero.startingWeaponId);
    final starterSlots = starterWeapon != null
        ? <EquippedSlotInfo>[
            EquippedSlotInfo(
              id: starterWeapon.id,
              name: starterWeapon.name,
              iconAsset: starterWeapon.iconAsset,
              level: 1,
              maxLevel: starterWeapon.maxLevel,
              isEvolved: starterWeapon.isEvolved,
            ),
          ]
        : const <EquippedSlotInfo>[];

    pools.releaseAll();
    playerCameraAnchor.position.setZero();
    followPlayer(followedTarget, snap: true);

    sessionState.startNewRun(
      characterId: hero.id,
      characterName: hero.name,
      initialMaxHp: initialMaxHp,
      starterWeapons: starterSlots,
    );

    onRunStarted?.call(hero);
    _setExclusiveOverlays(const <String>[HighNoonOverlays.hud]);
    resumeEngine();
  }

  void pauseRun() {
    if (sessionState.phase.value != GameRunPhase.playing) {
      return;
    }
    sessionState.setPaused(true);
    pauseEngine();
    overlays.add(HighNoonOverlays.pause);
  }

  void resumeRun() {
    if (sessionState.phase.value != GameRunPhase.paused) {
      return;
    }
    overlays.remove(HighNoonOverlays.settings);
    overlays.remove(HighNoonOverlays.pause);
    sessionState.setPaused(false);
    resumeEngine();
  }

  /// Pauses simulation and opens the Poker-card upgrade draft (`LevelUpOverlay`).
  void presentLevelUp(
    List<UpgradeChoice> choices, {
    bool isBossChest = false,
  }) {
    if (choices.isEmpty) {
      return;
    }
    pauseEngine();
    sessionState.presentUpgradeChoices(choices, bossChest: isBossChest);
    overlays.add(HighNoonOverlays.levelUp);
  }

  /// Applies the chosen Poker-card upgrade and resumes combat.
  void selectUpgradeChoice(UpgradeChoice choice) {
    onUpgradeSelected?.call(choice);
    overlays.remove(HighNoonOverlays.levelUp);
    sessionState.clearUpgradeChoicesAndResume();
    resumeEngine();
  }

  /// Ends the run, persists earned gold/records in [metaProgression], and
  /// displays `GameOverOverlay`.
  Future<void> triggerGameOver({bool victory = false}) async {
    pauseEngine();
    sessionState.finishRun(victory: victory);
    await metaProgression.recordRunResult(
      goldEarned: sessionState.runGold.value,
      survivalSeconds: sessionState.exactElapsedSeconds,
      kills: sessionState.runKills.value,
    );
    _setExclusiveOverlays(const <String>[
      HighNoonOverlays.hud,
      HighNoonOverlays.gameOver,
    ]);
  }

  void _setExclusiveOverlays(List<String> targetOverlays) {
    for (final existing in HighNoonOverlays.all) {
      if (!targetOverlays.contains(existing) && overlays.isActive(existing)) {
        overlays.remove(existing);
      }
    }
    for (final target in targetOverlays) {
      if (!overlays.isActive(target)) {
        overlays.add(target);
      }
    }
  }
}
