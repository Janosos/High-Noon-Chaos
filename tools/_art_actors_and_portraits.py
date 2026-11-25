#!/usr/bin/env python3
"""Playable character sheets (512x64), enemy/boss sheets (512x64 & 768x96), and 7 Wanted Portraits (256x256)."""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image

from _art_core import (
    CartoonCanvas,
    P,
    Point,
    RGBA,
    save_png,
    star_polygon,
    with_alpha,
)


# ---------------------------------------------------------------------------
# Animation Kinematics Helper (8 frames: 0..3 Idle, 4..7 Walk)
# ---------------------------------------------------------------------------


def _actor_pose(frame: int) -> dict[str, float | bool]:
    if frame < 4:
        # Idle breathing + frame-2 blink
        bobs = [0.0, -1.4, -0.6, 0.8]
        tilts = [0.0, -1.5, 0.0, 1.2]
        return {
            "bob": bobs[frame],
            "stride": 0.0,
            "arm_swing": [0.0, -1.0, -0.5, 0.8][frame],
            "blink": (frame == 2),
            "tilt": tilts[frame],
            "phase": frame / 4.0,
            "walking": False,
        }
    w = frame - 4
    # 4-step expressive run/walk cycle
    strides = [5.8, 0.0, -5.8, 0.0]
    bobs = [-2.0, 1.2, -2.0, 1.2]
    arms = [-3.5, 0.0, 3.5, 0.0]
    return {
        "bob": bobs[w],
        "stride": strides[w],
        "arm_swing": arms[w],
        "blink": False,
        "tilt": strides[w] * 0.35,
        "phase": w / 4.0,
        "walking": True,
    }


def _draw_cowboy_boots_and_legs(
    fg: CartoonCanvas,
    cx: float,
    hip_y: float,
    stride: float,
    pants_col: RGBA,
    pants_shade: RGBA,
    boot_col: RGBA = P.WOOD_DARK,
    spurs: bool = False,
    snake_peek: bool = False,
) -> None:
    # Back leg (left)
    lx_foot = cx - 4.5 - stride
    ly_foot = 56.5 - abs(stride) * 0.22
    fg.cel_capsule(cx - 3.5, hip_y, lx_foot, ly_foot - 4, 3.3, fill=pants_shade, shade=P.INK, stroke=1.8)
    fg.cel_round_rect(lx_foot - 3.5, ly_foot - 5.5, lx_foot + 5.0, ly_foot + 1.5, 2.2, fill=boot_col, shade=P.WOOD_DEEP, stroke=1.8)
    if spurs:
        fg.cel_ellipse(lx_foot - 4.5, ly_foot - 1.5, 2.0, 2.0, fill=P.GOLD, stroke=1.1)

    # Front leg (right)
    rx_foot = cx + 4.5 + stride
    ry_foot = 56.5 - abs(stride) * 0.22
    fg.cel_capsule(cx + 3.0, hip_y, rx_foot, ry_foot - 4, 3.5, fill=pants_col, shade=pants_shade, stroke=1.8)
    fg.cel_round_rect(rx_foot - 3.5, ry_foot - 5.5, rx_foot + 5.5, ry_foot + 1.5, 2.2, fill=boot_col, shade=P.WOOD_DEEP, hi=P.WOOD_MID, stroke=1.8)
    if spurs:
        fg.cel_ellipse(rx_foot - 4.5, ry_foot - 1.5, 2.2, 2.2, fill=P.GOLD, hi=P.GOLD_HI, stroke=1.1)
    if snake_peek:
        fg.cel_capsule(rx_foot + 1.5, ry_foot - 6.5, rx_foot + 5.5, ry_foot - 10.0, 1.8, fill=P.VENOM, shade=P.VENOM_DARK, stroke=1.2)


def _draw_mini_revolver(fg: CartoonCanvas, hx: float, hy: float, barrel_len: float = 10.5, gold_trim: bool = False) -> None:
    fg.cel_capsule(hx - 1, hy + 1, hx - 3.5, hy + 6.5, 2.1, fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=1.5)
    fg.cel_round_rect(hx - 1, hy - 2.8, hx + barrel_len, hy + 1.6, 1.5, fill=P.GOLD if gold_trim else P.STEEL, shade=P.GOLD_DARK if gold_trim else P.STEEL_DARK, hi=P.WHITE, stroke=1.6)
    fg.cel_ellipse(hx + 1.5, hy - 0.5, 2.6, 2.4, fill=P.IRON_HI, shade=P.IRON_DARK, stroke=1.3)


# ---------------------------------------------------------------------------
# 1. Playable Characters (512x64 RGBA = 8x 64x64)
# ---------------------------------------------------------------------------


def generate_arturo_morgan_sheet(out_path: Path) -> None:
    """Arturo Morgán: Weathered brown hat, blue shirt, red bandana, gunbelt & revolver."""
    sheet = Image.new("RGBA", (512, 64), P.TRANSPARENT)
    for f in range(8):
        pose = _actor_pose(f)
        bob = float(pose["bob"])
        stride = float(pose["stride"])
        arm_sw = float(pose["arm_swing"])
        blink = bool(pose["blink"])

        c = CartoonCanvas(64, 64, scale=4)
        c.ground_shadow(31, 58, 14.5, 4.5, alpha=95)
        fg = c.new_layer()

        # Legs & cowboy boots
        _draw_cowboy_boots_and_legs(fg, 30, 43 + bob, stride, P.WOOD_DARK, P.WOOD_DEEP, boot_col=P.LEATHER_DARK)

        # Back arm
        fg.cel_capsule(22, 33 + bob, 18 - arm_sw * 0.5, 42 + bob, 3.2, fill=P.DENIM_DARK, shade=P.INK, stroke=1.8)
        fg.cel_ellipse(18 - arm_sw * 0.5, 43 + bob, 2.8, 2.6, fill=P.SKIN_DARK, stroke=1.5)

        # Torso: Blue frontier shirt + brown leather bandolier + gunbelt
        fg.cel_round_rect(21, 29 + bob, 39, 45 + bob, 5.0, fill=P.DENIM, shade=P.DENIM_DARK, hi=P.DENIM_HI, stroke=2.0)
        fg.stroke_polyline([(23, 31 + bob), (37, 43 + bob)], color=P.LEATHER, width=2.4)
        fg.cel_round_rect(20.5, 41 + bob, 39.5, 45.5 + bob, 2.0, fill=P.LEATHER_DARK, shade=P.INK, stroke=1.6)
        fg.cel_round_rect(29, 41 + bob, 34, 45.5 + bob, 1.2, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.3)

        # Red knotted neckerchief + fluttering tail
        fg.cel_poly(
            [(20, 29 + bob), (13, 32 + bob - arm_sw * 0.3), (17, 36 + bob)],
            fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=1.6,
        )
        fg.cel_poly(
            [(21, 28 + bob), (39, 28 + bob), (32, 35 + bob), (25, 33 + bob)],
            fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=1.8,
        )

        # Head (rugged stubble + expressive eyes)
        fg.cel_ellipse(31, 22 + bob, 9.8, 8.8, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=2.0)
        # Jaw stubble shadow
        fg.cel_ellipse(32, 26.2 + bob, 7.2, 3.4, fill=with_alpha(P.WOOD_MID, 95), outline=None, stroke=0)
        if blink:
            fg.stroke_polyline([(28, 22 + bob), (31.5, 22 + bob)], color=P.INK, width=1.6)
            fg.stroke_polyline([(34.5, 22 + bob), (38, 22 + bob)], color=P.INK, width=1.6)
        else:
            fg.cel_ellipse(30, 21.8 + bob, 1.7, 2.1, fill=P.INK, stroke=0.8)
            fg.cel_ellipse(36, 21.8 + bob, 1.7, 2.1, fill=P.INK, stroke=0.8)
            fg.cel_ellipse(29.5, 21.1 + bob, 0.7, 0.7, fill=P.WHITE, outline=None, stroke=0)
            fg.cel_ellipse(35.5, 21.1 + bob, 0.7, 0.7, fill=P.WHITE, outline=None, stroke=0)
        # Determined brows
        fg.stroke_polyline([(27.5, 19.2 + bob), (31.8, 19.8 + bob)], color=P.WOOD_DEEP, width=1.6)
        fg.stroke_polyline([(34.2, 19.8 + bob), (38.2, 19.0 + bob)], color=P.WOOD_DEEP, width=1.6)

        # Weathered brown leather cowboy hat + rope band
        fg.cel_poly(
            [(20, 15 + bob), (24, 6 + bob), (31, 8 + bob), (37, 6 + bob), (41, 15 + bob)],
            fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=2.0,
        )
        fg.stroke_polyline([(21, 14.5 + bob), (40, 14.5 + bob)], color=P.SAND_MID, width=2.0)
        fg.cel_ellipse(31, 16 + bob, 15.5, 3.8, fill=P.WOOD_DARK, shade=P.WOOD_DEEP, hi=P.WOOD_LIGHT, stroke=2.0)

        # Front gun arm + silver revolver
        fg.cel_capsule(35, 34 + bob, 42, 37 + bob + arm_sw * 0.25, 3.2, fill=P.DENIM, shade=P.DENIM_DARK, stroke=1.8)
        fg.cel_ellipse(43, 37 + bob + arm_sw * 0.25, 2.7, 2.5, fill=P.SKIN, stroke=1.5)
        _draw_mini_revolver(fg, 44, 36.5 + bob + arm_sw * 0.25, barrel_len=11.0)

        c.composite(fg, outline_1x=1.6)
        sheet.paste(c.finalize(), (f * 64, 0))

    save_png(sheet, out_path)


def generate_comisario_leno_sheet(out_path: Path) -> None:
    """El Comisario Leño: Tall brown hat, cow-print vest, yellow plaid shirt, sheriff star & spurs."""
    sheet = Image.new("RGBA", (512, 64), P.TRANSPARENT)
    for f in range(8):
        pose = _actor_pose(f)
        bob = float(pose["bob"])
        stride = float(pose["stride"])
        arm_sw = float(pose["arm_swing"])
        blink = bool(pose["blink"])

        c = CartoonCanvas(64, 64, scale=4)
        c.ground_shadow(31, 58, 14.5, 4.5, alpha=95)
        fg = c.new_layer()

        # Blue jeans + brown boots with golden spurs + peeking boot snake!
        _draw_cowboy_boots_and_legs(
            fg, 30, 43 + bob, stride, P.DENIM, P.DENIM_DARK,
            boot_col=P.WOOD_MID, spurs=True, snake_peek=(f % 2 == 0),
        )

        # Back arm (yellow plaid sleeve)
        fg.cel_capsule(22, 33 + bob, 17 - arm_sw * 0.5, 41 + bob, 3.1, fill=P.GOLD_DARK, shade=P.WOOD_MID, stroke=1.8)
        fg.cel_ellipse(17 - arm_sw * 0.5, 42 + bob, 2.7, 2.5, fill=P.SKIN, stroke=1.5)

        # Yellow plaid shirt torso + Cow-print white vest!
        fg.cel_round_rect(21, 29 + bob, 39, 45 + bob, 4.8, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.0)
        fg.stroke_polyline([(26, 30 + bob), (26, 44 + bob)], color=P.FIRE_ORANGE, width=1.1)
        fg.stroke_polyline([(34, 30 + bob), (34, 44 + bob)], color=P.FIRE_ORANGE, width=1.1)
        # Left & right panels of white cow-print vest
        fg.cel_round_rect(21, 29.5 + bob, 28.5, 43 + bob, 2.5, fill=P.WHITE, shade=P.BONE_DARK, stroke=1.6)
        fg.cel_round_rect(32.5, 29.5 + bob, 39, 43 + bob, 2.5, fill=P.WHITE, shade=P.BONE_DARK, stroke=1.6)
        # Black cow spots
        fg.cel_ellipse(24.5, 34 + bob, 2.2, 1.8, fill=P.INK, outline=None, stroke=0)
        fg.cel_ellipse(36.0, 38 + bob, 2.4, 1.9, fill=P.INK, outline=None, stroke=0)
        # Belt + holster
        fg.cel_round_rect(20.5, 41.5 + bob, 39.5, 45.5 + bob, 2.0, fill=P.LEATHER, shade=P.LEATHER_DARK, stroke=1.6)
        fg.cel_ellipse(31, 43.5 + bob, 2.8, 2.2, fill=P.GOLD, stroke=1.2)
        # Red neckerchief + Golden Sheriff Star on chest
        fg.cel_poly([(23, 28.5 + bob), (38, 28.5 + bob), (31, 34 + bob)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=1.6)
        fg.draw_sheriff_star(25.5, 34.5 + bob, r_outer=3.8, r_inner=1.8, points=5, ball_tips=False, stroke=1.1)

        # Head (cheerful toy-lawman smile + rosy cheeks)
        fg.cel_ellipse(31, 22.5 + bob, 9.4, 8.6, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=2.0)
        fg.cel_ellipse(26.5, 24.5 + bob, 1.8, 1.2, fill=with_alpha(P.CRIMSON_HI, 130), outline=None, stroke=0)
        if blink:
            fg.stroke_polyline([(28, 22 + bob), (31.2, 22 + bob)], color=P.INK, width=1.6)
            fg.stroke_polyline([(34.5, 22 + bob), (37.8, 22 + bob)], color=P.INK, width=1.6)
        else:
            fg.cel_ellipse(29.8, 21.8 + bob, 1.7, 2.2, fill=P.INK, stroke=0.8)
            fg.cel_ellipse(35.8, 21.8 + bob, 1.7, 2.2, fill=P.INK, stroke=0.8)
            fg.cel_ellipse(29.3, 21.0 + bob, 0.7, 0.7, fill=P.WHITE, outline=None, stroke=0)
            fg.cel_ellipse(35.3, 21.0 + bob, 0.7, 0.7, fill=P.WHITE, outline=None, stroke=0)
        fg.stroke_polyline([(30.5, 25.8 + bob), (33.5, 26.6 + bob), (36.0, 25.4 + bob)], color=P.INK, width=1.4)

        # Tall curved warm-brown Sheriff Hat with gold star emblem
        fg.cel_round_rect(22.5, 4.5 + bob, 39.5, 16.5 + bob, 5.5, fill=P.WOOD_LIGHT, shade=P.WOOD_MID, hi=P.WOOD_HI, stroke=2.0)
        fg.stroke_polyline([(22.8, 14.2 + bob), (39.2, 14.2 + bob)], color=P.WOOD_DARK, width=2.0)
        fg.draw_sheriff_star(32, 10.2 + bob, r_outer=3.5, r_inner=1.6, points=5, ball_tips=False, stroke=1.0)
        fg.cel_ellipse(31, 15.8 + bob, 15.8, 3.6, fill=P.WOOD_LIGHT, shade=P.WOOD_MID, hi=P.WOOD_HI, stroke=2.0)

        # Front arm twirling coiled lasso rope!
        fg.cel_capsule(35, 34 + bob, 43, 35 + bob + arm_sw * 0.3, 3.0, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.8)
        fg.cel_ellipse(44, 35 + bob + arm_sw * 0.3, 2.6, 2.4, fill=P.SKIN, stroke=1.5)
        fg.cel_ellipse(49.5, 33 + bob + arm_sw * 0.3, 6.8, 4.8, fill=P.TRANSPARENT, outline=P.INK, stroke=3.2)
        fg.cel_ellipse(49.5, 33 + bob + arm_sw * 0.3, 6.8, 4.8, fill=P.TRANSPARENT, outline=P.SAND_MID, stroke=1.7)

        c.composite(fg, outline_1x=1.6)
        sheet.paste(c.finalize(), (f * 64, 0))

    save_png(sheet, out_path)


def generate_tipo_sin_apodo_sheet(out_path: Path) -> None:
    """El Tipo Sin Apodo: Olive geometric poncho, tilted flat-brim hat, glowing cigar & sniper barrel."""
    sheet = Image.new("RGBA", (512, 64), P.TRANSPARENT)
    for f in range(8):
        pose = _actor_pose(f)
        bob = float(pose["bob"])
        stride = float(pose["stride"])
        arm_sw = float(pose["arm_swing"])

        c = CartoonCanvas(64, 64, scale=4)
        c.ground_shadow(31, 58, 14.5, 4.5, alpha=95)
        fg = c.new_layer()

        # Dark trousers & dusty boots under poncho
        _draw_cowboy_boots_and_legs(fg, 30, 44 + bob, stride, P.IRON_DARK, P.INK, boot_col=P.WOOD_DARK)

        # Long sniper rifle barrel poking out forward from beneath poncho
        rifle_y = 37 + bob + arm_sw * 0.18
        fg.cel_capsule(34, rifle_y, 56, rifle_y - 2.0, 2.1, fill=P.STEEL_DARK, shade=P.INK, hi=P.STEEL_HI, stroke=1.6)
        fg.cel_capsule(39, rifle_y - 3.6, 48, rifle_y - 4.6, 1.5, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.3)

        # Flowing Olive-Green Poncho with cream geometric zigzag border!
        poncho_pts = [
            (20, 27 + bob),
            (41, 27 + bob),
            (45 + arm_sw * 0.25, 43 + bob),
            (32, 48 + bob),
            (15 - arm_sw * 0.35, 44 + bob),
        ]
        fg.cel_poly(poncho_pts, fill=P.PONCHO, shade=P.PONCHO_DARK, hi=P.PONCHO_HI, stroke=2.1)
        # Cream woven zigzag stripe across poncho
        zig = [
            (18, 40 + bob), (23, 37 + bob), (27, 41 + bob),
            (32, 37 + bob), (37, 41 + bob), (42, 38 + bob),
        ]
        fg.stroke_polyline(zig, color=P.SAND_HI, width=1.9)
        fg.stroke_polyline([(24, 28.5 + bob), (31, 33 + bob), (38, 28.5 + bob)], color=P.SAND_LIGHT, width=1.6)

        # Head (shadowed brow, squinting steel gaze, glowing cigar + animated smoke puff!)
        fg.cel_ellipse(31, 22.5 + bob, 9.2, 8.2, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=2.0)
        fg.cel_ellipse(32, 26 + bob, 6.8, 3.2, fill=with_alpha(P.WOOD_DARK, 105), outline=None, stroke=0)
        # Squinting eyes
        fg.stroke_polyline([(28.2, 21.5 + bob), (32.0, 21.8 + bob)], color=P.INK, width=1.9)
        fg.stroke_polyline([(34.5, 21.8 + bob), (38.2, 21.4 + bob)], color=P.INK, width=1.9)

        # Lit cigarillo + orange ember + floating smoke puff
        fg.cel_capsule(36.5, 25.5 + bob, 44.0, 26.8 + bob, 1.4, fill=P.WOOD_LIGHT, shade=P.WOOD_DARK, stroke=1.2)
        fg.cel_ellipse(44.5, 26.9 + bob, 1.6, 1.6, fill=P.FIRE_ORANGE, hi=P.FIRE_YELLOW, stroke=0.9)
        smoke_y = 21.5 + bob - (f % 4) * 2.1
        smoke_x = 46.5 + (f % 2) * 1.4
        fg.cel_ellipse(smoke_x, smoke_y, 2.8, 2.2, fill=with_alpha(P.STEEL_HI, 165), outline=P.INK, stroke=0.9)

        # Low-tilted flat-brimmed dusty brown hat
        fg.cel_poly(
            [(22, 16 + bob), (24, 9 + bob), (38, 8.5 + bob), (40, 15.5 + bob)],
            fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=2.0,
        )
        fg.stroke_polyline([(22.5, 14.5 + bob), (39.5, 14.0 + bob)], color=P.GOLD_DARK, width=1.8)
        fg.cel_poly(
            [(14, 17.5 + bob), (48, 15.2 + bob), (46, 18.5 + bob), (16, 20.0 + bob)],
            fill=P.LEATHER_DARK, shade=P.WOOD_DEEP, hi=P.LEATHER_HI, stroke=2.0,
        )

        c.composite(fg, outline_1x=1.6)
        sheet.paste(c.finalize(), (f * 64, 0))

    save_png(sheet, out_path)


# ---------------------------------------------------------------------------
# 2. Regular Enemies (512x64 RGBA = 8x 64x64)
# ---------------------------------------------------------------------------


def generate_bandit_sheet(out_path: Path) -> None:
    """Bandido Forajido: Black hat, purple/red face bandana, angry brows & iron pistol."""
    sheet = Image.new("RGBA", (512, 64), P.TRANSPARENT)
    for f in range(8):
        pose = _actor_pose(f)
        bob = float(pose["bob"])
        stride = float(pose["stride"])
        arm_sw = float(pose["arm_swing"])

        c = CartoonCanvas(64, 64, scale=4)
        c.ground_shadow(31, 58, 14, 4.5, alpha=95)
        fg = c.new_layer()

        _draw_cowboy_boots_and_legs(fg, 30, 43 + bob, stride, P.IRON_DARK, P.INK, boot_col=P.WOOD_DEEP)

        # Dark outlaw shirt & vest
        fg.cel_round_rect(21, 30 + bob, 39, 45 + bob, 4.8, fill=P.CRIMSON_DARK, shade=P.WOOD_DEEP, hi=P.CRIMSON, stroke=2.0)
        fg.cel_round_rect(21, 30 + bob, 28, 43 + bob, 2.0, fill=P.IRON_DARK, stroke=1.5)
        fg.cel_round_rect(33, 30 + bob, 39, 43 + bob, 2.0, fill=P.IRON_DARK, stroke=1.5)
        fg.cel_round_rect(20.5, 41.5 + bob, 39.5, 45 + bob, 1.8, fill=P.LEATHER_DARK, stroke=1.5)

        # Head + Purple/Crimson outlaw bandana mask covering nose & mouth!
        fg.cel_ellipse(31, 22.5 + bob, 9.4, 8.5, fill=P.SKIN, shade=P.SKIN_DARK, stroke=2.0)
        fg.cel_poly(
            [(21.5, 22.5 + bob), (40.5, 22.5 + bob), (37, 32 + bob), (31, 35 + bob), (24, 31.5 + bob)],
            fill=P.VIOLET, shade=P.VIOLET_DARK, hi=P.VIOLET_HI, stroke=2.0,
        )
        # Furious V-shaped eyebrows + glaring eyes
        fg.cel_ellipse(28.8, 20.5 + bob, 2.1, 2.0, fill=P.GOLD_HI, stroke=1.2)
        fg.cel_ellipse(35.8, 20.5 + bob, 2.1, 2.0, fill=P.GOLD_HI, stroke=1.2)
        fg.cel_ellipse(29.2, 20.6 + bob, 1.0, 1.0, fill=P.INK, outline=None, stroke=0)
        fg.cel_ellipse(35.4, 20.6 + bob, 1.0, 1.0, fill=P.INK, outline=None, stroke=0)
        fg.stroke_polyline([(26.0, 17.8 + bob), (31.2, 20.0 + bob)], color=P.INK, width=2.1)
        fg.stroke_polyline([(38.8, 17.8 + bob), (33.6, 20.0 + bob)], color=P.INK, width=2.1)

        # Black slouch outlaw hat with crimson band
        fg.cel_poly([(20, 15 + bob), (24, 6 + bob), (32, 8.5 + bob), (39, 5.5 + bob), (42, 15 + bob)], fill=P.IRON_DARK, shade=P.INK, hi=P.IRON_HI, stroke=2.0)
        fg.stroke_polyline([(21, 14.5 + bob), (41, 14.5 + bob)], color=P.CRIMSON, width=2.0)
        fg.cel_ellipse(31, 15.8 + bob, 15.5, 3.8, fill=P.IRON_DARK, shade=P.INK, hi=P.IRON, stroke=2.0)

        # Pistol arm
        fg.cel_capsule(35, 34 + bob, 43, 36 + bob + arm_sw * 0.3, 3.0, fill=P.CRIMSON_DARK, stroke=1.8)
        _draw_mini_revolver(fg, 44, 35.5 + bob + arm_sw * 0.3, barrel_len=10.0)

        c.composite(fg, outline_1x=1.6)
        sheet.paste(c.finalize(), (f * 64, 0))

    save_png(sheet, out_path)


def generate_scorpion_sheet(out_path: Path) -> None:
    """Escorpión Gigante: Rust-red carapace, snapping pincers & arched tail with neon-green venom stinger."""
    sheet = Image.new("RGBA", (512, 64), P.TRANSPARENT)
    for f in range(8):
        bob = math.sin(f * math.pi / 2.0) * 1.3
        leg_phase = -1.0 if f % 2 == 0 else 1.0
        pinch = 2.8 if f in (1, 5) else (0.6 if f in (3, 7) else 1.6)
        tail_sway = math.sin(f * math.pi / 4.0) * 2.5

        c = CartoonCanvas(64, 64, scale=4)
        c.ground_shadow(31, 55, 19, 5.5, alpha=95)
        fg = c.new_layer()

        # 6 scuttling jointed legs
        for idx, lx in enumerate((20.0, 28.0, 36.0)):
            off = leg_phase * (2.6 if idx % 2 == 0 else -2.6)
            fg.cel_capsule(lx, 43 + bob, lx - 4 + off, 55, 2.0, fill=P.CRIMSON_DARK, shade=P.WOOD_DEEP, stroke=1.6)
            fg.cel_capsule(lx + 3, 44 + bob, lx + 6 - off, 56, 2.0, fill=P.MESA_LIGHT, shade=P.CRIMSON_DARK, stroke=1.6)

        # Arched segmented tail curving overhead to glowing green venom stinger!
        tail_nodes = [
            (18, 39 + bob, 5.2),
            (13, 31 + bob, 4.6),
            (15, 21 + bob, 4.2),
            (23 + tail_sway * 0.5, 14 + bob, 3.8),
            (33 + tail_sway, 13 + bob, 3.5),
        ]
        for nx, ny, nr in tail_nodes:
            fg.cel_ellipse(nx, ny, nr, nr * 0.88, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.FIRE_ORANGE, stroke=1.9)

        # Glowing neon-green venomous stinger bulb + sharp curved barb!
        sx, sy = 41.0 + tail_sway, 15.5 + bob
        fg.cel_poly(
            [(sx - 4, sy - 3), (sx + 6, sy - 1), (sx + 10, sy + 6), (sx + 1, sy + 4)],
            fill=P.VENOM, shade=P.VENOM_DARK, hi=P.VENOM_HI, stroke=2.0,
        )
        if f % 2 == 1:
            fg.cel_ellipse(sx + 9.5, sy + 9.5, 1.8, 2.6, fill=P.VENOM_HI, outline=P.INK, stroke=1.0)

        # Armored segmented body
        fg.cel_ellipse(29, 40 + bob, 13.5, 8.2, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.FIRE_ORANGE, stroke=2.2)
        for seg_x in (24, 29, 34):
            fg.stroke_polyline([(seg_x, 33 + bob), (seg_x - 1, 46 + bob)], color=P.INK, width=1.4)

        # Glowing yellow predator eyes
        fg.cel_ellipse(38, 37.5 + bob, 2.2, 2.0, fill=P.FIRE_YELLOW, stroke=1.2)
        fg.cel_ellipse(41.5, 39.2 + bob, 1.9, 1.8, fill=P.FIRE_YELLOW, stroke=1.2)

        # Snapping front pincers!
        fg.cel_capsule(38, 41 + bob, 48, 36 + bob, 3.0, fill=P.MESA_LIGHT, shade=P.CRIMSON_DARK, stroke=1.8)
        fg.cel_poly([(47, 35 + bob), (58, 31 + bob - pinch), (54, 36 + bob)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.FIRE_ORANGE, stroke=1.8)
        fg.cel_poly([(47, 37 + bob), (58, 40 + bob + pinch), (53, 36 + bob)], fill=P.CRIMSON_DARK, hi=P.CRIMSON, stroke=1.8)

        c.composite(fg, outline_1x=1.6)
        sheet.paste(c.finalize(), (f * 64, 0))

    save_png(sheet, out_path)


def generate_skeleton_cowboy_sheet(out_path: Path) -> None:
    """Esqueleto Vaquero: Undead skull with glowing cyan/gold eyes, visible ribs, torn coat & hat."""
    sheet = Image.new("RGBA", (512, 64), P.TRANSPARENT)
    for f in range(8):
        pose = _actor_pose(f)
        bob = float(pose["bob"])
        stride = float(pose["stride"])
        arm_sw = float(pose["arm_swing"])

        c = CartoonCanvas(64, 64, scale=4)
        c.ground_shadow(31, 58, 14, 4.5, alpha=90)
        fg = c.new_layer()

        # Skeletal legs + boots
        _draw_cowboy_boots_and_legs(fg, 30, 43 + bob, stride, P.BONE_DARK, P.WOOD_MID, boot_col=P.WOOD_DEEP)

        # Tattered dark duster coat tails fluttering behind
        coat_tail = [
            (20, 30 + bob), (12 - abs(stride) * 0.4, 48 + bob),
            (18, 46 + bob), (22, 50 + bob), (37, 45 + bob), (38, 30 + bob),
        ]
        fg.cel_poly(coat_tail, fill=P.WOOD_DEEP, shade=P.INK, hi=P.WOOD_DARK, stroke=1.9)

        # Exposed bone ribcage!
        fg.cel_capsule(30, 29 + bob, 30, 42 + bob, 2.2, fill=P.BONE, shade=P.BONE_DARK, stroke=1.4)
        for ry in (32.5, 36.0, 39.5):
            fg.cel_capsule(24.5, ry + bob, 35.5, ry + bob, 1.5, fill=P.BONE, shade=P.BONE_DARK, stroke=1.2)

        # Undead Skull with glowing cyan/gold eyes & grinning jaw
        fg.cel_round_rect(26, 24 + bob, 37, 30 + bob, 2.5, fill=P.BONE, shade=P.BONE_DARK, stroke=1.7)
        fg.cel_ellipse(31, 20.5 + bob, 9.2, 7.8, fill=P.BONE, shade=P.BONE_DARK, hi=P.BONE_HI, stroke=2.0)
        fg.cel_ellipse(29, 20.5 + bob, 2.7, 2.5, fill=P.INK, stroke=1.0)
        fg.cel_ellipse(35.5, 20.5 + bob, 2.7, 2.5, fill=P.INK, stroke=1.0)
        eye_col = P.TURQUOISE_HI if f % 2 == 0 else P.GOLD_HI
        fg.cel_ellipse(29, 20.5 + bob, 1.4, 1.4, fill=eye_col, outline=None, stroke=0)
        fg.cel_ellipse(35.5, 20.5 + bob, 1.4, 1.4, fill=eye_col, outline=None, stroke=0)

        # Notched broken cowboy hat
        fg.cel_poly(
            [(21, 14 + bob), (25, 6 + bob), (30, 10 + bob), (33, 6 + bob), (40, 14 + bob)],
            fill=P.LEATHER_DARK, shade=P.WOOD_DEEP, hi=P.LEATHER, stroke=1.9,
        )
        fg.cel_ellipse(31, 14.8 + bob, 15.0, 3.4, fill=P.LEATHER_DARK, shade=P.INK, hi=P.LEATHER, stroke=1.9)

        # Bony gun arm + revolver
        fg.cel_capsule(35, 33 + bob, 43, 36 + bob + arm_sw * 0.3, 1.9, fill=P.BONE, shade=P.BONE_DARK, stroke=1.5)
        _draw_mini_revolver(fg, 44, 35.5 + bob + arm_sw * 0.3, barrel_len=10.5)

        c.composite(fg, outline_1x=1.6)
        sheet.paste(c.finalize(), (f * 64, 0))

    save_png(sheet, out_path)


def generate_mutant_cactus_sheet(out_path: Path) -> None:
    """Cactus Mutante: Hulking spiky green brute, yellow eyes, jagged toothy maw & red crown flower."""
    sheet = Image.new("RGBA", (512, 64), P.TRANSPARENT)
    for f in range(8):
        pose = _actor_pose(f)
        bob = float(pose["bob"]) * 1.1
        stride = float(pose["stride"]) * 0.85
        arm_sw = float(pose["arm_swing"]) * 1.2

        c = CartoonCanvas(64, 64, scale=4)
        c.ground_shadow(32, 58, 17.5, 5.2, alpha=100)
        fg = c.new_layer()

        # Stumpy cactus root legs
        fg.cel_capsule(25, 45 + bob, 23 - stride * 0.6, 55, 4.8, fill=P.CACTUS_DARK, shade=P.INK, stroke=2.0)
        fg.cel_capsule(38, 45 + bob, 40 + stride * 0.6, 55, 4.8, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=2.0)

        # Left & Right heavy clubbed cactus arms
        fg.cel_capsule(18, 31 + bob, 10, 23 + bob - arm_sw, 5.2, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.0)
        fg.cel_capsule(45, 32 + bob, 54, 25 + bob + arm_sw, 5.5, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.0)

        # Hulking barrel cactus body
        fg.cel_round_rect(17, 14 + bob, 47, 49 + bob, 13.0, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.3)
        for rx in (23, 32, 41):
            fg.stroke_polyline([(rx, 17 + bob), (rx, 46 + bob)], color=P.CACTUS_DARK, width=1.4)

        # Spines sticking out of arms & torso
        for sx0, sy0, sx1, sy1 in [
            (16, 22 + bob, 12, 19 + bob), (48, 22 + bob, 52, 19 + bob),
            (55, 22 + bob + arm_sw, 59, 20 + bob + arm_sw), (9, 21 + bob - arm_sw, 5, 18 + bob - arm_sw),
        ]:
            fg.stroke_polyline([(sx0, sy0), (sx1, sy1)], color=P.BONE_HI, width=1.8)

        # Furious glowing yellow eyes
        fg.cel_poly([(22, 23 + bob), (30, 26 + bob), (29, 30 + bob), (22, 28 + bob)], fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=1.6)
        fg.cel_poly([(42, 23 + bob), (34, 26 + bob), (35, 30 + bob), (42, 28 + bob)], fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=1.6)
        fg.cel_ellipse(27, 27.2 + bob, 1.2, 1.2, fill=P.INK, outline=None, stroke=0)
        fg.cel_ellipse(37, 27.2 + bob, 1.2, 1.2, fill=P.INK, outline=None, stroke=0)

        # Jagged thorny mouth
        fg.cel_round_rect(23, 33 + bob, 41, 42 + bob, 3.5, fill=P.INK, stroke=1.6)
        for tx in (26, 30, 34, 38):
            fg.cel_poly([(tx - 1.6, 33.5 + bob), (tx + 1.6, 33.5 + bob), (tx, 37 + bob)], fill=P.BONE_HI, stroke=0.8)
            fg.cel_poly([(tx - 1.6, 41.5 + bob), (tx + 1.6, 41.5 + bob), (tx, 38.2 + bob)], fill=P.BONE_HI, stroke=0.8)

        # Vibrant red flower on top of head!
        fg.cel_ellipse(32, 11 + bob, 6.5, 4.2, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=1.8)
        fg.cel_ellipse(32, 9.8 + bob, 2.6, 2.0, fill=P.GOLD_HI, stroke=1.1)

        c.composite(fg, outline_1x=1.6)
        sheet.paste(c.finalize(), (f * 64, 0))

    save_png(sheet, out_path)


def generate_vulture_sheet(out_path: Path) -> None:
    """Buitre Carroñero: Beating dark wings, pink hunched neck, white ruff & hooked yellow beak."""
    sheet = Image.new("RGBA", (512, 64), P.TRANSPARENT)
    wing_tips_y = [12.0, 22.0, 36.0, 20.0, 8.0, 24.0, 42.0, 18.0]
    bobs = [0.0, -2.0, 2.2, -1.0, -3.0, 0.0, 3.2, -1.5]

    for f in range(8):
        wy = wing_tips_y[f]
        bob = bobs[f]

        c = CartoonCanvas(64, 64, scale=4)
        c.ground_shadow(30, 57, 11.5, 3.5, alpha=70)
        fg = c.new_layer()

        # Back wing
        fg.cel_poly(
            [(25, 30 + bob), (12, wy - 3), (22, wy + 5), (31, 33 + bob)],
            fill=P.WOOD_DEEP, shade=P.INK, hi=P.IRON_DARK, stroke=1.9,
        )

        # Tail feathers + dark body + clutching yellow talons
        fg.cel_poly([(18, 33 + bob), (8, 30 + bob), (10, 38 + bob), (20, 37 + bob)], fill=P.IRON_DARK, shade=P.INK, stroke=1.8)
        fg.cel_ellipse(28, 34 + bob, 10.5, 7.2, fill=P.WOOD_DARK, shade=P.WOOD_DEEP, hi=P.WOOD_MID, stroke=2.0)
        fg.cel_capsule(27, 40 + bob, 25, 46 + bob, 1.6, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.3)
        fg.cel_capsule(32, 40 + bob, 31, 46 + bob, 1.6, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.3)

        # Fluffy cream neck ruff + hunched pink-reddish bald neck & head
        fg.cel_ellipse(37, 31 + bob, 5.2, 4.8, fill=P.BONE, shade=P.BONE_DARK, hi=P.WHITE, stroke=1.8)
        pink = (232, 112, 126, 255)
        pink_sh = (179, 68, 84, 255)
        fg.cel_capsule(39, 30 + bob, 45, 23 + bob, 3.6, fill=pink, shade=pink_sh, stroke=1.8)
        fg.cel_ellipse(46, 22 + bob, 5.2, 4.6, fill=pink, shade=pink_sh, hi=(255, 168, 179, 255), stroke=1.9)

        # Hooked golden-yellow beak + fierce eye
        fg.cel_poly(
            [(49, 20 + bob), (58, 22 + bob), (55, 28 + bob), (53, 25 + bob), (48, 25 + bob)],
            fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.8,
        )
        fg.cel_ellipse(47, 21 + bob, 1.6, 1.6, fill=P.GOLD_HI, stroke=1.0)
        fg.cel_ellipse(47.4, 21 + bob, 0.8, 0.8, fill=P.INK, outline=None, stroke=0)

        # Foreground sweeping wing with layered feather tips
        fg.cel_poly(
            [(27, 32 + bob), (14, wy + 2), (24, wy + 10), (35, 36 + bob)],
            fill=P.WOOD_DARK, shade=P.WOOD_DEEP, hi=P.WOOD_MID, stroke=2.0,
        )

        c.composite(fg, outline_1x=1.6)
        sheet.paste(c.finalize(), (f * 64, 0))

    save_png(sheet, out_path)


# ---------------------------------------------------------------------------
# 3. Boss Spritesheets (768x96 RGBA = 8x 96x96)
# ---------------------------------------------------------------------------


def generate_boss_sheriff_skull_sheet(out_path: Path) -> None:
    """Sheriff Calavera (768x96): Horned demonic skull sheriff, crimson duster, cursed star & spectral flames."""
    sheet = Image.new("RGBA", (768, 96), P.TRANSPARENT)
    for f in range(8):
        pose = _actor_pose(f)
        bob = float(pose["bob"]) * 1.4
        stride = float(pose["stride"]) * 1.3
        arm_sw = float(pose["arm_swing"]) * 1.3
        flame_h = math.sin(f * math.pi / 2.0) * 3.5

        c = CartoonCanvas(96, 96, scale=4)
        c.ground_shadow(48, 88, 26, 7.0, alpha=110)
        fg = c.new_layer()

        # Spectral turquoise/hellfire aura tongues behind shoulders
        for fx_a, fy_a, fr in [(26, 40 + bob, 10), (70, 40 + bob, 10), (48, 22 + bob, 13)]:
            flame_poly = [
                (fx_a - fr, fy_a + 6),
                (fx_a - fr * 0.5, fy_a - 10 - flame_h),
                (fx_a, fy_a - 4),
                (fx_a + fr * 0.6, fy_a - 13 + flame_h),
                (fx_a + fr, fy_a + 6),
            ]
            fg.cel_poly(flame_poly, fill=P.TURQUOISE_HI, shade=P.TURQUOISE, stroke=1.8)

        # Heavy boss boots & legs
        _draw_cowboy_boots_and_legs(fg, 47, 65 + bob, stride, P.IRON_DARK, P.INK, boot_col=P.WOOD_DEEP, spurs=True)

        # Billowing Crimson Duster Coat + Spiked Pauldrons
        coat = [
            (30, 42 + bob), (66, 42 + bob),
            (76 + abs(stride) * 0.3, 76 + bob), (58, 72 + bob),
            (48, 79 + bob), (36, 72 + bob), (20 - abs(stride) * 0.3, 76 + bob),
        ]
        fg.cel_poly(coat, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.4)
        # Ribcage + Cursed Golden Sheriff Star on chest
        fg.cel_round_rect(39, 44 + bob, 57, 63 + bob, 4, fill=P.INK, stroke=1.8)
        for ry in (48, 53, 58):
            fg.cel_capsule(41, ry + bob, 55, ry + bob, 1.8, fill=P.BONE, shade=P.BONE_DARK, stroke=1.2)
        fg.draw_sheriff_star(36, 49 + bob, r_outer=6.5, r_inner=3.0, points=6, ball_tips=True, stroke=1.5)

        # Spiked dark iron shoulder pauldrons
        fg.cel_ellipse(29, 44 + bob, 8.5, 5.5, fill=P.IRON, shade=P.IRON_DARK, hi=P.IRON_HI, stroke=2.0)
        fg.cel_ellipse(67, 44 + bob, 8.5, 5.5, fill=P.IRON, shade=P.IRON_DARK, hi=P.IRON_HI, stroke=2.0)

        # Left & right dual hell-iron revolvers!
        fg.cel_capsule(26, 48 + bob, 16, 54 + bob - arm_sw * 0.4, 4.0, fill=P.CRIMSON_DARK, stroke=2.0)
        _draw_mini_revolver(fg, 14, 53 + bob - arm_sw * 0.4, barrel_len=12.0, gold_trim=True)
        fg.cel_capsule(68, 48 + bob, 76, 53 + bob + arm_sw * 0.4, 4.0, fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=2.0)
        _draw_mini_revolver(fg, 77, 52.5 + bob + arm_sw * 0.4, barrel_len=14.0, gold_trim=True)

        # Demonic Horned Skull + Wide Black & Gold Sheriff Hat
        fg.cel_round_rect(40, 33 + bob, 56, 43 + bob, 3.5, fill=P.BONE, shade=P.BONE_DARK, stroke=2.0)
        fg.cel_ellipse(48, 28 + bob, 13.5, 11.2, fill=P.BONE, shade=P.BONE_DARK, hi=P.BONE_HI, stroke=2.4)
        # Blazing crimson/fire eye sockets
        fg.cel_poly([(38, 25 + bob), (46, 28 + bob), (45, 33 + bob), (37, 30 + bob)], fill=P.INK, stroke=1.4)
        fg.cel_poly([(58, 25 + bob), (50, 28 + bob), (51, 33 + bob), (59, 30 + bob)], fill=P.INK, stroke=1.4)
        fg.cel_ellipse(42.5, 29 + bob, 2.3, 2.3, fill=P.FIRE_YELLOW, hi=P.WHITE, outline=None, stroke=0)
        fg.cel_ellipse(53.5, 29 + bob, 2.3, 2.3, fill=P.FIRE_YELLOW, hi=P.WHITE, outline=None, stroke=0)

        # Curved Demon Horns piercing hat brim!
        fg.cel_poly([(33, 22 + bob), (18, 12 + bob), (15, 4 + bob), (23, 9 + bob), (37, 17 + bob)], fill=P.BONE_DARK, shade=P.WOOD_MID, hi=P.BONE_HI, stroke=2.2)
        fg.cel_poly([(63, 22 + bob), (78, 12 + bob), (81, 4 + bob), (73, 9 + bob), (59, 17 + bob)], fill=P.BONE_DARK, shade=P.WOOD_MID, hi=P.BONE_HI, stroke=2.2)

        # Black & Gold Sheriff Boss Hat
        fg.cel_poly([(33, 19 + bob), (38, 7 + bob), (48, 10 + bob), (58, 7 + bob), (63, 19 + bob)], fill=P.IRON_DARK, shade=P.INK, hi=P.IRON_HI, stroke=2.2)
        fg.stroke_polyline([(34, 17.8 + bob), (62, 17.8 + bob)], color=P.GOLD, width=2.4)
        fg.cel_ellipse(48, 20 + bob, 23.0, 5.0, fill=P.IRON_DARK, shade=P.INK, hi=P.IRON, stroke=2.2)
        fg.draw_sheriff_star(48, 13.5 + bob, r_outer=4.8, r_inner=2.2, points=6, ball_tips=False, stroke=1.2)

        c.composite(fg, outline_1x=1.8)
        sheet.paste(c.finalize(), (f * 96, 0))

    save_png(sheet, out_path)


def generate_boss_scorpion_king_sheet(out_path: Path) -> None:
    """Rey Escorpión Dorado (768x96): Golden armored colossus, chitin crown, ruby eyes & dual crusher claws."""
    sheet = Image.new("RGBA", (768, 96), P.TRANSPARENT)
    for f in range(8):
        bob = math.sin(f * math.pi / 2.0) * 1.8
        leg_phase = -1.0 if f % 2 == 0 else 1.0
        pinch = 4.2 if f in (1, 5) else (1.0 if f in (3, 7) else 2.4)
        tail_sway = math.sin(f * math.pi / 4.0) * 3.5

        c = CartoonCanvas(96, 96, scale=4)
        c.ground_shadow(47, 84, 31, 8.0, alpha=110)
        fg = c.new_layer()

        # 8 Armored Golden Legs
        for idx, lx in enumerate((22.0, 33.0, 44.0, 55.0)):
            off = leg_phase * (3.5 if idx % 2 == 0 else -3.5)
            fg.cel_capsule(lx, 63 + bob, lx - 6 + off, 83, 3.2, fill=P.GOLD_DARK, shade=P.BRONZE_DARK, hi=P.GOLD, stroke=2.0)
            fg.cel_capsule(lx + 4, 65 + bob, lx + 8 - off, 85, 3.2, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.0)

        # Towering Segmented Golden Tail + Emerald/Gold Royal Stinger!
        tail_pts = [
            (22, 56 + bob, 8.5),
            (14, 43 + bob, 7.6),
            (17, 28 + bob, 6.8),
            (28 + tail_sway * 0.5, 17 + bob, 6.2),
            (43 + tail_sway, 14 + bob, 5.6),
        ]
        for nx, ny, nr in tail_pts:
            fg.cel_ellipse(nx, ny, nr, nr * 0.88, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.2)

        sx, sy = 55.0 + tail_sway, 17.5 + bob
        fg.cel_poly(
            [(sx - 5, sy - 5), (sx + 9, sy - 2), (sx + 16, sy + 9), (sx + 2, sy + 6)],
            fill=P.VENOM, shade=P.VENOM_DARK, hi=P.VENOM_HI, stroke=2.4,
        )

        # Colossal Golden Armored Carapace
        fg.cel_ellipse(42, 58 + bob, 22.0, 13.5, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.6)
        for seg_x in (32, 41, 50):
            fg.stroke_polyline([(seg_x, 46 + bob), (seg_x - 2, 69 + bob)], color=P.BRONZE_DARK, width=2.0)

        # Royal Chitinous Golden Crown on Cephalothorax + 3 Glowing Ruby Eyes!
        crown = [
            (46, 47 + bob), (49, 35 + bob), (54, 42 + bob),
            (59, 33 + bob), (63, 42 + bob), (67, 36 + bob), (66, 48 + bob),
        ]
        fg.cel_poly(crown, fill=P.GOLD_HI, shade=P.GOLD, outline=P.INK, stroke=2.2)
        for ex, ey, er in [(54, 53 + bob, 2.8), (60, 55 + bob, 3.2), (57, 50 + bob, 2.4)]:
            fg.cel_ellipse(ex, ey, er, er * 0.85, fill=P.CRIMSON, hi=P.CRIMSON_HI, stroke=1.4)

        # Upper & Lower Colossal Golden Crusher Pincers!
        fg.cel_capsule(55, 53 + bob, 70, 44 + bob, 4.8, fill=P.GOLD_DARK, shade=P.BRONZE_DARK, hi=P.GOLD, stroke=2.2)
        fg.cel_poly([(68, 43 + bob), (87, 36 + bob - pinch), (80, 45 + bob)], fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.2)
        fg.cel_poly([(68, 46 + bob), (86, 51 + bob + pinch), (79, 45 + bob)], fill=P.GOLD_DARK, hi=P.GOLD, stroke=2.2)

        fg.cel_capsule(56, 63 + bob, 72, 66 + bob, 5.2, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.2)
        fg.cel_poly([(70, 64 + bob), (90, 59 + bob - pinch), (83, 67 + bob)], fill=P.GOLD_HI, shade=P.GOLD, stroke=2.2)
        fg.cel_poly([(70, 68 + bob), (89, 75 + bob + pinch), (82, 68 + bob)], fill=P.GOLD, shade=P.GOLD_DARK, stroke=2.2)

        c.composite(fg, outline_1x=1.8)
        sheet.paste(c.finalize(), (f * 96, 0))

    save_png(sheet, out_path)


# ---------------------------------------------------------------------------
# 4. Character Wanted Portraits (256x256 RGBA — 7 Expressive Half-Body Busts)
# ---------------------------------------------------------------------------


def _portrait_backdrop(
    c: CartoonCanvas,
    bg_top: RGBA,
    bg_bottom: RGBA,
    accent_ray: RGBA,
) -> CartoonCanvas:
    """Draw a rounded Western Wanted vignette frame with transparent outer corners."""
    fg = c.new_layer()
    fg.cel_round_rect(22, 26, 234, 238, 34, fill=bg_top, shade=bg_bottom, hi=accent_ray, outline=P.INK, stroke=4.0)
    # Radial sunburst rays clipped inside inner badge
    burst = star_polygon(128, 138, 10, 92, 48, rotation_deg=-18)
    fg.cel_poly(burst, fill=with_alpha(accent_ray, 90), outline=None, stroke=0)
    return fg


def generate_all_portraits(portraits_dir: Path) -> None:
    """Generate all 7 256x256 RGBA character Wanted Poster portraits."""

    # 1. Arturo Morgán
    c = CartoonCanvas(256, 256, scale=4)
    fg = _portrait_backdrop(c, P.SAND_MID, P.MESA_LIGHT, P.GOLD_HI)
    # Shoulders: blue frontier shirt + brown bandolier + red bandana
    fg.cel_round_rect(54, 152, 202, 234, 28, fill=P.DENIM, shade=P.DENIM_DARK, hi=P.DENIM_HI, stroke=3.4)
    fg.stroke_polyline([(74, 158), (168, 230)], color=P.LEATHER, width=9.0)
    fg.stroke_polyline([(74, 158), (168, 230)], color=P.INK, width=2.0)
    for bx, by in [(98, 176), (118, 191), (138, 206)]:
        fg.cel_capsule(bx - 5, by + 5, bx + 5, by - 5, 3.5, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.6)
    fg.cel_poly([(76, 146), (180, 146), (146, 184), (110, 178)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=3.2)
    # Rugged head + jaw stubble + confident smirk
    fg.cel_ellipse(126, 112, 40, 44, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=3.4)
    fg.cel_ellipse(128, 134, 31, 18, fill=with_alpha(P.WOOD_MID, 95), outline=None, stroke=0)
    fg.cel_ellipse(112, 108, 6.5, 7.5, fill=P.WHITE, stroke=2.2)
    fg.cel_ellipse(144, 108, 6.5, 7.5, fill=P.WHITE, stroke=2.2)
    fg.cel_ellipse(113, 108, 3.4, 4.0, fill=P.INK, outline=None, stroke=0)
    fg.cel_ellipse(145, 108, 3.4, 4.0, fill=P.INK, outline=None, stroke=0)
    fg.stroke_polyline([(101, 96), (121, 100)], color=P.WOOD_DEEP, width=3.8)
    fg.stroke_polyline([(135, 100), (155, 95)], color=P.WOOD_DEEP, width=3.8)
    fg.stroke_polyline([(114, 134), (132, 138), (146, 131)], color=P.INK, width=3.0)
    # Weathered brown leather cowboy hat (popping slightly above frame!)
    fg.cel_poly([(82, 74), (96, 26), (126, 38), (156, 24), (172, 74)], fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=3.6)
    fg.stroke_polyline([(86, 70), (168, 70)], color=P.SAND_MID, width=5.5)
    fg.cel_ellipse(127, 76, 68, 15, fill=P.WOOD_DARK, shade=P.WOOD_DEEP, hi=P.WOOD_LIGHT, stroke=3.6)
    # Smoking silver revolver held up on right!
    fg.cel_capsule(186, 162, 198, 110, 8.0, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.STEEL_HI, stroke=3.0)
    fg.cel_ellipse(189, 148, 11, 11, fill=P.IRON_HI, shade=P.IRON_DARK, stroke=2.6)
    fg.cel_ellipse(184, 186, 14, 13, fill=P.SKIN, shade=P.SKIN_DARK, stroke=2.8)
    fg.cel_ellipse(202, 92, 9, 7, fill=with_alpha(P.WHITE, 185), stroke=1.6)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), portraits_dir / "arturo_morgan.png")

    # 2. El Comisario Leño
    c = CartoonCanvas(256, 256, scale=4)
    fg = _portrait_backdrop(c, P.TURQUOISE, P.TURQUOISE_DARK, P.GOLD_HI)
    # Yellow plaid shirt + cow-print vest + Sheriff Star!
    fg.cel_round_rect(56, 154, 200, 234, 26, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.4)
    for px in (82, 108, 148, 174):
        fg.stroke_polyline([(px, 158), (px, 232)], color=P.FIRE_ORANGE, width=2.4)
    fg.cel_round_rect(58, 156, 106, 232, 10, fill=P.WHITE, shade=P.BONE_DARK, stroke=2.8)
    fg.cel_round_rect(150, 156, 198, 232, 10, fill=P.WHITE, shade=P.BONE_DARK, stroke=2.8)
    for sx, sy, sr in [(76, 180, 9), (92, 212, 8), (172, 176, 10), (164, 214, 8)]:
        fg.cel_ellipse(sx, sy, sr, sr * 0.75, fill=P.INK, outline=None, stroke=0)
    fg.cel_poly([(88, 148), (168, 148), (128, 184)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=3.0)
    fg.draw_sheriff_star(84, 192, r_outer=16, r_inner=7.5, points=6, ball_tips=True, stroke=2.0)
    # Cheerful face
    fg.cel_ellipse(128, 112, 38, 43, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=3.4)
    fg.cel_ellipse(112, 108, 7.0, 8.5, fill=P.WHITE, stroke=2.2)
    fg.cel_ellipse(144, 108, 7.0, 8.5, fill=P.WHITE, stroke=2.2)
    fg.cel_ellipse(113, 108, 3.6, 4.4, fill=P.INK, outline=None, stroke=0)
    fg.cel_ellipse(145, 108, 3.6, 4.4, fill=P.INK, outline=None, stroke=0)
    fg.cel_poly([(112, 130), (144, 130), (138, 142), (118, 142)], fill=P.WHITE, stroke=2.4)
    # Tall brown cowboy hat
    fg.cel_round_rect(86, 20, 170, 76, 22, fill=P.WOOD_LIGHT, shade=P.WOOD_MID, hi=P.WOOD_HI, stroke=3.6)
    fg.stroke_polyline([(88, 68), (168, 68)], color=P.WOOD_DARK, width=5.0)
    fg.cel_ellipse(128, 74, 68, 14, fill=P.WOOD_LIGHT, shade=P.WOOD_MID, hi=P.WOOD_HI, stroke=3.6)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), portraits_dir / "comisario_leno.png")

    # 3. El Tipo Sin Apodo
    c = CartoonCanvas(256, 256, scale=4)
    fg = _portrait_backdrop(c, P.GOLD, P.SAND_DARK, P.GOLD_HI)
    # Sniper rifle strapped diagonally behind shoulder
    fg.cel_capsule(52, 212, 212, 82, 6.5, fill=P.STEEL_DARK, shade=P.INK, hi=P.STEEL_HI, stroke=2.8)
    fg.cel_capsule(168, 106, 198, 82, 4.5, fill=P.GOLD, shade=P.GOLD_DARK, stroke=2.2)
    # Olive geometric poncho
    fg.cel_poly([(46, 152), (210, 152), (224, 236), (32, 236)], fill=P.PONCHO, shade=P.PONCHO_DARK, hi=P.PONCHO_HI, stroke=3.6)
    zig = [(48, 208), (76, 190), (102, 210), (128, 190), (154, 210), (180, 190), (208, 208)]
    fg.stroke_polyline(zig, color=P.SAND_HI, width=5.0)
    fg.stroke_polyline([(92, 154), (128, 182), (164, 154)], color=P.GOLD_HI, width=4.0)
    # Shadowed face, squinting eyes, glowing cigar + curling smoke
    fg.cel_ellipse(128, 114, 38, 41, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=3.4)
    fg.cel_ellipse(128, 134, 30, 16, fill=with_alpha(P.WOOD_DARK, 110), outline=None, stroke=0)
    fg.stroke_polyline([(104, 106), (122, 108)], color=P.INK, width=4.5)
    fg.stroke_polyline([(136, 108), (154, 105)], color=P.INK, width=4.5)
    fg.cel_capsule(138, 134, 174, 140, 4.5, fill=P.WOOD_LIGHT, shade=P.WOOD_DARK, stroke=2.2)
    fg.cel_ellipse(176, 140.5, 4.8, 4.8, fill=P.FIRE_ORANGE, hi=P.FIRE_YELLOW, stroke=1.6)
    for smx, smy, smr in [(184, 126, 7), (192, 110, 9), (186, 92, 6)]:
        fg.cel_ellipse(smx, smy, smr, smr * 0.75, fill=with_alpha(P.WHITE, 165), stroke=1.4)
    # Flat-brimmed tilted brown hat
    fg.cel_poly([(86, 76), (94, 36), (162, 34), (170, 74)], fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=3.4)
    fg.stroke_polyline([(88, 68), (168, 66)], color=P.GOLD_DARK, width=5.0)
    fg.cel_poly([(52, 82), (204, 72), (196, 86), (60, 94)], fill=P.LEATHER_DARK, shade=P.WOOD_DEEP, hi=P.LEATHER_HI, stroke=3.6)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), portraits_dir / "tipo_sin_apodo.png")

    # 4. Yango el Desencadenado (Gold sunglasses, royal blue suit, white cravat, dual revolvers)
    c = CartoonCanvas(256, 256, scale=4)
    fg = _portrait_backdrop(c, P.CRIMSON, P.CRIMSON_DARK, P.GOLD_HI)
    fg.cel_round_rect(54, 152, 202, 236, 26, fill=P.ROYAL_BLUE, shade=P.ROYAL_BLUE_DARK, hi=P.ROYAL_BLUE_HI, stroke=3.4)
    # White ruffled cravat collar
    fg.cel_poly([(106, 150), (150, 150), (140, 208), (128, 218), (116, 208)], fill=P.WHITE, shade=P.BONE_DARK, stroke=2.6)
    # Deep warm brown skin + goatee + cool grin
    fg.cel_ellipse(128, 112, 39, 43, fill=P.SKIN_DEEP, shade=P.SKIN_DEEP_DARK, hi=P.SKIN_DEEP_HI, stroke=3.4)
    fg.cel_round_rect(116, 130, 140, 148, 5, fill=P.INK, stroke=1.6)
    fg.stroke_polyline([(118, 134), (138, 134)], color=P.WHITE, width=3.2)
    # Iconic Round Gold-Rimmed Sunglasses!
    fg.cel_ellipse(110, 108, 13.5, 13.5, fill=P.GOLD_DARK, hi=P.FIRE_ORANGE, outline=P.GOLD, stroke=3.4)
    fg.cel_ellipse(146, 108, 13.5, 13.5, fill=P.GOLD_DARK, hi=P.FIRE_ORANGE, outline=P.GOLD, stroke=3.4)
    fg.stroke_polyline([(96, 108), (90, 106)], color=P.GOLD, width=2.8)
    fg.stroke_polyline([(123, 108), (133, 108)], color=P.GOLD, width=3.0)
    fg.stroke_polyline([(104, 102), (114, 114)], color=P.WHITE, width=2.4)
    fg.stroke_polyline([(140, 102), (150, 114)], color=P.WHITE, width=2.4)
    # Sleek dark brimmed hat
    fg.cel_poly([(84, 72), (96, 32), (160, 32), (172, 72)], fill=P.WOOD_DEEP, shade=P.INK, hi=P.WOOD_DARK, stroke=3.4)
    fg.cel_ellipse(128, 74, 66, 13, fill=P.WOOD_DEEP, shade=P.INK, hi=P.WOOD_DARK, stroke=3.4)
    # Dual smoking silver revolvers on left & right!
    fg.cel_capsule(66, 198, 54, 142, 6.8, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.STEEL_HI, stroke=2.8)
    fg.cel_capsule(190, 198, 202, 142, 6.8, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.STEEL_HI, stroke=2.8)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), portraits_dir / "yango_desencadenado.png")

    # 5. Gringo el Camaleón (Scaly green chameleon, Hawaiian shirt, bulging eyes, giant sheriff hat)
    c = CartoonCanvas(256, 256, scale=4)
    fg = _portrait_backdrop(c, P.TURQUOISE_HI, P.TURQUOISE, P.GOLD_HI)
    # Red-orange Hawaiian floral cowboy shirt + tin star!
    fg.cel_round_rect(62, 158, 194, 236, 24, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.FIRE_ORANGE, stroke=3.4)
    for fx_fl, fy_fl in [(88, 186), (166, 184), (110, 216), (150, 218)]:
        fg.draw_sheriff_star(fx_fl, fy_fl, r_outer=9, r_inner=4, points=5, fill=P.WHITE, shade=P.GOLD_HI, hi=P.GOLD, stroke=1.2, ball_tips=False)
    fg.draw_sheriff_star(162, 188, r_outer=13, r_inner=6, points=5, fill=P.STEEL_HI, shade=P.STEEL, stroke=1.8, ball_tips=True)
    # Scaly green chameleon neck & angular lizard head
    fg.cel_capsule(128, 166, 128, 132, 14, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.VENOM_HI, stroke=3.0)
    head_poly = [(78, 118), (94, 78), (156, 76), (182, 114), (164, 146), (96, 146)]
    fg.cel_poly(head_poly, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=3.4)
    # Huge asymmetrical bulging chameleon turret eyes!
    fg.cel_ellipse(96, 108, 19, 19, fill=P.CACTUS_HI, shade=P.CACTUS, stroke=3.2)
    fg.cel_ellipse(96, 108, 11, 11, fill=P.GOLD_HI, stroke=2.2)
    fg.cel_ellipse(94, 108, 4.5, 4.5, fill=P.INK, outline=None, stroke=0)
    fg.cel_ellipse(158, 106, 16, 16, fill=P.CACTUS_HI, shade=P.CACTUS, stroke=3.2)
    fg.cel_ellipse(158, 106, 9, 9, fill=P.GOLD_HI, stroke=2.2)
    fg.cel_ellipse(161, 104, 3.8, 3.8, fill=P.INK, outline=None, stroke=0)
    # Wide quirky lizard grin
    fg.stroke_polyline([(94, 132), (132, 137), (168, 128)], color=P.INK, width=3.0)
    # Giant oversized dusty Sheriff Hat!
    fg.cel_poly([(72, 74), (92, 18), (130, 32), (166, 20), (184, 74)], fill=P.SAND_DARK, shade=P.LEATHER_DARK, hi=P.SAND_LIGHT, stroke=3.6)
    fg.cel_ellipse(128, 75, 82, 16, fill=P.SAND_MID, shade=P.LEATHER_DARK, hi=P.SAND_HI, stroke=3.6)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), portraits_dir / "gringo_camaleon.png")

    # 6. El Mariachi Solitario (Embroidered black charro sombrero, silver botonadura & rocket guitar case)
    c = CartoonCanvas(256, 256, scale=4)
    fg = _portrait_backdrop(c, P.VIOLET, P.VIOLET_DARK, P.GOLD_HI)
    # Armored Guitar-Rocket Case strapped behind shoulder!
    fg.cel_round_rect(158, 86, 214, 196, 16, fill=P.WOOD_DEEP, shade=P.INK, hi=P.IRON_HI, stroke=3.2)
    fg.cel_poly([(176, 86), (186, 64), (196, 86)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.GOLD, stroke=2.4)
    # Black Charro Jacket with silver botonadura & crimson bow tie
    fg.cel_round_rect(54, 154, 198, 236, 26, fill=P.IRON_DARK, shade=P.INK, hi=P.IRON, stroke=3.4)
    fg.cel_poly([(106, 152), (150, 152), (128, 194)], fill=P.WHITE, stroke=2.4)
    fg.cel_poly([(104, 158), (128, 166), (152, 158), (144, 178), (128, 170), (112, 178)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=2.4)
    for by in (176, 196, 216):
        fg.cel_ellipse(80, by, 4.5, 4.5, fill=P.STEEL_HI, stroke=1.6)
        fg.cel_ellipse(174, by, 4.5, 4.5, fill=P.STEEL_HI, stroke=1.6)
    # Intense face + classic charro mustache
    fg.cel_ellipse(126, 114, 37, 41, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=3.4)
    fg.cel_ellipse(111, 108, 6.2, 7.0, fill=P.WHITE, stroke=2.2)
    fg.cel_ellipse(141, 108, 6.2, 7.0, fill=P.WHITE, stroke=2.2)
    fg.cel_ellipse(112, 108, 3.2, 3.8, fill=P.INK, outline=None, stroke=0)
    fg.cel_ellipse(142, 108, 3.2, 3.8, fill=P.INK, outline=None, stroke=0)
    fg.cel_poly([(102, 129), (126, 123), (150, 129), (144, 135), (126, 130), (108, 135)], fill=P.INK, stroke=1.6)
    # Wide Black Charro Sombrero with Silver & Gold Embroidery!
    fg.cel_poly([(92, 68), (108, 22), (144, 22), (160, 68)], fill=P.INK, shade=P.IRON_DARK, hi=P.IRON, stroke=3.4)
    fg.cel_ellipse(126, 72, 86, 19, fill=P.INK, shade=P.IRON_DARK, hi=P.IRON, stroke=3.6)
    for ex in range(60, 196, 22):
        fg.cel_ellipse(ex, 72, 5.5, 3.2, fill=P.GOLD, hi=P.STEEL_HI, stroke=1.2)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), portraits_dir / "mariachi_solitario.png")

    # 7. El Jinete Calavera (Blazing skull in orange/blue flames, dark duster & burning chain)
    c = CartoonCanvas(256, 256, scale=4)
    fg = _portrait_backdrop(c, P.IRON_DARK, P.INK, P.FIRE_ORANGE)
    # Roaring outer orange & inner yellow/cyan hellfire crown!
    outer_fire = [
        (68, 136), (56, 86), (78, 96), (76, 42), (104, 68),
        (128, 14), (152, 66), (180, 38), (178, 94), (200, 84), (188, 136),
    ]
    fg.cel_poly(outer_fire, fill=P.FIRE_ORANGE, shade=P.FIRE_RED, hi=P.FIRE_YELLOW, stroke=3.4)
    inner_fire = [
        (84, 130), (86, 72), (108, 86), (128, 36), (148, 86), (170, 72), (172, 130),
    ]
    fg.cel_poly(inner_fire, fill=P.FIRE_YELLOW, hi=P.FIRE_WHITE, outline=None, stroke=0)
    # Dark spiked leather duster coat
    fg.cel_poly([(46, 162), (82, 142), (174, 142), (210, 162), (218, 236), (38, 236)], fill=P.WOOD_DEEP, shade=P.INK, hi=P.IRON, stroke=3.6)
    for spx in (62, 194):
        fg.cel_poly([(spx - 8, 156), (spx, 134), (spx + 8, 156)], fill=P.STEEL, shade=P.STEEL_DARK, stroke=2.2)
    # Grinning bleached skull + blazing cyan-gold eye sockets
    fg.cel_round_rect(102, 126, 154, 156, 10, fill=P.BONE, shade=P.BONE_DARK, stroke=3.0)
    for tx in (114, 128, 142):
        fg.stroke_polyline([(tx, 136), (tx, 154)], color=P.INK, width=2.6)
    fg.cel_ellipse(128, 108, 34, 30, fill=P.BONE, shade=P.BONE_DARK, hi=P.BONE_HI, stroke=3.4)
    fg.cel_poly([(102, 102), (122, 108), (118, 120), (100, 114)], fill=P.INK, stroke=2.0)
    fg.cel_poly([(154, 102), (134, 108), (138, 120), (156, 114)], fill=P.INK, stroke=2.0)
    fg.cel_ellipse(112, 111, 4.5, 4.5, fill=P.TURQUOISE_HI, hi=P.WHITE, outline=None, stroke=0)
    fg.cel_ellipse(144, 111, 4.5, 4.5, fill=P.TURQUOISE_HI, hi=P.WHITE, outline=None, stroke=0)
    fg.cel_poly([(123, 120), (133, 120), (128, 132)], fill=P.INK, stroke=1.6)
    # Glowing Incandescent Chain of Fire diagonally across chest!
    for lx, ly in [(58, 222), (82, 208), (106, 194), (130, 180), (154, 194), (178, 208), (200, 222)]:
        fg.cel_ellipse(lx, ly, 12, 7.5, fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, hi=P.WHITE, stroke=2.6)
        fg.cel_ellipse(lx, ly, 5, 2.8, fill=P.INK, outline=None, stroke=0)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), portraits_dir / "jinete_calavera.png")
