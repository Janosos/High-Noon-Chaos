#!/usr/bin/env python3
"""Generates 6 completely unique, custom-posed, custom-scene 512x512 Cartoon 2D
character selection portraits (preserving the user's original Arturo Morgan
reference portrait) plus the crisp pixel-art Creator Avatar (`creator_janosos.png`).

Each portrait matches the rich Cartoon 2D comic cel-shaded aesthetic (thick dark
ink outlines, expressive faces/brows/eyes, full connected arms & hands, creased
hats, flying dust/sparks, layered desert/saloon/canyon/graveyard scenes) while
giving every character a 100% distinct pose, silhouette, angle, and weapon!
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path
from typing import Sequence

from PIL import Image, ImageDraw

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from _art_core import (  # noqa: E402
    CartoonCanvas,
    P,
    Point,
    RGBA,
    lerp_color,
    save_png,
    star_polygon,
    with_alpha,
)


def smooth_curve(pts: Sequence[Point], closed: bool = True, samples: int = 12) -> list[Point]:
    """Catmull-Rom spline interpolation for silky organic hand-drawn cartoon curves."""
    n = len(pts)
    if n < 3:
        return list(pts)
    out: list[Point] = []
    count = n if closed else n - 1
    for i in range(count):
        p0 = pts[(i - 1) % n] if closed else pts[max(0, i - 1)]
        p1 = pts[i]
        p2 = pts[(i + 1) % n] if closed else pts[min(n - 1, i + 1)]
        p3 = pts[(i + 2) % n] if closed else pts[min(n - 1, i + 2)]
        for s in range(samples):
            t = s / float(samples)
            t2 = t * t
            t3 = t2 * t
            x = 0.5 * (
                (2.0 * p1[0])
                + (-p0[0] + p2[0]) * t
                + (2.0 * p0[0] - 5.0 * p1[0] + 4.0 * p2[0] - p3[0]) * t2
                + (-p0[0] + 3.0 * p1[0] - 3.0 * p2[0] + p3[0]) * t3
            )
            y = 0.5 * (
                (2.0 * p1[1])
                + (-p0[1] + p2[1]) * t
                + (2.0 * p0[1] - 5.0 * p1[1] + 4.0 * p2[1] - p3[1]) * t2
                + (-p0[1] + 3.0 * p1[1] - 3.0 * p2[1] + p3[1]) * t3
            )
            out.append((x, y))
    if not closed:
        out.append(pts[-1])
    return out


def paint_vertical_gradient(c: CartoonCanvas, stops: Sequence[tuple[float, RGBA]]) -> None:
    h4 = c.h4
    w4 = c.w4
    for y in range(h4):
        t = y / max(1, h4 - 1)
        col = stops[-1][1]
        for idx in range(len(stops) - 1):
            t0, c0 = stops[idx]
            t1, c1 = stops[idx + 1]
            if t <= t1:
                u = (t - t0) / max(1e-6, t1 - t0)
                col = lerp_color(c0, c1, u)
                break
        c.draw.line([(0, y), (w4, y)], fill=col)


def paint_radial_glow(
    c: CartoonCanvas,
    cx: float,
    cy: float,
    radius: float,
    color: RGBA,
    max_alpha: int = 190,
) -> None:
    layer = Image.new("RGBA", (c.w4, c.h4), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer, "RGBA")
    steps = 18
    for i in range(steps, 0, -1):
        frac = i / float(steps)
        r = c.s(radius * frac)
        a = int(max_alpha * ((1.0 - frac) ** 1.5 + 0.10))
        a = max(0, min(255, a))
        sx, sy = c.sp((cx, cy))
        ld.ellipse([sx - r, sy - r, sx + r, sy + r], fill=with_alpha(color, a // 3))
    c.image.alpha_composite(layer)
    c.draw = ImageDraw.Draw(c.image, "RGBA")


def draw_vignette_border(c: CartoonCanvas, tint: RGBA = P.INK, strength: int = 72) -> None:
    layer = Image.new("RGBA", (c.w4, c.h4), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer, "RGBA")
    for i in range(10):
        inset = i * c.s(4.5)
        a = int(strength * (1.0 - i / 10.0) ** 1.6)
        ld.rectangle(
            [inset, inset, c.w4 - 1 - inset, c.h4 - 1 - inset],
            outline=with_alpha(tint, a),
            width=c.s(5.0),
        )
    c.image.alpha_composite(layer)
    c.draw = ImageDraw.Draw(c.image, "RGBA")


def draw_dust_plumes_and_pebbles(
    c: CartoonCanvas,
    seed: int,
    dust_color: RGBA = (228, 186, 128, 255),
    dust_shade: RGBA = (182, 134, 82, 255),
    spark_color: RGBA = P.GOLD_HI,
    left_plume: bool = True,
    right_plume: bool = True,
) -> None:
    """Adds comic-style swirling dust clouds, flying pebbles & action sparks."""
    rng = random.Random(seed)
    if left_plume:
        for cx, cy, rx, ry in [(34, 338, 48, 42), (62, 386, 54, 40), (24, 430, 58, 44)]:
            c.cel_ellipse(cx, cy, rx, ry, fill=dust_color, shade=dust_shade, stroke=2.4)
    if right_plume:
        for cx, cy, rx, ry in [(478, 332, 48, 42), (452, 384, 56, 42), (488, 432, 58, 44)]:
            c.cel_ellipse(cx, cy, rx, ry, fill=dust_color, shade=dust_shade, stroke=2.4)

    for _ in range(16):
        px = rng.uniform(36, 476)
        py = rng.uniform(110, 485)
        if 148 < px < 364 and 95 < py < 445:
            continue
        r = rng.uniform(2.5, 5.8)
        if rng.random() < 0.45:
            ang = rng.uniform(-0.8, 0.8)
            dx = math.cos(ang) * r * 3.0
            dy = math.sin(ang) * r * 3.0
            c.stroke_polyline([(px - dx, py - dy), (px + dx, py + dy)], color=spark_color, width=2.4)
        else:
            c.cel_ellipse(px, py, r * 1.2, r * 0.85, fill=P.WOOD_MID, shade=P.WOOD_DEEP, stroke=1.8)


def draw_cartoon_fist(
    fg: CartoonCanvas,
    cx: float,
    cy: float,
    skin: RGBA,
    skin_dark: RGBA,
    skin_hi: RGBA,
    scale: float = 1.0,
    flip_x: bool = False,
) -> None:
    """Draws an expressive comic hand with knuckles & thumb instead of a plain circle."""
    s = scale
    dir_x = -1.0 if flip_x else 1.0
    fg.cel_round_rect(
        cx - 18 * s,
        cy - 15 * s,
        cx + 18 * s,
        cy + 15 * s,
        9 * s,
        fill=skin,
        shade=skin_dark,
        hi=skin_hi,
        stroke=3.0,
    )
    # Four curled fingers
    for idx in range(3):
        fx = cx + (-9 + idx * 9) * s * dir_x
        fg.stroke_polyline(
            [(fx, cy - 8 * s), (fx, cy + 10 * s)],
            color=P.INK,
            width=2.0,
        )
    # Thumb wrapped across
    fg.cel_capsule(
        cx - 12 * s * dir_x,
        cy - 6 * s,
        cx + 8 * s * dir_x,
        cy - 2 * s,
        6.2 * s,
        fill=skin_hi,
        shade=skin,
        stroke=2.4,
    )


def draw_detailed_revolver(
    fg: CartoonCanvas,
    muzzle: Point,
    grip_base: Point,
    barrel_angle_deg: float,
    scale: float = 1.0,
    grip_down_sign: float = 1.0,
) -> None:
    """Draws a crisp cartoon revolver with fluted cylinder, trigger guard, sight & barrel."""
    ang = math.radians(barrel_angle_deg)
    ux, uy = math.cos(ang), math.sin(ang)
    nx, ny = -uy * grip_down_sign, ux * grip_down_sign
    gx, gy = grip_base
    mx, my = muzzle

    # Wooden pistol grip angled down-back
    grip_end = (gx - ux * 18 * scale + nx * 32 * scale, gy - uy * 18 * scale + ny * 32 * scale)
    fg.cel_capsule(gx, gy, grip_end[0], grip_end[1], 10.5 * scale, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.LEATHER_HI, stroke=3.0)

    # Trigger guard
    tg_c = (gx + ux * 12 * scale + nx * 11 * scale, gy + uy * 12 * scale + ny * 11 * scale)
    fg.cel_ellipse(tg_c[0], tg_c[1], 9 * scale, 7 * scale, fill=P.TRANSPARENT, outline=P.INK, stroke=2.8)

    # Heavy steel frame + barrel + ejector rod
    ej_end = (mx - ux * 14 * scale + nx * 6 * scale, my - uy * 14 * scale + ny * 6 * scale)
    fg.cel_capsule(gx + nx * 6 * scale, gy + ny * 6 * scale, ej_end[0], ej_end[1], 4.8 * scale, fill=P.STEEL_DARK, shade=P.INK, stroke=2.4)
    fg.cel_capsule(gx, gy, mx, my, 7.8 * scale, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.WHITE, stroke=3.2)

    # Revolving cylinder with chamber flutes
    cyl_a = (gx + ux * 8 * scale, gy + uy * 8 * scale)
    cyl_b = (gx + ux * 30 * scale, gy + uy * 30 * scale)
    fg.cel_capsule(cyl_a[0], cyl_a[1], cyl_b[0], cyl_b[1], 12.0 * scale, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.STEEL_HI, stroke=3.2)
    fg.stroke_polyline(
        [(cyl_a[0] + nx * 4 * scale, cyl_a[1] + ny * 4 * scale), (cyl_b[0] + nx * 4 * scale, cyl_b[1] + ny * 4 * scale)],
        color=P.INK,
        width=2.2,
    )
    # Front sight blade
    s_tip = (mx - ux * 6 * scale - nx * 11 * scale, my - uy * 6 * scale - ny * 11 * scale)
    fg.cel_poly([(mx - ux * 12 * scale, my - uy * 12 * scale), (mx, my), s_tip], fill=P.STEEL_HI, stroke=2.2)


# ---------------------------------------------------------------------------
# 1. EL COMISARIO LEÑO — Mid-Leap Action Pose on Sunlit Saloon Porch!
# ---------------------------------------------------------------------------
def generate_portrait_comisario_leno(out_path: Path) -> None:
    c = CartoonCanvas(512, 512, scale=4)
    paint_vertical_gradient(
        c,
        [
            (0.0, (246, 198, 112, 255)),
            (0.50, (232, 154, 72, 255)),
            (0.68, (148, 86, 42, 255)),
            (1.0, (92, 48, 22, 255)),
        ],
    )
    # Sunburst clouds in sky behind saloon doorway
    paint_radial_glow(c, 256, 196, 185, P.GOLD_HI, max_alpha=175)
    for ccx, ccy, crx, cry in [(188, 62, 54, 22), (328, 52, 62, 24)]:
        c.cel_ellipse(ccx, ccy, crx, cry, fill=(255, 232, 176, 255), shade=(238, 192, 118, 255), outline=None, stroke=0)

    # Left & Right Saloon Wooden Porch Pillars + Barred Jail Window + Warm Lantern
    c.cel_round_rect(-12, -10, 108, 355, 4, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_LIGHT, stroke=3.4)
    c.cel_round_rect(18, 44, 88, 128, 8, fill=(54, 72, 92, 255), shade=P.INK, stroke=3.2)
    for bx in (36, 53, 70):
        c.stroke_polyline([(bx, 46), (bx, 126)], color=P.STEEL_HI, width=3.2)

    c.cel_round_rect(412, -10, 524, 355, 4, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_LIGHT, stroke=3.4)
    paint_radial_glow(c, 452, 108, 68, P.GOLD_HI, max_alpha=180)
    c.cel_round_rect(434, 80, 470, 132, 8, fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, hi=P.WHITE, stroke=3.0)

    # Swinging Batwing Saloon Doors bursting open!
    c.cel_poly([(108, 182), (228, 204), (228, 336), (108, 348)], fill=P.WOOD_LIGHT, shade=P.WOOD_MID, hi=P.WOOD_HI, stroke=3.2)
    c.cel_poly([(412, 182), (288, 204), (288, 336), (412, 348)], fill=P.WOOD_LIGHT, shade=P.WOOD_MID, hi=P.WOOD_HI, stroke=3.2)
    for slats_y in (232, 258, 284):
        c.stroke_polyline([(122, slats_y), (216, slats_y + 14)], color=P.WOOD_DARK, width=2.4)
        c.stroke_polyline([(398, slats_y), (300, slats_y + 14)], color=P.WOOD_DARK, width=2.4)

    # Perspective Saloon Porch Wooden Planks
    c.cel_round_rect(-10, 352, 522, 522, 2, fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=3.6)
    for px_top, px_bot in [(82, 12), (172, 118), (256, 256), (342, 394), (432, 498)]:
        c.stroke_polyline([(px_top, 352), (px_bot, 512)], color=P.WOOD_DEEP, width=2.8)

    draw_dust_plumes_and_pebbles(c, seed=101, left_plume=True, right_plume=True)
    c.ground_shadow(248, 478, 134, 22, alpha=125)

    fg = c.new_layer()
    # Dynamic Mid-Leap Legs: Back Right Leg bent, Front Left Boot kicked out toward camera!
    fg.cel_capsule(272, 344, 346, 416, 23, fill=P.DENIM_DARK, shade=P.INK, hi=P.DENIM, stroke=3.4)
    r_boot = smooth_curve([(322, 396), (384, 404), (402, 456), (326, 462), (314, 428)], closed=True)
    fg.cel_poly(r_boot, fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=3.6)
    fg.draw_sheriff_star(312, 448, 13, 5, points=6, ball_tips=False, stroke=1.8)

    fg.cel_capsule(224, 344, 154, 422, 25, fill=P.DENIM, shade=P.DENIM_DARK, hi=P.DENIM_HI, stroke=3.6)
    l_boot = smooth_curve([(106, 376), (178, 388), (186, 472), (86, 478), (68, 434), (98, 416)], closed=True)
    fg.cel_poly(l_boot, fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=3.8)
    fg.stroke_polyline([(114, 396), (170, 404)], color=P.GOLD, width=3.0)
    fg.draw_sheriff_star(190, 458, 14, 5.5, points=6, ball_tips=False, stroke=1.8)

    # Cheeky Green Rattlesnake ("Serpiente en la Bota") coiled out of Left Boot!
    snake_body = smooth_curve([(122, 384), (94, 344), (108, 304), (140, 316), (146, 382)], closed=True)
    fg.cel_poly(snake_body, fill=P.VENOM, shade=P.VENOM_DARK, hi=P.VENOM_HI, stroke=3.2)
    fg.cel_ellipse(108, 298, 25, 19, fill=P.VENOM, shade=P.VENOM_DARK, hi=P.VENOM_HI, stroke=3.2)
    fg.cel_ellipse(100, 294, 7.0, 8.0, fill=P.GOLD_HI, stroke=2.0)
    fg.cel_ellipse(99, 294, 3.0, 4.5, fill=P.INK, outline=None, stroke=0)
    fg.stroke_polyline([(84, 302), (62, 298), (52, 290)], color=P.CRIMSON, width=2.6)
    fg.stroke_polyline([(62, 298), (54, 308)], color=P.CRIMSON, width=2.4)

    # Left Arm flung out for balance with rolled cuff & cartoon fist
    fg.cel_capsule(194, 244, 138, 266, 20, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.4)
    fg.cel_capsule(138, 266, 102, 282, 16, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=3.2)
    draw_cartoon_fist(fg, 96, 286, P.SKIN, P.SKIN_DARK, P.SKIN_HI, scale=0.92, flip_x=True)

    # Torso: Yellow Plaid Western Shirt + Flaring Cow-Hide Vest + Holster Belt!
    torso = smooth_curve([(186, 218), (312, 224), (302, 352), (192, 348)], closed=True)
    fg.cel_poly(torso, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.6)
    for gx in (224, 248, 272):
        fg.stroke_polyline([(gx, 224), (gx - 4, 346)], color=P.CRIMSON, width=2.2)
    for gy in (256, 286, 316):
        fg.stroke_polyline([(194, gy), (300, gy + 4)], color=P.CRIMSON, width=2.2)

    vest_l = smooth_curve([(180, 220), (234, 232), (222, 338), (170, 326)], closed=True)
    vest_r = smooth_curve([(268, 234), (316, 222), (322, 332), (266, 340)], closed=True)
    fg.cel_poly(vest_l, fill=P.WHITE, shade=P.BONE_DARK, hi=P.WHITE, stroke=3.4)
    fg.cel_poly(vest_r, fill=P.WHITE, shade=P.BONE_DARK, hi=P.WHITE, stroke=3.4)
    for sx, sy, rx, ry in [(198, 260, 14, 11), (194, 308, 12, 9), (294, 266, 15, 11), (290, 314, 12, 10)]:
        fg.cel_ellipse(sx, sy, rx, ry, fill=P.INK, outline=None, stroke=0)

    # Bullet Belt + Brass Buckle + Crimson Bandana + Sheriff Star Badge
    fg.cel_round_rect(184, 326, 308, 356, 8, fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=3.4)
    for bx in (198, 212, 278, 292):
        fg.cel_round_rect(bx - 4, 331, bx + 4, 351, 3, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.6)
    fg.cel_round_rect(230, 322, 266, 360, 6, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.8)
    scarf = smooth_curve([(188, 210), (306, 216), (256, 268), (208, 250)], closed=True)
    fg.cel_poly(scarf, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=3.4)
    fg.draw_sheriff_star(296, 272, 21, 9.5, points=6, stroke=2.2)

    # Chiseled Cartoon Head (3/4 angle, auburn hair sideburns, confident wink & toothy grin!)
    fg.cel_ellipse(192, 158, 13, 17, fill=P.SKIN_DARK, stroke=3.0)
    head_pts = smooth_curve(
        [(194, 118), (252, 104), (304, 120), (306, 176), (278, 210), (224, 210), (194, 180)],
        closed=True,
    )
    fg.cel_poly(head_pts, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=3.8)
    # Auburn sideburns
    fg.cel_poly([(194, 128), (210, 128), (206, 168), (194, 162)], fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=2.4)
    # Wink on left eye + expressive big cartoon right eye
    fg.stroke_polyline([(212, 152), (228, 143), (242, 154)], color=P.INK, width=4.2)
    fg.cel_ellipse(274, 150, 15, 16, fill=P.WHITE, stroke=2.8)
    fg.cel_ellipse(275, 151, 9, 10, fill=P.WOOD_MID, stroke=1.8)
    fg.cel_ellipse(275, 151, 4.5, 5.0, fill=P.INK, outline=None, stroke=0)
    fg.cel_ellipse(272, 146, 3.4, 3.4, fill=P.WHITE, outline=None, stroke=0)
    # Expressive thick brows + cartoon nose + cleft chin + big sheriff grin
    fg.cel_capsule(208, 134, 240, 138, 3.6, fill=P.WOOD_DARK, stroke=1.8)
    fg.cel_capsule(258, 134, 294, 126, 3.8, fill=P.WOOD_DARK, stroke=1.8)
    fg.cel_poly([(248, 146), (262, 168), (244, 172)], fill=P.SKIN_DARK, hi=P.SKIN_HI, stroke=2.6)
    grin = smooth_curve([(216, 178), (284, 176), (274, 198), (226, 198)], closed=True)
    fg.cel_poly(grin, fill=P.WHITE, shade=P.BONE_DARK, stroke=2.8)
    fg.stroke_polyline([(222, 188), (278, 187)], color=P.INK, width=1.8)

    # Tall Creased Classic Sheriff Hat!
    crown = smooth_curve([(188, 112), (204, 36), (248, 52), (294, 32), (314, 108)], closed=True)
    fg.cel_poly(crown, fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=3.8)
    fg.cel_capsule(192, 104, 310, 100, 5.5, fill=P.WOOD_DEEP, stroke=2.2)
    brim = smooth_curve([(132, 118), (248, 92), (368, 106), (348, 132), (248, 118), (150, 136)], closed=True)
    fg.cel_poly(brim, fill=P.LEATHER, shade=P.WOOD_DEEP, hi=P.LEATHER_HI, stroke=3.8)
    fg.draw_sheriff_star(252, 76, 14, 6.2, points=5, ball_tips=False, stroke=1.8)

    # Right Arm raised spinning a Giant Braided Golden Lasso Overhead!
    fg.cel_capsule(302, 244, 352, 224, 20, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.4)
    fg.cel_capsule(352, 224, 388, 202, 16, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=3.2)
    lasso_pts: list[Point] = []
    for k in range(48):
        th = (k / 48.0) * math.pi * 2.0
        lx, ly = math.cos(th) * 114.0, math.sin(th) * 50.0
        ang = -0.30
        lasso_pts.append(
            (384 + lx * math.cos(ang) - ly * math.sin(ang), 120 + lx * math.sin(ang) + ly * math.cos(ang))
        )
    # Motion-swoosh arc inside spinning lasso
    fg.stroke_polyline(lasso_pts[4:22], color=with_alpha(P.GOLD_HI, 135), width=14.0)
    fg.stroke_polyline([(388, 198), lasso_pts[14]], color=P.INK, width=9.5)
    fg.stroke_polyline([(388, 198), lasso_pts[14]], color=P.SAND_MID, width=5.2)
    fg.stroke_polyline(lasso_pts, color=P.INK, width=11.0, closed=True)
    fg.stroke_polyline(lasso_pts, color=P.SAND_MID, width=6.2, closed=True)
    fg.stroke_polyline(lasso_pts, color=P.GOLD_HI, width=2.2, closed=True)
    draw_cartoon_fist(fg, 390, 202, P.SKIN, P.SKIN_DARK, P.SKIN_HI, scale=0.95)

    c.composite(fg, outline_1x=1.8)
    draw_vignette_border(c)
    save_png(c.finalize(), out_path)


# ---------------------------------------------------------------------------
# 2. EL TIPO SIN APODO — Twilight Canyon Cliff Over-the-Shoulder Sniper!
# ---------------------------------------------------------------------------
def generate_portrait_tipo_sin_apodo(out_path: Path) -> None:
    c = CartoonCanvas(512, 512, scale=4)
    paint_vertical_gradient(
        c,
        [
            (0.0, (44, 28, 68, 255)),
            (0.36, (132, 52, 64, 255)),
            (0.68, (226, 114, 54, 255)),
            (1.0, (96, 44, 28, 255)),
        ],
    )
    # Full Desert Moon + Layered Red-Rock Monument Buttes & Saguaro Silhouette
    paint_radial_glow(c, 136, 116, 98, P.PARCHMENT_HI, max_alpha=175)
    c.cel_ellipse(136, 116, 52, 52, fill=P.PARCHMENT_HI, shade=P.PARCHMENT_MID, outline=None, stroke=0)
    butte_back = smooth_curve(
        [(-10, 420), (26, 268), (52, 264), (88, 264), (112, 348), (168, 304), (218, 306), (248, 398), (-10, 430)],
        closed=True,
    )
    c.cel_poly(butte_back, fill=(88, 38, 42, 255), shade=(54, 22, 28, 255), hi=(142, 64, 56, 255), stroke=2.8)
    # Saguaro cactus silhouette on distant ridge
    c.cel_capsule(142, 298, 142, 378, 8, fill=(52, 24, 30, 255), stroke=2.0)
    c.cel_capsule(124, 326, 142, 338, 5, fill=(52, 24, 30, 255), stroke=1.8)
    c.cel_capsule(124, 308, 124, 326, 5, fill=(52, 24, 30, 255), stroke=1.8)

    # Rugged Red-Rock Cliff Ledge on Bottom-Right
    cliff = smooth_curve([(128, 512), (176, 426), (318, 404), (512, 416), (512, 512)], closed=True)
    c.cel_poly(cliff, fill=P.MESA_MID, shade=P.MESA_DARK, hi=P.MESA_HI, stroke=3.8)
    draw_dust_plumes_and_pebbles(
        c,
        seed=202,
        dust_color=(212, 138, 96, 255),
        dust_shade=(148, 82, 58, 255),
        left_plume=False,
        right_plume=True,
    )
    c.ground_shadow(334, 438, 114, 18, alpha=130)

    fg = c.new_layer()
    # Braced Sniper Stance Legs + Spurred Leather Boots
    fg.cel_capsule(298, 336, 266, 422, 22, fill=P.IRON_DARK, shade=P.INK, hi=P.IRON, stroke=3.4)
    fg.cel_capsule(356, 336, 382, 422, 22, fill=P.IRON, shade=P.IRON_DARK, hi=P.STEEL_DARK, stroke=3.4)
    fg.cel_poly(
        smooth_curve([(226, 412), (288, 408), (294, 448), (218, 448)], closed=True),
        fill=P.WOOD_DARK,
        shade=P.INK,
        hi=P.LEATHER,
        stroke=3.4,
    )
    fg.cel_poly(
        smooth_curve([(348, 410), (410, 414), (414, 448), (344, 448)], closed=True),
        fill=P.WOOD_DARK,
        shade=P.INK,
        hi=P.LEATHER,
        stroke=3.4,
    )
    fg.draw_sheriff_star(414, 436, 12, 5, points=6, ball_tips=False, stroke=1.6)

    # Billowing Olive-Green Woven Poncho Sweeping Right in Canyon Wind!
    poncho = smooth_curve(
        [(238, 202), (376, 208), (484, 286), (456, 362), (344, 372), (234, 346), (216, 268)],
        closed=True,
    )
    fg.cel_poly(poncho, fill=P.PONCHO, shade=P.PONCHO_DARK, hi=P.PONCHO_HI, stroke=3.8)
    # Cloth drape folds + authentic cream woven geometric pattern
    fg.stroke_polyline([(316, 226), (382, 338)], color=P.PONCHO_DARK, width=4.0)
    fg.stroke_polyline([(352, 224), (432, 316)], color=P.PONCHO_DARK, width=3.5)
    fg.stroke_polyline(
        smooth_curve([(234, 322), (344, 344), (452, 334)], closed=False),
        color=P.PARCHMENT,
        width=6.5,
    )
    for zx in range(252, 438, 28):
        fg.cel_poly([(zx, 316), (zx + 11, 302), (zx + 22, 318)], fill=P.GOLD_HI, outline=P.INK, stroke=1.8)

    # Chiseled 3/4 Profile Head Looking Left Down the Scope + Stubble + Lit Cigar!
    fg.cel_ellipse(348, 162, 12, 16, fill=P.SKIN_DARK, stroke=2.8)
    head = smooth_curve(
        [(266, 118), (338, 114), (354, 158), (338, 202), (282, 206), (260, 176), (258, 144)],
        closed=True,
    )
    fg.cel_poly(head, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=3.8)
    # Rugged unshaven jaw shadow + brown hair lock at nape
    fg.cel_poly(
        smooth_curve([(262, 170), (318, 168), (338, 198), (276, 204)], closed=True),
        fill=with_alpha(P.WOOD_MID, 130),
        outline=None,
        stroke=0,
    )
    # Sharp aquiline nose + narrowed "Mirada de Acero" icy-blue sniper eye!
    fg.cel_poly([(260, 148), (244, 166), (264, 170)], fill=P.SKIN, shade=P.SKIN_DARK, stroke=2.8)
    fg.cel_poly([(268, 150), (302, 153), (298, 162), (270, 159)], fill=P.WHITE, stroke=2.4)
    fg.cel_ellipse(279, 156, 4.6, 4.6, fill=P.TURQUOISE_HI, stroke=1.6)
    fg.cel_capsule(264, 143, 308, 148, 4.0, fill=P.INK, stroke=1.4)

    # Glowing Cigarillo + Rising Smoke Ribbon
    fg.cel_capsule(228, 184, 272, 182, 5.0, fill=P.WOOD_MID, shade=P.WOOD_DARK, stroke=2.6)
    fg.cel_ellipse(226, 184, 5.5, 5.5, fill=P.FIRE_ORANGE, hi=P.FIRE_YELLOW, stroke=1.8)
    smoke_pts = smooth_curve([(220, 174), (202, 142), (216, 102), (192, 58), (208, 16)], closed=False)
    fg.stroke_polyline(smoke_pts, color=with_alpha(P.PARCHMENT_HI, 155), width=6.5)

    # Low-Pulled Flat-Brim Spaghetti-Western Hat with Braided Leather Band!
    crown = smooth_curve([(258, 120), (272, 64), (312, 70), (348, 66), (360, 124)], closed=True)
    fg.cel_poly(crown, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.LEATHER_HI, stroke=3.8)
    fg.cel_capsule(262, 114, 356, 118, 5.2, fill=P.GOLD_DARK, stroke=2.0)
    brim = smooth_curve([(196, 122), (310, 112), (414, 132), (396, 146), (304, 134), (210, 138)], closed=True)
    fg.cel_poly(brim, fill=P.WOOD_DARK, shade=P.INK, hi=P.WOOD_MID, stroke=3.8)

    # Connected Arms Emerging from Poncho + Detailed Scoped Winchester Sniper Rifle!
    # Left forward arm supporting forend
    fg.cel_capsule(258, 258, 204, 232, 17, fill=P.PONCHO_DARK, shade=P.INK, hi=P.PONCHO, stroke=3.2)
    # Wooden rifle buttstock braced into shoulder + brass receiver + long octagon barrel
    fg.cel_poly([(292, 222), (366, 234), (358, 266), (286, 244)], fill=P.LEATHER, shade=P.WOOD_DARK, hi=P.LEATHER_HI, stroke=3.4)
    fg.cel_round_rect(256, 218, 296, 242, 4, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.0)
    fg.cel_capsule(72, 212, 262, 226, 7.8, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.WHITE, stroke=3.2)
    fg.cel_capsule(118, 222, 258, 233, 4.8, fill=P.STEEL_DARK, shade=P.INK, stroke=2.4)
    # Brass telescopic scope with mounting rings attached firmly to rifle!
    fg.stroke_polyline([(206, 202), (206, 222)], color=P.INK, width=5.5)
    fg.stroke_polyline([(262, 206), (262, 224)], color=P.INK, width=5.5)
    fg.cel_capsule(178, 198, 282, 205, 6.5, fill=P.GOLD_DARK, shade=P.WOOD_DEEP, hi=P.GOLD_HI, stroke=2.8)
    # Right arm & both gripping hands
    fg.cel_capsule(336, 262, 288, 244, 17, fill=P.PONCHO, shade=P.PONCHO_DARK, stroke=3.2)
    draw_cartoon_fist(fg, 204, 230, P.SKIN, P.SKIN_DARK, P.SKIN_HI, scale=0.82)
    draw_cartoon_fist(fg, 286, 242, P.SKIN, P.SKIN_DARK, P.SKIN_HI, scale=0.82)

    # Piercing Sniper Muzzle Flash + Supersonic Shock Ring!
    paint_radial_glow(fg, 54, 210, 52, P.GOLD_HI, max_alpha=225)
    fg.cel_ellipse(74, 212, 10, 24, fill=P.TRANSPARENT, outline=P.GOLD_HI, stroke=2.6)
    fg.cel_poly(star_polygon(52, 210, 8, 44, 14, rotation_deg=14), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, hi=P.WHITE, stroke=2.8)

    c.composite(fg, outline_1x=1.8)
    draw_vignette_border(c)
    save_png(c.finalize(), out_path)


# ---------------------------------------------------------------------------
# 3. YANGO EL DESENCADENADO — Dual-Revolver Cross-Fire over Burning Plantation!
# ---------------------------------------------------------------------------
def generate_portrait_yango_desencadenado(out_path: Path) -> None:
    c = CartoonCanvas(512, 512, scale=4)
    paint_vertical_gradient(
        c,
        [
            (0.0, (22, 24, 48, 255)),
            (0.38, (108, 34, 36, 255)),
            (0.76, (236, 102, 28, 255)),
            (1.0, (78, 28, 18, 255)),
        ],
    )
    # Roaring Dynamite Fireball Clouds + Flying Embers in Background!
    paint_radial_glow(c, 256, 268, 210, P.FIRE_YELLOW, max_alpha=185)
    for ecx, ecy, er, ecol in [
        (145, 332, 108, P.FIRE_RED),
        (368, 326, 114, P.FIRE_RED),
        (256, 286, 156, P.FIRE_ORANGE),
        (256, 268, 108, P.FIRE_YELLOW),
    ]:
        c.cel_ellipse(ecx, ecy, er, er * 0.84, fill=ecol, shade=P.CRIMSON_DARK, stroke=3.0)
    # Wooden Balcony Railing Posts at Bottom
    c.cel_round_rect(-10, 446, 522, 520, 2, fill=P.WOOD_DARK, shade=P.INK, hi=P.WOOD_MID, stroke=3.6)
    draw_dust_plumes_and_pebbles(
        c,
        seed=303,
        dust_color=(112, 96, 92, 255),
        dust_shade=(68, 54, 52, 255),
        spark_color=P.FIRE_YELLOW,
    )

    fg = c.new_layer()
    # Billowing Royal-Blue Valet Coat Tails Whipping Outward!
    coat_wings = smooth_curve(
        [(168, 244), (344, 244), (422, 394), (328, 422), (256, 368), (184, 422), (90, 394)],
        closed=True,
    )
    fg.cel_poly(coat_wings, fill=P.ROYAL_BLUE, shade=P.ROYAL_BLUE_DARK, hi=P.ROYAL_BLUE_HI, stroke=3.8)

    # Wide Power-Stance Tan Cavalry Breeches + Tall Leather Riding Boots + Broken Chains!
    fg.cel_capsule(224, 364, 174, 468, 23, fill=P.SAND_MID, shade=P.SAND_DARK, hi=P.SAND_LIGHT, stroke=3.4)
    fg.cel_capsule(288, 364, 338, 468, 23, fill=P.SAND_MID, shade=P.SAND_DARK, hi=P.SAND_LIGHT, stroke=3.4)
    fg.cel_round_rect(142, 440, 204, 506, 10, fill=P.LEATHER_DARK, shade=P.INK, hi=P.LEATHER, stroke=3.6)
    fg.cel_round_rect(308, 440, 370, 506, 10, fill=P.LEATHER_DARK, shade=P.INK, hi=P.LEATHER, stroke=3.6)

    # Royal-Blue Coat Torso + Lapels + Layered White Ruffled Jabot Cravat + X-Bandoliers!
    torso = smooth_curve([(192, 218), (320, 218), (314, 368), (198, 368)], closed=True)
    fg.cel_poly(torso, fill=P.ROYAL_BLUE, shade=P.ROYAL_BLUE_DARK, hi=P.ROYAL_BLUE_HI, stroke=3.6)
    # Coat lapels
    fg.cel_poly([(204, 218), (236, 224), (226, 294), (196, 268)], fill=P.ROYAL_BLUE_HI, shade=P.ROYAL_BLUE, stroke=2.6)
    fg.cel_poly([(308, 218), (276, 224), (286, 294), (316, 268)], fill=P.ROYAL_BLUE_HI, shade=P.ROYAL_BLUE, stroke=2.6)
    # Ruffled white cravat
    for ry, rw in [(232, 24), (254, 28), (276, 20)]:
        fg.cel_ellipse(256, ry, rw, 14, fill=P.WHITE, shade=P.STEEL, stroke=2.4)
    # Crossed leather bandoliers with gold cartridges!
    fg.cel_capsule(202, 234, 310, 350, 7.0, fill=P.LEATHER, shade=P.LEATHER_DARK, stroke=2.6)
    fg.cel_capsule(310, 234, 202, 350, 7.0, fill=P.LEATHER, shade=P.LEATHER_DARK, stroke=2.6)
    for t in (0.25, 0.42, 0.58, 0.75):
        bx = 202 + (310 - 202) * t
        by = 234 + (350 - 234) * t
        fg.cel_ellipse(bx, by, 4.5, 3.0, fill=P.GOLD, stroke=1.4)
    fg.cel_round_rect(192, 344, 320, 372, 7, fill=P.LEATHER_DARK, shade=P.INK, stroke=3.2)
    fg.cel_round_rect(238, 340, 274, 376, 6, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.8)

    # BOTH ARMS EXTENDED WIDE LEFT & RIGHT + BROKEN IRON SHACKLE CUFFS + DUAL DETAILED REVOLVERS!
    fg.cel_capsule(198, 246, 114, 240, 19, fill=P.ROYAL_BLUE, shade=P.ROYAL_BLUE_DARK, hi=P.ROYAL_BLUE_HI, stroke=3.4)
    fg.cel_capsule(314, 246, 398, 240, 19, fill=P.ROYAL_BLUE, shade=P.ROYAL_BLUE_DARK, hi=P.ROYAL_BLUE_HI, stroke=3.4)
    # White lace cuffs & broken steel shackles with dangling chain links!
    fg.cel_round_rect(104, 224, 122, 256, 4, fill=P.IRON, shade=P.IRON_DARK, hi=P.STEEL_HI, stroke=2.6)
    fg.cel_round_rect(390, 224, 408, 256, 4, fill=P.IRON, shade=P.IRON_DARK, hi=P.STEEL_HI, stroke=2.6)
    for ly in (264, 278, 292):
        fg.cel_ellipse(113, ly, 4.5, 6.5, fill=P.TRANSPARENT, outline=P.STEEL_HI, stroke=2.4)
        fg.cel_ellipse(399, ly, 4.5, 6.5, fill=P.TRANSPARENT, outline=P.STEEL_HI, stroke=2.4)

    # Left & Right Detailed Silver Revolvers + Gripping Hands + Twin Muzzle Blasts!
    draw_detailed_revolver(fg, muzzle=(38, 228), grip_base=(98, 232), barrel_angle_deg=184, scale=0.92, grip_down_sign=-1.0)
    draw_cartoon_fist(fg, 100, 242, P.SKIN_DEEP, P.SKIN_DEEP_DARK, P.SKIN_DEEP_HI, scale=0.84, flip_x=True)
    fg.cel_poly(star_polygon(24, 226, 8, 34, 12), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, hi=P.WHITE, stroke=2.4)

    draw_detailed_revolver(fg, muzzle=(474, 228), grip_base=(414, 232), barrel_angle_deg=-4, scale=0.92)
    draw_cartoon_fist(fg, 412, 242, P.SKIN_DEEP, P.SKIN_DEEP_DARK, P.SKIN_DEEP_HI, scale=0.84, flip_x=False)
    fg.cel_poly(star_polygon(488, 226, 8, 34, 12, rotation_deg=22), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, hi=P.WHITE, stroke=2.4)

    # Sculpted Charismatic Head + Trimmed Beard + Iconic Gold-Rimmed Sunglasses!
    fg.cel_ellipse(200, 158, 11, 15, fill=P.SKIN_DEEP_DARK, stroke=2.8)
    fg.cel_ellipse(312, 158, 11, 15, fill=P.SKIN_DEEP_DARK, stroke=2.8)
    head = smooth_curve(
        [(204, 116), (256, 106), (308, 116), (310, 174), (284, 208), (228, 208), (202, 174)],
        closed=True,
    )
    fg.cel_poly(head, fill=P.SKIN_DEEP, shade=P.SKIN_DEEP_DARK, hi=P.SKIN_DEEP_HI, stroke=3.8)
    beard = smooth_curve(
        [(206, 168), (224, 202), (256, 210), (288, 202), (306, 168), (288, 184), (256, 190), (224, 184)],
        closed=True,
    )
    fg.cel_poly(beard, fill=P.INK, stroke=2.4)
    # Confident half-smirk + nose bridge
    fg.cel_poly([(256, 152), (265, 172), (249, 172)], fill=P.SKIN_DEEP_DARK, hi=P.SKIN_DEEP_HI, stroke=2.4)
    fg.stroke_polyline([(236, 182), (258, 178), (278, 180)], color=P.WHITE, width=3.4)
    # Round Gold Sunglasses with Fiery Glare Slash!
    for gx in (231, 281):
        fg.cel_ellipse(gx, 150, 20, 19, fill=(38, 22, 18, 255), hi=P.FIRE_ORANGE, outline=P.GOLD, stroke=4.0)
        fg.stroke_polyline([(gx - 9, 142), (gx + 5, 156)], color=P.GOLD_HI, width=2.8)
        fg.cel_ellipse(gx, 150, 21.5, 20.5, fill=P.TRANSPARENT, outline=P.INK, stroke=2.0)
    fg.stroke_polyline([(250, 150), (262, 150)], color=P.GOLD, width=4.0)
    fg.cel_capsule(212, 128, 246, 132, 3.8, fill=P.INK, stroke=1.2)
    fg.cel_capsule(266, 132, 300, 128, 3.8, fill=P.INK, stroke=1.2)

    # Low-CrownedCordoba Gambler Hat with Gold Hatband
    crown = smooth_curve([(196, 114), (210, 54), (256, 58), (302, 54), (316, 114)], closed=True)
    fg.cel_poly(crown, fill=P.WOOD_DARK, shade=P.INK, hi=P.WOOD_MID, stroke=3.8)
    fg.cel_capsule(200, 107, 312, 107, 4.8, fill=P.GOLD, shade=P.GOLD_DARK, stroke=2.0)
    brim = smooth_curve([(156, 116), (256, 104), (356, 116), (340, 130), (256, 122), (172, 130)], closed=True)
    fg.cel_poly(brim, fill=P.WOOD_DARK, shade=P.INK, hi=P.WOOD_MID, stroke=3.8)

    c.composite(fg, outline_1x=1.8)
    draw_vignette_border(c)
    save_png(c.finalize(), out_path)


# ---------------------------------------------------------------------------
# 4. GRINGO EL CAMALEÓN — Perched on Whisky Barrel Snatching Gold with Tongue!
# ---------------------------------------------------------------------------
def generate_portrait_gringo_camaleon(out_path: Path) -> None:
    c = CartoonCanvas(512, 512, scale=4)
    paint_vertical_gradient(
        c,
        [
            (0.0, (44, 168, 194, 255)),
            (0.56, (148, 228, 222, 255)),
            (0.62, (244, 204, 126, 255)),
            (1.0, (206, 142, 68, 255)),
        ],
    )
    # Puffy Clouds + Distant Desert Mesas + Prickly Pear Cactus
    for ccx, ccy, cr in [(105, 84, 34), (144, 78, 44), (186, 88, 30), (416, 72, 38), (452, 80, 28)]:
        c.cel_ellipse(ccx, ccy, cr, cr * 0.60, fill=P.WHITE, shade=P.PARCHMENT_MID, stroke=2.4)
    c.cel_poly([(0, 316), (64, 268), (118, 272), (148, 316)], fill=(214, 146, 88, 255), shade=(178, 112, 64, 255), stroke=2.2)
    c.cel_poly([(382, 316), (424, 258), (488, 262), (512, 316)], fill=(214, 146, 88, 255), shade=(178, 112, 64, 255), stroke=2.2)

    c.cel_ellipse(68, 358, 28, 38, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.8)
    c.cel_ellipse(48, 316, 18, 24, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=2.6)
    c.cel_ellipse(48, 290, 9, 7, fill=(255, 102, 168, 255), stroke=2.0)
    draw_dust_plumes_and_pebbles(c, seed=404, left_plume=False, right_plume=True)
    c.ground_shadow(256, 488, 138, 20, alpha=115)

    fg = c.new_layer()
    # Stave-Planked Wooden "XXX" Saloon Whisky Barrel!
    fg.cel_round_rect(154, 366, 358, 498, 38, fill=P.WOOD_LIGHT, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=3.8)
    for sx in (198, 236, 276, 314):
        fg.stroke_polyline([(sx, 370), (sx, 494)], color=P.WOOD_DEEP, width=2.2)
    fg.cel_round_rect(158, 394, 354, 410, 4, fill=P.IRON, shade=P.IRON_DARK, hi=P.STEEL_HI, stroke=2.6)
    fg.cel_round_rect(158, 456, 354, 472, 4, fill=P.IRON, shade=P.IRON_DARK, hi=P.STEEL_HI, stroke=2.6)

    # Coiled Prehensile Scaly Green Chameleon Tail!
    tail_pts = smooth_curve([(198, 348), (128, 364), (104, 420), (144, 456), (178, 430), (156, 404)], closed=False)
    fg.stroke_polyline(tail_pts, color=P.INK, width=23.0)
    fg.stroke_polyline(tail_pts, color=P.CACTUS, width=15.0)
    fg.stroke_polyline(tail_pts, color=P.CACTUS_HI, width=4.8)

    # Bowed Chameleon Cowboy Legs & Spurred Boots Perched on Barrel Rim!
    fg.cel_capsule(218, 330, 190, 366, 15, fill=P.SAND_MID, shade=P.SAND_DARK, stroke=3.2)
    fg.cel_capsule(294, 330, 322, 366, 15, fill=P.SAND_MID, shade=P.SAND_DARK, stroke=3.2)
    fg.cel_round_rect(164, 350, 218, 382, 9, fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=3.2)
    fg.cel_round_rect(294, 350, 348, 382, 9, fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=3.2)

    # Bright Red Hawaiian Floral Aloha Shirt + Open Collar + Belt + Tin Sheriff Star!
    torso = smooth_curve([(196, 224), (316, 224), (312, 344), (200, 344)], closed=True)
    fg.cel_poly(torso, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=3.6)
    for fx, fy in [(224, 268), (288, 306), (228, 316)]:
        for a in range(5):
            ang = a * math.pi * 2 / 5
            fg.cel_ellipse(fx + math.cos(ang) * 7, fy + math.sin(ang) * 7, 5, 5, fill=P.PARCHMENT_HI, outline=None, stroke=0)
        fg.cel_ellipse(fx, fy, 4, 4, fill=P.GOLD, outline=None, stroke=0)
    fg.cel_round_rect(196, 324, 316, 346, 6, fill=P.LEATHER, shade=P.LEATHER_DARK, stroke=3.0)
    fg.cel_round_rect(240, 322, 272, 348, 5, fill=P.GOLD, shade=P.GOLD_DARK, stroke=2.4)
    fg.draw_sheriff_star(286, 262, 18, 8, points=5, stroke=2.0)

    # Left Arm resting cockily on hip + Right Arm raised high twirling a Revolver!
    fg.cel_capsule(202, 246, 168, 286, 13, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=3.2)
    fg.cel_capsule(168, 286, 198, 322, 12, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=3.0)
    draw_cartoon_fist(fg, 204, 326, P.CACTUS, P.CACTUS_DARK, P.CACTUS_HI, scale=0.72)

    fg.cel_capsule(308, 246, 386, 198, 14, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=3.2)
    draw_detailed_revolver(fg, muzzle=(408, 122), grip_base=(396, 190), barrel_angle_deg=-80, scale=0.88)
    draw_cartoon_fist(fg, 394, 196, P.CACTUS, P.CACTUS_DARK, P.CACTUS_HI, scale=0.78)

    # Angular Reptilian Chameleon Crest Head + Giant Asymmetrical Turret Eyes + Snappy Pink Tongue!
    head_pts = smooth_curve(
        [(162, 182), (218, 118), (324, 122), (332, 194), (262, 228), (174, 212)],
        closed=True,
    )
    fg.cel_poly(head_pts, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=3.8)
    # Reptile scale spots & quirky mouth grin
    fg.stroke_polyline([(176, 196), (228, 204), (254, 196)], color=P.INK, width=3.4)
    # Elastic Pink Chameleon Tongue Whipping Out to Snatch a Sparkling Gold Coin!
    tongue = smooth_curve([(184, 198), (124, 224), (76, 186), (62, 150)], closed=False)
    fg.stroke_polyline(tongue, color=P.INK, width=15.0)
    fg.stroke_polyline(tongue, color=(255, 112, 156, 255), width=9.2)
    fg.stroke_polyline(tongue, color=(255, 182, 208, 255), width=3.0)
    paint_radial_glow(fg, 62, 144, 42, P.GOLD_HI, max_alpha=205)
    fg.cel_ellipse(62, 144, 25, 25, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=3.4)
    fg.draw_sheriff_star(62, 144, 14, 6, points=5, ball_tips=False, stroke=1.6)

    # Huge Googly Chameleon Turret Eyes with Ridge Rings!
    fg.cel_ellipse(214, 158, 29, 29, fill=P.CACTUS_HI, shade=P.CACTUS_DARK, stroke=3.6)
    fg.cel_ellipse(210, 158, 19, 19, fill=P.GOLD_HI, stroke=2.6)
    fg.cel_ellipse(208, 158, 7, 11, fill=P.INK, outline=None, stroke=0)
    fg.cel_ellipse(205, 153, 3.2, 3.2, fill=P.WHITE, outline=None, stroke=0)

    fg.cel_ellipse(288, 162, 23, 23, fill=P.CACTUS_HI, shade=P.CACTUS_DARK, stroke=3.6)
    fg.cel_ellipse(290, 162, 13, 10, fill=P.GOLD_HI, stroke=2.4)
    fg.cel_ellipse(290, 162, 5, 5, fill=P.INK, outline=None, stroke=0)

    # Oversized battered Desert Sheriff Hat!
    crown = smooth_curve([(204, 112), (228, 44), (274, 58), (318, 54), (326, 122)], closed=True)
    fg.cel_poly(crown, fill=P.SAND_DARK, shade=P.WOOD_MID, hi=P.SAND_LIGHT, stroke=3.8)
    fg.cel_capsule(208, 106, 322, 116, 5.0, fill=P.LEATHER_DARK, stroke=2.0)
    brim = smooth_curve([(146, 112), (266, 94), (386, 132), (362, 148), (262, 124), (164, 132)], closed=True)
    fg.cel_poly(brim, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.SAND_MID, stroke=3.8)

    c.composite(fg, outline_1x=1.8)
    draw_vignette_border(c)
    save_png(c.finalize(), out_path)


# ---------------------------------------------------------------------------
# 5. EL MARIACHI SOLITARIO — Moonlit Fiesta Plaza + Guitar Rocket Launcher!
# ---------------------------------------------------------------------------
def generate_portrait_mariachi_solitario(out_path: Path) -> None:
    c = CartoonCanvas(512, 512, scale=4)
    paint_vertical_gradient(
        c,
        [
            (0.0, (32, 22, 66, 255)),
            (0.52, (88, 38, 92, 255)),
            (0.76, (176, 82, 56, 255)),
            (1.0, (96, 48, 36, 255)),
        ],
    )
    # Papel Picado Fiesta Banners + Adobe Cantina Archway in Background!
    c.stroke_polyline([(0, 40), (256, 72), (512, 34)], color=P.PARCHMENT, width=3.0)
    banner_cols = [P.CRIMSON, P.TURQUOISE, P.GOLD, P.VIOLET, P.CACTUS_HI, P.FIRE_ORANGE]
    for idx, bx in enumerate(range(24, 492, 76)):
        by = 42 + int(math.sin(bx / 512.0 * math.pi) * 26)
        bcol = banner_cols[idx % len(banner_cols)]
        c.cel_poly([(bx, by), (bx + 48, by + 2), (bx + 24, by + 44)], fill=bcol, stroke=2.4)
        c.cel_ellipse(bx + 24, by + 16, 6, 6, fill=(58, 28, 72, 255), outline=None, stroke=0)

    # Adobe town wall & cobblestones
    c.cel_round_rect(26, 248, 132, 404, 12, fill=(134, 76, 52, 255), shade=(92, 48, 34, 255), stroke=2.8)
    c.cel_round_rect(48, 276, 108, 368, 28, fill=(238, 164, 72, 255), shade=(186, 102, 42, 255), stroke=2.6)
    c.cel_round_rect(-10, 398, 522, 522, 2, fill=(118, 66, 44, 255), shade=(72, 38, 26, 255), stroke=3.6)
    paint_radial_glow(c, 412, 166, 125, P.FIRE_YELLOW, max_alpha=195)
    draw_dust_plumes_and_pebbles(c, seed=505, spark_color=P.FIRE_YELLOW)
    c.ground_shadow(238, 472, 132, 22, alpha=130)

    fg = c.new_layer()
    # Wide Artillery Stance in Silver-Studded Black Charro Trousers + Boots!
    fg.cel_capsule(194, 348, 148, 454, 23, fill=P.IRON_DARK, shade=P.INK, hi=P.IRON, stroke=3.4)
    fg.cel_capsule(272, 348, 318, 454, 23, fill=P.IRON_DARK, shade=P.INK, hi=P.IRON, stroke=3.4)
    for step in range(4):
        fg.cel_ellipse(172 - step * 8, 372 + step * 20, 4.2, 4.2, fill=P.STEEL_HI, stroke=1.4)
        fg.cel_ellipse(294 + step * 8, 372 + step * 20, 4.2, 4.2, fill=P.STEEL_HI, stroke=1.4)
    fg.cel_round_rect(114, 440, 178, 484, 10, fill=P.INK, shade=P.INK, hi=P.IRON, stroke=3.6)
    fg.cel_round_rect(292, 440, 358, 484, 10, fill=P.INK, shade=P.INK, hi=P.IRON, stroke=3.6)

    # Short Embroidered Black Charro Jacket + White Shirt + Big Crimson Moño Bow Tie!
    fg.cel_round_rect(174, 228, 298, 356, 16, fill=P.IRON_DARK, shade=P.INK, hi=P.IRON, stroke=3.6)
    fg.cel_poly([(216, 228), (256, 228), (236, 288)], fill=P.WHITE, shade=P.STEEL, stroke=2.4)
    fg.cel_poly([(198, 236), (236, 252), (204, 276)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.8)
    fg.cel_poly([(274, 236), (236, 252), (268, 276)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.8)
    fg.cel_ellipse(236, 252, 8, 8, fill=P.GOLD, stroke=2.0)

    # Sculpted Fierce Mariachi Head + Thick Handlebar Mustache + Ornate Charro Sombrero!
    fg.cel_ellipse(184, 174, 11, 15, fill=P.SKIN_DARK, stroke=2.8)
    fg.cel_ellipse(284, 174, 11, 15, fill=P.SKIN_DARK, stroke=2.8)
    head = smooth_curve(
        [(186, 132), (234, 122), (282, 132), (284, 188), (260, 218), (208, 218), (184, 188)],
        closed=True,
    )
    fg.cel_poly(head, fill=P.SKIN, shade=P.SKIN_DARK, hi=P.SKIN_HI, stroke=3.8)
    for ex in (214, 168), (254, 168):
        fg.cel_ellipse(ex[0], ex[1], 11, 12, fill=P.WHITE, stroke=2.6)
        fg.cel_ellipse(ex[0] + 2, ex[1], 6, 7, fill=P.WOOD_DARK, stroke=1.6)
        fg.cel_ellipse(ex[0] + 2, ex[1], 3.2, 4.0, fill=P.INK, outline=None, stroke=0)
        fg.cel_ellipse(ex[0], ex[1] - 3, 2.5, 2.5, fill=P.WHITE, outline=None, stroke=0)
    fg.cel_capsule(198, 151, 228, 157, 4.2, fill=P.INK, stroke=1.4)
    fg.cel_capsule(242, 157, 272, 151, 4.2, fill=P.INK, stroke=1.4)
    fg.cel_poly([(234, 162), (244, 182), (226, 182)], fill=P.SKIN_DARK, hi=P.SKIN_HI, stroke=2.4)
    stache = smooth_curve([(196, 198), (234, 184), (272, 198), (262, 208), (234, 196), (206, 208)], closed=True)
    fg.cel_poly(stache, fill=P.INK, stroke=2.2)

    # Grand Black-and-Gold Embroidered Charro Sombrero!
    fg.cel_poly([(182, 118), (206, 48), (262, 48), (286, 118)], fill=P.INK, shade=P.INK, hi=P.IRON, stroke=3.8)
    fg.cel_capsule(186, 110, 282, 110, 5.0, fill=P.GOLD, shade=P.GOLD_DARK, stroke=2.0)
    sombrero_brim = smooth_curve([(78, 134), (234, 98), (390, 134), (364, 164), (234, 140), (104, 164)], closed=True)
    fg.cel_poly(sombrero_brim, fill=P.INK, shade=P.INK, hi=P.IRON_DARK, stroke=3.8)
    for sx in range(112, 362, 22):
        sy = 138 + int(math.cos((sx - 234) / 130.0) * -10)
        fg.cel_ellipse(sx, sy, 5.0, 5.0, fill=P.GOLD, hi=P.GOLD_HI, stroke=1.4)

    # CONNECTED ARMS + GIANT ARMORED GUITAR-CASE ROCKET LAUNCHER!
    # Right rear arm coming from right shoulder down to rear grip
    fg.cel_capsule(182, 250, 154, 304, 19, fill=P.IRON_DARK, shade=P.INK, hi=P.IRON, stroke=3.4)
    fg.cel_capsule(154, 304, 204, 322, 16, fill=P.IRON_DARK, shade=P.INK, stroke=3.2)

    # Guitar-shaped heavy steel/wood rocket case with sound-hole & brass latches!
    case_body = smooth_curve(
        [(124, 338), (174, 266), (242, 262), (356, 198), (382, 234), (268, 318), (192, 378), (128, 370)],
        closed=True,
    )
    fg.cel_poly(case_body, fill=(52, 56, 66, 255), shade=P.INK, hi=P.STEEL_DARK, stroke=3.8)
    # Guitar soundhole & decorative gold trim on rocket case!
    fg.cel_ellipse(234, 302, 22, 22, fill=P.INK, outline=P.GOLD, stroke=3.2)
    fg.cel_capsule(348, 214, 404, 178, 15.5, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.WHITE, stroke=3.4)

    # Left forward arm reaching from right shoulder across chest to support barrel!
    fg.cel_capsule(292, 248, 316, 274, 18, fill=P.IRON_DARK, shade=P.INK, hi=P.IRON, stroke=3.4)
    # Silver cuff buttons on sleeves
    fg.cel_ellipse(184, 316, 3.5, 3.5, fill=P.STEEL_HI, stroke=1.2)
    fg.cel_ellipse(308, 268, 3.5, 3.5, fill=P.STEEL_HI, stroke=1.2)
    draw_cartoon_fist(fg, 208, 322, P.SKIN, P.SKIN_DARK, P.SKIN_HI, scale=0.86)
    draw_cartoon_fist(fg, 310, 264, P.SKIN, P.SKIN_DARK, P.SKIN_HI, scale=0.86)

    # Blasting Red-and-Steel Finned Rocket Warhead + Smoke/Fire Plume!
    fg.cel_ellipse(396, 184, 22, 18, fill=(228, 222, 214, 255), shade=P.STEEL, stroke=2.4)
    fg.cel_poly(star_polygon(406, 176, 8, 40, 16), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, hi=P.WHITE, stroke=2.6)
    fg.cel_capsule(424, 164, 478, 128, 13, fill=P.STEEL_HI, shade=P.STEEL, hi=P.WHITE, stroke=3.2)
    fg.cel_poly([(464, 120), (496, 114), (480, 142)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.8)

    c.composite(fg, outline_1x=1.8)
    draw_vignette_border(c)
    save_png(c.finalize(), out_path)


# ---------------------------------------------------------------------------
# 6. EL JINETE CALAVERA — Haunted Graveyard + Blazing Iron Hellfire Chain!
# ---------------------------------------------------------------------------
def generate_portrait_jinete_calavera(out_path: Path) -> None:
    c = CartoonCanvas(512, 512, scale=4)
    paint_vertical_gradient(
        c,
        [
            (0.0, (16, 14, 34, 255)),
            (0.50, (38, 24, 68, 255)),
            (0.78, (26, 92, 96, 255)),
            (1.0, (18, 38, 42, 255)),
        ],
    )
    # Forked Storm Lightning + Tombstones & Crooked Crosses + Spectral Mist
    c.stroke_polyline([(92, 0), (68, 68), (104, 78), (58, 174)], color=P.TURQUOISE_HI, width=5.0)
    c.stroke_polyline([(92, 0), (68, 68), (104, 78), (58, 174)], color=P.WHITE, width=2.2)
    for gx, gy in [(72, 396), (442, 388)]:
        c.cel_round_rect(gx - 22, gy - 12, gx + 22, gy + 48, 14, fill=(42, 54, 64, 255), shade=P.INK, stroke=2.8)
        c.cel_round_rect(gx - 5, gy - 54, gx + 5, gy - 8, 2, fill=(42, 54, 64, 255), stroke=2.4)
        c.cel_round_rect(gx - 20, gy - 38, gx + 20, gy - 28, 2, fill=(42, 54, 64, 255), stroke=2.4)

    paint_radial_glow(c, 256, 186, 185, P.FIRE_ORANGE, max_alpha=195)
    draw_dust_plumes_and_pebbles(
        c,
        seed=606,
        dust_color=(48, 138, 132, 255),
        dust_shade=(26, 78, 82, 255),
        spark_color=P.FIRE_ORANGE,
    )
    c.ground_shadow(256, 478, 146, 22, alpha=150)

    fg = c.new_layer()
    # Tattered Bat-Wing Outlaw Leather Duster Coat!
    cape = smooth_curve(
        [(166, 224), (346, 224), (458, 378), (392, 442), (336, 398), (298, 458), (214, 458), (176, 398), (120, 442), (54, 378)],
        closed=True,
    )
    fg.cel_poly(cape, fill=(42, 36, 46, 255), shade=P.INK, hi=P.IRON, stroke=3.8)

    # Heavy Boots, Dark Pants, Armored Ribcage Vest + Crossed Bullet Bandoliers + Skull Buckle!
    fg.cel_capsule(222, 360, 196, 466, 21, fill=P.INK, shade=P.INK, hi=P.IRON_DARK, stroke=3.4)
    fg.cel_capsule(290, 360, 316, 466, 21, fill=P.INK, shade=P.INK, hi=P.IRON_DARK, stroke=3.4)
    fg.cel_round_rect(166, 446, 224, 488, 10, fill=P.LEATHER_DARK, shade=P.INK, hi=P.LEATHER, stroke=3.6)
    fg.cel_round_rect(288, 446, 346, 488, 10, fill=P.LEATHER_DARK, shade=P.INK, hi=P.LEATHER, stroke=3.6)

    fg.cel_round_rect(196, 228, 316, 364, 14, fill=(54, 46, 56, 255), shade=P.INK, hi=P.IRON, stroke=3.6)
    # Bone/steel ribcage plates & bandolier on chest so torso looks super detailed!
    for ry in (254, 278, 302):
        fg.cel_capsule(216, ry, 296, ry, 5.5, fill=P.IRON, shade=P.IRON_DARK, hi=P.STEEL_HI, stroke=2.2)
    fg.stroke_polyline([(256, 236), (256, 328)], color=P.INK, width=4.0)
    fg.cel_round_rect(194, 336, 318, 366, 6, fill=P.LEATHER_DARK, shade=P.INK, stroke=3.2)
    fg.cel_ellipse(256, 351, 19, 17, fill=P.BONE, shade=P.BONE_DARK, hi=P.WHITE, stroke=2.8)
    fg.cel_ellipse(250, 349, 4, 4, fill=P.INK, outline=None, stroke=0)
    fg.cel_ellipse(262, 349, 4, 4, fill=P.INK, outline=None, stroke=0)

    # Spiked Iron Pauldrons + Both Connected Duster Arms!
    fg.cel_capsule(188, 246, 134, 316, 17, fill=(48, 40, 50, 255), shade=P.INK, hi=P.IRON, stroke=3.4)
    draw_cartoon_fist(fg, 132, 324, P.BONE, P.BONE_DARK, P.WHITE, scale=0.82, flip_x=True)

    fg.cel_ellipse(178, 236, 30, 19, fill=P.IRON, shade=P.IRON_DARK, hi=P.STEEL_HI, stroke=3.4)
    fg.cel_ellipse(334, 236, 30, 19, fill=P.IRON, shade=P.IRON_DARK, hi=P.STEEL_HI, stroke=3.4)
    for sx in (164, 182, 330, 348):
        fg.cel_poly([(sx - 6, 222), (sx, 198), (sx + 6, 222)], fill=P.STEEL_HI, stroke=2.2)

    # Roaring Multi-Layered Hellfire Mane Around Skull!
    flame_outer = smooth_curve(
        [(164, 198), (140, 116), (184, 58), (218, 90), (256, 18), (294, 86), (334, 54), (372, 120), (346, 198)],
        closed=True,
    )
    flame_inner = smooth_curve(
        [(190, 188), (176, 126), (214, 86), (256, 44), (298, 86), (336, 126), (322, 188)],
        closed=True,
    )
    fg.cel_poly(flame_outer, fill=P.FIRE_RED, shade=P.CRIMSON_DARK, hi=P.FIRE_ORANGE, stroke=3.6)
    fg.cel_poly(flame_inner, fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, hi=P.FIRE_WHITE, outline=None, stroke=0)

    # Menacing Sculpted Cartoon Skull + Cheekbones + Grinning Jaw + Blazing Eye Orbs!
    skull_top = smooth_curve(
        [(206, 152), (218, 112), (294, 112), (306, 152), (296, 184), (216, 184)],
        closed=True,
    )
    fg.cel_poly(skull_top, fill=P.BONE, shade=P.BONE_DARK, hi=P.WHITE, stroke=3.8)
    fg.cel_round_rect(224, 178, 288, 214, 10, fill=P.BONE, shade=P.BONE_DARK, hi=P.WHITE, stroke=3.4)
    for tx in (238, 250, 262, 274):
        fg.stroke_polyline([(tx, 186), (tx, 210)], color=P.INK, width=2.4)
    fg.stroke_polyline([(228, 198), (284, 198)], color=P.INK, width=2.2)
    fg.cel_ellipse(236, 154, 15, 13, fill=P.INK, stroke=2.4)
    fg.cel_ellipse(276, 154, 15, 13, fill=P.INK, stroke=2.4)
    fg.cel_ellipse(236, 154, 7.5, 7.5, fill=P.FIRE_YELLOW, hi=P.WHITE, outline=None, stroke=0)
    fg.cel_ellipse(276, 154, 7.5, 7.5, fill=P.FIRE_YELLOW, hi=P.WHITE, outline=None, stroke=0)
    fg.cel_poly([(256, 162), (248, 178), (264, 178)], fill=P.INK, outline=None, stroke=0)

    # Charred Outlaw Hat with Gold Conchos!
    fg.cel_poly([(202, 112), (220, 62), (292, 62), (310, 112)], fill=P.WOOD_DEEP, shade=P.INK, hi=P.WOOD_DARK, stroke=3.8)
    fg.cel_poly([(150, 118), (256, 96), (362, 118), (338, 136), (174, 136)], fill=P.WOOD_DEEP, shade=P.INK, hi=P.WOOD_DARK, stroke=3.8)
    for cx_dot in (226, 256, 286):
        fg.cel_ellipse(cx_dot, 108, 4.5, 4.5, fill=P.FIRE_YELLOW, stroke=1.4)

    # Right Arm Whipping a Blazing Iron-Link Chain + Spiked Hellfire Morning-Star Tip!
    fg.cel_capsule(318, 244, 394, 210, 17, fill=(48, 40, 50, 255), shade=P.INK, hi=P.IRON, stroke=3.4)
    chain_curve = smooth_curve(
        [(74, 438), (172, 386), (296, 294), (398, 206), (354, 118), (446, 68)],
        closed=False,
        samples=14,
    )
    # Fiery glow aura behind chain
    fg.stroke_polyline(chain_curve, color=with_alpha(P.FIRE_ORANGE, 155), width=22.0)
    fg.stroke_polyline(chain_curve, color=with_alpha(P.FIRE_YELLOW, 120), width=10.0)
    # Authentic interlocking steel-and-magma chain links rotated along tangent!
    for idx in range(0, len(chain_curve) - 2, 3):
        p_cur = chain_curve[idx]
        p_nxt = chain_curve[min(len(chain_curve) - 1, idx + 2)]
        dx, dy = p_nxt[0] - p_cur[0], p_nxt[1] - p_cur[1]
        dist = max(1e-4, math.hypot(dx, dy))
        ux, uy = dx / dist, dy / dist
        if (idx // 3) % 2 == 0:
            fg.cel_capsule(
                p_cur[0] - ux * 8,
                p_cur[1] - uy * 8,
                p_cur[0] + ux * 8,
                p_cur[1] + uy * 8,
                6.5,
                fill=P.FIRE_YELLOW,
                shade=P.FIRE_RED,
                hi=P.WHITE,
                stroke=2.6,
            )
        else:
            fg.cel_capsule(
                p_cur[0] - ux * 6,
                p_cur[1] - uy * 6,
                p_cur[0] + ux * 6,
                p_cur[1] + uy * 6,
                4.2,
                fill=P.IRON_HI,
                shade=P.IRON_DARK,
                stroke=2.4,
            )
    # Blazing Spiked Iron Weight at Chain Tip `(452, 64)`!
    fg.cel_poly(star_polygon(452, 64, 8, 28, 15), fill=P.FIRE_YELLOW, shade=P.FIRE_RED, hi=P.WHITE, stroke=2.8)
    draw_cartoon_fist(fg, 398, 208, P.BONE, P.BONE_DARK, P.WHITE, scale=0.84)

    c.composite(fg, outline_1x=1.8)
    draw_vignette_border(c)
    save_png(c.finalize(), out_path)


def install_creator_avatar(src_jpg: Path, out_png: Path) -> None:
    """Converts the user's pixel-art developer avatar into a razor-sharp 512x512
    RGBA PNG, removing the white outer corners outside the rounded pixel badge.
    """
    with Image.open(src_jpg) as raw:
        im = raw.convert("RGBA").resize((512, 512), Image.Resampling.NEAREST)
    px = im.load()
    w, h = im.size
    visited = set()
    stack = [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]
    while stack:
        x, y = stack.pop()
        if (x, y) in visited or x < 0 or y < 0 or x >= w or y >= h:
            continue
        visited.add((x, y))
        r, g, b, _ = px[x, y]
        if r > 228 and g > 228 and b > 228:
            px[x, y] = (0, 0, 0, 0)
            stack.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
    save_png(im, out_png)


def main() -> None:
    project_root = TOOLS_DIR.parent
    portraits_dir = project_root / "assets" / "images" / "ui" / "portraits"
    portraits_dir.mkdir(parents=True, exist_ok=True)

    brain_dir = Path(r"C:\Users\PC\.gemini\antigravity\brain\fcbb9cf4-0532-4370-8c5c-15d04bf472c9")
    arturo_src = brain_dir / ".user_uploaded" / "media_1795712341651_c2f4da6b.jpg"
    creator_src = brain_dir / ".user_uploaded" / "media_1795714459006_7d867ef4.jpg"

    if arturo_src.is_file():
        with Image.open(arturo_src) as im:
            im.convert("RGBA").resize((512, 512), Image.Resampling.LANCZOS).save(
                portraits_dir / "arturo_morgan.png", format="PNG"
            )
        print("[UniquePortraits] Verified original arturo_morgan.png (512x512 RGBA)")

    generate_portrait_comisario_leno(portraits_dir / "comisario_leno.png")
    print("[UniquePortraits] Generated unique comisario_leno.png")
    generate_portrait_tipo_sin_apodo(portraits_dir / "tipo_sin_apodo.png")
    print("[UniquePortraits] Generated unique tipo_sin_apodo.png")
    generate_portrait_yango_desencadenado(portraits_dir / "yango_desencadenado.png")
    print("[UniquePortraits] Generated unique yango_desencadenado.png")
    generate_portrait_gringo_camaleon(portraits_dir / "gringo_camaleon.png")
    print("[UniquePortraits] Generated unique gringo_camaleon.png")
    generate_portrait_mariachi_solitario(portraits_dir / "mariachi_solitario.png")
    print("[UniquePortraits] Generated unique mariachi_solitario.png")
    generate_portrait_jinete_calavera(portraits_dir / "jinete_calavera.png")
    print("[UniquePortraits] Generated unique jinete_calavera.png")

    if creator_src.is_file():
        install_creator_avatar(creator_src, project_root / "assets" / "images" / "ui" / "creator_janosos.png")
        print("[UniquePortraits] Installed crisp creator_janosos.png (512x512 RGBA)")


if __name__ == "__main__":
    main()
