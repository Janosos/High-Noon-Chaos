# Graph Report - High-Noon-Chaos  (2026-11-25)

## Corpus Check
- cluster-only mode — file stats not available

## Summary
- 1426 nodes · 2119 edges · 31 communities (28 shown, 3 thin omitted)
- Extraction: 93% EXTRACTED · 7% INFERRED · 0% AMBIGUOUS · INFERRED: 140 edges (avg confidence: 0.88)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `e9f1c9b1`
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
- weapons_evolutions.json
- pubspec.yaml
- analysis_options.yaml
- HighNoonGame
- High Noon Chaos
- AssetPaths
- sync_graphify.py
- CartoonCanvas
- hazard_component.dart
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
- GameSessionState
- WesternVirtualJoystick

## God Nodes (most connected - your core abstractions)
1. `AssetPaths` - 72 edges
2. `CartoonCanvas` - 52 edges
3. `P` - 36 edges
4. `save_png()` - 33 edges
5. `generate_all()` - 30 edges
6. `with_alpha()` - 22 edges
7. `generate_arturo_morgan_sheet()` - 16 edges
8. `generate_boss_sheriff_skull_sheet()` - 16 edges
9. `generate_logo_high_noon_chaos()` - 16 edges
10. `generate_all_projectiles_and_pickups()` - 16 edges

## Surprising Connections (you probably didn't know these)
- `_TestHarnessGame` --inherits--> `HighNoonGame`  [EXTRACTED]
  test/phase3_gameplay_loop_test.dart → lib/game/high_noon_game.dart
- `_DummyPooledEntity` --mixes_in--> `Poolable`  [EXTRACTED]
  test/widget_test.dart → lib/game/pools/object_pool.dart
- `_draw_cowboy_boots_and_legs()` --uses--> `CartoonCanvas`  [INFERRED]
  tools/_art_actors_and_portraits.py → tools/_art_core.py
- `_draw_mini_revolver()` --uses--> `CartoonCanvas`  [INFERRED]
  tools/_art_actors_and_portraits.py → tools/_art_core.py
- `_portrait_backdrop()` --uses--> `CartoonCanvas`  [INFERRED]
  tools/_art_actors_and_portraits.py → tools/_art_core.py

## Import Cycles
- None detected.

## Communities (31 total, 3 thin omitted)

### Community 0 - "weapon_model.dart"
Cohesion: 0.02
Nodes (93): areaRadius, baseWeaponId, bonusPerLevel, bounceCount, canEvolve, category, combinableBaseWeapons, cooldown (+85 more)

### Community 1 - "asset_paths.dart"
Cohesion: 0.02
Nodes (94): allImages, arturoMorganSheet, banditSheet, bossChest, bossFrameSize, bossScorpionKingSheet, bossSheriffSkullSheet, btnWoodPlank (+86 more)

### Community 2 - "meta_progression.dart"
Cohesion: 0.03
Nodes (64): addGold, baseCost, _bestSurvivalSeconds, bonusPerLevel, canAffordCantinaUpgrade, cantinaLevel, _cantinaLevels, CantinaStatBonuses (+56 more)

### Community 3 - "character_model.dart"
Cohesion: 0.04
Nodes (50): all, armor, attackSpeedMultiplier, _byId, CharacterCatalog, CharacterModel, CharacterPassive, CharacterStats (+42 more)

### Community 4 - "enemy_model.dart"
Cohesion: 0.04
Nodes (47): all, bandit, baseContactDamage, baseGoldAmount, baseHp, baseMoveSpeed, baseXpReward, behavior (+39 more)

### Community 5 - "game_session_state.dart"
Cohesion: 0.04
Nodes (47): activeBossHpRatio, activeBossName, _activeCharacterId, _activeCharacterName, activePooledEntities, addRunGold, advanceClock, clearUpgradeChoicesAndResume (+39 more)

### Community 6 - "high_noon_game.dart"
Cohesion: 0.03
Nodes (69): all, awardRunGold, backgroundColor, cantina, characterCatalog, characterSelect, _cleanupTransientArenaEntities, closeSubMenuOverlay (+61 more)

### Community 7 - "object_pool.dart"
Cohesion: 0.05
Nodes (32): acquire, acquireCount, _active, activeCount, activeEntities, _available, availableCount, clear (+24 more)

### Community 8 - "western_cartoon_theme.dart"
Cohesion: 0.06
Nodes (28): banditCrimson, build, cactusGreen, desertSandLight, desertSandMid, evolvedViolet, fillColor, hardCartoonShadow (+20 more)

### Community 9 - "main.dart"
Cohesion: 0.11
Nodes (16): _BootstrapCantinaOverlay, _BootstrapCharacterSelectOverlay, _BootstrapGameOverOverlay, _BootstrapHudOverlay, _BootstrapLevelUpOverlay, _BootstrapMainMenuOverlay, _BootstrapPauseOverlay, _BootstrapSettingsOverlay (+8 more)

### Community 10 - "weapons_evolutions.json"
Cohesion: 0.10
Nodes (26): Hero:Arturo Morgán, Hero:El Comisario Leño, Hero:Gringo el Camaleón, Hero:El Jinete Calavera, Hero:El Mariachi Solitario, Hero:El Tipo Sin Apodo, Hero:Yango el Desencadenado, Passive:Bolsa de Pepitas (+18 more)

### Community 11 - "pubspec.yaml"
Cohesion: 0.10
Nodes (20): dependencies, cupertino_icons, flame, flutter, material_ui, shared_preferences, description, dev_dependencies (+12 more)

### Community 12 - "analysis_options.yaml"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 13 - "HighNoonGame"
Cohesion: 0.33
Nodes (3): FlameGame, HighNoonGame, _TestHarnessGame

### Community 14 - "High Noon Chaos"
Cohesion: 0.50
Nodes (3): Arquitectura Principal, Comandos Útiles, High Noon Chaos

### Community 16 - "sync_graphify.py"
Cohesion: 0.12
Nodes (8): _mean_border_diff_x(), _mean_border_diff_y(), parse_dart_asset_paths(), verify_all(), _enrich_assets_and_catalogs(), main(), _run_graphify(), _slug()

### Community 17 - "CartoonCanvas"
Cohesion: 0.07
Nodes (48): _actor_pose(), _draw_cowboy_boots_and_legs(), _draw_mini_revolver(), generate_all_portraits(), generate_arturo_morgan_sheet(), generate_bandit_sheet(), generate_boss_scorpion_king_sheet(), generate_boss_sheriff_skull_sheet() (+40 more)

### Community 18 - "hazard_component.dart"
Cohesion: 0.02
Nodes (72): angularSpeed, _applyFlamePulse, biteDamage, _biteTimer, _blastRadius, _burnDps, _cachedExplosionAnim, _cachedPuddleAnimation (+64 more)

### Community 20 - "enemy_component.dart"
Cohesion: 0.03
Nodes (74): _aiTime, _animationCache, applyBurn, applyKnockback, applyVenom, archetype, _bindAnimationsFor, _bossChargeCooldown (+66 more)

### Community 21 - "player_component.dart"
Cohesion: 0.03
Nodes (73): baseHpRegenPerSecond, _bindCharacterAnimations, _blinkPaint, _character, clearInputState, contactInvulnerabilityDuration, _currentHp, _downPressed (+65 more)

### Community 22 - "projectile_component.dart"
Cohesion: 0.03
Nodes (51): _arcPeakHeight, _areaRadius, _beginBoomerangReturn, _burnDps, configureBallistic, configureBoomerang, configureParabolicAoE, _damage (+43 more)

### Community 23 - "juice_manager.dart"
Cohesion: 0.05
Nodes (40): active, applyCameraShake, _CartoonParticle, currentShakeOffset, _cursor, drag, drawOutline, elapsed (+32 more)

### Community 24 - "infinite_desert_map.dart"
Cohesion: 0.06
Nodes (30): cellHash, _fallbackSandPaintA, _fallbackSandPaintB, _floorFallbackPaint, _horizonPaint, _mesaPaint, _mesaSprite, onLoad (+22 more)

### Community 25 - "weapon_manager.dart"
Cohesion: 0.06
Nodes (26): _activeLassos, _activeTurrets, _aimScratch, applyUpgradeChoice, autoAimMaxRange, clearAllActiveConstructs, _collectNearbyEnemies, _cooldownTimers (+18 more)

### Community 26 - "floating_text_component.dart"
Cohesion: 0.06
Nodes (22): _baseScale, configure, _currentScale, _currentText, _defaultLifetime, _elapsed, _fillColorFor, _fillPainter (+14 more)

### Community 27 - "HasGameReference"
Cohesion: 0.13
Nodes (19): EnemyComponent, FloatingTextComponent, CactusTurretComponent, ExplosionEffectComponent, FirePuddleComponent, SpinningLassoComponent, VenomSnakeComponent, PlayerComponent (+11 more)

### Community 28 - "wave_director.dart"
Cohesion: 0.07
Nodes (20): _bossesSpawned, bossIntervalSeconds, _computeOffscreenPerimeterPoint, currentSpawnRatePerSecond, _effectiveViewportWorldRect, _lastWholeMinute, maxActiveRegularEnemies, _nextBossMilestoneSeconds (+12 more)

### Community 29 - "phase3_gameplay_loop_test.dart"
Cohesion: 0.05
Nodes (24): main, _pngSignature, addGold, charCatalog, charRaw, game, load, main (+16 more)

## Knowledge Gaps
- **963 isolated node(s):** `areaRadius`, `baseWeaponId`, `bonusPerLevel`, `bounceCount`, `canEvolve` (+958 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1159 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **3 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AssetPaths` connect `AssetPaths` to `asset_paths.dart`, `weapons_evolutions.json`?**
  _High betweenness centrality (0.140) - this node is a cross-community bridge._
- **Are the 6 inferred relationships involving `CartoonCanvas` (e.g. with `_draw_cowboy_boots_and_legs()` and `_draw_mini_revolver()`) actually correct?**
  _`CartoonCanvas` has 6 INFERRED edges - model-reasoned connections that need verification._
- **What connects `areaRadius`, `baseWeaponId`, `bonusPerLevel` to the rest of the system?**
  _963 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `weapon_model.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.021052631578947368 - nodes in this community are weakly interconnected._
- **Are the 31 inferred relationships involving `P` (e.g. with `_draw_cowboy_boots_and_legs()` and `_draw_mini_revolver()`) actually correct?**
  _`P` has 31 INFERRED edges - model-reasoned connections that need verification._
- **Should `asset_paths.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.020618556701030927 - nodes in this community are weakly interconnected._
- **Should `meta_progression.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.029411764705882353 - nodes in this community are weakly interconnected._