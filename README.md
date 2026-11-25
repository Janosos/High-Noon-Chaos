# High Noon Chaos

Bullet Heaven 2D con estética Cartoon del Viejo Oeste desarrollado en **Flutter + Flame**.

## Arquitectura Principal
- `lib/assets/asset_paths.dart` — Registro tipado de spritesheets, retratos, proyectiles, UI y catálogos JSON (`flamePath` / `flutterPath`).
- `lib/models/` — Contratos de datos tipados (`CharacterModel`, `WeaponCatalog`, `EnemyCatalog`, `MetaProgression`, `GameSessionState`).
- `lib/game/pools/object_pool.dart` — Sistema de **Object Pooling** O(1) (`EntityPool<T>`, `Poolable`, `PoolRegistry`) para sostener 60 FPS sin presión en el Garbage Collector.
- `lib/game/high_noon_game.dart` — `FlameGame` con `HasCollisionDetection`, `HasKeyboardHandlerComponents` y `CameraComponent` siguiendo al jugador.
- `lib/ui/theme/western_cartoon_theme.dart` — Tema visual Cartoon 2D con bordes entintados y botones de madera de saloon.
- `tools/sync_graphify.py` — Sincronizador del grafo de conocimiento en `graphify-out/` (`graph.json`, `GRAPH_REPORT.md`, `graph.html`, `wiki/`).

## Comandos Útiles
```bash
flutter analyze
flutter test
python tools/sync_graphify.py
flutter run -d windows
```
