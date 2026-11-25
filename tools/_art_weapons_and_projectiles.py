#!/usr/bin/env python3
"""19 weapon/passive/evolution 64x64 icons and 20 projectiles, hazards & pickups."""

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
from _art_environment_and_ui import generate_icon_gold_coin


# ---------------------------------------------------------------------------
# Helper: Icon Canvas Factory (64x64 @ 4x supersampling)
# ---------------------------------------------------------------------------


def _new_icon(evolved: bool = False) -> tuple[CartoonCanvas, CartoonCanvas]:
    c = CartoonCanvas(64, 64, scale=4)
    if evolved:
        # Epic golden + royal violet halo behind evolved weapon icons!
        c.draw_epic_halo(32, 32, radius=29.5, outer_color=P.VIOLET, inner_color=P.GOLD)
    fg = c.new_layer()
    return c, fg


def _save_icon(c: CartoonCanvas, fg: CartoonCanvas, out_path: Path, outline: float = 1.6) -> None:
    c.composite(fg, outline_1x=outline)
    save_png(c.finalize(), out_path)


# ---------------------------------------------------------------------------
# 1. All 19 Weapon, Passive & Evolution Icons (assets/images/weapons/icons/)
# ---------------------------------------------------------------------------


def generate_all_weapon_icons(icons_dir: Path) -> None:
    # 1. revolver_accion_simple.png
    c, fg = _new_icon()
    # Muzzle flash star at upper right
    fg.cel_poly(star_polygon(52, 16, 7, 9.5, 4.0, 10), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=1.5)
    # Walnut grip
    fg.cel_poly([(10, 41), (22, 36), (25, 53), (12, 55)], fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=2.2)
    fg.cel_ellipse(16.5, 49, 2.2, 2.2, fill=P.GOLD, stroke=1.1)
    # Trigger guard
    fg.stroke_polyline([(22, 40), (31, 38), (30, 45), (22, 46)], color=P.INK, width=2.0, closed=True)
    # Steel barrel angled up-right
    fg.cel_capsule(24, 33, 50, 19, 4.2, fill=P.STEEL, shade=P.STEEL_DARK, hi=P.STEEL_HI, stroke=2.2)
    # Revolving cylinder
    fg.cel_round_rect(21, 27, 35, 38, 3.0, fill=P.IRON_HI, shade=P.IRON_DARK, hi=P.WHITE, stroke=2.2)
    fg.cel_ellipse(26, 32.5, 2.0, 3.2, fill=P.IRON_DARK, stroke=1.0)
    fg.cel_ellipse(31, 32.5, 2.0, 3.2, fill=P.IRON_DARK, stroke=1.0)
    _save_icon(c, fg, icons_dir / "revolver_accion_simple.png")

    # 2. lazo_giratorio.png
    c, fg = _new_icon()
    # Turquoise motion spin arcs
    fg.stroke_polyline([(10, 24), (24, 10), (48, 13)], color=P.TURQUOISE_HI, width=2.4)
    fg.stroke_polyline([(54, 40), (40, 54), (16, 51)], color=P.TURQUOISE, width=2.4)
    # Braided rope loop (outer ink + warm golden-tan rope)
    fg.cel_ellipse(32, 30, 20, 14, fill=P.TRANSPARENT, outline=P.INK, stroke=6.8)
    fg.cel_ellipse(32, 30, 20, 14, fill=P.TRANSPARENT, outline=P.SAND_MID, stroke=3.8)
    # Trailing rope tail + slipknot
    fg.cel_capsule(20, 41, 13, 54, 2.6, fill=P.SAND_MID, shade=P.SAND_DARK, stroke=1.8)
    fg.cel_round_rect(17, 37, 25, 44, 3.0, fill=P.SAND_LIGHT, shade=P.SAND_DARK, stroke=2.0)
    _save_icon(c, fg, icons_dir / "lazo_giratorio.png")

    # 3. rifle_francotirador.png
    c, fg = _new_icon()
    # Crosshair reticle behind rifle
    fg.cel_ellipse(44, 22, 10, 10, fill=with_alpha(P.CRIMSON_HI, 70), outline=P.CRIMSON, stroke=1.6)
    fg.stroke_polyline([(32, 22), (56, 22)], color=P.CRIMSON, width=1.4)
    fg.stroke_polyline([(44, 10), (44, 34)], color=P.CRIMSON, width=1.4)
    # Mahogany wooden stock + long steel barrel + brass telescopic scope!
    fg.cel_poly([(7, 49), (23, 38), (27, 43), (12, 56)], fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_HI, stroke=2.2)
    fg.cel_capsule(22, 39, 57, 13, 2.8, fill=P.IRON_HI, shade=P.IRON_DARK, hi=P.STEEL_HI, stroke=2.1)
    fg.cel_capsule(26, 31, 43, 18, 2.4, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.9)
    fg.cel_ellipse(44, 17.5, 2.4, 2.4, fill=P.TURQUOISE_HI, stroke=1.2)
    _save_icon(c, fg, icons_dir / "rifle_francotirador.png")

    # 4. dinamita.png
    c, fg = _new_icon()
    for dx, dy in [(-6, -2), (0, 2), (6, -1)]:
        fg.cel_capsule(18 + dx, 48 + dy, 38 + dx, 20 + dy, 4.5, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.0)
    # Black binding tape bands
    fg.cel_capsule(18, 39, 34, 47, 2.2, fill=P.IRON_DARK, stroke=1.6)
    fg.cel_capsule(25, 27, 41, 35, 2.2, fill=P.IRON_DARK, stroke=1.6)
    # Fuse + sizzling spark star
    fg.stroke_polyline([(39, 19), (45, 13), (50, 15)], color=P.SAND_LIGHT, width=2.2)
    fg.cel_poly(star_polygon(51, 14, 6, 8.5, 3.5, 15), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, hi=P.WHITE, stroke=1.5)
    _save_icon(c, fg, icons_dir / "dinamita.png")

    # 5. botella_tequila.png
    c, fg = _new_icon()
    # Bottle neck & red cork
    fg.cel_round_rect(27, 8, 37, 15, 2.5, fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=1.8)
    fg.cel_round_rect(26, 14, 38, 24, 3.0, fill=P.GOLD_HI, shade=P.GOLD, stroke=2.0)
    # Squat amber glass bottle body
    fg.cel_round_rect(16, 22, 48, 56, 10.0, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.4)
    # Cream label + mini blue/green agave plant!
    fg.cel_round_rect(20, 31, 44, 48, 3.5, fill=P.PARCHMENT, shade=P.PARCHMENT_MID, stroke=1.8)
    for ax, ay in [(32, 34), (27, 37), (37, 37)]:
        fg.cel_capsule(32, 44, ax, ay, 1.5, fill=P.CACTUS, stroke=1.0)
    fg.stroke_polyline([(21, 26), (21, 50)], color=with_alpha(P.WHITE, 180), width=2.2)
    _save_icon(c, fg, icons_dir / "botella_tequila.png")

    # 6. herradura_suerte.png
    c, fg = _new_icon()
    # U-shaped forged silver horseshoe
    pts_outer: list[Point] = []
    pts_inner: list[Point] = []
    for deg in range(-35, 216, 12):
        rad = math.radians(deg)
        pts_outer.append((32 + math.cos(rad) * 20, 30 + math.sin(rad) * 21))
        pts_inner.append((32 + math.cos(rad) * 11.5, 30 + math.sin(rad) * 12.5))
    fg.cel_poly(pts_outer + list(reversed(pts_inner)), fill=P.STEEL_HI, shade=P.STEEL, hi=P.WHITE, stroke=2.4)
    # Heel calks + nail holes
    fg.cel_round_rect(14, 15, 24, 22, 2.0, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.8)
    fg.cel_round_rect(40, 15, 50, 22, 2.0, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.8)
    for deg in (20, 60, 120, 160):
        rad = math.radians(deg)
        fg.cel_ellipse(32 + math.cos(rad) * 15.8, 30 + math.sin(rad) * 16.8, 1.6, 1.6, fill=P.INK, outline=None, stroke=0)
    # Lucky 4-leaf clover in center!
    for dx, dy in [(-4, -3), (4, -3), (-4, 3), (4, 3)]:
        fg.cel_ellipse(32 + dx, 27 + dy, 4.2, 3.8, fill=P.CACTUS_HI, shade=P.CACTUS, stroke=1.4)
    _save_icon(c, fg, icons_dir / "herradura_suerte.png")

    # 7. cactus_maceta.png
    c, fg = _new_icon()
    # Terracotta clay pot
    fg.cel_poly([(18, 38), (46, 38), (42, 56), (22, 56)], fill=P.MESA_LIGHT, shade=P.MESA_MID, hi=P.MESA_HI, stroke=2.2)
    fg.cel_round_rect(15, 34, 49, 41, 3.0, fill=P.MESA_HI, shade=P.MESA_LIGHT, stroke=2.2)
    # Cute grumpy cactus + flower
    fg.cel_round_rect(21, 14, 43, 36, 10.5, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.2)
    fg.cel_capsule(14, 24, 21, 28, 3.5, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=1.8)
    fg.cel_capsule(43, 27, 50, 22, 3.5, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=1.8)
    fg.cel_ellipse(28, 25, 2.0, 2.2, fill=P.INK, stroke=0.8)
    fg.cel_ellipse(36, 25, 2.0, 2.2, fill=P.INK, stroke=0.8)
    fg.cel_ellipse(32, 11, 5.2, 3.4, fill=P.CRIMSON, hi=P.GOLD_HI, stroke=1.6)
    _save_icon(c, fg, icons_dir / "cactus_maceta.png")

    # 8. reloj_bolsillo.png
    c, fg = _new_icon()
    # Chain + top crown bow
    fg.stroke_polyline([(42, 14), (51, 18), (54, 28)], color=P.GOLD, width=2.6)
    fg.cel_ellipse(32, 10, 6.0, 4.5, fill=P.TRANSPARENT, outline=P.GOLD, stroke=2.6)
    fg.cel_round_rect(28, 12, 36, 18, 2.0, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.8)
    # Gold watch case + cream clock face
    fg.cel_ellipse(32, 36, 20, 20, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.4)
    fg.cel_ellipse(32, 36, 14.5, 14.5, fill=P.PARCHMENT_HI, shade=P.PARCHMENT_MID, stroke=2.0)
    # Clock hands & ticks
    for deg in range(0, 360, 30):
        rad = math.radians(deg)
        fg.cel_ellipse(32 + math.cos(rad) * 11.5, 36 + math.sin(rad) * 11.5, 1.0, 1.0, fill=P.INK, outline=None, stroke=0)
    fg.stroke_polyline([(32, 36), (32, 26)], color=P.INK, width=2.2)
    fg.stroke_polyline([(32, 36), (40, 39)], color=P.CRIMSON, width=2.0)
    fg.cel_ellipse(32, 36, 2.2, 2.2, fill=P.GOLD_DARK, stroke=1.2)
    _save_icon(c, fg, icons_dir / "reloj_bolsillo.png")

    # 9. cerillos.png
    c, fg = _new_icon()
    # Matchbox
    fg.cel_round_rect(10, 26, 40, 55, 4.0, fill=P.SAND_LIGHT, shade=P.SAND_MID, stroke=2.2)
    fg.cel_round_rect(13, 31, 37, 50, 2.5, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.GOLD_HI, stroke=1.8)
    # Matches peeking out + big blazing foreground match!
    fg.cel_capsule(22, 26, 22, 15, 2.0, fill=P.WOOD_HI, stroke=1.4)
    fg.cel_ellipse(22, 14, 2.6, 3.0, fill=P.CRIMSON, stroke=1.3)
    fg.cel_capsule(34, 53, 49, 25, 2.8, fill=P.WOOD_HI, shade=P.WOOD_LIGHT, stroke=1.9)
    # Roaring match flame!
    flame = [(44, 26), (43, 14), (51, 6), (57, 16), (54, 27)]
    fg.cel_poly(flame, fill=P.FIRE_ORANGE, shade=P.FIRE_RED, hi=P.FIRE_YELLOW, stroke=2.0)
    fg.cel_ellipse(50, 20, 3.5, 5.0, fill=P.FIRE_WHITE, outline=None, stroke=0)
    _save_icon(c, fg, icons_dir / "cerillos.png")

    # 10. iman.png
    c, fg = _new_icon()
    pts_outer = []
    pts_inner = []
    for deg in range(0, 181, 12):
        rad = math.radians(deg)
        pts_outer.append((32 + math.cos(rad) * 19, 30 + math.sin(rad) * 22))
        pts_inner.append((32 + math.cos(rad) * 9.5, 30 + math.sin(rad) * 12))
    u_poly = [(13, 14), *reversed(pts_outer), (51, 14), (41.5, 14), *pts_inner, (22.5, 14)]
    fg.cel_poly(u_poly, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.4)
    # Silver pole tips
    fg.cel_round_rect(13, 12, 22.5, 23, 2.0, fill=P.STEEL_HI, shade=P.STEEL, stroke=2.0)
    fg.cel_round_rect(41.5, 12, 51, 23, 2.0, fill=P.STEEL_HI, shade=P.STEEL, stroke=2.0)
    # Cyan electric attraction bolts
    fg.stroke_polyline([(24, 14), (29, 9), (33, 15), (39, 10)], color=P.TURQUOISE_HI, width=2.4)
    _save_icon(c, fg, icons_dir / "iman.png")

    # 11. fertilizante.png
    c, fg = _new_icon()
    # Burlap sack + tied neck
    fg.cel_poly([(24, 12), (40, 12), (36, 21), (28, 21)], fill=P.SAND_MID, shade=P.SAND_DARK, stroke=2.0)
    fg.cel_round_rect(15, 20, 49, 55, 12.0, fill=P.SAND_MID, shade=P.LEATHER, hi=P.SAND_HI, stroke=2.4)
    fg.stroke_polyline([(25, 20), (39, 20)], color=P.CRIMSON, width=2.8)
    # Bright green sprout leaf emblem + sparkles
    fg.cel_ellipse(28, 38, 6.0, 3.8, fill=P.CACTUS_HI, shade=P.CACTUS, stroke=1.6)
    fg.cel_ellipse(36, 36, 6.0, 3.8, fill=P.VENOM, shade=P.CACTUS, stroke=1.6)
    fg.stroke_polyline([(32, 46), (32, 34)], color=P.CACTUS_DARK, width=2.2)
    fg.cel_poly(star_polygon(50, 16, 4, 5.5, 1.8), fill=P.VENOM_HI, stroke=1.1)
    _save_icon(c, fg, icons_dir / "fertilizante.png")

    # 12. botas_espuelas.png
    c, fg = _new_icon()
    # Stitched leather cowboy boot + golden spur!
    boot_pts = [
        (18, 10), (35, 12), (34, 38), (53, 44),
        (55, 51), (16, 51), (16, 38),
    ]
    fg.cel_poly(boot_pts, fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=2.4)
    fg.cel_round_rect(15, 50, 55, 55, 2.0, fill=P.WOOD_DEEP, stroke=2.0)
    fg.stroke_polyline([(22, 22), (27, 27), (31, 21)], color=P.GOLD_HI, width=1.8)
    # Golden spur at heel
    fg.stroke_polyline([(16, 46), (9, 46)], color=P.GOLD, width=2.6)
    fg.draw_sheriff_star(8.5, 46, r_outer=6.5, r_inner=2.5, points=6, ball_tips=False, stroke=1.3)
    _save_icon(c, fg, icons_dir / "botas_espuelas.png")

    # 13. placa_hierro.png
    c, fg = _new_icon()
    plate = [(18, 11), (46, 11), (52, 22), (48, 48), (32, 56), (16, 48), (12, 22)]
    fg.cel_poly(plate, fill=P.STEEL, shade=P.IRON, hi=P.STEEL_HI, stroke=2.5)
    for rx, ry in [(21, 17), (43, 17), (20, 44), (44, 44)]:
        fg.cel_ellipse(rx, ry, 2.6, 2.6, fill=P.IRON_DARK, hi=P.WHITE, stroke=1.2)
    # Deflected bullet dent + golden ricochet spark!
    fg.cel_ellipse(34, 32, 4.5, 4.5, fill=P.IRON_DARK, stroke=1.5)
    fg.cel_poly(star_polygon(40, 27, 5, 7.5, 2.6, 20), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=1.3)
    _save_icon(c, fg, icons_dir / "placa_hierro.png")

    # 14. whisky_anejo.png
    c, fg = _new_icon()
    fg.cel_round_rect(27, 8, 37, 14, 2.0, fill=P.WOOD_LIGHT, shade=P.WOOD_DARK, stroke=1.8)
    fg.cel_round_rect(26, 13, 38, 22, 2.5, fill=P.BRONZE_HI, shade=P.BRONZE, stroke=2.0)
    fg.cel_round_rect(17, 21, 47, 56, 6.0, fill=P.BRONZE, shade=P.BRONZE_DARK, hi=P.GOLD_HI, stroke=2.4)
    fg.cel_round_rect(20, 31, 44, 47, 2.5, fill=P.PARCHMENT, shade=P.PARCHMENT_MID, stroke=1.8)
    # Classic cartoon "XXX" saloon whiskey mark
    for xx in (25, 32, 39):
        fg.stroke_polyline([(xx - 2.2, 36), (xx + 2.2, 42)], color=P.INK, width=1.8)
        fg.stroke_polyline([(xx + 2.2, 36), (xx - 2.2, 42)], color=P.INK, width=1.8)
    _save_icon(c, fg, icons_dir / "whisky_anejo.png")

    # 15. bolsa_pepitas.png
    c, fg = _new_icon()
    # Overflowing gold nuggets at mouth of pouch
    for nx, ny, nr in [(26, 17, 5.2), (33, 14, 5.8), (39, 18, 4.8)]:
        fg.cel_ellipse(nx, ny, nr, nr * 0.82, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.8)
    # Leather pouch
    fg.cel_round_rect(15, 21, 49, 55, 14.0, fill=P.LEATHER, shade=P.LEATHER_DARK, hi=P.LEATHER_HI, stroke=2.4)
    fg.stroke_polyline([(22, 23), (42, 23)], color=P.GOLD, width=2.8)
    fg.cel_ellipse(35, 42, 6.0, 5.0, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.8)
    fg.cel_poly(star_polygon(48, 12, 4, 6.0, 1.8), fill=P.WHITE, stroke=1.1)
    _save_icon(c, fg, icons_dir / "bolsa_pepitas.png")

    # 16. c4_siglo_xix.png (EVOLVED — Epic Halo!)
    c, fg = _new_icon(evolved=True)
    for dy in (20, 30, 40):
        fg.cel_round_rect(13, dy, 51, dy + 9, 3.5, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.0)
    # Leather straps + gold pocket-watch timer mounted in center!
    fg.cel_round_rect(19, 18, 24, 51, 1.5, fill=P.LEATHER_DARK, stroke=1.6)
    fg.cel_round_rect(40, 18, 45, 51, 1.5, fill=P.LEATHER_DARK, stroke=1.6)
    fg.cel_ellipse(32, 34, 10.5, 10.5, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.0)
    fg.cel_ellipse(32, 34, 7.2, 7.2, fill=P.PARCHMENT_HI, stroke=1.4)
    fg.stroke_polyline([(32, 34), (32, 29)], color=P.INK, width=1.8)
    fg.stroke_polyline([(32, 34), (36, 35)], color=P.CRIMSON, width=1.8)
    _save_icon(c, fg, icons_dir / "c4_siglo_xix.png", outline=1.2)

    # 17. coctel_molotov.png (EVOLVED — Epic Halo!)
    c, fg = _new_icon(evolved=True)
    # Roaring rag fire erupting from bottle neck!
    fg.cel_poly([(28, 22), (24, 8), (35, 4), (48, 9), (44, 23)], fill=P.FIRE_ORANGE, shade=P.FIRE_RED, hi=P.FIRE_YELLOW, stroke=2.0)
    fg.cel_ellipse(36, 14, 4.5, 6.0, fill=P.FIRE_WHITE, outline=None, stroke=0)
    # Tilted glowing bottle
    fg.cel_capsule(19, 49, 35, 22, 10.5, fill=P.FIRE_ORANGE, shade=P.CRIMSON, hi=P.FIRE_YELLOW, stroke=2.4)
    fg.cel_capsule(32, 26, 38, 17, 4.5, fill=P.GOLD_HI, shade=P.GOLD, stroke=2.0)
    _save_icon(c, fg, icons_dir / "coctel_molotov.png", outline=1.2)

    # 18. herradura_magnetica.png (EVOLVED — Epic Halo!)
    c, fg = _new_icon(evolved=True)
    pts_outer, pts_inner = [], []
    for deg in range(-30, 211, 12):
        rad = math.radians(deg)
        pts_outer.append((32 + math.cos(rad) * 18, 32 + math.sin(rad) * 19))
        pts_inner.append((32 + math.cos(rad) * 10, 32 + math.sin(rad) * 11))
    fg.cel_poly(pts_outer + list(reversed(pts_inner)), fill=P.GOLD, shade=P.CRIMSON, hi=P.GOLD_HI, stroke=2.4)
    fg.cel_round_rect(15, 17, 24, 24, 2.0, fill=P.TURQUOISE_HI, shade=P.TURQUOISE, stroke=1.8)
    fg.cel_round_rect(40, 17, 49, 24, 2.0, fill=P.TURQUOISE_HI, shade=P.TURQUOISE, stroke=1.8)
    # Electric lightning arcs
    fg.stroke_polyline([(22, 16), (28, 9), (33, 16), (39, 8), (43, 16)], color=P.TURQUOISE_HI, width=2.4)
    _save_icon(c, fg, icons_dir / "herradura_magnetica.png", outline=1.2)

    # 19. cactus_gatling.png (EVOLVED — Epic Halo!)
    c, fg = _new_icon(evolved=True)
    # Reinforced iron pot + ferocious armored cactus + multi-barrel brass Gatling snout!
    fg.cel_poly([(17, 41), (45, 41), (42, 55), (20, 55)], fill=P.IRON, shade=P.IRON_DARK, hi=P.IRON_HI, stroke=2.2)
    fg.cel_round_rect(18, 15, 43, 42, 10.0, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.2)
    # Red outlaw headband + angry eyes
    fg.cel_round_rect(18, 20, 43, 25, 2.0, fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=1.6)
    fg.cel_ellipse(27, 27, 2.2, 2.0, fill=P.FIRE_YELLOW, stroke=1.0)
    fg.cel_ellipse(36, 27, 2.2, 2.0, fill=P.FIRE_YELLOW, stroke=1.0)
    # Brass Gatling rotary barrels pointing right!
    for by in (31, 35, 39):
        fg.cel_capsule(35, by, 56, by, 2.0, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.5)
    fg.cel_round_rect(49, 29, 53, 41, 1.5, fill=P.IRON_HI, shade=P.IRON_DARK, stroke=1.5)
    _save_icon(c, fg, icons_dir / "cactus_gatling.png", outline=1.2)


# ---------------------------------------------------------------------------
# 2. All 20 Projectiles, Hazards & Pickups (assets/images/weapons/projectiles/)
# ---------------------------------------------------------------------------


def generate_all_projectiles_and_pickups(proj_dir: Path) -> None:
    # 1. bullet.png (32x32 RGBA — pointing +X right)
    c = CartoonCanvas(32, 32, scale=4)
    fg = c.new_layer()
    fg.cel_poly([(3, 16), (14, 12), (14, 20)], fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, outline=None, stroke=0)
    fg.cel_round_rect(10, 11.5, 21, 20.5, 2.0, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.8)
    fg.cel_poly([(20, 11.5), (29, 16), (20, 20.5)], fill=P.BRONZE_HI, shade=P.BRONZE, hi=P.WHITE, stroke=1.8)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), proj_dir / "bullet.png")

    # 2. sniper_bullet.png (48x24 RGBA — high-caliber piercing round pointing +X)
    c = CartoonCanvas(48, 24, scale=4)
    fg = c.new_layer()
    fg.cel_poly([(2, 12), (18, 7), (18, 17)], fill=P.TURQUOISE_HI, shade=P.FIRE_YELLOW, outline=None, stroke=0)
    fg.cel_round_rect(14, 8.5, 31, 15.5, 2.0, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.6)
    fg.cel_poly([(30, 8.5), (45, 12), (30, 15.5)], fill=P.CRIMSON_HI, shade=P.GOLD_DARK, hi=P.WHITE, stroke=1.6)
    # Sonic Mach ring
    fg.cel_ellipse(28, 12, 3.0, 9.0, fill=P.TRANSPARENT, outline=P.WHITE, stroke=1.5)
    c.composite(fg, outline_1x=1.2)
    save_png(c.finalize(), proj_dir / "sniper_bullet.png")

    # 3. lasso_ring.png (128x128 RGBA — orbital braided rope ring with transparent interior!)
    c = CartoonCanvas(128, 128, scale=4)
    fg = c.new_layer()
    cx, cy, r_lasso = 64.0, 64.0, 48.0
    # Motion spin streaks
    for start_deg in (20, 140, 260):
        arc_pts = [
            (cx + math.cos(math.radians(d)) * 56, cy + math.sin(math.radians(d)) * 56)
            for d in range(start_deg, start_deg + 48, 8)
        ]
        fg.stroke_polyline(arc_pts, color=with_alpha(P.TURQUOISE_HI, 185), width=2.4)
    # Braided rope segments around full circle
    seg_count = 28
    for i in range(seg_count):
        a0 = (2.0 * math.pi * i) / seg_count
        a1 = (2.0 * math.pi * (i + 0.85)) / seg_count
        fg.cel_capsule(
            cx + math.cos(a0) * r_lasso,
            cy + math.sin(a0) * r_lasso,
            cx + math.cos(a1) * r_lasso,
            cy + math.sin(a1) * r_lasso,
            4.2,
            fill=P.SAND_MID if i % 2 == 0 else P.SAND_LIGHT,
            shade=P.LEATHER,
            hi=P.SAND_HI,
            stroke=2.0,
        )
    # Slipknot loop on right side
    fg.cel_round_rect(cx + r_lasso - 6, cy - 8, cx + r_lasso + 7, cy + 8, 4.0, fill=P.SAND_LIGHT, shade=P.LEATHER, stroke=2.4)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), proj_dir / "lasso_ring.png")

    # 4. dynamite.png (48x48 RGBA)
    c = CartoonCanvas(48, 48, scale=4)
    fg = c.new_layer()
    fg.cel_capsule(12, 36, 32, 16, 5.2, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.0)
    fg.cel_capsule(17, 27, 25, 33, 1.8, fill=P.IRON_DARK, stroke=1.4)
    fg.stroke_polyline([(32, 16), (37, 10)], color=P.SAND_HI, width=2.0)
    fg.cel_poly(star_polygon(39, 9, 6, 7.0, 2.8, 12), fill=P.FIRE_YELLOW, shade=P.FIRE_ORANGE, stroke=1.3)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), proj_dir / "dynamite.png")

    # 5. c4_pack.png (48x48 RGBA)
    c = CartoonCanvas(48, 48, scale=4)
    fg = c.new_layer()
    fg.cel_round_rect(9, 14, 39, 36, 5.0, fill=P.CRIMSON, shade=P.CRIMSON_DARK, hi=P.CRIMSON_HI, stroke=2.0)
    fg.cel_round_rect(14, 13, 18, 37, 1.2, fill=P.LEATHER_DARK, stroke=1.4)
    fg.cel_round_rect(30, 13, 34, 37, 1.2, fill=P.LEATHER_DARK, stroke=1.4)
    fg.cel_ellipse(24, 25, 7.5, 7.5, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.PARCHMENT_HI, stroke=1.8)
    fg.cel_poly(star_polygon(24, 9, 5, 5.5, 2.2), fill=P.FIRE_YELLOW, shade=P.CRIMSON_HI, stroke=1.2)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), proj_dir / "c4_pack.png")

    # 6. explosion_sheet.png (384x96 RGBA = 4 frames of 96x96!)
    exp_sheet = Image.new("RGBA", (384, 96), P.TRANSPARENT)
    for f in range(4):
        ec = CartoonCanvas(96, 96, scale=4)
        efg = ec.new_layer()
        if f == 0:
            efg.cel_poly(star_polygon(48, 48, 10, 34, 15, 8), fill=P.FIRE_ORANGE, shade=P.FIRE_RED, stroke=2.2)
            efg.cel_poly(star_polygon(48, 48, 8, 22, 10, 28), fill=P.FIRE_WHITE, shade=P.FIRE_YELLOW, stroke=1.6)
        elif f == 1:
            for bx, by, br in [(32, 42, 18), (64, 42, 18), (48, 28, 20), (36, 62, 17), (60, 62, 17), (48, 48, 24)]:
                efg.cel_ellipse(bx, by, br, br, fill=P.FIRE_ORANGE, shade=P.FIRE_RED, hi=P.FIRE_YELLOW, stroke=2.2)
            efg.cel_poly(star_polygon(48, 48, 9, 20, 11, 12), fill=P.FIRE_YELLOW, hi=P.FIRE_WHITE, outline=None, stroke=0)
        elif f == 2:
            for bx, by, br in [(24, 34, 16), (72, 34, 16), (48, 20, 15), (26, 66, 16), (70, 66, 16), (48, 72, 14)]:
                efg.cel_ellipse(bx, by, br, br, fill=P.IRON, shade=P.IRON_DARK, hi=P.FIRE_ORANGE, stroke=2.0)
            efg.cel_ellipse(48, 48, 16, 16, fill=P.FIRE_RED, hi=P.FIRE_YELLOW, stroke=1.8)
        else:
            for bx, by, br in [(20, 26, 11), (76, 28, 10), (22, 70, 10), (74, 72, 11), (48, 16, 9)]:
                efg.cel_ellipse(bx, by, br, br, fill=with_alpha(P.IRON, 195), shade=with_alpha(P.IRON_DARK, 195), stroke=1.6)
            for sx, sy in [(36, 42), (62, 50), (46, 64)]:
                efg.cel_ellipse(sx, sy, 2.5, 2.5, fill=P.FIRE_YELLOW, stroke=1.0)
        ec.composite(efg, outline_1x=1.4)
        exp_sheet.paste(ec.finalize(), (f * 96, 0))
    save_png(exp_sheet, proj_dir / "explosion_sheet.png")

    # 7. tequila_bottle.png (48x48 RGBA)
    c = CartoonCanvas(48, 48, scale=4)
    fg = c.new_layer()
    fg.cel_capsule(14, 34, 29, 19, 8.5, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.0)
    fg.cel_capsule(28, 20, 36, 12, 3.6, fill=P.GOLD_HI, shade=P.GOLD, stroke=1.8)
    fg.cel_ellipse(37, 11, 3.0, 3.0, fill=P.CRIMSON, stroke=1.5)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), proj_dir / "tequila_bottle.png")

    # 8. molotov_bottle.png (48x48 RGBA)
    c = CartoonCanvas(48, 48, scale=4)
    fg = c.new_layer()
    fg.cel_poly([(29, 17), (32, 5), (43, 6), (41, 18)], fill=P.FIRE_ORANGE, shade=P.FIRE_RED, hi=P.FIRE_YELLOW, stroke=1.8)
    fg.cel_capsule(13, 35, 28, 20, 8.5, fill=P.FIRE_ORANGE, shade=P.CRIMSON, hi=P.FIRE_YELLOW, stroke=2.0)
    fg.cel_capsule(27, 21, 34, 14, 3.6, fill=P.GOLD_HI, stroke=1.8)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), proj_dir / "molotov_bottle.png")

    # 9. fire_puddle_sheet.png (256x64 RGBA = 4 frames of 64x64!)
    fire_sheet = Image.new("RGBA", (256, 64), P.TRANSPARENT)
    for f in range(4):
        fc = CartoonCanvas(64, 64, scale=4)
        ffg = fc.new_layer()
        # Scorched glowing base pool
        ffg.cel_ellipse(32, 46, 25, 11, fill=with_alpha(P.CRIMSON_DARK, 215), outline=P.INK, stroke=2.0)
        ffg.cel_ellipse(32, 45, 20, 8, fill=P.FIRE_RED, hi=P.FIRE_ORANGE, outline=None, stroke=0)
        # Dancing cartoon flame tongues shifting per frame!
        tongues = [
            (16, 44, 11 + (f % 2) * 4),
            (26, 46, 18 + ((f + 1) % 3) * 3),
            (36, 45, 20 + (f % 3) * 3),
            (47, 44, 12 + ((f + 2) % 2) * 4),
        ]
        for tx, ty, th in tongues:
            sway = math.sin((f + tx) * math.pi / 2.0) * 3.0
            poly = [(tx - 6.5, ty), (tx + sway, ty - th), (tx + 6.5, ty)]
            ffg.cel_poly(poly, fill=P.FIRE_ORANGE, shade=P.FIRE_RED, hi=P.FIRE_YELLOW, stroke=1.8)
            inner = [(tx - 3.0, ty - 1), (tx + sway * 0.6, ty - th * 0.58), (tx + 3.0, ty - 1)]
            ffg.cel_poly(inner, fill=P.FIRE_YELLOW, hi=P.FIRE_WHITE, outline=None, stroke=0)
        fc.composite(ffg, outline_1x=1.2)
        fire_sheet.paste(fc.finalize(), (f * 64, 0))
    save_png(fire_sheet, proj_dir / "fire_puddle_sheet.png")

    # 10. horseshoe.png (48x48 RGBA)
    c = CartoonCanvas(48, 48, scale=4)
    fg = c.new_layer()
    pts_o, pts_i = [], []
    for deg in range(-35, 216, 15):
        rad = math.radians(deg)
        pts_o.append((24 + math.cos(rad) * 16, 25 + math.sin(rad) * 16))
        pts_i.append((24 + math.cos(rad) * 9, 25 + math.sin(rad) * 9))
    fg.cel_poly(pts_o + list(reversed(pts_i)), fill=P.STEEL_HI, shade=P.STEEL, hi=P.WHITE, stroke=2.0)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), proj_dir / "horseshoe.png")

    # 11. magnet_horseshoe.png (48x48 RGBA)
    c = CartoonCanvas(48, 48, scale=4)
    fg = c.new_layer()
    pts_o, pts_i = [], []
    for deg in range(-35, 216, 15):
        rad = math.radians(deg)
        pts_o.append((24 + math.cos(rad) * 16, 26 + math.sin(rad) * 16))
        pts_i.append((24 + math.cos(rad) * 9, 26 + math.sin(rad) * 9))
    fg.cel_poly(pts_o + list(reversed(pts_i)), fill=P.GOLD, shade=P.CRIMSON, hi=P.GOLD_HI, stroke=2.0)
    fg.stroke_polyline([(14, 12), (21, 6), (26, 13), (33, 7)], color=P.TURQUOISE_HI, width=2.2)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), proj_dir / "magnet_horseshoe.png")

    # 12. cactus_turret.png (64x64 RGBA)
    c = CartoonCanvas(64, 64, scale=4)
    c.ground_shadow(32, 56, 16, 5.0, alpha=95)
    fg = c.new_layer()
    fg.cel_poly([(18, 40), (46, 40), (42, 55), (22, 55)], fill=P.MESA_LIGHT, shade=P.MESA_MID, hi=P.MESA_HI, stroke=2.2)
    fg.cel_round_rect(15, 36, 49, 42, 3.0, fill=P.MESA_HI, shade=P.MESA_LIGHT, stroke=2.0)
    fg.cel_round_rect(20, 14, 44, 38, 11.0, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.2)
    fg.cel_capsule(12, 26, 20, 29, 3.8, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=1.8)
    fg.cel_capsule(44, 29, 52, 26, 3.8, fill=P.CACTUS, shade=P.CACTUS_DARK, stroke=1.8)
    fg.cel_ellipse(28, 25, 2.2, 2.2, fill=P.INK, stroke=0.8)
    fg.cel_ellipse(36, 25, 2.2, 2.2, fill=P.INK, stroke=0.8)
    fg.cel_ellipse(32, 11, 5.0, 3.2, fill=P.CRIMSON, hi=P.GOLD_HI, stroke=1.6)
    c.composite(fg, outline_1x=1.6)
    save_png(c.finalize(), proj_dir / "cactus_turret.png")

    # 13. cactus_gatling.png (64x64 RGBA — deployed evolved Gatling turret)
    c = CartoonCanvas(64, 64, scale=4)
    c.ground_shadow(32, 56, 18, 5.5, alpha=100)
    fg = c.new_layer()
    fg.cel_poly([(16, 40), (48, 40), (44, 55), (20, 55)], fill=P.IRON, shade=P.IRON_DARK, hi=P.IRON_HI, stroke=2.2)
    fg.cel_round_rect(14, 36, 50, 42, 3.0, fill=P.GOLD, shade=P.GOLD_DARK, stroke=2.0)
    fg.cel_round_rect(18, 13, 45, 38, 11.0, fill=P.CACTUS, shade=P.CACTUS_DARK, hi=P.CACTUS_HI, stroke=2.2)
    fg.cel_round_rect(18, 18, 45, 23, 2.0, fill=P.CRIMSON, shade=P.CRIMSON_DARK, stroke=1.6)
    fg.cel_ellipse(28, 26, 2.2, 2.0, fill=P.FIRE_YELLOW, stroke=1.0)
    fg.cel_ellipse(37, 26, 2.2, 2.0, fill=P.FIRE_YELLOW, stroke=1.0)
    for by in (29, 33, 37):
        fg.cel_capsule(36, by, 58, by, 1.9, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.5)
    c.composite(fg, outline_1x=1.6)
    save_png(c.finalize(), proj_dir / "cactus_gatling.png")

    # 14. cactus_spine.png (32x32 RGBA — pointing +X right)
    c = CartoonCanvas(32, 32, scale=4)
    fg = c.new_layer()
    fg.cel_poly([(4, 16), (11, 11.5), (28, 16), (11, 20.5)], fill=P.BONE_HI, shade=P.VENOM, hi=P.WHITE, stroke=1.8)
    c.composite(fg, outline_1x=1.2)
    save_png(c.finalize(), proj_dir / "cactus_spine.png")

    # 15. venom_snake.png (48x48 RGBA — allied rattlesnake)
    c = CartoonCanvas(48, 48, scale=4)
    c.ground_shadow(24, 40, 15, 4.5, alpha=85)
    fg = c.new_layer()
    # Rattle tail on left + S-curved green body + fanged head on right!
    fg.cel_capsule(7, 30, 11, 22, 2.6, fill=P.GOLD, shade=P.GOLD_DARK, stroke=1.6)
    snake_pts = [(11, 31), (18, 36), (25, 26), (31, 33), (36, 22)]
    for i in range(len(snake_pts) - 1):
        fg.cel_capsule(*snake_pts[i], *snake_pts[i + 1], 4.0, fill=P.CACTUS_HI, shade=P.CACTUS_DARK, hi=P.VENOM_HI, stroke=1.9)
    fg.cel_ellipse(38, 20, 5.8, 4.5, fill=P.VENOM, shade=P.CACTUS_DARK, hi=P.VENOM_HI, stroke=2.0)
    fg.cel_ellipse(39, 18.5, 1.5, 1.5, fill=P.FIRE_YELLOW, stroke=0.9)
    fg.stroke_polyline([(43, 21), (46, 20)], color=P.CRIMSON, width=1.4)
    fg.stroke_polyline([(43, 21), (46, 22.5)], color=P.CRIMSON, width=1.4)
    c.composite(fg, outline_1x=1.4)
    save_png(c.finalize(), proj_dir / "venom_snake.png")

    # 16..18. Sheriff Star XP Pickups (32x32 RGBA: bronze, silver, gold)
    star_specs: list[tuple[str, int, RGBA, RGBA, RGBA]] = [
        ("xp_star_bronze.png", 5, P.BRONZE, P.BRONZE_DARK, P.BRONZE_HI),
        ("xp_star_silver.png", 6, P.STEEL_HI, P.STEEL, P.TURQUOISE_HI),
        ("xp_star_gold.png", 6, P.GOLD, P.GOLD_DARK, P.GOLD_HI),
    ]
    for fname, pts_n, fill_c, shade_c, hi_c in star_specs:
        c = CartoonCanvas(32, 32, scale=4)
        fg = c.new_layer()
        fg.draw_sheriff_star(16, 16, r_outer=11.5, r_inner=5.5, points=pts_n, fill=fill_c, shade=shade_c, hi=hi_c, stroke=1.8, ball_tips=True)
        c.composite(fg, outline_1x=1.0)
        save_png(c.finalize(), proj_dir / fname)

    # 19. gold_coin_pickup.png (32x32 RGBA)
    generate_icon_gold_coin(proj_dir / "gold_coin_pickup.png", size=32)

    # 20. boss_chest.png (64x64 RGBA — Western Stagecoach Boss Strongbox)
    c = CartoonCanvas(64, 64, scale=4)
    c.ground_shadow(32, 56, 23, 6.0, alpha=105)
    # Golden rays glowing behind chest (drawn on base canvas so silhouette ink wraps the chest!)
    c.cel_poly(star_polygon(32, 33, 10, 29, 17, 12), fill=with_alpha(P.GOLD, 165), hi=with_alpha(P.GOLD_HI, 210), outline=P.INK, stroke=1.2)
    fg = c.new_layer()
    # Strongbox body + domed oak lid
    fg.cel_round_rect(12, 28, 52, 53, 4.0, fill=P.WOOD_MID, shade=P.WOOD_DARK, hi=P.WOOD_LIGHT, stroke=2.4)
    fg.cel_round_rect(11, 16, 53, 31, 8.0, fill=P.WOOD_LIGHT, shade=P.WOOD_MID, hi=P.WOOD_HI, stroke=2.4)
    # Glowing gold seam between lid & base!
    fg.stroke_polyline([(13, 30), (51, 30)], color=P.GOLD_HI, width=2.4)
    # Forged iron straps + golden Sheriff-star lock plate
    for sx in (18, 46):
        fg.cel_round_rect(sx - 2.5, 16, sx + 2.5, 53, 1.2, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=1.8)
    fg.cel_round_rect(27, 26, 37, 38, 3.0, fill=P.GOLD, shade=P.GOLD_DARK, hi=P.GOLD_HI, stroke=2.0)
    fg.draw_sheriff_star(32, 32, r_outer=4.0, r_inner=1.8, points=5, ball_tips=False, stroke=1.0)
    c.composite(fg, outline_1x=1.6)
    save_png(c.finalize(), proj_dir / "boss_chest.png")
