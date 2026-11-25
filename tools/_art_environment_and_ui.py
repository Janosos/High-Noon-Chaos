#!/usr/bin/env python3
"""Environment tiles, parallax, props, official logo, and Western Cartoon UI frames."""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

from _art_core import (
    CartoonCanvas,
    P,
    Point,
    apply_silhouette_ink,
    downscale_supersampled,
    lerp_color,
    load_western_font,
    normalize_transparent_zero,
    save_png,
    star_polygon,
    with_alpha,
)


# ---------------------------------------------------------------------------
# 1. Official Logo: assets/images/ui/logo_high_noon_chaos.png (800x300 RGBA)
# ---------------------------------------------------------------------------


def _draw_crossed_revolver(
    c: CartoonCanvas,
    cx: float,
    cy: float,
    angle_deg: float,
    flip_y: bool = False,
) -> None:
    rad = math.radians(angle_deg)
    cos_a, sin_a = math.cos(rad), math.sin(rad)

    def tr(lx: float, ly: float) -> Point:
        if flip_y:
            ly = -ly
        return (cx + lx * cos_a - ly * sin_a, cy + lx * sin_a + ly * cos_a)

    # Walnut grip
    grip = [tr(-48, 4), tr(-24, 2), tr(-32, 34), tr(-56, 30)]
    c.cel_poly(grip, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=2.4)
    c.cel_ellipse(*tr(-44, 24), 4.0, 4.0, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.5)

    # Trigger guard
    guard = [tr(-24, 10), tr(-6, 10), tr(-10, 22), tr(-24, 20)]
    c.stroke_polyline(guard, color=P.INK, width=2.4, closed=True)

    # Barrel
    barrel = [tr(-12, -10), tr(68, -10), tr(68, 2), tr(-12, 4)]
    c.cel_poly(barrel, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.STEEL_HI, stroke=2.5)

    # Front sight + muzzle puff
    sight = [tr(58, -16), tr(66, -10), tr(56, -10)]
    c.cel_poly(sight, fill=P.STEEL_DARK, stroke=1.8)
    mx, my = tr(79, -5)
    c.cel_ellipse(mx, my, 9, 7, fill=with_alpha(P.PARCHMENT_HI, 210), shade=with_alpha(P.STEEL, 150), stroke=1.6)
    mx2, my2 = tr(91, -10)
    c.cel_ellipse(mx2, my2, 6, 5, fill=with_alpha(P.WHITE, 185), stroke=1.4)

    # Cylinder
    cyl = [tr(-26, -11), tr(4, -11), tr(4, 9), tr(-26, 9)]
    c.cel_poly(cyl, fill=P.IRON_HI, shade=P.IRON_DARK, hi=P.STEEL_HI, stroke=2.4)
    for off in (-18, -10, -2):
        fx, fy = tr(off, -1)
        c.cel_ellipse(fx, fy, 3.2, 5.5, fill=P.IRON_DARK, outline=P.INK, stroke=1.3)


def _draw_bullet_hole(c: CartoonCanvas, x: float, y: float, radius: float = 9.0) -> None:
    # Radial wood splinter cracks
    for deg in (18, 72, 134, 198, 255, 315):
        a = math.radians(deg)
        r1 = radius * 0.8
        r2 = radius * (1.85 if deg % 2 == 0 else 1.45)
        c.stroke_polyline(
            [(x + math.cos(a) * r1, y + math.sin(a) * r1), (x + math.cos(a) * r2, y + math.sin(a) * r2)],
            color=P.INK,
            width=1.8,
        )
    # Chipped pale wood rim + dark hole
    jagged = star_polygon(x, y, 8, radius * 1.25, radius * 0.88, rotation_deg=12)
    c.cel_poly(jagged, fill=P.SAND_LIGHT, shade=P.WOOD_LIGHT, stroke=1.9)
    c.cel_ellipse(x, y, radius * 0.72, radius * 0.72, fill=P.INK, shade=P.WOOD_DEEP, stroke=1.8)
    # Wisp of gunsmoke
    c.cel_ellipse(x + 3, y - radius * 1.35, 5.5, 4.0, fill=with_alpha(P.STEEL_HI, 150), outline=None, stroke=0)
    c.cel_ellipse(x + 6, y - radius * 2.05, 4.0, 3.0, fill=with_alpha(P.WHITE, 115), outline=None, stroke=0)


def generate_logo_high_noon_chaos(out_path: Path) -> None:
    """Generate 800x300 RGBA saloon sign logo with chains, crossed revolvers, sheriff star & bullet holes."""
    c = CartoonCanvas(800, 300, scale=4)
    fg = c.new_layer()

    # 1. Hanging iron chains at left & right
    for chain_x in (205.0, 595.0):
        for link_i, ly in enumerate((14.0, 29.0, 44.0)):
            rx = 6.5 if link_i % 2 == 0 else 4.2
            ry = 9.0
            fg.cel_ellipse(chain_x, ly, rx, ry, fill=P.IRON_HI, shade=P.IRON_DARK, stroke=2.4)
            if rx > 5.0:
                fg.cel_ellipse(chain_x, ly, 2.2, 4.0, fill=P.INK, outline=None, stroke=0)
        # Iron mounting bracket on top of wood sign
        fg.cel_round_rect(chain_x - 14, 48, chain_x + 14, 68, 4, fill=P.IRON, shade=P.IRON_DARK, hi=P.IRON_HI, stroke=2.4)
        fg.cel_ellipse(chain_x, 58, 3.5, 3.5, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.5)

    # 2. Crossed revolvers behind top pediment
    _draw_crossed_revolver(fg, 305, 62, angle_deg=-152, flip_y=True)
    _draw_crossed_revolver(fg, 495, 62, angle_deg=-28, flip_y=False)

    # 3. Carved Wooden Saloon Sign Board (with notched Western corners & center arch)
    board_shadow = [
        (78, 72), (102, 58), (305, 58), (345, 36), (400, 28), (455, 36), (495, 58),
        (698, 58), (722, 72), (732, 146), (716, 224), (692, 238),
        (108, 238), (84, 224), (68, 146),
    ]
    fg.cel_poly(
        [(x, y + 8) for x, y in board_shadow],
        fill=P.INK,
        outline=P.INK,
        stroke=2.0,
    )

    board_pts = [
        (78, 70), (102, 55), (305, 55), (345, 33), (400, 24), (455, 33), (495, 55),
        (698, 55), (722, 70), (732, 142), (716, 220), (692, 234),
        (108, 234), (84, 220), (68, 142),
    ]
    fg.cel_poly(
        board_pts,
        fill=P.WOOD_MID,
        shade=P.WOOD_DARK,
        hi=P.WOOD_HI,
        outline=P.INK,
        stroke=3.6,
        shade_offset=(-5.0, -6.0),
    )

    # Recessed inner wooden bevel panel
    inner_pts = [
        (94, 78), (114, 67), (312, 67), (352, 46), (400, 38), (448, 46), (488, 67),
        (686, 67), (706, 78), (714, 142), (700, 208), (680, 220),
        (120, 220), (100, 208), (86, 142),
    ]
    fg.cel_poly(
        inner_pts,
        fill=P.WOOD_DARK,
        shade=P.WOOD_DEEP,
        hi=P.WOOD_LIGHT,
        outline=P.INK,
        stroke=2.4,
        shade_offset=(3.0, 3.5),
    )

    # Horizontal plank seams & cartoon wood grain lines
    for py in (106.0, 148.0, 188.0):
        fg.stroke_polyline([(92, py), (708, py)], color=P.INK, width=2.0)
        fg.stroke_polyline([(98, py + 2.5), (702, py + 2.5)], color=with_alpha(P.WOOD_HI, 115), width=1.4)

    for gx0, gy0, gx1 in [
        (115, 86, 230), (540, 88, 680), (130, 126, 265),
        (560, 168, 690), (120, 204, 250), (520, 205, 665),
    ]:
        fg.stroke_polyline([(gx0, gy0), ((gx0 + gx1) / 2, gy0 + 3), (gx1, gy0)], color=P.WOOD_DEEP, width=1.6)

    # Forged iron corner plates + gold rivets
    for cx_plate, cy_plate in [(106, 76), (694, 76), (112, 210), (688, 210)]:
        fg.cel_ellipse(cx_plate, cy_plate, 7.5, 7.5, fill=P.IRON_HI, shade=P.IRON_DARK, stroke=2.0)
        fg.cel_ellipse(cx_plate, cy_plate, 2.8, 2.8, fill=P.GOLD, stroke=1.0)

    # 4. Bullet holes on wooden board
    _draw_bullet_hole(fg, 126, 102, radius=9.5)
    _draw_bullet_hole(fg, 678, 120, radius=9.0)
    _draw_bullet_hole(fg, 150, 194, radius=8.0)

    # 5. Golden Sheriff Star crowning top center arch
    fg.draw_sheriff_star(
        400, 46, r_outer=28, r_inner=13.5, points=6,
        fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.6, ball_tips=True,
    )

    # 6. Main Display Typography: "HIGH NOON"
    font_main = load_western_font(4 * 72, serif=True, condensed=False)
    fg.outlined_text(
        400,
        134,
        "HIGH NOON",
        font=font_main,
        fill=P.GOLD_HI,
        outline=P.INK,
        stroke_px_4x=18,
        extrude_px_4x=18,
        shade_fill=P.GOLD,
    )

    # 7. Explosive Crimson "CHAOS" Ribbon Banner at Bottom
    burst_pts = star_polygon(400, 228, 16, 188, 62, rotation_deg=-6.0)
    squashed_burst = [(400 + (x - 400) * 1.05, 228 + (y - 228) * 0.34) for x, y in burst_pts]
    fg.cel_poly(squashed_burst, fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, outline=P.INK, stroke=2.4)

    ribbon_pts = [
        (216, 198), (584, 190), (602, 226), (586, 264),
        (214, 272), (198, 235),
    ]
    # Hard drop shadow under ribbon
    fg.cel_poly([(x, y + 6) for x, y in ribbon_pts], fill=P.INK, outline=P.INK, stroke=2.0)
    fg.cel_poly(
        ribbon_pts,
        fill=P.CRIMSON,
        shade=P.CRIMSON_DARK,
        hi=P.CRIMSON_HI,
        outline=P.INK,
        stroke=3.4,
    )
    # Decorative gold studs on ribbon ends
    for rx, ry in [(226, 234), (574, 227)]:
        fg.draw_sheriff_star(rx, ry, r_outer=9.5, r_inner=4.5, points=5, ball_tips=False, stroke=1.6)

    font_chaos = load_western_font(4 * 52, serif=False, condensed=True)
    fg.outlined_text(
        400,
        230,
        "CHAOS",
        font=font_chaos,
        fill=P.PARCHMENT_HI,
        outline=P.INK,
        stroke_px_4x=15,
        extrude_px_4x=12,
        shade_fill=P.GOLD,
    )

    c.composite(fg, outline_1x=1.5)
    save_png(c.finalize(), out_path)


# ---------------------------------------------------------------------------
# 2. Fallback Scenic Menu Background: assets/images/ui/menu_desert_bg.png
# ---------------------------------------------------------------------------


def generate_menu_desert_bg_if_needed(out_path: Path, *, force: bool = False) -> None:
    """Keep existing AI-generated scenic background if valid; otherwise synthesize a 1280x720 Cartoon 2D vista."""
    if not force and out_path.is_file() and out_path.stat().st_size > 10_000:
        with Image.open(out_path) as existing:
            rgba = existing.convert("RGBA")
            if rgba.size != (1280, 720):
                rgba = rgba.resize((1280, 720), Image.Resampling.LANCZOS)
            save_png(rgba, out_path)
            return

    c = CartoonCanvas(1280, 720, scale=2, bg=P.SAND_LIGHT)
    # Sky gradient: turquoise -> sunset orange -> golden horizon
    for y in range(c.h4):
        t = y / max(1, c.h4 - 1)
        if t < 0.35:
            col = lerp_color(P.TURQUOISE, P.SAND_HI, t / 0.35)
        elif t < 0.62:
            col = lerp_color(P.SAND_HI, (242, 132, 48, 255), (t - 0.35) / 0.27)
        else:
            col = lerp_color(P.SAND_LIGHT, P.SAND_MID, (t - 0.62) / 0.38)
        c.draw.line([(0, y), (c.w4, y)], fill=col)

    # Setting sun
    c.cel_ellipse(610, 390, 95, 95, fill=P.GOLD_HI, hi=P.WHITE, outline=None, stroke=0)

    # Red mesas
    for mesa in [
        [(60, 445), (120, 315), (265, 315), (325, 445)],
        [(410, 445), (450, 345), (545, 345), (585, 445)],
        [(710, 445), (760, 325), (900, 325), (960, 445)],
    ]:
        c.cel_poly(mesa, fill=P.MESA_MID, shade=P.MESA_DARK, hi=P.MESA_HI, stroke=3.0)

    # Desert floor
    c.cel_poly([(0, 440), (1280, 440), (1280, 720), (0, 720)], fill=P.SAND_LIGHT, shade=P.SAND_MID, stroke=3.0)

    # Saloon silhouette on right
    c.cel_round_rect(930, 310, 1190, 560, 6, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_LIGHT, stroke=3.5)
    c.cel_round_rect(960, 260, 1160, 325, 8, fill=P.WOOD_DARK, hi=P.WOOD_MID, stroke=3.5)
    for wx in (975, 1045, 1115):
        c.cel_round_rect(wx, 350, wx + 36, 415, 4, fill=P.GOLD_HI, shade=P.GOLD, stroke=2.5)

    # Foreground saguaro cactus on left
    c.cel_capsule(130, 330, 130, 650, 22, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=3.5)
    c.cel_capsule(82, 430, 130, 470, 14, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=3.0)
    c.cel_capsule(82, 375, 82, 435, 14, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=3.0)
    c.cel_capsule(130, 450, 178, 415, 14, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=3.0)
    c.cel_capsule(178, 360, 178, 420, 14, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=3.0)

    save_png(c.finalize(), out_path)


# ---------------------------------------------------------------------------
# 3. Environment Assets (Seamless Sand Tile, Mesa Parallax, Desert Props)
# ---------------------------------------------------------------------------


def generate_desert_sand_tile(out_path: Path) -> None:
    """Generate a 100% seamless 256x256 warm cartoon desert sand tile."""
    w, h, scale = 256, 256, 4
    c = CartoonCanvas(w, h, scale=scale, bg=P.SAND_LIGHT)
    w4, h4 = c.w4, c.h4

    def wrap_offsets() -> list[Point]:
        return [(dx * w, dy * h) for dx in (-1, 0, 1) for dy in (-1, 0, 1)]

    # Soft organic wrapped sand patches (no hard horizontal stripes!)
    soft_patches = [
        (64, 52, 68, 26, P.SAND_HI),
        (196, 48, 62, 22, P.SAND_MID),
        (132, 134, 74, 28, P.SAND_HI),
        (24, 152, 58, 22, P.SAND_MID),
        (206, 204, 66, 25, P.SAND_HI),
        (88, 222, 60, 22, P.SAND_MID),
    ]
    for rx, ry, rw, rh, col in soft_patches:
        for ox, oy in wrap_offsets():
            cx, cy = rx + ox, ry + oy
            if -90 <= cx <= w + 90 and -60 <= cy <= h + 60:
                c.cel_ellipse(cx, cy, rw, rh, fill=with_alpha(col, 135), outline=None, stroke=0)

    # Wrapped cartoon dune ripples (subtle warm crescent ridges)
    ripples = [
        (48, 38, 42, 9),
        (168, 68, 48, 10),
        (98, 126, 50, 11),
        (218, 156, 40, 9),
        (54, 208, 46, 10),
        (182, 238, 44, 9),
    ]
    for rx, ry, rw, rh in ripples:
        for ox, oy in wrap_offsets():
            cx, cy = rx + ox, ry + oy
            if -70 <= cx <= w + 70 and -40 <= cy <= h + 40:
                c.cel_ellipse(cx, cy, rw, rh, fill=P.SAND_MID, hi=P.SAND_HI, outline=None, stroke=0)
                c.cel_ellipse(cx, cy + 3.5, rw * 0.94, rh * 0.76, fill=P.SAND_LIGHT, outline=None, stroke=0)

    # Wrapped subtle desert cracks
    cracks = [
        [(28, 76), (44, 82), (58, 78), (68, 86)],
        [(142, 184), (160, 178), (175, 185), (186, 180)],
        [(238, 44), (252, 50), (266, 46)],  # Deliberately crosses X seam seamlessly!
        [(112, 248), (120, 260), (132, 266)],  # Deliberately crosses Y seam seamlessly!
    ]
    for pts in cracks:
        for ox, oy in wrap_offsets():
            shifted = [(x + ox, y + oy) for x, y in pts]
            if any(-30 <= x <= w + 30 and -30 <= y <= h + 30 for x, y in shifted):
                c.stroke_polyline(shifted, color=P.SAND_CRACK, width=1.4)

    # Wrapped cel-shaded desert pebbles (with subtle cartoon dark outline)
    rng = random.Random(1885)
    pebbles: list[tuple[float, float, float, float, bool]] = []
    for _ in range(26):
        pebbles.append(
            (
                rng.uniform(0, w),
                rng.uniform(0, h),
                rng.uniform(2.2, 5.2),
                rng.uniform(1.6, 3.6),
                rng.random() < 0.45,
            )
        )
    for px_x, px_y, prx, pry, warm in pebbles:
        fill = P.MESA_LIGHT if warm else P.SAND_DARK
        shade = P.MESA_MID if warm else P.SAND_CRACK
        hi = P.SAND_HI
        for ox, oy in wrap_offsets():
            cx, cy = px_x + ox, px_y + oy
            if -20 <= cx <= w + 20 and -20 <= cy <= h + 20:
                c.ground_shadow(cx + 0.8, cy + pry * 0.65, prx * 0.95, pry * 0.65, alpha=48)
                c.cel_ellipse(cx, cy, prx, pry, fill=fill, shade=shade, hi=hi, outline=P.INK, stroke=1.1)

    # Tiny dry desert grass tufts
    for gx, gy in [(82, 46), (204, 108), (22, 174), (150, 224)]:
        for ox, oy in wrap_offsets():
            cx, cy = gx + ox, gy + oy
            if -20 <= cx <= w + 20 and -20 <= cy <= h + 20:
                for dx_b, dy_b in [(-4, -5), (0, -7), (4, -4)]:
                    c.stroke_polyline([(cx, cy), (cx + dx_b, cy + dy_b)], color=P.PONCHO_DARK, width=1.3)

    # Tile 3x3 at 4x resolution before LANCZOS downsampling so filter kernels wrap 100% seamlessly!
    tiled_4x = Image.new("RGBA", (w4 * 3, h4 * 3), P.SAND_LIGHT)
    for tx in range(3):
        for ty in range(3):
            tiled_4x.paste(c.image, (tx * w4, ty * h4))
    down_3x = tiled_4x.resize((w * 3, h * 3), Image.Resampling.LANCZOS)
    seamless = down_3x.crop((w, h, w * 2, h * 2))
    # Guarantee exact opaque alpha=255 everywhere on ground tile
    r, g, b, _ = seamless.split()
    opaque = Image.merge("RGBA", (r, g, b, Image.new("L", (w, h), 255)))
    save_png(opaque, out_path)


def generate_desert_mesa_parallax(out_path: Path) -> None:
    """Generate 1024x256 RGBA horizontally seamless red-mesa & saguaro parallax strip."""
    w, h, scale = 1024, 256, 4
    c = CartoonCanvas(w, h, scale=scale, bg=P.TRANSPARENT)

    def draw_wrapped_x(fn) -> None:
        for ox in (-w, 0, w):
            fn(ox)

    # Layer 1: Distant hazy mesas
    distant_mesas = [
        [(-40, 256), (10, 148), (110, 148), (165, 256)],
        [(260, 256), (300, 132), (420, 132), (470, 256)],
        [(610, 256), (650, 152), (760, 152), (815, 256)],
        [(880, 256), (925, 138), (1010, 138), (1060, 256)],
    ]
    for poly in distant_mesas:
        draw_wrapped_x(
            lambda ox, p=poly: c.cel_poly(
                [(x + ox, y) for x, y in p],
                fill=P.MESA_DISTANT,
                shade=P.MESA_DARK,
                outline=P.INK,
                stroke=2.0,
            )
        )

    # Layer 2: Midground Monument Valley stepped red mesas
    mid_mesas = [
        ([(60, 256), (95, 175), (125, 175), (150, 96), (255, 96), (280, 168), (315, 168), (355, 256)], 158, 248, 112),
        ([(455, 256), (495, 118), (605, 118), (640, 182), (685, 182), (725, 256)], 505, 595, 134),
        ([(775, 256), (815, 158), (845, 158), (870, 88), (955, 88), (985, 162), (1035, 256)], 878, 948, 104),
    ]
    for poly, sx_min, sx_max, sy_top in mid_mesas:
        def _draw_mesa(ox: float, p=poly, x0=sx_min, x1=sx_max, yt=sy_top) -> None:
            pts = [(x + ox, y) for x, y in p]
            c.cel_poly(pts, fill=P.MESA_LIGHT, shade=P.MESA_MID, hi=P.MESA_HI, outline=P.INK, stroke=2.8)
            # Vertical canyon cliff striations strictly inside upper plateau
            for sx in range(int(x0 + ox) + 14, int(x1 + ox) - 10, 28):
                c.stroke_polyline([(sx, yt), (sx, 224)], color=P.MESA_DARK, width=1.6)

        draw_wrapped_x(_draw_mesa)

    # Layer 3: Continuous seamless desert foothills ridge at bottom (y=204..256)
    ridge_pts: list[Point] = [(-64, 258)]
    for step in range(-2, 35):
        rx = step * 32.0
        ang = (2.0 * math.pi * rx) / w
        ry = 210.0 + math.sin(ang * 3.0) * 9.0 + math.cos(ang * 5.0) * 5.0
        ridge_pts.append((rx, ry))
    ridge_pts.append((w + 64, 258))
    c.cel_poly(ridge_pts, fill=P.SAND_MID, shade=P.SAND_DARK, hi=P.SAND_LIGHT, outline=P.INK, stroke=2.8)

    # Layer 4: Foreground saguaro silhouettes along ridge
    saguaros = [(120, 212, 1.0), (392, 216, 0.85), (695, 208, 1.08), (998, 214, 0.92)]
    for sx, sy, sc in saguaros:
        def _draw_cactus(ox: float, bx=sx, by=sy, k=sc) -> None:
            x = bx + ox
            if -60 <= x <= w + 60:
                c.cel_capsule(x, by - 54 * k, x, by + 16, 6.5 * k, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.2)
                c.cel_capsule(x - 16 * k, by - 26 * k, x, by - 18 * k, 4.5 * k, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=2.0)
                c.cel_capsule(x - 16 * k, by - 42 * k, x - 16 * k, by - 26 * k, 4.5 * k, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=2.0)
                c.cel_capsule(x, by - 24 * k, x + 15 * k, by - 32 * k, 4.5 * k, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=2.0)
                c.cel_capsule(x + 15 * k, by - 46 * k, x + 15 * k, by - 32 * k, 4.5 * k, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=2.0)

        draw_wrapped_x(_draw_cactus)

    # Horizontal 3x1 periodic crop so left/right borders match seamlessly after LANCZOS
    w4, h4 = c.w4, c.h4
    strip_3x = Image.new("RGBA", (w4 * 3, h4), P.TRANSPARENT)
    for tx in range(3):
        strip_3x.paste(c.image, (tx * w4, 0))
    down_3x = strip_3x.resize((w * 3, h), Image.Resampling.LANCZOS)
    cropped = down_3x.crop((w, 0, w * 2, h))
    save_png(normalize_transparent_zero(cropped), out_path)


def generate_desert_props_sheet(out_path: Path) -> None:
    """Generate 256x64 RGBA sheet (4 props of 64x64: bull skull, saguaro, rock+bush, broken wagon wheel)."""
    sheet = Image.new("RGBA", (256, 64), P.TRANSPARENT)

    # --- Cell 0: Bull Skull (Cráneo de Toro) ---
    c0 = CartoonCanvas(64, 64, scale=4)
    c0.ground_shadow(32, 51, 20, 6.5, alpha=90)
    fg0 = c0.new_layer()
    # Left & right curved horns
    fg0.cel_poly([(20, 26), (9, 17), (5, 8), (11, 12), (23, 21)], fill=P.BONE_DARK, shade=P.WOOD_MID, hi=P.BONE_HI, stroke=2.0)
    fg0.cel_poly([(44, 26), (55, 17), (59, 8), (53, 12), (41, 21)], fill=P.BONE_DARK, shade=P.WOOD_MID, hi=P.BONE_HI, stroke=2.0)
    # Cranium + snout
    fg0.cel_poly(
        [(19, 22), (45, 22), (48, 33), (39, 44), (36, 53), (28, 53), (25, 44), (16, 33)],
        fill=P.BONE,
        shade=P.BONE_DARK,
        hi=P.BONE_HI,
        stroke=2.2,
    )
    # Eye sockets & nasal cavity
    fg0.cel_ellipse(24, 34, 4.2, 3.6, fill=P.INK, outline=P.INK, stroke=1.2)
    fg0.cel_ellipse(40, 34, 4.2, 3.6, fill=P.INK, outline=P.INK, stroke=1.2)
    fg0.cel_poly([(30, 43), (34, 43), (35, 50), (29, 50)], fill=P.INK, stroke=1.0)
    fg0.stroke_polyline([(32, 23), (30, 29), (33, 34)], color=P.INK, width=1.3)
    c0.composite(fg0, outline_1x=1.8)
    sheet.paste(c0.finalize(), (0, 0))

    # --- Cell 1: Saguaro Cactus ---
    c1 = CartoonCanvas(64, 64, scale=4)
    c1.ground_shadow(32, 56, 15, 5.5, alpha=95)
    fg1 = c1.new_layer()
    # Arms
    fg1.cel_capsule(16, 34, 31, 37, 5.2, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=2.0)
    fg1.cel_capsule(16, 21, 16, 34, 5.2, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.0)
    fg1.cel_capsule(33, 39, 48, 35, 5.2, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=2.0)
    fg1.cel_capsule(48, 24, 48, 35, 5.2, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.0)
    # Main trunk
    fg1.cel_capsule(32, 13, 32, 54, 8.2, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.2)
    fg1.stroke_polyline([(29, 15), (29, 52)], color=P.CACTUS_DARK, width=1.2)
    fg1.stroke_polyline([(35, 15), (35, 52)], color=P.CACTUS_DARK, width=1.2)
    # Red desert flower on top
    fg1.cel_ellipse(32, 8.5, 4.5, 3.2, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=1.6)
    fg1.cel_ellipse(32, 7.5, 1.8, 1.5, fill=P.GOLD, stroke=1.0)
    c1.composite(fg1, outline_1x=1.8)
    sheet.paste(c1.finalize(), (64, 0))

    # --- Cell 2: Red Desert Rock + Scrub Bush ---
    c2 = CartoonCanvas(64, 64, scale=4)
    c2.ground_shadow(32, 53, 24, 6.5, alpha=95)
    fg2 = c2.new_layer()
    # Scrub bush tucked behind/right
    for bx, by, br in [(45, 42, 7.5), (51, 45, 6.0), (40, 46, 6.0)]:
        fg2.cel_ellipse(bx, by, br, br * 0.82, fill=P.PONCHO, shade=P.PONCHO_DARK, hi=P.PONCHO_HI, stroke=1.8)
    # Main red rock boulder + side rock
    fg2.cel_poly(
        [(10, 50), (14, 30), (25, 20), (38, 24), (45, 38), (43, 51)],
        fill=P.MESA_LIGHT,
        shade=P.MESA_MID,
        hi=P.MESA_HI,
        stroke=2.2,
    )
    fg2.cel_poly(
        [(28, 53), (33, 39), (44, 37), (50, 46), (48, 53)],
        fill=P.MESA_MID,
        shade=P.MESA_DARK,
        hi=P.MESA_LIGHT,
        stroke=2.0,
    )
    fg2.stroke_polyline([(21, 28), (27, 35), (24, 46)], color=P.INK, width=1.5)
    c2.composite(fg2, outline_1x=1.8)
    sheet.paste(c2.finalize(), (128, 0))

    # --- Cell 3: Broken Wooden Wagon Wheel ---
    c3 = CartoonCanvas(64, 64, scale=4)
    c3.ground_shadow(32, 53, 22, 6.0, alpha=95)
    fg3 = c3.new_layer()
    # Spokes (2 broken!)
    cx, cy = 32.0, 33.0
    for idx, deg in enumerate(range(0, 360, 45)):
        rad = math.radians(deg - 18)
        r_len = 11.5 if idx in (1, 2) else 19.5
        fg3.cel_capsule(
            cx,
            cy,
            cx + math.cos(rad) * r_len,
            cy + math.sin(rad) * r_len,
            2.0,
            fill=P.WOOD_LIGHT,
            shade=P.WOOD_DARK,
            stroke=1.5,
        )
    # Partial C-shaped broken rim (missing upper-right chunk!)
    rim_pts_outer: list[Point] = []
    rim_pts_inner: list[Point] = []
    for deg in range(55, 355, 12):
        rad = math.radians(deg)
        rim_pts_outer.append((cx + math.cos(rad) * 21.5, cy + math.sin(rad) * 20.5))
        rim_pts_inner.append((cx + math.cos(rad) * 16.5, cy + math.sin(rad) * 15.8))
    rim_poly = rim_pts_outer + list(reversed(rim_pts_inner))
    fg3.cel_poly(rim_poly, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=2.2)
    # Iron hub
    fg3.cel_ellipse(cx, cy, 6.8, 6.5, fill=P.WOOD_LIGHT, shade=P.WOOD_DARK, stroke=2.0)
    fg3.cel_ellipse(cx, cy, 3.2, 3.0, fill=P.IRON_DARK, hi=P.IRON_HI, stroke=1.5)
    # Sand mound covering bottom of wheel
    fg3.cel_poly([(11, 52), (22, 47), (35, 48), (49, 52), (42, 56), (18, 56)], fill=P.SAND_MID, shade=P.SAND_DARK, hi=P.SAND_HI, stroke=1.8)
    c3.composite(fg3, outline_1x=1.8)
    sheet.paste(c3.finalize(), (192, 0))

    save_png(sheet, out_path)


# ---------------------------------------------------------------------------
# 4. UI Graphic Components (assets/images/ui/)
# ---------------------------------------------------------------------------


def generate_btn_wood_plank(out_path: Path) -> None:
    """Generate 360x96 RGBA weathered wooden Saloon plank button."""
    c = CartoonCanvas(360, 96, scale=4)
    fg = c.new_layer()

    plank_pts = [
        (18, 12), (172, 12), (178, 18), (184, 12), (342, 12),
        (350, 22), (350, 44), (344, 50), (350, 56), (350, 74),
        (340, 82), (20, 82),
        (10, 74), (10, 52), (16, 46), (10, 40), (10, 22),
    ]
    # Hard cartoon shadow lip
    fg.cel_poly([(x, y + 6) for x, y in plank_pts], fill=P.INK, outline=P.INK, stroke=2.0)
    fg.cel_poly(plank_pts, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=3.2, shade_offset=(-3.0, -5.0))

    # Wood grain lines
    for y_line in (32.0, 54.0, 68.0):
        fg.stroke_polyline([(26, y_line), (140, y_line + 2), (260, y_line - 1.5), (334, y_line)], color=P.WOOD_DEEP, width=1.6)
    fg.stroke_polyline([(26, 20), (332, 20)], color=with_alpha(P.WOOD_HI, 165), width=2.2)

    # 4 forged iron rivets
    for rx, ry in [(28, 27), (332, 27), (28, 67), (332, 67)]:
        fg.cel_ellipse(rx, ry, 5.5, 5.5, fill=P.IRON_HI, shade=P.IRON_DARK, stroke=2.0)
        fg.cel_ellipse(rx - 1.2, ry - 1.2, 1.6, 1.6, fill=P.WHITE, outline=None, stroke=0)

    c.composite(fg, outline_1x=0.8)
    save_png(c.finalize(), out_path)


def generate_wanted_poster_frame(out_path: Path) -> None:
    """Generate 360x480 RGBA torn aged parchment Wanted Poster frame."""
    c = CartoonCanvas(360, 480, scale=4)
    fg = c.new_layer()

    poster_pts = [
        (22, 18), (98, 15), (106, 23), (114, 15), (256, 16), (338, 19),
        (344, 88), (336, 96), (345, 106), (343, 290), (335, 300), (344, 310), (340, 456),
        (274, 462), (266, 453), (256, 463), (110, 462), (20, 457),
        (16, 336), (24, 326), (15, 316), (18, 136),
    ]
    fg.cel_poly([(x + 4, y + 7) for x, y in poster_pts], fill=P.INK, outline=P.INK, stroke=2.0)
    fg.cel_poly(
        poster_pts,
        fill=P.PARCHMENT,
        shade=P.PARCHMENT_MID,
        hi=P.PARCHMENT_HI,
        stroke=3.4,
        shade_offset=(-5.0, -6.0),
    )

    # Subtle weathered stains
    fg.cel_ellipse(68, 418, 36, 22, fill=with_alpha(P.PARCHMENT_DARK, 75), outline=None, stroke=0)
    fg.cel_ellipse(298, 142, 28, 38, fill=with_alpha(P.PARCHMENT_DARK, 65), outline=None, stroke=0)

    # Top iron nail tacking poster to Saloon wall
    fg.cel_ellipse(180, 26, 7.5, 7.5, fill=P.IRON_HI, shade=P.IRON_DARK, stroke=2.2)
    fg.cel_ellipse(178, 24, 2.2, 2.2, fill=P.WHITE, outline=None, stroke=0)

    # Header wooden/ink banner for "SE BUSCA"
    fg.cel_round_rect(42, 42, 318, 86, 8, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=2.8)
    font_hdr = load_western_font(4 * 28, serif=True)
    fg.outlined_text(180, 64, "SE BUSCA", font=font_hdr, fill=P.GOLD_HI, stroke_px_4x=10, extrude_px_4x=8, shade_fill=P.GOLD)

    # Ornate Portrait Frame Window
    fg.cel_round_rect(44, 98, 316, 336, 10, fill=P.PARCHMENT_MID, shade=P.PARCHMENT_DARK, hi=P.PARCHMENT_HI, stroke=2.8)
    fg.cel_round_rect(54, 108, 306, 326, 6, fill=P.SAND_HI, shade=P.PARCHMENT_MID, stroke=2.0)

    # Western corner flourishes
    for cx_f, cy_f in [(54, 108), (306, 108), (54, 326), (306, 326)]:
        fg.cel_ellipse(cx_f, cy_f, 5.0, 5.0, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.6)

    # Lower parchment info scroll box
    fg.cel_round_rect(42, 350, 318, 438, 8, fill=P.PARCHMENT_HI, shade=P.PARCHMENT_MID, stroke=2.2)
    fg.stroke_polyline([(64, 382), (296, 382)], color=with_alpha(P.WOOD_MID, 140), width=1.6)
    fg.stroke_polyline([(64, 412), (296, 412)], color=with_alpha(P.WOOD_MID, 140), width=1.6)

    c.composite(fg, outline_1x=0.6)
    save_png(c.finalize(), out_path)


def _draw_poker_card_base(
    out_path: Path,
    *,
    evolved: bool,
) -> None:
    c = CartoonCanvas(300, 420, scale=4)
    fg = c.new_layer()

    # Drop shadow
    fg.cel_round_rect(18, 18, 288, 408, 22, fill=P.INK, outline=P.INK, stroke=2.0)

    if not evolved:
        fg.cel_round_rect(
            14, 12, 284, 402, 22,
            fill=P.PARCHMENT,
            shade=P.PARCHMENT_MID,
            hi=P.PARCHMENT_HI,
            outline=P.INK,
            stroke=3.4,
        )
        # Inner Western decorative border
        fg.cel_round_rect(28, 26, 270, 388, 14, fill=P.PARCHMENT_HI, shade=P.PARCHMENT, outline=P.WOOD_MID, stroke=2.2)
        fg.stroke_polyline([(36, 34), (262, 34), (262, 380), (36, 380)], color=P.GOLD_DARK, width=1.4, closed=True)

        # Corner diamond/spade pips
        for px, py, col in [(46, 52, P.CRIMSON), (252, 362, P.CRIMSON), (252, 52, P.INK), (46, 362, P.INK)]:
            diamond = [(px, py - 11), (px + 8, py), (px, py + 11), (px - 8, py)]
            fg.cel_poly(diamond, fill=col, outline=P.INK, stroke=1.5)

        # Central icon medallion ring
        fg.cel_ellipse(149, 132, 56, 56, fill=P.SAND_HI, shade=P.PARCHMENT_MID, outline=P.WOOD_DARK, stroke=2.4)
    else:
        # Royal Evolved Gold + Violet + Crimson Frame
        fg.cel_round_rect(
            14, 12, 284, 402, 22,
            fill=P.GOLD,
            shade=P.GOLD_DARK,
            hi=P.GOLD_HI,
            outline=P.INK,
            stroke=3.6,
        )
        fg.cel_round_rect(
            25, 23, 273, 391, 16,
            fill=P.VIOLET,
            shade=P.VIOLET_DARK,
            hi=P.VIOLET_HI,
            outline=P.INK,
            stroke=2.6,
        )
        fg.cel_round_rect(
            35, 33, 263, 381, 12,
            fill=P.PARCHMENT_HI,
            shade=P.GOLD_HI,
            outline=P.INK,
            stroke=2.2,
        )
        # Radiant Evolved Medallion
        fg.draw_epic_halo(149, 132, radius=62, outer_color=P.VIOLET, inner_color=P.GOLD)
        fg.cel_ellipse(149, 132, 46, 46, fill=P.PARCHMENT_HI, shade=P.GOLD_HI, outline=P.INK, stroke=2.2)

        # Corner Sheriff Stars + top/bottom crimson gems
        for sx, sy in [(50, 50), (248, 50), (50, 364), (248, 364)]:
            fg.draw_sheriff_star(sx, sy, r_outer=11, r_inner=5, points=6, ball_tips=False, stroke=1.5)
        for gx, gy in [(149, 24), (149, 390)]:
            gem = [(gx, gy - 9), (gx + 12, gy), (gx, gy + 9), (gx - 12, gy)]
            fg.cel_poly(gem, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=1.8)

    c.composite(fg, outline_1x=0.5)
    save_png(c.finalize(), out_path)


def generate_poker_card_frame(out_path: Path) -> None:
    _draw_poker_card_base(out_path, evolved=False)


def generate_poker_card_evolved(out_path: Path) -> None:
    _draw_poker_card_base(out_path, evolved=True)


def generate_xp_rail_bar(out_path: Path) -> None:
    """Generate 512x48 RGBA train-rail & bullet-belt XP bar texture."""
    c = CartoonCanvas(512, 48, scale=4)
    fg = c.new_layer()

    # Wooden railroad crossties (durmientes)
    for tx in range(38, 480, 28):
        fg.cel_round_rect(tx - 7, 5, tx + 7, 43, 3, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=2.0)
        # Iron rail spikes
        fg.cel_ellipse(tx, 13, 2.0, 2.0, fill=P.IRON_DARK, outline=None, stroke=0)
        fg.cel_ellipse(tx, 35, 2.0, 2.0, fill=P.IRON_DARK, outline=None, stroke=0)

    # Dark recessed bed between rails
    fg.cel_round_rect(26, 15, 486, 33, 4, fill=with_alpha(P.INK, 195), outline=P.INK, stroke=1.8)

    # Twin forged steel rails
    fg.cel_round_rect(20, 9, 492, 17, 3, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.STEEL_HI, stroke=2.2)
    fg.cel_round_rect(20, 31, 492, 39, 3, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.STEEL_HI, stroke=2.2)

    # Left & Right brass bullet-belt endcaps
    for cap_x in (18.0, 494.0):
        fg.cel_round_rect(cap_x - 12, 6, cap_x + 12, 42, 6, fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=2.4)
        for by in (14.0, 24.0, 34.0):
            fg.cel_round_rect(cap_x - 7, by - 3.2, cap_x + 3, by + 3.2, 1.5, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.4)
            fg.cel_ellipse(cap_x + 5, by, 3.2, 2.8, fill=P.BRONZE, shade=P.BRONZE_DARK, stroke=1.4)

    c.composite(fg, outline_1x=0.8)
    save_png(c.finalize(), out_path)


def generate_hp_bar_frame(out_path: Path) -> None:
    """Generate 256x40 RGBA Western iron-and-leather HP bar frame with heart badge."""
    c = CartoonCanvas(256, 40, scale=4)
    fg = c.new_layer()

    # Main outer leather/iron frame
    fg.cel_round_rect(20, 6, 250, 34, 9, fill=P.WOOD_DARK, shade=P.WOOD_DEEP, hi=P.WOOD_LIGHT, stroke=2.8)
    # Recessed translucent dark inner channel
    fg.cel_round_rect(36, 11, 243, 29, 5, fill=with_alpha(P.INK, 190), outline=P.INK, stroke=1.8)

    # Rivets on right cap
    fg.cel_ellipse(246, 13, 2.2, 2.2, fill=P.GOLD, stroke=1.2)
    fg.cel_ellipse(246, 27, 2.2, 2.2, fill=P.GOLD, stroke=1.2)

    # Left Golden Medallion + Cartoon Crimson Heart
    fg.cel_ellipse(22, 20, 16, 16, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.6)
    heart_pts = [
        (22, 29), (12, 20), (12, 14), (17, 11),
        (22, 15), (27, 11), (32, 14), (32, 20),
    ]
    fg.cel_poly(heart_pts, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.0)

    c.composite(fg, outline_1x=0.8)
    save_png(c.finalize(), out_path)


def generate_icon_gold_coin(out_path: Path, size: int = 64) -> None:
    """Generate RGBA cel-shaded Western gold coin icon/pickup."""
    c = CartoonCanvas(size, size, scale=4)
    fg = c.new_layer()
    cx, cy = size / 2.0, size / 2.0
    r = size * 0.40

    # Outer gold coin body
    fg.cel_ellipse(cx, cy + size * 0.03, r, r, fill=P.GOLD_DEEP, outline=P.INK, stroke=size * 0.04)
    fg.cel_ellipse(cx, cy, r, r, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=size * 0.042)
    fg.cel_ellipse(cx, cy, r * 0.74, r * 0.74, fill=P.GOLD_DARK, shade=P.GOLD, hi=P.GOLD_HI, stroke=size * 0.028)

    # Embossed 5-point Western star in center
    fg.draw_sheriff_star(
        cx, cy, r_outer=r * 0.46, r_inner=r * 0.21, points=5,
        fill=P.GOLD_HI, shade=P.GOLD, hi=P.WHITE, stroke=size * 0.024, ball_tips=False,
    )

    # Specular sparkle top-left
    sp = star_polygon(cx - r * 0.52, cy - r * 0.52, 4, r * 0.26, r * 0.07, rotation_deg=0)
    fg.cel_poly(sp, fill=P.WHITE, outline=P.INK, stroke=max(1.0, size * 0.02))

    c.composite(fg, outline_1x=size * 0.02)
    save_png(c.finalize(), out_path)


def generate_icon_skull_kill(out_path: Path) -> None:
    """Generate 64x64 RGBA cowboy skull kill-counter icon."""
    c = CartoonCanvas(64, 64, scale=4)
    fg = c.new_layer()

    # Crossed bones behind jaw
    fg.cel_capsule(13, 50, 51, 34, 3.6, fill=P.BONE_DARK, shade=P.WOOD_LIGHT, stroke=1.8)
    fg.cel_capsule(13, 34, 51, 50, 3.6, fill=P.BONE_DARK, shade=P.WOOD_LIGHT, stroke=1.8)

    # Cranium + toothed jaw
    fg.cel_round_rect(22, 38, 42, 53, 5, fill=P.BONE, shade=P.BONE_DARK, stroke=2.2)
    for tx in (27, 32, 37):
        fg.stroke_polyline([(tx, 43), (tx, 52)], color=P.INK, width=1.6)
    fg.cel_ellipse(32, 31, 15.5, 13.5, fill=P.BONE, shade=P.BONE_DARK, hi=P.BONE_HI, stroke=2.4)

    # Angry socket eyes with fiery crimson glint
    fg.cel_poly([(21, 29), (29, 31), (28, 37), (20, 35)], fill=P.INK, stroke=1.2)
    fg.cel_poly([(43, 29), (35, 31), (36, 37), (44, 35)], fill=P.INK, stroke=1.2)
    fg.cel_ellipse(25, 33.5, 1.9, 1.9, fill=P.CRIMSON_HI, outline=None, stroke=0)
    fg.cel_ellipse(39, 33.5, 1.9, 1.9, fill=P.CRIMSON_HI, outline=None, stroke=0)
    # Nasal cavity
    fg.cel_poly([(30, 38), (34, 38), (35, 43), (29, 43)], fill=P.INK, stroke=1.0)

    # Tilted Outlaw Cowboy Hat on top of skull
    fg.cel_poly([(16, 21), (22, 8), (33, 11), (43, 7), (48, 20)], fill=P.WOOD_DARK, shade=P.WOOD_DEEP, hi=P.WOOD_MID, stroke=2.2)
    fg.cel_poly([(17, 19), (47, 18), (46, 23), (18, 24)], fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=1.6)
    fg.cel_ellipse(32, 22, 23, 5.2, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_LIGHT, stroke=2.2)

    c.composite(fg, outline_1x=1.6)
    save_png(c.finalize(), out_path)
