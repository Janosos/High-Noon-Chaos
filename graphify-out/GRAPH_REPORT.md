# Graph Report - High-Noon-Chaos  (2026-11-25)

## Corpus Check
- cluster-only mode — file stats not available

## Summary
- 661 nodes · 728 edges · 18 communities (16 shown, 2 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `eab637d0`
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
- GameSessionState
- sync_graphify.py
- weapons_evolutions.json

## God Nodes (most connected - your core abstractions)
1. `_enrich_assets_and_catalogs()` - 7 edges
2. `dependencies` - 6 edges
3. `HighNoonGame` - 5 edges
4. `GameSessionState` - 4 edges
5. `MetaProgression` - 4 edges
6. `main()` - 3 edges
7. `_run_graphify()` - 3 edges
8. `AssetPaths` - 3 edges
9. `Poolable` - 3 edges
10. `_DummyPooledEntity` - 3 edges

## Surprising Connections (you probably didn't know these)
- `_DummyPooledEntity` --mixes_in--> `Poolable`  [EXTRACTED]
  test/widget_test.dart → lib/game/pools/object_pool.dart
- `Hero:Arturo Morgán` --starts_with_weapon--> `Weapon:Revólver de Acción Simple`  [EXTRACTED]
  assets/data/characters.json → assets/data/weapons_evolutions.json
- `Hero:El Comisario Leño` --starts_with_weapon--> `Weapon:Lazo Giratorio`  [EXTRACTED]
  assets/data/characters.json → assets/data/weapons_evolutions.json
- `Hero:El Tipo Sin Apodo` --starts_with_weapon--> `Weapon:Rifle de Francotirador`  [EXTRACTED]
  assets/data/characters.json → assets/data/weapons_evolutions.json

## Import Cycles
- None detected.

## Communities (18 total, 2 thin omitted)

### Community 0 - "weapon_model.dart"
Cohesion: 0.02
Nodes (92): areaRadius, baseWeaponId, bonusPerLevel, bounceCount, canEvolve, category, combinableBaseWeapons, cooldown (+84 more)

### Community 1 - "asset_paths.dart"
Cohesion: 0.02
Nodes (88): allImages, arturoMorganSheet, banditSheet, bossChest, bossFrameSize, bossScorpionKingSheet, bossSheriffSkullSheet, btnWoodPlank (+80 more)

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
Cohesion: 0.11
Nodes (16): _BootstrapCantinaOverlay, _BootstrapCharacterSelectOverlay, _BootstrapGameOverOverlay, _BootstrapHudOverlay, _BootstrapLevelUpOverlay, _BootstrapMainMenuOverlay, _BootstrapPauseOverlay, _BootstrapSettingsOverlay (+8 more)

### Community 10 - "widget_test.dart"
Cohesion: 0.09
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
Cohesion: 0.16
Nodes (4): _enrich_assets_and_catalogs(), main(), _run_graphify(), _slug()

### Community 17 - "weapons_evolutions.json"
Cohesion: 0.10
Nodes (27): Hero:Arturo Morgán, Hero:El Comisario Leño, Hero:Gringo el Camaleón, Hero:El Jinete Calavera, Hero:El Mariachi Solitario, Hero:El Tipo Sin Apodo, Hero:Yango el Desencadenado, AssetPaths (+19 more)

## Knowledge Gaps
- **495 isolated node(s):** `areaRadius`, `baseWeaponId`, `bonusPerLevel`, `bounceCount`, `canEvolve` (+490 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 566 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **2 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AssetPaths` connect `weapons_evolutions.json` to `asset_paths.dart`?**
  _High betweenness centrality (0.076) - this node is a cross-community bridge._
- **What connects `areaRadius`, `baseWeaponId`, `bonusPerLevel` to the rest of the system?**
  _495 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `weapon_model.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.02127659574468085 - nodes in this community are weakly interconnected._
- **Why does `MetaProgression` connect `GameSessionState` to `main.dart`, `meta_progression.dart`, `high_noon_game.dart`?**
  _High betweenness centrality (0.026) - this node is a cross-community bridge._
- **Should `asset_paths.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.021739130434782608 - nodes in this community are weakly interconnected._
- **Why does `GameSessionState` connect `GameSessionState` to `main.dart`, `game_session_state.dart`, `high_noon_game.dart`?**
  _High betweenness centrality (0.021) - this node is a cross-community bridge._
- **Should `meta_progression.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.03076923076923077 - nodes in this community are weakly interconnected._