#!/usr/bin/env python3
"""Core Cartoon 2D Wild West rendering engine (4x supersampled cel-shading + #1A0F0A ink).

Provides:
- Official High Noon Chaos color palette (`P`).
- Clipped two-tone cel-shaded primitives (ellipses, polygons, rounded rects, capsules, stars).
- Euclidean Porter-Duff outer silhouette ink contouring (`#1A0F0A`).
- Clean 4x -> 1x LANCZOS downsampling with strict `(0, 0, 0, 0)` transparent pixel normalization.
- Seamless wrap helpers for world tiles and parallax layers.
"""

from __future__ import annotations

import math
import os
from pathlib import Path
from typing import Iterable, Sequence

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

RGBA = tuple[int, int, int, int]
Point = tuple[float, float]


class P:
    """Wild West Cartoon 2D Master Color Palette."""

    TRANSPARENT: RGBA = (0, 0, 0, 0)
    INK: RGBA = (26, 15, 10, 255)  # Mandatory #1A0F0A thick contour
    INK_SHADOW: RGBA = (26, 15, 10, 95)  # Soft ground shadow under sprites
    INK_HARD_SHADOW: RGBA = (26, 15, 10, 185)

    # Desert Sand & Canyon Rock
    SAND_HI: RGBA = (252, 232, 179, 255)
    SAND_LIGHT: RGBA = (242, 204, 131, 255)
    SAND_MID: RGBA = (224, 165, 81, 255)
    SAND_DARK: RGBA = (191, 125, 48, 255)
    SAND_CRACK: RGBA = (158, 96, 34, 255)

    MESA_HI: RGBA = (242, 138, 75, 255)
    MESA_LIGHT: RGBA = (214, 96, 51, 255)
    MESA_MID: RGBA = (176, 65, 35, 255)
    MESA_DARK: RGBA = (125, 40, 26, 255)
    MESA_DISTANT: RGBA = (148, 72, 68, 255)

    # Weathered Saloon Wood & Leather
    WOOD_HI: RGBA = (209, 140, 82, 255)
    WOOD_LIGHT: RGBA = (169, 101, 52, 255)
    WOOD_MID: RGBA = (122, 68, 33, 255)
    WOOD_DARK: RGBA = (78, 42, 20, 255)
    WOOD_DEEP: RGBA = (51, 26, 12, 255)

    LEATHER_HI: RGBA = (186, 115, 63, 255)
    LEATHER: RGBA = (138, 77, 36, 255)
    LEATHER_DARK: RGBA = (92, 48, 20, 255)

    # Parchment & Ivory
    PARCHMENT_HI: RGBA = (255, 250, 232, 255)
    PARCHMENT: RGBA = (255, 243, 214, 255)
    PARCHMENT_MID: RGBA = (238, 211, 155, 255)
    PARCHMENT_DARK: RGBA = (204, 168, 104, 255)

    BONE_HI: RGBA = (255, 253, 245, 255)
    BONE: RGBA = (245, 234, 208, 255)
    BONE_DARK: RGBA = (199, 179, 139, 255)

    # Metals: Gold, Bronze, Silver/Steel, Cast Iron
    GOLD_HI: RGBA = (255, 246, 179, 255)
    GOLD: RGBA = (255, 201, 51, 255)
    GOLD_DARK: RGBA = (209, 132, 19, 255)
    GOLD_DEEP: RGBA = (150, 86, 10, 255)

    BRONZE_HI: RGBA = (245, 189, 132, 255)
    BRONZE: RGBA = (205, 127, 50, 255)
    BRONZE_DARK: RGBA = (143, 78, 24, 255)

    STEEL_HI: RGBA = (237, 245, 252, 255)
    STEEL: RGBA = (166, 182, 199, 255)
    STEEL_DARK: RGBA = (102, 117, 135, 255)

    IRON_HI: RGBA = (135, 148, 163, 255)
    IRON: RGBA = (82, 91, 102, 255)
    IRON_DARK: RGBA = (47, 53, 61, 255)

    # Vibrant Accents: Crimson, Turquoise, Cactus Green, Violet, Denim, Poncho
    CRIMSON_HI: RGBA = (255, 122, 102, 255)
    CRIMSON: RGBA = (214, 56, 38, 255)
    CRIMSON_DARK: RGBA = (143, 24, 16, 255)

    TURQUOISE_HI: RGBA = (148, 240, 250, 255)
    TURQUOISE: RGBA = (57, 169, 184, 255)
    TURQUOISE_DARK: RGBA = (29, 109, 125, 255)

    CACTUS_HI: RGBA = (122, 227, 132, 255)
    CACTUS: RGBA = (61, 163, 77, 255)
    CACTUS_DARK: RGBA = (34, 105, 46, 255)

    PONCHO_HI: RGBA = (152, 186, 102, 255)
    PONCHO: RGBA = (99, 128, 58, 255)
    PONCHO_DARK: RGBA = (62, 84, 34, 255)

    DENIM_HI: RGBA = (112, 181, 242, 255)
    DENIM: RGBA = (52, 120, 184, 255)
    DENIM_DARK: RGBA = (31, 77, 128, 255)

    ROYAL_BLUE_HI: RGBA = (110, 152, 255, 255)
    ROYAL_BLUE: RGBA = (43, 88, 209, 255)
    ROYAL_BLUE_DARK: RGBA = (22, 49, 135, 255)

    VIOLET_HI: RGBA = (212, 158, 255, 255)
    VIOLET: RGBA = (140, 56, 232, 255)
    VIOLET_DARK: RGBA = (85, 23, 158, 255)

    # Skin Tones
    SKIN_HI: RGBA = (255, 214, 181, 255)
    SKIN: RGBA = (237, 176, 130, 255)
    SKIN_DARK: RGBA = (194, 126, 81, 255)

    SKIN_DEEP_HI: RGBA = (173, 118, 83, 255)
    SKIN_DEEP: RGBA = (130, 82, 54, 255)
    SKIN_DEEP_DARK: RGBA = (87, 50, 30, 255)

    # FX: Fire, Venom, Smoke, White
    FIRE_WHITE: RGBA = (255, 252, 214, 255)
    FIRE_YELLOW: RGBA = (255, 224, 66, 255)
    FIRE_ORANGE: RGBA = (255, 125, 31, 255)
    FIRE_RED: RGBA = (219, 42, 22, 255)

    VENOM_HI: RGBA = (204, 255, 173, 255)
    VENOM: RGBA = (92, 255, 59, 255)
    VENOM_DARK: RGBA = (36, 166, 22, 255)

    WHITE: RGBA = (255, 255, 255, 255)
    SPECULAR: RGBA = (255, 255, 255, 215)


def with_alpha(color: RGBA, alpha: int) -> RGBA:
    return (color[0], color[1], color[2], max(0, min(255, alpha)))


def lerp_color(a: RGBA, b: RGBA, t: float) -> RGBA:
    t = max(0.0, min(1.0, t))
    return (
        int(round(a[0] + (b[0] - a[0]) * t)),
        int(round(a[1] + (b[1] - a[1]) * t)),
        int(round(a[2] + (b[2] - a[2]) * t)),
        int(round(a[3] + (b[3] - a[3]) * t)),
    )


def load_western_font(
    size_px: int,
    *,
    serif: bool = True,
    condensed: bool = False,
) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    """Load a bold Western-friendly display font with cross-platform fallback."""
    candidates: list[str] = []
    win_fonts = Path(os.environ.get("WINDIR", r"C:\Windows")) / "Fonts"
    if condensed:
        candidates.extend(
            [
                str(win_fonts / "impact.ttf"),
                str(win_fonts / "bahnschrift.ttf"),
                str(win_fonts / "arialbd.ttf"),
            ]
        )
    elif serif:
        candidates.extend(
            [
                str(win_fonts / "georgiab.ttf"),
                str(win_fonts / "cambriab.ttf"),
                str(win_fonts / "courbd.ttf"),
                str(win_fonts / "arialbd.ttf"),
            ]
        )
    else:
        candidates.extend(
            [
                str(win_fonts / "trebucbd.ttf"),
                str(win_fonts / "arialbd.ttf"),
                str(win_fonts / "verdanab.ttf"),
            ]
        )

    # Linux / macOS common paths
    candidates.extend(
        [
            "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
            "/System/Library/Fonts/Supplemental/Georgia Bold.ttf",
            "/System/Library/Fonts/Supplemental/Impact.ttf",
        ]
    )

    for path in candidates:
        if os.path.isfile(path):
            try:
                return ImageFont.truetype(path, size=size_px)
            except OSError:
                continue

    try:
        return ImageFont.load_default(size=size_px)
    except TypeError:
        return ImageFont.load_default()


def apply_silhouette_ink(
    layer: Image.Image,
    radius_px: int,
    ink_color: RGBA = P.INK,
) -> Image.Image:
    """Apply an exact Euclidean Porter-Duff outer ink contour around `layer`."""
    if radius_px <= 0:
        return layer.copy()

    w, h = layer.size
    alpha = layer.getchannel("A")
    dilated = alpha.copy()

    rings = (
        [radius_px]
        if radius_px <= 3
        else [max(1, radius_px // 3), max(2, (radius_px * 2) // 3), radius_px]
    )
    for r in rings:
        steps = max(12, int(round(2.0 * math.pi * r)))
        for idx in range(steps):
            ang = (2.0 * math.pi * idx) / steps
            dx = int(round(math.cos(ang) * r))
            dy = int(round(math.sin(ang) * r))
            if dx == 0 and dy == 0:
                continue
            shifted = Image.new("L", (w, h), 0)
            shifted.paste(alpha, (dx, dy))
            dilated = ImageChops.lighter(dilated, shifted)

    ink_layer = Image.new("RGBA", (w, h), (ink_color[0], ink_color[1], ink_color[2], 0))
    ink_layer.putalpha(dilated)
    combined = Image.alpha_composite(ink_layer, layer)
    return normalize_transparent_zero(combined)


def normalize_transparent_zero(img: Image.Image) -> Image.Image:
    """Guarantee every pixel with alpha == 0 is strictly `(0, 0, 0, 0)`."""
    rgba = img.convert("RGBA")
    alpha = rgba.getchannel("A")
    nonzero_mask = alpha.point(lambda a: 255 if a > 0 else 0)
    clean_bg = Image.new("RGBA", rgba.size, P.TRANSPARENT)
    return Image.composite(rgba, clean_bg, nonzero_mask)


def downscale_supersampled(
    hi_img: Image.Image,
    target_w: int,
    target_h: int,
) -> Image.Image:
    """4x LANCZOS anti-aliased downsample + clean transparent alpha zeroing."""
    resized = hi_img.resize((target_w, target_h), Image.Resampling.LANCZOS)
    return normalize_transparent_zero(resized)


def save_png(img: Image.Image, path: Path) -> None:
    """Ensure parent directory exists and write an optimized RGBA PNG."""
    path.parent.mkdir(parents=True, exist_ok=True)
    clean = normalize_transparent_zero(img)
    clean.save(path, format="PNG", optimize=True)


def star_polygon(
    cx: float,
    cy: float,
    points: int,
    r_outer: float,
    r_inner: float,
    rotation_deg: float = -90.0,
) -> list[Point]:
    verts: list[Point] = []
    total = points * 2
    base_rad = math.radians(rotation_deg)
    for i in range(total):
        r = r_outer if i % 2 == 0 else r_inner
        ang = base_rad + (math.pi * i) / points
        verts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    return verts


def regular_polygon(
    cx: float,
    cy: float,
    sides: int,
    radius: float,
    rotation_deg: float = -90.0,
) -> list[Point]:
    verts: list[Point] = []
    base_rad = math.radians(rotation_deg)
    for i in range(sides):
        ang = base_rad + (2.0 * math.pi * i) / sides
        verts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r) if False else (cx + math.cos(ang) * radius, cy + math.sin(ang) * radius))
    return verts


class CartoonCanvas:
    """4x supersampled vector-style Cartoon 2D canvas in logical 1x coordinates."""

    def __init__(
        self,
        width: int,
        height: int,
        scale: int = 4,
        bg: RGBA = P.TRANSPARENT,
    ) -> None:
        self.width = width
        self.height = height
        self.scale = scale
        self.w4 = width * scale
        self.h4 = height * scale
        self.image = Image.new("RGBA", (self.w4, self.h4), bg)
        self.draw = ImageDraw.Draw(self.image, "RGBA")

    def s(self, val: float) -> int:
        return int(round(val * self.scale))

    def sp(self, pt: Point) -> tuple[int, int]:
        return (int(round(pt[0] * self.scale)), int(round(pt[1] * self.scale)))

    def spts(self, pts: Iterable[Point]) -> list[tuple[int, int]]:
        return [self.sp(p) for p in pts]

    def new_layer(self) -> "CartoonCanvas":
        return CartoonCanvas(self.width, self.height, scale=self.scale)

    def composite(self, other: "CartoonCanvas", outline_1x: float = 0.0) -> None:
        src = other.image
        if outline_1x > 0:
            src = apply_silhouette_ink(src, max(1, self.s(outline_1x)))
        self.image.alpha_composite(src)
        self.draw = ImageDraw.Draw(self.image, "RGBA")

    def ground_shadow(self, cx: float, cy: float, rx: float, ry: float, alpha: int = 92) -> None:
        x0, y0 = self.s(cx - rx), self.s(cy - ry)
        x1, y1 = self.s(cx + rx), self.s(cy + ry)
        self.draw.ellipse([x0, y0, x1, y1], fill=with_alpha(P.INK, alpha))

    def stroke_polyline(
        self,
        pts: Sequence[Point],
        color: RGBA = P.INK,
        width: float = 2.2,
        closed: bool = False,
    ) -> None:
        s_pts = self.spts(pts)
        if len(s_pts) < 2:
            return
        w_px = max(1, self.s(width))
        if closed:
            s_pts = [*s_pts, s_pts[0]]
        self.draw.line(s_pts, fill=color, width=w_px, joint="curve")
        r = w_px // 2
        if r >= 1:
            for x, y in s_pts:
                self.draw.ellipse([x - r, y - r, x + r, y + r], fill=color)

    def cel_ellipse(
        self,
        cx: float,
        cy: float,
        rx: float,
        ry: float,
        fill: RGBA,
        shade: RGBA | None = None,
        hi: RGBA | None = None,
        outline: RGBA | None = P.INK,
        stroke: float = 2.2,
    ) -> None:
        bx0 = max(0, self.s(cx - rx - stroke - 2))
        by0 = max(0, self.s(cy - ry - stroke - 2))
        bx1 = min(self.w4, self.s(cx + rx + stroke + 2))
        by1 = min(self.h4, self.s(cy + ry + stroke + 2))
        bw, bh = bx1 - bx0, by1 - by0
        if bw <= 1 or bh <= 1:
            return

        ex0, ey0 = self.s(cx - rx) - bx0, self.s(cy - ry) - by0
        ex1, ey1 = self.s(cx + rx) - bx0, self.s(cy + ry) - by0

        mask = Image.new("L", (bw, bh), 0)
        ImageDraw.Draw(mask).ellipse([ex0, ey0, ex1, ey1], fill=255)

        sub = Image.new("RGBA", (bw, bh), P.TRANSPARENT)
        sd = ImageDraw.Draw(sub, "RGBA")
        sd.ellipse([ex0, ey0, ex1, ey1], fill=fill)

        if shade is not None:
            # Cel-shade crescent along bottom-right by subtracting shifted upper-left ellipse
            shade_mask = mask.copy()
            cut = Image.new("L", (bw, bh), 0)
            dx = int(round(rx * self.scale * 0.34))
            dy = int(round(ry * self.scale * 0.38))
            ImageDraw.Draw(cut).ellipse(
                [ex0 - dx, ey0 - dy, ex1 - dx, ey1 - dy],
                fill=255,
            )
            crescent = ImageChops.subtract(shade_mask, cut)
            shade_layer = Image.new("RGBA", (bw, bh), shade)
            sub.paste(shade_layer, (0, 0), crescent)

        if hi is not None:
            hx0 = ex0 + int((ex1 - ex0) * 0.16)
            hy0 = ey0 + int((ey1 - ey0) * 0.14)
            hx1 = ex0 + int((ex1 - ex0) * 0.48)
            hy1 = ey0 + int((ey1 - ey0) * 0.38)
            if hx1 > hx0 and hy1 > hy0:
                hi_layer = Image.new("RGBA", (bw, bh), P.TRANSPARENT)
                ImageDraw.Draw(hi_layer).ellipse([hx0, hy0, hx1, hy1], fill=hi)
                clipped_hi = Image.new("RGBA", (bw, bh), P.TRANSPARENT)
                clipped_hi.paste(hi_layer, (0, 0), mask)
                sub.alpha_composite(clipped_hi)

        self.image.alpha_composite(sub, dest=(bx0, by0))
        self.draw = ImageDraw.Draw(self.image, "RGBA")

        if outline is not None and stroke > 0:
            w_px = max(1, self.s(stroke))
            self.draw.ellipse(
                [self.s(cx - rx), self.s(cy - ry), self.s(cx + rx), self.s(cy + ry)],
                outline=outline,
                width=w_px,
            )

    def cel_poly(
        self,
        pts: Sequence[Point],
        fill: RGBA,
        shade: RGBA | None = None,
        hi: RGBA | None = None,
        outline: RGBA | None = P.INK,
        stroke: float = 2.2,
        shade_offset: Point = (-2.4, -2.8),
    ) -> None:
        s_pts = self.spts(pts)
        if len(s_pts) < 3:
            return
        xs = [p[0] for p in s_pts]
        ys = [p[1] for p in s_pts]
        pad = self.s(stroke + 3)
        bx0 = max(0, min(xs) - pad)
        by0 = max(0, min(ys) - pad)
        bx1 = min(self.w4, max(xs) + pad)
        by1 = min(self.h4, max(ys) + pad)
        bw, bh = bx1 - bx0, by1 - by0
        if bw <= 1 or bh <= 1:
            return

        local_pts = [(x - bx0, y - by0) for x, y in s_pts]
        mask = Image.new("L", (bw, bh), 0)
        ImageDraw.Draw(mask).polygon(local_pts, fill=255)

        sub = Image.new("RGBA", (bw, bh), P.TRANSPARENT)
        ImageDraw.Draw(sub, "RGBA").polygon(local_pts, fill=fill)

        if shade is not None:
            dx = self.s(shade_offset[0])
            dy = self.s(shade_offset[1])
            cut = Image.new("L", (bw, bh), 0)
            shifted_pts = [(x + dx, y + dy) for x, y in local_pts]
            ImageDraw.Draw(cut).polygon(shifted_pts, fill=255)
            crescent = ImageChops.subtract(mask, cut)
            shade_layer = Image.new("RGBA", (bw, bh), shade)
            sub.paste(shade_layer, (0, 0), crescent)

        if hi is not None:
            dx_h = self.s(abs(shade_offset[0]) * 0.65)
            dy_h = self.s(abs(shade_offset[1]) * 0.65)
            cut_h = Image.new("L", (bw, bh), 0)
            shifted_h = [(x + dx_h, y + dy_h) for x, y in local_pts]
            ImageDraw.Draw(cut_h).polygon(shifted_h, fill=255)
            rim = ImageChops.subtract(mask, cut_h)
            hi_layer = Image.new("RGBA", (bw, bh), hi)
            sub.paste(hi_layer, (0, 0), rim)

        self.image.alpha_composite(sub, dest=(bx0, by0))
        self.draw = ImageDraw.Draw(self.image, "RGBA")

        if outline is not None and stroke > 0:
            self.stroke_polyline(pts, color=outline, width=stroke, closed=True)

    def cel_round_rect(
        self,
        x0: float,
        y0: float,
        x1: float,
        y1: float,
        radius: float,
        fill: RGBA,
        shade: RGBA | None = None,
        hi: RGBA | None = None,
        outline: RGBA | None = P.INK,
        stroke: float = 2.2,
    ) -> None:
        sx0, sy0 = self.s(x0), self.s(y0)
        sx1, sy1 = self.s(x1), self.s(y1)
        sr = self.s(radius)
        if sx1 <= sx0 or sy1 <= sy0:
            return
        bw, bh = sx1 - sx0, sy1 - sy0
        mask = Image.new("L", (bw, bh), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, bw - 1, bh - 1], radius=sr, fill=255)

        sub = Image.new("RGBA", (bw, bh), P.TRANSPARENT)
        sd = ImageDraw.Draw(sub, "RGBA")
        sd.rounded_rectangle([0, 0, bw - 1, bh - 1], radius=sr, fill=fill)

        if shade is not None:
            sh_h = max(2, int(bh * 0.28))
            sh_layer = Image.new("RGBA", (bw, bh), P.TRANSPARENT)
            ImageDraw.Draw(sh_layer).rectangle([0, bh - sh_h, bw, bh], fill=shade)
            clipped = Image.new("RGBA", (bw, bh), P.TRANSPARENT)
            clipped.paste(sh_layer, (0, 0), mask)
            sub.alpha_composite(clipped)

        if hi is not None:
            hi_h = max(2, int(bh * 0.20))
            hi_layer = Image.new("RGBA", (bw, bh), P.TRANSPARENT)
            ImageDraw.Draw(hi_layer).rectangle([0, 0, bw, hi_h], fill=hi)
            clipped_hi = Image.new("RGBA", (bw, bh), P.TRANSPARENT)
            clipped_hi.paste(hi_layer, (0, 0), mask)
            sub.alpha_composite(clipped_hi)

        self.image.alpha_composite(sub, dest=(sx0, sy0))
        self.draw = ImageDraw.Draw(self.image, "RGBA")

        if outline is not None and stroke > 0:
            w_px = max(1, self.s(stroke))
            self.draw.rounded_rectangle(
                [sx0, sy0, sx1, sy1],
                radius=sr,
                outline=outline,
                width=w_px,
            )

    def cel_capsule(
        self,
        x0: float,
        y0: float,
        x1: float,
        y1: float,
        radius: float,
        fill: RGBA,
        shade: RGBA | None = None,
        hi: RGBA | None = None,
        outline: RGBA | None = P.INK,
        stroke: float = 2.0,
    ) -> None:
        dx = x1 - x0
        dy = y1 - y0
        dist = math.hypot(dx, dy)
        if dist < 1e-4:
            self.cel_ellipse(x0, y0, radius, radius, fill, shade=shade, hi=hi, outline=outline, stroke=stroke)
            return
        nx = -dy / dist
        ny = dx / dist
        # Approximate capsule polygon with semicircular endcaps
        pts: list[Point] = []
        base_ang = math.atan2(dy, dx)
        for i in range(9):
            a = base_ang - math.pi / 2 + (math.pi * i) / 8
            pts.append((x1 + math.cos(a) * radius, y1 + math.sin(a) * radius))
        for i in range(9):
            a = base_ang + math.pi / 2 + (math.pi * i) / 8
            pts.append((x0 + math.cos(a) * radius, y0 + math.sin(a) * radius))
        sh_off = (-nx * radius * 0.45 - 0.8, -ny * radius * 0.45 - 0.8)
        self.cel_poly(pts, fill=fill, shade=shade, hi=hi, outline=outline, stroke=stroke, shade_offset=sh_off)

    def draw_sheriff_star(
        self,
        cx: float,
        cy: float,
        r_outer: float,
        r_inner: float,
        points: int = 6,
        fill: RGBA = P.GOLD,
        shade: RGBA = P.GOLD_DARK,
        hi: RGBA = P.GOLD_HI,
        stroke: float = 2.0,
        ball_tips: bool = True,
        rotation_deg: float = -90.0,
    ) -> None:
        verts = star_polygon(cx, cy, points, r_outer, r_inner, rotation_deg=rotation_deg)
        self.cel_poly(verts, fill=fill, shade=shade, hi=hi, outline=P.INK, stroke=stroke)
        if ball_tips:
            tip_r = max(1.1, r_outer * 0.14)
            for idx in range(0, len(verts), 2):
                vx, vy = verts[idx]
                self.cel_ellipse(vx, vy, tip_r, tip_r, fill=fill, shade=shade, hi=hi, outline=P.INK, stroke=max(1.2, stroke * 0.75))
        self.cel_ellipse(cx, cy, r_inner * 0.48, r_inner * 0.48, fill=hi, shade=fill, outline=P.INK, stroke=max(1.1, stroke * 0.65))

    def draw_epic_halo(
        self,
        cx: float,
        cy: float,
        radius: float,
        outer_color: RGBA = P.VIOLET,
        inner_color: RGBA = P.GOLD,
    ) -> None:
        """Draw radiant cartoon evolution aura + golden starburst behind evolved items."""
        # Soft translucent glow rings
        for frac, col, a in [
            (1.02, outer_color, 80),
            (0.90, inner_color, 130),
            (0.76, P.GOLD_HI, 175),
        ]:
            r = radius * frac
            self.draw.ellipse(
                [self.s(cx - r), self.s(cy - r), self.s(cx + r), self.s(cy + r)],
                fill=with_alpha(col, a),
            )
        burst = star_polygon(cx, cy, 12, radius * 0.96, radius * 0.66, rotation_deg=-15.0)
        self.cel_poly(
            burst,
            fill=P.GOLD,
            shade=P.GOLD_DARK,
            hi=P.GOLD_HI,
            outline=P.INK,
            stroke=1.8,
        )

    def outlined_text(
        self,
        cx: float,
        cy: float,
        text: str,
        font: ImageFont.FreeTypeFont | ImageFont.ImageFont,
        fill: RGBA,
        outline: RGBA = P.INK,
        stroke_px_4x: int = 12,
        extrude_px_4x: int = 8,
        shade_fill: RGBA | None = None,
    ) -> None:
        """Render centered cartoon display text with 3D block extrusion + thick ink stroke."""
        sx, sy = self.s(cx), self.s(cy)
        bbox = self.draw.textbbox((0, 0), text, font=font, anchor="mm")
        tw = max(8, (bbox[2] - bbox[0]) + stroke_px_4x * 4 + 32)
        th = max(8, (bbox[3] - bbox[1]) + stroke_px_4x * 4 + extrude_px_4x + 32)

        txt_layer = Image.new("RGBA", (tw, th), P.TRANSPARENT)
        td = ImageDraw.Draw(txt_layer, "RGBA")
        mx, my = tw // 2, (th - extrude_px_4x) // 2

        # 3D hard extrusion drop shadow
        for step in range(extrude_px_4x, 0, -2):
            td.text(
                (mx, my + step),
                text,
                font=font,
                fill=outline,
                anchor="mm",
                stroke_width=stroke_px_4x,
                stroke_fill=outline,
            )

        # Base ink stroke + main fill
        td.text(
            (mx, my),
            text,
            font=font,
            fill=fill,
            anchor="mm",
            stroke_width=stroke_px_4x,
            stroke_fill=outline,
        )

        if shade_fill is not None:
            # Two-tone lower-half gradient band clipped to inner glyph fill
            inner_mask = Image.new("L", (tw, th), 0)
            ImageDraw.Draw(inner_mask).text((mx, my), text, font=font, fill=255, anchor="mm")
            band = Image.new("RGBA", (tw, th), P.TRANSPARENT)
            ImageDraw.Draw(band).rectangle([0, my + 2, tw, th], fill=shade_fill)
            clipped_band = Image.new("RGBA", (tw, th), P.TRANSPARENT)
            clipped_band.paste(band, (0, 0), inner_mask)
            txt_layer.alpha_composite(clipped_band)

        self.image.alpha_composite(txt_layer, dest=(sx - tw // 2, sy - th // 2))
        self.draw = ImageDraw.Draw(self.image, "RGBA")

    def finalize(self, outer_outline_1x: float = 0.0) -> Image.Image:
        img = self.image
        if outer_outline_1x > 0:
            img = apply_silhouette_ink(img, max(1, self.s(outer_outline_1x)))
        return downscale_supersampled(img, self.width, self.height)
