# Graph Report - High-Noon-Chaos  (2026-11-30)

## Corpus Check
- cluster-only mode — file stats not available

## Summary
- 3157 nodes · 4563 edges · 96 communities (70 shown, 26 thin omitted)
- Extraction: 95% EXTRACTED · 5% INFERRED · 0% AMBIGUOUS · INFERRED: 242 edges (avg confidence: 0.88)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `1c194fad`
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
- expansion_constructs.dart
- High Noon Chaos
- AssetPaths
- sync_graphify.py
- math
- hazard_component.dart
- progression_manager.dart
- enemy_component.dart
- player_component.dart
- projectile_component.dart
- juice_manager.dart
- infinite_desert_map.dart
- weapon_manager.dart
- floating_text_component.dart
- slot_machine_overlay.dart
- wave_director.dart
- phase3_gameplay_loop_test.dart
- phase4_progression_and_evolutions_test.dart
- _
- cantina_overlay.dart
- widget_test.dart
- achievement_service.dart
- main_menu_overlay.dart
- hud_overlay.dart
- pause_overlay.dart
- character_select_overlay.dart
- phase5_ui_overlays_test.dart
- level_up_overlay.dart
- settings_overlay.dart
- game_over_overlay.dart
- HasGameReference
- vercel.json
- vercel_build.sh
- intro_splash_overlay.dart
- install_character_portraits.py
- CustomPainter
- hero_passive_behaviors.dart
- generate_cartoon_assets.py
- saloon_slot_machine_service.dart
- CartoonCanvas
- P
- .ground_shadow
- HeroPassiveBehavior
- phase6_expansion_and_slot_machine_test.dart
- PooledConstructComponent
- GameSessionState
- Explosion
- generate_8dir_character_sheets.py
- _SlotMachineOverlayState
- western_audio_service.dart
- audio_backend_io.dart
- audio_synthesizer.dart
- ../../assets/asset_paths.dart
- audio_backend_stub.dart
- List
- State
- generate_cartoon_assets.py
- weapons_evolutions.json
- _reflectConstruct
- characters.json
- Hero:Boothill
- Hero:Buster Scruggs
- Hero:Hol Horse
- Hero:Cormano
- Hero:Doc Holliday
- Hero:Pancho Villa
- Hero:El Zorro
- Hero:Spike Spiegel
- Hero:Erron Black
- Hero:Rooster Cogburn
- Hero:Rango
- Hero:Cole Cassidy
- Hero:John Marston
- Hero:El Mariachi
- Hero:Marty McFly
- Hero:Colt
- Hero:Yosemite Sam
- Hero:Sadie Adler
- Hero:Vash the Stampede
- Hero:Jessie
- Hero:El Llanero Solitario
- Hero:Django
- HighNoonGame

## God Nodes (most connected - your core abstractions)
1. `AssetPaths` - 165 edges
2. `CartoonCanvas` - 75 edges
3. `P` - 61 edges
4. `_` - 60 edges
5. `save_png()` - 36 edges
6. `with_alpha()` - 32 edges
7. `HeroPassiveBehavior` - 31 edges
8. `generate_all()` - 27 edges
9. `star_polygon()` - 22 edges
10. `HighNoonGame` - 22 edges

## Surprising Connections (you probably didn't know these)
- `_TestHarnessGame` --inherits--> `HighNoonGame`  [EXTRACTED]
  test/phase3_gameplay_loop_test.dart → lib/game/high_noon_game.dart
- `_Phase4HarnessGame` --inherits--> `HighNoonGame`  [EXTRACTED]
  test/phase4_progression_and_evolutions_test.dart → lib/game/high_noon_game.dart
- `_Phase5UiHarnessGame` --inherits--> `HighNoonGame`  [EXTRACTED]
  test/phase5_ui_overlays_test.dart → lib/game/high_noon_game.dart
- `_Phase6HarnessGame` --inherits--> `HighNoonGame`  [EXTRACTED]
  test/phase6_expansion_and_slot_machine_test.dart → lib/game/high_noon_game.dart
- `_draw_cowboy_boots_and_legs()` --uses--> `CartoonCanvas`  [INFERRED]
  tools/_art_actors_and_portraits.py → tools/_art_core.py

## Import Cycles
- None detected.

## Communities (96 total, 26 thin omitted)

### Community 0 - "weapon_model.dart"
Cohesion: 0.02
Nodes (132): areaRadius, baseWeaponId, bonusPerLevel, bounceCount, canEvolve, category, combinableBaseWeapons, cooldown (+124 more)

### Community 1 - "asset_paths.dart"
Cohesion: 0.01
Nodes (191): allImages, arturoMorganSheet, banditSheet, bossChest, bossFrameSize, bossScorpionKingSheet, bossSheriffSkullSheet, botasAceroSheet (+183 more)

### Community 2 - "meta_progression.dart"
Cohesion: 0.02
Nodes (100): addCasinoTokens, addGold, all, _allKnownCharacterIds, baseCost, _bestSurvivalSeconds, bonusPerLevel, byWeaponId (+92 more)

### Community 3 - "character_model.dart"
Cohesion: 0.02
Nodes (97): all, areaRadiusBonus, armor, attackSpeedMultiplier, baseStats, _byId, byRarity, CharacterPassive (+89 more)

### Community 4 - "enemy_model.dart"
Cohesion: 0.04
Nodes (48): all, bandit, baseContactDamage, baseGoldAmount, baseHp, baseMoveSpeed, baseXpReward, behavior (+40 more)

### Community 5 - "game_session_state.dart"
Cohesion: 0.04
Nodes (51): activeBossHpRatio, activeBossName, _activeCharacterId, _activeCharacterName, activePooledEntities, addRunGold, addRunTokens, advanceClock (+43 more)

### Community 6 - "high_noon_game.dart"
Cohesion: 0.02
Nodes (91): achievements, achievementService, all, awardRunGold, awardRunTokens, backgroundColor, bootLoadingMessage, bootLoadingProgress (+83 more)

### Community 7 - "object_pool.dart"
Cohesion: 0.05
Nodes (33): acquire, acquireCount, _active, activeCount, activeEntities, _available, availableCount, clear (+25 more)

### Community 8 - "western_cartoon_theme.dart"
Cohesion: 0.03
Nodes (58): accentColor, assetIcon, assetPath, banditCrimson, build, cactusGreen, color, colorBlendMode (+50 more)

### Community 9 - "main.dart"
Cohesion: 0.07
Nodes (12): _bootDarkColor, build, createState, didUpdateWidget, dragDevices, game, initState, main (+4 more)

### Community 10 - "pickup_component.dart"
Cohesion: 0.04
Nodes (44): absorbMergedXp, _age, _amount, _applyStarVisuals, _bobPhase, bossChestCollectionRadius, _chestBeaconFillPaint, _chestBeaconStrokePaint (+36 more)

### Community 11 - "pubspec.yaml"
Cohesion: 0.10
Nodes (20): dependencies, cupertino_icons, flame, flutter, material_ui, shared_preferences, description, dev_dependencies (+12 more)

### Community 12 - "analysis_options.yaml"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 13 - "expansion_constructs.dart"
Cohesion: 0.02
Nodes (118): acquire, activeCoins, _aimScratch, angularSpeed, _appliedDamage, _appliedHits, _appliedImpact, _applyCorridorHits (+110 more)

### Community 14 - "High Noon Chaos"
Cohesion: 0.22
Nodes (8): Características del MVP Jugable, Despliegue Web Jugable en Vercel, Ejecución Local, Pruebas y Graphify, Estructura del Proyecto, High Noon Chaos, Personajes y Evoluciones de Armas, Recetas de Evolución (Arma Nvl 5 + Pasiva), Vaqueros Jugables (MVP) + Expansión en JSON

### Community 16 - "sync_graphify.py"
Cohesion: 0.14
Nodes (10): build_characters(), build_weapons(), _char(), _levels_5(), main(), _starter_weapon(), _enrich_assets_and_catalogs(), main() (+2 more)

### Community 17 - "math"
Cohesion: 0.13
Nodes (10): apply_silhouette_ink(), downscale_supersampled(), normalize_transparent_zero(), regular_polygon(), star_polygon(), generate_desert_mesa_parallax(), generate_all_projectiles_and_pickups(), generate_all_weapon_icons() (+2 more)

### Community 18 - "hazard_component.dart"
Cohesion: 0.02
Nodes (97): angularSpeed, _appliedImpact, _applyFlamePulse, _applyImmediateWaveDamage, _applySegmentHitsAndLootPull, biteDamage, _biteTimer, _blastRadius (+89 more)

### Community 19 - "progression_manager.dart"
Cohesion: 0.05
Nodes (35): advanceQueuedLevelUpIfAny, applySelectedChoice, basicImmunityDuration, basicLootPulseRadius, bossChestTokenReward, _buildFallbackChoices, _buildPassiveSynergyHint, _buildWeaponSynergyHint (+27 more)

### Community 20 - "enemy_component.dart"
Cohesion: 0.02
Nodes (81): _aiTime, _animationCache, applyBurn, applyKnockback, applyStun, applyVenom, archetype, _bindAnimationsFor (+73 more)

### Community 21 - "player_component.dart"
Cohesion: 0.01
Nodes (137): _activePointerId, _baseFillPaint, baseHpRegenPerSecond, _baseInnerRingPaint, _baseOutlinePaint, _baseVisualRadius, _beginDeathSequence, _bindCharacterAnimations (+129 more)

### Community 22 - "projectile_component.dart"
Cohesion: 0.03
Nodes (61): _arcPeakHeight, _areaRadius, _beginBoomerangReturn, _burnDps, _checkTrickCoinRicochet, _coinRicochetTarget, configureBallistic, configureBoomerang (+53 more)

### Community 23 - "juice_manager.dart"
Cohesion: 0.05
Nodes (41): active, applyCameraShake, _CartoonParticle, currentShakeOffset, _cursor, drag, drawOutline, elapsed (+33 more)

### Community 24 - "infinite_desert_map.dart"
Cohesion: 0.05
Nodes (40): cactusBaseHitRadius, _cactusCollisionPos, cactusDamageAmount, _cactusHazardRingPaint, cactusPropIndex, cellHash, _fallbackCactusOutline, _fallbackCactusPaint (+32 more)

### Community 25 - "weapon_manager.dart"
Cohesion: 0.05
Nodes (38): _activeHellfireChains, _activeHoverboards, _activeLassos, _activeTurrets, _aimScratch, applyUpgradeChoice, autoAimMaxRange, clearAllActiveConstructs (+30 more)

### Community 26 - "floating_text_component.dart"
Cohesion: 0.07
Nodes (22): _baseScale, configure, _currentScale, _currentText, _defaultLifetime, _elapsed, _fillColorFor, _fillPainter (+14 more)

### Community 27 - "slot_machine_overlay.dart"
Cohesion: 0.02
Nodes (88): _activeSpinTotalMs, allReelsLocked, ambientPhase, angle, _animateLeverSpringBack, _beginSpinAnimationForOutcome, build, _buildBatchSpinSelector (+80 more)

### Community 28 - "wave_director.dart"
Cohesion: 0.05
Nodes (31): _bossesSpawned, bossIntervalSeconds, _computeOffscreenPerimeterPoint, currentSpawnRatePerSecond, _effectiveViewportWorldRect, hordeAppearanceChance, hordeCheckIntervalSeconds, hordeDurationSeconds (+23 more)

### Community 29 - "phase3_gameplay_loop_test.dart"
Cohesion: 0.09
Nodes (17): addGold, charCatalog, charRaw, game, load, main, meta, _mountTestGame (+9 more)

### Community 30 - "phase4_progression_and_evolutions_test.dart"
Cohesion: 0.09
Nodes (17): addGold, charCatalog, charRaw, game, load, main, meta, _mountPhase4Game (+9 more)

### Community 31 - "_"
Cohesion: 0.04
Nodes (45): _, _audioContextCtor, buffer, connect, createAudioPlatformBackend, createBufferSource, createGain, _ctx (+37 more)

### Community 32 - "cantina_overlay.dart"
Cohesion: 0.06
Nodes (28): _activeCharId, build, _buildBonusesSummaryStrip, _buildBottomFooter, _buildCowboySelectorStrip, _buildCowboyTabChip, _buildCrossWeaponCard, _buildMultiColumnCrossWeaponsShelf (+20 more)

### Community 33 - "widget_test.dart"
Cohesion: 0.14
Nodes (5): acquireCalls, main, onAcquire, onRelease, releaseCalls

### Community 34 - "achievement_service.dart"
Cohesion: 0.05
Nodes (36): AchievementCategory, activeToast, _attachListeners, catalog, category, currentProgressFor, description, dismissCurrentToast (+28 more)

### Community 35 - "main_menu_overlay.dart"
Cohesion: 0.07
Nodes (25): _ambientController, baseX, baseY, build, _buildLandscapeBody, _buildMenuButtonsColumn, _buildPortraitBody, _buildQuickCowboyCard (+17 more)

### Community 36 - "hud_overlay.dart"
Cohesion: 0.07
Nodes (29): _BonusPillText, _CantinaStripArrow, _CarouselNavArrow, _HeroStatChip, _BossAlertBanner, bossName, build, _buildLandscapeHudHeader (+21 more)

### Community 37 - "pause_overlay.dart"
Cohesion: 0.07
Nodes (26): assetPath, baseIcon, baseId, baseName, build, _buildActionButtons, _buildDetailedSlotWrap, _buildEquippedSection (+18 more)

### Community 38 - "character_select_overlay.dart"
Cohesion: 0.06
Nodes (33): CharacterRarity, _applyRarityFilter, build, _buildBottomBar, _buildHeroPortraitSquare, _buildLandscapePosterContent, _buildPassiveBox, _buildPortraitPosterContent (+25 more)

### Community 39 - "phase5_ui_overlays_test.dart"
Cohesion: 0.09
Nodes (18): CharacterCatalog, WeaponCatalog, charCatalog, game, initialGold, load, main, meta (+10 more)

### Community 40 - "level_up_overlay.dart"
Cohesion: 0.09
Nodes (20): UpgradeChoice, build, cardIndex, _categoryTag, choice, compact, createState, dispose (+12 more)

### Community 41 - "settings_overlay.dart"
Cohesion: 0.10
Nodes (18): action, build, compact, _confirmingReset, _ControlKeyBadge, createState, game, icon (+10 more)

### Community 42 - "game_over_overlay.dart"
Cohesion: 0.11
Nodes (15): EquippedSlotInfo, assetIcon, build, compact, _FinalArsenalIcon, game, GameOverOverlay, highlightGold (+7 more)

### Community 43 - "HasGameReference"
Cohesion: 0.11
Nodes (26): RapierWhipStrikeComponent, TrickCoinTargetComponent, CormanoRosaPassiveBehavior, JineteCalaveraPassiveBehavior, EnemyComponent, FloatingTextComponent, CactusTurretComponent, ChameleonTongueWhipComponent (+18 more)

### Community 44 - "vercel.json"
Cohesion: 0.20
Nodes (9): buildCommand, cleanUrls, framework, headers, installCommand, outputDirectory, rewrites, $schema (+1 more)

### Community 46 - "intro_splash_overlay.dart"
Cohesion: 0.07
Nodes (23): _advanceToMainMenu, build, _buildLoadingBar, _buildSubtleCreatorCard, _checkReadyToAdvance, _completed, createState, dispose (+15 more)

### Community 47 - "install_character_portraits.py"
Cohesion: 0.36
Nodes (3): main(), _point_in_poly(), render_comisario_leno_organic()

### Community 48 - "CustomPainter"
Cohesion: 0.33
Nodes (5): _DesertAtmospherePainter, _MarqueeBulbsPainter, _MechanicalLeverShaftPainter, _ReelMotionBlurPainter, _RevealBurstAndAuraPainter

### Community 49 - "hero_passive_behaviors.dart"
Cohesion: 0.02
Nodes (109): _acquireHighestHpTarget, _aimScratch, _attackCount, _auraAngle, _auraPhase, _backDirScratch, _bossScratch, _breezeRingPaint (+101 more)

### Community 50 - "generate_cartoon_assets.py"
Cohesion: 0.11
Nodes (28): _actor_pose(), _draw_cowboy_boots_and_legs(), generate_all_portraits(), generate_arturo_morgan_sheet(), generate_bandit_sheet(), generate_boss_scorpion_king_sheet(), generate_boss_sheriff_skull_sheet(), generate_comisario_leno_sheet() (+20 more)

### Community 51 - "saloon_slot_machine_service.dart"
Cohesion: 0.05
Nodes (40): CharacterModel, DuplicateSlotReward, batchSummary, beginLeverPull, beginStoppingReels, cancelLeverPull, cellIndex, character (+32 more)

### Community 52 - "CartoonCanvas"
Cohesion: 0.14
Nodes (13): _draw_mini_revolver(), CartoonCanvas, lerp_color(), _draw_bullet_hole(), _draw_crossed_revolver(), generate_menu_desert_bg_if_needed(), _draw_weapon_prop(), _create_western_portrait_base() (+5 more)

### Community 53 - "P"
Cohesion: 0.20
Nodes (15): load_western_font(), with_alpha(), _draw_reel_symbol(), EP, _finalize_portrait(), generate_expansion_22_portraits(), generate_expansion_22_sheets(), generate_expansion_22_weapons_and_projectiles() (+7 more)

### Community 54 - ".ground_shadow"
Cohesion: 0.29
Nodes (6): ExpansionHeroSpec, _render_chupacabras_beast_frame(), _render_colt_hero_frame(), _render_expansion_hero_frame(), _render_sadie_hero_frame(), _render_vash_hero_frame()

### Community 55 - "HeroPassiveBehavior"
Cohesion: 0.08
Nodes (25): BotasAceroPassiveBehavior, BusterCantantePassiveBehavior, CaballoEnteroPassiveBehavior, ChupacabrasPassiveBehavior, ComisarioLenoPassiveBehavior, DocFeriadoPassiveBehavior, DonCentauroPassiveBehavior, DonPlanesPassiveBehavior (+17 more)

### Community 56 - "phase6_expansion_and_slot_machine_test.dart"
Cohesion: 0.09
Nodes (14): addGold, charCatalog, game, load, main, meta, _mountExpansionGame, onLoad (+6 more)

### Community 57 - "PooledConstructComponent"
Cohesion: 0.18
Nodes (10): AngelArmLaserComponent, GalacticKickWaveComponent, HighNoonBullseyeComponent, HoverboardOrbitalComponent, MeleeClawSlashComponent, PooledConstructComponent, ShadowCloneComponent, SonicNovaWaveComponent (+2 more)

### Community 58 - "GameSessionState"
Cohesion: 0.40
Nodes (4): AchievementService, GameSessionState, MetaProgression, SaloonSlotMachineService

### Community 59 - "Explosion"
Cohesion: 0.50
Nodes (3): ZorroMarkComponent, GalloTuertoPassiveBehavior, SamBigotesPassiveBehavior

### Community 60 - "generate_8dir_character_sheets.py"
Cohesion: 0.19
Nodes (7): _portrait_backdrop(), P, generate_all_8dir_hero_sheets(), generate_new_character_weapon_assets(), HeroVisualSpec, main(), _render_hero_frame()

### Community 62 - "western_audio_service.dart"
Cohesion: 0.05
Nodes (37): activeMusicTrack, _activeTrack, _backend, bindMetaProgression, _boundMeta, _debugHapticCount, _debugPlayedCounts, _handleMetaChanged (+29 more)

### Community 63 - "audio_backend_io.dart"
Cohesion: 0.05
Nodes (34): _androidAudioChannel, createAudioPlatformBackend, _currentMusicTrack, _ensureMusicWavFile, _ensureSfxWavFile, _ensureTempAudioDir, _initWindowsIfNeeded, _lastMusicVolumeStep (+26 more)

### Community 64 - "audio_synthesizer.dart"
Cohesion: 0.08
Nodes (22): amp, _burstWithPitchDrop, durSec, _encodeWav, freqEnd, freqStart, _mixNotes, _musicWavCache (+14 more)

### Community 65 - "../../assets/asset_paths.dart"
Cohesion: 0.08
Nodes (18): AchievementDefinition, _AchievementFilter, build, _buildAchievementCard, _buildFilterRow, _buildHeader, createState, _filter (+10 more)

### Community 66 - "audio_backend_stub.dart"
Cohesion: 0.18
Nodes (10): _IoAudioBackend, AudioPlatformBackend, createAudioPlatformBackend, _NoopAudioBackend, playSfx, setMusic, stopMusic, updateMusicVolume (+2 more)

### Community 67 - "List"
Cohesion: 0.20
Nodes (3): _curatedClassicPortraits, main, _pngSignature

### Community 68 - "State"
Cohesion: 0.16
Nodes (16): HighNoonChaosApp, _HighNoonChaosAppState, AchievementsOverlay, _AchievementsOverlayState, CantinaOverlay, _CantinaOverlayState, CharacterSelectOverlay, _CharacterSelectOverlayState (+8 more)

### Community 69 - "generate_cartoon_assets.py"
Cohesion: 0.32
Nodes (4): _mean_border_diff_x(), _mean_border_diff_y(), parse_dart_asset_paths(), verify_all()

### Community 70 - "weapons_evolutions.json"
Cohesion: 0.18
Nodes (16): Passive:Bolsa de Pepitas, Passive:Botas con Espuelas, Passive:Cerillos, Passive:Fertilizante, Passive:Imán, Passive:Placa de Hierro, Passive:Reloj de Bolsillo, Passive:Whisky Añejo (+8 more)

### Community 72 - "characters.json"
Cohesion: 0.13
Nodes (14): Hero:Arthur Morgan, Hero:El Chupacabras, Hero:Woody, Hero:Dutch van der Linde, Hero:Ghost Rider, Hero:Lucky Luke, Hero:Clint Eastwood, Weapon:Bolsas de Dinero Explosivas (+6 more)

### Community 141 - "HighNoonGame"
Cohesion: 0.25
Nodes (6): FlameGame, HighNoonGame, _TestHarnessGame, _Phase4HarnessGame, _Phase5UiHarnessGame, _Phase6HarnessGame

## Knowledge Gaps
- **2242 isolated node(s):** `areaRadius`, `baseWeaponId`, `bonusPerLevel`, `bounceCount`, `canEvolve` (+2237 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 2614 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **26 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AssetPaths` connect `AssetPaths` to `characters.json`, `asset_paths.dart`, `weapons_evolutions.json`?**
  _High betweenness centrality (0.109) - this node is a cross-community bridge._
- **Are the 15 inferred relationships involving `CartoonCanvas` (e.g. with `_draw_cowboy_boots_and_legs()` and `_draw_mini_revolver()`) actually correct?**
  _`CartoonCanvas` has 15 INFERRED edges - model-reasoned connections that need verification._
- **What connects `areaRadius`, `baseWeaponId`, `bonusPerLevel` to the rest of the system?**
  _2242 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `weapon_model.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.015037593984962405 - nodes in this community are weakly interconnected._
- **Why does `_` connect `_` to `audio_synthesizer.dart`, `audio_backend_stub.dart`, `List`, `_reflectConstruct`, `audio_backend_io.dart`?**
  _High betweenness centrality (0.026) - this node is a cross-community bridge._
- **Are the 54 inferred relationships involving `P` (e.g. with `_draw_cowboy_boots_and_legs()` and `_draw_mini_revolver()`) actually correct?**
  _`P` has 54 INFERRED edges - model-reasoned connections that need verification._
- **Should `asset_paths.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.010309278350515464 - nodes in this community are weakly interconnected._