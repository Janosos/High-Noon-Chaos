# Graph Report - High-Noon-Chaos  (2026-11-25)

## Corpus Check
- cluster-only mode — file stats not available

## Summary
- 874 nodes · 1372 edges · 20 communities (17 shown, 3 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 140 edges (avg confidence: 0.88)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `a55d09fd`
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
- widget_test.dart
- pubspec.yaml
- analysis_options.yaml
- HighNoonGame
- High Noon Chaos
- AssetPaths
- sync_graphify.py
- CartoonCanvas
- weapons_evolutions.json
- assets_integrity_test.dart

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
- `_DummyPooledEntity` --mixes_in--> `Poolable`  [EXTRACTED]
  test/widget_test.dart → lib/game/pools/object_pool.dart
- `_draw_cowboy_boots_and_legs()` --uses--> `CartoonCanvas`  [INFERRED]
  tools/_art_actors_and_portraits.py → tools/_art_core.py
- `_draw_mini_revolver()` --uses--> `CartoonCanvas`  [INFERRED]
  tools/_art_actors_and_portraits.py → tools/_art_core.py
- `_portrait_backdrop()` --uses--> `CartoonCanvas`  [INFERRED]
  tools/_art_actors_and_portraits.py → tools/_art_core.py
- `_draw_bullet_hole()` --uses--> `CartoonCanvas`  [INFERRED]
  tools/_art_environment_and_ui.py → tools/_art_core.py

## Import Cycles
- None detected.

## Communities (20 total, 3 thin omitted)

### Community 0 - "weapon_model.dart"
Cohesion: 0.02
Nodes (92): areaRadius, baseWeaponId, bonusPerLevel, bounceCount, canEvolve, category, combinableBaseWeapons, cooldown (+84 more)

### Community 1 - "asset_paths.dart"
Cohesion: 0.02
Nodes (94): allImages, arturoMorganSheet, banditSheet, bossChest, bossFrameSize, bossScorpionKingSheet, bossSheriffSkullSheet, btnWoodPlank (+86 more)

### Community 2 - "meta_progression.dart"
Cohesion: 0.03
Nodes (61): addGold, baseCost, _bestSurvivalSeconds, bonusPerLevel, canAffordCantinaUpgrade, cantinaLevel, _cantinaLevels, CantinaStatBonuses (+53 more)

### Community 3 - "character_model.dart"
Cohesion: 0.04
Nodes (49): all, armor, attackSpeedMultiplier, _byId, CharacterModel, CharacterPassive, CharacterStats, critChance (+41 more)

### Community 4 - "enemy_model.dart"
Cohesion: 0.04
Nodes (47): all, bandit, baseContactDamage, baseGoldAmount, baseHp, baseMoveSpeed, baseXpReward, behavior (+39 more)

### Community 5 - "game_session_state.dart"
Cohesion: 0.04
Nodes (45): activeBossHpRatio, activeBossName, _activeCharacterId, _activeCharacterName, activePooledEntities, addRunGold, advanceClock, clearUpgradeChoicesAndResume (+37 more)

### Community 6 - "high_noon_game.dart"
Cohesion: 0.04
Nodes (37): all, backgroundColor, cantina, characterCatalog, characterSelect, closeSubMenuOverlay, _followedTarget, followPlayer (+29 more)

### Community 7 - "object_pool.dart"
Cohesion: 0.05
Nodes (32): acquire, acquireCount, _active, activeCount, activeEntities, _available, availableCount, clear (+24 more)

### Community 8 - "western_cartoon_theme.dart"
Cohesion: 0.06
Nodes (28): banditCrimson, build, cactusGreen, desertSandLight, desertSandMid, evolvedViolet, fillColor, hardCartoonShadow (+20 more)

### Community 9 - "main.dart"
Cohesion: 0.10
Nodes (18): _BootstrapCantinaOverlay, _BootstrapCharacterSelectOverlay, _BootstrapGameOverOverlay, _BootstrapHudOverlay, _BootstrapLevelUpOverlay, _BootstrapMainMenuOverlay, _BootstrapPauseOverlay, _BootstrapSettingsOverlay (+10 more)

### Community 10 - "widget_test.dart"
Cohesion: 0.10
Nodes (7): Poolable, acquireCalls, _DummyPooledEntity, main, onAcquire, onRelease, releaseCalls

### Community 11 - "pubspec.yaml"
Cohesion: 0.10
Nodes (20): dependencies, cupertino_icons, flame, flutter, material_ui, shared_preferences, description, dev_dependencies (+12 more)

### Community 12 - "analysis_options.yaml"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 14 - "High Noon Chaos"
Cohesion: 0.50
Nodes (3): Arquitectura Principal, Comandos Útiles, High Noon Chaos

### Community 16 - "sync_graphify.py"
Cohesion: 0.12
Nodes (8): _mean_border_diff_x(), _mean_border_diff_y(), parse_dart_asset_paths(), verify_all(), _enrich_assets_and_catalogs(), main(), _run_graphify(), _slug()

### Community 17 - "CartoonCanvas"
Cohesion: 0.07
Nodes (48): _actor_pose(), _draw_cowboy_boots_and_legs(), _draw_mini_revolver(), generate_all_portraits(), generate_arturo_morgan_sheet(), generate_bandit_sheet(), generate_boss_scorpion_king_sheet(), generate_boss_sheriff_skull_sheet() (+40 more)

### Community 18 - "weapons_evolutions.json"
Cohesion: 0.10
Nodes (26): Hero:Arturo Morgán, Hero:El Comisario Leño, Hero:Gringo el Camaleón, Hero:El Jinete Calavera, Hero:El Mariachi Solitario, Hero:El Tipo Sin Apodo, Hero:Yango el Desencadenado, Passive:Bolsa de Pepitas (+18 more)

## Knowledge Gaps
- **503 isolated node(s):** `areaRadius`, `baseWeaponId`, `bonusPerLevel`, `bounceCount`, `canEvolve` (+498 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 682 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **3 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AssetPaths` connect `AssetPaths` to `asset_paths.dart`, `weapons_evolutions.json`?**
  _High betweenness centrality (0.163) - this node is a cross-community bridge._
- **Are the 6 inferred relationships involving `CartoonCanvas` (e.g. with `_draw_cowboy_boots_and_legs()` and `_draw_mini_revolver()`) actually correct?**
  _`CartoonCanvas` has 6 INFERRED edges - model-reasoned connections that need verification._
- **What connects `areaRadius`, `baseWeaponId`, `bonusPerLevel` to the rest of the system?**
  _503 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `weapon_model.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.021052631578947368 - nodes in this community are weakly interconnected._
- **Why does `MetaProgression` connect `main.dart` to `meta_progression.dart`, `high_noon_game.dart`?**
  _High betweenness centrality (0.016) - this node is a cross-community bridge._
- **Are the 31 inferred relationships involving `P` (e.g. with `_draw_cowboy_boots_and_legs()` and `_draw_mini_revolver()`) actually correct?**
  _`P` has 31 INFERRED edges - model-reasoned connections that need verification._
- **Should `asset_paths.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.020618556701030927 - nodes in this community are weakly interconnected._