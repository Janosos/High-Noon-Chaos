#!/usr/bin/env python3
"""Master Cartoon 2D Asset Generator & Validator for High Noon Chaos (69 RGBA PNGs).

Generates and validates all 69 image assets registered in `lib/assets/asset_paths.dart`
using 4x supersampled Pillow cel-shading (`LANCZOS` downsampling + `#1A0F0A` ink outlines),
while preserving the scenic `ui/menu_desert_bg.png` vista (with deterministic fallback).

Usage:
    python tools/generate_cartoon_assets.py
    python tools/generate_cartoon_assets.py --verify-only
"""

from __future__ import annotations

import argparse
import re
import sys
import time
from pathlib import Path

from PIL import Image

# Ensure sibling `_art_*.py` modules in `tools/` are importable regardless of cwd
TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from _art_actors_and_portraits import (  # noqa: E402
    generate_all_portraits,
    generate_arturo_morgan_sheet,
    generate_bandit_sheet,
    generate_boss_scorpion_king_sheet,
    generate_boss_sheriff_skull_sheet,
    generate_comisario_leno_sheet,
    generate_mutant_cactus_sheet,
    generate_scorpion_sheet,
    generate_skeleton_cowboy_sheet,
    generate_tipo_sin_apodo_sheet,
    generate_vulture_sheet,
)
from _art_environment_and_ui import (  # noqa: E402
    generate_btn_wood_plank,
    generate_desert_mesa_parallax,
    generate_desert_props_sheet,
    generate_desert_sand_tile,
    generate_hp_bar_frame,
    generate_icon_gold_coin,
    generate_icon_skull_kill,
    generate_logo_high_noon_chaos,
    generate_menu_desert_bg_if_needed,
    generate_poker_card_evolved,
    generate_poker_card_frame,
    generate_wanted_poster_frame,
    generate_xp_rail_bar,
)
from _art_weapons_and_projectiles import (  # noqa: E402
    generate_all_projectiles_and_pickups,
    generate_all_weapon_icons,
)

# Exact expected `(width, height, frames_x, requires_transparent_corners)` for all 79 assets
EXPECTED_SPECS: dict[str, tuple[int, int, int, bool]] = {
    # UI (11)
    "ui/logo_high_noon_chaos.png": (800, 300, 1, True),
    "ui/creator_janosos.png": (512, 512, 1, True),
    "ui/menu_desert_bg.png": (1280, 720, 1, False),
    "ui/btn_wood_plank.png": (360, 96, 1, True),
    "ui/wanted_poster_frame.png": (360, 480, 1, True),
    "ui/poker_card_frame.png": (300, 420, 1, True),
    "ui/poker_card_evolved.png": (300, 420, 1, True),
    "ui/xp_rail_bar.png": (512, 48, 1, True),
    "ui/hp_bar_frame.png": (256, 40, 1, True),
    "ui/icon_gold_coin.png": (64, 64, 1, True),
    "ui/icon_skull_kill.png": (64, 64, 1, True),
    # Portraits (7 - 1254x1254 curated Western Cartoon cards in new_portraits/)
    "ui/portraits/new_portraits/arturo.png": (1254, 1254, 1, False),
    "ui/portraits/new_portraits/comisario.png": (1254, 1254, 1, False),
    "ui/portraits/new_portraits/tiposinapodo.png": (1254, 1254, 1, False),
    "ui/portraits/new_portraits/yango.png": (1254, 1254, 1, False),
    "ui/portraits/new_portraits/gringo.png": (1254, 1254, 1, False),
    "ui/portraits/new_portraits/mariachi.png": (1254, 1254, 1, False),
    "ui/portraits/new_portraits/jinete.png": (1254, 1254, 1, False),
    # Environment (3)
    "environment/desert_sand_tile.png": (256, 256, 1, False),
    "environment/desert_mesa_parallax.png": (1024, 256, 1, True),
    "environment/desert_props_sheet.png": (256, 64, 4, True),
    # Playable Character 8-Directional Spritesheets (7 - 512x512 = 8 dirs x 8 frames)
    "characters/arturo_morgan_sheet.png": (512, 512, 8, True),
    "characters/comisario_leno_sheet.png": (512, 512, 8, True),
    "characters/tipo_sin_apodo_sheet.png": (512, 512, 8, True),
    "characters/yango_desencadenado_sheet.png": (512, 512, 8, True),
    "characters/gringo_camaleon_sheet.png": (512, 512, 8, True),
    "characters/mariachi_solitario_sheet.png": (512, 512, 8, True),
    "characters/jinete_calavera_sheet.png": (512, 512, 8, True),
    # Enemy & Boss Spritesheets (7)
    "enemies/bandit_sheet.png": (512, 64, 8, True),
    "enemies/scorpion_sheet.png": (512, 64, 8, True),
    "enemies/skeleton_cowboy_sheet.png": (512, 64, 8, True),
    "enemies/mutant_cactus_sheet.png": (512, 64, 8, True),
    "enemies/vulture_sheet.png": (512, 64, 8, True),
    "enemies/boss_sheriff_skull_sheet.png": (768, 96, 8, True),
    "enemies/boss_scorpion_king_sheet.png": (768, 96, 8, True),
    # Weapon, Passive & Evolution Icons (23)
    "weapons/icons/revolver_accion_simple.png": (64, 64, 1, True),
    "weapons/icons/lazo_giratorio.png": (64, 64, 1, True),
    "weapons/icons/rifle_francotirador.png": (64, 64, 1, True),
    "weapons/icons/doble_revolver.png": (64, 64, 1, True),
    "weapons/icons/lenguetazo_rapido.png": (64, 64, 1, True),
    "weapons/icons/estuche_lanzacohetes.png": (64, 64, 1, True),
    "weapons/icons/cadena_de_fuego.png": (64, 64, 1, True),
    "weapons/icons/dinamita.png": (64, 64, 1, True),
    "weapons/icons/botella_tequila.png": (64, 64, 1, True),
    "weapons/icons/herradura_suerte.png": (64, 64, 1, True),
    "weapons/icons/cactus_maceta.png": (64, 64, 1, True),
    "weapons/icons/reloj_bolsillo.png": (64, 64, 1, True),
    "weapons/icons/cerillos.png": (64, 64, 1, True),
    "weapons/icons/iman.png": (64, 64, 1, True),
    "weapons/icons/fertilizante.png": (64, 64, 1, True),
    "weapons/icons/botas_espuelas.png": (64, 64, 1, True),
    "weapons/icons/placa_hierro.png": (64, 64, 1, True),
    "weapons/icons/whisky_anejo.png": (64, 64, 1, True),
    "weapons/icons/bolsa_pepitas.png": (64, 64, 1, True),
    "weapons/icons/c4_siglo_xix.png": (64, 64, 1, True),
    "weapons/icons/coctel_molotov.png": (64, 64, 1, True),
    "weapons/icons/herradura_magnetica.png": (64, 64, 1, True),
    "weapons/icons/cactus_gatling.png": (64, 64, 1, True),
    # Projectiles, Hazards & Pickups (21)
    "weapons/projectiles/bullet.png": (32, 32, 1, True),
    "weapons/projectiles/sniper_bullet.png": (48, 24, 1, True),
    "weapons/projectiles/rocket_warhead.png": (48, 24, 1, True),
    "weapons/projectiles/lasso_ring.png": (128, 128, 1, True),
    "weapons/projectiles/dynamite.png": (48, 48, 1, True),
    "weapons/projectiles/c4_pack.png": (48, 48, 1, True),
    "weapons/projectiles/explosion_sheet.png": (384, 96, 4, True),
    "weapons/projectiles/tequila_bottle.png": (48, 48, 1, True),
    "weapons/projectiles/molotov_bottle.png": (48, 48, 1, True),
    "weapons/projectiles/fire_puddle_sheet.png": (256, 64, 4, True),
    "weapons/projectiles/horseshoe.png": (48, 48, 1, True),
    "weapons/projectiles/magnet_horseshoe.png": (48, 48, 1, True),
    "weapons/projectiles/cactus_turret.png": (64, 64, 1, True),
    "weapons/projectiles/cactus_gatling.png": (64, 64, 1, True),
    "weapons/projectiles/cactus_spine.png": (32, 32, 1, True),
    "weapons/projectiles/venom_snake.png": (48, 48, 1, True),
    "weapons/projectiles/xp_star_bronze.png": (32, 32, 1, True),
    "weapons/projectiles/xp_star_silver.png": (32, 32, 1, True),
    "weapons/projectiles/xp_star_gold.png": (32, 32, 1, True),
    "weapons/projectiles/gold_coin_pickup.png": (32, 32, 1, True),
    "weapons/projectiles/boss_chest.png": (64, 64, 1, True),
}


def parse_dart_asset_paths(asset_paths_dart: Path) -> list[str]:
    """Extract all PNG paths declared as static const String in `lib/assets/asset_paths.dart`."""
    content = asset_paths_dart.read_text(encoding="utf-8")
    pattern = re.compile(
        r"static\s+const\s+String\s+\w+\s*=\s*'([^']+\.png)'\s*;",
        re.MULTILINE,
    )
    return [m.group(1) for m in pattern.finditer(content)]


def generate_all(images_root: Path, *, force_bg: bool = False) -> None:
    t0 = time.perf_counter()
    print("[ArtGenerator] Generating UI & Logo assets...", flush=True)
    ui_dir = images_root / "ui"
    generate_logo_high_noon_chaos(ui_dir / "logo_high_noon_chaos.png")
    generate_menu_desert_bg_if_needed(ui_dir / "menu_desert_bg.png", force=force_bg)
    generate_btn_wood_plank(ui_dir / "btn_wood_plank.png")
    generate_wanted_poster_frame(ui_dir / "wanted_poster_frame.png")
    generate_poker_card_frame(ui_dir / "poker_card_frame.png")
    generate_poker_card_evolved(ui_dir / "poker_card_evolved.png")
    generate_xp_rail_bar(ui_dir / "xp_rail_bar.png")
    generate_hp_bar_frame(ui_dir / "hp_bar_frame.png")
    generate_icon_gold_coin(ui_dir / "icon_gold_coin.png", size=64)
    generate_icon_skull_kill(ui_dir / "icon_skull_kill.png")

    print("[ArtGenerator] Generating Environment tiles, parallax & props...", flush=True)
    env_dir = images_root / "environment"
    generate_desert_sand_tile(env_dir / "desert_sand_tile.png")
    generate_desert_mesa_parallax(env_dir / "desert_mesa_parallax.png")
    generate_desert_props_sheet(env_dir / "desert_props_sheet.png")

    portraits_dir = ui_dir / "portraits" / "new_portraits"
    portrait_names = [
        "arturo.png",
        "comisario.png",
        "tiposinapodo.png",
        "yango.png",
        "gringo.png",
        "mariachi.png",
        "jinete.png",
    ]
    if all((portraits_dir / n).is_file() for n in portrait_names):
        print("[ArtGenerator] Preserving curated Character Portraits in new_portraits/...", flush=True)
    else:
        print("[ArtGenerator] Generating fallback Character Wanted Portraits...", flush=True)
        generate_all_portraits(portraits_dir)

    print("[ArtGenerator] Generating 7 Playable 8-Directional Character Sheets (512x512)...", flush=True)
    import generate_8dir_character_sheets as gen8  # noqa: PLC0415

    gen8.main()

    print("[ArtGenerator] Generating Enemy & Boss Spritesheets (512x64 & 768x96)...", flush=True)
    enemy_dir = images_root / "enemies"
    generate_bandit_sheet(enemy_dir / "bandit_sheet.png")
    generate_scorpion_sheet(enemy_dir / "scorpion_sheet.png")
    generate_skeleton_cowboy_sheet(enemy_dir / "skeleton_cowboy_sheet.png")
    generate_mutant_cactus_sheet(enemy_dir / "mutant_cactus_sheet.png")
    generate_vulture_sheet(enemy_dir / "vulture_sheet.png")
    generate_boss_sheriff_skull_sheet(enemy_dir / "boss_sheriff_skull_sheet.png")
    generate_boss_scorpion_king_sheet(enemy_dir / "boss_scorpion_king_sheet.png")

    print("[ArtGenerator] Generating 19 Weapon/Passive/Evolution Icons (64x64)...", flush=True)
    generate_all_weapon_icons(images_root / "weapons" / "icons")

    print("[ArtGenerator] Generating 20 Projectiles, Hazards & Pickups...", flush=True)
    generate_all_projectiles_and_pickups(images_root / "weapons" / "projectiles")

    dt = time.perf_counter() - t0
    print(f"[ArtGenerator] Completed generation of {len(EXPECTED_SPECS)} PNGs in {dt:.2f}s.", flush=True)


def _mean_border_diff_x(im: Image.Image) -> float:
    w, h = im.size
    total = 0.0
    for y in range(h):
        p0 = im.getpixel((0, y))
        p1 = im.getpixel((w - 1, y))
        total += sum(abs(p0[c] - p1[c]) for c in range(4)) / 4.0
    return total / h


def _mean_border_diff_y(im: Image.Image) -> float:
    w, h = im.size
    total = 0.0
    for x in range(w):
        p0 = im.getpixel((x, 0))
        p1 = im.getpixel((x, h - 1))
        total += sum(abs(p0[c] - p1[c]) for c in range(4)) / 4.0
    return total / w


def verify_all(project_root: Path) -> int:
    images_root = project_root / "assets" / "images"
    dart_file = project_root / "lib" / "assets" / "asset_paths.dart"

    dart_paths = parse_dart_asset_paths(dart_file)
    errors: list[str] = []

    if set(dart_paths) != set(EXPECTED_SPECS.keys()):
        missing_in_spec = set(dart_paths) - set(EXPECTED_SPECS.keys())
        extra_in_spec = set(EXPECTED_SPECS.keys()) - set(dart_paths)
        errors.append(
            f"Dart vs Spec mismatch! missing_in_spec={missing_in_spec}, extra_in_spec={extra_in_spec}"
        )

    total_bytes = 0
    for rel_path, (exp_w, exp_h, frames, needs_alpha_zero) in sorted(EXPECTED_SPECS.items()):
        full_path = images_root / rel_path
        if not full_path.is_file():
            errors.append(f"MISSING: {rel_path}")
            continue
        size_b = full_path.stat().st_size
        if size_b == 0:
            errors.append(f"EMPTY FILE (0 bytes): {rel_path}")
            continue
        total_bytes += size_b

        try:
            with Image.open(full_path) as chk:
                chk.verify()
            with Image.open(full_path) as im:
                im.load()
                is_portrait = rel_path.startswith("ui/portraits/new_portraits/")
                if is_portrait:
                    if im.mode not in ("RGB", "RGBA"):
                        errors.append(f"{rel_path}: expected RGB/RGBA mode, got {im.mode}")
                        continue
                elif im.mode != "RGBA":
                    errors.append(f"{rel_path}: expected RGBA mode, got {im.mode}")
                    continue
                if im.size != (exp_w, exp_h):
                    errors.append(f"{rel_path}: expected {(exp_w, exp_h)}, got {im.size}")
                    continue

                if im.mode == "RGBA":
                    alpha_extrema = im.getchannel("A").getextrema()
                    if alpha_extrema[1] < 200:
                        errors.append(f"{rel_path}: image appears blank (max alpha={alpha_extrema[1]})")

                if needs_alpha_zero:
                    # Top-left corner MUST be strictly transparent (0,0,0,0) - zero white background boxes!
                    tl = im.getpixel((0, 0))
                    tr = im.getpixel((exp_w - 1, 0))
                    if tl != (0, 0, 0, 0) or tr != (0, 0, 0, 0):
                        errors.append(
                            f"{rel_path}: expected transparent top corners (0,0,0,0), got TL={tl}, TR={tr}"
                        )

                if frames > 1:
                    fw = exp_w // frames
                    rows = 8 if rel_path.startswith("characters/") else 1
                    fh = exp_h // rows
                    for r_idx in range(rows):
                        for f_idx in range(frames):
                            cell = im.crop((f_idx * fw, r_idx * fh, (f_idx + 1) * fw, (r_idx + 1) * fh))
                            c_ext = cell.getchannel("A").getextrema()
                            if c_ext[1] < 200:
                                errors.append(f"{rel_path}: row {r_idx} frame {f_idx} is blank!")
                            if cell.getpixel((0, 0)) != (0, 0, 0, 0):
                                errors.append(f"{rel_path}: row {r_idx} frame {f_idx} top-left pixel not transparent!")

                if rel_path == "environment/desert_sand_tile.png":
                    dx = _mean_border_diff_x(im)
                    dy = _mean_border_diff_y(im)
                    if dx > 6.5 or dy > 6.5:
                        errors.append(
                            f"{rel_path}: seamless border diff too high (dx={dx:.2f}, dy={dy:.2f})"
                        )

                if rel_path == "environment/desert_mesa_parallax.png":
                    dx = _mean_border_diff_x(im)
                    if dx > 6.5:
                        errors.append(f"{rel_path}: horizontal seamless diff too high (dx={dx:.2f})")
        except Exception as exc:  # noqa: BLE001
            errors.append(f"{rel_path}: failed PNG decode ({exc})")

    if errors:
        print("\n[ArtValidator] FAILED with errors:", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1

    print(
        f"\n[ArtValidator] SUCCESS! All {len(EXPECTED_SPECS)}/79 RGBA PNG assets verified "
        f"(total {total_bytes / 1024:.1f} KB, 100% matching AssetPaths.allImages).",
        flush=True,
    )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate & verify High Noon Chaos Cartoon 2D assets.")
    parser.add_argument("--verify-only", action="store_true", help="Only validate existing PNGs.")
    parser.add_argument("--regenerate-bg", action="store_true", help="Force procedural regeneration of menu_desert_bg.png.")
    args = parser.parse_args()

    project_root = TOOLS_DIR.parent
    images_root = project_root / "assets" / "images"

    if not args.verify_only:
        generate_all(images_root, force_bg=args.regenerate_bg)

    return verify_all(project_root)


if __name__ == "__main__":
    raise SystemExit(main())
