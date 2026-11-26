# Graph Report - High-Noon-Chaos  (2026-11-26)

## Corpus Check
- cluster-only mode — file stats not available

## Summary
- 1961 nodes · 3048 edges · 50 communities (46 shown, 4 thin omitted)
- Extraction: 93% EXTRACTED · 7% INFERRED · 0% AMBIGUOUS · INFERRED: 224 edges (avg confidence: 0.88)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `13a5448a`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- weapon_model.dart
- asset_paths.dart
- meta_progression.dart
- character_model.dart
- enemy_model.dart
- game_session_state.dart
- high_noon_game.dart
- object_pool.dart
- western_cartoon_theme.dart
- main.dart
- pickup_component.dart
- pubspec.yaml
- analysis_options.yaml
- HighNoonGame
- High Noon Chaos
- AssetPaths
- sync_graphify.py
- CartoonCanvas
- hazard_component.dart
- progression_manager.dart
- enemy_component.dart
- player_component.dart
- projectile_component.dart
- juice_manager.dart
- infinite_desert_map.dart
- weapon_manager.dart
- floating_text_component.dart
- HasGameReference
- wave_director.dart
- phase3_gameplay_loop_test.dart
- phase4_progression_and_evolutions_test.dart
- WesternVirtualJoystick
- ../../assets/asset_paths.dart
- widget_test.dart
- List
- main_menu_overlay.dart
- hud_overlay.dart
- pause_overlay.dart
- character_select_overlay.dart
- phase5_ui_overlays_test.dart
- level_up_overlay.dart
- settings_overlay.dart
- game_over_overlay.dart
- PositionComponent
- vercel.json
- vercel_build.sh
- intro_splash_overlay.dart
- install_character_portraits.py
- weapons_evolutions.json
- State

## God Nodes (most connected - your core abstractions)
1. `AssetPaths` - 82 edges
2. `CartoonCanvas` - 69 edges
3. `P` - 52 edges
4. `save_png()` - 44 edges
5. `with_alpha()` - 29 edges
6. `generate_all()` - 27 edges
7. `generate_portrait_comisario_leno()` - 22 edges
8. `generate_portrait_mariachi_solitario()` - 22 edges
9. `star_polygon()` - 21 edges
10. `generate_portrait_jinete_calavera()` - 21 edges

## Surprising Connections (you probably didn't know these)
- `_TestHarnessGame` --inherits--> `HighNoonGame`  [EXTRACTED]
  test/phase3_gameplay_loop_test.dart → lib/game/high_noon_game.dart
- `_Phase4HarnessGame` --inherits--> `HighNoonGame`  [EXTRACTED]
  test/phase4_progression_and_evolutions_test.dart → lib/game/high_noon_game.dart
- `_Phase5UiHarnessGame` --inherits--> `HighNoonGame`  [EXTRACTED]
  test/phase5_ui_overlays_test.dart → lib/game/high_noon_game.dart
- `_DummyPooledEntity` --mixes_in--> `Poolable`  [EXTRACTED]
  test/widget_test.dart → lib/game/pools/object_pool.dart
- `_draw_cowboy_boots_and_legs()` --uses--> `CartoonCanvas`  [INFERRED]
  tools/_art_actors_and_portraits.py → tools/_art_core.py

## Import Cycles
- None detected.

## Communities (50 total, 4 thin omitted)

### Community 0 - "weapon_model.dart"
Cohesion: 0.02
Nodes (103): areaRadius, baseWeaponId, bonusPerLevel, bounceCount, canEvolve, category, combinableBaseWeapons, cooldown (+95 more)

### Community 1 - "asset_paths.dart"
Cohesion: 0.02
Nodes (105): allImages, arturoMorganSheet, banditSheet, bossChest, bossFrameSize, bossScorpionKingSheet, bossSheriffSkullSheet, btnWoodPlank (+97 more)

### Community 2 - "meta_progression.dart"
Cohesion: 0.03
Nodes (64): addGold, baseCost, _bestSurvivalSeconds, bonusPerLevel, canAffordCantinaUpgrade, cantinaLevel, _cantinaLevels, CantinaStatBonuses (+56 more)

### Community 3 - "character_model.dart"
Cohesion: 0.03
Nodes (59): all, areaRadiusBonus, armor, attackSpeedMultiplier, _byId, CharacterModel, CharacterPassive, CharacterStats (+51 more)

### Community 4 - "enemy_model.dart"
Cohesion: 0.04
Nodes (47): all, bandit, baseContactDamage, baseGoldAmount, baseHp, baseMoveSpeed, baseXpReward, behavior (+39 more)

### Community 5 - "game_session_state.dart"
Cohesion: 0.04
Nodes (45): activeBossHpRatio, activeBossName, _activeCharacterId, _activeCharacterName, activePooledEntities, addRunGold, advanceClock, clearUpgradeChoicesAndResume (+37 more)

### Community 6 - "high_noon_game.dart"
Cohesion: 0.02
Nodes (76): all, awardRunGold, backgroundColor, cantina, characterCatalog, characterSelect, _cleanupTransientArenaEntities, closeSubMenuOverlay (+68 more)

### Community 7 - "object_pool.dart"
Cohesion: 0.05
Nodes (33): acquire, acquireCount, _active, activeCount, activeEntities, _available, availableCount, clear (+25 more)

### Community 8 - "western_cartoon_theme.dart"
Cohesion: 0.03
Nodes (58): accentColor, assetIcon, assetPath, banditCrimson, build, cactusGreen, color, colorBlendMode (+50 more)

### Community 9 - "main.dart"
Cohesion: 0.10
Nodes (9): build, game, load, main, metaProgression, sessionState, showIntroOnBoot, GameSessionState (+1 more)

### Community 10 - "pickup_component.dart"
Cohesion: 0.04
Nodes (43): absorbMergedXp, _age, _amount, _applyStarVisuals, _bobPhase, bossChestCollectionRadius, _chestBeaconFillPaint, _chestBeaconStrokePaint (+35 more)

### Community 11 - "pubspec.yaml"
Cohesion: 0.10
Nodes (20): dependencies, cupertino_icons, flame, flutter, material_ui, shared_preferences, description, dev_dependencies (+12 more)

### Community 12 - "analysis_options.yaml"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 13 - "HighNoonGame"
Cohesion: 0.29
Nodes (5): FlameGame, HighNoonGame, _TestHarnessGame, _Phase4HarnessGame, _Phase5UiHarnessGame

### Community 14 - "High Noon Chaos"
Cohesion: 0.22
Nodes (8): Características del MVP Jugable, Despliegue Web Jugable en Vercel, Ejecución Local, Pruebas y Graphify, Estructura del Proyecto, High Noon Chaos, Personajes y Evoluciones de Armas, Recetas de Evolución (Arma Nvl 5 + Pasiva), Vaqueros Jugables (MVP) + Expansión en JSON

### Community 16 - "sync_graphify.py"
Cohesion: 0.12
Nodes (8): _mean_border_diff_x(), _mean_border_diff_y(), parse_dart_asset_paths(), verify_all(), _enrich_assets_and_catalogs(), main(), _run_graphify(), _slug()

### Community 17 - "CartoonCanvas"
Cohesion: 0.06
Nodes (69): _actor_pose(), _draw_cowboy_boots_and_legs(), _draw_mini_revolver(), generate_all_portraits(), generate_arturo_morgan_sheet(), generate_bandit_sheet(), generate_boss_scorpion_king_sheet(), generate_boss_sheriff_skull_sheet() (+61 more)

### Community 18 - "hazard_component.dart"
Cohesion: 0.02
Nodes (97): angularSpeed, _appliedImpact, _applyFlamePulse, _applyImmediateWaveDamage, _applySegmentHitsAndLootPull, biteDamage, _biteTimer, _blastRadius (+89 more)

### Community 19 - "progression_manager.dart"
Cohesion: 0.06
Nodes (31): advanceQueuedLevelUpIfAny, applySelectedChoice, _buildFallbackChoices, _buildPassiveSynergyHint, _buildWeaponSynergyHint, choice, collectXp, _compactionTimer (+23 more)

### Community 20 - "enemy_component.dart"
Cohesion: 0.02
Nodes (74): _aiTime, _animationCache, applyBurn, applyKnockback, applyVenom, archetype, _bindAnimationsFor, _bossChargeCooldown (+66 more)

### Community 21 - "player_component.dart"
Cohesion: 0.02
Nodes (85): baseHpRegenPerSecond, _bindCharacterAnimations, _blinkPaint, _character, characterAreaBonus, clearInputState, contactInvulnerabilityDuration, _currentHp (+77 more)

### Community 22 - "projectile_component.dart"
Cohesion: 0.03
Nodes (52): _arcPeakHeight, _areaRadius, _beginBoomerangReturn, _burnDps, configureBallistic, configureBoomerang, configureExplosiveRocket, configureParabolicAoE (+44 more)

### Community 23 - "juice_manager.dart"
Cohesion: 0.05
Nodes (41): active, applyCameraShake, _CartoonParticle, currentShakeOffset, _cursor, drag, drawOutline, elapsed (+33 more)

### Community 24 - "infinite_desert_map.dart"
Cohesion: 0.06
Nodes (30): cellHash, _fallbackSandPaintA, _fallbackSandPaintB, _floorFallbackPaint, _horizonPaint, _mesaPaint, _mesaSprite, onLoad (+22 more)

### Community 25 - "weapon_manager.dart"
Cohesion: 0.05
Nodes (34): _activeHellfireChains, _activeLassos, _activeTurrets, _aimScratch, applyUpgradeChoice, autoAimMaxRange, clearAllActiveConstructs, _collectNearbyEnemies (+26 more)

### Community 26 - "floating_text_component.dart"
Cohesion: 0.06
Nodes (22): _baseScale, configure, _currentScale, _currentText, _defaultLifetime, _elapsed, _fillColorFor, _fillPainter (+14 more)

### Community 27 - "HasGameReference"
Cohesion: 0.18
Nodes (11): ChameleonTongueWhipComponent, FiestaShockwaveComponent, VenomSnakeComponent, PlayerComponent, JuiceManager, ProgressionManager, WaveDirector, WeaponManager (+3 more)

### Community 28 - "wave_director.dart"
Cohesion: 0.07
Nodes (20): _bossesSpawned, bossIntervalSeconds, _computeOffscreenPerimeterPoint, currentSpawnRatePerSecond, _effectiveViewportWorldRect, _lastWholeMinute, maxActiveRegularEnemies, _nextBossMilestoneSeconds (+12 more)

### Community 29 - "phase3_gameplay_loop_test.dart"
Cohesion: 0.09
Nodes (17): addGold, charCatalog, charRaw, game, load, main, meta, _mountTestGame (+9 more)

### Community 30 - "phase4_progression_and_evolutions_test.dart"
Cohesion: 0.09
Nodes (17): addGold, charCatalog, charRaw, game, load, main, meta, _mountPhase4Game (+9 more)

### Community 32 - "../../assets/asset_paths.dart"
Cohesion: 0.12
Nodes (12): build, _buildBonusesSummaryStrip, _buildSaloonHeader, _buildSingleColumnShelf, _buildTwoColumnShelf, _buildUpgradeCard, CantinaOverlay, _formattedBonus (+4 more)

### Community 33 - "widget_test.dart"
Cohesion: 0.13
Nodes (5): acquireCalls, main, onAcquire, onRelease, releaseCalls

### Community 35 - "main_menu_overlay.dart"
Cohesion: 0.07
Nodes (26): _ambientController, baseX, baseY, build, _buildLandscapeBody, _buildMenuButtonsColumn, _buildPortraitBody, _buildQuickCowboyCard (+18 more)

### Community 36 - "hud_overlay.dart"
Cohesion: 0.07
Nodes (31): HighNoonChaosApp, GameRunPhase, _BonusPillText, _CarouselNavArrow, _HeroStatChip, _FinalArsenalIcon, _BossAlertBanner, bossName (+23 more)

### Community 37 - "pause_overlay.dart"
Cohesion: 0.07
Nodes (26): assetPath, baseIcon, baseId, baseName, build, _buildActionButtons, _buildDetailedSlotWrap, _buildEquippedSection (+18 more)

### Community 38 - "character_select_overlay.dart"
Cohesion: 0.08
Nodes (21): build, _buildBottomBar, _buildQuickRosterStrip, _buildTopHeader, _buildWantedPosterCard, _carouselController, compact, createState (+13 more)

### Community 39 - "phase5_ui_overlays_test.dart"
Cohesion: 0.10
Nodes (18): CharacterCatalog, WeaponCatalog, charCatalog, game, initialGold, load, main, meta (+10 more)

### Community 40 - "level_up_overlay.dart"
Cohesion: 0.10
Nodes (18): UpgradeChoice, build, cardIndex, _categoryTag, choice, compact, createState, dispose (+10 more)

### Community 41 - "settings_overlay.dart"
Cohesion: 0.11
Nodes (15): action, build, compact, _confirmingReset, _ControlKeyBadge, createState, game, icon (+7 more)

### Community 42 - "game_over_overlay.dart"
Cohesion: 0.12
Nodes (13): EquippedSlotInfo, assetIcon, build, compact, game, GameOverOverlay, highlightGold, icon (+5 more)

### Community 43 - "PositionComponent"
Cohesion: 0.19
Nodes (12): EnemyComponent, FloatingTextComponent, CactusTurretComponent, ExplosionEffectComponent, FirePuddleComponent, SpinningLassoComponent, PickupComponent, _WesternJoystickBase (+4 more)

### Community 44 - "vercel.json"
Cohesion: 0.20
Nodes (9): buildCommand, cleanUrls, framework, headers, installCommand, outputDirectory, rewrites, $schema (+1 more)

### Community 46 - "intro_splash_overlay.dart"
Cohesion: 0.09
Nodes (16): _advanceToMainMenu, autoAdvanceDuration, build, _buildCreatorAvatarBadge, _buildFuseProgressBar, _buildHorizontalCreatorCard, _buildRolePill, _buildVerticalCreatorCard (+8 more)

### Community 47 - "install_character_portraits.py"
Cohesion: 0.36
Nodes (3): main(), _point_in_poly(), render_comisario_leno_organic()

### Community 48 - "weapons_evolutions.json"
Cohesion: 0.09
Nodes (30): Hero:Arturo Morgán, Hero:El Comisario Leño, Hero:Gringo el Camaleón, Hero:El Jinete Calavera, Hero:El Mariachi Solitario, Hero:El Tipo Sin Apodo, Hero:Yango el Desencadenado, Passive:Bolsa de Pepitas (+22 more)

### Community 49 - "State"
Cohesion: 0.19
Nodes (12): CharacterSelectOverlay, _CharacterSelectOverlayState, IntroSplashOverlay, _IntroSplashOverlayState, LevelUpOverlay, _LevelUpOverlayState, MainMenuOverlay, _MainMenuOverlayState (+4 more)

## Knowledge Gaps
- **1331 isolated node(s):** `areaRadius`, `baseWeaponId`, `bonusPerLevel`, `bounceCount`, `canEvolve` (+1326 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1584 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **4 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AssetPaths` connect `AssetPaths` to `weapons_evolutions.json`, `asset_paths.dart`?**
  _High betweenness centrality (0.074) - this node is a cross-community bridge._
- **Are the 13 inferred relationships involving `CartoonCanvas` (e.g. with `_draw_cowboy_boots_and_legs()` and `_draw_mini_revolver()`) actually correct?**
  _`CartoonCanvas` has 13 INFERRED edges - model-reasoned connections that need verification._
- **What connects `areaRadius`, `baseWeaponId`, `bonusPerLevel` to the rest of the system?**
  _1331 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `weapon_model.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.019230769230769232 - nodes in this community are weakly interconnected._
- **Why does `HighNoonGame` connect `HighNoonGame` to `../../assets/asset_paths.dart`, `main_menu_overlay.dart`, `hud_overlay.dart`, `pause_overlay.dart`, `high_noon_game.dart`, `character_select_overlay.dart`, `level_up_overlay.dart`, `main.dart`, `game_over_overlay.dart`, `PositionComponent`, `settings_overlay.dart`, `intro_splash_overlay.dart`, `player_component.dart`, `HasGameReference`?**
  _High betweenness centrality (0.036) - this node is a cross-community bridge._
- **Are the 45 inferred relationships involving `P` (e.g. with `_draw_cowboy_boots_and_legs()` and `_draw_mini_revolver()`) actually correct?**
  _`P` has 45 INFERRED edges - model-reasoned connections that need verification._
- **Should `asset_paths.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.018518518518518517 - nodes in this community are weakly interconnected._