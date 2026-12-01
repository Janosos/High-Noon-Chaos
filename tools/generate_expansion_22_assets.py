#!/usr/bin/env python3
"""Expansion 22 Asset Generator for High Noon Chaos (Cartoon 2D Wild West).

Generates 83 Truecolor RGBA PNGs (`colorType == 6`) with 4x supersampled
anti-aliased cel-shading and `#1A0F0A` ink outlines:
1. Vintage Wild West Casino Slot Machine UI (4 PNGs in `assets/images/ui/`)
2. Rarity Wanted Poster Card Frames (4 PNGs in `assets/images/ui/`)
3. Expansion 22 Character Portraits (`512x512` 1:1 in `assets/images/ui/portraits/new_portraits/`)
4. Expansion 22 8-Directional Character Sheets (`512x512` = 8x8 `64x64` in `assets/images/characters/`)
5. Expansion 22 Starter Weapon Icons (`64x64` in `assets/images/weapons/icons/`)
6. Expansion 9 Pooled Projectiles & Summons (in `assets/images/weapons/projectiles/`)

Strictly preserves the 7 curated classic portraits (`arturo.png`, `comisario.png`,
`tiposinapodo.png`, `yango.png`, `gringo.png`, `mariachi.png`, `jinete.png`).
"""

from __future__ import annotations

import math
import sys
from dataclasses import dataclass
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from _art_core import (  # noqa: E402
    CartoonCanvas,
    P,
    Point,
    RGBA,
    apply_silhouette_ink,
    downscale_supersampled,
    lerp_color,
    load_western_font,
    normalize_transparent_zero,
    star_polygon,
    with_alpha,
)

# Strictly protected classic curated portraits (NEVER overwrite!)
PROTECTED_PORTRAIT_NAMES: frozenset[str] = frozenset(
    {
        "arturo.png",
        "comisario.png",
        "tiposinapodo.png",
        "yango.png",
        "gringo.png",
        "mariachi.png",
        "jinete.png",
    }
)


class EP:
    """Extended Cartoon 2D palette accents coherent with `P`."""

    # Mexican Pink (Cormano Rosa & Neon Hoverboard)
    PINK_HI: RGBA = (255, 152, 206, 255)
    PINK: RGBA = (238, 56, 142, 255)
    PINK_DARK: RGBA = (162, 24, 92, 255)

    # Ginger / Fiery Redhead & Mustache
    GINGER_HI: RGBA = (255, 168, 86, 255)
    GINGER: RGBA = (232, 98, 28, 255)
    GINGER_DARK: RGBA = (158, 52, 14, 255)

    # Blond Hair & Straw Hat
    BLOND_HI: RGBA = (255, 244, 168, 255)
    BLOND: RGBA = (242, 202, 78, 255)
    BLOND_DARK: RGBA = (188, 142, 36, 255)

    # Dark-Green Galactic Hair (Espike)
    SPIKE_GREEN_HI: RGBA = (98, 148, 110, 255)
    SPIKE_GREEN: RGBA = (48, 84, 58, 255)
    SPIKE_GREEN_DARK: RGBA = (26, 48, 32, 255)

    # Cryptid Chupacabras Scales
    CRYPTID_HI: RGBA = (152, 182, 132, 255)
    CRYPTID: RGBA = (94, 122, 82, 255)
    CRYPTID_DARK: RGBA = (54, 74, 48, 255)

    # Pale Gambler Skin (Doc Feriado)
    PALE_SKIN_HI: RGBA = (255, 238, 224, 255)
    PALE_SKIN: RGBA = (242, 210, 188, 255)
    PALE_SKIN_DARK: RGBA = (198, 158, 134, 255)

    # Revolutionary Khaki (Don Centauro) & Dusty Grey (Gallo Tuerto)
    KHAKI_HI: RGBA = (218, 198, 150, 255)
    KHAKI: RGBA = (176, 152, 102, 255)
    KHAKI_DARK: RGBA = (124, 104, 64, 255)

    DUSTER_HI: RGBA = (172, 168, 162, 255)
    DUSTER: RGBA = (122, 118, 112, 255)
    DUSTER_DARK: RGBA = (76, 72, 68, 255)

    # Rarity Glows & Spectral / Plasma Accents
    RARE_GLOW: RGBA = (56, 178, 255, 255)
    RARE_BLUE: RGBA = (32, 124, 228, 255)
    EPIC_GLOW: RGBA = (224, 78, 255, 255)
    NEON_CYAN: RGBA = (72, 248, 255, 255)
    SPECTRAL_VIOLET: RGBA = (168, 102, 255, 255)


def save_rgba_png(img: Image.Image, out_path: Path) -> None:
    """Write a guaranteed Truecolor RGBA (`colorType == 6`) PNG with safety checks."""
    if (
        out_path.parent.name == "new_portraits"
        and out_path.name in PROTECTED_PORTRAIT_NAMES
    ):
        raise RuntimeError(f"Refusing to overwrite protected portrait: {out_path}")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    clean = normalize_transparent_zero(img).convert("RGBA")
    clean.save(out_path, format="PNG", optimize=True)


# ===========================================================================
# 1. VINTAGE WILD WEST CASINO SLOT MACHINE UI (`assets/images/ui/`)
# ===========================================================================


def _draw_reel_symbol(c: CartoonCanvas, symbol_idx: int) -> None:
    """Render one of the 5 64x64 slot reel icons on `c`."""
    fg = c.new_layer()
    if symbol_idx == 0:
        # Cell 0: Golden Sheriff Star (`sheriffStar`)
        c.cel_ellipse(32, 32, 25, 25, fill=with_alpha(P.GOLD_HI, 70), outline=None, stroke=0)
        fg.draw_sheriff_star(
            32, 33, r_outer=23.5, r_inner=11.0, points=6,
            fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.3, ball_tips=True,
        )
        sp = star_polygon(17, 16, 4, 6.5, 1.8, 0)
        fg.cel_poly(sp, fill=P.WHITE, outline=P.INK, stroke=1.1)
    elif symbol_idx == 1:
        # Cell 1: Lucky Horseshoe (`horseshoe`)
        pts_o: list[Point] = []
        pts_i: list[Point] = []
        for deg in range(-35, 216, 12):
            rad = math.radians(deg)
            pts_o.append((32 + math.cos(rad) * 21, 31 + math.sin(rad) * 22))
            pts_i.append((32 + math.cos(rad) * 12, 31 + math.sin(rad) * 13))
        fg.cel_poly(pts_o + list(reversed(pts_i)), fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.4)
        fg.cel_round_rect(13, 14, 24, 21, 2.0, fill=P.BRONZE_HI, shade=P.BRONZE, stroke=1.8)
        fg.cel_round_rect(40, 14, 51, 21, 2.0, fill=P.BRONZE_HI, shade=P.BRONZE, stroke=1.8)
        for deg in (22, 62, 118, 158):
            rad = math.radians(deg)
            fg.cel_ellipse(32 + math.cos(rad) * 16.5, 31 + math.sin(rad) * 17.5, 1.6, 1.6, fill=P.INK, outline=None, stroke=0)
        for dx, dy in [(-4, -3), (4, -3), (-4, 3), (4, 3)]:
            fg.cel_ellipse(32 + dx, 27 + dy, 4.3, 3.9, fill=P.CACTUS_HI, shade=P.CACTUS, stroke=1.4)
    elif symbol_idx == 2:
        # Cell 2: Classic Cowboy Hat (`cowboyHat`)
        fg.cel_poly(
            [(16, 36), (21, 14), (32, 19), (43, 13), (49, 35)],
            fill=P.WOOD_LIGHT, shade=P.WOOD_MID, hi=P.WOOD_HI, stroke=2.3,
        )
        fg.cel_poly([(17, 32), (48, 31), (48, 36), (16, 37)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=1.8)
        fg.cel_round_rect(29, 31, 36, 36.5, 1.2, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.3)
        fg.cel_poly(
            [(5, 37), (20, 33), (46, 32), (59, 35), (53, 44), (32, 47), (11, 45)],
            fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=2.4,
        )
    elif symbol_idx == 3:
        # Cell 3: Outlaw Skull (`skull`)
        fg.cel_capsule(12, 49, 52, 33, 3.6, fill=P.BONE_DARK, shade=P.WOOD_MID, stroke=1.8)
        fg.cel_capsule(12, 33, 52, 49, 3.6, fill=P.BONE_DARK, shade=P.WOOD_MID, stroke=1.8)
        fg.cel_round_rect(21, 36, 43, 52, 5.0, fill=P.BONE, shade=P.BONE_DARK, stroke=2.2)
        for tx in (27, 32, 37):
            fg.stroke_polyline([(tx, 42), (tx, 51)], color=P.INK, width=1.6)
        fg.cel_ellipse(32, 28, 16.5, 14.5, fill=P.BONE, shade=P.BONE_DARK, hi=P.BONE_HI, stroke=2.4)
        # Red outlaw headband across brow
        fg.cel_poly([(16, 19), (48, 18), (47, 24), (17, 25)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=1.8)
        fg.cel_ellipse(25.5, 31, 4.5, 4.2, fill=P.INK, stroke=1.1)
        fg.cel_ellipse(38.5, 31, 4.5, 4.2, fill=P.INK, stroke=1.1)
        fg.cel_ellipse(25.5, 31, 1.9, 1.9, fill=P.CRIMSON_HI, outline=None, stroke=0)
        fg.cel_ellipse(38.5, 31, 1.9, 1.9, fill=P.CRIMSON_HI, outline=None, stroke=0)
        fg.cel_poly([(30, 36), (34, 36), (32, 41)], fill=P.INK, stroke=1.0)
    else:
        # Cell 4: Sparkling Saloon Diamond (`diamond`)
        c.cel_ellipse(32, 32, 25, 25, fill=with_alpha(P.TURQUOISE_HI, 70), outline=None, stroke=0)
        gem_outer = [(19, 15), (45, 15), (56, 28), (32, 54), (8, 28)]
        fg.cel_poly(gem_outer, fill=P.TURQUOISE, shade=P.ROYAL_BLUE, hi=P.TURQUOISE_HI, stroke=2.5)
        fg.cel_poly([(21, 17), (43, 17), (48, 27), (16, 27)], fill=P.TURQUOISE_HI, hi=P.WHITE, outline=P.INK, stroke=1.6)
        fg.stroke_polyline([(16, 27), (32, 52), (48, 27)], color=P.INK, width=1.6)
        fg.stroke_polyline([(26, 17), (23, 27), (32, 52)], color=P.WHITE, width=1.4)
        fg.stroke_polyline([(38, 17), (41, 27), (32, 52)], color=P.ROYAL_BLUE_HI, width=1.4)
        for sx, sy, sr in [(14, 13, 5.5), (52, 16, 4.8), (49, 46, 4.2)]:
            fg.cel_poly(star_polygon(sx, sy, 4, sr, sr * 0.28, 0), fill=P.WHITE, outline=P.INK, stroke=1.0)

    c.composite(fg, outline_1x=1.5)


def generate_slot_machine_ui(ui_dir: Path) -> None:
    """Generate the 4 Vintage Wild West Casino Slot Machine UI PNGs."""
    ui_dir.mkdir(parents=True, exist_ok=True)

    # 1. `slot_reels_sheet.png` (320x64 RGBA = 5 cells of 64x64)
    reels_sheet = Image.new("RGBA", (320, 64), P.TRANSPARENT)
    for idx in range(5):
        cell = CartoonCanvas(64, 64, scale=4)
        _draw_reel_symbol(cell, idx)
        reels_sheet.paste(cell.finalize(), (idx * 64, 0))
    save_rgba_png(reels_sheet, ui_dir / "slot_reels_sheet.png")

    # 2. `icon_casino_token.png` (64x64 RGBA)
    tc = CartoonCanvas(64, 64, scale=4)
    tfg = tc.new_layer()
    tfg.cel_ellipse(32, 34, 26, 26, fill=P.INK, outline=P.INK, stroke=2.0)
    tfg.cel_ellipse(32, 32, 26, 26, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.6)
    # Classic 8 casino chip edge stripes in gold/ivory
    for deg in range(0, 360, 45):
        rad = math.radians(deg)
        x0 = 32 + math.cos(rad) * 19.5
        y0 = 32 + math.sin(rad) * 19.5
        x1 = 32 + math.cos(rad) * 24.8
        y1 = 32 + math.sin(rad) * 24.8
        tfg.cel_capsule(x0, y0, x1, y1, 2.8, fill=P.GOLD_HI, shade=P.GOLD, stroke=1.3)
    tfg.cel_ellipse(32, 32, 18.5, 18.5, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.2)
    tfg.cel_ellipse(32, 32, 14.5, 14.5, fill=P.CRIMSON_DARK, shade=P.INK, hi=P.CRIMSON, stroke=1.6)
    tfg.draw_sheriff_star(
        32, 32, r_outer=11.0, r_inner=5.0, points=5,
        fill=P.GOLD_HI, shade=P.GOLD, hi=P.WHITE, stroke=1.5, ball_tips=False,
    )
    tfg.cel_poly(star_polygon(18, 17, 4, 5.5, 1.5, 0), fill=P.WHITE, outline=P.INK, stroke=1.0)
    tc.composite(tfg, outline_1x=1.4)
    save_rgba_png(tc.finalize(), ui_dir / "icon_casino_token.png")

    # 3. `slot_lever_ball.png` (96x256 RGBA)
    lc = CartoonCanvas(96, 256, scale=4)
    lfg = lc.new_layer()
    # Heavy brass side-mount bracket at lower-left
    lfg.cel_round_rect(6, 172, 42, 238, 9, fill=P.BRONZE, shade=P.BRONZE_DARK, hi=P.GOLD_HI, stroke=2.8)
    for ry in (184, 205, 226):
        lfg.cel_ellipse(16, ry, 3.8, 3.8, fill=P.GOLD_HI, shade=P.GOLD_DARK, stroke=1.4)
    # Mechanical pivot drum + ratchet teeth
    lfg.cel_ellipse(36, 205, 18, 22, fill=P.IRON, shade=P.IRON_DARK, hi=P.IRON_HI, stroke=2.8)
    lfg.cel_ellipse(36, 205, 10, 12, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.2)
    # Curved forged-steel lever arm rising to ball handle
    lfg.cel_capsule(38, 202, 56, 122, 6.8, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.STEEL_HI, stroke=2.6)
    lfg.cel_capsule(56, 122, 54, 54, 6.2, fill=P.STEEL_HI, shade=P.STEEL, hi=P.WHITE, stroke=2.6)
    # Brass collar ring under red ball
    lfg.cel_round_rect(42, 68, 66, 80, 4.0, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.2)
    # Glossy crimson-red ball handle + cartoon specular highlight
    lfg.cel_ellipse(54, 42, 28, 28, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=3.0)
    lfg.cel_ellipse(43, 30, 9.5, 6.5, fill=P.WHITE, outline=None, stroke=0)
    lfg.cel_ellipse(36, 40, 3.2, 3.2, fill=P.WHITE, outline=None, stroke=0)
    lc.composite(lfg, outline_1x=1.5)
    save_rgba_png(lc.finalize(), ui_dir / "slot_lever_ball.png")

    # 4. `slot_machine_cabinet.png` (640x560 RGBA)
    cc = CartoonCanvas(640, 560, scale=4)
    cfg = cc.new_layer()

    # Hard drop shadow under cabinet base & body
    cfg.cel_round_rect(46, 134, 594, 546, 24, fill=P.INK, outline=P.INK, stroke=2.0)

    # Ornate golden top arch marquee (crowned semicircular saloon crest)
    cfg.cel_ellipse(320, 148, 236, 122, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.8)
    cfg.cel_ellipse(320, 148, 210, 98, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=3.0)
    cfg.cel_ellipse(320, 150, 184, 76, fill=P.WOOD_DEEP, shade=P.INK, hi=P.WOOD_DARK, stroke=2.4)

    # Marquee header typography & crowning Sheriff Star
    cfg.draw_sheriff_star(
        320, 34, r_outer=24, r_inner=11, points=6,
        fill=P.GOLD_HI, shade=P.GOLD_DARK, hi=P.WHITE, stroke=2.4, ball_tips=True,
    )
    font_marquee = load_western_font(4 * 34, serif=True)
    cfg.outlined_text(
        320, 98, "GRAN SALOON",
        font=font_marquee, fill=P.GOLD_HI, stroke_px_4x=12, extrude_px_4x=10, shade_fill=P.GOLD,
    )

    # Main Weathered Saloon Wood Cabinet Body
    cfg.cel_round_rect(
        52, 126, 588, 532, 22,
        fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=3.8,
    )
    # Inner recessed dark-wood face panel
    cfg.cel_round_rect(
        74, 146, 566, 508, 16,
        fill=P.WOOD_DARK, shade=P.WOOD_DEEP, hi=P.WOOD_LIGHT, stroke=2.8,
    )
    # Wood plank seams & grain lines on side pillars
    for py in (196, 266, 336, 406, 468):
        cfg.stroke_polyline([(56, py), (74, py)], color=P.INK, width=2.0)
        cfg.stroke_polyline([(566, py), (584, py)], color=P.INK, width=2.0)

    # Rusted Brass Corner Plates & Side Trim Straps with Rivets
    for bx0, by0, bx1, by1 in [
        (52, 126, 108, 174),
        (532, 126, 588, 174),
        (52, 484, 108, 532),
        (532, 484, 588, 532),
    ]:
        cfg.cel_round_rect(bx0, by0, bx1, by1, 10, fill=P.BRONZE, shade=P.BRONZE_DARK, hi=P.BRONZE_HI, stroke=2.6)
    for rx, ry in [
        (68, 142), (92, 142), (68, 162),
        (572, 142), (548, 142), (572, 162),
        (68, 500), (92, 516), (68, 516),
        (572, 500), (548, 516), (572, 516),
        (64, 230), (64, 305), (64, 380),
        (576, 230), (576, 305), (576, 380),
    ]:
        cfg.cel_ellipse(rx, ry, 4.8, 4.8, fill=P.BRONZE_HI, shade=P.BRONZE_DARK, stroke=1.6)

    # Warm Glowing Marquee Bulbs around Top Arch & Side Rails
    bulb_positions: list[Point] = []
    for deg in range(195, 346, 15):
        rad = math.radians(deg)
        bulb_positions.append((320 + math.cos(rad) * 223, 148 + math.sin(rad) * 110))
    for by_b in (195, 250, 305, 360):
        bulb_positions.append((84, by_b))
        bulb_positions.append((556, by_b))

    for bx_b, by_b in bulb_positions:
        cc.draw.ellipse(
            [cc.s(bx_b - 11), cc.s(by_b - 11), cc.s(bx_b + 11), cc.s(by_b + 11)],
            fill=with_alpha(P.FIRE_YELLOW, 90),
        )
        cfg.cel_ellipse(bx_b, by_b, 6.2, 6.2, fill=P.FIRE_YELLOW, shade=P.GOLD, hi=P.WHITE, stroke=1.6)

    # Ornate Brass Bezel Housing the 3 Recessed Reel Windows (`y = 166..390`)
    cfg.cel_round_rect(
        98, 166, 542, 390, 16,
        fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.2,
    )
    cfg.cel_round_rect(
        108, 176, 532, 380, 12,
        fill=P.IRON_DARK, shade=P.INK, stroke=2.4,
    )

    # 3 Recessed Cylindrical Reel Drum Windows (`x = 118..246`, `256..384`, `394..522`)
    reel_x_ranges = [(118, 246), (256, 384), (394, 522)]
    for rx0, rx1 in reel_x_ranges:
        cfg.cel_round_rect(
            rx0, 184, rx1, 372, 10,
            fill=P.PARCHMENT_HI, shade=P.PARCHMENT_MID, hi=P.WHITE, stroke=2.6,
        )
        # Top & bottom curved drum depth shadows inside reel window
        cfg.cel_round_rect(rx0 + 3, 186, rx1 - 3, 214, 6, fill=with_alpha(P.WOOD_DARK, 95), outline=None, stroke=0)
        cfg.cel_round_rect(rx0 + 3, 344, rx1 - 3, 370, 6, fill=with_alpha(P.WOOD_DARK, 110), outline=None, stroke=0)
        # Subtle center payline guide across window
        cfg.stroke_polyline([(rx0 + 6, 278), (rx1 - 6, 278)], color=with_alpha(P.CRIMSON, 110), width=1.6)

    # Crimson Payline Pointer Arrows on Left & Right of Reel Bezel
    cfg.cel_poly([(92, 266), (116, 278), (92, 290)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.2)
    cfg.cel_poly([(548, 266), (524, 278), (548, 290)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.2)

    # Middle Brass Plaque / Jackpot Trim (`y = 400..438`)
    cfg.cel_round_rect(140, 400, 500, 436, 9, fill=P.CRIMSON_DARK, shade=P.INK, hi=P.CRIMSON, stroke=2.4)
    font_sub = load_western_font(4 * 18, serif=True)
    cfg.outlined_text(320, 418, "PREMIO MAYOR", font=font_sub, fill=P.GOLD_HI, stroke_px_4x=8, extrude_px_4x=5)
    for sx_pm in (176.0, 464.0):
        cfg.draw_sheriff_star(
            sx_pm, 418, r_outer=9.5, r_inner=4.4, points=5,
            fill=P.GOLD_HI, shade=P.GOLD, hi=P.WHITE, stroke=1.4, ball_tips=False,
        )

    # Bottom Cast-Iron & Brass Coin Chute + Catch Tray (`y = 446..526`)
    cfg.cel_poly(
        [(168, 448), (472, 448), (502, 520), (138, 520)],
        fill=P.IRON, shade=P.IRON_DARK, hi=P.IRON_HI, stroke=3.0,
    )
    cfg.cel_round_rect(220, 452, 420, 478, 6, fill=P.INK, outline=P.BRONZE, stroke=2.2)
    cfg.cel_round_rect(156, 484, 484, 518, 8, fill=P.IRON_DARK, shade=P.INK, hi=P.STEEL_DARK, stroke=2.4)
    # Gleaming gold coins resting inside catch tray
    for cx_coin, cy_coin in [(250, 503), (286, 505), (324, 502), (362, 505), (394, 503)]:
        cfg.cel_ellipse(cx_coin, cy_coin, 13, 6.5, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.6)

    # Stepped Wooden Plinth Base
    cfg.cel_round_rect(36, 516, 604, 544, 10, fill=P.WOOD_DARK, shade=P.WOOD_DEEP, hi=P.WOOD_MID, stroke=3.4)

    cc.composite(cfg, outline_1x=1.2)
    save_rgba_png(cc.finalize(), ui_dir / "slot_machine_cabinet.png")
    print("[SlotMachineUI] Generated cabinet, lever, reels sheet & casino token.")


# ===========================================================================
# 2. 4 RARITY WANTED POSTER CARD FRAMES (`assets/images/ui/`, `360x480` RGBA)
# ===========================================================================


def _generate_single_wanted_rarity_frame(rarity: str, out_path: Path) -> None:
    c = CartoonCanvas(360, 480, scale=4)

    # 1. Outer Rarity Rim Glow (drawn behind `fg` so translucent glow stays soft!)
    if rarity == "rare":
        for pad, alpha in [(2, 48), (7, 95), (12, 150)]:
            c.draw.rounded_rectangle(
                [c.s(6 + pad), c.s(6 + pad), c.s(354 - pad), c.s(474 - pad)],
                radius=c.s(22),
                fill=with_alpha(EP.RARE_GLOW, alpha),
            )
    elif rarity == "epic":
        for pad, alpha in [(2, 55), (7, 105), (12, 165)]:
            c.draw.rounded_rectangle(
                [c.s(5 + pad), c.s(5 + pad), c.s(355 - pad), c.s(475 - pad)],
                radius=c.s(24),
                fill=with_alpha(EP.EPIC_GLOW, alpha),
            )
    elif rarity == "legendary":
        for pad, col, alpha in [
            (1, P.FIRE_ORANGE, 65),
            (6, P.FIRE_YELLOW, 115),
            (11, P.GOLD_HI, 175),
        ]:
            c.draw.rounded_rectangle(
                [c.s(4 + pad), c.s(4 + pad), c.s(356 - pad), c.s(476 - pad)],
                radius=c.s(24),
                fill=with_alpha(col, alpha),
            )

    fg = c.new_layer()

    if rarity == "legendary":
        # Cartoon flame tongues licking out from the border!
        flame_tongues = [
            [(14, 120), (2, 92), (18, 98), (8, 68), (26, 86)],
            [(346, 120), (358, 92), (342, 98), (352, 68), (334, 86)],
            [(14, 370), (2, 340), (18, 348), (6, 318), (26, 336)],
            [(346, 370), (358, 340), (342, 348), (354, 318), (334, 336)],
            [(95, 22), (112, 3), (126, 18), (144, 2), (156, 20)],
            [(265, 22), (248, 3), (234, 18), (216, 2), (204, 20)],
        ]
        for fpts in flame_tongues:
            fg.cel_poly(fpts, fill=P.FIRE_ORANGE, shade=P.FIRE_RED, hi=P.FIRE_YELLOW, stroke=2.0)

    # 2. Outer Card Frame Silhouette & Material
    if rarity == "common":
        # Classic weathered wood plank frame + aged torn parchment
        fg.cel_round_rect(16, 16, 344, 464, 16, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=3.4)
        poster_pts = [
            (28, 28), (104, 25), (112, 32), (120, 25), (332, 28),
            (335, 195), (328, 204), (335, 212), (332, 452),
            (254, 454), (246, 447), (238, 454), (28, 452),
            (25, 310), (32, 302), (25, 294),
        ]
        fg.cel_poly(poster_pts, fill=P.PARCHMENT, shade=P.PARCHMENT_MID, hi=P.PARCHMENT_HI, stroke=2.6)
        hdr_fill, hdr_shade, hdr_hi = P.WOOD_DARK, P.WOOD_DEEP, P.WOOD_MID
        hdr_txt_fill, hdr_txt_shade = P.PARCHMENT_HI, P.SAND_LIGHT
        win_fill, win_shade, win_hi = P.PARCHMENT_MID, P.PARCHMENT_DARK, P.PARCHMENT_HI
        for rx, ry in [(32, 32), (328, 32), (32, 448), (328, 448)]:
            fg.cel_ellipse(rx, ry, 5.2, 5.2, fill=P.IRON_HI, shade=P.IRON_DARK, stroke=1.8)
    elif rarity == "rare":
        # Brushed silver metallic frame with rivets & electric-blue trim
        fg.cel_round_rect(15, 15, 345, 465, 18, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.STEEL_HI, stroke=3.4)
        fg.cel_round_rect(25, 25, 335, 455, 13, fill=EP.RARE_BLUE, shade=P.ROYAL_BLUE_DARK, hi=EP.RARE_GLOW, stroke=2.4)
        fg.cel_round_rect(31, 31, 329, 449, 10, fill=P.PARCHMENT_HI, shade=P.PARCHMENT, stroke=2.2)
        hdr_fill, hdr_shade, hdr_hi = P.ROYAL_BLUE, P.ROYAL_BLUE_DARK, EP.RARE_GLOW
        hdr_txt_fill, hdr_txt_shade = P.WHITE, P.TURQUOISE_HI
        win_fill, win_shade, win_hi = P.STEEL_HI, P.STEEL, P.WHITE
        for rx, ry in [
            (24, 24), (336, 24), (24, 456), (336, 456),
            (22, 160), (338, 160), (22, 320), (338, 320),
        ]:
            fg.cel_ellipse(rx, ry, 5.0, 5.0, fill=P.WHITE, shade=P.STEEL_DARK, stroke=1.8)
    elif rarity == "epic":
        # Ornate saloon filigree gold + royal purple/magenta frame
        fg.cel_round_rect(15, 15, 345, 465, 18, fill=P.VIOLET, shade=P.VIOLET_DARK, hi=EP.EPIC_GLOW, stroke=3.5)
        fg.cel_round_rect(24, 24, 336, 456, 14, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.4)
        fg.cel_round_rect(31, 31, 329, 449, 10, fill=P.PARCHMENT_HI, shade=P.PARCHMENT_MID, stroke=2.2)
        hdr_fill, hdr_shade, hdr_hi = P.VIOLET_DARK, P.INK, P.VIOLET
        hdr_txt_fill, hdr_txt_shade = P.GOLD_HI, EP.EPIC_GLOW
        win_fill, win_shade, win_hi = P.VIOLET, P.VIOLET_DARK, P.VIOLET_HI
        # Baroque filigree corner flourishes + magenta gems
        for cx_f, cy_f in [(28, 28), (332, 28), (28, 452), (332, 452)]:
            gem = [(cx_f, cy_f - 10), (cx_f + 10, cy_f), (cx_f, cy_f + 10), (cx_f - 10, cy_f)]
            fg.cel_poly(gem, fill=EP.EPIC_GLOW, shade=P.VIOLET_DARK, hi=P.WHITE, stroke=2.0)
    else:
        # Solid Gold Legendary Frame crowned with Sheriff Stars!
        fg.cel_round_rect(15, 16, 345, 465, 18, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.6)
        fg.cel_round_rect(25, 26, 335, 455, 13, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.FIRE_ORANGE, stroke=2.4)
        fg.cel_round_rect(31, 32, 329, 449, 10, fill=P.PARCHMENT_HI, shade=P.GOLD_HI, stroke=2.2)
        hdr_fill, hdr_shade, hdr_hi = P.CRIMSON, P.CRIMSON_DARK, P.FIRE_ORANGE
        hdr_txt_fill, hdr_txt_shade = P.GOLD_HI, P.GOLD
        win_fill, win_shade, win_hi = P.GOLD, P.GOLD_DARK, P.GOLD_HI
        for sx, sy, sr in [(30, 30, 12), (330, 30, 12), (30, 450, 12), (330, 450, 12)]:
            fg.draw_sheriff_star(sx, sy, r_outer=sr, r_inner=sr * 0.46, points=6, ball_tips=False, stroke=1.6)
        fg.draw_sheriff_star(180, 22, r_outer=17, r_inner=8, points=6, fill=P.GOLD_HI, shade=P.GOLD_DARK, hi=P.WHITE, stroke=2.0)

    # 3. Header Banner `"SE BUSCA"` (`42, 42, 318, 86`)
    fg.cel_round_rect(42, 42, 318, 86, 8, fill=hdr_fill, shade=hdr_shade, hi=hdr_hi, stroke=2.8)
    font_hdr = load_western_font(4 * 27, serif=True)
    fg.outlined_text(
        180, 64, "SE BUSCA",
        font=font_hdr, fill=hdr_txt_fill, stroke_px_4x=10, extrude_px_4x=8, shade_fill=hdr_txt_shade,
    )

    # 4. Portrait Window Bezel (`44, 98, 316, 336`)
    fg.cel_round_rect(44, 98, 316, 336, 10, fill=win_fill, shade=win_shade, hi=win_hi, stroke=2.8)
    fg.cel_round_rect(54, 108, 306, 326, 6, fill=P.SAND_HI, shade=P.PARCHMENT_MID, stroke=2.0)
    for cx_c, cy_c in [(54, 108), (306, 108), (54, 326), (306, 326)]:
        fg.cel_ellipse(cx_c, cy_c, 4.8, 4.8, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.5)

    # 5. Lower Info Scroll Box (`42, 350, 318, 438`)
    fg.cel_round_rect(42, 350, 318, 438, 8, fill=P.PARCHMENT_HI, shade=P.PARCHMENT_MID, stroke=2.2)
    fg.stroke_polyline([(64, 382), (296, 382)], color=with_alpha(P.WOOD_MID, 130), width=1.6)
    fg.stroke_polyline([(64, 412), (296, 412)], color=with_alpha(P.WOOD_MID, 130), width=1.6)

    c.composite(fg, outline_1x=0.6)
    save_rgba_png(c.finalize(), out_path)


def generate_rarity_wanted_frames(ui_dir: Path) -> None:
    ui_dir.mkdir(parents=True, exist_ok=True)
    for rarity, filename in [
        ("common", "wanted_frame_common.png"),
        ("rare", "wanted_frame_rare.png"),
        ("epic", "wanted_frame_epic.png"),
        ("legendary", "wanted_frame_legendary.png"),
    ]:
        _generate_single_wanted_rarity_frame(rarity, ui_dir / filename)
    print("[WantedFrames] Generated common, rare, epic & legendary frames (360x480 RGBA).")


# ===========================================================================
# 3. 22 UNIQUE 1:1 CHARACTER PORTRAITS (`512x512` RGBA in `new_portraits/`)
# ===========================================================================


def _create_western_portrait_base(
    sky_top: RGBA,
    sky_mid: RGBA,
    sky_bot: RGBA,
    *,
    night_stars: bool = False,
    sun_col: RGBA = P.GOLD_HI,
) -> tuple[CartoonCanvas, Image.Image]:
    """Create a 512x512 @ 4x card matching `arturo.png` & `mariachi.png`:
    - Outer rounded dark-wood border (`6..506`, transparent corners -> `colorType=6`)
    - Notched aged parchment mat (`20..492`)
    - Chamfered Sunset Desert Canyon scene (`44..468`) with saguaro cacti, red mesas,
      saloon porch, sun/moon halo & swirling dust clouds.
    Returns `(base_canvas, body_clip_mask_4x)` where `body_clip_mask_4x` clips the
    lower torso cleanly at `y = 468` while allowing hats & weapons to pop above `y = 44`!
    """
    c = CartoonCanvas(512, 512, scale=4)

    # 1. Outer Weathered Wood Card Frame (transparent outside rounded radius=24!)
    c.cel_round_rect(
        4, 4, 508, 508, 24,
        fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, outline=P.INK, stroke=4.2,
    )

    # 2. Inner Notched Aged Parchment Mat (matching `arturo.png` chipped border!)
    mat_pts = [
        (20, 28), (30, 18), (112, 18), (120, 26), (128, 18),
        (392, 18), (402, 27), (410, 18), (482, 18), (494, 30),
        (494, 152), (486, 162), (494, 170), (494, 368), (487, 376), (494, 384),
        (494, 482), (482, 494), (345, 494), (337, 486), (329, 494),
        (145, 494), (138, 487), (130, 494), (30, 494), (18, 482),
        (18, 336), (26, 328), (18, 320), (18, 122), (26, 114), (18, 106),
    ]
    c.cel_poly(
        mat_pts,
        fill=P.PARCHMENT, shade=P.PARCHMENT_MID, hi=P.PARCHMENT_HI,
        outline=P.INK, stroke=3.4, shade_offset=(-4.0, -5.0),
    )

    # 3. Chamfered Inner Canyon Window (`42..470` with 45-deg corner bevels)
    win_pts = [
        (60, 42), (452, 42), (470, 60),
        (470, 454), (454, 470), (58, 470),
        (42, 454), (42, 60),
    ]
    scene = CartoonCanvas(512, 512, scale=4)
    # Multi-stop canyon sky gradient inside `42..470`
    y0_4, y1_4 = scene.s(42), scene.s(470)
    x0_4, x1_4 = scene.s(42), scene.s(470)
    span = max(1, y1_4 - y0_4)
    for py in range(y0_4, y1_4):
        t = (py - y0_4) / span
        if t < 0.48:
            col = lerp_color(sky_top, sky_mid, t / 0.48)
        else:
            col = lerp_color(sky_mid, sky_bot, (t - 0.48) / 0.52)
        scene.draw.line([(x0_4, py), (x1_4, py)], fill=col)

    if night_stars:
        for sx, sy, sr in [
            (86, 78, 2.2), (138, 64, 1.8), (382, 72, 2.4), (432, 102, 1.8),
            (108, 126, 1.6), (348, 96, 2.0), (418, 62, 1.6), (72, 152, 2.0),
        ]:
            scene.cel_ellipse(sx, sy, sr, sr, fill=P.WHITE, outline=None, stroke=0)

    # Radiant Sun / Moon Halo behind character shoulders
    for r_halo, a_halo in [(135, 55), (98, 95), (68, 155)]:
        scene.draw.ellipse(
            [scene.s(256 - r_halo), scene.s(226 - r_halo), scene.s(256 + r_halo), scene.s(226 + r_halo)],
            fill=with_alpha(sun_col, a_halo),
        )

    # Cartoon clouds on left & right sky
    for cx_cl, cy_cl, rw_cl in [(105, 132, 44), (402, 118, 48)]:
        scene.cel_ellipse(cx_cl, cy_cl, rw_cl, 18, fill=with_alpha(P.PARCHMENT_HI, 215), outline=None, stroke=0)
        scene.cel_ellipse(cx_cl - 18, cy_cl + 6, 26, 14, fill=with_alpha(P.WHITE, 200), outline=None, stroke=0)
        scene.cel_ellipse(cx_cl + 20, cy_cl + 5, 24, 13, fill=with_alpha(P.PARCHMENT, 200), outline=None, stroke=0)

    # Distant Red Canyon Mesas (left & right)
    scene.cel_poly(
        [(40, 355), (56, 212), (108, 216), (132, 295), (168, 298), (186, 355)],
        fill=P.MESA_MID, shade=P.MESA_DARK, hi=P.MESA_HI, stroke=2.4,
    )
    scene.cel_poly(
        [(334, 355), (354, 256), (384, 256), (398, 220), (442, 222), (472, 355)],
        fill=P.MESA_LIGHT, shade=P.MESA_MID, hi=P.MESA_HI, stroke=2.4,
    )

    # Desert Floor & Drifting Dust Clouds
    scene.cel_poly([(40, 344), (472, 344), (472, 472), (40, 472)], fill=P.SAND_LIGHT, shade=P.SAND_MID, stroke=2.4)

    # Saguaro Cactus on Left (`x = 76`)
    scene.cel_capsule(76, 242, 76, 396, 13, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.8)
    scene.cel_capsule(54, 305, 76, 318, 8.5, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=2.4)
    scene.cel_capsule(54, 268, 54, 305, 8.5, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.4)
    scene.cel_capsule(76, 310, 98, 296, 8.5, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=2.4)
    scene.cel_capsule(98, 262, 98, 296, 8.5, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.4)

    # Wooden Saloon Porch Silhouette on Right (`x = 408..470`)
    scene.cel_round_rect(412, 246, 474, 388, 4, fill=P.WOOD_LIGHT, shade=P.WOOD_MID, stroke=2.4)
    scene.cel_poly([(398, 298), (474, 282), (474, 306), (402, 316)], fill=P.WOOD_DARK, stroke=2.2)

    # Swirling Warm Dust Clouds near Bottom
    for dx_c, dy_c, rx_c, ry_c in [(92, 424, 52, 22), (416, 428, 56, 24), (256, 448, 120, 26)]:
        scene.cel_ellipse(dx_c, dy_c, rx_c, ry_c, fill=with_alpha(P.SAND_HI, 165), outline=None, stroke=0)

    # Clip scene strictly inside `win_pts` and stroke inner window border
    win_mask = Image.new("L", (c.w4, c.h4), 0)
    ImageDraw.Draw(win_mask).polygon(c.spts(win_pts), fill=255)
    clipped_scene = Image.new("RGBA", (c.w4, c.h4), P.TRANSPARENT)
    clipped_scene.paste(scene.image, (0, 0), win_mask)
    c.image.alpha_composite(clipped_scene)
    c.draw = ImageDraw.Draw(c.image, "RGBA")
    c.stroke_polyline(win_pts, color=P.INK, width=4.0, closed=True)

    # Body clip mask: lets hats/hair/weapons pop freely up to `y=8` and `x=12..500`,
    # while clipping the bottom of the torso cleanly along the lower window edge `y=469`!
    body_mask = Image.new("L", (c.w4, c.h4), 0)
    pop_pts = [
        (14, 6), (498, 6), (498, 454),
        (454, 469), (58, 469), (14, 454),
    ]
    ImageDraw.Draw(body_mask).polygon(c.spts(pop_pts), fill=255)
    return c, body_mask


def _draw_portrait_head_and_eyes(
    fg: CartoonCanvas,
    *,
    cx: float = 246.0,
    cy: float = 214.0,
    skin: RGBA = P.SKIN,
    skin_shade: RGBA = P.SKIN_DARK,
    skin_hi: RGBA = P.SKIN_HI,
    eye_iris: RGBA = P.WOOD_DARK,
    brow_col: RGBA = P.WOOD_DEEP,
    expression: str = "smirk",  # smirk | glare | grin | yodel | wink | stoic | shark
    stubble: bool = False,
) -> None:
    """Draw expressive 3/4 Western Cartoon neck, ear, sculpted jaw, nose, eyes & mouth."""
    # Muscular neck + cast jaw shadow on neck
    fg.cel_capsule(cx - 8, cy + 56, cx - 12, cy + 108, 34, fill=skin, shade=skin_shade, stroke=3.8)
    fg.cel_ellipse(cx - 4, cy + 74, 34, 18, fill=with_alpha(P.INK, 95), outline=None, stroke=0)

    # Left ear (3/4 view facing slightly right)
    fg.cel_ellipse(cx - 72, cy + 6, 18, 25, fill=skin, shade=skin_shade, hi=skin_hi, stroke=3.6)
    fg.stroke_polyline([(cx - 74, cy - 4), (cx - 67, cy + 6), (cx - 73, cy + 14)], color=P.INK, width=2.4)

    # Sculpted Cartoon Head Polygon (cheekbones + strong chin)
    head_pts = [
        (cx - 66, cy - 48),
        (cx - 42, cy - 78),
        (cx + 38, cy - 78),
        (cx + 68, cy - 42),
        (cx + 66, cy + 14),
        (cx + 48, cy + 62),
        (cx + 12, cy + 78),
        (cx - 26, cy + 74),
        (cx - 60, cy + 44),
        (cx - 68, cy + 2),
    ]
    fg.cel_poly(
        head_pts, fill=skin, shade=skin_shade, hi=skin_hi,
        outline=P.INK, stroke=4.0, shade_offset=(-6.0, -5.0),
    )

    if stubble:
        jaw_pts = [
            (cx - 56, cy + 16), (cx + 62, cy + 18), (cx + 46, cy + 60),
            (cx + 12, cy + 75), (cx - 24, cy + 71), (cx - 56, cy + 42),
        ]
        fg.cel_poly(jaw_pts, fill=with_alpha(P.WOOD_DARK, 78), outline=None, stroke=0)

    # Expressive Eyes (left eye larger in 3/4 view, right eye slightly foreshortened)
    lx, rx_e, ey = cx - 18, cx + 34, cy - 6
    if expression == "wink":
        fg.stroke_polyline([(lx - 15, ey + 2), (lx, ey - 6), (lx + 15, ey + 2)], color=P.INK, width=4.0)
    else:
        fg.cel_ellipse(lx, ey, 16, 12.5, fill=P.WHITE, shade=P.BONE_DARK, stroke=3.0)
        fg.cel_ellipse(lx + 3, ey, 8.2, 8.8, fill=eye_iris, stroke=1.8)
        fg.cel_ellipse(lx + 3.5, ey, 4.0, 4.4, fill=P.INK, outline=None, stroke=0)
        fg.cel_ellipse(lx + 0.5, ey - 3.2, 2.8, 2.8, fill=P.WHITE, outline=None, stroke=0)

    fg.cel_ellipse(rx_e, ey + 1, 13.5, 11.5, fill=P.WHITE, shade=P.BONE_DARK, stroke=3.0)
    fg.cel_ellipse(rx_e + 2, ey + 1, 7.2, 8.0, fill=eye_iris, stroke=1.8)
    fg.cel_ellipse(rx_e + 2.5, ey + 1, 3.6, 4.0, fill=P.INK, outline=None, stroke=0)
    fg.cel_ellipse(rx_e - 0.5, ey - 2.4, 2.4, 2.4, fill=P.WHITE, outline=None, stroke=0)

    # Brows
    if expression in ("glare", "shark"):
        fg.cel_poly([(lx - 22, ey - 22), (lx + 16, ey - 10), (lx + 14, ey - 4), (lx - 24, ey - 14)], fill=brow_col, stroke=2.0)
        fg.cel_poly([(rx_e - 12, ey - 10), (rx_e + 20, ey - 21), (rx_e + 21, ey - 14), (rx_e - 10, ey - 4)], fill=brow_col, stroke=2.0)
    elif expression in ("grin", "yodel", "wink"):
        fg.cel_capsule(lx - 18, ey - 19, lx + 13, ey - 22, 4.2, fill=brow_col, stroke=1.8)
        fg.cel_capsule(rx_e - 10, ey - 21, rx_e + 16, ey - 17, 3.8, fill=brow_col, stroke=1.8)
    else:
        fg.cel_capsule(lx - 19, ey - 18, lx + 14, ey - 13, 4.2, fill=brow_col, stroke=1.8)
        fg.cel_capsule(rx_e - 10, ey - 13, rx_e + 17, ey - 18, 3.8, fill=brow_col, stroke=1.8)

    # Sculpted Cartoon Nose
    fg.cel_poly([(cx + 12, cy - 10), (cx + 28, cy + 16), (cx + 6, cy + 23)], fill=skin_shade, outline=None, stroke=0)
    fg.stroke_polyline([(cx + 13, cy - 10), (cx + 27, cy + 15), (cx + 8, cy + 21)], color=P.INK, width=3.2)

    # Mouth
    if expression == "yodel":
        fg.cel_ellipse(cx + 10, cy + 44, 18, 15, fill=P.CRIMSON_DARK, stroke=3.2)
        fg.cel_ellipse(cx + 10, cy + 51, 11, 6.5, fill=P.CRIMSON_HI, outline=None, stroke=0)
        fg.cel_round_rect(cx - 2, cy + 31, cx + 22, cy + 37, 2.0, fill=P.WHITE, stroke=1.8)
    elif expression == "grin":
        fg.cel_poly(
            [(cx - 16, cy + 36), (cx + 34, cy + 35), (cx + 28, cy + 52), (cx - 8, cy + 51)],
            fill=P.WHITE, shade=P.BONE_DARK, stroke=3.0,
        )
        fg.stroke_polyline([(cx - 11, cy + 43), (cx + 30, cy + 43)], color=P.INK, width=1.8)
    elif expression == "shark":
        fg.cel_poly(
            [(cx - 18, cy + 35), (cx + 38, cy + 34), (cx + 30, cy + 54), (cx - 10, cy + 53)],
            fill=P.WHITE, stroke=3.0,
        )
        for tx in range(int(cx - 10), int(cx + 30), 9):
            fg.stroke_polyline([(tx, cy + 35), (tx + 4, cy + 46), (tx + 8, cy + 35)], color=P.INK, width=2.0)
    elif expression == "glare":
        fg.stroke_polyline([(cx - 10, cy + 44), (cx + 14, cy + 41), (cx + 30, cy + 46)], color=P.INK, width=3.4)
    else:
        fg.stroke_polyline([(cx - 12, cy + 42), (cx + 16, cy + 44), (cx + 34, cy + 36)], color=P.INK, width=3.4)
        fg.stroke_polyline([(cx + 3, cy + 52), (cx + 18, cy + 52)], color=P.INK, width=2.4)


def _draw_portrait_cowboy_hat(
    fg: CartoonCanvas,
    *,
    cx: float = 244.0,
    cy: float = 138.0,
    crown_col: RGBA = P.WOOD_MID,
    crown_shade: RGBA = P.WOOD_DARK,
    crown_hi: RGBA = P.WOOD_HI,
    brim_col: RGBA = P.WOOD_DARK,
    brim_hi: RGBA = P.WOOD_LIGHT,
    band_col: RGBA = P.LEATHER_DARK,
    style: str = "classic",  # classic | tall | sombrero | cordobes | bowler | straw
) -> None:
    """Draw a bold Western Cartoon hat that pops dynamically at the top of the portrait."""
    if style == "sombrero":
        fg.cel_poly(
            [(cx - 58, cy - 6), (cx - 32, cy - 92), (cx, cy - 102), (cx + 34, cy - 92), (cx + 60, cy - 6)],
            fill=crown_col, shade=crown_shade, hi=crown_hi, stroke=4.0,
        )
        fg.cel_ellipse(cx, cy + 8, 178, 44, fill=brim_col, shade=crown_shade, hi=brim_hi, stroke=4.2)
        fg.cel_ellipse(cx, cy + 12, 146, 30, fill=crown_shade, outline=P.INK, stroke=2.6)
        for sx in range(int(cx - 142), int(cx + 148), 28):
            fg.cel_ellipse(sx, cy + 6, 8.5, 5.5, fill=band_col, hi=P.WHITE, stroke=1.8)
    elif style == "cordobes":
        fg.cel_poly(
            [(cx - 64, cy - 4), (cx - 58, cy - 66), (cx + 58, cy - 66), (cx + 64, cy - 4)],
            fill=crown_col, shade=crown_shade, hi=crown_hi, stroke=4.0,
        )
        fg.cel_round_rect(cx - 62, cy - 22, cx + 62, cy - 6, 4, fill=band_col, stroke=2.6)
        fg.cel_ellipse(cx, cy + 2, 148, 22, fill=brim_col, shade=crown_shade, hi=brim_hi, stroke=4.0)
    elif style == "bowler":
        fg.cel_ellipse(cx, cy - 28, 68, 52, fill=crown_col, shade=crown_shade, hi=crown_hi, stroke=4.0)
        fg.cel_round_rect(cx - 66, cy - 18, cx + 66, cy - 2, 4, fill=band_col, stroke=2.6)
        fg.cel_ellipse(cx, cy + 2, 118, 20, fill=brim_col, shade=crown_shade, hi=brim_hi, stroke=4.0)
    elif style == "tall":
        fg.cel_poly(
            [(cx - 64, cy - 2), (cx - 52, cy - 104), (cx, cy - 88), (cx + 52, cy - 104), (cx + 66, cy - 2)],
            fill=crown_col, shade=crown_shade, hi=crown_hi, stroke=4.0,
        )
        fg.cel_poly([(cx - 63, cy - 20), (cx + 64, cy - 20), (cx + 66, cy - 4), (cx - 64, cy - 4)], fill=band_col, stroke=2.6)
        fg.cel_poly(
            [(cx - 144, cy - 4), (cx - 60, cy - 12), (cx + 68, cy - 10), (cx + 148, cy - 16),
             (cx + 130, cy + 16), (cx + 10, cy + 20), (cx - 126, cy + 18)],
            fill=brim_col, shade=crown_shade, hi=brim_hi, stroke=4.0,
        )
    elif style == "straw":
        fg.cel_poly(
            [(cx - 62, cy + 4), (cx - 38, cy - 72), (cx - 8, cy - 84), (cx + 32, cy - 64), (cx + 62, cy - 4)],
            fill=crown_col, shade=crown_shade, hi=crown_hi, stroke=3.8,
        )
        fg.cel_poly(
            [(cx - 142, cy + 14), (cx - 50, cy - 6), (cx + 64, cy - 12), (cx + 144, cy - 26),
             (cx + 128, cy + 8), (cx, cy + 22), (cx - 122, cy + 28)],
            fill=brim_col, shade=crown_shade, hi=brim_hi, stroke=3.8,
        )
        # Straw weave hash marks & frayed notches
        for hx in (-95, -45, 15, 75):
            fg.stroke_polyline([(cx + hx, cy + 4), (cx + hx + 16, cy + 12)], color=crown_shade, width=2.2)
    else:
        fg.cel_poly(
            [(cx - 68, cy - 2), (cx - 46, cy - 86), (cx - 2, cy - 68), (cx + 44, cy - 88), (cx + 68, cy - 2)],
            fill=crown_col, shade=crown_shade, hi=crown_hi, stroke=4.0,
        )
        fg.cel_poly([(cx - 66, cy - 22), (cx + 66, cy - 22), (cx + 68, cy - 4), (cx - 68, cy - 4)], fill=band_col, stroke=2.8)
        fg.cel_poly(
            [(cx - 148, cy + 2), (cx - 64, cy - 12), (cx + 66, cy - 10), (cx + 150, cy - 18),
             (cx + 132, cy + 16), (cx + 12, cy + 22), (cx - 128, cy + 20)],
            fill=brim_col, shade=crown_shade, hi=brim_hi, stroke=4.0,
        )


def _draw_portrait_shoulders(
    fg: CartoonCanvas,
    *,
    shirt_col: RGBA,
    shirt_shade: RGBA,
    shirt_hi: RGBA,
    vest_col: RGBA | None = None,
    vest_shade: RGBA | None = None,
    scarf_col: RGBA | None = None,
    scarf_shade: RGBA | None = None,
) -> None:
    """Draw broad, heroic 3/4 Western shoulders, sleeves, optional vest & neckerchief."""
    torso_pts = [
        (56, 474), (68, 344), (138, 298), (344, 302), (412, 352), (432, 474),
    ]
    fg.cel_poly(torso_pts, fill=shirt_col, shade=shirt_shade, hi=shirt_hi, stroke=4.2)
    # Cartoon sleeve fold lines
    fg.stroke_polyline([(118, 358), (144, 430)], color=P.INK, width=3.0)
    fg.stroke_polyline([(356, 362), (342, 438)], color=P.INK, width=3.0)

    if vest_col is not None:
        vs = vest_shade or P.INK
        fg.cel_poly([(122, 302), (208, 304), (196, 472), (104, 472)], fill=vest_col, shade=vs, stroke=3.6)
        fg.cel_poly([(278, 304), (358, 306), (376, 472), (288, 472)], fill=vest_col, shade=vs, stroke=3.6)

    if scarf_col is not None:
        ss = scarf_shade or P.INK
        # Fluttering knot on left + triangular front drape
        fg.cel_poly([(164, 286), (112, 266), (134, 304)], fill=scarf_col, shade=ss, stroke=3.0)
        fg.cel_poly([(162, 282), (322, 286), (264, 372), (206, 348)], fill=scarf_col, shade=ss, stroke=3.6)


def _draw_portrait_hand_and_revolver(
    fg: CartoonCanvas,
    *,
    hx: float = 398.0,
    hy: float = 368.0,
    barrel_col: RGBA = P.STEEL,
    barrel_shade: RGBA = P.STEEL_DARK,
    barrel_hi: RGBA = P.STEEL_HI,
    grip_col: RGBA = P.WOOD_MID,
    skin: RGBA = P.SKIN,
    scale_gun: float = 1.0,
    smoke: bool = True,
) -> None:
    """Draw foreground Cartoon hand gripping an angled Western revolver."""
    k = scale_gun
    # Grip
    fg.cel_poly(
        [(hx - 14 * k, hy - 8 * k), (hx + 16 * k, hy - 14 * k), (hx + 34 * k, hy + 48 * k), (hx + 2 * k, hy + 56 * k)],
        fill=grip_col, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=3.6,
    )
    # Barrel + Cylinder angled up-right
    fg.cel_capsule(hx - 6 * k, hy - 22 * k, hx + 48 * k, hy - 142 * k, 13 * k, fill=barrel_col, shade=barrel_shade, hi=barrel_hi, stroke=3.8)
    fg.cel_round_rect(hx - 22 * k, hy - 62 * k, hx + 20 * k, hy - 16 * k, 8 * k, fill=barrel_col, shade=barrel_shade, hi=P.WHITE, stroke=3.6)
    # Gripping fingers
    for fi, fy_off in enumerate((0, 14, 28)):
        fg.cel_capsule(hx - 18, hy + fy_off, hx + 12, hy + fy_off - 4, 9.5 - fi * 0.6, fill=skin, shade=P.SKIN_DARK, stroke=2.8)
    if smoke:
        fg.cel_ellipse(hx + 56 * k, hy - 164 * k, 14, 10, fill=with_alpha(P.WHITE, 195), stroke=2.0)
        fg.cel_ellipse(hx + 66 * k, hy - 184 * k, 10, 8, fill=with_alpha(P.PARCHMENT_HI, 165), stroke=1.6)


def _finalize_portrait(base: CartoonCanvas, fg: CartoonCanvas, body_mask: Image.Image, out_path: Path) -> None:
    clipped_fg = Image.new("RGBA", (base.w4, base.h4), P.TRANSPARENT)
    clipped_fg.paste(fg.image, (0, 0), body_mask)
    base.image.alpha_composite(clipped_fg)
    save_rgba_png(downscale_supersampled(base.image, 512, 512), out_path)


def generate_expansion_22_portraits(portraits_dir: Path) -> None:
    """Render all 22 unique 512x512 1:1 Cartoon 2D Western portraits."""
    portraits_dir.mkdir(parents=True, exist_ok=True)

    # 1. juan_marston: Sleeveless denim vest, facial scars, long dark messy hair, sawed-off shotgun
    base, mask = _create_western_portrait_base(P.CRIMSON, P.MESA_HI, P.SAND_HI)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.BONE, shirt_shade=P.BONE_DARK, shirt_hi=P.WHITE,
        vest_col=P.DENIM_DARK, vest_shade=P.INK, scarf_col=P.CRIMSON, scarf_shade=P.CRIMSON_DARK,
    )
    # Back messy dark hair strands around neck/ears
    fg.cel_poly([(154, 186), (138, 286), (176, 294), (190, 220)], fill=P.WOOD_DEEP, shade=P.INK, stroke=3.4)
    fg.cel_poly([(308, 194), (336, 284), (304, 292), (292, 224)], fill=P.WOOD_DEEP, shade=P.INK, stroke=3.4)
    _draw_portrait_head_and_eyes(fg, expression="glare", stubble=True)
    # Iconic twin parallel scars on right cheek!
    fg.stroke_polyline([(282, 222), (302, 258)], color=P.CRIMSON_DARK, width=3.2)
    fg.stroke_polyline([(294, 218), (312, 254)], color=P.CRIMSON_DARK, width=3.0)
    # Messy side hair locks over forehead
    fg.cel_poly([(176, 152), (164, 214), (188, 188), (206, 156)], fill=P.WOOD_DEEP, stroke=2.8)
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.IRON_DARK, crown_shade=P.INK, crown_hi=P.IRON,
        brim_col=P.WOOD_DEEP, brim_hi=P.IRON, band_col=P.LEATHER,
    )
    # Double-barrel sawed-off shotgun in foreground hand
    fg.cel_poly([(382, 376), (412, 368), (434, 438), (398, 446)], fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=3.6)
    fg.cel_capsule(390, 360, 434, 224, 11, fill=P.IRON, shade=P.IRON_DARK, hi=P.STEEL_HI, stroke=3.4)
    fg.cel_capsule(408, 364, 452, 228, 11, fill=P.STEEL, shade=P.IRON_DARK, hi=P.WHITE, stroke=3.4)
    for fy_o in (372, 386, 400):
        fg.cel_capsule(376, fy_o, 408, fy_o - 4, 9, fill=P.SKIN, shade=P.SKIN_DARK, stroke=2.6)
    fg.cel_ellipse(448, 202, 15, 11, fill=with_alpha(P.WHITE, 190), stroke=1.8)
    _finalize_portrait(base, fg, mask, portraits_dir / "juan_marston.png")

    # 2. vaquerita_yodel: Big red cowgirl hat, redhead braided hair, white shirt + yellow trim & chaps, singing yodel
    base, mask = _create_western_portrait_base(P.ROYAL_BLUE, P.TURQUOISE_HI, P.SAND_HI)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.WHITE, shirt_shade=P.BONE_DARK, shirt_hi=P.WHITE,
        vest_col=P.GOLD, vest_shade=P.GOLD_DARK, scarf_col=P.TURQUOISE, scarf_shade=P.TURQUOISE_DARK,
    )
    # Brown leather chaps/yoke accent with yellow fringe on shoulders
    fg.stroke_polyline([(98, 356), (192, 344)], color=P.GOLD_HI, width=5.5)
    fg.stroke_polyline([(294, 346), (388, 358)], color=P.GOLD_HI, width=5.5)
    # Redhead braided twin pigtails + yellow ribbons!
    for bx_sign, bx_base in [(-1, 166), (1, 318)]:
        for seg_i in range(5):
            by_s = 228 + seg_i * 28
            bx_s = bx_base + bx_sign * seg_i * 6
            fg.cel_ellipse(bx_s, by_s, 18, 15, fill=EP.GINGER, shade=EP.GINGER_DARK, hi=EP.GINGER_HI, stroke=3.2)
        fg.cel_ellipse(bx_base + bx_sign * 26, 368, 14, 9, fill=P.FIRE_YELLOW, stroke=2.4)
    _draw_portrait_head_and_eyes(fg, eye_iris=P.CACTUS, brow_col=EP.GINGER_DARK, expression="yodel")
    fg.cel_ellipse(208, 232, 13, 8, fill=with_alpha(P.CRIMSON_HI, 130), outline=None, stroke=0)
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.CRIMSON, crown_shade=P.CRIMSON_DARK, crown_hi=P.CRIMSON_HI,
        brim_col=P.CRIMSON, brim_hi=P.CRIMSON_HI, band_col=P.FIRE_YELLOW, style="tall",
    )
    # Yodel sonic rings & floating musical notes!
    for r_yodel in (32, 52):
        fg.cel_ellipse(348, 254, r_yodel * 0.55, r_yodel, fill=P.TRANSPARENT, outline=P.GOLD_HI, stroke=3.0)
    for nx, ny in [(396, 196), (434, 234)]:
        fg.cel_ellipse(nx, ny, 10, 8, fill=P.FIRE_YELLOW, stroke=2.4)
        fg.stroke_polyline([(nx + 8, ny), (nx + 8, ny - 32), (nx + 22, ny - 24)], color=P.INK, width=4.5)
        fg.stroke_polyline([(nx + 8, ny), (nx + 8, ny - 32), (nx + 22, ny - 24)], color=P.FIRE_YELLOW, width=2.4)
    _finalize_portrait(base, fg, mask, portraits_dir / "vaquerita_yodel.png")

    # 3. sam_bigotes: Short stocky outlaw, giant fiery orange mustache, huge cowboy hat, twin smoking recoil pistols
    base, mask = _create_western_portrait_base(P.FIRE_RED, P.FIRE_ORANGE, P.SAND_HI)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.CRIMSON_DARK, shirt_shade=P.INK, shirt_hi=P.CRIMSON,
        vest_col=P.IRON_DARK, vest_shade=P.INK,
    )
    fg.cel_round_rect(140, 412, 352, 456, 8, fill=P.LEATHER_DARK, stroke=3.4)
    fg.cel_round_rect(224, 410, 274, 458, 6, fill=P.GOLD, shade=P.GOLD_DARK, stroke=3.0)
    _draw_portrait_head_and_eyes(fg, cy=236, brow_col=EP.GINGER, expression="glare")
    # GIANT fiery orange mustache covering his entire lower face & sweeping past cheeks!
    stache_l = [(250, 246), (168, 232), (92, 268), (66, 326), (138, 336), (218, 306), (250, 286)]
    stache_r = [(250, 246), (332, 232), (408, 268), (434, 326), (362, 336), (282, 306), (250, 286)]
    fg.cel_poly(stache_l, fill=EP.GINGER, shade=EP.GINGER_DARK, hi=EP.GINGER_HI, stroke=4.0)
    fg.cel_poly(stache_r, fill=EP.GINGER, shade=EP.GINGER_DARK, hi=EP.GINGER_HI, stroke=4.0)
    fg.cel_ellipse(256, 244, 18, 14, fill=P.SKIN_HI, shade=P.SKIN, stroke=3.2)  # Big round nose over mustache!
    # Bushy fiery orange brows
    fg.cel_capsule(198, 206, 240, 216, 10, fill=EP.GINGER, shade=EP.GINGER_DARK, stroke=2.8)
    fg.cel_capsule(270, 216, 310, 206, 10, fill=EP.GINGER, shade=EP.GINGER_DARK, stroke=2.8)
    # HUGE towering tan cowboy hat
    _draw_portrait_cowboy_hat(
        fg, cx=250, cy=164, crown_col=P.SAND_MID, crown_shade=P.SAND_DARK, crown_hi=P.SAND_HI,
        brim_col=P.SAND_LIGHT, brim_hi=P.SAND_HI, band_col=P.INK, style="tall",
    )
    # Twin smoking recoil pistols blasting left & right!
    _draw_portrait_hand_and_revolver(fg, hx=104, hy=392, scale_gun=0.82, smoke=True)
    _draw_portrait_hand_and_revolver(fg, hx=398, hy=392, scale_gun=0.82, smoke=True)
    fg.cel_poly(star_polygon(142, 256, 7, 26, 11), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=2.2)
    fg.cel_poly(star_polygon(434, 256, 7, 26, 11), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=2.2)
    _finalize_portrait(base, fg, mask, portraits_dir / "sam_bigotes.png")

    # 4. cormano_rosa: Bright Mexican pink poncho, wide pink sombrero, thick black mustache, fan shotgun
    base, mask = _create_western_portrait_base(P.ROYAL_BLUE, P.GOLD, P.SAND_HI)
    fg = base.new_layer()
    # Flowing bright Mexican pink poncho with gold & turquoise serape stripes!
    fg.cel_poly([(46, 474), (92, 304), (402, 306), (448, 474)], fill=EP.PINK, shade=EP.PINK_DARK, hi=EP.PINK_HI, stroke=4.2)
    fg.stroke_polyline([(78, 392), (168, 368), (256, 396), (344, 368), (422, 392)], color=P.GOLD_HI, width=7.0)
    fg.stroke_polyline([(72, 418), (168, 394), (256, 422), (344, 394), (428, 418)], color=P.TURQUOISE_HI, width=5.0)
    _draw_portrait_head_and_eyes(fg, skin=P.SKIN, expression="grin")
    # Thick curved black Mexican charro mustache
    fg.cel_poly(
        [(188, 252), (228, 234), (260, 238), (298, 234), (328, 254), (308, 268), (260, 252), (210, 268)],
        fill=P.INK, stroke=2.8,
    )
    _draw_portrait_cowboy_hat(
        fg, cx=248, cy=142, crown_col=EP.PINK, crown_shade=EP.PINK_DARK, crown_hi=EP.PINK_HI,
        brim_col=EP.PINK_DARK, brim_hi=EP.PINK_HI, band_col=P.GOLD, style="sombrero",
    )
    # Wide-mouthed Fan Shotgun held in foreground
    fg.cel_capsule(356, 426, 438, 258, 12, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.WHITE, stroke=3.6)
    fg.cel_poly([(422, 262), (458, 232), (470, 254), (434, 274)], fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.4)
    for fy_o in (392, 406, 420):
        fg.cel_capsule(354, fy_o, 384, fy_o - 4, 9, fill=P.SKIN, shade=P.SKIN_DARK, stroke=2.6)
    _finalize_portrait(base, fg, mask, portraits_dir / "cormano_rosa.png")

    # 5. polt_galan: Stylized red pompadour hair, blue sheriff vest, two shiny revolvers, gleaming polished boots
    base, mask = _create_western_portrait_base(P.TURQUOISE_DARK, P.TURQUOISE_HI, P.SAND_HI)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.WHITE, shirt_shade=P.BONE_DARK, shirt_hi=P.WHITE,
        vest_col=P.ROYAL_BLUE, vest_shade=P.ROYAL_BLUE_DARK, scarf_col=P.CRIMSON, scarf_shade=P.CRIMSON_DARK,
    )
    fg.draw_sheriff_star(164, 376, r_outer=22, r_inner=10, points=6, stroke=2.2)
    _draw_portrait_head_and_eyes(fg, eye_iris=P.ROYAL_BLUE, brow_col=P.CRIMSON_DARK, expression="wink")
    # Stylized towering crimson-red pompadour hair!
    pomp_pts = [
        (174, 198), (162, 138), (192, 78), (264, 52), (344, 62),
        (362, 114), (324, 152), (288, 142), (218, 152), (188, 212),
    ]
    fg.cel_poly(pomp_pts, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=4.0)
    # Two mirror-shiny chrome revolvers + gleaming polished boot badge/sparkles!
    _draw_portrait_hand_and_revolver(fg, hx=106, hy=392, barrel_col=P.STEEL_HI, barrel_hi=P.WHITE, scale_gun=0.80, smoke=False)
    _draw_portrait_hand_and_revolver(fg, hx=396, hy=378, barrel_col=P.STEEL_HI, barrel_hi=P.WHITE, scale_gun=0.88, smoke=False)
    # Gleaming mirror-polished leather boot kicked proudly on bottom-left corner with sparkles!
    fg.cel_round_rect(64, 416, 134, 466, 10, fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.WHITE, stroke=3.2)
    for sx_sp, sy_sp in [(126, 266), (438, 248), (98, 412)]:
        fg.cel_poly(star_polygon(sx_sp, sy_sp, 4, 14, 4, 0), fill=P.WHITE, outline=P.INK, stroke=1.6)
    _finalize_portrait(base, fg, mask, portraits_dir / "polt_galan.png")

    # 6. sara_furia: Dusty yellow shirt, black neckerchief, dark hat, fierce determined glare, lever-action repeater rifle
    base, mask = _create_western_portrait_base(P.MESA_DARK, P.MESA_HI, P.SAND_LIGHT)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.SAND_LIGHT, shirt_shade=P.SAND_MID, shirt_hi=P.SAND_HI,
        scarf_col=P.INK, scarf_shade=P.IRON_DARK,
    )
    # Flowing dark hair framing shoulders
    fg.cel_poly([(156, 178), (124, 316), (178, 312), (192, 212)], fill=P.WOOD_DEEP, shade=P.INK, stroke=3.4)
    fg.cel_poly([(308, 184), (348, 312), (298, 314), (290, 216)], fill=P.WOOD_DEEP, shade=P.INK, stroke=3.4)
    _draw_portrait_head_and_eyes(fg, eye_iris=P.GOLD_DARK, brow_col=P.INK, expression="glare")
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.WOOD_DEEP, crown_shade=P.INK, crown_hi=P.IRON,
        brim_col=P.INK, brim_hi=P.WOOD_DARK, band_col=P.CRIMSON,
    )
    # Lever-action repeater rifle held diagonally ready
    fg.cel_poly([(352, 444), (384, 382), (412, 396), (382, 462)], fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=3.4)
    fg.cel_round_rect(376, 336, 416, 392, 6, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.4)
    fg.cel_ellipse(414, 376, 14, 8, fill=P.TRANSPARENT, outline=P.INK, stroke=3.4)  # Lever loop
    fg.cel_capsule(398, 338, 452, 168, 8.5, fill=P.STEEL_DARK, shade=P.INK, hi=P.STEEL_HI, stroke=3.4)
    for fy_o in (372, 386, 400):
        fg.cel_capsule(368, fy_o, 398, fy_o - 4, 8.5, fill=P.SKIN, shade=P.SKIN_DARK, stroke=2.6)
    _finalize_portrait(base, fg, mask, portraits_dir / "sara_furia.png")

    # 7. lucas_suertudo: Yellow shirt, black vest, red neckerchief, tall white cowboy hat, lightning-fast revolver draw
    base, mask = _create_western_portrait_base(P.ROYAL_BLUE, P.GOLD_HI, P.SAND_HI)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.FIRE_YELLOW, shirt_shade=P.GOLD, shirt_hi=P.GOLD_HI,
        vest_col=P.INK, vest_shade=P.IRON_DARK, scarf_col=P.CRIMSON, scarf_shade=P.CRIMSON_DARK,
    )
    _draw_portrait_head_and_eyes(fg, brow_col=P.INK, expression="smirk")
    # Iconic black forelock curl under white hat
    fg.cel_poly([(218, 136), (238, 174), (258, 142)], fill=P.INK, stroke=2.4)
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.WHITE, crown_shade=P.BONE_DARK, crown_hi=P.WHITE,
        brim_col=P.BONE_HI, brim_hi=P.WHITE, band_col=P.LEATHER_DARK, style="tall",
    )
    # Lightning-fast revolver draw + electric golden-cyan speed streaks!
    _draw_portrait_hand_and_revolver(fg, hx=396, hy=368, barrel_col=P.STEEL_HI, barrel_hi=P.WHITE)
    fg.stroke_polyline([(356, 336), (402, 286), (382, 274), (446, 198)], color=EP.NEON_CYAN, width=4.2)
    fg.stroke_polyline([(378, 352), (428, 294), (408, 282), (464, 214)], color=P.FIRE_YELLOW, width=4.6)
    _finalize_portrait(base, fg, mask, portraits_dir / "lucas_suertudo.png")

    # 8. jessie_mediodia: Cybernetic left arm, red poncho, giant golden belt buckle, flashbang & revolver
    base, mask = _create_western_portrait_base(P.FIRE_ORANGE, P.GOLD_HI, P.SAND_HI, sun_col=P.WHITE)
    fg = base.new_layer()
    # Red western serape poncho + giant golden belt buckle
    fg.cel_poly([(58, 472), (104, 298), (392, 302), (438, 472)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=4.2)
    fg.stroke_polyline([(92, 396), (176, 366), (252, 396), (334, 368), (406, 396)], color=P.SAND_HI, width=5.5)
    fg.cel_round_rect(198, 416, 306, 466, 10, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.6)
    fg.draw_sheriff_star(252, 441, r_outer=16, r_inner=7.5, points=5, ball_tips=False, stroke=1.8)
    _draw_portrait_head_and_eyes(fg, expression="smirk", stubble=True)
    # Rugged brown beard
    fg.cel_poly([(188, 242), (248, 236), (308, 242), (294, 286), (252, 296), (202, 282)], fill=P.WOOD_DARK, shade=P.WOOD_DEEP, stroke=2.8)
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.WOOD_MID, crown_shade=P.WOOD_DARK, crown_hi=P.WOOD_HI,
        brim_col=P.WOOD_DARK, brim_hi=P.WOOD_LIGHT, band_col=P.GOLD_DARK,
    )
    # Metallic cybernetic arm on left holding glowing flashbang grenade!
    fg.cel_capsule(96, 456, 112, 356, 26, fill=P.STEEL, shade=P.IRON_DARK, hi=P.WHITE, stroke=3.8)
    fg.stroke_polyline([(88, 396), (132, 390)], color=P.CRIMSON, width=4.0)
    fg.cel_round_rect(94, 276, 134, 336, 8, fill=P.GOLD, shade=P.STEEL_DARK, hi=P.WHITE, stroke=3.2)
    fg.cel_poly(star_polygon(114, 264, 8, 22, 9), fill=EP.NEON_CYAN, shade=P.FIRE_YELLOW, stroke=2.0)
    # Heavy revolver in right hand
    _draw_portrait_hand_and_revolver(fg, hx=402, hy=382, scale_gun=0.88)
    _finalize_portrait(base, fg, mask, portraits_dir / "jessie_mediodia.png")

    # 9. chupacabras: Hunched cryptid creature, glowing red eyes, dorsal spines, crooked straw hat, ferocious claws
    base, mask = _create_western_portrait_base(P.INK, P.VIOLET_DARK, P.MESA_DARK, night_stars=True, sun_col=P.CRIMSON_HI)
    fg = base.new_layer()
    # Jagged dorsal spines jutting behind hunched cryptid shoulders!
    for sx_sp, sy_sp in [(112, 312), (144, 278), (178, 256), (322, 264), (358, 296)]:
        fg.cel_poly([(sx_sp - 16, sy_sp + 36), (sx_sp - 6, sy_sp - 26), (sx_sp + 18, sy_sp + 32)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.FIRE_ORANGE, stroke=3.2)
    # Hunched scaly cryptid body + thick neck
    fg.cel_poly([(62, 472), (96, 332), (396, 336), (434, 472)], fill=EP.CRYPTID, shade=EP.CRYPTID_DARK, hi=EP.CRYPTID_HI, stroke=4.2)
    fg.cel_capsule(250, 286, 250, 348, 42, fill=EP.CRYPTID, shade=EP.CRYPTID_DARK, stroke=3.8)
    # Pointed bat-like cryptid ears + angular reptilian head
    fg.cel_poly([(174, 198), (108, 146), (168, 238)], fill=EP.CRYPTID, shade=EP.CRYPTID_DARK, stroke=3.6)
    fg.cel_poly([(322, 198), (392, 148), (332, 238)], fill=EP.CRYPTID, shade=EP.CRYPTID_DARK, stroke=3.6)
    fg.cel_poly(
        [(168, 186), (250, 156), (332, 186), (344, 256), (296, 308), (206, 308), (158, 256)],
        fill=EP.CRYPTID, shade=EP.CRYPTID_DARK, hi=EP.CRYPTID_HI, stroke=4.0,
    )
    # Big glowing crimson-red eyes + slit pupils
    for ex_c in (214, 288):
        fg.cel_ellipse(ex_c, 224, 22, 18, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.FIRE_YELLOW, stroke=3.4)
        fg.cel_capsule(ex_c, 212, ex_c, 236, 3.0, fill=P.INK, outline=None, stroke=0)
    # Ferocious fanged maw
    fg.cel_poly([(194, 262), (308, 262), (288, 298), (214, 298)], fill=P.INK, stroke=3.2)
    for fx_t in (208, 232, 256, 280):
        fg.cel_poly([(fx_t, 262), (fx_t + 8, 282), (fx_t + 16, 262)], fill=P.WHITE, stroke=1.8)
    # Crooked frayed straw hat
    _draw_portrait_cowboy_hat(
        fg, cx=248, cy=152, crown_col=EP.BLOND, crown_shade=EP.BLOND_DARK, crown_hi=EP.BLOND_HI,
        brim_col=P.SAND_MID, brim_hi=EP.BLOND_HI, band_col=P.LEATHER, style="straw",
    )
    # Ferocious razor claws slashing in foreground!
    for ci, cy_cl in enumerate((346, 382, 418)):
        fg.cel_poly([(352, cy_cl + 16), (456 - ci * 10, cy_cl - 26), (402, cy_cl + 24)], fill=P.BONE_HI, shade=P.BONE_DARK, stroke=3.0)
    _finalize_portrait(base, fg, mask, portraits_dir / "chupacabras.png")

    # 10. don_planes: Dapper outlaw suit, crimson vest, neat mustache, gold rings, holding explosive money bag
    base, mask = _create_western_portrait_base(P.MESA_DARK, P.GOLD, P.SAND_HI)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.CRIMSON, shirt_shade=P.CRIMSON_DARK, shirt_hi=P.CRIMSON_HI,
        vest_col=P.INK, vest_shade=P.IRON_DARK, scarf_col=P.WHITE, scarf_shade=P.BONE_DARK,
    )
    # Gold pocket-watch chain across crimson vest
    fg.stroke_polyline([(196, 408), (248, 430), (296, 404)], color=P.GOLD, width=4.0)
    _draw_portrait_head_and_eyes(fg, brow_col=P.INK, expression="smirk")
    # Neat curled black handlebar mustache & soul patch + slicked dark hair & gambler hat
    fg.cel_poly([(204, 248), (248, 238), (298, 248), (286, 258), (250, 248), (214, 258)], fill=P.INK, stroke=2.4)
    fg.cel_poly([(246, 266), (258, 266), (252, 282)], fill=P.INK, stroke=1.8)
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.INK, crown_shade=P.IRON_DARK, crown_hi=P.IRON,
        brim_col=P.INK, brim_hi=P.IRON, band_col=P.CRIMSON, style="bowler",
    )
    # Plump Explosive "$" Money Bag + Gold Rings on Hand!
    fg.cel_ellipse(404, 384, 54, 58, fill=P.SAND_LIGHT, shade=P.SAND_MID, hi=P.PARCHMENT_HI, stroke=3.8)
    fg.cel_round_rect(382, 316, 426, 334, 6, fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=2.8)
    font_bag = load_western_font(4 * 46, serif=True)
    fg.outlined_text(406, 386, "$", font=font_bag, fill=P.GOLD_HI, stroke_px_4x=10, extrude_px_4x=6, shade_fill=P.GOLD_DARK)
    # Lit dynamite fuse sparking out of money bag!
    fg.stroke_polyline([(404, 316), (422, 274), (446, 268)], color=P.LEATHER, width=4.0)
    fg.cel_poly(star_polygon(452, 264, 7, 22, 9), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=2.0)
    # Hand with gleaming gold rings!
    for fi, fy_o in enumerate((404, 420, 436)):
        fg.cel_capsule(344, fy_o, 378, fy_o - 4, 9, fill=P.SKIN, shade=P.SKIN_DARK, stroke=2.6)
        fg.cel_ellipse(364, fy_o - 2, 4.5, 4.5, fill=P.GOLD_HI, stroke=1.4)
    _finalize_portrait(base, fg, mask, portraits_dir / "don_planes.png")

    # 11. buster_cantante: Impeccable all-white cowboy suit & hat, cheerful grin, banjo on back + mirror & revolver
    base, mask = _create_western_portrait_base(P.ROYAL_BLUE, P.TURQUOISE_HI, P.SAND_HI)
    fg = base.new_layer()
    # Banjo neck & resonator peeking behind left shoulder!
    fg.cel_capsule(136, 318, 76, 134, 11, fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=3.4)
    fg.cel_round_rect(58, 114, 88, 148, 5, fill=P.WOOD_DARK, hi=P.GOLD, stroke=3.0)
    fg.cel_ellipse(142, 332, 46, 46, fill=P.PARCHMENT_HI, shade=P.SAND_LIGHT, outline=P.WOOD_MID, stroke=3.6)
    _draw_portrait_shoulders(
        fg, shirt_col=P.WHITE, shirt_shade=P.BONE, shirt_hi=P.WHITE,
        scarf_col=P.BONE_HI, scarf_shade=P.BONE_DARK,
    )
    fg.stroke_polyline([(134, 344), (192, 368), (242, 346)], color=P.GOLD_DARK, width=3.2)
    _draw_portrait_head_and_eyes(fg, eye_iris=P.TURQUOISE_DARK, expression="grin")
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.WHITE, crown_shade=P.BONE_DARK, crown_hi=P.WHITE,
        brim_col=P.BONE_HI, brim_hi=P.WHITE, band_col=P.GOLD, style="tall",
    )
    # Oval silver pocket mirror on left + gleaming revolver on right!
    fg.cel_ellipse(112, 388, 28, 38, fill=P.TURQUOISE_HI, shade=P.STEEL, hi=P.WHITE, outline=P.GOLD, stroke=3.8)
    fg.stroke_polyline([(98, 368), (126, 404)], color=P.WHITE, width=4.0)
    _draw_portrait_hand_and_revolver(fg, hx=402, hy=378, barrel_col=P.STEEL_HI, barrel_hi=P.WHITE, scale_gun=0.88)
    _finalize_portrait(base, fg, mask, portraits_dir / "buster_cantante.png")

    # 12. vaquero_antifaz: White hat, light-blue shirt, black domino mask, red neckerchief, gleaming silver revolvers
    base, mask = _create_western_portrait_base(P.ROYAL_BLUE_DARK, P.ROYAL_BLUE_HI, P.GOLD_HI)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.DENIM_HI, shirt_shade=P.DENIM, shirt_hi=P.TURQUOISE_HI,
        scarf_col=P.CRIMSON, scarf_shade=P.CRIMSON_DARK,
    )
    _draw_portrait_head_and_eyes(fg, expression="smirk")
    # Iconic Black Domino Mask sculpted over eyes!
    mask_poly = [
        (184, 196), (228, 184), (258, 198), (288, 186), (318, 198),
        (314, 228), (284, 232), (258, 218), (226, 232), (188, 226),
    ]
    fg.cel_poly(mask_poly, fill=P.INK, shade=P.IRON_DARK, hi=P.IRON, stroke=3.0)
    fg.cel_ellipse(226, 208, 13, 9, fill=P.WHITE, stroke=2.0)
    fg.cel_ellipse(282, 209, 11, 8, fill=P.WHITE, stroke=2.0)
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.WHITE, crown_shade=P.BONE_DARK, crown_hi=P.WHITE,
        brim_col=P.BONE_HI, brim_hi=P.WHITE, band_col=P.INK,
    )
    # Twin gleaming pure-silver revolvers + silver star sparkle!
    _draw_portrait_hand_and_revolver(fg, hx=106, hy=392, barrel_col=P.WHITE, barrel_shade=P.STEEL, scale_gun=0.82)
    _draw_portrait_hand_and_revolver(fg, hx=398, hy=374, barrel_col=P.WHITE, barrel_shade=P.STEEL, scale_gun=0.90)
    fg.cel_poly(star_polygon(444, 214, 4, 18, 5, 0), fill=EP.NEON_CYAN, outline=P.INK, stroke=1.8)
    _finalize_portrait(base, fg, mask, portraits_dir / "vaquero_antifaz.png")

    # 13. gallo_tuerto: Eyepatch, dusty grey duster coat, grizzled grey beard, crumpled hat, spinning Winchester rifle
    base, mask = _create_western_portrait_base(P.SAND_DARK, P.SAND_MID, P.SAND_HI)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=EP.DUSTER, shirt_shade=EP.DUSTER_DARK, shirt_hi=EP.DUSTER_HI,
        vest_col=P.WOOD_DARK, vest_shade=P.WOOD_DEEP, scarf_col=P.SAND_DARK, scarf_shade=P.WOOD_MID,
    )
    _draw_portrait_head_and_eyes(fg, brow_col=EP.DUSTER, expression="glare", stubble=True)
    # Grizzled grey beard & mustache
    fg.cel_poly(
        [(182, 236), (248, 228), (312, 238), (298, 298), (250, 310), (194, 294)],
        fill=EP.DUSTER_HI, shade=EP.DUSTER, hi=P.WHITE, stroke=3.4,
    )
    # Black eyepatch strap + patch over left eye!
    fg.stroke_polyline([(176, 184), (312, 228)], color=P.INK, width=5.5)
    fg.cel_ellipse(228, 208, 22, 19, fill=P.INK, hi=P.IRON, stroke=3.0)
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.WOOD_DARK, crown_shade=P.INK, crown_hi=EP.DUSTER,
        brim_col=P.WOOD_DEEP, brim_hi=EP.DUSTER, band_col=P.LEATHER, style="straw",
    )
    # Spinning loop-lever Winchester rifle with circular motion blur arcs!
    fg.cel_ellipse(404, 318, 58, 58, fill=P.TRANSPARENT, outline=with_alpha(P.GOLD_HI, 185), stroke=4.0)
    fg.cel_capsule(356, 396, 452, 214, 9, fill=P.STEEL, shade=P.IRON_DARK, hi=P.WHITE, stroke=3.4)
    fg.cel_poly([(344, 428), (374, 376), (394, 388), (366, 442)], fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=3.2)
    fg.cel_ellipse(404, 332, 22, 14, fill=P.TRANSPARENT, outline=P.GOLD, stroke=4.0)
    _finalize_portrait(base, fg, mask, portraits_dir / "gallo_tuerto.png")

    # 14. el_zorrillo: Black cape, flat-crowned black cordobés hat, black mask, thin mustache, rapier sword & whip
    base, mask = _create_western_portrait_base(P.INK, P.VIOLET, P.GOLD, night_stars=True)
    fg = base.new_layer()
    # Flowing black midnight cape with crimson inner lining & golden clasp!
    fg.cel_poly([(38, 472), (82, 292), (416, 296), (464, 472)], fill=P.INK, shade=P.IRON_DARK, hi=P.IRON, stroke=4.2)
    fg.cel_poly([(156, 298), (336, 302), (296, 472), (196, 472)], fill=P.CRIMSON_DARK, shade=P.INK, stroke=3.2)
    fg.cel_ellipse(202, 326, 12, 12, fill=P.GOLD, hi=P.GOLD_HI, stroke=2.4)
    fg.cel_ellipse(294, 326, 12, 12, fill=P.GOLD, hi=P.GOLD_HI, stroke=2.4)
    fg.stroke_polyline([(214, 328), (250, 342), (282, 328)], color=P.GOLD, width=3.6)
    _draw_portrait_head_and_eyes(fg, expression="smirk")
    # Black bandit upper-head wrap + eye mask + thin pencil mustache!
    fg.cel_poly([(176, 174), (316, 174), (314, 228), (258, 214), (184, 226)], fill=P.INK, hi=P.IRON, stroke=3.0)
    fg.cel_ellipse(226, 206, 13, 9, fill=P.WHITE, stroke=2.0)
    fg.cel_ellipse(282, 207, 11, 8, fill=P.WHITE, stroke=2.0)
    fg.stroke_polyline([(212, 246), (252, 240), (292, 246)], color=P.INK, width=4.0)
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.INK, crown_shade=P.IRON_DARK, crown_hi=P.IRON,
        brim_col=P.INK, brim_hi=P.IRON, band_col=P.GOLD, style="cordobes",
    )
    # Shining steel rapier sword + blazing golden "Z" slash + coiled leather whip!
    fg.stroke_polyline([(356, 148), (446, 148), (366, 232), (456, 232)], color=P.FIRE_YELLOW, width=7.5)
    fg.cel_capsule(394, 386, 456, 128, 4.8, fill=P.STEEL_HI, shade=P.STEEL, hi=P.WHITE, stroke=2.8)
    fg.cel_ellipse(394, 384, 26, 14, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.2)
    fg.cel_ellipse(104, 418, 36, 26, fill=P.TRANSPARENT, outline=P.LEATHER, stroke=6.0)
    _finalize_portrait(base, fg, mask, portraits_dir / "el_zorrillo.png")

    # 15. martin_futuro: Colorful poncho over 80s jacket, iron stove-door chest plate + rope, neon hoverboard
    base, mask = _create_western_portrait_base(P.ROYAL_BLUE_DARK, EP.NEON_CYAN, P.FIRE_ORANGE)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.DENIM, shirt_shade=P.DENIM_DARK, shirt_hi=P.DENIM_HI,
        vest_col=P.MESA_MID, vest_shade=P.MESA_DARK,
    )
    # Colorful rust-red poncho draped asymmetrically + Iron Stove-Door Chest Plate tied with rope!
    fg.cel_poly([(76, 314), (382, 314), (356, 468), (96, 444)], fill=P.MESA_LIGHT, shade=P.MESA_DARK, hi=P.SAND_HI, stroke=3.8)
    fg.cel_round_rect(178, 336, 304, 456, 10, fill=P.IRON, shade=P.IRON_DARK, hi=P.IRON_HI, stroke=3.8)
    for ry_r in (356, 434):
        fg.stroke_polyline([(142, ry_r - 18), (336, ry_r + 12)], color=P.SAND_MID, width=5.5)
    _draw_portrait_head_and_eyes(fg, eye_iris=P.DENIM, brow_col=P.WOOD_MID, expression="grin")
    # 80s feathered brown hair under dusty tan hat
    fg.cel_poly([(174, 156), (166, 206), (206, 174), (298, 174), (324, 206), (316, 156)], fill=P.WOOD_MID, stroke=2.8)
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.SAND_DARK, crown_shade=P.WOOD_MID, crown_hi=P.SAND_LIGHT,
        brim_col=P.SAND_MID, brim_hi=P.SAND_HI, band_col=P.LEATHER,
    )
    # Futuristic Neon Pink & Cyan Hoverboard held up on right!
    fg.cel_capsule(372, 424, 448, 232, 30, fill=EP.PINK, shade=EP.PINK_DARK, hi=EP.PINK_HI, stroke=4.0)
    fg.cel_capsule(382, 404, 438, 254, 14, fill=EP.NEON_CYAN, shade=P.TURQUOISE, hi=P.WHITE, stroke=2.6)
    fg.cel_ellipse(390, 386, 14, 14, fill=P.FIRE_YELLOW, hi=P.WHITE, stroke=2.2)
    fg.cel_ellipse(432, 274, 14, 14, fill=P.FIRE_YELLOW, hi=P.WHITE, stroke=2.2)
    _finalize_portrait(base, fg, mask, portraits_dir / "martin_futuro.png")

    # 16. fierro_negro: Wide-brimmed black hat, dark bandana covering mouth, tactical vest, flipping golden trick coin + revolver
    base, mask = _create_western_portrait_base(P.INK, P.MESA_MID, P.GOLD)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.IRON_DARK, shirt_shade=P.INK, shirt_hi=P.IRON,
        vest_col=P.LEATHER_DARK, vest_shade=P.INK,
    )
    # Tactical brass chest straps & ammo loops
    fg.stroke_polyline([(142, 314), (298, 458)], color=P.LEATHER, width=10.0)
    for bx_a, by_a in [(178, 348), (204, 372), (230, 396)]:
        fg.cel_capsule(bx_a - 6, by_a + 6, bx_a + 6, by_a - 6, 4.2, fill=P.GOLD, stroke=1.8)
    _draw_portrait_head_and_eyes(fg, eye_iris=P.FIRE_YELLOW, brow_col=P.INK, expression="glare")
    # Dark outlaw bandana covering nose & mouth!
    fg.cel_poly(
        [(172, 218), (256, 204), (320, 220), (304, 298), (252, 316), (186, 294)],
        fill=P.INK, shade=P.IRON_DARK, hi=P.IRON, stroke=3.8,
    )
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.INK, crown_shade=P.IRON_DARK, crown_hi=P.IRON,
        brim_col=P.INK, brim_hi=P.IRON, band_col=P.GOLD_DARK,
    )
    # Flipping Golden Trick Coin in mid-air + Ricochet Beam + Black-Iron Revolver!
    fg.cel_ellipse(118, 224, 24, 24, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.WHITE, stroke=3.4)
    fg.draw_sheriff_star(118, 224, r_outer=12, r_inner=5.5, points=5, ball_tips=False, stroke=1.4)
    fg.stroke_polyline([(434, 228), (118, 224), (214, 96)], color=P.FIRE_YELLOW, width=3.8)
    _draw_portrait_hand_and_revolver(fg, hx=402, hy=374, barrel_col=P.IRON, barrel_shade=P.INK, barrel_hi=P.STEEL)
    _finalize_portrait(base, fg, mask, portraits_dir / "fierro_negro.png")

    # 17. doc_feriado: Long black frock coat, bowler/gambler hat, thin mustache, tin cup, twin pocket Derringers
    base, mask = _create_western_portrait_base(P.WOOD_DEEP, P.MESA_LIGHT, P.SAND_HI)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.WHITE, shirt_shade=P.BONE_DARK, shirt_hi=P.WHITE,
        vest_col=P.INK, vest_shade=P.IRON_DARK, scarf_col=P.CRIMSON_DARK, scarf_shade=P.INK,
    )
    _draw_portrait_head_and_eyes(
        fg, skin=EP.PALE_SKIN, skin_shade=EP.PALE_SKIN_DARK, skin_hi=EP.PALE_SKIN_HI,
        eye_iris=P.STEEL_DARK, brow_col=P.INK, expression="smirk",
    )
    # Thin Southern gambler mustache & soul-patch
    fg.stroke_polyline([(212, 246), (252, 238), (294, 246)], color=P.INK, width=4.2)
    fg.cel_poly([(248, 264), (258, 264), (253, 282)], fill=P.INK, stroke=1.6)
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.INK, crown_shade=P.IRON_DARK, crown_hi=P.IRON,
        brim_col=P.INK, brim_hi=P.IRON, band_col=P.GOLD_DARK, style="bowler",
    )
    # Shiny Tin Cup on left + Twin compact silver-and-pearl Pocket Derringers!
    fg.cel_round_rect(86, 368, 138, 430, 8, fill=P.STEEL_HI, shade=P.STEEL, hi=P.WHITE, stroke=3.4)
    fg.cel_ellipse(142, 398, 12, 16, fill=P.TRANSPARENT, outline=P.STEEL, stroke=3.8)
    _draw_portrait_hand_and_revolver(
        fg, hx=404, hy=384, barrel_col=P.STEEL_HI, barrel_hi=P.WHITE,
        grip_col=P.PARCHMENT_HI, skin=EP.PALE_SKIN, scale_gun=0.68, smoke=False,
    )
    _draw_portrait_hand_and_revolver(
        fg, hx=344, hy=414, barrel_col=P.STEEL_HI, barrel_hi=P.WHITE,
        grip_col=P.PARCHMENT_HI, skin=EP.PALE_SKIN, scale_gun=0.62, smoke=False,
    )
    _finalize_portrait(base, fg, mask, portraits_dir / "doc_feriado.png")

    # 18. caballo_entero: Large cowboy hat with feather/insignia, open brown vest, purple neckerchief, spectral pistol
    base, mask = _create_western_portrait_base(P.VIOLET_DARK, P.VIOLET_HI, P.GOLD_HI, sun_col=EP.NEON_CYAN)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.SKIN, shirt_shade=P.SKIN_DARK, shirt_hi=P.SKIN_HI,
        vest_col=P.LEATHER, vest_shade=P.LEATHER_DARK, scarf_col=P.VIOLET, scarf_shade=P.VIOLET_DARK,
    )
    # Wavy blond hair framing cheeks
    fg.cel_poly([(164, 174), (148, 276), (186, 278), (194, 206)], fill=EP.BLOND, shade=EP.BLOND_DARK, stroke=3.2)
    fg.cel_poly([(308, 178), (336, 274), (298, 278), (292, 206)], fill=EP.BLOND, shade=EP.BLOND_DARK, stroke=3.2)
    _draw_portrait_head_and_eyes(fg, eye_iris=P.GOLD_DARK, brow_col=EP.BLOND_DARK, expression="smirk")
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.SAND_MID, crown_shade=P.SAND_DARK, crown_hi=P.SAND_HI,
        brim_col=P.SAND_LIGHT, brim_hi=P.SAND_HI, band_col=P.LEATHER_DARK,
    )
    # Feather & golden insignia on hat band!
    fg.cel_poly([(304, 126), (356, 62), (344, 118)], fill=P.WHITE, shade=P.CRIMSON_HI, stroke=2.6)
    fg.cel_ellipse(254, 126, 11, 11, fill=P.GOLD_HI, shade=P.GOLD_DARK, stroke=2.0)
    # Glowing Translucent Spectral Pistol summoned from cyan-violet spirit wisps!
    for r_aura, col_a in [(48, EP.SPECTRAL_VIOLET), (32, EP.NEON_CYAN)]:
        fg.cel_ellipse(412, 304, r_aura, r_aura * 1.4, fill=with_alpha(col_a, 90), outline=None, stroke=0)
    _draw_portrait_hand_and_revolver(
        fg, hx=400, hy=374, barrel_col=EP.NEON_CYAN, barrel_shade=EP.SPECTRAL_VIOLET,
        barrel_hi=P.WHITE, grip_col=P.VIOLET, smoke=False,
    )
    _finalize_portrait(base, fg, mask, portraits_dir / "caballo_entero.png")

    # 19. tifon_rojo: Long red trenchcoat with straps, round yellow glasses, spiky blond hair, colossal silver revolver
    base, mask = _create_western_portrait_base(P.ROYAL_BLUE, P.TURQUOISE_HI, P.SAND_HI)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.CRIMSON, shirt_shade=P.CRIMSON_DARK, shirt_hi=P.CRIMSON_HI,
    )
    # High stiff red trenchcoat collar + black leather straps & brass buckles!
    fg.cel_poly([(138, 312), (156, 232), (206, 266), (196, 332)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=3.6)
    fg.cel_poly([(344, 314), (328, 236), (292, 266), (298, 332)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=3.6)
    for sy_b in (356, 398, 438):
        fg.cel_round_rect(82, sy_b, 152, sy_b + 16, 4, fill=P.INK, hi=P.IRON, stroke=2.4)
        fg.cel_round_rect(108, sy_b - 2, 126, sy_b + 18, 2, fill=P.GOLD, stroke=1.8)
    _draw_portrait_head_and_eyes(fg, eye_iris=P.TURQUOISE, brow_col=EP.BLOND_DARK, expression="grin")
    # Iconic Round Yellow-Tinted Wire Glasses!
    fg.cel_ellipse(228, 208, 22, 22, fill=with_alpha(P.FIRE_YELLOW, 210), hi=P.WHITE, outline=P.INK, stroke=3.4)
    fg.cel_ellipse(284, 209, 20, 20, fill=with_alpha(P.FIRE_YELLOW, 210), hi=P.WHITE, outline=P.INK, stroke=3.4)
    fg.stroke_polyline([(250, 208), (264, 208)], color=P.INK, width=3.4)
    fg.stroke_polyline([(182, 206), (206, 208)], color=P.INK, width=3.2)
    # Tall Spiky Blond Hair sweeping skyward!
    spikes = [
        (172, 186), (150, 128), (188, 138), (182, 68), (218, 108),
        (246, 34), (272, 104), (308, 56), (304, 126), (342, 118), (318, 186),
    ]
    fg.cel_poly(spikes, fill=EP.BLOND, shade=EP.BLOND_DARK, hi=EP.BLOND_HI, stroke=3.8)
    # Colossal Oversized Silver Break-Top Revolver!
    _draw_portrait_hand_and_revolver(
        fg, hx=398, hy=384, barrel_col=P.STEEL_HI, barrel_shade=P.STEEL,
        barrel_hi=P.WHITE, scale_gun=1.16,
    )
    _finalize_portrait(base, fg, mask, portraits_dir / "tifon_rojo.png")

    # 20. botas_acero: Metallic cybernetic cowboy body, black/red hat, two-tone hair, sharp-toothed grin, cyborg arm cannon
    base, mask = _create_western_portrait_base(P.INK, P.CRIMSON_DARK, P.FIRE_ORANGE, sun_col=P.CRIMSON_HI)
    fg = base.new_layer()
    # Metallic cybernetic cowboy torso & armored shoulder plates with glowing crimson core!
    _draw_portrait_shoulders(
        fg, shirt_col=P.STEEL, shirt_shade=P.IRON_DARK, shirt_hi=P.WHITE,
        vest_col=P.INK, vest_shade=P.IRON_DARK,
    )
    fg.cel_ellipse(248, 384, 24, 24, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.FIRE_YELLOW, stroke=3.4)
    # Long Two-Tone Black-and-White Hair framing shoulders!
    fg.cel_poly([(154, 174), (118, 366), (178, 356), (194, 206)], fill=P.WHITE, shade=P.STEEL, stroke=3.4)
    fg.cel_poly([(306, 176), (356, 362), (298, 356), (290, 208)], fill=P.INK, shade=P.IRON_DARK, stroke=3.4)
    _draw_portrait_head_and_eyes(
        fg, skin=EP.PALE_SKIN, skin_shade=P.STEEL, skin_hi=P.WHITE,
        eye_iris=P.CRIMSON, brow_col=P.INK, expression="shark",
    )
    _draw_portrait_cowboy_hat(
        fg, crown_col=P.INK, crown_shade=P.IRON_DARK, crown_hi=P.IRON,
        brim_col=P.CRIMSON_DARK, brim_hi=P.CRIMSON, band_col=P.STEEL_HI,
    )
    # Glowing Cyborg Arm Cannon raised on right!
    fg.cel_capsule(382, 438, 434, 248, 32, fill=P.IRON_DARK, shade=P.INK, hi=P.STEEL_HI, stroke=4.0)
    fg.cel_ellipse(434, 244, 28, 18, fill=P.INK, outline=P.STEEL_HI, stroke=3.4)
    fg.cel_ellipse(434, 244, 16, 10, fill=EP.NEON_CYAN, hi=P.WHITE, outline=P.CRIMSON_HI, stroke=2.4)
    _finalize_portrait(base, fg, mask, portraits_dir / "botas_acero.png")

    # 21. espike_espacial: Retro blue suit, open yellow collar shirt, messy dark-green hair, smirk, galactic pistol
    base, mask = _create_western_portrait_base(P.INK, P.ROYAL_BLUE_DARK, P.FIRE_ORANGE, night_stars=True)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=P.FIRE_YELLOW, shirt_shade=P.GOLD_DARK, shirt_hi=P.GOLD_HI,
        vest_col=P.ROYAL_BLUE, vest_shade=P.ROYAL_BLUE_DARK,
    )
    # Open yellow collar flaps + loosened dark tie
    fg.cel_poly([(186, 294), (154, 344), (218, 348)], fill=P.FIRE_YELLOW, stroke=3.2)
    fg.cel_poly([(304, 296), (336, 346), (274, 348)], fill=P.FIRE_YELLOW, stroke=3.2)
    fg.cel_poly([(238, 336), (258, 336), (264, 464), (232, 464)], fill=P.INK, stroke=2.6)
    _draw_portrait_head_and_eyes(fg, eye_iris=P.WOOD_MID, brow_col=EP.SPIKE_GREEN_DARK, expression="smirk")
    # Wild Messy Fluffy Dark-Green Hair!
    spike_hair = [
        (164, 224), (132, 182), (162, 152), (138, 106), (186, 112),
        (184, 58), (232, 86), (268, 44), (294, 88), (344, 68),
        (332, 122), (368, 146), (328, 184), (342, 224), (308, 198),
        (274, 156), (236, 168), (194, 154), (182, 206),
    ]
    fg.cel_poly(spike_hair, fill=EP.SPIKE_GREEN, shade=EP.SPIKE_GREEN_DARK, hi=EP.SPIKE_GREEN_HI, stroke=3.8)
    # Sleek Dark-Steel Galactic Pistol!
    fg.cel_poly([(386, 376), (414, 370), (432, 438), (398, 444)], fill=P.INK, hi=P.IRON, stroke=3.4)
    fg.cel_round_rect(384, 226, 422, 378, 6, fill=P.IRON_DARK, shade=P.INK, hi=P.STEEL_HI, stroke=3.6)
    for fy_o in (382, 396, 410):
        fg.cel_capsule(374, fy_o, 406, fy_o - 4, 8.5, fill=P.SKIN, shade=P.SKIN_DARK, stroke=2.6)
    fg.cel_poly(star_polygon(404, 204, 4, 18, 5, 0), fill=EP.NEON_CYAN, outline=P.INK, stroke=1.8)
    _finalize_portrait(base, fg, mask, portraits_dir / "espike_espacial.png")

    # 22. don_centauro: Revolutionary wide sombrero, prominent mustache, twin crossed bullet bandoliers, khaki jacket, carbine rifle
    base, mask = _create_western_portrait_base(P.MESA_MID, P.GOLD, P.SAND_HI)
    fg = base.new_layer()
    _draw_portrait_shoulders(
        fg, shirt_col=EP.KHAKI, shirt_shade=EP.KHAKI_DARK, shirt_hi=EP.KHAKI_HI,
        scarf_col=P.CRIMSON, scarf_shade=P.CRIMSON_DARK,
    )
    # Twin Crossed Brass-Bullet Bandoliers across Khaki Chest!
    fg.stroke_polyline([(118, 314), (364, 466)], color=P.LEATHER_DARK, width=16.0)
    fg.stroke_polyline([(374, 314), (128, 466)], color=P.LEATHER_DARK, width=16.0)
    for t_step in range(7):
        bx1 = 136 + t_step * 34
        by1 = 326 + t_step * 21
        fg.cel_capsule(bx1 - 6, by1 + 8, bx1 + 6, by1 - 8, 4.2, fill=P.GOLD, hi=P.GOLD_HI, stroke=1.6)
        bx2 = 356 - t_step * 34
        fg.cel_capsule(bx2 - 6, by1 - 8, bx2 + 6, by1 + 8, 4.2, fill=P.GOLD, hi=P.GOLD_HI, stroke=1.6)
    _draw_portrait_head_and_eyes(fg, brow_col=P.INK, expression="grin")
    # Prominent sweeping revolutionary handlebar mustache
    fg.cel_poly(
        [(182, 248), (232, 232), (256, 238), (288, 232), (334, 250), (312, 268), (256, 252), (206, 268)],
        fill=P.INK, stroke=2.8,
    )
    _draw_portrait_cowboy_hat(
        fg, cx=248, cy=142, crown_col=EP.KHAKI, crown_shade=EP.KHAKI_DARK, crown_hi=P.SAND_HI,
        brim_col=P.SAND_MID, brim_hi=P.SAND_HI, band_col=P.CRIMSON, style="sombrero",
    )
    # Classic Wooden Revolutionary Carbine Rifle!
    fg.cel_poly([(358, 452), (388, 382), (414, 394), (386, 464)], fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=3.4)
    fg.cel_capsule(396, 386, 452, 168, 9.0, fill=P.IRON_DARK, shade=P.INK, hi=P.STEEL_HI, stroke=3.4)
    fg.cel_capsule(394, 386, 426, 272, 10.5, fill=P.WOOD_LIGHT, shade=P.WOOD_MID, stroke=3.0)
    for fy_o in (378, 392, 406):
        fg.cel_capsule(372, fy_o, 404, fy_o - 4, 8.5, fill=P.SKIN, shade=P.SKIN_DARK, stroke=2.6)
    _finalize_portrait(base, fg, mask, portraits_dir / "don_centauro.png")

    print("[Portraits22] Generated all 22 unique 512x512 RGBA Western portraits.")


# ===========================================================================
# 4. 22 UNIQUE 8-DIRECTIONAL CHARACTER SPRITESHEETS (`512x512` = 8x8 `64x64`)
# ===========================================================================

DIR_VECTORS_8: list[tuple[float, float]] = [
    (0.0, 1.0),       # Row 0: down (S)
    (0.707, 0.707),   # Row 1: downRight (SE)
    (1.0, 0.0),       # Row 2: right (E)
    (0.707, -0.707),  # Row 3: upRight (NE)
    (0.0, -1.0),      # Row 4: up (N)
    (-0.707, -0.707), # Row 5: upLeft (NW)
    (-1.0, 0.0),      # Row 6: left (W)
    (-0.707, 0.707),  # Row 7: downLeft (SW)
]


@dataclass(frozen=True)
class ExpansionHeroSpec:
    hero_id: str
    skin: RGBA
    skin_shade: RGBA
    shirt: RGBA
    shirt_shade: RGBA
    pants: RGBA
    pants_shade: RGBA
    boot_col: RGBA = P.LEATHER_DARK
    vest_col: RGBA | None = None
    poncho_col: RGBA | None = None
    poncho_trim: RGBA = P.GOLD_HI
    cape_col: RGBA | None = None
    long_coat: RGBA | None = None
    scarf: RGBA | None = None
    hat_style: str = "classic"  # classic | tall | sombrero | cordobes | bowler | straw | none
    hat_crown: RGBA = P.WOOD_MID
    hat_brim: RGBA = P.WOOD_DARK
    hat_band: RGBA = P.LEATHER_DARK
    hat_feather: bool = False
    hair_style: str = "short_dark"  # short_dark | messy_dark | braids_red | pompadour_red | long_dark | spiky_blond | twotone_bw | messy_green | blond_locks | grey_grizzled
    hair_col: RGBA = P.WOOD_DEEP
    eye_col: RGBA = P.INK
    mustache_col: RGBA | None = None
    giant_orange_mustache: bool = False
    beard_col: RGBA | None = None
    cheek_scars: bool = False
    domino_mask: bool = False
    eyepatch: bool = False
    mouth_bandana: bool = False
    yellow_glasses: bool = False
    dorsal_spines: bool = False
    cyber_left_arm: bool = False
    giant_gold_buckle: bool = False
    stove_plate: bool = False
    crossed_bandoliers: bool = False
    back_banjo: bool = False
    hoverboard_feet: bool = False
    shiny_boots: bool = False
    stocky: bool = False
    weapon_kind: str = "revolver"


EXPANSION_HERO_SPECS: list[ExpansionHeroSpec] = [
    ExpansionHeroSpec(
        hero_id="juan_marston",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.BONE, shirt_shade=P.BONE_DARK,
        pants=P.WOOD_DARK, pants_shade=P.WOOD_DEEP,
        vest_col=P.DENIM_DARK, scarf=P.CRIMSON,
        hat_crown=P.IRON_DARK, hat_brim=P.WOOD_DEEP, hat_band=P.LEATHER,
        hair_style="messy_dark", cheek_scars=True,
        weapon_kind="sawed_off",
    ),
    ExpansionHeroSpec(
        hero_id="vaquerita_yodel",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.WHITE, shirt_shade=P.BONE_DARK,
        pants=P.LEATHER, pants_shade=P.LEATHER_DARK,
        vest_col=P.GOLD, scarf=P.TURQUOISE,
        hat_style="tall", hat_crown=P.CRIMSON, hat_brim=P.CRIMSON_DARK, hat_band=P.FIRE_YELLOW,
        hair_style="braids_red", hair_col=EP.GINGER,
        weapon_kind="yodel_wave",
    ),
    ExpansionHeroSpec(
        hero_id="sam_bigotes",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.CRIMSON_DARK, shirt_shade=P.INK,
        pants=P.IRON_DARK, pants_shade=P.INK,
        vest_col=P.INK,
        hat_style="tall", hat_crown=P.SAND_MID, hat_brim=P.SAND_LIGHT, hat_band=P.INK,
        hair_col=EP.GINGER, giant_orange_mustache=True, stocky=True,
        weapon_kind="recoil_pistols",
    ),
    ExpansionHeroSpec(
        hero_id="cormano_rosa",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=EP.PINK, shirt_shade=EP.PINK_DARK,
        pants=P.IRON_DARK, pants_shade=P.INK,
        poncho_col=EP.PINK, poncho_trim=P.GOLD_HI,
        hat_style="sombrero", hat_crown=EP.PINK, hat_brim=EP.PINK_DARK, hat_band=P.GOLD,
        mustache_col=P.INK,
        weapon_kind="fan_shotgun",
    ),
    ExpansionHeroSpec(
        hero_id="polt_galan",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.WHITE, shirt_shade=P.BONE_DARK,
        pants=P.ROYAL_BLUE_DARK, pants_shade=P.INK,
        boot_col=P.LEATHER, vest_col=P.ROYAL_BLUE, scarf=P.CRIMSON,
        hat_style="none", hair_style="pompadour_red", hair_col=P.CRIMSON,
        shiny_boots=True,
        weapon_kind="dual_shiny",
    ),
    ExpansionHeroSpec(
        hero_id="sara_furia",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.SAND_LIGHT, shirt_shade=P.SAND_MID,
        pants=P.WOOD_DARK, pants_shade=P.WOOD_DEEP,
        scarf=P.INK,
        hat_crown=P.WOOD_DEEP, hat_brim=P.INK, hat_band=P.CRIMSON,
        hair_style="long_dark", hair_col=P.WOOD_DEEP,
        weapon_kind="repeater",
    ),
    ExpansionHeroSpec(
        hero_id="lucas_suertudo",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.FIRE_YELLOW, shirt_shade=P.GOLD,
        pants=P.DENIM, pants_shade=P.DENIM_DARK,
        boot_col=P.WOOD_MID, vest_col=P.INK, scarf=P.CRIMSON,
        hat_style="tall", hat_crown=P.WHITE, hat_brim=P.BONE_HI, hat_band=P.LEATHER_DARK,
        hair_col=P.INK,
        weapon_kind="lightning_gun",
    ),
    ExpansionHeroSpec(
        hero_id="jessie_mediodia",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.IRON_DARK, shirt_shade=P.INK,
        pants=P.WOOD_DARK, pants_shade=P.WOOD_DEEP,
        poncho_col=P.CRIMSON, poncho_trim=P.SAND_HI,
        hat_crown=P.WOOD_MID, hat_brim=P.WOOD_DARK, hat_band=P.GOLD,
        beard_col=P.WOOD_DARK, cyber_left_arm=True, giant_gold_buckle=True,
        weapon_kind="flashbang_revolver",
    ),
    ExpansionHeroSpec(
        hero_id="chupacabras",
        skin=EP.CRYPTID, skin_shade=EP.CRYPTID_DARK,
        shirt=EP.CRYPTID, shirt_shade=EP.CRYPTID_DARK,
        pants=EP.CRYPTID_DARK, pants_shade=P.INK,
        boot_col=EP.CRYPTID_DARK,
        hat_style="straw", hat_crown=EP.BLOND, hat_brim=P.SAND_MID, hat_band=P.LEATHER,
        eye_col=P.CRIMSON_HI, dorsal_spines=True,
        weapon_kind="claws",
    ),
    ExpansionHeroSpec(
        hero_id="don_planes",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.CRIMSON, shirt_shade=P.CRIMSON_DARK,
        pants=P.INK, pants_shade=P.INK,
        vest_col=P.INK, scarf=P.WHITE,
        hat_style="bowler", hat_crown=P.INK, hat_brim=P.INK, hat_band=P.CRIMSON,
        mustache_col=P.INK,
        weapon_kind="money_bag",
    ),
    ExpansionHeroSpec(
        hero_id="buster_cantante",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.WHITE, shirt_shade=P.BONE,
        pants=P.WHITE, pants_shade=P.BONE_DARK,
        boot_col=P.BONE, scarf=P.GOLD_HI,
        hat_style="tall", hat_crown=P.WHITE, hat_brim=P.BONE_HI, hat_band=P.GOLD,
        back_banjo=True,
        weapon_kind="mirror_revolver",
    ),
    ExpansionHeroSpec(
        hero_id="vaquero_antifaz",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.DENIM_HI, shirt_shade=P.DENIM,
        pants=P.DENIM_DARK, pants_shade=P.INK,
        boot_col=P.INK, scarf=P.CRIMSON,
        hat_crown=P.WHITE, hat_brim=P.BONE_HI, hat_band=P.INK,
        domino_mask=True,
        weapon_kind="silver_dual",
    ),
    ExpansionHeroSpec(
        hero_id="gallo_tuerto",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=EP.DUSTER, shirt_shade=EP.DUSTER_DARK,
        pants=P.WOOD_DARK, pants_shade=P.INK,
        long_coat=EP.DUSTER, scarf=P.SAND_DARK,
        hat_style="straw", hat_crown=P.WOOD_DARK, hat_brim=P.WOOD_DEEP, hat_band=P.LEATHER,
        hair_style="grey_grizzled", hair_col=EP.DUSTER_HI,
        beard_col=EP.DUSTER_HI, eyepatch=True,
        weapon_kind="winchester_spin",
    ),
    ExpansionHeroSpec(
        hero_id="el_zorrillo",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.INK, shirt_shade=P.INK,
        pants=P.INK, pants_shade=P.INK,
        boot_col=P.INK, cape_col=P.INK, scarf=P.GOLD,
        hat_style="cordobes", hat_crown=P.INK, hat_brim=P.INK, hat_band=P.GOLD,
        domino_mask=True, mustache_col=P.INK,
        weapon_kind="rapier_whip",
    ),
    ExpansionHeroSpec(
        hero_id="martin_futuro",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.DENIM, shirt_shade=P.DENIM_DARK,
        pants=P.DENIM_DARK, pants_shade=P.INK,
        poncho_col=P.MESA_LIGHT, poncho_trim=P.SAND_HI,
        hat_crown=P.SAND_DARK, hat_brim=P.SAND_MID, hat_band=P.LEATHER,
        hair_col=P.WOOD_MID, stove_plate=True, hoverboard_feet=True,
        weapon_kind="hover_gun",
    ),
    ExpansionHeroSpec(
        hero_id="fierro_negro",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.IRON_DARK, shirt_shade=P.INK,
        pants=P.INK, pants_shade=P.INK,
        vest_col=P.LEATHER_DARK,
        hat_crown=P.INK, hat_brim=P.INK, hat_band=P.GOLD_DARK,
        eye_col=P.FIRE_YELLOW, mouth_bandana=True,
        weapon_kind="coin_revolver",
    ),
    ExpansionHeroSpec(
        hero_id="doc_feriado",
        skin=EP.PALE_SKIN, skin_shade=EP.PALE_SKIN_DARK,
        shirt=P.WHITE, shirt_shade=P.BONE_DARK,
        pants=P.INK, pants_shade=P.INK,
        vest_col=P.CRIMSON_DARK, long_coat=P.INK, scarf=P.INK,
        hat_style="bowler", hat_crown=P.INK, hat_brim=P.INK, hat_band=P.GOLD_DARK,
        mustache_col=P.INK,
        weapon_kind="derringers",
    ),
    ExpansionHeroSpec(
        hero_id="caballo_entero",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.SKIN, shirt_shade=P.SKIN_DARK,
        pants=P.LEATHER_DARK, pants_shade=P.WOOD_DEEP,
        vest_col=P.LEATHER, scarf=P.VIOLET,
        hat_crown=P.SAND_MID, hat_brim=P.SAND_LIGHT, hat_band=P.LEATHER_DARK, hat_feather=True,
        hair_style="blond_locks", hair_col=EP.BLOND,
        weapon_kind="spectral_pistol",
    ),
    ExpansionHeroSpec(
        hero_id="tifon_rojo",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.CRIMSON, shirt_shade=P.CRIMSON_DARK,
        pants=P.IRON_DARK, pants_shade=P.INK,
        long_coat=P.CRIMSON,
        hat_style="none", hair_style="spiky_blond", hair_col=EP.BLOND,
        yellow_glasses=True,
        weapon_kind="colossal_revolver",
    ),
    ExpansionHeroSpec(
        hero_id="botas_acero",
        skin=EP.PALE_SKIN, skin_shade=P.STEEL,
        shirt=P.STEEL, shirt_shade=P.IRON_DARK,
        pants=P.INK, pants_shade=P.INK,
        boot_col=P.STEEL_DARK, vest_col=P.INK,
        hat_crown=P.INK, hat_brim=P.CRIMSON_DARK, hat_band=P.STEEL_HI,
        hair_style="twotone_bw", eye_col=P.CRIMSON_HI,
        weapon_kind="cyborg_cannon",
    ),
    ExpansionHeroSpec(
        hero_id="espike_espacial",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=P.FIRE_YELLOW, shirt_shade=P.GOLD_DARK,
        pants=P.ROYAL_BLUE_DARK, pants_shade=P.INK,
        vest_col=P.ROYAL_BLUE,
        hat_style="none", hair_style="messy_green", hair_col=EP.SPIKE_GREEN,
        weapon_kind="galactic_pistol",
    ),
    ExpansionHeroSpec(
        hero_id="don_centauro",
        skin=P.SKIN, skin_shade=P.SKIN_DARK,
        shirt=EP.KHAKI, shirt_shade=EP.KHAKI_DARK,
        pants=EP.KHAKI_DARK, pants_shade=P.WOOD_DEEP,
        scarf=P.CRIMSON,
        hat_style="sombrero", hat_crown=EP.KHAKI, hat_brim=P.SAND_MID, hat_band=P.CRIMSON,
        mustache_col=P.INK, crossed_bandoliers=True,
        weapon_kind="carbine",
    ),
]


def _draw_expansion_weapon_prop(
    fg: CartoonCanvas,
    kind: str,
    hx: float,
    hy: float,
    vx: float,
    vy: float,
    frame: int,
) -> None:
    ax = vx if abs(vx) > 0.1 else 0.62
    ay = vy * 0.65
    mag = max(1e-4, math.hypot(ax, ay))
    ax, ay = ax / mag, ay / mag

    if kind == "sawed_off":
        ex, ey = hx + ax * 12.0, hy + ay * 10.5
        fg.cel_capsule(hx, hy, ex, ey, 2.7, fill=P.IRON, shade=P.INK, hi=P.STEEL_HI, stroke=1.5)
    elif kind == "yodel_wave":
        r_w = 4.2 + (frame % 2) * 1.8
        fg.cel_ellipse(hx + ax * 7.5, hy + ay * 5.0 - 2.0, r_w, r_w, fill=P.TRANSPARENT, outline=P.GOLD_HI, stroke=1.8)
    elif kind in ("recoil_pistols", "dual_shiny", "silver_dual", "derringers"):
        length = 7.5 if kind == "derringers" else 10.5
        col = P.WHITE if kind in ("dual_shiny", "silver_dual") else P.STEEL
        ex, ey = hx + ax * length, hy + ay * length
        fg.cel_capsule(hx, hy, ex, ey, 2.1, fill=col, shade=P.STEEL_DARK, hi=P.WHITE, stroke=1.5)
        if kind == "recoil_pistols" and frame % 2 == 1:
            fg.cel_ellipse(ex + ax * 2.5, ey + ay * 2.5, 2.6, 2.6, fill=P.FIRE_YELLOW, stroke=1.0)
    elif kind == "fan_shotgun":
        ex, ey = hx + ax * 13.0, hy + ay * 11.0
        fg.cel_capsule(hx, hy, ex, ey, 2.4, fill=P.STEEL, shade=P.STEEL_DARK, stroke=1.5)
        fg.cel_ellipse(ex, ey, 3.0, 3.0, fill=P.GOLD, stroke=1.3)
    elif kind in ("repeater", "winchester_spin", "carbine"):
        ex, ey = hx + ax * 15.5, hy + ay * 13.5
        fg.cel_capsule(hx - ax * 2.5, hy - ay * 2.0, ex, ey, 2.1, fill=P.STEEL_DARK, shade=P.INK, hi=P.STEEL_HI, stroke=1.5)
        fg.cel_capsule(hx, hy, hx + ax * 6.5, hy + ay * 5.5, 2.3, fill=P.WOOD_MID if kind != "repeater" else P.GOLD, stroke=1.3)
    elif kind == "lightning_gun":
        ex, ey = hx + ax * 10.5, hy + ay * 10.5
        fg.cel_capsule(hx, hy, ex, ey, 2.1, fill=P.STEEL_HI, shade=P.STEEL, stroke=1.5)
        fg.stroke_polyline([(ex, ey), (ex + ax * 5.5, ey - 3.0)], color=P.FIRE_YELLOW, width=1.8)
    elif kind == "flashbang_revolver":
        ex, ey = hx + ax * 10.5, hy + ay * 10.5
        fg.cel_capsule(hx, hy, ex, ey, 2.2, fill=P.STEEL, shade=P.INK, stroke=1.5)
    elif kind == "claws":
        for off in (-2.2, 0.5, 3.0):
            fg.stroke_polyline([(hx, hy + off * 0.5), (hx + ax * 8.5, hy + ay * 7.5 + off)], color=P.BONE_HI, width=1.8)
    elif kind == "money_bag":
        bx, by = hx + ax * 5.5, hy + ay * 4.5 + 1.5
        fg.cel_ellipse(bx, by, 5.2, 5.6, fill=P.SAND_LIGHT, shade=P.SAND_DARK, hi=P.GOLD_HI, stroke=1.6)
        fg.cel_ellipse(bx, by - 6.0, 2.0, 2.0, fill=P.FIRE_YELLOW, stroke=1.0)
    elif kind == "mirror_revolver":
        ex, ey = hx + ax * 10.0, hy + ay * 10.0
        fg.cel_capsule(hx, hy, ex, ey, 2.1, fill=P.STEEL_HI, shade=P.STEEL, stroke=1.5)
    elif kind == "rapier_whip":
        ex, ey = hx + ax * 16.5, hy + ay * 14.0
        fg.stroke_polyline([(hx, hy), (ex, ey)], color=P.INK, width=3.2)
        fg.stroke_polyline([(hx, hy), (ex, ey)], color=P.STEEL_HI, width=1.6)
        fg.cel_ellipse(hx + ax * 2.0, hy + ay * 2.0, 2.6, 2.6, fill=P.GOLD, stroke=1.2)
    elif kind == "spectral_pistol":
        ex, ey = hx + ax * 11.0, hy + ay * 10.5
        fg.cel_capsule(hx, hy, ex, ey, 2.4, fill=EP.NEON_CYAN, shade=EP.SPECTRAL_VIOLET, hi=P.WHITE, stroke=1.5)
    elif kind == "colossal_revolver":
        ex, ey = hx + ax * 15.0, hy + ay * 13.0
        fg.cel_capsule(hx, hy, ex, ey, 3.1, fill=P.STEEL_HI, shade=P.STEEL_DARK, hi=P.WHITE, stroke=1.7)
    elif kind == "cyborg_cannon":
        ex, ey = hx + ax * 12.5, hy + ay * 11.0
        fg.cel_capsule(hx - ax * 2.0, hy - ay * 1.5, ex, ey, 3.4, fill=P.IRON_DARK, shade=P.INK, hi=P.STEEL_HI, stroke=1.7)
        fg.cel_ellipse(ex, ey, 2.2, 2.2, fill=EP.NEON_CYAN, stroke=1.0)
    else:
        ex, ey = hx + ax * 10.5, hy + ay * 10.5
        col_g = P.IRON_DARK if kind in ("coin_revolver", "galactic_pistol") else P.STEEL
        fg.cel_capsule(hx, hy, ex, ey, 2.1, fill=col_g, shade=P.INK, hi=P.STEEL_HI, stroke=1.5)


def _render_chupacabras_beast_frame(dir_idx: int, frame: int) -> Image.Image:
    """Dedicated 8-directional Cartoon 2D sprite renderer for El Chupacabras
    faithfully matching `assets/images/ui/portraits/new_character_portraits/Chupacabras.png`:
    hunched ash-brown beast (no hat/clothes), huge crimson-lined pointed bat ears,
    tall swept-back spiky head crest & dorsal spines, glowing red slitted eyes,
    snarling fanged snout, and oversized curved ivory talons on both hands.
    """
    vx, vy = DIR_VECTORS_8[dir_idx]
    is_walk = frame >= 4
    step_idx = frame % 4

    if not is_walk:
        bob = [0.0, -1.4, -0.5, 0.9][step_idx]
        phase_sin = [0.0, 0.25, 0.0, -0.25][step_idx]
        blink = step_idx == 2
        jaw_open = 1.0 + (0.6 if step_idx in (1, 3) else 0.0)
    else:
        bob = [-2.0, 1.1, -2.0, 1.1][step_idx]
        phase_sin = [1.0, 0.0, -1.0, 0.0][step_idx]
        blink = False
        jaw_open = 1.5

    HIDE: RGBA = (118, 98, 90, 255)
    HIDE_DARK: RGBA = (68, 52, 48, 255)
    HIDE_DEEP: RGBA = (44, 33, 30, 255)
    HIDE_HI: RGBA = (168, 142, 132, 255)
    QUILL_HI: RGBA = (206, 174, 168, 255)
    EAR_RED: RGBA = (178, 42, 36, 255)
    EAR_RED_DARK: RGBA = (108, 22, 20, 255)
    EYE_RED: RGBA = (246, 38, 26, 255)
    CLAW: RGBA = (228, 198, 154, 255)
    CLAW_DARK: RGBA = (170, 132, 88, 255)
    CLAW_HI: RGBA = (252, 238, 210, 255)

    c = CartoonCanvas(64, 64, scale=4)
    c.ground_shadow(32, 58.5, 15.5, 4.6, alpha=105)
    fg = c.new_layer()

    cx = 32.0 - vx * 1.0  # slight predatory forward lean toward vx
    hip_y = 43.5 + bob

    # --- 1. Digitigrade Beast Legs & Taloned Feet ---
    leg_sep_x = 5.0 * (1.0 - abs(vx) * 0.52)
    l_dx = -leg_sep_x + vx * phase_sin * 5.8
    r_dx = leg_sep_x - vx * phase_sin * 5.8
    l_lift = max(0.0, phase_sin) * (3.8 if abs(vy) > 0.4 else 1.8)
    r_lift = max(0.0, -phase_sin) * (3.8 if abs(vy) > 0.4 else 1.8)
    l_dy = vy * phase_sin * 2.4 - l_lift
    r_dy = -vy * phase_sin * 2.4 - r_lift

    leg_order = [("L", l_dx, l_dy), ("R", r_dx, r_dy)]
    leg_order.sort(key=lambda item: item[2])

    for side, dx_off, dy_off in leg_order:
        fx = cx + dx_off
        fy = 56.2 + dy_off
        l_col = HIDE if side == "R" else HIDE_DARK
        knee_x = cx + dx_off * 0.72 - vx * 1.4
        knee_y = (hip_y + fy) * 0.5 + 0.8
        fg.cel_capsule(cx + dx_off * 0.45, hip_y, knee_x, knee_y, 3.5, fill=l_col, shade=HIDE_DEEP, stroke=1.7)
        fg.cel_capsule(knee_x, knee_y, fx, fy - 2.2, 2.8, fill=l_col, shade=HIDE_DEEP, stroke=1.6)
        # Clawed beast paw
        toe_dir = vx if abs(vx) > 0.25 else (0.35 if side == "R" else -0.35)
        fg.cel_ellipse(fx + toe_dir * 1.6, fy - 1.2, 4.2, 2.5, fill=HIDE_DARK, shade=HIDE_DEEP, stroke=1.5)
        for tc_off in (-1.8, 0.8):
            fg.cel_poly(
                [
                    (fx + toe_dir * 2.5 + tc_off * 0.4, fy - 2.2),
                    (fx + toe_dir * 6.2 + tc_off, fy + 0.6),
                    (fx + toe_dir * 2.0 + tc_off * 0.4, fy + 0.4),
                ],
                fill=CLAW, shade=CLAW_DARK, stroke=1.1,
            )

    # --- 2. Back Arm with Curved Talons (drawn behind torso) ---
    arm_swing = phase_sin * 3.8
    back_sgn = -1.0 if vx >= 0 else 1.0
    sh_back_x = cx + back_sgn * (7.2 if abs(vx) < 0.8 else 2.2)
    sh_back_y = 31.8 + bob
    hand_back_x = sh_back_x + back_sgn * 3.5 + vx * (3.2 - arm_swing * 0.6)
    hand_back_y = 40.5 + bob + vy * 1.8 - arm_swing * 0.3
    fg.cel_capsule(sh_back_x, sh_back_y, hand_back_x, hand_back_y, 3.2, fill=HIDE_DARK, shade=HIDE_DEEP, stroke=1.7)
    fg.cel_ellipse(hand_back_x, hand_back_y, 2.9, 2.6, fill=HIDE, shade=HIDE_DARK, stroke=1.4)
    claw_dir_bx = vx if abs(vx) > 0.3 else back_sgn * 0.72
    for c_idx, c_off in enumerate((-2.8, 0.2, 3.2)):
        tip_x = hand_back_x + claw_dir_bx * (9.2 - abs(c_idx - 1) * 0.8)
        tip_y = hand_back_y + 6.2 + c_off * 0.65
        fg.cel_poly(
            [
                (hand_back_x - 1.4, hand_back_y - 0.8 + c_off * 0.35),
                (tip_x, tip_y),
                (hand_back_x + 1.8, hand_back_y + 2.0 + c_off * 0.35),
            ],
            fill=CLAW_HI, shade=CLAW, outline=P.INK, stroke=1.2,
        )

    # --- 3. Dorsal Spines (when seen from side or back) & Hunched Muscular Beast Torso ---
    torso_w = 18.2 - abs(vx) * 2.8
    if abs(vx) > 0.35 and vy >= -0.35:
        # Side-profile jagged dorsal spines down the arched back!
        sp_bx = cx - vx * (torso_w * 0.46)
        for sp_y, sp_len in ((27.0, 8.5), (32.2, 7.8), (37.4, 6.8), (42.0, 5.2)):
            fg.cel_poly(
                [
                    (sp_bx, sp_y - 2.6 + bob),
                    (sp_bx - vx * sp_len, sp_y - 4.8 + bob),
                    (sp_bx + vx * 1.2, sp_y + 2.4 + bob),
                ],
                fill=HIDE, shade=HIDE_DARK, hi=QUILL_HI, stroke=1.5,
            )

    # Hunched beast chest & torso (organic fur shading, no clothes)
    fg.cel_poly(
        [
            (cx - torso_w * 0.54, 28.5 + bob),
            (cx + torso_w * 0.54, 28.5 + bob),
            (cx + torso_w * 0.42, 44.5 + bob),
            (cx - torso_w * 0.42, 44.5 + bob),
        ],
        fill=HIDE, shade=HIDE_DARK, hi=HIDE_HI, stroke=1.9,
    )
    if vy >= -0.15:
        fg.cel_ellipse(
            cx + vx * 1.4, 34.8 + bob, torso_w * 0.28, 4.4,
            fill=HIDE_HI, shade=HIDE, outline=None, stroke=0.0,
        )
    else:
        # Back view: prominent row of jagged spinal quills down the center of the back!
        for sp_y, sp_w in ((28.0, 4.2), (33.0, 3.8), (38.0, 3.3), (42.5, 2.7)):
            fg.cel_poly(
                [
                    (cx - sp_w - vx * 1.5, sp_y + 2.5 + bob),
                    (cx - vx * 3.5, sp_y - 4.8 + bob),
                    (cx + sp_w - vx * 1.5, sp_y + 2.5 + bob),
                ],
                fill=HIDE_HI, shade=HIDE_DARK, hi=QUILL_HI, stroke=1.5,
            )

    # --- 4. Cryptid Head, Swept-Back Spiky Crest, Huge Crimson-Lined Bat Ears, Red Eyes & Fangs ---
    head_x = cx + vx * 2.2
    head_y = 21.2 + bob

    # Back-swept crown quills/crest (signature spiky silhouette from Chupacabras.png!)
    crest_dir = -vx if abs(vx) > 0.3 else 0.0
    crest_spikes = [
        (head_x - 7.5, head_y - 2.0),
        (head_x - 10.5 + crest_dir * 4.5, head_y - 10.5),
        (head_x - 4.8, head_y - 5.8),
        (head_x - 4.5 + crest_dir * 6.5, head_y - 14.8),
        (head_x - 0.5, head_y - 7.2),
        (head_x + 1.2 + crest_dir * 6.0, head_y - 15.6),
        (head_x + 4.2, head_y - 6.2),
        (head_x + 8.5 + crest_dir * 4.2, head_y - 11.8),
        (head_x + 7.8, head_y - 2.0),
    ]
    fg.cel_poly(crest_spikes, fill=HIDE, shade=HIDE_DARK, hi=QUILL_HI, stroke=1.8)

    # Huge pointed Bat/Wolf Ears with Crimson Inner Ear Membrane!
    if abs(vx) > 0.82:
        # Side view: back ear + prominent near ear with crimson membrane & notch
        ear_bx = head_x - vx * 2.0
        fg.cel_poly(
            [
                (ear_bx - 2.5, head_y - 2.5),
                (ear_bx - vx * 11.5, head_y - 12.8),
                (ear_bx + 3.0, head_y + 1.5),
            ],
            fill=HIDE, shade=HIDE_DARK, hi=HIDE_HI, stroke=1.8,
        )
        fg.cel_poly(
            [
                (ear_bx - 1.2, head_y - 1.8),
                (ear_bx - vx * 8.8, head_y - 9.8),
                (ear_bx + 1.6, head_y + 0.6),
            ],
            fill=EAR_RED, shade=EAR_RED_DARK, stroke=1.1,
        )
    else:
        for sgn in (-1.0, 1.0):
            ex_base = head_x + sgn * 6.8 - vx * 0.8
            tip_x = head_x + sgn * 16.5 - vx * 1.4
            tip_y = head_y - 11.2
            fg.cel_poly(
                [
                    (ex_base - sgn * 1.2, head_y - 4.5),
                    (tip_x, tip_y),
                    (head_x + sgn * 12.2, head_y - 1.5),
                    (ex_base, head_y + 2.2),
                ],
                fill=HIDE, shade=HIDE_DARK, hi=HIDE_HI, stroke=1.8,
            )
            if vy >= -0.35:
                fg.cel_poly(
                    [
                        (ex_base + sgn * 0.4, head_y - 3.0),
                        (head_x + sgn * 13.8 - vx * 1.0, head_y - 8.8),
                        (ex_base + sgn * 1.2, head_y + 0.8),
                    ],
                    fill=EAR_RED, shade=EAR_RED_DARK, stroke=1.1,
                )

    # Cheek fur tufts & angular skull
    cheek_poly = [
        (head_x - 9.2, head_y - 3.5),
        (head_x, head_y - 7.8),
        (head_x + 9.2, head_y - 3.5),
        (head_x + 11.2, head_y + 1.2),
        (head_x + 7.8, head_y + 5.8),
        (head_x, head_y + 8.2),
        (head_x - 7.8, head_y + 5.8),
        (head_x - 11.2, head_y + 1.2),
    ]
    fg.cel_poly(cheek_poly, fill=HIDE, shade=HIDE_DARK, hi=HIDE_HI, stroke=1.9)

    if vy >= -0.28:
        face_x = head_x + vx * 3.8
        eye_y = head_y - 0.6 + vy * 0.6

        # Projecting beast snout & snarling fanged jaw!
        snout_x = face_x + vx * 4.4
        snout_y = head_y + 4.4 + vy * 1.0
        # Crimson open mouth cavity
        fg.cel_poly(
            [
                (face_x - 5.2, snout_y - 1.2),
                (snout_x + 5.2, snout_y - 1.2),
                (snout_x + 3.6, snout_y + 3.6 + jaw_open),
                (face_x - 3.6, snout_y + 3.6 + jaw_open),
            ],
            fill=EAR_RED, shade=P.INK, stroke=1.5,
        )
        # Sharp ivory upper & lower fangs!
        for fx_off in (-3.2, -0.8, 1.6, 3.6):
            fx_pos = (face_x + snout_x) * 0.5 + fx_off
            fg.cel_poly(
                [(fx_pos - 1.0, snout_y - 1.0), (fx_pos, snout_y + 2.2), (fx_pos + 1.0, snout_y - 1.0)],
                fill=CLAW_HI, outline=P.INK, stroke=0.9,
            )
        # Upper snout bridge with hooked nose tip
        fg.cel_poly(
            [
                (face_x - 5.6, head_y + 0.8),
                (snout_x, head_y + 0.2),
                (snout_x + 5.6, head_y + 2.4),
                (snout_x + vx * 2.2, snout_y + 0.4),
                (face_x - 5.2, snout_y - 0.4),
            ],
            fill=HIDE, shade=HIDE_DARK, hi=HIDE_HI, stroke=1.6,
        )

        # Glowing Crimson-Red Slitted Eyes + Fierce Furrowed Brow!
        if abs(vx) > 0.84:
            ex = face_x + vx * 1.8
            if blink:
                fg.stroke_polyline([(ex - 2.4, eye_y), (ex + 2.4, eye_y)], color=P.INK, width=1.6)
            else:
                fg.cel_poly(
                    [(ex - 2.8, eye_y - 1.6), (ex + 2.8, eye_y - 0.4), (ex + 1.8, eye_y + 2.4), (ex - 2.4, eye_y + 1.6)],
                    fill=EYE_RED, outline=P.INK, stroke=1.3,
                )
                fg.stroke_polyline([(ex + 0.3, eye_y - 1.2), (ex + 0.3, eye_y + 1.8)], color=P.INK, width=1.1)
        else:
            for sgn in (-1.0, 1.0):
                ex = face_x + sgn * 3.8
                if blink:
                    fg.stroke_polyline([(ex - 2.2, eye_y), (ex + 2.2, eye_y)], color=P.INK, width=1.6)
                else:
                    fg.cel_poly(
                        [
                            (ex - sgn * 2.8, eye_y - 2.0),
                            (ex + sgn * 2.6, eye_y - 0.5),
                            (ex + sgn * 2.2, eye_y + 2.2),
                            (ex - sgn * 2.0, eye_y + 1.6),
                        ],
                        fill=EYE_RED, outline=P.INK, stroke=1.3,
                    )
                    fg.stroke_polyline([(ex, eye_y - 1.1), (ex, eye_y + 1.7)], color=P.INK, width=1.1)
                # Angry scowling brow ridge
                fg.stroke_polyline(
                    [(ex - sgn * 3.2, eye_y - 2.8), (ex + sgn * 2.4, eye_y - 0.9)],
                    color=P.INK, width=1.8,
                )

    # --- 5. Front Slash Arm with Oversized Curved Ivory Talons ---
    front_sgn = 1.0 if vx >= 0 else -1.0
    sh_front_x = cx + front_sgn * (6.8 if abs(vx) < 0.8 else 1.8)
    sh_front_y = 32.2 + bob
    hand_front_x = sh_front_x + front_sgn * 3.8 + vx * (4.6 + arm_swing * 0.5)
    hand_front_y = 37.8 + bob + vy * 2.2 + arm_swing * 0.35
    if vy >= -0.78:
        fg.cel_capsule(sh_front_x, sh_front_y, hand_front_x, hand_front_y, 3.5, fill=HIDE, shade=HIDE_DARK, hi=HIDE_HI, stroke=1.8)
        fg.cel_ellipse(hand_front_x, hand_front_y, 3.3, 2.9, fill=HIDE_HI, shade=HIDE_DARK, stroke=1.5)
        claw_dir_fx = vx if abs(vx) > 0.25 else front_sgn * 0.85
        claw_dir_fy = vy * 0.50 + 0.65
        for c_idx, c_off in enumerate((-3.4, 0.0, 3.4)):
            tip_x = hand_front_x + claw_dir_fx * (10.6 - abs(c_idx - 1) * 0.9) + c_off * 0.28
            tip_y = hand_front_y + claw_dir_fy * 8.2 + c_off * 0.95
            fg.cel_poly(
                [
                    (hand_front_x - 1.5, hand_front_y - 0.8 + c_off * 0.38),
                    (tip_x, tip_y),
                    (hand_front_x + 1.9, hand_front_y + 2.2 + c_off * 0.38),
                ],
                fill=CLAW_HI, shade=CLAW, outline=P.INK, stroke=1.3,
            )

    c.composite(fg, outline_1x=0.9)
    return c.finalize()


def _render_colt_hero_frame(dir_idx: int, frame: int) -> Image.Image:
    """Dedicated 8-directional Cartoon 2D sprite renderer for Colt (`polt_galan`)
    matching `assets/images/ui/portraits/new_character_portraits/Polt.png`:
    dark charcoal-brown sheriff cowboy hat with golden 5-point Sheriff Star on crown,
    crimson-red hair + thick red mutton-chop sideburns, pale lilac-white rolled-sleeve
    shirt, dark charcoal-slate vest with gold chest Sheriff Star, cartridge bullet belt
    with gold buckle, dark wrist cuffs, shiny boots, and dual chunky silver revolvers.
    """
    vx, vy = DIR_VECTORS_8[dir_idx]
    is_walk = frame >= 4
    step_idx = frame % 4
    if not is_walk:
        bob = [0.0, -1.2, -0.5, 0.7][step_idx]
        phase_sin = 0.0
        blink = step_idx == 2
    else:
        bob = [-1.7, 0.9, -1.7, 0.9][step_idx]
        phase_sin = [1.0, 0.0, -1.0, 0.0][step_idx]
        blink = False

    RED_HAIR: RGBA = (224, 34, 38, 255)
    RED_DARK: RGBA = (152, 18, 24, 255)
    RED_HI: RGBA = (255, 86, 86, 255)
    HAT_CROWN: RGBA = (78, 56, 62, 255)
    HAT_BRIM: RGBA = (56, 38, 44, 255)
    HAT_HI: RGBA = (112, 84, 92, 255)
    LILAC: RGBA = (218, 210, 228, 255)
    LILAC_DARK: RGBA = (172, 162, 188, 255)
    VEST: RGBA = (58, 48, 66, 255)
    VEST_DARK: RGBA = (36, 28, 42, 255)
    PANTS: RGBA = (44, 38, 54, 255)

    c = CartoonCanvas(64, 64, scale=4)
    c.ground_shadow(32, 58.5, 14.5, 4.4, alpha=95)
    fg = c.new_layer()
    cx = 32.0
    hip_y = 43.0 + bob

    # 1. Legs & Shiny Lustrous Boots
    leg_sep_x = 4.2 * (1.0 - abs(vx) * 0.55)
    l_dx = -leg_sep_x + vx * phase_sin * 5.4
    r_dx = leg_sep_x - vx * phase_sin * 5.4
    l_lift = max(0.0, phase_sin) * (3.6 if abs(vy) > 0.5 else 1.5)
    r_lift = max(0.0, -phase_sin) * (3.6 if abs(vy) > 0.5 else 1.5)
    l_dy = vy * phase_sin * 2.3 - l_lift
    r_dy = -vy * phase_sin * 2.3 - r_lift
    leg_order = [("L", l_dx, l_dy), ("R", r_dx, r_dy)]
    leg_order.sort(key=lambda item: item[2])
    for side, dx_off, dy_off in leg_order:
        fx, fy = cx + dx_off, 56.0 + dy_off
        fg.cel_capsule(cx + dx_off * 0.55, hip_y, fx, fy - 3.2, 3.2, fill=PANTS if side == "R" else P.INK, shade=P.INK, stroke=1.7)
        toe_shift = vx * 2.5
        fg.cel_round_rect(
            fx - 3.6 + min(0.0, toe_shift), fy - 5.0, fx + 3.6 + max(0.0, toe_shift), fy + 1.3, 2.0,
            fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.WHITE, stroke=1.6,
        )

    # 2. Back Arm + Off-Hand Silver Six-Shooter
    arm_swing = phase_sin * 3.2
    back_sgn = -1.0 if vx >= 0 else 1.0
    back_arm_x = cx + back_sgn * (8.5 if abs(vx) < 0.8 else 2.5) - vx * arm_swing * 0.5
    back_arm_y = 38.2 + bob - vy * arm_swing * 0.35
    fg.cel_capsule(cx + back_sgn * 6.2, 31.8 + bob, back_arm_x, back_arm_y - 2.2, 3.2, fill=LILAC_DARK, shade=P.INK, stroke=1.7)
    fg.cel_capsule(back_arm_x, back_arm_y - 2.2, back_arm_x, back_arm_y + 0.8, 2.8, fill=VEST_DARK, stroke=1.4)
    fg.cel_ellipse(back_arm_x, back_arm_y + 1.4, 2.4, 2.3, fill=P.SKIN_DARK, stroke=1.4)
    b_ax = vx if abs(vx) > 0.25 else back_sgn * 0.85
    b_ay = vy * 0.55 + 0.2
    b_mag = max(1e-4, math.hypot(b_ax, b_ay))
    b_ax, b_ay = b_ax / b_mag, b_ay / b_mag
    fg.cel_capsule(back_arm_x, back_arm_y + 1.2, back_arm_x + b_ax * 10.5, back_arm_y + 1.2 + b_ay * 10.5, 2.3, fill=P.STEEL_HI, shade=P.STEEL_DARK, hi=P.WHITE, stroke=1.5)

    # 3. Torso: Lilac Shirt, Dark Charcoal Sheriff Vest + Gold Chest Star + Bullet Belt
    torso_w = 17.6 - abs(vx) * 2.8
    fg.cel_round_rect(cx - torso_w * 0.5, 28.5 + bob, cx + torso_w * 0.5, 44.5 + bob, 4.4, fill=LILAC, shade=LILAC_DARK, hi=P.WHITE, stroke=1.9)
    if vy >= -0.15:
        fg.cel_round_rect(cx - torso_w * 0.49, 29.0 + bob, cx - 1.8 + vx * 1.2, 42.2 + bob, 2.0, fill=VEST, shade=VEST_DARK, stroke=1.5)
        fg.cel_round_rect(cx + 1.8 + vx * 1.2, 29.0 + bob, cx + torso_w * 0.49, 42.2 + bob, 2.0, fill=VEST, shade=VEST_DARK, stroke=1.5)
        # Open lilac shirt V-collar
        fg.cel_poly([(cx - 3.8 + vx * 1.2, 28.6 + bob), (cx + 3.8 + vx * 1.2, 28.6 + bob), (cx + vx * 1.2, 34.8 + bob)], fill=LILAC, stroke=1.2)
        # Gold Sheriff Star on Colt's left chest (`+x` in portrait view)!
        star_x = cx + 4.4 + vx * 1.2
        if abs(star_x - cx) < torso_w * 0.44:
            fg.cel_poly(star_polygon(star_x, 34.8 + bob, 5, 3.1, 1.4, -math.pi / 2), fill=P.GOLD_HI, shade=P.GOLD_DARK, outline=P.INK, stroke=1.0)
    else:
        fg.cel_round_rect(cx - torso_w * 0.49, 29.0 + bob, cx + torso_w * 0.49, 42.2 + bob, 2.2, fill=VEST, shade=VEST_DARK, stroke=1.5)

    # Cartridge Bullet Belt + Bold Gold Buckle
    fg.cel_round_rect(cx - torso_w * 0.52, 41.0 + bob, cx + torso_w * 0.52, 45.0 + bob, 1.6, fill=P.LEATHER_DARK, shade=P.INK, stroke=1.5)
    for b_off in (-6.2, -4.0, 4.0, 6.2):
        if abs(b_off) < torso_w * 0.44:
            fg.stroke_polyline([(cx + b_off, 41.4 + bob), (cx + b_off, 44.4 + bob)], color=P.GOLD, width=1.4)
    if vy > -0.2:
        bx = cx + vx * 2.8
        fg.cel_round_rect(bx - 3.2, 40.6 + bob, bx + 3.2, 45.4 + bob, 1.1, fill=P.GOLD_HI, shade=P.GOLD_DARK, stroke=1.3)

    # 4. Head, Vibrant Crimson Hair & Mutton-Chop Sideburns, Dark Sheriff Hat with Gold Star!
    head_y = 21.8 + bob
    head_rx = 9.4 - abs(vx) * 0.7
    # Back/side crimson hair flare under hat brim
    fg.cel_poly(
        [
            (cx - 11.2, head_y - 2.5),
            (cx - 12.6, head_y + 3.5),
            (cx - 9.5, head_y + 7.6),
            (cx + 9.5, head_y + 7.6),
            (cx + 12.6, head_y + 3.5),
            (cx + 11.2, head_y - 2.5),
        ],
        fill=RED_HAIR, shade=RED_DARK, hi=RED_HI, stroke=1.6,
    )
    fg.cel_ellipse(cx, head_y, head_rx, 8.4, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=1.9)

    if vy >= -0.25:
        face_x = cx + vx * 3.5
        eye_y = head_y - 0.1 + vy * 0.6
        # Iconic thick crimson mutton-chop sideburns framing cheeks!
        if abs(vx) > 0.82:
            sb_x = cx - vx * 1.5
            fg.cel_round_rect(sb_x - 2.4, head_y - 1.5, sb_x + 2.6, head_y + 6.4, 1.8, fill=RED_HAIR, shade=RED_DARK, stroke=1.3)
        else:
            for sgn in (-1.0, 1.0):
                sb_x = cx + sgn * 7.2 + vx * 0.6
                fg.cel_round_rect(sb_x - 2.1, head_y - 1.5, sb_x + 2.1, head_y + 6.2, 1.6, fill=RED_HAIR, shade=RED_DARK, stroke=1.3)

        # Bold dark eyebrows + confident eyes + smirk
        if abs(vx) > 0.85:
            ex = cx + vx * 4.5
            fg.stroke_polyline([(ex - 2.0, eye_y - 2.4), (ex + 2.0, eye_y - 1.8)], color=P.INK, width=1.8)
            if blink:
                fg.stroke_polyline([(ex - 1.5, eye_y), (ex + 1.5, eye_y)], color=P.INK, width=1.4)
            else:
                fg.cel_ellipse(ex, eye_y + 0.3, 1.9, 2.1, fill=P.INK, stroke=0.8)
                fg.cel_ellipse(ex + 0.5, eye_y - 0.3, 0.7, 0.7, fill=P.WHITE, outline=None, stroke=0)
        else:
            for sgn in (-1.0, 1.0):
                ex = face_x + sgn * 3.1
                fg.stroke_polyline([(ex - sgn * 2.2, eye_y - 2.5), (ex + sgn * 1.8, eye_y - 1.6)], color=P.INK, width=1.8)
                if blink:
                    fg.stroke_polyline([(ex - 1.5, eye_y), (ex + 1.5, eye_y)], color=P.INK, width=1.4)
                else:
                    fg.cel_ellipse(ex, eye_y + 0.3, 1.9, 2.1, fill=P.INK, stroke=0.8)
                    fg.cel_ellipse(ex - 0.4, eye_y - 0.3, 0.7, 0.7, fill=P.WHITE, outline=None, stroke=0)
            fg.stroke_polyline([(face_x - 2.2, head_y + 4.3), (face_x + 2.6, head_y + 3.6)], color=P.INK, width=1.3)
    else:
        # Full crimson hair visible at the nape when facing UP!
        fg.cel_round_rect(cx - 9.4, head_y - 2.0, cx + 9.4, head_y + 7.8, 3.4, fill=RED_HAIR, shade=RED_DARK, hi=RED_HI, stroke=1.6)

    # Dark Charcoal-Brown Sheriff Cowboy Hat + Gold 5-Point Star on Crown!
    fg.cel_poly(
        [(cx - 9.8, 15.0 + bob), (cx - 7.4, 4.4 + bob), (cx, 6.0 + bob), (cx + 7.4, 4.4 + bob), (cx + 9.8, 15.0 + bob)],
        fill=HAT_CROWN, shade=P.INK, hi=HAT_HI, stroke=1.9,
    )
    fg.stroke_polyline([(cx - 9.2, 14.0 + bob), (cx + 9.2, 14.0 + bob)], color=P.INK, width=2.1)
    # Curved western hat brim
    fg.cel_poly(
        [(cx - 16.2, 13.6 + bob), (cx - 9.5, 15.2 + bob), (cx + 9.5, 15.2 + bob), (cx + 16.2, 13.6 + bob),
         (cx + 13.8, 17.4 + bob), (cx, 18.2 + bob), (cx - 13.8, 17.4 + bob)],
        fill=HAT_BRIM, shade=P.INK, hi=HAT_CROWN, stroke=1.9,
    )
    if vy >= -0.25:
        hat_star_x = cx + vx * 3.2
        fg.cel_poly(
            star_polygon(hat_star_x, 10.2 + bob, 5, 4.4, 2.0, -math.pi / 2),
            fill=P.GOLD_HI, shade=P.GOLD_DARK, outline=P.INK, stroke=1.2,
        )

    # 5. Front Arm + Chunky Silver Six-Shooter
    front_sgn = 1.0 if vx >= 0 else -1.0
    front_arm_x = cx + front_sgn * 7.5 + vx * 3.4
    front_arm_y = 35.5 + bob + vy * 2.1 + arm_swing * 0.25
    if vy >= -0.75:
        fg.cel_capsule(cx + front_sgn * 5.5, 32.5 + bob, front_arm_x, front_arm_y - 1.6, 3.2, fill=LILAC, shade=LILAC_DARK, stroke=1.7)
        fg.cel_capsule(front_arm_x - front_sgn * 0.8, front_arm_y - 1.8, front_arm_x, front_arm_y, 2.7, fill=VEST_DARK, stroke=1.3)
        fg.cel_ellipse(front_arm_x, front_arm_y, 2.5, 2.3, fill=P.SKIN, stroke=1.4)
        ax = vx if abs(vx) > 0.15 else 0.72
        ay = vy * 0.62
        mag = max(1e-4, math.hypot(ax, ay))
        ax, ay = ax / mag, ay / mag
        ex, ey = front_arm_x + ax * 11.5, front_arm_y + ay * 11.5
        fg.cel_capsule(front_arm_x - ax * 1.5, front_arm_y + 1.8, front_arm_x + ax * 1.2, front_arm_y, 2.2, fill=P.LEATHER_DARK, stroke=1.3)
        fg.cel_capsule(front_arm_x, front_arm_y, ex, ey, 2.6, fill=P.STEEL_HI, shade=P.STEEL_DARK, hi=P.WHITE, stroke=1.6)

    c.composite(fg, outline_1x=0.85)
    return c.finalize()


def _render_sadie_hero_frame(dir_idx: int, frame: int) -> Image.Image:
    """Dedicated 8-directional Cartoon 2D sprite renderer for Sadie Adler (`sara_furia`)
    matching `assets/images/ui/portraits/new_character_portraits/sara furia.png`:
    warm saddle-brown wide-brimmed cowboy hat, golden honey-blonde hair with loose
    face strands + thick braided ponytail over shoulder/back, crimson-red bandana,
    cream-white western shirt with vertical brown leather suspenders & brass buckles,
    and walnut-and-steel lever-action repeater rifle.
    """
    vx, vy = DIR_VECTORS_8[dir_idx]
    is_walk = frame >= 4
    step_idx = frame % 4
    if not is_walk:
        bob = [0.0, -1.2, -0.5, 0.7][step_idx]
        phase_sin = 0.0
        blink = step_idx == 2
    else:
        bob = [-1.7, 0.9, -1.7, 0.9][step_idx]
        phase_sin = [1.0, 0.0, -1.0, 0.0][step_idx]
        blink = False

    HAT_BROWN: RGBA = (142, 88, 48, 255)
    HAT_DARK: RGBA = (92, 54, 28, 255)
    HAT_HI: RGBA = (182, 122, 74, 255)
    HONEY: RGBA = (208, 150, 68, 255)
    HONEY_DARK: RGBA = (146, 96, 36, 255)
    HONEY_HI: RGBA = (242, 196, 114, 255)
    CREAM: RGBA = (238, 226, 204, 255)
    CREAM_DARK: RGBA = (194, 176, 150, 255)
    TROUSERS: RGBA = (78, 54, 38, 255)

    c = CartoonCanvas(64, 64, scale=4)
    c.ground_shadow(32, 58.5, 14.5, 4.4, alpha=95)
    fg = c.new_layer()
    cx = 32.0
    hip_y = 43.0 + bob

    # 1. Legs & Riding Boots
    leg_sep_x = 4.0 * (1.0 - abs(vx) * 0.55)
    l_dx = -leg_sep_x + vx * phase_sin * 5.2
    r_dx = leg_sep_x - vx * phase_sin * 5.2
    l_lift = max(0.0, phase_sin) * (3.5 if abs(vy) > 0.5 else 1.5)
    r_lift = max(0.0, -phase_sin) * (3.5 if abs(vy) > 0.5 else 1.5)
    l_dy = vy * phase_sin * 2.2 - l_lift
    r_dy = -vy * phase_sin * 2.2 - r_lift
    leg_order = [("L", l_dx, l_dy), ("R", r_dx, r_dy)]
    leg_order.sort(key=lambda item: item[2])
    for side, dx_off, dy_off in leg_order:
        fx, fy = cx + dx_off, 56.0 + dy_off
        fg.cel_capsule(cx + dx_off * 0.55, hip_y, fx, fy - 3.2, 3.1, fill=TROUSERS if side == "R" else P.WOOD_DEEP, shade=P.INK, stroke=1.7)
        toe_shift = vx * 2.4
        fg.cel_round_rect(
            fx - 3.4 + min(0.0, toe_shift), fy - 5.0, fx + 3.4 + max(0.0, toe_shift), fy + 1.3, 2.0,
            fill=P.LEATHER_DARK, shade=P.INK, hi=P.LEATHER_HI, stroke=1.6,
        )

    # 2. Back Arm
    arm_swing = phase_sin * 3.0
    back_sgn = -1.0 if vx >= 0 else 1.0
    back_arm_x = cx + back_sgn * (8.2 if abs(vx) < 0.8 else 2.5) - vx * arm_swing * 0.5
    back_arm_y = 38.2 + bob - vy * arm_swing * 0.35
    fg.cel_capsule(cx + back_sgn * 6.0, 32.0 + bob, back_arm_x, back_arm_y, 2.9, fill=CREAM_DARK, shade=P.INK, stroke=1.7)
    fg.cel_ellipse(back_arm_x, back_arm_y + 1.0, 2.3, 2.2, fill=P.SKIN_DARK, stroke=1.4)

    # 3. Torso: Cream Shirt + Leather Suspenders (`tirantes`) + Crimson Bandana!
    torso_w = 16.8 - abs(vx) * 2.6
    fg.cel_round_rect(cx - torso_w * 0.5, 28.6 + bob, cx + torso_w * 0.5, 44.2 + bob, 4.4, fill=CREAM, shade=CREAM_DARK, hi=P.WHITE, stroke=1.9)

    # Vertical Brown Leather Suspenders + Brass Buckles!
    for s_off in (-4.4, 4.4):
        sx = cx + s_off + vx * 1.0
        if abs(sx - cx) < torso_w * 0.44:
            fg.stroke_polyline([(sx, 29.2 + bob), (sx, 41.8 + bob)], color=P.LEATHER_DARK, width=2.4)
            if vy >= -0.15:
                fg.cel_round_rect(sx - 1.7, 34.6 + bob, sx + 1.7, 36.8 + bob, 0.7, fill=P.GOLD, stroke=1.0)

    # Gunbelt
    fg.cel_round_rect(cx - torso_w * 0.52, 41.2 + bob, cx + torso_w * 0.52, 44.8 + bob, 1.6, fill=P.LEATHER_DARK, shade=P.INK, stroke=1.5)
    if vy > -0.2:
        bx = cx + vx * 2.6
        fg.cel_round_rect(bx - 2.2, 40.9 + bob, bx + 2.2, 45.0 + bob, 0.9, fill=P.GOLD, hi=P.GOLD_HI, stroke=1.2)

    # Prominent Crimson-Red Folded Neckerchief / Bandana (`sara furia.png`)!
    if vy >= -0.25:
        fg.cel_poly(
            [
                (cx - 7.4, 27.6 + bob),
                (cx + 7.4, 27.6 + bob),
                (cx + 5.8 + vx * 1.6, 32.2 + bob),
                (cx + 1.8 + vx * 2.4, 37.0 + bob),
                (cx - 5.2 + vx * 1.2, 32.0 + bob),
            ],
            fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=1.7,
        )
    else:
        fg.cel_round_rect(cx - 6.8, 27.6 + bob, cx + 6.8, 30.8 + bob, 1.5, fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=1.4)

    # 4. Head, Honey-Blonde Hair & Thick Segmented Braid, Fierce Brows & Saddle-Brown Hat!
    head_y = 21.8 + bob
    head_rx = 9.1 - abs(vx) * 0.7

    # Honey-blonde hair volume behind head
    fg.cel_round_rect(cx - 9.8, head_y - 2.5, cx + 9.8, head_y + 7.4, 3.6, fill=HONEY, shade=HONEY_DARK, hi=HONEY_HI, stroke=1.5)

    # Iconic Thick Honey-Blonde Braid (`trenza rubia` draped over shoulder on front/side, down center-left on back!)
    braid_sway = phase_sin * 1.4
    if vy < -0.25:
        # Back view: segmented braid hanging down her upper back!
        bx_b = cx - 1.5 + braid_sway * 0.6
        for seg_i in range(4):
            sy_seg = head_y + 5.2 + seg_i * 3.1
            fg.cel_ellipse(bx_b, sy_seg, 2.9 - seg_i * 0.25, 2.2, fill=HONEY, shade=HONEY_DARK, hi=HONEY_HI, stroke=1.3)
        fg.cel_poly([(bx_b - 1.8, head_y + 17.0), (bx_b + 1.8, head_y + 17.0), (bx_b + braid_sway, head_y + 21.0)], fill=HONEY_HI, shade=HONEY_DARK, stroke=1.2)
    else:
        # Front / 3-4 / Side view: thick braid draped forward over left-viewer shoulder (`cx - 6.8`)!
        br_x = cx - (6.8 if vx >= -0.4 else -5.8) + braid_sway * 0.4
        for seg_i in range(4):
            sy_seg = head_y + 4.4 + seg_i * 3.0
            fg.cel_ellipse(br_x - seg_i * 0.35, sy_seg, 2.7 - seg_i * 0.2, 2.1, fill=HONEY, shade=HONEY_DARK, hi=HONEY_HI, stroke=1.3)
        fg.stroke_polyline([(br_x - 2.6, head_y + 14.5), (br_x + 0.8, head_y + 14.5)], color=P.LEATHER_DARK, width=1.4)
        fg.cel_poly([(br_x - 2.4, head_y + 15.0), (br_x + 0.8, head_y + 15.0), (br_x - 1.6, head_y + 18.8)], fill=HONEY_HI, shade=HONEY, stroke=1.2)

    fg.cel_ellipse(cx, head_y, head_rx, 8.2, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=1.9)

    if vy >= -0.25:
        face_x = cx + vx * 3.4
        eye_y = head_y - 0.1 + vy * 0.6
        # Loose honey-blonde face-framing strands on temples!
        for sgn in (-1.0, 1.0):
            st_x = cx + sgn * (head_rx - 0.8)
            fg.cel_poly(
                [(st_x - sgn * 1.4, head_y - 4.0), (st_x + sgn * 1.6, head_y + 1.5), (st_x + sgn * 0.4, head_y + 5.8), (st_x - sgn * 1.2, head_y + 1.0)],
                fill=HONEY_HI, shade=HONEY, stroke=1.2,
            )

        # Fierce determined brows + dark eyes
        if abs(vx) > 0.85:
            ex = cx + vx * 4.4
            fg.stroke_polyline([(ex - 1.8, eye_y - 2.2), (ex + 1.8, eye_y - 1.4)], color=P.WOOD_DEEP, width=1.6)
            if blink:
                fg.stroke_polyline([(ex - 1.5, eye_y), (ex + 1.5, eye_y)], color=P.INK, width=1.4)
            else:
                fg.cel_ellipse(ex, eye_y + 0.2, 1.8, 2.0, fill=P.INK, stroke=0.8)
        else:
            for sgn in (-1.0, 1.0):
                ex = face_x + sgn * 3.0
                fg.stroke_polyline([(ex - sgn * 2.0, eye_y - 2.3), (ex + sgn * 1.6, eye_y - 1.4)], color=P.WOOD_DEEP, width=1.6)
                if blink:
                    fg.stroke_polyline([(ex - 1.5, eye_y), (ex + 1.5, eye_y)], color=P.INK, width=1.4)
                else:
                    fg.cel_ellipse(ex, eye_y + 0.2, 1.8, 2.0, fill=P.INK, stroke=0.8)
                    fg.cel_ellipse(ex - 0.4, eye_y - 0.3, 0.6, 0.6, fill=P.WHITE, outline=None, stroke=0)

    # Warm Saddle-Brown Wide-Brimmed Cowboy Hat (`sara furia.png`)!
    fg.cel_poly(
        [(cx - 9.6, 15.0 + bob), (cx - 6.8, 5.2 + bob), (cx, 6.8 + bob), (cx + 6.8, 5.2 + bob), (cx + 9.6, 15.0 + bob)],
        fill=HAT_BROWN, shade=HAT_DARK, hi=HAT_HI, stroke=1.9,
    )
    fg.stroke_polyline([(cx - 9.0, 14.2 + bob), (cx + 9.0, 14.2 + bob)], color=P.WOOD_DEEP, width=2.0)
    fg.cel_poly(
        [(cx - 17.2, 14.2 + bob), (cx - 9.5, 15.2 + bob), (cx + 9.5, 15.2 + bob), (cx + 17.2, 14.2 + bob),
         (cx + 14.6, 17.6 + bob), (cx, 18.2 + bob), (cx - 14.6, 17.6 + bob)],
        fill=HAT_DARK, shade=P.INK, hi=HAT_BROWN, stroke=1.9,
    )

    # 5. Front Arm + Walnut & Steel Lever-Action Repeater Rifle!
    front_sgn = 1.0 if vx >= 0 else -1.0
    front_arm_x = cx + front_sgn * 7.2 + vx * 3.4
    front_arm_y = 35.6 + bob + vy * 2.1 + arm_swing * 0.25
    if vy >= -0.75:
        fg.cel_capsule(cx + front_sgn * 5.4, 32.8 + bob, front_arm_x, front_arm_y, 2.9, fill=CREAM, shade=CREAM_DARK, stroke=1.7)
        fg.cel_ellipse(front_arm_x, front_arm_y, 2.4, 2.2, fill=P.SKIN, stroke=1.4)
        ax = vx if abs(vx) > 0.15 else 0.72
        ay = vy * 0.58 + 0.18
        mag = max(1e-4, math.hypot(ax, ay))
        ax, ay = ax / mag, ay / mag
        # Walnut stock behind hand + steel receiver + walnut forend + long steel barrel
        fg.cel_capsule(front_arm_x - ax * 4.2, front_arm_y - ay * 3.8, front_arm_x, front_arm_y, 2.4, fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=1.4)
        fg.cel_capsule(front_arm_x, front_arm_y, front_arm_x + ax * 16.0, front_arm_y + ay * 14.0, 2.0, fill=P.STEEL_DARK, shade=P.INK, hi=P.STEEL_HI, stroke=1.5)
        fg.cel_capsule(front_arm_x + ax * 2.8, front_arm_y + ay * 2.4, front_arm_x + ax * 8.6, front_arm_y + ay * 7.5, 2.3, fill=P.WOOD_LIGHT, shade=P.WOOD_MID, stroke=1.3)

    c.composite(fg, outline_1x=0.85)
    return c.finalize()


def _render_vash_hero_frame(dir_idx: int, frame: int) -> Image.Image:
    """Dedicated 8-directional Cartoon 2D sprite renderer for Vash the Stampede (`tifon_rojo`)
    matching `assets/images/ui/portraits/new_character_portraits/tifon rojo.png`:
    wild multi-spike golden-blond anime hair fanning radially outward + twin forehead bangs
    (never a flat crown!), small round amber-orange wire-rimmed sunglasses, tall standing
    asymmetric scarlet-red trenchcoat collar with black buttons & fluttering red coat tails,
    black leather shooting glove, and massive rectangular-barrel silver .45 Long Colt revolver.
    """
    vx, vy = DIR_VECTORS_8[dir_idx]
    is_walk = frame >= 4
    step_idx = frame % 4
    if not is_walk:
        bob = [0.0, -1.2, -0.5, 0.7][step_idx]
        phase_sin = [0.0, 0.25, 0.0, -0.25][step_idx]
        blink = step_idx == 2
    else:
        bob = [-1.8, 0.9, -1.8, 0.9][step_idx]
        phase_sin = [1.0, 0.0, -1.0, 0.0][step_idx]
        blink = False

    COAT: RGBA = (230, 24, 28, 255)
    COAT_DARK: RGBA = (148, 12, 18, 255)
    COAT_HI: RGBA = (255, 78, 74, 255)
    BLOND: RGBA = (248, 208, 72, 255)
    BLOND_DARK: RGBA = (192, 138, 28, 255)
    BLOND_HI: RGBA = (255, 242, 152, 255)
    AMBER: RGBA = (252, 178, 34, 255)

    c = CartoonCanvas(64, 64, scale=4)
    c.ground_shadow(32, 58.5, 15.0, 4.5, alpha=98)
    fg = c.new_layer()
    cx = 32.0
    hip_y = 43.5 + bob
    coat_sway = phase_sin * 2.8

    # 1. Back Coat-Tails fluttering behind legs (when facing camera/side)
    if vy >= -0.15:
        fg.cel_poly(
            [
                (cx - 9.5, 36.0 + bob),
                (cx + 9.5, 36.0 + bob),
                (cx + 13.5 - vx * 2.5 + coat_sway, 53.5 + bob),
                (cx + 2.0 + coat_sway * 0.5, 49.5 + bob),
                (cx - 2.0 + coat_sway * 0.5, 49.5 + bob),
                (cx - 13.5 - vx * 2.5 + coat_sway, 53.5 + bob),
            ],
            fill=COAT_DARK, shade=P.INK, stroke=1.7,
        )

    # 2. Dark Trousers & Armored Black Boots
    leg_sep_x = 4.2 * (1.0 - abs(vx) * 0.55)
    l_dx = -leg_sep_x + vx * phase_sin * 5.4
    r_dx = leg_sep_x - vx * phase_sin * 5.4
    l_lift = max(0.0, phase_sin) * (3.6 if abs(vy) > 0.5 else 1.5)
    r_lift = max(0.0, -phase_sin) * (3.6 if abs(vy) > 0.5 else 1.5)
    l_dy = vy * phase_sin * 2.3 - l_lift
    r_dy = -vy * phase_sin * 2.3 - r_lift
    leg_order = [("L", l_dx, l_dy), ("R", r_dx, r_dy)]
    leg_order.sort(key=lambda item: item[2])
    for side, dx_off, dy_off in leg_order:
        fx, fy = cx + dx_off, 56.2 + dy_off
        fg.cel_capsule(cx + dx_off * 0.55, hip_y, fx, fy - 3.2, 3.2, fill=P.IRON_DARK if side == "R" else P.INK, shade=P.INK, stroke=1.7)
        toe_shift = vx * 2.5
        fg.cel_round_rect(
            fx - 3.6 + min(0.0, toe_shift), fy - 5.0, fx + 3.6 + max(0.0, toe_shift), fy + 1.4, 2.0,
            fill=P.INK, shade=P.INK, hi=P.IRON, stroke=1.6,
        )

    # 3. Back Arm with Red Trenchcoat Sleeve & Black Leather Straps
    arm_swing = phase_sin * 3.2
    back_sgn = -1.0 if vx >= 0 else 1.0
    back_arm_x = cx + back_sgn * (8.8 if abs(vx) < 0.8 else 2.5) - vx * arm_swing * 0.5
    back_arm_y = 39.0 + bob - vy * arm_swing * 0.35
    fg.cel_capsule(cx + back_sgn * 6.5, 31.5 + bob, back_arm_x, back_arm_y, 3.3, fill=COAT_DARK, shade=P.INK, stroke=1.7)
    fg.cel_ellipse(back_arm_x, back_arm_y + 1.0, 2.5, 2.3, fill=P.INK, hi=P.IRON, stroke=1.4)

    # 4. Asymmetric Scarlet Trenchcoat Torso + Black Lapel Buttons + Split Duster Coat!
    torso_w = 18.2 - abs(vx) * 2.8
    fg.cel_poly(
        [
            (cx - torso_w * 0.54, 28.0 + bob),
            (cx + torso_w * 0.54, 28.0 + bob),
            (cx + torso_w * 0.64, 49.5 + bob),
            (cx - torso_w * 0.64, 49.5 + bob),
        ],
        fill=COAT, shade=COAT_DARK, hi=COAT_HI, stroke=1.9,
    )
    if vy >= -0.15:
        # Asymmetric diagonal coat overlap + 3 signature black round buttons (`tifon rojo.png`)!
        lapel_x = cx + 1.8 + vx * 1.6
        fg.stroke_polyline([(lapel_x - 3.5, 29.0 + bob), (lapel_x, 34.0 + bob), (lapel_x - 0.8, 48.0 + bob)], color=P.INK, width=1.6)
        for btn_y in (32.2, 37.2, 42.2):
            fg.cel_ellipse(lapel_x - 1.4, btn_y + bob, 1.5, 1.5, fill=P.INK, hi=P.IRON, stroke=0.9)
    else:
        # Full flowing red trenchcoat back with split tail seam!
        fg.cel_poly(
            [
                (cx - 9.8, 28.5 + bob),
                (cx + 9.8, 28.5 + bob),
                (cx + 13.0 + coat_sway, 53.0 + bob),
                (cx + 1.2 + coat_sway * 0.5, 48.0 + bob),
                (cx - 1.2 + coat_sway * 0.5, 48.0 + bob),
                (cx - 13.0 + coat_sway, 53.0 + bob),
            ],
            fill=COAT, shade=COAT_DARK, hi=COAT_HI, stroke=1.8,
        )

    # 5. Head, Wild Radial Spiky Blond Anime Hair + Twin Forehead Bangs + Round Amber Glasses!
    head_y = 21.6 + bob
    head_rx = 8.8 - abs(vx) * 0.6

    # Radial multi-spike golden-blond anime hair burst (11 sharp jagged spikes fanning out & up!)
    sp_lean = -vx * 1.8
    hair_burst = [
        (cx - 8.2, head_y + 2.5),
        (cx - 15.2 + sp_lean * 0.5, head_y - 0.5),
        (cx - 10.0, head_y - 2.6),
        (cx - 16.5 + sp_lean, head_y - 6.8),
        (cx - 9.6, head_y - 5.8),
        (cx - 13.8 + sp_lean, head_y - 12.6),
        (cx - 6.6, head_y - 8.2),
        (cx - 7.8 + sp_lean, head_y - 16.8),
        (cx - 2.4, head_y - 9.2),
        (cx - 0.6 + sp_lean, head_y - 18.0),
        (cx + 2.4, head_y - 9.2),
        (cx + 6.8 + sp_lean, head_y - 16.8),
        (cx + 6.4, head_y - 8.0),
        (cx + 13.5 + sp_lean, head_y - 12.2),
        (cx + 9.4, head_y - 5.6),
        (cx + 16.0 + sp_lean, head_y - 6.2),
        (cx + 9.8, head_y - 2.2),
        (cx + 14.6 + sp_lean * 0.5, head_y - 0.2),
        (cx + 8.2, head_y + 2.5),
    ]
    fg.cel_poly(hair_burst, fill=BLOND, shade=BLOND_DARK, hi=BLOND_HI, stroke=1.8)

    if vy >= -0.25:
        fg.cel_ellipse(cx, head_y + 0.8, head_rx, 7.8, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=1.8)
        face_x = cx + vx * 3.2
        eye_y = head_y + 0.8 + vy * 0.5

        # Small Round Amber-Orange Wire-Rimmed Sunglasses (`tifon rojo.png`)!
        if abs(vx) > 0.84:
            ex = cx + vx * 4.4
            fg.stroke_polyline([(cx, eye_y - 0.2), (ex - vx * 2.4, eye_y)], color=P.INK, width=1.2)
            fg.cel_ellipse(ex, eye_y, 2.8, 2.5, fill=AMBER, hi=P.WHITE, outline=P.INK, stroke=1.3)
        else:
            lx, rx = face_x - 3.3, face_x + 3.3
            fg.stroke_polyline([(cx - head_rx + 1.0, eye_y - 0.3), (lx - 2.5, eye_y)], color=P.INK, width=1.1)
            fg.stroke_polyline([(rx + 2.5, eye_y), (cx + head_rx - 1.0, eye_y - 0.3)], color=P.INK, width=1.1)
            fg.stroke_polyline([(lx + 2.3, eye_y - 0.3), (rx - 2.3, eye_y - 0.3)], color=P.INK, width=1.3)
            for gx in (lx, rx):
                if blink:
                    fg.cel_ellipse(gx, eye_y, 2.7, 2.4, fill=BLOND_DARK, outline=P.INK, stroke=1.3)
                else:
                    fg.cel_ellipse(gx, eye_y, 2.7, 2.4, fill=AMBER, hi=P.WHITE, outline=P.INK, stroke=1.3)

        # Two iconic golden bangs/antenna strands hanging down over forehead (`tifon rojo.png`)!
        for b_sgn in (-1.0, 1.0):
            bx_s = face_x + b_sgn * 2.1
            fg.cel_poly(
                [(bx_s - 1.1, head_y - 6.8), (bx_s + 1.1, head_y - 6.8), (bx_s + b_sgn * 0.8, eye_y - 0.8)],
                fill=BLOND_HI, shade=BLOND, stroke=1.1,
            )

    # Tall Standing Scarlet Trenchcoat Collar wrapping jaw/chin (`tifon rojo.png`)!
    fg.cel_poly(
        [
            (cx - 9.6, 25.0 + bob),
            (cx + 9.6, 25.0 + bob),
            (cx + 8.2, 30.8 + bob),
            (cx - 8.2, 30.8 + bob),
        ],
        fill=COAT, shade=COAT_DARK, hi=COAT_HI, stroke=1.8,
    )
    if vy >= -0.15:
        fg.cel_ellipse(cx + 1.4 + vx * 1.4, 27.8 + bob, 1.4, 1.4, fill=P.INK, hi=P.IRON, stroke=0.9)

    # 6. Front Arm + Black Leather Glove + Massive Silver Rectangular-Barrel .45 Long Colt!
    front_sgn = 1.0 if vx >= 0 else -1.0
    front_arm_x = cx + front_sgn * 7.6 + vx * 3.4
    front_arm_y = 35.6 + bob + vy * 2.0 + arm_swing * 0.25
    if vy >= -0.75:
        fg.cel_capsule(cx + front_sgn * 5.6, 32.2 + bob, front_arm_x, front_arm_y, 3.3, fill=COAT, shade=COAT_DARK, stroke=1.7)
        # Black gloved shooting hand
        fg.cel_ellipse(front_arm_x, front_arm_y, 2.7, 2.5, fill=P.INK, hi=P.IRON, stroke=1.4)
        ax = vx if abs(vx) > 0.15 else 0.72
        ay = vy * 0.55 - 0.12
        mag = max(1e-4, math.hypot(ax, ay))
        ax, ay = ax / mag, ay / mag
        px, py = -ay, ax
        # Heavy rectangular slab barrel of Vash's silver revolver!
        b_len = 15.8
        b_hw = 2.6
        barrel_poly = [
            (front_arm_x + px * b_hw, front_arm_y + py * b_hw),
            (front_arm_x + ax * b_len + px * b_hw, front_arm_y + ay * b_len + py * b_hw),
            (front_arm_x + ax * b_len - px * b_hw, front_arm_y + ay * b_len - py * b_hw),
            (front_arm_x - px * b_hw, front_arm_y - py * b_hw),
        ]
        fg.cel_poly(barrel_poly, fill=P.STEEL_HI, shade=P.STEEL, hi=P.WHITE, stroke=1.6)
        fg.stroke_polyline(
            [(front_arm_x + ax * 2.5, front_arm_y + ay * 2.5), (front_arm_x + ax * (b_len - 1.5), front_arm_y + ay * (b_len - 1.5))],
            color=P.INK, width=1.1,
        )

    c.composite(fg, outline_1x=0.85)
    return c.finalize()


def _render_expansion_hero_frame(spec: ExpansionHeroSpec, dir_idx: int, frame: int) -> Image.Image:
    if spec.hero_id == "chupacabras":
        return _render_chupacabras_beast_frame(dir_idx, frame)
    if spec.hero_id == "polt_galan":
        return _render_colt_hero_frame(dir_idx, frame)
    if spec.hero_id == "sara_furia":
        return _render_sadie_hero_frame(dir_idx, frame)
    if spec.hero_id == "tifon_rojo":
        return _render_vash_hero_frame(dir_idx, frame)
    vx, vy = DIR_VECTORS_8[dir_idx]
    is_walk = frame >= 4
    step_idx = frame % 4

    if not is_walk:
        bob = [0.0, -1.2, -0.5, 0.7][step_idx]
        phase_sin = 0.0
        blink = (step_idx == 2)
    else:
        bob = [-1.7, 0.9, -1.7, 0.9][step_idx] if not spec.hoverboard_feet else [-1.6, -0.4, 0.8, -0.4][step_idx]
        phase_sin = [1.0, 0.0, -1.0, 0.0][step_idx]
        blink = False

    if spec.stocky:
        bob += 1.8

    c = CartoonCanvas(64, 64, scale=4)
    c.ground_shadow(32, 58.5, 14.5, 4.4, alpha=95)
    fg = c.new_layer()
    cx = 32.0
    hip_y = 43.0 + bob

    # Optional Back Cape / Long Coat Back Panel (drawn behind legs when facing camera!)
    if spec.cape_col is not None and vy >= -0.1:
        sway = phase_sin * 2.6
        fg.cel_poly(
            [(cx - 10, 29 + bob), (cx + 10, 29 + bob), (cx + 14 + sway, 54 + bob), (cx - 14 + sway, 54 + bob)],
            fill=spec.cape_col, shade=P.INK, hi=P.IRON, stroke=1.7,
        )

    # Hoverboard under feet for `martin_futuro`!
    if spec.hoverboard_feet:
        hb_y = 55.5 + bob * 0.5
        fg.cel_capsule(cx - 12, hb_y - vy * 1.5, cx + 12, hb_y + vy * 1.5, 4.2, fill=EP.PINK, shade=EP.PINK_DARK, hi=EP.NEON_CYAN, stroke=1.8)

    # --- 1. Directional 8-Way Legs & Boots ---
    stride_scale = 0.35 if spec.hoverboard_feet else 1.0
    leg_sep_x = 4.2 * (1.0 - abs(vx) * 0.55)
    l_dx = -leg_sep_x + vx * phase_sin * 5.4 * stride_scale
    r_dx = leg_sep_x - vx * phase_sin * 5.4 * stride_scale
    l_lift = max(0.0, phase_sin) * (3.6 if abs(vy) > 0.5 else 1.5) * stride_scale
    r_lift = max(0.0, -phase_sin) * (3.6 if abs(vy) > 0.5 else 1.5) * stride_scale
    l_dy = vy * phase_sin * 2.3 * stride_scale - l_lift
    r_dy = -vy * phase_sin * 2.3 * stride_scale - r_lift

    base_foot_y = 53.5 if spec.hoverboard_feet else 56.0
    leg_order = [("L", l_dx, l_dy, l_lift), ("R", r_dx, r_dy, r_lift)]
    leg_order.sort(key=lambda item: item[2])

    for side, dx_off, dy_off, _lift in leg_order:
        fx = cx + dx_off
        fy = base_foot_y + dy_off
        col = spec.pants if side == "R" else spec.pants_shade
        fg.cel_capsule(cx + dx_off * 0.55, hip_y, fx, fy - 3.2, 3.2, fill=col, shade=P.INK, stroke=1.7)
        toe_shift = vx * 2.5
        fg.cel_round_rect(
            fx - 3.5 + min(0.0, toe_shift),
            fy - 5.0,
            fx + 3.5 + max(0.0, toe_shift),
            fy + 1.3,
            2.0,
            fill=spec.boot_col,
            shade=P.INK,
            hi=P.WHITE if spec.shiny_boots else P.LEATHER_HI,
            stroke=1.6,
        )

    # Dorsal spines on back/sides for `chupacabras`!
    if spec.dorsal_spines and vy <= 0.8:
        sx_base = cx - vx * 6.5
        for sy_sp in (29.0, 35.0, 41.0):
            fg.cel_poly(
                [(sx_base - 2.5, sy_sp + bob), (sx_base - vx * 5.5, sy_sp - 3.5 + bob), (sx_base + 2.5, sy_sp + 2.5 + bob)],
                fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=1.3,
            )

    # Back Arm
    arm_swing = phase_sin * 3.2
    back_arm_x = cx - (8.5 if abs(vx) < 0.8 else vx * 2.5) - vx * arm_swing * 0.5
    back_arm_y = 38.5 + bob - vy * arm_swing * 0.35
    b_arm_col = P.STEEL if spec.cyber_left_arm else spec.shirt_shade
    fg.cel_capsule(cx - (6.5 if vx >= 0 else -6.5), 32.5 + bob, back_arm_x, back_arm_y, 3.0, fill=b_arm_col, shade=P.INK, stroke=1.7)
    fg.cel_ellipse(back_arm_x, back_arm_y + 1.1, 2.4, 2.3, fill=P.STEEL_HI if spec.cyber_left_arm else spec.skin_shade, stroke=1.4)

    if spec.weapon_kind in ("recoil_pistols", "dual_shiny", "silver_dual", "derringers"):
        _draw_expansion_weapon_prop(fg, spec.weapon_kind, back_arm_x, back_arm_y + 1.0, vx if abs(vx) > 0.2 else -0.8, vy, frame)
    elif spec.weapon_kind == "flashbang_revolver" and vy >= -0.2:
        fg.cel_ellipse(back_arm_x, back_arm_y + 1.5, 2.8, 3.2, fill=P.GOLD, hi=EP.NEON_CYAN, stroke=1.2)
    elif spec.weapon_kind == "mirror_revolver" and vy >= -0.2:
        fg.cel_ellipse(back_arm_x - 1.5, back_arm_y, 3.2, 4.2, fill=P.TURQUOISE_HI, outline=P.GOLD, stroke=1.3)
    elif spec.weapon_kind == "coin_revolver" and vy >= -0.3:
        coin_bob = (frame % 4) * 1.4
        fg.cel_ellipse(back_arm_x - 1.5, back_arm_y - 6.5 - coin_bob, 2.6, 2.6, fill=P.GOLD_HI, outline=P.INK, stroke=1.1)

    # --- 2. Torso, Vest, Long Coat, Poncho, Bandoliers & Back Props ---
    torso_w = (19.0 if spec.stocky else 17.5) - abs(vx) * 3.0
    if spec.long_coat is not None:
        fg.cel_poly(
            [(cx - torso_w * 0.52, 29 + bob), (cx + torso_w * 0.52, 29 + bob),
             (cx + torso_w * 0.65, 50 + bob), (cx - torso_w * 0.65, 50 + bob)],
            fill=spec.long_coat, shade=P.INK, stroke=1.8,
        )
    fg.cel_round_rect(
        cx - torso_w * 0.5, 28.5 + bob, cx + torso_w * 0.5, 44.5 + bob, 4.5,
        fill=spec.shirt, shade=spec.shirt_shade, stroke=1.9,
    )

    if spec.vest_col is not None:
        if vy >= -0.15:
            fg.cel_round_rect(cx - torso_w * 0.48, 29.2 + bob, cx - 1.6, 42.5 + bob, 2.0, fill=spec.vest_col, shade=P.INK, stroke=1.4)
            fg.cel_round_rect(cx + 1.6, 29.2 + bob, cx + torso_w * 0.48, 42.5 + bob, 2.0, fill=spec.vest_col, shade=P.INK, stroke=1.4)
        else:
            fg.cel_round_rect(cx - torso_w * 0.48, 29.2 + bob, cx + torso_w * 0.48, 42.5 + bob, 2.2, fill=spec.vest_col, shade=P.INK, stroke=1.4)

    if spec.stove_plate and vy >= -0.2:
        fg.cel_round_rect(cx - 5.5, 31.5 + bob, cx + 5.5, 42.0 + bob, 2.0, fill=P.IRON, shade=P.IRON_DARK, hi=P.IRON_HI, stroke=1.5)

    if spec.poncho_col is not None:
        fg.cel_poly(
            [(cx - torso_w * 0.64, 28.5 + bob), (cx + torso_w * 0.64, 28.5 + bob),
             (cx + torso_w * 0.74, 43.0 + bob), (cx, 46.0 + bob), (cx - torso_w * 0.74, 43.0 + bob)],
            fill=spec.poncho_col, shade=P.INK, stroke=1.8,
        )
        fg.stroke_polyline([(cx - torso_w * 0.55, 41.2 + bob), (cx, 43.5 + bob), (cx + torso_w * 0.55, 41.2 + bob)], color=spec.poncho_trim, width=1.6)
    else:
        fg.cel_round_rect(cx - torso_w * 0.52, 41.2 + bob, cx + torso_w * 0.52, 45.0 + bob, 1.6, fill=P.LEATHER_DARK, shade=P.INK, stroke=1.4)
        if vy > -0.2:
            bx = cx + vx * 3.0
            bw_b = 3.8 if spec.giant_gold_buckle else 2.2
            fg.cel_round_rect(bx - bw_b, 40.8 + bob, bx + bw_b, 45.2 + bob, 1.0, fill=P.GOLD, hi=P.GOLD_HI, stroke=1.2)

    if spec.crossed_bandoliers:
        fg.stroke_polyline([(cx - 6.5, 30 + bob), (cx + 6.5, 42 + bob)], color=P.GOLD, width=2.2)
        fg.stroke_polyline([(cx + 6.5, 30 + bob), (cx - 6.5, 42 + bob)], color=P.GOLD, width=2.2)

    if spec.scarf is not None and vy >= -0.25:
        fg.cel_poly([(cx - 6.8, 28.2 + bob), (cx + 6.8, 28.2 + bob), (cx + vx * 2.4, 34.2 + bob)], fill=spec.scarf, stroke=1.5)

    # Cape drawn over back on UP views!
    if spec.cape_col is not None and vy < -0.1:
        sway = phase_sin * 2.6
        fg.cel_poly(
            [(cx - 9.5, 28.5 + bob), (cx + 9.5, 28.5 + bob), (cx + 13.5 + sway, 52.5 + bob), (cx - 13.5 + sway, 52.5 + bob)],
            fill=spec.cape_col, shade=P.INK, hi=P.IRON, stroke=1.8,
        )

    # Banjo on back for `buster_cantante`!
    if spec.back_banjo and vy <= 0.35:
        fg.cel_capsule(cx + 2, 39 + bob, cx - 8, 21 + bob, 1.9, fill=P.WOOD_MID, stroke=1.3)
        fg.cel_ellipse(cx + 2, 37.5 + bob, 6.2, 6.2, fill=P.PARCHMENT_HI, shade=P.SAND_LIGHT, outline=P.WOOD_MID, stroke=1.6)

    # --- 3. Head, Hair, Masks, Mustaches & Hats ---
    head_y = 21.8 + bob
    head_rx = 9.4 - abs(vx) * 0.8

    # Side/back hair drawn behind face where appropriate
    if spec.hair_style == "braids_red":
        for sgn in (-1.0, 1.0):
            fg.cel_capsule(cx + sgn * 8.5, head_y + 2, cx + sgn * 10.5, head_y + 12, 2.4, fill=EP.GINGER, shade=EP.GINGER_DARK, stroke=1.4)
    elif spec.hair_style in ("messy_dark", "long_dark", "blond_locks", "grey_grizzled"):
        fg.cel_round_rect(cx - 9.8, head_y - 2, cx + 9.8, head_y + 7.5, 3.5, fill=spec.hair_col, stroke=1.4)
    elif spec.hair_style == "twotone_bw":
        fg.cel_round_rect(cx - 10.2, head_y - 2, cx, head_y + 10.0, 3.0, fill=P.WHITE, stroke=1.4)
        fg.cel_round_rect(cx, head_y - 2, cx + 10.2, head_y + 10.0, 3.0, fill=P.INK, stroke=1.4)

    fg.cel_ellipse(cx, head_y, head_rx, 8.4, fill=spec.skin, shade=spec.skin_shade, stroke=1.9)

    if vy >= -0.25:
        face_shift_x = vx * 3.6
        eye_y = head_y - 0.3 + vy * 0.7

        if spec.domino_mask:
            fg.cel_round_rect(cx + face_shift_x - 6.8, eye_y - 2.8, cx + face_shift_x + 6.8, eye_y + 2.6, 2.0, fill=P.INK, stroke=1.2)

        if abs(vx) > 0.85:
            ex = cx + vx * 4.5
            if spec.yellow_glasses:
                fg.cel_ellipse(ex, eye_y, 3.0, 2.8, fill=P.FIRE_YELLOW, outline=P.INK, stroke=1.2)
            elif blink:
                fg.stroke_polyline([(ex - 1.5, eye_y), (ex + 1.5, eye_y)], color=P.INK, width=1.4)
            else:
                fg.cel_ellipse(ex, eye_y, 1.8, 2.1, fill=P.WHITE if spec.domino_mask else spec.eye_col, stroke=0.8)
        else:
            for side_sign in (-1.0, 1.0):
                ex = cx + face_shift_x + side_sign * 3.1
                if spec.eyepatch and side_sign < 0:
                    fg.cel_ellipse(ex, eye_y, 2.6, 2.4, fill=P.INK, stroke=1.0)
                elif spec.yellow_glasses:
                    fg.cel_ellipse(ex, eye_y, 2.9, 2.8, fill=P.FIRE_YELLOW, outline=P.INK, stroke=1.2)
                elif blink:
                    fg.stroke_polyline([(ex - 1.5, eye_y), (ex + 1.5, eye_y)], color=P.INK, width=1.4)
                else:
                    fg.cel_ellipse(ex, eye_y, 1.8, 2.1, fill=P.WHITE if spec.domino_mask else spec.eye_col, stroke=0.8)

        if spec.cheek_scars and vx >= -0.3:
            sx_c = cx + face_shift_x + 3.8
            fg.stroke_polyline([(sx_c, eye_y + 2.5), (sx_c + 1.8, eye_y + 5.2)], color=P.CRIMSON_DARK, width=1.1)

        if spec.giant_orange_mustache:
            fg.cel_ellipse(cx + face_shift_x - 5.5, head_y + 4.8, 7.2, 4.2, fill=EP.GINGER, shade=EP.GINGER_DARK, stroke=1.6)
            fg.cel_ellipse(cx + face_shift_x + 5.5, head_y + 4.8, 7.2, 4.2, fill=EP.GINGER, shade=EP.GINGER_DARK, stroke=1.6)
        elif spec.beard_col is not None:
            fg.cel_round_rect(cx + face_shift_x - 6.0, head_y + 2.5, cx + face_shift_x + 6.0, head_y + 8.5, 2.8, fill=spec.beard_col, stroke=1.3)
        elif spec.mustache_col is not None:
            fg.cel_capsule(cx + face_shift_x - 4.8, head_y + 4.2, cx + face_shift_x + 4.8, head_y + 4.2, 1.6, fill=spec.mustache_col, stroke=1.0)

        if spec.mouth_bandana:
            fg.cel_poly(
                [(cx - 7.5, head_y + 1.8), (cx + 7.5, head_y + 1.8), (cx + face_shift_x, head_y + 9.5)],
                fill=P.INK, shade=P.IRON_DARK, stroke=1.5,
            )
    else:
        # Back-of-head hair when facing away (`up`, `upLeft`, `upRight`)
        if spec.hair_style != "twotone_bw":
            fg.cel_round_rect(cx - 8.2, head_y - 4.5, cx + 8.2, head_y + 5.5, 3.5, fill=spec.hair_col, stroke=1.4)

    # Hat OR Signature Unhatted Hair (`pompadour_red`, `spiky_blond`, `messy_green`)
    if spec.hat_style == "none":
        if spec.hair_style == "pompadour_red":
            fg.cel_poly(
                [(cx - 9.0, head_y - 2.0), (cx - 8.0, 8.5 + bob), (cx + 4.0 + vx * 3.5, 5.5 + bob),
                 (cx + 11.0 + vx * 3.5, 11.5 + bob), (cx + 8.5, head_y - 2.0)],
                fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=1.9,
            )
        elif spec.hair_style == "spiky_blond":
            fg.cel_poly(
                [(cx - 9.5, head_y - 2.5), (cx - 11.5, 9.5 + bob), (cx - 4.5, 11.5 + bob),
                 (cx, 3.8 + bob), (cx + 4.8, 11.5 + bob), (cx + 11.5, 9.5 + bob), (cx + 9.5, head_y - 2.5)],
                fill=EP.BLOND, shade=EP.BLOND_DARK, hi=EP.BLOND_HI, stroke=1.8,
            )
        else:
            # `messy_green` (Espike)
            fg.cel_poly(
                [(cx - 10.5, head_y - 1.0), (cx - 12.5, 12.0 + bob), (cx - 6.5, 6.5 + bob),
                 (cx + 1.5, 4.8 + bob), (cx + 8.5, 6.8 + bob), (cx + 12.5, 12.5 + bob), (cx + 10.0, head_y - 1.0)],
                fill=EP.SPIKE_GREEN, shade=EP.SPIKE_GREEN_DARK, hi=EP.SPIKE_GREEN_HI, stroke=1.8,
            )
    else:
        brim_rx = 19.2 if spec.hat_style == "sombrero" else (12.8 if spec.hat_style == "bowler" else 15.2)
        crown_top = 4.2 if spec.hat_style in ("tall", "sombrero") else (7.2 if spec.hat_style in ("cordobes", "bowler") else 5.6)
        if spec.hat_style == "bowler":
            fg.cel_ellipse(cx, 11.5 + bob, 9.2, 6.2, fill=spec.hat_crown, shade=P.INK, stroke=1.8)
        else:
            fg.cel_poly(
                [(cx - 9.4, 15.2 + bob), (cx - 7.0, crown_top + bob), (cx, crown_top + (0.0 if spec.hat_style == "cordobes" else 1.8) + bob),
                 (cx + 7.0, crown_top + bob), (cx + 9.4, 15.2 + bob)],
                fill=spec.hat_crown, shade=P.INK, stroke=1.9,
            )
        fg.stroke_polyline([(cx - 8.8, 14.3 + bob), (cx + 8.8, 14.3 + bob)], color=spec.hat_band, width=2.0)
        fg.cel_ellipse(cx, 15.8 + bob, brim_rx, 3.8, fill=spec.hat_brim, shade=P.INK, stroke=1.9)
        if spec.hat_feather:
            fg.cel_poly([(cx + 6.5, 13.5 + bob), (cx + 12.5, 6.5 + bob), (cx + 10.5, 13.5 + bob)], fill=P.WHITE, stroke=1.2)

    # --- 4. Front Weapon Arm ---
    front_arm_x = cx + (7.5 if vx >= 0 else -7.5) + vx * 3.4
    front_arm_y = 35.5 + bob + vy * 2.1 + arm_swing * 0.25
    if vy >= -0.75:
        fg.cel_capsule(cx + (5.5 if vx >= 0 else -5.5), 33.0 + bob, front_arm_x, front_arm_y, 3.0, fill=spec.shirt, shade=spec.shirt_shade, stroke=1.7)
        fg.cel_ellipse(front_arm_x, front_arm_y, 2.4, 2.3, fill=spec.skin, stroke=1.4)
        _draw_expansion_weapon_prop(fg, spec.weapon_kind, front_arm_x, front_arm_y, vx, vy, frame)

    # Clean outer silhouette contour (fast 1-ring + shape strokes = crisp #1A0F0A ink!)
    c.composite(fg, outline_1x=0.8)
    return c.finalize()


def generate_expansion_22_sheets(chars_dir: Path) -> None:
    chars_dir.mkdir(parents=True, exist_ok=True)
    for idx, spec in enumerate(EXPANSION_HERO_SPECS, start=1):
        sheet = Image.new("RGBA", (512, 512), P.TRANSPARENT)
        for row_dir in range(8):
            for col_frame in range(8):
                tile = _render_expansion_hero_frame(spec, row_dir, col_frame)
                sheet.paste(tile, (col_frame * 64, row_dir * 64))
        out_file = chars_dir / f"{spec.hero_id}_sheet.png"
        save_rgba_png(sheet, out_file)
        print(f"[Sheets22] ({idx:02d}/22) Generated {out_file.name} (512x512 RGBA)")


# ===========================================================================
# 5. 22 STARTER WEAPON ICONS (`64x64` RGBA) & 9 PROJECTILES/SUMMONS (RGBA)
# ===========================================================================


def _new_weapon_icon(badge_fill: RGBA, badge_shade: RGBA, badge_hi: RGBA) -> tuple[CartoonCanvas, CartoonCanvas]:
    c = CartoonCanvas(64, 64, scale=4)
    fg = c.new_layer()
    fg.cel_ellipse(32, 32, 26, 26, fill=badge_fill, shade=badge_shade, hi=badge_hi, stroke=2.4)
    return c, fg


def _save_weapon_icon(c: CartoonCanvas, fg: CartoonCanvas, out_path: Path) -> None:
    c.composite(fg, outline_1x=1.4)
    save_rgba_png(c.finalize(), out_path)


def generate_expansion_22_weapons_and_projectiles(weapons_root: Path) -> None:
    icons_dir = weapons_root / "icons"
    proj_dir = weapons_root / "projectiles"
    icons_dir.mkdir(parents=True, exist_ok=True)
    proj_dir.mkdir(parents=True, exist_ok=True)

    # --- 22 Starter Weapon Icons (64x64 RGBA) ---

    # 1. escopeta_recortada.png
    c, fg = _new_weapon_icon(P.DENIM, P.DENIM_DARK, P.DENIM_HI)
    fg.cel_poly([(9, 45), (23, 35), (27, 42), (14, 53)], fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=2.0)
    fg.cel_capsule(23, 36, 48, 18, 4.2, fill=P.IRON, shade=P.INK, hi=P.STEEL_HI, stroke=2.0)
    fg.cel_capsule(26, 40, 51, 22, 4.2, fill=P.STEEL, shade=P.IRON_DARK, hi=P.WHITE, stroke=2.0)
    fg.cel_poly(star_polygon(52, 16, 7, 9, 4), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=1.4)
    _save_weapon_icon(c, fg, icons_dir / "escopeta_recortada.png")

    # 2. grito_yodel.png
    c, fg = _new_weapon_icon(P.CRIMSON, P.CRIMSON_DARK, P.CRIMSON_HI)
    fg.cel_poly([(12, 36), (26, 26), (26, 44), (12, 38)], fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.0)
    for rx_w, ry_w, col_w in [(8, 12, P.WHITE), (14, 18, P.GOLD_HI), (20, 23, EP.NEON_CYAN)]:
        fg.stroke_polyline([(28 + rx_w * 0.7, 34 - ry_w * 0.6), (31 + rx_w, 34), (28 + rx_w * 0.7, 34 + ry_w * 0.6)], color=col_w, width=2.6)
    fg.cel_ellipse(46, 17, 4.2, 3.2, fill=P.FIRE_YELLOW, stroke=1.4)
    fg.stroke_polyline([(49, 17), (49, 8), (55, 11)], color=P.FIRE_YELLOW, width=2.2)
    _save_weapon_icon(c, fg, icons_dir / "grito_yodel.png")

    # 3. dobles_pistolas_retroceso.png
    c, fg = _new_weapon_icon(EP.GINGER, EP.GINGER_DARK, EP.GINGER_HI)
    fg.cel_poly(star_polygon(14, 22, 6, 9, 4), fill=P.FIRE_YELLOW, shade=P.FIRE_RED, stroke=1.3)
    fg.cel_poly(star_polygon(50, 22, 6, 9, 4), fill=P.FIRE_YELLOW, shade=P.FIRE_RED, stroke=1.3)
    fg.cel_capsule(30, 34, 15, 22, 4.0, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.WHITE, stroke=2.0)
    fg.cel_capsule(34, 34, 49, 22, 4.0, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.WHITE, stroke=2.0)
    fg.cel_capsule(28, 36, 22, 49, 3.8, fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=1.8)
    fg.cel_capsule(36, 36, 42, 49, 3.8, fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=1.8)
    _save_weapon_icon(c, fg, icons_dir / "dobles_pistolas_retroceso.png")

    # 4. escopeta_abanico.png
    c, fg = _new_weapon_icon(EP.PINK, EP.PINK_DARK, EP.PINK_HI)
    for deg in (-32, -16, 0, 16, 32):
        rad = math.radians(deg - 35)
        fg.stroke_polyline([(30, 36), (30 + math.cos(rad) * 24, 36 + math.sin(rad) * 24)], color=P.FIRE_YELLOW, width=2.2)
    fg.cel_poly([(10, 48), (24, 37), (28, 42), (14, 54)], fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=2.0)
    fg.cel_capsule(23, 38, 44, 22, 4.2, fill=P.STEEL_HI, shade=P.STEEL_DARK, stroke=2.0)
    fg.cel_poly([(40, 25), (49, 15), (54, 23), (44, 29)], fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.0)
    _save_weapon_icon(c, fg, icons_dir / "escopeta_abanico.png")

    # 5. rafaga_seis_balas.png
    c, fg = _new_weapon_icon(P.ROYAL_BLUE, P.ROYAL_BLUE_DARK, P.ROYAL_BLUE_HI)
    fg.cel_ellipse(24, 36, 13, 13, fill=P.STEEL_HI, shade=P.STEEL_DARK, hi=P.WHITE, stroke=2.2)
    for deg in range(0, 360, 60):
        rad = math.radians(deg)
        fg.cel_ellipse(24 + math.cos(rad) * 6.8, 36 + math.sin(rad) * 6.8, 2.5, 2.5, fill=P.GOLD, stroke=1.1)
    for bi, (bx, by) in enumerate([(38, 16), (45, 22), (50, 29), (48, 37), (43, 44), (36, 50)]):
        fg.cel_capsule(bx - 5, by + 2, bx + 5, by - 2, 2.2, fill=P.GOLD_HI if bi % 2 == 0 else P.GOLD, stroke=1.3)
    _save_weapon_icon(c, fg, icons_dir / "rafaga_seis_balas.png")

    # 6. rifle_repeticion.png
    c, fg = _new_weapon_icon(P.MESA_MID, P.MESA_DARK, P.MESA_HI)
    fg.cel_poly([(8, 49), (23, 37), (27, 43), (13, 55)], fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=2.0)
    fg.cel_round_rect(22, 31, 35, 40, 2.5, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.0)
    fg.cel_ellipse(30, 43, 5.5, 3.2, fill=P.TRANSPARENT, outline=P.INK, stroke=2.0)
    fg.cel_capsule(33, 33, 55, 15, 3.0, fill=P.IRON_HI, shade=P.INK, hi=P.WHITE, stroke=2.0)
    _save_weapon_icon(c, fg, icons_dir / "rifle_repeticion.png")

    # 7. disparo_relampago.png
    c, fg = _new_weapon_icon(P.INK, P.IRON_DARK, P.ROYAL_BLUE)
    fg.cel_capsule(16, 40, 44, 22, 4.2, fill=P.WHITE, shade=P.STEEL, hi=P.WHITE, stroke=2.0)
    fg.cel_capsule(16, 40, 18, 52, 3.8, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.8)
    bolt = [(12, 26), (28, 18), (25, 27), (54, 12), (36, 28), (40, 20)]
    fg.cel_poly(bolt, fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, hi=P.WHITE, stroke=1.6)
    _save_weapon_icon(c, fg, icons_dir / "disparo_relampago.png")

    # 8. granada_cegadora.png
    c, fg = _new_weapon_icon(P.CRIMSON_DARK, P.INK, P.CRIMSON)
    fg.cel_poly(star_polygon(32, 32, 10, 25, 11, 12), fill=P.FIRE_YELLOW, shade=EP.NEON_CYAN, hi=P.WHITE, stroke=1.6)
    fg.cel_round_rect(23, 18, 41, 47, 5.0, fill=P.STEEL_HI, shade=P.STEEL_DARK, hi=P.WHITE, stroke=2.2)
    fg.cel_round_rect(23, 27, 41, 38, 2.0, fill=EP.NEON_CYAN, shade=P.TURQUOISE, hi=P.WHITE, stroke=1.8)
    fg.cel_ellipse(42, 17, 4.5, 4.5, fill=P.TRANSPARENT, outline=P.GOLD, stroke=2.0)
    _save_weapon_icon(c, fg, icons_dir / "granada_cegadora.png")

    # 9. garras_mordidas.png
    c, fg = _new_weapon_icon(EP.CRYPTID_DARK, P.INK, EP.CRYPTID)
    for sx_off in (-10, 0, 10):
        fg.cel_poly(
            [(16 + sx_off, 14), (24 + sx_off, 12), (46 + sx_off * 0.6, 50), (38 + sx_off * 0.6, 52)],
            fill=P.CRIMSON_HI, shade=P.CRIMSON, hi=P.FIRE_YELLOW, stroke=1.6,
        )
    for fx_t in (18, 30, 42):
        fg.cel_poly([(fx_t, 12), (fx_t + 4, 24), (fx_t + 8, 12)], fill=P.WHITE, stroke=1.5)
    _save_weapon_icon(c, fg, icons_dir / "garras_mordidas.png")

    # 10. bolsas_dinero_explosivas.png
    c, fg = _new_weapon_icon(P.CRIMSON, P.CRIMSON_DARK, P.GOLD)
    fg.cel_ellipse(31, 38, 17, 16, fill=P.SAND_LIGHT, shade=P.SAND_MID, hi=P.PARCHMENT_HI, stroke=2.2)
    fg.cel_round_rect(24, 20, 38, 26, 3.0, fill=P.CRIMSON_DARK, hi=P.GOLD, stroke=1.8)
    font_s = load_western_font(4 * 18, serif=True)
    fg.outlined_text(31, 39, "$", font=font_s, fill=P.GOLD_HI, stroke_px_4x=6, extrude_px_4x=4, shade_fill=P.GOLD_DARK)
    fg.stroke_polyline([(33, 20), (41, 12), (48, 13)], color=P.LEATHER, width=2.2)
    fg.cel_poly(star_polygon(50, 13, 6, 8, 3.5), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=1.4)
    _save_weapon_icon(c, fg, icons_dir / "bolsas_dinero_explosivas.png")

    # 11. banjo_revolver_espejo.png
    c, fg = _new_weapon_icon(P.TURQUOISE, P.TURQUOISE_DARK, P.TURQUOISE_HI)
    fg.cel_capsule(24, 38, 48, 14, 3.2, fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=1.8)
    fg.cel_ellipse(22, 41, 12, 12, fill=P.PARCHMENT_HI, shade=P.SAND_LIGHT, outline=P.WOOD_MID, stroke=2.2)
    fg.cel_ellipse(44, 41, 9, 12, fill=EP.NEON_CYAN, shade=P.STEEL, hi=P.WHITE, outline=P.GOLD, stroke=2.0)
    fg.stroke_polyline([(39, 36), (49, 46)], color=P.WHITE, width=2.0)
    _save_weapon_icon(c, fg, icons_dir / "banjo_revolver_espejo.png")

    # 12. balas_de_plata.png
    c, fg = _new_weapon_icon(P.ROYAL_BLUE_DARK, P.INK, EP.RARE_GLOW)
    for bx, by in [(20, 36), (32, 30), (44, 36)]:
        fg.cel_round_rect(bx - 4.5, by - 4, bx + 4.5, by + 13, 2.0, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.WHITE, stroke=1.8)
        fg.cel_poly([(bx - 4.5, by - 3), (bx, by - 14), (bx + 4.5, by - 3)], fill=P.WHITE, shade=P.STEEL_HI, stroke=1.8)
    fg.cel_poly(star_polygon(32, 12, 4, 7.5, 2.2), fill=EP.NEON_CYAN, outline=P.INK, stroke=1.1)
    _save_weapon_icon(c, fg, icons_dir / "balas_de_plata.png")

    # 13. winchester_giratorio.png
    c, fg = _new_weapon_icon(EP.DUSTER, EP.DUSTER_DARK, P.GOLD_HI)
    fg.cel_ellipse(32, 32, 20, 20, fill=P.TRANSPARENT, outline=P.GOLD_HI, stroke=2.4)
    fg.cel_capsule(13, 45, 51, 19, 3.2, fill=P.STEEL_HI, shade=P.INK, hi=P.WHITE, stroke=2.0)
    fg.cel_capsule(13, 45, 25, 37, 4.2, fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=1.8)
    fg.cel_ellipse(32, 35, 6.5, 4.0, fill=P.TRANSPARENT, outline=P.GOLD, stroke=2.0)
    _save_weapon_icon(c, fg, icons_dir / "winchester_giratorio.png")

    # 14. espada_y_latigo.png
    c, fg = _new_weapon_icon(P.INK, P.INK, P.VIOLET)
    fg.stroke_polyline([(19, 17), (45, 17), (19, 47), (45, 47)], color=P.FIRE_YELLOW, width=3.8)
    fg.cel_ellipse(34, 35, 16, 12, fill=P.TRANSPARENT, outline=P.LEATHER, stroke=3.4)
    fg.cel_capsule(14, 50, 50, 14, 2.2, fill=P.WHITE, shade=P.STEEL, stroke=1.8)
    fg.cel_ellipse(21, 43, 6.5, 4.0, fill=P.GOLD, hi=P.GOLD_HI, stroke=1.6)
    _save_weapon_icon(c, fg, icons_dir / "espada_y_latigo.png")

    # 15. patineta_flotante.png
    c, fg = _new_weapon_icon(P.ROYAL_BLUE_DARK, P.INK, EP.NEON_CYAN)
    fg.cel_ellipse(24, 45, 7, 3.5, fill=EP.NEON_CYAN, outline=None, stroke=0)
    fg.cel_ellipse(42, 35, 7, 3.5, fill=EP.NEON_CYAN, outline=None, stroke=0)
    fg.cel_capsule(14, 40, 50, 24, 9.5, fill=EP.PINK, shade=EP.PINK_DARK, hi=EP.PINK_HI, stroke=2.2)
    fg.cel_capsule(19, 38, 45, 26, 4.0, fill=EP.NEON_CYAN, shade=P.TURQUOISE, hi=P.WHITE, stroke=1.6)
    _save_weapon_icon(c, fg, icons_dir / "patineta_flotante.png")

    # 16. moneda_de_rebote.png
    c, fg = _new_weapon_icon(P.IRON_DARK, P.INK, P.GOLD)
    fg.stroke_polyline([(11, 46), (32, 26), (53, 14)], color=P.FIRE_YELLOW, width=3.2)
    fg.cel_ellipse(32, 26, 12.5, 12.5, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.2)
    fg.draw_sheriff_star(32, 26, r_outer=6.5, r_inner=3.0, points=5, ball_tips=False, stroke=1.1)
    fg.cel_poly(star_polygon(44, 18, 4, 6.5, 2.0), fill=P.WHITE, outline=P.INK, stroke=1.0)
    _save_weapon_icon(c, fg, icons_dir / "moneda_de_rebote.png")

    # 17. doble_derringer.png
    c, fg = _new_weapon_icon(P.CRIMSON_DARK, P.INK, P.GOLD_HI)
    for ox, oy in [(-6, -5), (7, 7)]:
        fg.cel_capsule(24 + ox, 34 + oy, 42 + ox, 24 + oy, 3.8, fill=P.STEEL_HI, shade=P.STEEL, hi=P.WHITE, stroke=1.9)
        fg.cel_capsule(22 + ox, 35 + oy, 20 + ox, 45 + oy, 3.8, fill=P.PARCHMENT_HI, shade=P.BONE_DARK, stroke=1.8)
    _save_weapon_icon(c, fg, icons_dir / "doble_derringer.png")

    # 18. pistola_fantasma.png
    c, fg = _new_weapon_icon(P.VIOLET_DARK, P.INK, EP.SPECTRAL_VIOLET)
    fg.cel_ellipse(32, 32, 18, 14, fill=with_alpha(EP.NEON_CYAN, 85), outline=None, stroke=0)
    fg.cel_capsule(18, 36, 48, 20, 4.6, fill=EP.NEON_CYAN, shade=EP.SPECTRAL_VIOLET, hi=P.WHITE, stroke=2.0)
    fg.cel_capsule(18, 36, 18, 49, 4.0, fill=P.VIOLET, shade=P.VIOLET_DARK, hi=EP.NEON_CYAN, stroke=1.9)
    _save_weapon_icon(c, fg, icons_dir / "pistola_fantasma.png")

    # 19. revolver_colosal.png
    c, fg = _new_weapon_icon(P.CRIMSON, P.CRIMSON_DARK, P.GOLD_HI)
    fg.cel_poly([(9, 44), (21, 36), (24, 53), (11, 55)], fill=P.INK, hi=P.IRON_HI, stroke=2.0)
    fg.cel_capsule(20, 36, 54, 16, 6.2, fill=P.STEEL_HI, shade=P.STEEL_DARK, hi=P.WHITE, stroke=2.2)
    fg.cel_round_rect(20, 28, 35, 41, 3.2, fill=P.WHITE, shade=P.STEEL, stroke=2.0)
    fg.stroke_polyline([(36, 26), (50, 18)], color=EP.NEON_CYAN, width=2.2)
    _save_weapon_icon(c, fg, icons_dir / "revolver_colosal.png")

    # 20. canon_brazo_cyborg.png
    c, fg = _new_weapon_icon(P.IRON_DARK, P.INK, P.CRIMSON_HI)
    fg.cel_capsule(14, 44, 46, 22, 9.2, fill=P.STEEL, shade=P.IRON_DARK, hi=P.WHITE, stroke=2.4)
    fg.cel_ellipse(47, 21, 6.5, 8.5, fill=P.INK, outline=P.STEEL_HI, stroke=2.0)
    fg.cel_ellipse(47, 21, 4.0, 5.2, fill=EP.NEON_CYAN, hi=P.WHITE, outline=P.CRIMSON, stroke=1.4)
    _save_weapon_icon(c, fg, icons_dir / "canon_brazo_cyborg.png")

    # 21. pistola_galactica_patada.png
    c, fg = _new_weapon_icon(P.ROYAL_BLUE, P.ROYAL_BLUE_DARK, P.FIRE_YELLOW)
    fg.stroke_polyline([(14, 48), (28, 16), (52, 22)], color=P.FIRE_YELLOW, width=4.0)
    fg.cel_round_rect(18, 26, 48, 35, 3.0, fill=P.IRON_DARK, shade=P.INK, hi=P.STEEL_HI, stroke=2.0)
    fg.cel_poly([(18, 34), (27, 34), (24, 49), (15, 48)], fill=P.INK, hi=P.IRON, stroke=1.8)
    fg.cel_poly(star_polygon(51, 29, 4, 6.5, 2.0), fill=EP.NEON_CYAN, outline=P.INK, stroke=1.0)
    _save_weapon_icon(c, fg, icons_dir / "pistola_galactica_patada.png")

    # 22. doble_carrillera_carabina.png
    c, fg = _new_weapon_icon(EP.KHAKI, EP.KHAKI_DARK, P.GOLD_HI)
    fg.stroke_polyline([(15, 17), (49, 47)], color=P.LEATHER_DARK, width=6.5)
    fg.stroke_polyline([(49, 17), (15, 47)], color=P.LEATHER_DARK, width=6.5)
    for t_b in (21, 32, 43):
        fg.cel_ellipse(t_b, t_b, 2.6, 2.6, fill=P.GOLD_HI, stroke=1.0)
        fg.cel_ellipse(64 - t_b, t_b, 2.6, 2.6, fill=P.GOLD_HI, stroke=1.0)
    fg.cel_capsule(11, 47, 53, 17, 3.2, fill=P.IRON_DARK, shade=P.INK, hi=P.STEEL_HI, stroke=2.0)
    fg.cel_capsule(11, 47, 29, 34, 4.2, fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=1.9)
    _save_weapon_icon(c, fg, icons_dir / "doble_carrillera_carabina.png")

    # --- 9 New Pooled Projectile & Summon Sprites (RGBA, exact dimensions!) ---

    # 1. shotgun_pellet.png (24x24 RGBA)
    c = CartoonCanvas(24, 24, scale=4)
    fg = c.new_layer()
    fg.cel_poly([(2, 12), (11, 7), (11, 17)], fill=P.FIRE_ORANGE, shade=P.FIRE_RED, outline=None, stroke=0)
    fg.cel_ellipse(14, 12, 6.2, 6.2, fill=P.GOLD_HI, shade=P.BRONZE, hi=P.WHITE, stroke=1.6)
    c.composite(fg, outline_1x=1.2)
    save_rgba_png(c.finalize(), proj_dir / "shotgun_pellet.png")

    # 2. silver_bullet.png (36x20 RGBA — pointing +X right)
    c = CartoonCanvas(36, 20, scale=4)
    fg = c.new_layer()
    fg.cel_poly([(2, 10), (14, 5), (14, 15)], fill=EP.NEON_CYAN, shade=P.TURQUOISE, outline=None, stroke=0)
    fg.cel_round_rect(11, 5.5, 24, 14.5, 2.0, fill=P.STEEL_HI, shade=P.STEEL, hi=P.WHITE, stroke=1.5)
    fg.cel_poly([(23, 5.5), (33, 10), (23, 14.5)], fill=P.WHITE, shade=P.STEEL_HI, stroke=1.5)
    c.composite(fg, outline_1x=1.1)
    save_rgba_png(c.finalize(), proj_dir / "silver_bullet.png")

    # 3. ghost_bullet.png (36x24 RGBA — pointing +X right)
    c = CartoonCanvas(36, 24, scale=4)
    fg = c.new_layer()
    fg.cel_poly([(2, 12), (9, 6), (17, 5), (17, 19), (8, 18)], fill=with_alpha(EP.SPECTRAL_VIOLET, 190), outline=None, stroke=0)
    fg.cel_capsule(13, 12, 29, 12, 5.8, fill=EP.NEON_CYAN, shade=EP.SPECTRAL_VIOLET, hi=P.WHITE, stroke=1.6)
    fg.cel_ellipse(27, 10, 1.8, 1.8, fill=P.INK, outline=None, stroke=0)
    c.composite(fg, outline_1x=1.1)
    save_rgba_png(c.finalize(), proj_dir / "ghost_bullet.png")

    # 4. plasma_bolt.png (40x24 RGBA — pointing +X right)
    c = CartoonCanvas(40, 24, scale=4)
    fg = c.new_layer()
    c.cel_ellipse(21, 12, 16, 8, fill=with_alpha(P.CRIMSON_HI, 115), outline=None, stroke=0)
    fg.cel_capsule(7, 12, 33, 12, 5.2, fill=EP.NEON_CYAN, shade=P.CRIMSON, hi=P.WHITE, stroke=1.6)
    fg.stroke_polyline([(6, 8), (15, 15), (25, 8), (35, 13)], color=P.WHITE, width=1.6)
    c.composite(fg, outline_1x=1.1)
    save_rgba_png(c.finalize(), proj_dir / "plasma_bolt.png")

    # 5. flashbang_grenade.png (40x40 RGBA)
    c = CartoonCanvas(40, 40, scale=4)
    fg = c.new_layer()
    fg.cel_round_rect(12, 10, 28, 33, 4.5, fill=P.STEEL_HI, shade=P.STEEL_DARK, hi=P.WHITE, stroke=1.8)
    fg.cel_round_rect(12, 17, 28, 25, 2.0, fill=EP.NEON_CYAN, shade=P.GOLD, hi=P.WHITE, stroke=1.5)
    fg.cel_ellipse(28, 9, 4.0, 4.0, fill=P.TRANSPARENT, outline=P.GOLD, stroke=1.8)
    c.composite(fg, outline_1x=1.2)
    save_rgba_png(c.finalize(), proj_dir / "flashbang_grenade.png")

    # 6. money_bag_bomb.png (48x48 RGBA)
    c = CartoonCanvas(48, 48, scale=4)
    fg = c.new_layer()
    fg.cel_ellipse(24, 29, 14.5, 13.5, fill=P.SAND_LIGHT, shade=P.SAND_MID, hi=P.PARCHMENT_HI, stroke=2.0)
    fg.cel_round_rect(18, 14, 30, 19, 2.5, fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=1.6)
    font_mb = load_western_font(4 * 15, serif=True)
    fg.outlined_text(24, 30, "$", font=font_mb, fill=P.GOLD_HI, stroke_px_4x=5, extrude_px_4x=3, shade_fill=P.GOLD_DARK)
    fg.stroke_polyline([(25, 14), (32, 8)], color=P.LEATHER, width=1.8)
    fg.cel_poly(star_polygon(35, 7, 6, 6.0, 2.5), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=1.2)
    c.composite(fg, outline_1x=1.3)
    save_rgba_png(c.finalize(), proj_dir / "money_bag_bomb.png")

    # 7. trick_coin.png (32x32 RGBA)
    c = CartoonCanvas(32, 32, scale=4)
    fg = c.new_layer()
    fg.cel_ellipse(16, 16, 11.5, 11.5, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.8)
    fg.cel_ellipse(16, 16, 8.0, 8.0, fill=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.2)
    fg.draw_sheriff_star(16, 16, r_outer=5.5, r_inner=2.5, points=5, ball_tips=False, stroke=1.0)
    c.composite(fg, outline_1x=1.2)
    save_rgba_png(c.finalize(), proj_dir / "trick_coin.png")

    # 8. hoverboard_disc.png (64x36 RGBA — pointing +X right)
    c = CartoonCanvas(64, 36, scale=4)
    fg = c.new_layer()
    fg.cel_ellipse(18, 25, 9, 4.5, fill=with_alpha(EP.NEON_CYAN, 170), outline=None, stroke=0)
    fg.cel_ellipse(46, 25, 9, 4.5, fill=with_alpha(EP.NEON_CYAN, 170), outline=None, stroke=0)
    fg.cel_capsule(11, 17, 53, 17, 9.0, fill=EP.PINK, shade=EP.PINK_DARK, hi=EP.PINK_HI, stroke=2.0)
    fg.cel_capsule(16, 17, 48, 17, 3.8, fill=EP.NEON_CYAN, shade=P.TURQUOISE, hi=P.WHITE, stroke=1.4)
    c.composite(fg, outline_1x=1.2)
    save_rgba_png(c.finalize(), proj_dir / "hoverboard_disc.png")

    # 9. stampede_horse.png (80x64 RGBA — galloping Cartoon 2D mustang facing +X right!)
    c = CartoonCanvas(80, 64, scale=4)
    c.ground_shadow(40, 57, 26, 5.0, alpha=85)
    fg = c.new_layer()
    # Dust cloud behind rear hooves + flowing dark tail
    fg.cel_ellipse(10, 50, 7.5, 5.5, fill=with_alpha(P.SAND_HI, 185), stroke=1.2)
    fg.cel_poly([(20, 29), (6, 24), (4, 34), (16, 36)], fill=P.WOOD_DEEP, shade=P.INK, stroke=1.8)
    # Galloping legs (extended front & rear!)
    fg.cel_capsule(23, 38, 10, 51, 3.2, fill=P.LEATHER_DARK, shade=P.INK, stroke=1.6)
    fg.cel_capsule(27, 39, 19, 54, 3.4, fill=P.LEATHER, shade=P.LEATHER_DARK, stroke=1.6)
    fg.cel_capsule(50, 38, 63, 52, 3.2, fill=P.LEATHER_DARK, shade=P.INK, stroke=1.6)
    fg.cel_capsule(53, 37, 72, 46, 3.4, fill=P.LEATHER, shade=P.LEATHER_DARK, stroke=1.6)
    # Muscular chestnut torso + Western saddle & red blanket
    fg.cel_capsule(25, 34, 52, 33, 10.5, fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=2.2)
    fg.cel_round_rect(31, 22, 46, 34, 3.5, fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=1.6)
    fg.cel_poly([(33, 21), (45, 22), (43, 31), (34, 31)], fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=1.6)
    # Flowing dark mane + proud neck & head facing +X right
    fg.cel_poly([(46, 26), (54, 10), (61, 13), (53, 29)], fill=P.WOOD_DEEP, stroke=1.6)
    fg.cel_capsule(51, 30, 60, 16, 6.8, fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=2.0)
    fg.cel_poly([(57, 10), (64, 5), (63, 14)], fill=P.LEATHER, stroke=1.5)
    fg.cel_poly([(57, 12), (75, 18), (73, 25), (58, 23)], fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=2.0)
    fg.cel_ellipse(64, 16, 2.0, 2.0, fill=P.INK, stroke=0.8)
    fg.cel_ellipse(72, 21, 3.0, 3.2, fill=P.SAND_LIGHT, stroke=1.2)
    fg.stroke_polyline([(58, 22), (71, 22)], color=P.GOLD, width=1.6)  # Bridle strap
    c.composite(fg, outline_1x=1.4)
    save_rgba_png(c.finalize(), proj_dir / "stampede_horse.png")

    print("[Weapons22] Generated 22 starter weapon icons & 9 pooled projectiles/summons.")


def main() -> None:
    project_root = TOOLS_DIR.parent
    images_root = project_root / "assets" / "images"
    ui_dir = images_root / "ui"
    portraits_dir = ui_dir / "portraits" / "new_portraits"
    chars_dir = images_root / "characters"
    weapons_root = images_root / "weapons"

    generate_slot_machine_ui(ui_dir)
    generate_rarity_wanted_frames(ui_dir)
    if not (ui_dir / "portraits" / "new_character_portraits").is_dir():
        generate_expansion_22_portraits(portraits_dir)
    generate_expansion_22_sheets(chars_dir)
    generate_expansion_22_weapons_and_projectiles(weapons_root)
    print("\n=== ALL 83 EXPANSION 22 ASSETS GENERATED SUCCESSFULLY ===")


if __name__ == "__main__":
    main()
