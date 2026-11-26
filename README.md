# High Noon Chaos

Videojuego 2D estilo **Bullet Heaven / Survivor-like** ambientado en el Viejo Oeste con estética **Cartoon 2D** (contornos negros gruesos, sombreado cel-shading vibrante y humor paródico), construido en **Flutter** + **Flame Engine** e indexado continuamente mediante **Graphify**.

---

## Características del MVP Jugable

- **Movimiento Híbrido y Auto-Disparo:** Soporte simultáneo para teclado (`WASD` / Flechas + `1-2-3` en cartas + `ESC` pausa) y `WesternVirtualJoystick` táctil en pantalla, mientras las armas apuntan y disparan automáticamente según su enfriamiento.
- **Object Pooling O(1) (`60 FPS`):** Reciclaje sin presión sobre el Garbage Collector (`PoolRegistry`) para enemigos (`EnemyPool`), proyectiles (`ProjectilePool`), pickups (`PickupPool` con compactación automática fuera de pantalla) y números flotantes de daño (`FloatingTextPool`).
- **Mapa Desértico Infinito con Parallax:** Terreno *seamless* por celdas (`InfiniteDesertMap`) con decoración determinista (cráneos, saguaros, rocas, ruedas rotas) y horizonte reactivo de mesetas (`DesertMesaBackdrop` + `DesertHorizonStrip`).
- **Wave Director Progresivo + Jefes:** Spawning perimetral fuera del viewport con escalado cada minuto (Bandidos → Escorpiones Gigantes → Cactus Mutantes → Buitres → Esqueletos Vaqueros) y aparición de Jefes (*Sheriff Calavera* y *Rey Escorpión Dorado*) cada **3 minutos** con cofre de recompensa (`boss_chest.png`).
- **Game Feel Cartoon:** Flash blanco de impacto (`90ms`), números de daño flotantes por categoría, *screen shake* configurable y sistema circular de partículas sin asignaciones dinámicas (polvo, humo de pólvora, chispas, brasas y veneno).
- **8 Overlays Responsivos en Flutter:** Menú Principal animado, Carrusel de carteles *"SE BUSCA"*, Tienda permanente *"La Cantina"* (`SharedPreferences`), Ajustes, HUD con riel de XP y `6 armas + 6 pasivas`, Modal de 3 Naipes de Póker de Subida de Nivel, Pausa con recetario y Game Over / Victoria.

---

## Personajes y Evoluciones de Armas

### Vaqueros Jugables (MVP) + Expansión en JSON
1. **Arturo Morgán** *(Desbloqueado por defecto)* — Arma: *Revólver de Acción Simple* | Pasiva *"Tengo un Plan"*: `+15%` oro ganado y `+10%` densidad de enemigos.
2. **El Comisario Leño** *(250 Oro)* — Arma: *Lazo Giratorio* | Pasiva *"Serpiente en la Bota"*: invoca una serpiente venenosa cada `10s`.
3. **El Tipo Sin Apodo** *(500 Oro)* — Arma: *Rifle de Francotirador* | Pasiva *"Mirada de Acero"*: quieto `1s` duplica su cadencia de fuego (`x2`).
4. **Expansión lista en `assets/data/characters.json`:** *Yango el Desencadenado*, *Gringo el Camaleón*, *El Mariachi Solitario* y *El Jinete Calavera*.

### Recetas de Evolución (Arma Nvl 5 + Pasiva)
| Arma Base (Nvl 5) | Catalizador Pasivo | Arma Evolucionada | Efecto Principal |
|---|---|---|---|
| **Dinamita** | **Reloj de Bolsillo** | **C4 del Siglo XIX** | Explosiones masivas y rápidas con *screen shake* |
| **Botella de Tequila** | **Cerillos** | **Cóctel Molotov** | Charcos persistentes de fuego |
| **Herradura de la Suerte** | **Imán** | **Herradura Magnética** | Rebota entre 10 enemigos y atrae el loot cercano |
| **Cactus en Maceta** | **Fertilizante** | **Cactus Gatling** | Torreta que dispara ráfagas de espinas en 8 direcciones |

---

## Estructura del Proyecto

- `lib/assets/` — Registro tipado de los 69 PNGs RGBA y catálogos JSON (`asset_paths.dart`).
- `lib/models/` — Modelos de personajes, armas/evoluciones, enemigos, sesión reactiva (`GameSessionState`) y persistencia (`MetaProgression`).
- `lib/game/` — `HighNoonGame`, `pools/object_pool.dart`, `world/infinite_desert_map.dart`, componentes reciclables (`components/`) y directores (`managers/`).
- `lib/ui/` — Tema Cartoon 2D (`western_cartoon_theme.dart`) y los 8 Overlays en `lib/ui/overlays/`.
- `tools/` — Generador determinista de arte Cartoon 2D (`generate_cartoon_assets.py`) y sincronizador del grafo de conocimiento (`sync_graphify.py`).
- `graphify-out/` — Índice vivo de Graphify (`graph.json`, `GRAPH_REPORT.md`, `graph.html`, `wiki/index.md`).

---

## Despliegue Web Jugable en Vercel

El repositorio ya incluye configuración lista para producción en **Vercel** (`vercel.json`, `scripts/vercel_build.sh`, pantalla de carga del Saloon en `web/index.html` e iconos PWA):

1. Entra en [vercel.com/new](https://vercel.com/new) e importa el repositorio **`Janosos/High-Noon-Chaos`**.
2. No necesitas cambiar ningún ajuste manual: Vercel detectará automáticamente `vercel.json`, instalará/cacheará el SDK de Flutter `stable`, compilará `flutter build web --release --base-href /` y servirá `build/web`.
3. Abre la URL generada en navegador de escritorio (`WASD` / Flechas + `1-2-3` + `ESC`) o móvil (Joystick virtual táctil).

---

## Ejecución Local, Pruebas y Graphify

```bash
# Ejecutar el juego (Windows, Chrome o dispositivo móvil conectado)
flutter run -d windows
flutter run -d chrome

# Análisis estático y suite completa de pruebas (25 tests)
flutter analyze
flutter test

# Regenerar o verificar integridad de los 69 assets Cartoon 2D RGBA
python tools/generate_cartoon_assets.py --verify-only

# Actualizar y consultar el grafo de conocimiento Graphify
python tools/sync_graphify.py
python -m graphify query "HighNoonGame WeaponManager ProgressionManager"
```
