#!/usr/bin/env python3
"""Generates true 8-directional (512x512 RGBA = 8 rows x 8 cols of 64x64 frames)
Cartoon 2D animated character spritesheets for ALL 7 Playable Heroes, plus the
4 new character starting weapon icons & projectiles.

Row convention (matching `FacingDirection8` in `player_component.dart`):
  Row 0: down      (S  - facing camera)
  Row 1: downRight (SE - 3/4 front-right)
  Row 2: right     (E  - side profile right)
  Row 3: upRight   (NE - 3/4 back-right)
  Row 4: up        (N  - back view facing away)
  Row 5: upLeft    (NW - 3/4 back-left)
  Row 6: left      (W  - side profile left)
  Row 7: downLeft  (SW - 3/4 front-left)

Columns per row:
  Cols 0..3: 4-frame expressive Idle (breathing + frame-2 blink / flame / smoke)
  Cols 4..7: 4-frame directional Walk/Run stride
"""

from __future__ import annotations

import math
import sys
from dataclasses import dataclass
from pathlib import Path

from PIL import Image

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from _art_core import (  # noqa: E402
    CartoonCanvas,
    P,
    RGBA,
    save_png,
    star_polygon,
    with_alpha,
)


# Direction unit vectors `(vx, vy)` for rows 0..7
DIR_VECTORS: list[tuple[float, float]] = [
    (0.0, 1.0),    # 0: down (S)
    (0.707, 0.707),# 1: downRight (SE)
    (1.0, 0.0),    # 2: right (E)
    (0.707, -0.707),# 3: upRight (NE)
    (0.0, -1.0),   # 4: up (N)
    (-0.707, -0.707),# 5: upLeft (NW)
    (-1.0, 0.0),   # 6: left (W)
    (-0.707, 0.707),# 7: downLeft (SW)
]


@dataclass(frozen=True)
class HeroVisualSpec:
    hero_id: str
    skin: RGBA
    skin_shade: RGBA
    shirt: RGBA
    shirt_shade: RGBA
    pants: RGBA
    pants_shade: RGBA
    hat_crown: RGBA
    hat_brim: RGBA
    hat_band: RGBA
    scarf: RGBA | None
    weapon_kind: str  # revolver | lasso | sniper | dual_revolver | tongue_revolver | guitar_rpg | fire_chain
    cow_vest: bool = False
    poncho: bool = False
    sunglasses: bool = False
    chameleon: bool = False
    sombrero: bool = False
    flaming_skull: bool = False


HERO_SPECS: list[HeroVisualSpec] = [
    HeroVisualSpec(
        hero_id="arturo_morgan",
        skin=P.SKIN,
        skin_shade=P.SKIN_DARK,
        shirt=P.DENIM,
        shirt_shade=P.DENIM_DARK,
        pants=P.WOOD_DARK,
        pants_shade=P.WOOD_DEEP,
        hat_crown=P.WOOD_MID,
        hat_brim=P.WOOD_DARK,
        hat_band=P.SAND_MID,
        scarf=P.CRIMSON,
        weapon_kind="revolver",
    ),
    HeroVisualSpec(
        hero_id="comisario_leno",
        skin=P.SKIN,
        skin_shade=P.SKIN_DARK,
        shirt=P.GOLD,
        shirt_shade=P.GOLD_DARK,
        pants=P.DENIM,
        pants_shade=P.DENIM_DARK,
        hat_crown=P.WOOD_LIGHT,
        hat_brim=P.WOOD_MID,
        hat_band=P.WOOD_DARK,
        scarf=P.CRIMSON,
        weapon_kind="lasso",
        cow_vest=True,
    ),
    HeroVisualSpec(
        hero_id="tipo_sin_apodo",
        skin=P.SKIN,
        skin_shade=P.SKIN_DARK,
        shirt=P.PONCHO,
        shirt_shade=P.PONCHO_DARK,
        pants=P.IRON_DARK,
        pants_shade=P.INK,
        hat_crown=P.WOOD_MID,
        hat_brim=P.WOOD_DARK,
        hat_band=P.LEATHER_HI,
        scarf=None,
        weapon_kind="sniper",
        poncho=True,
    ),
    HeroVisualSpec(
        hero_id="yango_desencadenado",
        skin=P.SKIN_DEEP,
        skin_shade=P.SKIN_DEEP_DARK,
        shirt=P.ROYAL_BLUE,
        shirt_shade=P.ROYAL_BLUE_DARK,
        pants=P.SAND_MID,
        pants_shade=P.SAND_DARK,
        hat_crown=P.WOOD_DARK,
        hat_brim=P.WOOD_DEEP,
        hat_band=P.GOLD,
        scarf=P.WHITE,
        weapon_kind="dual_revolver",
        sunglasses=True,
    ),
    HeroVisualSpec(
        hero_id="gringo_camaleon",
        skin=P.CACTUS,
        skin_shade=P.CACTUS_DARK,
        shirt=P.CRIMSON,
        shirt_shade=P.CRIMSON_DARK,
        pants=P.SAND_MID,
        pants_shade=P.SAND_DARK,
        hat_crown=P.SAND_DARK,
        hat_brim=P.WOOD_MID,
        hat_band=P.LEATHER_DARK,
        scarf=None,
        weapon_kind="tongue_revolver",
        chameleon=True,
    ),
    HeroVisualSpec(
        hero_id="mariachi_solitario",
        skin=P.SKIN,
        skin_shade=P.SKIN_DARK,
        shirt=P.IRON_DARK,
        shirt_shade=P.INK,
        pants=P.IRON_DARK,
        pants_shade=P.INK,
        hat_crown=P.INK,
        hat_brim=P.INK,
        hat_band=P.GOLD,
        scarf=P.CRIMSON,
        weapon_kind="guitar_rpg",
        sombrero=True,
    ),
    HeroVisualSpec(
        hero_id="jinete_calavera",
        skin=P.BONE,
        skin_shade=P.BONE_DARK,
        shirt=P.IRON_DARK,
        shirt_shade=P.INK,
        pants=P.INK,
        pants_shade=P.INK,
        hat_crown=P.WOOD_DEEP,
        hat_brim=P.INK,
        hat_band=P.FIRE_ORANGE,
        scarf=None,
        weapon_kind="fire_chain",
        flaming_skull=True,
    ),
]


def _draw_weapon_prop(
    fg: CartoonCanvas,
    kind: str,
    hx: float,
    hy: float,
    vx: float,
    vy: float,
    frame: int,
) -> None:
    # Aim vector biased outward in facing direction
    ax = vx if abs(vx) > 0.1 else 0.55
    ay = vy * 0.65
    mag = math.hypot(ax, ay)
    ax, ay = ax / mag, ay / mag

    if kind in ("revolver", "dual_revolver", "tongue_revolver"):
        ex, ey = hx + ax * 10.5, hy + ay * 10.5
        fg.cel_capsule(hx, hy, ex, ey, 2.1, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.WHITE, stroke=1.5)
        if kind == "tongue_revolver" and frame in (5, 7):
            fg.stroke_polyline([(32 + vx * 6, 24 + vy * 3), (32 + vx * 18, 25 + vy * 8)], color=(255, 105, 155, 255), width=2.0)
    elif kind == "lasso":
        fg.cel_ellipse(hx + ax * 5.5, hy + ay * 4.5 - 2.0, 6.2, 4.2, fill=P.TRANSPARENT, outline=P.INK, stroke=3.0)
        fg.cel_ellipse(hx + ax * 5.5, hy + ay * 4.5 - 2.0, 6.2, 4.2, fill=P.TRANSPARENT, outline=P.GOLD, stroke=1.6)
    elif kind == "sniper":
        ex, ey = hx + ax * 16.5, hy + ay * 14.5
        fg.cel_capsule(hx - ax * 3.0, hy - ay * 2.0, ex, ey, 2.0, fill=P.STEEL_DARK, shade=P.INK, hi=P.STEEL_HI, stroke=1.5)
    elif kind == "guitar_rpg":
        ex, ey = hx + ax * 13.0, hy + ay * 11.0
        fg.cel_round_rect(min(hx, ex) - 4.0, min(hy, ey) - 3.5, max(hx, ex) + 4.0, max(hy, ey) + 3.5, 3.0, fill=P.INK, shade=P.INK, hi=P.IRON_HI, stroke=1.6)
        fg.cel_ellipse(ex + ax * 2.5, ey + ay * 2.5, 2.4, 2.4, fill=P.FIRE_ORANGE, stroke=1.2)
    elif kind == "fire_chain":
        ex, ey = hx + ax * 12.0, hy + ay * 10.0
        fg.stroke_polyline([(hx, hy), ((hx + ex) * 0.5, min(hy, ey) - 4.0), (ex, ey)], color=P.FIRE_ORANGE, width=3.2)
        fg.cel_ellipse(ex, ey, 2.8, 2.8, fill=P.FIRE_YELLOW, stroke=1.2)


def _render_hero_frame(spec: HeroVisualSpec, dir_idx: int, frame: int) -> Image.Image:
    vx, vy = DIR_VECTORS[dir_idx]
    is_walk = frame >= 4
    step_idx = frame % 4

    if not is_walk:
        bob = [0.0, -1.2, -0.5, 0.7][step_idx]
        phase_sin = 0.0
        blink = (step_idx == 2)
    else:
        bob = [-1.8, 1.0, -1.8, 1.0][step_idx]
        phase_sin = [1.0, 0.0, -1.0, 0.0][step_idx]
        blink = False

    c = CartoonCanvas(64, 64, scale=4)
    c.ground_shadow(32, 58, 14.0, 4.4, alpha=95)
    fg = c.new_layer()

    cx = 32.0
    hip_y = 43.0 + bob

    # --- 1. Directional 8-Way Legs & Cowboy Boots ---
    # When moving E/W (`abs(vx) > 0.7`), legs scissor horizontally;
    # When moving N/S (`abs(vy) > 0.7`), legs lift foreshortened vertically with boot-sole flashes!
    leg_sep_x = 4.2 * (1.0 - abs(vx) * 0.55)
    l_dx = -leg_sep_x + vx * phase_sin * 5.6
    r_dx = leg_sep_x - vx * phase_sin * 5.6
    l_lift = max(0.0, phase_sin) * (3.8 if abs(vy) > 0.5 else 1.6)
    r_lift = max(0.0, -phase_sin) * (3.8 if abs(vy) > 0.5 else 1.6)
    l_dy = vy * phase_sin * 2.4 - l_lift
    r_dy = -vy * phase_sin * 2.4 - r_lift

    leg_order = [("L", l_dx, l_dy, l_lift), ("R", r_dx, r_dy, r_lift)]
    # Sort by screen Y so nearer leg overlaps further leg cleanly
    leg_order.sort(key=lambda item: item[2])

    for side, dx_off, dy_off, lift in leg_order:
        fx = cx + dx_off
        fy = 56.0 + dy_off
        col = spec.pants if side == "R" else spec.pants_shade
        fg.cel_capsule(cx + dx_off * 0.55, hip_y, fx, fy - 3.5, 3.3, fill=col, shade=P.INK, stroke=1.7)
        toe_shift = vx * 2.6
        fg.cel_round_rect(
            fx - 3.6 + min(0.0, toe_shift),
            fy - 5.2,
            fx + 3.6 + max(0.0, toe_shift),
            fy + 1.4,
            2.0,
            fill=P.LEATHER_DARK,
            shade=P.INK,
            hi=P.LEATHER if lift < 1.0 else P.WOOD_DEEP,
            stroke=1.7,
        )

    # Chameleon curled green tail visible on back & side views!
    if spec.chameleon and vy <= 0.75:
        tx = cx - vx * 9.5
        ty = 43.0 + bob
        fg.cel_ellipse(tx, ty, 4.6, 4.2, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=1.6)

    # Back arm (drawn behind torso)
    arm_swing = phase_sin * 3.4
    back_arm_x = cx - (8.5 if abs(vx) < 0.8 else vx * 2.5) - vx * arm_swing * 0.5
    back_arm_y = 38.5 + bob - vy * arm_swing * 0.35
    fg.cel_capsule(cx - (6.5 if vx >= 0 else -6.5), 32.5 + bob, back_arm_x, back_arm_y, 3.0, fill=spec.shirt_shade, shade=P.INK, stroke=1.7)
    fg.cel_ellipse(back_arm_x, back_arm_y + 1.2, 2.5, 2.4, fill=spec.skin_shade, stroke=1.4)
    if spec.weapon_kind == "dual_revolver":
        _draw_weapon_prop(fg, "revolver", back_arm_x, back_arm_y + 1.0, vx if abs(vx) > 0.2 else -0.8, vy, frame)

    # --- 2. Torso, Vest, Poncho, Coat & Belt ---
    torso_w = 17.5 - abs(vx) * 3.2
    fg.cel_round_rect(
        cx - torso_w * 0.5,
        28.5 + bob,
        cx + torso_w * 0.5,
        44.5 + bob,
        4.6,
        fill=spec.shirt,
        shade=spec.shirt_shade,
        stroke=1.9,
    )

    if spec.cow_vest:
        if vy >= -0.1:  # Front/side vest panels
            fg.cel_round_rect(cx - torso_w * 0.48, 29.5 + bob, cx - 1.5, 42.0 + bob, 2.0, fill=P.WHITE, shade=P.BONE_DARK, stroke=1.4)
            fg.cel_round_rect(cx + 1.5, 29.5 + bob, cx + torso_w * 0.48, 42.0 + bob, 2.0, fill=P.WHITE, shade=P.BONE_DARK, stroke=1.4)
            fg.cel_ellipse(cx - 4.5, 35.0 + bob, 1.8, 1.5, fill=P.INK, outline=None, stroke=0)
        else:  # Full cow-print vest back!
            fg.cel_round_rect(cx - torso_w * 0.48, 29.5 + bob, cx + torso_w * 0.48, 42.5 + bob, 2.5, fill=P.WHITE, shade=P.BONE_DARK, stroke=1.5)
            fg.cel_ellipse(cx - 3.2, 34.5 + bob, 2.2, 1.8, fill=P.INK, outline=None, stroke=0)
            fg.cel_ellipse(cx + 3.5, 38.5 + bob, 2.0, 1.6, fill=P.INK, outline=None, stroke=0)

    if spec.poncho:
        fg.cel_poly(
            [(cx - torso_w * 0.62, 28.5 + bob), (cx + torso_w * 0.62, 28.5 + bob), (cx + torso_w * 0.72, 43.0 + bob), (cx, 45.8 + bob), (cx - torso_w * 0.72, 43.0 + bob)],
            fill=P.PONCHO,
            shade=P.PONCHO_DARK,
            hi=P.PONCHO_HI,
            stroke=1.8,
        )
        fg.stroke_polyline([(cx - torso_w * 0.55, 41.5 + bob), (cx, 43.5 + bob), (cx + torso_w * 0.55, 41.5 + bob)], color=P.PARCHMENT, width=1.6)
    else:
        # Leather gunbelt (buckle only on front/diagonal-front views!)
        fg.cel_round_rect(cx - torso_w * 0.52, 41.0 + bob, cx + torso_w * 0.52, 45.0 + bob, 1.8, fill=P.LEATHER_DARK, shade=P.INK, stroke=1.5)
        if vy > -0.2:
            bx = cx + vx * 3.2
            fg.cel_round_rect(bx - 2.3, 41.0 + bob, bx + 2.3, 45.0 + bob, 1.0, fill=P.GOLD, stroke=1.1)

    if spec.scarf is not None:
        if vy >= -0.2:
            fg.cel_poly([(cx - 7.0, 28.2 + bob), (cx + 7.0, 28.2 + bob), (cx + vx * 2.5, 34.5 + bob)], fill=spec.scarf, stroke=1.5)
        else:
            # Neckerchief knot on back of neck!
            fg.cel_poly([(cx - 3.5, 28.5 + bob), (cx + 3.5, 28.5 + bob), (cx - 2.0, 34.0 + bob), (cx + 2.5, 34.0 + bob)], fill=spec.scarf, stroke=1.4)

    # --- 3. Head, Directional Face & Hat / Flames / Sombrero ---
    if spec.flaming_skull:
        flick = (frame % 2) * 1.4
        fg.cel_poly(
            [(cx - 10, 23 + bob), (cx - 12, 11 + bob - flick), (cx - 4, 15 + bob), (cx, 5 + bob + flick), (cx + 5, 15 + bob), (cx + 12, 10 + bob - flick), (cx + 10, 23 + bob)],
            fill=P.FIRE_ORANGE,
            shade=P.FIRE_RED,
            hi=P.FIRE_YELLOW,
            stroke=1.6,
        )

    head_rx = 9.4 - abs(vx) * 0.8
    fg.cel_ellipse(cx, 21.8 + bob, head_rx, 8.5, fill=spec.skin, shade=spec.skin_shade, stroke=1.9)

    # Render eyes ONLY when not facing away (`vy >= -0.25`)!
    if vy >= -0.25:
        face_shift_x = vx * 3.8
        eye_y = 21.6 + bob + vy * 0.8
        eye_col = P.FIRE_YELLOW if spec.flaming_skull else (P.GOLD_HI if spec.chameleon else P.INK)

        if abs(vx) > 0.85:
            # Pure Side Profile (1 visible profile eye!)
            ex = cx + vx * 4.6
            if blink and not spec.flaming_skull:
                fg.stroke_polyline([(ex - 1.6, eye_y), (ex + 1.6, eye_y)], color=P.INK, width=1.5)
            elif spec.sunglasses:
                fg.cel_ellipse(ex, eye_y, 2.8, 2.6, fill=P.INK, outline=P.GOLD, stroke=1.2)
            else:
                fg.cel_ellipse(ex, eye_y, 1.9, 2.2, fill=eye_col, stroke=0.9)
        else:
            # Front or 3/4 Diagonal View (2 eyes shifted by `face_shift_x`!)
            for side_sign in (-1.0, 1.0):
                ex = cx + face_shift_x + side_sign * 3.1
                if blink and not spec.flaming_skull:
                    fg.stroke_polyline([(ex - 1.5, eye_y), (ex + 1.5, eye_y)], color=P.INK, width=1.5)
                elif spec.sunglasses:
                    fg.cel_ellipse(ex, eye_y, 2.7, 2.5, fill=P.INK, outline=P.GOLD, stroke=1.2)
                else:
                    fg.cel_ellipse(ex, eye_y, 1.8, 2.2, fill=eye_col, stroke=0.9)
                    if eye_col == P.INK:
                        fg.cel_ellipse(ex - 0.5, eye_y - 0.6, 0.65, 0.65, fill=P.WHITE, outline=None, stroke=0)
    else:
        # Back-of-head hair / skull sutures / bandana tie for `up`, `upLeft`, `upRight`!
        if not spec.flaming_skull and not spec.chameleon:
            fg.cel_round_rect(cx - 7.5, 18.0 + bob, cx + 7.5, 25.5 + bob, 3.0, fill=P.WOOD_DEEP, outline=P.INK, stroke=1.3)

    # Distinctive Hats (`sombrero` vs cowboy/sheriff hat)
    brim_rx = 19.2 if spec.sombrero else 15.2
    crown_top = 5.5 if not spec.sombrero else 4.8
    fg.cel_poly(
        [(cx - 9.5, 15.2 + bob), (cx - 6.8, crown_top + bob), (cx, crown_top + 1.8 + bob), (cx + 6.8, crown_top + bob), (cx + 9.5, 15.2 + bob)],
        fill=spec.hat_crown,
        shade=P.INK,
        stroke=1.9,
    )
    fg.stroke_polyline([(cx - 8.8, 14.4 + bob), (cx + 8.8, 14.4 + bob)], color=spec.hat_band, width=2.0)
    fg.cel_ellipse(cx, 15.8 + bob, brim_rx, 3.8, fill=spec.hat_brim, shade=P.INK, stroke=1.9)
    if spec.sombrero:
        for dx_dot in (-12, -6, 0, 6, 12):
            fg.cel_ellipse(cx + dx_dot, 15.8 + bob, 1.1, 1.1, fill=P.GOLD, outline=None, stroke=0)

    # --- 4. Front Weapon Arm (drawn behind head/torso on pure UP view, in front otherwise) ---
    front_arm_x = cx + (7.5 if vx >= 0 else -7.5) + vx * 3.5
    front_arm_y = 35.5 + bob + vy * 2.2 + arm_swing * 0.25
    if vy >= -0.75:
        fg.cel_capsule(cx + (5.5 if vx >= 0 else -5.5), 33.0 + bob, front_arm_x, front_arm_y, 3.0, fill=spec.shirt, shade=spec.shirt_shade, stroke=1.7)
        fg.cel_ellipse(front_arm_x, front_arm_y, 2.5, 2.4, fill=spec.skin, stroke=1.4)
        _draw_weapon_prop(fg, spec.weapon_kind, front_arm_x, front_arm_y, vx, vy, frame)

    c.composite(fg, outline_1x=1.5)
    return c.finalize()


def generate_all_8dir_hero_sheets(chars_dir: Path) -> None:
    chars_dir.mkdir(parents=True, exist_ok=True)
    for spec in HERO_SPECS:
        sheet = Image.new("RGBA", (512, 512), P.TRANSPARENT)
        for row_dir in range(8):
            for col_frame in range(8):
                tile = _render_hero_frame(spec, row_dir, col_frame)
                sheet.paste(tile, (col_frame * 64, row_dir * 64))
        out_file = chars_dir / f"{spec.hero_id}_sheet.png"
        save_png(sheet, out_file)
        print(f"[8DirSheets] Generated {out_file.name} (512x512 RGBA, 8 dirs x 8 frames)")


def generate_new_character_weapon_assets(weapons_root: Path) -> None:
    icons_dir = weapons_root / "icons"
    proj_dir = weapons_root / "projectiles"
    icons_dir.mkdir(parents=True, exist_ok=True)
    proj_dir.mkdir(parents=True, exist_ok=True)

    # 1. Icon: Doble Revólver (`doble_revolver.png` 64x64)
    c = CartoonCanvas(64, 64, scale=4)
    fg = c.new_layer()
    fg.cel_ellipse(32, 32, 25, 25, fill=P.ROYAL_BLUE, shade=P.ROYAL_BLUE_DARK, hi=P.ROYAL_BLUE_HI, stroke=2.4)
    fg.cel_capsule(14, 24, 46, 18, 4.2, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.WHITE, stroke=2.0)
    fg.cel_capsule(14, 24, 18, 36, 3.8, fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=1.8)
    fg.cel_capsule(50, 38, 18, 44, 4.2, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.0)
    fg.cel_capsule(50, 38, 46, 50, 3.8, fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=1.8)
    c.composite(fg, outline_1x=1.6)
    save_png(c.finalize(), icons_dir / "doble_revolver.png")

    # 2. Icon: Lengüetazo Rápido (`lenguetazo_rapido.png` 64x64)
    c = CartoonCanvas(64, 64, scale=4)
    fg = c.new_layer()
    fg.cel_ellipse(32, 32, 25, 25, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.4)
    fg.stroke_polyline([(14, 46), (26, 26), (42, 34), (50, 16)], color=P.INK, width=8.5)
    fg.stroke_polyline([(14, 46), (26, 26), (42, 34), (50, 16)], color=(255, 108, 156, 255), width=5.0)
    fg.cel_ellipse(50, 16, 6.5, 6.5, fill=(255, 148, 184, 255), shade=(214, 62, 112, 255), stroke=1.8)
    c.composite(fg, outline_1x=1.6)
    save_png(c.finalize(), icons_dir / "lenguetazo_rapido.png")

    # 3. Icon: Estuche Lanzacohetes (`estuche_lanzacohetes.png` 64x64)
    c = CartoonCanvas(64, 64, scale=4)
    fg = c.new_layer()
    fg.cel_ellipse(32, 32, 25, 25, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.4)
    fg.cel_round_rect(12, 26, 44, 46, 7.0, fill=P.IRON_DARK, shade=P.INK, hi=P.IRON_HI, stroke=2.0)
    fg.cel_capsule(36, 28, 52, 16, 5.0, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.WHITE, stroke=1.8)
    fg.cel_poly(star_polygon(52, 15, 6, 9, 4), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=1.4)
    c.composite(fg, outline_1x=1.6)
    save_png(c.finalize(), icons_dir / "estuche_lanzacohetes.png")

    # 4. Icon: Cadena de Fuego (`cadena_de_fuego.png` 64x64)
    c = CartoonCanvas(64, 64, scale=4)
    fg = c.new_layer()
    fg.cel_ellipse(32, 32, 25, 25, fill=P.VIOLET_DARK, shade=P.INK, hi=P.VIOLET, stroke=2.4)
    for lx, ly in [(18, 44), (27, 36), (36, 28), (45, 20)]:
        fg.cel_ellipse(lx, ly, 7.2, 4.6, fill=P.FIRE_YELLOW, shade=P.FIRE_RED, hi=P.WHITE, stroke=2.0)
    c.composite(fg, outline_1x=1.6)
    save_png(c.finalize(), icons_dir / "cadena_de_fuego.png")

    # 5. Projectile: Rocket Warhead (`rocket_warhead.png` 48x24)
    c = CartoonCanvas(48, 24, scale=4)
    fg = c.new_layer()
    fg.cel_poly([(4, 12), (14, 5), (14, 19)], fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=1.6)
    fg.cel_capsule(14, 12, 38, 12, 5.2, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.WHITE, stroke=1.8)
    fg.cel_poly([(34, 6.5), (45, 12), (34, 17.5)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=1.8)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), proj_dir / "rocket_warhead.png")

    print("[8DirSheets] Generated 4 new weapon icons & rocket_warhead.png")


def main() -> None:
    project_root = TOOLS_DIR.parent
    images_root = project_root / "assets" / "images"
    generate_all_8dir_hero_sheets(images_root / "characters")
    generate_new_character_weapon_assets(images_root / "weapons")


if __name__ == "__main__":
    main()
