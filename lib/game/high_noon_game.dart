import 'dart:async' show unawaited;
import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../assets/asset_paths.dart';
import '../audio/western_audio_service.dart';
import '../models/achievement_service.dart';
import '../models/character_model.dart';
import '../models/game_session_state.dart';
import '../models/meta_progression.dart';
import '../models/saloon_slot_machine_service.dart';
import '../models/weapon_model.dart';
import '../services/supabase_ranking_service.dart';
import 'abilities/expansion_constructs.dart';
import 'components/enemy_component.dart';
import 'components/floating_text_component.dart';
import 'components/hazard_component.dart';
import 'components/pickup_component.dart';
import 'components/player_component.dart';
import 'components/projectile_component.dart';
import 'managers/juice_manager.dart';
import 'managers/progression_manager.dart';
import 'managers/wave_director.dart';
import 'managers/weapon_manager.dart';
import 'pools/object_pool.dart';
import 'world/infinite_desert_map.dart';

/// Canonical overlay keys shared across `HighNoonGame`, `main.dart`, and all
/// Flutter UI overlays in `lib/ui/overlays/`.
abstract final class HighNoonOverlays {
  static const String introSplash = 'IntroSplash';
  static const String mainMenu = 'MainMenu';
  static const String characterSelect = 'CharacterSelect';
  static const String cantina = 'Cantina';
  static const String slotMachine = 'SlotMachine';
  static const String achievements = 'Achievements';
  static const String leaderboard = 'Leaderboard';
  static const String auth = 'Auth';
  static const String settings = 'Settings';
  static const String hud = 'Hud';
  static const String levelUp = 'LevelUp';
  static const String pause = 'Pause';
  static const String gameOver = 'GameOver';

  static const List<String> all = <String>[
    introSplash,
    mainMenu,
    characterSelect,
    cantina,
    slotMachine,
    achievements,
    leaderboard,
    auth,
    settings,
    hud,
    levelUp,
    pause,
    gameOver,
  ];
}

typedef EnemyKilledCallback = void Function(EnemyKilledEvent event);

/// Core `FlameGame` host for **High Noon Chaos**.
///
/// Integrates:
/// - [InfiniteDesertMap], [DesertMesaBackdrop], and [DesertHorizonStrip].
/// - [PlayerComponent] + [WesternVirtualJoystick] (hybrid desktop + touch input).
/// - Pre-warmed [PoolRegistry] (`EnemyPool`, `ProjectilePool`, `FloatingTextPool`).
/// - [WaveDirector], [WeaponManager], and [JuiceManager].
/// - Phase 4 hooks ([onEnemyKilled], [onMagneticPulse], [onUpgradeSelected]).
class HighNoonGame extends FlameGame
    with HasCollisionDetection, HasKeyboardHandlerComponents {
  HighNoonGame({
    required this.metaProgression,
    required this.sessionState,
    SupabaseRankingService? rankingService,
    World? gameWorld,
    CameraComponent? gameCamera,
    Random? rng,
  }) : _rng = rng ?? Random(1885),
       _injectedRankingService = rankingService,
       super(world: gameWorld ?? World(), camera: gameCamera) {
    WesternAudioService.instance.bindMetaProgression(metaProgression);
    this.rankingService.onCloudSnapshotReceived = _applyIncomingCloudSnapshot;
    this.rankingService.onAuthenticatedUserActive =
        _handleAuthenticatedUserActive;
    this.rankingService.onBeforeLogout = _handleBeforeLogout;
    this.rankingService.onLoggedOut = _handleLoggedOut;
    _initializePools();
  }

  static const int prewarmEnemyCapacity = 96;
  static const int prewarmProjectileCapacity = 128;
  static const int prewarmPickupCapacity = 160;
  static const int prewarmFloatingTextCapacity = 64;

  final MetaProgression metaProgression;
  final GameSessionState sessionState;
  final SupabaseRankingService? _injectedRankingService;
  final PoolRegistry pools = PoolRegistry();
  final Random _rng;
  late final SaloonSlotMachineService slotMachineService =
      SaloonSlotMachineService(metaProgression: metaProgression, rng: _rng);
  late final AchievementService achievementService = AchievementService(
    metaProgression: metaProgression,
    sessionState: sessionState,
  )..onLiveUnlock = _handleLiveAchievementUnlocked;
  late final SupabaseRankingService rankingService =
      _injectedRankingService ?? SupabaseRankingService();

  String _authReturnOverlay = HighNoonOverlays.mainMenu;
  int _runStartBossesDefeated = 0;
  int _runStartWeaponsEvolved = 0;

  CharacterCatalog characterCatalog = CharacterCatalog.fallback();
  WeaponCatalog weaponCatalog = WeaponCatalog.empty();

  /// Live boot-loading progress (`0.0 .. 1.0`) consumed by `IntroSplashOverlay`.
  final ValueNotifier<double> bootLoadingProgress = ValueNotifier<double>(0.0);
  final ValueNotifier<String> bootLoadingMessage = ValueNotifier<String>(
    'Preparando el Saloon...',
  );
  final ValueNotifier<bool> isBootReady = ValueNotifier<bool>(false);

  /// Controls the top-level `IntroSplashOverlay` rendered above `GameWidget` so
  /// it mounts once on Flutter frame #1 without ever flashing or resetting when
  /// `GameWidget`'s async `onLoad()` completes.
  final ValueNotifier<bool> introSplashVisible = ValueNotifier<bool>(false);

  late final EntityPool<EnemyComponent> enemyPool;
  late final EntityPool<ProjectileComponent> projectilePool;
  late final EntityPool<PickupComponent> pickupPool;
  late final EntityPool<FloatingTextComponent> floatingTextPool;

  late final InfiniteDesertMap desertMap = InfiniteDesertMap()..game = this;
  late final DesertMesaBackdrop mesaBackdrop = DesertMesaBackdrop()
    ..game = this;
  late final DesertHorizonStrip horizonStrip = DesertHorizonStrip()
    ..game = this;
  late final WaveDirector waveDirector = WaveDirector(rng: _rng)..game = this;
  late final WeaponManager weaponManager = WeaponManager(rng: _rng)
    ..game = this;
  late final ProgressionManager progressionManager = ProgressionManager(
    rng: _rng,
  )..game = this;
  late final JuiceManager juiceManager = JuiceManager(rng: _rng)..game = this;

  PlayerComponent? playerComponent;
  WesternVirtualJoystick? virtualJoystick;

  /// Fallback camera target positioned at the origin before `PlayerComponent` mounts.
  final PositionComponent playerCameraAnchor = PositionComponent(
    position: Vector2.zero(),
    anchor: Anchor.center,
  );

  PositionComponent? _followedTarget;

  /// Callback hook invoked when a new run begins.
  void Function(CharacterModel selectedHero)? onRunStarted;

  /// Callback hook invoked when the player chooses an [UpgradeChoice] poker card.
  void Function(UpgradeChoice selectedChoice)? onUpgradeSelected;

  /// Phase 4 hook invoked whenever an enemy or boss is defeated so XP stars,
  /// gold coins, and boss chests can be spawned at `event.worldPosition`.
  EnemyKilledCallback? onEnemyKilled;

  /// Phase 4 hook invoked by `Herradura Magnética` bounces to pull nearby loot.
  void Function(Vector2 center, double radius)? onMagneticPulse;

  void _initializePools() {
    enemyPool = pools.register<EnemyComponent>(
      PoolRegistry.keyEnemies,
      EntityPool<EnemyComponent>(
        name: PoolRegistry.keyEnemies,
        factory: () => EnemyComponent()..game = this,
        initialCapacity: prewarmEnemyCapacity,
        maxIdleCapacity: 512,
      ),
    );
    projectilePool = pools.register<ProjectileComponent>(
      PoolRegistry.keyProjectiles,
      EntityPool<ProjectileComponent>(
        name: PoolRegistry.keyProjectiles,
        factory: () => ProjectileComponent()..game = this,
        initialCapacity: prewarmProjectileCapacity,
        maxIdleCapacity: 768,
      ),
    );
    pickupPool = pools.register<PickupComponent>(
      PoolRegistry.keyPickups,
      EntityPool<PickupComponent>(
        name: PoolRegistry.keyPickups,
        factory: () => PickupComponent()..game = this,
        initialCapacity: prewarmPickupCapacity,
        maxIdleCapacity: 640,
      ),
    );
    floatingTextPool = pools.register<FloatingTextComponent>(
      PoolRegistry.keyFloatingTexts,
      EntityPool<FloatingTextComponent>(
        name: PoolRegistry.keyFloatingTexts,
        factory: FloatingTextComponent.new,
        initialCapacity: prewarmFloatingTextCapacity,
        maxIdleCapacity: 256,
      ),
    );
  }

  @override
  Color backgroundColor() => const Color(0xFF140B06);

  /// Currently followed player component (or [playerCameraAnchor] if idle).
  PositionComponent get followedTarget =>
      _followedTarget ?? playerComponent ?? playerCameraAnchor;

  /// Selected [CharacterModel] resolved against [characterCatalog].
  CharacterModel get selectedCharacter =>
      characterCatalog.byId(metaProgression.selectedCharacterId);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    images.prefix = AssetPaths.flameImagesPrefix;

    camera.viewfinder.anchor = Anchor.center;
    camera.viewfinder.zoom = 1.0;

    await achievementService.runWithToastsSuppressed(() async {
      try {
        await achievementService.load();
      } catch (_) {}
      if (!metaProgression.isLoaded) {
        bootLoadingMessage.value = 'Cargando perfil del vaquero...';
        bootLoadingProgress.value = 0.04;
        try {
          await metaProgression.load();
        } catch (err) {
          debugPrint('[HighNoonGame] MetaProgression load fallback: $err');
        }
      }
      achievementService.evaluateAll();
      try {
        await rankingService.initialize();
      } catch (_) {}
      achievementService.clearPendingToasts();
    });

    // Load data catalogs and preload generated spritesheets/projectiles with live progress.
    bootLoadingMessage.value = 'Cargando catálogo de vaqueros...';
    bootLoadingProgress.value = 0.08;
    try {
      characterCatalog = await CharacterCatalog.load();
    } catch (err) {
      debugPrint('[HighNoonGame] CharacterCatalog fallback active: $err');
    }

    bootLoadingMessage.value = 'Cargando arsenal y evoluciones...';
    bootLoadingProgress.value = 0.18;
    try {
      weaponCatalog = await WeaponCatalog.load();
    } catch (err) {
      debugPrint('[HighNoonGame] WeaponCatalog empty fallback active: $err');
    }

    bootLoadingMessage.value = 'Cargando animaciones y proyectiles...';
    await AssetPaths.preloadAvailableFlameImages(
      images,
      onProgress: (done, total) {
        final ratio = total <= 0 ? 1.0 : done / total;
        bootLoadingProgress.value = 0.18 + (ratio * 0.72);
      },
    );
    final isWidgetTest = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    if (!isWidgetTest) {
      try {
        await images.load(AssetPaths.flamePath(AssetPaths.iconCasinoToken));
      } catch (_) {}
    }

    bootLoadingMessage.value = 'Montando el Viejo Oeste...';
    bootLoadingProgress.value = 0.94;
    await _ensureCoreWorldComponentsMounted();

    bootLoadingMessage.value = '¡Listo para el duelo!';
    bootLoadingProgress.value = 1.0;
    isBootReady.value = true;
  }

  Future<void> _ensureCoreWorldComponentsMounted() async {
    if (!mesaBackdrop.isMounted) {
      await camera.backdrop.add(mesaBackdrop);
    }
    if (!horizonStrip.isMounted) {
      await camera.viewport.add(horizonStrip);
    }
    if (!desertMap.isMounted) {
      await world.add(desertMap);
    }
    if (!playerCameraAnchor.isMounted) {
      await world.add(playerCameraAnchor);
    }
    if (!weaponManager.isMounted) {
      await world.add(weaponManager);
    }
    if (!progressionManager.isMounted) {
      await world.add(progressionManager);
    }
    if (!waveDirector.isMounted) {
      await world.add(waveDirector);
    }
    if (!juiceManager.isMounted) {
      await world.add(juiceManager);
    }

    if (playerComponent == null) {
      final hero = selectedCharacter;
      final createdPlayer = PlayerComponent(character: hero)..game = this;
      playerComponent = createdPlayer;
      await world.add(createdPlayer);
    }

    if (virtualJoystick == null) {
      final joy = WesternVirtualJoystick(hostGame: this)..game = this;
      virtualJoystick = joy;
      playerComponent?.virtualJoystick = joy;
      await camera.viewport.add(joy);
    }

    followPlayer(playerComponent ?? playerCameraAnchor, snap: true);
  }

  /// Synchronously guarantees core gameplay managers & player are attached to
  /// `world` even when `startRun()` is called before `onLoad()` finishes in tests.
  void _ensureCoreComponentsAttachedSync(CharacterModel hero) {
    if (mesaBackdrop.parent == null) {
      camera.backdrop.add(mesaBackdrop);
    }
    if (horizonStrip.parent == null) {
      camera.viewport.add(horizonStrip);
    }
    if (desertMap.parent == null) {
      world.add(desertMap);
    }
    if (weaponManager.parent == null) {
      world.add(weaponManager);
    }
    if (progressionManager.parent == null) {
      world.add(progressionManager);
    }
    if (waveDirector.parent == null) {
      world.add(waveDirector);
    }
    if (juiceManager.parent == null) {
      world.add(juiceManager);
    }

    var player = playerComponent;
    if (player == null) {
      player = PlayerComponent(character: hero)..game = this;
      playerComponent = player;
      world.add(player);
    } else if (player.parent == null) {
      player.game = this;
      world.add(player);
    }

    var joy = virtualJoystick;
    if (joy == null) {
      joy = WesternVirtualJoystick(hostGame: this)..game = this;
      virtualJoystick = joy;
      camera.viewport.add(joy);
    } else if (joy.parent == null) {
      joy.game = this;
      camera.viewport.add(joy);
    }
    player.virtualJoystick = joy;
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _syncResponsiveCameraZoom(size);
  }

  void _syncResponsiveCameraZoom(Vector2 viewportSize) {
    if (viewportSize.x <= 0 || viewportSize.y <= 0) {
      return;
    }
    final shortest = min(viewportSize.x, viewportSize.y);
    // Keep 1.0 zoom on desktop/tablet (>= 650px shortest side); zoom out gently
    // on compact mobile screens so phones enjoy wide visibility of approaching hordes.
    final targetZoom = shortest >= 650.0
        ? 1.0
        : (0.76 + (shortest / 650.0) * 0.24).clamp(0.78, 1.0);
    if ((camera.viewfinder.zoom - targetZoom).abs() > 0.01) {
      camera.viewfinder.zoom = targetZoom;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);

    if (sessionState.phase.value == GameRunPhase.playing) {
      if (!(playerComponent?.isDead ?? false)) {
        sessionState.advanceClock(dt);
      }
      juiceManager.applyCameraShake(dt);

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

    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.tab ||
            event.logicalKey == LogicalKeyboardKey.keyQ) &&
        sessionState.phase.value == GameRunPhase.playing &&
        !(playerComponent?.isDead ?? false)) {
      switchSkillGroup();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// Locks [camera] onto [playerTarget] so the player remains centered on screen.
  void followPlayer(PositionComponent playerTarget, {bool snap = true}) {
    _followedTarget = playerTarget;
    camera.follow(playerTarget, snap: snap);
  }

  /// Switches the active 4-slot ability group (`Grupo 1` <-> `Grupo 2`).
  void switchSkillGroup([int? groupIndex]) {
    if (groupIndex != null) {
      weaponManager.setActiveGroup(groupIndex);
    } else {
      weaponManager.toggleActiveGroup();
    }
    WesternAudioService.instance.playButtonTap();
    if (playerComponent != null && sessionState.phase.value == GameRunPhase.playing) {
      spawnFloatingLabel(
        label: '¡GRUPO ${weaponManager.activeGroupIndex + 1} ACTIVO!',
        worldPosition: playerComponent!.position,
        kind: FloatingTextKind.heal,
      );
    }
  }

  /// Automatically pauses the active duel when the player switches browser tabs,
  /// minimizes the desktop window, or switches apps/locks screen on Android.
  void autoPauseOnFocusLost() {
    if (sessionState.phase.value == GameRunPhase.playing &&
        !(playerComponent?.isDead ?? false)) {
      pauseRun();
    }
  }

  /// Rolls critical strike against `playerComponent.effectiveCritChance` and
  /// `playerComponent.effectiveCritDamageMultiplier`.
  (double, bool) rollCriticalDamage(double baseDamage) {
    final critChance = playerComponent?.effectiveCritChance ?? 0.05;
    if (_rng.nextDouble() < critChance) {
      final critMult = playerComponent?.effectiveCritDamageMultiplier ?? 1.75;
      return (baseDamage * critMult, true);
    }
    return (baseDamage, false);
  }

  /// Rolls a general probability check (`0.0..1.0`) using the run's RNG.
  bool rollProbability(double probability) {
    if (probability <= 0.0) {
      return false;
    }
    if (probability >= 1.0) {
      return true;
    }
    return _rng.nextDouble() < probability;
  }

  /// Acquires and launches a `linear`, `piercing`, or `homingPhantom` shot from [projectilePool].
  ProjectileComponent spawnBallisticProjectile({
    required Vector2 origin,
    required Vector2 direction,
    required double speed,
    required double damage,
    required bool isCritical,
    required String spriteAsset,
    required double hitboxRadius,
    required double maxDuration,
    required int pierceCount,
    double knockbackStrength = 115.0,
    bool piercingArchetype = false,
    bool homing = false,
    Color? tintColor,
  }) {
    final effectiveHoming =
        homing || (playerComponent?.enablesHomingBallistics ?? false);
    final proj = projectilePool.acquire(mountTo: world);
    proj.configureBallistic(
      origin: origin,
      direction: direction,
      speed: speed,
      damage: damage,
      isCritical: isCritical,
      spriteAsset: spriteAsset,
      hitboxRadius: hitboxRadius,
      maxDuration: maxDuration,
      pierceCount: pierceCount,
      knockbackStrength: knockbackStrength,
      piercingArchetype: piercingArchetype,
      homing: effectiveHoming,
      tintColor: tintColor,
    );
    return proj;
  }

  /// Spawns a custom cartoon floating label from [floatingTextPool] when
  /// `metaProgression.damageNumbersEnabled` is active.
  FloatingTextComponent? spawnFloatingLabel({
    required String label,
    required Vector2 worldPosition,
    FloatingTextKind kind = FloatingTextKind.normal,
  }) {
    if (!metaProgression.damageNumbersEnabled) {
      return null;
    }
    final textComp = floatingTextPool.acquire(mountTo: world);
    textComp.configure(
      label: label,
      worldPosition: worldPosition,
      textKind: kind,
      driftX: (_rng.nextDouble() - 0.5) * 32.0,
      onFinished: floatingTextPool.release,
    );
    return textComp;
  }

  /// Spawns a cartoon floating combat number from [floatingTextPool] when
  /// `metaProgression.damageNumbersEnabled` is active.
  FloatingTextComponent? spawnFloatingDamage({
    required double amount,
    required Vector2 worldPosition,
    FloatingTextKind kind = FloatingTextKind.normal,
  }) {
    if (!metaProgression.damageNumbersEnabled) {
      return null;
    }
    final displayInt = max(1, amount.round());
    final String label;
    switch (kind) {
      case FloatingTextKind.critical:
        label = '$displayInt!';
      case FloatingTextKind.heal:
        label = '+$displayInt';
      case FloatingTextKind.playerHurt:
        label = '-$displayInt';
      case FloatingTextKind.normal:
      case FloatingTextKind.venom:
      case FloatingTextKind.burn:
        label = '$displayInt';
    }
    return spawnFloatingLabel(
      label: label,
      worldPosition: worldPosition,
      kind: kind,
    );
  }

  /// Awards run gold scaled by cowboy passive (*"Tengo un Plan"*), Cantina, and
  /// `bolsa_pepitas`.
  int awardRunGold(int baseAmount) {
    if (baseAmount <= 0) {
      return 0;
    }
    final mult = playerComponent?.effectiveGoldMultiplier ?? 1.0;
    final scaled = max(1, (baseAmount * mult).round());
    sessionState.addRunGold(scaled);
    return scaled;
  }

  /// Awards unlimited Saloon Casino Tokens (`Fichas`) collected during a duel.
  int awardRunTokens(int amount) {
    if (amount <= 0) {
      return 0;
    }
    sessionState.addRunTokens(amount);
    return amount;
  }

  int _computeEarnedRunTokens() {
    final looted = sessionState.runTokens.value;
    final killMilestoneTokens = sessionState.runKills.value ~/ 350;
    final timeMilestoneTokens = (sessionState.exactElapsedSeconds / 180.0)
        .floor();
    return looted + killMilestoneTokens + timeMilestoneTokens;
  }

  /// Handles enemy defeat, boss HUD cleanup, particle burst, pooled loot drops
  /// via [progressionManager], optional [onEnemyKilled] observer dispatch, and
  /// recycling into [enemyPool].
  void handleEnemyKilled(EnemyComponent enemy) {
    final deathPos = enemy.position.clone();
    final arch = enemy.archetype;

    sessionState.recordKill();
    WesternAudioService.instance.playEnemyDefeated(isBoss: arch.isBoss);
    if (arch.isBoss) {
      achievementService.recordBossDefeated();
    }
    juiceManager.emitEnemyDeathBurst(deathPos, isBoss: arch.isBoss);

    final event = EnemyKilledEvent(
      archetype: arch,
      worldPosition: deathPos,
      xpReward: enemy.xpReward,
      xpTier: arch.xpTier,
      goldDropChance: enemy.goldDropChance,
      goldAmount: enemy.goldAmount,
      isBoss: arch.isBoss,
      dropsBossChest: arch.dropsBossChest,
      enemySerial: enemy.spawnSerial,
    );

    enemyPool.release(enemy);

    final hero = playerComponent;
    if (hero != null && !hero.isDead) {
      hero.notifyEnemyKilled(event);
    }

    if (arch.isBoss) {
      _refreshActiveBossBanner();
    }

    progressionManager.handleEnemyKilled(event);
    onEnemyKilled?.call(event);
  }

  void _refreshActiveBossBanner() {
    for (final candidate in enemyPool.activeEntities) {
      if (candidate.isAlive && candidate.archetype.isBoss) {
        sessionState.updateBossHud(
          bossName: candidate.archetype.name,
          hpRatio: candidate.hpRatio,
        );
        return;
      }
    }
    sessionState.updateBossHud(bossName: null, hpRatio: 0.0);
  }

  void triggerMagneticPulse(Vector2 center, double radius) {
    progressionManager.handleMagneticPulse(center, radius);
    onMagneticPulse?.call(center, radius);
  }

  void handlePlayerDeath() {
    triggerGameOver(victory: false);
  }

  void _cleanupTransientArenaEntities() {
    pools.releaseAll();
    weaponManager.clearAllActiveConstructs();
    progressionManager.resetForRun();
    juiceManager.reset();
    playerComponent?.clearInputState();

    // Remove any lingering transient hazards or allied summons in `world`.
    for (final child in world.children.toList(growable: false)) {
      if (child is PooledConstructComponent) {
        child.recycleToPool();
      } else if (child is FirePuddleComponent ||
          child is ExplosionEffectComponent ||
          child is VenomSnakeComponent ||
          child is CactusTurretComponent ||
          child is SpinningLassoComponent ||
          child is ChameleonTongueWhipComponent ||
          child is FiestaShockwaveComponent) {
        child.removeFromParent();
      }
    }
    ExpansionConstructPools.clearAllPools();
  }

  // ---------------------------------------------------------------------------
  // Overlay & Run State Transitions
  // ---------------------------------------------------------------------------

  /// Completes the opening Creator Intro screen and transitions to `MainMenu`.
  void finishIntroSplash() => showMainMenu();

  void showMainMenu() {
    pauseEngine();
    _cleanupTransientArenaEntities();
    sessionState.returnToMenu();
    WesternAudioService.instance.setConcentrationDucking(false);
    WesternAudioService.instance.setMusicTrack(WesternMusicTrack.saloonMenu);
    _setExclusiveOverlays(const <String>[HighNoonOverlays.mainMenu]);
  }

  /// Alias matching Phase 3/5 lifecycle contract (`returnToMainMenu`).
  void returnToMainMenu() => showMainMenu();

  void openCharacterSelect() {
    WesternAudioService.instance.setConcentrationDucking(false);
    WesternAudioService.instance.setMusicTrack(WesternMusicTrack.saloonMenu);
    _setExclusiveOverlays(const <String>[HighNoonOverlays.characterSelect]);
  }

  void openCantina() {
    WesternAudioService.instance.setConcentrationDucking(false);
    WesternAudioService.instance.setMusicTrack(WesternMusicTrack.saloonMenu);
    _setExclusiveOverlays(const <String>[HighNoonOverlays.cantina]);
  }

  void openSlotMachine() {
    WesternAudioService.instance.setConcentrationDucking(false);
    WesternAudioService.instance.setMusicTrack(WesternMusicTrack.saloonMenu);
    _setExclusiveOverlays(const <String>[HighNoonOverlays.slotMachine]);
  }

  void openAchievements() {
    WesternAudioService.instance.setConcentrationDucking(false);
    WesternAudioService.instance.setMusicTrack(WesternMusicTrack.saloonMenu);
    _setExclusiveOverlays(const <String>[HighNoonOverlays.achievements]);
  }

  void openLeaderboard() {
    WesternAudioService.instance.setConcentrationDucking(false);
    WesternAudioService.instance.setMusicTrack(WesternMusicTrack.saloonMenu);
    if (sessionState.phase.value == GameRunPhase.gameOver ||
        sessionState.phase.value == GameRunPhase.victory) {
      _authReturnOverlay = HighNoonOverlays.gameOver;
    } else {
      _authReturnOverlay = HighNoonOverlays.mainMenu;
    }
    _setExclusiveOverlays(const <String>[HighNoonOverlays.leaderboard]);
  }

  void openAuth({String? returnOverlay}) {
    WesternAudioService.instance.setConcentrationDucking(false);
    WesternAudioService.instance.setMusicTrack(WesternMusicTrack.saloonMenu);
    _authReturnOverlay = returnOverlay ?? HighNoonOverlays.mainMenu;
    _setExclusiveOverlays(const <String>[HighNoonOverlays.auth]);
  }

  void closeAuthOverlay() {
    if (_authReturnOverlay == HighNoonOverlays.leaderboard) {
      _setExclusiveOverlays(const <String>[HighNoonOverlays.leaderboard]);
    } else if (_authReturnOverlay == HighNoonOverlays.gameOver &&
        (sessionState.phase.value == GameRunPhase.gameOver ||
            sessionState.phase.value == GameRunPhase.victory)) {
      _setExclusiveOverlays(const <String>[
        HighNoonOverlays.hud,
        HighNoonOverlays.gameOver,
      ]);
    } else {
      showMainMenu();
    }
  }

  void openSettings({bool fromPause = false}) {
    if (fromPause) {
      _safeAddOverlay(HighNoonOverlays.settings);
    } else {
      _setExclusiveOverlays(const <String>[HighNoonOverlays.settings]);
    }
  }

  void closeSubMenuOverlay() {
    if (sessionState.phase.value == GameRunPhase.paused) {
      _safeRemoveOverlay(HighNoonOverlays.settings);
      if (!overlays.isActive(HighNoonOverlays.pause)) {
        _safeAddOverlay(HighNoonOverlays.pause);
      }
    } else {
      showMainMenu();
    }
  }

  /// Starts a fresh Bullet Heaven run with [characterId] (or current selection).
  void startRun({String? characterId, bool spawnInitialWave = true}) {
    final hero = characterCatalog.byId(
      characterId ?? metaProgression.selectedCharacterId,
    );
    final bonuses = metaProgression.statBonusesFor(hero.id);
    final initialMaxHp = hero.stats.maxHp + bonuses.flatMaxHpBonus;

    _cleanupTransientArenaEntities();
    _ensureCoreComponentsAttachedSync(hero);

    playerCameraAnchor.position.setZero();

    _runStartBossesDefeated = achievementService.totalBossesDefeated;
    _runStartWeaponsEvolved = achievementService.totalWeaponsEvolved;

    sessionState.startNewRun(
      characterId: hero.id,
      characterName: hero.name,
      initialMaxHp: initialMaxHp,
      skillGroupCount: metaProgression.unlockedSkillGroupCount,
    );

    weaponManager.resetForHero(hero);
    progressionManager.resetForRun();
    playerComponent!.resetForRun(hero);
    followPlayer(playerComponent!, snap: true);
    camera.viewfinder.position.setZero();
    if (hasLayout) {
      _syncResponsiveCameraZoom(size);
    }

    waveDirector.resetForRun(spawnInitialSkirmish: spawnInitialWave);
    sessionState.activePooledEntities.value = pools.totalActiveEntities;

    onRunStarted?.call(hero);
    WesternAudioService.instance.setConcentrationDucking(false);
    WesternAudioService.instance.setMusicTrack(WesternMusicTrack.desertDuel);
    _setExclusiveOverlays(const <String>[HighNoonOverlays.hud]);
    resumeEngine();
  }

  /// Alias matching Phase 3 lifecycle contract (`startNewRun`).
  void startNewRun({String? characterId, bool spawnInitialWave = true}) =>
      startRun(characterId: characterId, spawnInitialWave: spawnInitialWave);

  /// Restarts a fresh duel using the currently active cowboy.
  void restartRun({bool spawnInitialWave = true}) => startRun(
    characterId: sessionState.activeCharacterId,
    spawnInitialWave: spawnInitialWave,
  );

  void pauseRun() {
    if (sessionState.phase.value != GameRunPhase.playing ||
        (playerComponent?.isDead ?? false)) {
      return;
    }
    playerComponent?.clearInputState();
    sessionState.setPaused(true);
    pauseEngine();
    _safeAddOverlay(HighNoonOverlays.pause);
  }

  void resumeRun() {
    if (sessionState.phase.value != GameRunPhase.paused) {
      return;
    }
    _safeRemoveOverlay(HighNoonOverlays.settings);
    _safeRemoveOverlay(HighNoonOverlays.pause);
    sessionState.setPaused(false);
    resumeEngine();
  }

  /// Pauses simulation and opens the Poker-card upgrade draft (`LevelUpOverlay`),
  /// lowering music volume so the player can concentrate on card selection.
  void presentLevelUp(
    List<UpgradeChoice> choices, {
    bool isBossChest = false,
  }) {
    if (choices.isEmpty) {
      return;
    }
    playerComponent?.clearInputState();
    pauseEngine();
    WesternAudioService.instance.setConcentrationDucking(true);
    sessionState.presentUpgradeChoices(choices, bossChest: isBossChest);
    _safeAddOverlay(HighNoonOverlays.levelUp);
  }

  /// Applies the chosen Poker-card upgrade (and optional [targetGroup] for new
  /// acquisitions); if more level-ups are queued, immediately drafts the next 3
  /// cards, otherwise restores music volume and resumes combat.
  void selectUpgradeChoice(UpgradeChoice choice, {int? targetGroup}) {
    progressionManager.applySelectedChoice(choice, targetGroup: targetGroup);
    onUpgradeSelected?.call(choice);

    if (progressionManager.advanceQueuedLevelUpIfAny()) {
      WesternAudioService.instance.setConcentrationDucking(true);
      _safeAddOverlay(HighNoonOverlays.levelUp);
      return;
    }

    WesternAudioService.instance.setConcentrationDucking(false);
    _safeRemoveOverlay(HighNoonOverlays.levelUp);
    sessionState.clearUpgradeChoicesAndResume();
    resumeEngine();
  }

  /// Ends the run, persists earned gold/tokens/records in [metaProgression], and
  /// displays `GameOverOverlay` while returning background audio to `saloonMenu`.
  Future<void> triggerGameOver({bool victory = false}) async {
    if (sessionState.phase.value == GameRunPhase.gameOver ||
        sessionState.phase.value == GameRunPhase.victory) {
      return;
    }
    final earnedGold = sessionState.runGold.value;
    final earnedTokens = _computeEarnedRunTokens();
    playerComponent?.clearInputState();
    pauseEngine();
    WesternAudioService.instance.setConcentrationDucking(false);
    WesternAudioService.instance.setMusicTrack(WesternMusicTrack.saloonMenu);
    sessionState.finishRun(
      victory: victory,
      voluntaryRetreat: false,
      bankedGold: earnedGold,
      bankedTokens: earnedTokens,
    );
    await metaProgression.recordRunResult(
      goldEarned: earnedGold,
      tokensEarned: earnedTokens,
      survivalSeconds: sessionState.exactElapsedSeconds,
      kills: sessionState.runKills.value,
    );
    unawaited(
      _submitCurrentRunToRanking(
        victory: victory,
        voluntaryRetreat: false,
        bankedGold: earnedGold,
        bankedTokens: earnedTokens,
      ),
    );
    _setExclusiveOverlays(const <String>[
      HighNoonOverlays.hud,
      HighNoonOverlays.gameOver,
    ]);
  }

  /// Voluntarily ends the current run from Pause, banking only **half (`50%`)**
  /// of the coins and fichas earned in the active run and opening `GameOverOverlay`.
  Future<void> retreatFromRun() async {
    if (sessionState.phase.value == GameRunPhase.gameOver ||
        sessionState.phase.value == GameRunPhase.victory) {
      return;
    }
    final halfGold = sessionState.runGold.value ~/ 2;
    final halfTokens = _computeEarnedRunTokens() ~/ 2;
    playerComponent?.clearInputState();
    pauseEngine();
    WesternAudioService.instance.setConcentrationDucking(false);
    WesternAudioService.instance.setMusicTrack(WesternMusicTrack.saloonMenu);
    sessionState.finishRun(
      victory: false,
      voluntaryRetreat: true,
      bankedGold: halfGold,
      bankedTokens: halfTokens,
    );
    await metaProgression.recordRunResult(
      goldEarned: halfGold,
      tokensEarned: halfTokens,
      survivalSeconds: sessionState.exactElapsedSeconds,
      kills: sessionState.runKills.value,
    );
    unawaited(
      _submitCurrentRunToRanking(
        victory: false,
        voluntaryRetreat: true,
        bankedGold: halfGold,
        bankedTokens: halfTokens,
      ),
    );
    _setExclusiveOverlays(const <String>[
      HighNoonOverlays.hud,
      HighNoonOverlays.gameOver,
    ]);
  }

  bool get _isWidgetTest => WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  Map<String, dynamic> buildCloudSavePayload() {
    return metaProgression.exportCloudSnapshot(
      unlockedAchievements: achievementService.unlockedIds.toList(
        growable: false,
      ),
      totalBossesDefeated: achievementService.totalBossesDefeated,
      totalWeaponsEvolved: achievementService.totalWeaponsEvolved,
    );
  }

  Future<bool> saveCloudProgress() async {
    return rankingService.saveCloudProgress(buildCloudSavePayload());
  }

  /// Syncs Cantina / Saloon purchases to the active cloud account in the background.
  void notifyMenuProgressionChanged() {
    if (!_isWidgetTest &&
        rankingService.isAuthenticated &&
        !rankingService.isCloudSaving) {
      unawaited(saveCloudProgress());
    }
  }

  void _handleLiveAchievementUnlocked() {
    if (!_isWidgetTest &&
        rankingService.isAuthenticated &&
        !rankingService.isCloudSaving) {
      unawaited(saveCloudProgress());
    }
  }

  Future<void> _handleAuthenticatedUserActive(String userId) async {
    if (userId.isEmpty) {
      return;
    }
    final bound = metaProgression.boundAccountUserId;
    if (bound == null || bound.isEmpty) {
      await metaProgression.setBoundAccountUserId(userId);
      return;
    }
    if (bound != userId) {
      await achievementService.runWithToastsSuppressed(() async {
        achievementService.clearPendingToasts();
        await metaProgression.resetProgress();
        await achievementService.resetAchievements();
        achievementService.clearPendingToasts();
        await metaProgression.setBoundAccountUserId(userId);
      });
    }
  }

  Future<void> _handleBeforeLogout() async {
    if (rankingService.isAuthenticated && !rankingService.isCloudSaving) {
      await saveCloudProgress();
    }
  }

  Future<void> _handleLoggedOut() async {
    await achievementService.runWithToastsSuppressed(() async {
      achievementService.clearPendingToasts();
      await metaProgression.resetProgress();
      await achievementService.resetAchievements();
      achievementService.clearPendingToasts();
    });
  }

  Future<void> _applyIncomingCloudSnapshot(Map<String, dynamic> cloud) async {
    await achievementService.runWithToastsSuppressed(() async {
      achievementService.clearPendingToasts();
      final uid = rankingService.currentUser?.id;
      if (uid != null && uid.isNotEmpty) {
        await metaProgression.setBoundAccountUserId(uid);
      }
      await achievementService.mergeCloudSnapshot(cloud);
      await metaProgression.mergeCloudSnapshot(cloud);
      achievementService.evaluateAll();
      achievementService.clearPendingToasts();
    });
  }

  Future<void> _submitCurrentRunToRanking({
    required bool victory,
    required bool voluntaryRetreat,
    required int bankedGold,
    required int bankedTokens,
  }) async {
    final bossesDelta = max(
      0,
      achievementService.totalBossesDefeated - _runStartBossesDefeated,
    );
    final evolvedSlots = sessionState.skillGroups.value
        .expand((g) => g)
        .where((slot) => slot.isEvolved)
        .length;
    final evolvedDelta = max(
      evolvedSlots,
      max(0, achievementService.totalWeaponsEvolved - _runStartWeaponsEvolved),
    );
    await rankingService.submitFinishedRun(
      characterId: sessionState.activeCharacterId,
      characterName: sessionState.activeCharacterName,
      survivalSeconds: sessionState.exactElapsedSeconds,
      kills: sessionState.runKills.value,
      playerLevel: sessionState.playerLevel.value,
      goldEarned: bankedGold,
      tokensEarned: bankedTokens,
      bossesDefeated: bossesDelta,
      weaponsEvolved: evolvedDelta,
      victory: victory,
      voluntaryRetreat: voluntaryRetreat,
      unlockedCharactersCount: metaProgression.unlockedCharacterIds.length,
      achievementsUnlockedCount: achievementService.unlockedCount,
      totalWalletCoins: metaProgression.totalGold,
      cloudSaveData: buildCloudSavePayload(),
    );
  }

  void _safeAddOverlay(String name) {
    if (overlays.registeredOverlays.contains(name) && !overlays.isActive(name)) {
      overlays.add(name);
    }
  }

  void _safeRemoveOverlay(String name) {
    if (overlays.isActive(name)) {
      overlays.remove(name);
    }
  }

  void _setExclusiveOverlays(List<String> targetOverlays) {
    introSplashVisible.value = targetOverlays.contains(
      HighNoonOverlays.introSplash,
    );
    for (final existing in HighNoonOverlays.all) {
      if (!targetOverlays.contains(existing) && overlays.isActive(existing)) {
        overlays.remove(existing);
      }
    }
    for (final target in targetOverlays) {
      _safeAddOverlay(target);
    }
  }
}
