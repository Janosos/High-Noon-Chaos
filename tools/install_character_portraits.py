#!/usr/bin/env python3
"""Installs the 7 high-resolution (512x512 RGBA) Character Selection Portraits
matching the official Arturo Morgan chibi-heroic Western Cartoon 2D art style.
"""

from __future__ import annotations

import math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter


INK = (30, 18, 10, 255)


def _point_in_poly(x: int, y: int, poly: list[tuple[float, float]]) -> bool:
    inside = False
    n = len(poly)
    j = n - 1
    for i in range(n):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if ((yi > y) != (yj > y)) and (x < (xj - xi) * (y - yi) / ((yj - yi) + 1e-9) + xi):
            inside = not inside
        j = i
    return inside


def render_comisario_leno_organic(arturo_img: Image.Image) -> Image.Image:
    """Creates an organic, hand-drawn painterly Cartoon 2D portrait for
    El Comisario Leno directly harmonized with the official Arturo Morgan base.
    """
    im = arturo_img.convert("RGBA").resize((1024, 1024), Image.Resampling.LANCZOS)
    arr = np.array(im, dtype=np.float32)

    # 1. Seamless Laplace/Gaussian diffusion inpainting over the revolver + smoke plume
    #    (Leaves hat brim, face, and warm skin fingers 100% untouched with zero seams!)
    rev_mask_im = Image.new("L", (1024, 1024), 0)
    rmd = ImageDraw.Draw(rev_mask_im)
    # Polygon tightly enclosing the smoking revolver barrel, cylinder, hammer, and upper smoke
    rmd.polygon(
        [
            (715, 0),
            (935, 0),
            (925, 245),
            (855, 452),
            (848, 545),
            (785, 558),
            (758, 495),
            (684, 432),
            (695, 345),
            (762, 248),
            (748, 110),
        ],
        fill=255,
    )
    # Subtract cowboy hat brim & crown area on left so hat ink outline stays razor-sharp
    rmd.polygon(
        [(250, 50), (695, 50), (762, 202), (754, 248), (660, 285), (250, 285)],
        fill=0,
    )
    rev_mask = np.array(rev_mask_im, dtype=np.float32) / 255.0

    # Protect warm skin pixels of the raised hand & fingers (`y >= 430`)
    r_ch, g_ch, b_ch = arr[:, :, 0], arr[:, :, 1], arr[:, :, 2]
    skin_protect = (
        (np.arange(1024)[:, None] >= 428)
        & (r_ch > g_ch + 12.0)
        & ((r_ch - b_ch) > 38.0)
        & (r_ch > 115.0)
    )
    rev_mask[skin_protect] = 0.0

    # Dilate slightly to catch revolver black ink outline, while re-protecting hat & skin
    dilated_mask_im = Image.fromarray((rev_mask * 255.0).astype(np.uint8), mode="L").filter(
        ImageFilter.MaxFilter(9)
    )
    soft_mask_im = dilated_mask_im.filter(ImageFilter.GaussianBlur(radius=4))
    inpaint_alpha = (np.array(soft_mask_im, dtype=np.float32) / 255.0)[:, :, None]
    # Keep hat strictly untouched
    hat_guard_im = Image.new("L", (1024, 1024), 0)
    ImageDraw.Draw(hat_guard_im).polygon(
        [(250, 40), (695, 40), (758, 204), (748, 246), (655, 282), (250, 282)],
        fill=255,
    )
    hat_guard = (np.array(hat_guard_im, dtype=np.float32) / 255.0)[:, :, None]
    inpaint_alpha = inpaint_alpha * (1.0 - hat_guard)
    inpaint_alpha[skin_protect] = 0.0

    # Multi-scale iterative Gaussian diffusion inpainting (smoothly propagates sky, clouds, sun & mesa!)
    work_rgb = arr[:, :, :3].copy()
    hard_bool = inpaint_alpha[:, :, 0] > 0.08
    # Initialize masked pixels with clean horizontal neighbor colors outside the mask
    for y in range(0, 565):
        row_mask = hard_bool[y]
        if not np.any(row_mask):
            continue
        xs = np.where(row_mask)[0]
        left_x = max(0, xs[0] - 8)
        right_x = min(1023, xs[-1] + 8)
        c_left = work_rgb[y, left_x]
        c_right = work_rgb[y, right_x]
        span = max(1.0, float(right_x - left_x))
        for x in xs:
            t = (x - left_x) / span
            work_rgb[y, x] = c_left * (1.0 - t) + c_right * t

    for radius in (18, 12, 8, 5):
        for _ in range(8):
            blurred = np.array(
                Image.fromarray(np.clip(work_rgb, 0, 255).astype(np.uint8), mode="RGB").filter(
                    ImageFilter.GaussianBlur(radius=radius)
                ),
                dtype=np.float32,
            )
            work_rgb = arr[:, :, :3] * (1.0 - inpaint_alpha) + blurred * inpaint_alpha

    arr[:, :, :3] = work_rgb

    # 2. Re-color Arturo's Blue Shirt -> Warm Mustard-Yellow Ranch Shirt + Red Plaid!
    shirt_mask = np.zeros((1024, 1024), dtype=np.float32)
    for y in range(410, 695):
        for x in range(200, 800):
            r, g, b = arr[y, x, 0], arr[y, x, 1], arr[y, x, 2]
            if b > r * 1.08 and b > 52.0 and (b - r) > 10.0:
                strength = min(1.0, (b - r) / 36.0)
                shirt_mask[y, x] = strength

                lum = (0.25 * r + 0.45 * g + 0.30 * b) / 138.0
                lum = max(0.22, min(1.25, lum))

                yr = min(255.0, 244.0 * lum)
                yg = min(255.0, 192.0 * lum)
                yb = min(255.0, 58.0 * (0.75 + 0.25 * lum))

                u_grid = (x + int(math.sin(y / 55.0) * 8.0)) % 42
                v_grid = (y + int(math.sin(x / 65.0) * 6.0)) % 42
                if u_grid < 4 or v_grid < 4:
                    yr = yr * 0.82 + 42.0 * lum
                    yg = yg * 0.46
                    yb = yb * 0.45

                arr[y, x, 0] = r * (1.0 - strength) + yr * strength
                arr[y, x, 1] = g * (1.0 - strength) + yg * strength
                arr[y, x, 2] = b * (1.0 - strength) + yb * strength

    # 3. Re-color Olive-Khaki Trousers -> Classic Sheriff Denim Blue (`y: 705..870, x: 350..705`)
    for y in range(705, 870):
        for x in range(350, 705):
            r, g, b = arr[y, x, 0], arr[y, x, 1], arr[y, x, 2]
            lum_raw = 0.299 * r + 0.587 * g + 0.114 * b
            is_ink = lum_raw < 52.0
            is_warm_leather = (r - g > 24.0) and (r - b > 52.0)
            if not is_ink and not is_warm_leather and (abs(r - g) < 26.0) and (r > b):
                lum = max(0.25, min(1.20, lum_raw / 132.0))
                dr = min(255.0, 68.0 * lum)
                dg = min(255.0, 108.0 * lum)
                db = min(255.0, 158.0 * lum)
                arr[y, x, 0] = r * 0.15 + dr * 0.85
                arr[y, x, 1] = g * 0.15 + dg * 0.85
                arr[y, x, 2] = b * 0.15 + db * 0.85

    # 4. Overlay Cow-Spot Leather Vest on left & right chest flanks (preserving original shading & bandana!)
    vest_left_poly = [(338, 438), (442, 495), (468, 668), (368, 664), (344, 548)]
    vest_right_poly = [(618, 472), (668, 455), (656, 658), (572, 666), (578, 528)]
    cow_spots = [
        (382, 525, 34, 26),
        (428, 608, 32, 28),
        (366, 628, 24, 20),
        (626, 518, 30, 25),
        (606, 612, 34, 26),
    ]
    for y in range(435, 672):
        for x in range(335, 675):
            if shirt_mask[y, x] < 0.25:
                continue
            in_left = _point_in_poly(x, y, vest_left_poly)
            in_right = _point_in_poly(x, y, vest_right_poly)
            if not (in_left or in_right):
                continue

            r, g, b = arr[y, x, 0], arr[y, x, 1], arr[y, x, 2]
            lum = max(0.35, min(1.12, (0.35 * r + 0.50 * g + 0.15 * b) / 185.0))

            in_spot = False
            for sx, sy, rx, ry in cow_spots:
                if ((x - sx) / rx) ** 2 + ((y - sy) / ry) ** 2 <= 1.0:
                    in_spot = True
                    break

            if in_spot:
                vr, vg, vb = 38.0 * lum, 28.0 * lum, 22.0 * lum
            else:
                vr, vg, vb = min(255.0, 250.0 * lum), min(255.0, 242.0 * lum), min(255.0, 224.0 * lum)

            arr[y, x, 0] = vr
            arr[y, x, 1] = vg
            arr[y, x, 2] = vb

    out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGBA")

    # 5. Composite 4x Supersampled Hand-Inked Props:
    hi = 2048
    overlay = Image.new("RGBA", (hi, hi), (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)

    # Vest crisp inner ink trim along yellow shirt opening
    d.line([(884, 1005), (934, 1328)], fill=INK, width=11)
    d.line([(1158, 1055), (1146, 1328)], fill=INK, width=11)

    # Golden 6-Point Sheriff Star Badge on right chest
    scx, scy = 1212, 1092
    star_pts: list[tuple[float, float]] = []
    for i in range(12):
        ang = -math.pi / 2 + i * (math.pi / 6)
        rad = 68 if i % 2 == 0 else 32
        star_pts.append((scx + math.cos(ang) * rad, scy + math.sin(ang) * rad))
    d.polygon(star_pts, fill=(255, 206, 52, 255))
    for i in range(12):
        p0, p1 = star_pts[i], star_pts[(i + 1) % 12]
        d.line([p0, p1], fill=INK, width=10)
    for i in range(0, 12, 2):
        ang = -math.pi / 2 + i * (math.pi / 6)
        tx, ty = scx + math.cos(ang) * 72, scy + math.sin(ang) * 72
        d.ellipse([tx - 9, ty - 9, tx + 9, ty + 9], fill=(255, 228, 102, 255), outline=INK, width=6)
    d.ellipse([scx - 18, scy - 18, scx + 18, scy + 18], fill=(255, 240, 148, 255), outline=INK, width=6)

    # Wide dynamic overhead Braided Golden Cowboy Lasso connected directly into his raised fist!
    lcx, lcy = 1545, 485
    rx, ry, tilt = 280.0, 138.0, -0.24
    loop_pts: list[tuple[float, float]] = []
    for k in range(64):
        th = (k / 64.0) * math.pi * 2.0
        lx, ly = math.cos(th) * rx, math.sin(th) * ry
        xr = lcx + lx * math.cos(tilt) - ly * math.sin(tilt)
        yr = lcy + lx * math.sin(tilt) + ly * math.cos(tilt)
        loop_pts.append((xr, yr))

    # Exact bottom-right anchor point on the loop (`k = 14`)
    knot_x, knot_y = loop_pts[14]

    # Coiled reserve loop & trailing tail below his gripped hand
    tail_pts = [(1572, 965), (1638, 1068), (1592, 1165), (1498, 1142)]
    for k in range(len(tail_pts) - 1):
        d.line([tail_pts[k], tail_pts[k + 1]], fill=INK, width=32)
    for k in range(len(tail_pts) - 1):
        d.line([tail_pts[k], tail_pts[k + 1]], fill=(216, 162, 74, 255), width=16)

    # Taut rope stem from inside his gripped fist `(1545, 935)` straight up to `(knot_x, knot_y)`!
    d.line([(1545, 945), (knot_x, knot_y)], fill=INK, width=34)
    d.line([(1545, 945), (knot_x, knot_y)], fill=(224, 170, 82, 255), width=18)
    d.line([(1541, 945), (knot_x - 4, knot_y)], fill=(250, 216, 128, 255), width=6)

    # Draw overhead spinning lasso loop
    for col, w in [
        (INK, 36),
        ((206, 148, 64, 255), 20),
        ((248, 208, 114, 255), 8),
    ]:
        for k in range(len(loop_pts)):
            p0 = loop_pts[k]
            p1 = loop_pts[(k + 1) % len(loop_pts)]
            d.line([p0, p1], fill=col, width=w)
            r = w // 2
            d.ellipse([p0[0] - r, p0[1] - r, p0[0] + r, p0[1] + r], fill=col)

    for k in range(0, len(loop_pts), 3):
        px, py = loop_pts[k]
        d.line([(px - 7, py - 6), (px + 7, py + 6)], fill=INK, width=5)

    # Honda rope knot right where stem joins the loop
    d.ellipse([knot_x - 26, knot_y - 24, knot_x + 26, knot_y + 24], fill=(196, 138, 56, 255), outline=INK, width=11)

    # Golden sparks around spinning lasso
    for sx1, sy1, sx2, sy2 in [
        (1225, 395, 1165, 365),
        (1825, 345, 1885, 305),
        (1845, 525, 1905, 545),
        (1345, 665, 1295, 695),
    ]:
        d.line([(sx1, sy1), (sx2, sy2)], fill=(255, 224, 92, 255), width=9)

    # Cute Green Cartoon Rattlesnake peeking out of the right cowboy boot cuff!
    snake_body = [(1345, 1695), (1412, 1605), (1465, 1622), (1425, 1705)]
    d.polygon(snake_body, fill=(84, 188, 64, 255))
    for k in range(len(snake_body)):
        d.line([snake_body[k], snake_body[(k + 1) % len(snake_body)]], fill=INK, width=12)
    d.ellipse([1405, 1564, 1492, 1636], fill=(102, 210, 76, 255), outline=INK, width=12)
    d.ellipse([1444, 1580, 1470, 1606], fill=(255, 232, 72, 255), outline=INK, width=5)
    d.ellipse([1454, 1587, 1464, 1600], fill=INK)
    d.line([(1490, 1606), (1526, 1598)], fill=(222, 46, 36, 255), width=7)
    d.line([(1526, 1598), (1542, 1586)], fill=(222, 46, 36, 255), width=5)
    d.line([(1526, 1598), (1544, 1610)], fill=(222, 46, 36, 255), width=5)

    overlay_1k = overlay.resize((1024, 1024), Image.Resampling.LANCZOS)
    out.alpha_composite(overlay_1k)

    # Re-stamp the raised hand fingers & ink outlines ON TOP of the rope stem so his fingers grip OVER the rope!
    orig_1k = arturo_img.convert("RGBA").resize((1024, 1024), Image.Resampling.LANCZOS)
    orig_arr = np.array(orig_1k, dtype=np.float32)
    out_arr = np.array(out, dtype=np.float32)
    for y in range(436, 536):
        for x in range(726, 842):
            r, g, b = orig_arr[y, x, 0], orig_arr[y, x, 1], orig_arr[y, x, 2]
            is_finger_skin = (r > g + 12) and (r - b > 38) and (r > 118)
            if is_finger_skin:
                out_arr[y, x] = orig_arr[y, x]

    out = Image.fromarray(np.clip(out_arr, 0, 255).astype(np.uint8), mode="RGBA")
    return out.resize((512, 512), Image.Resampling.LANCZOS)


def main() -> None:
    project_root = Path(__file__).resolve().parent.parent
    portraits_dir = project_root / "assets" / "images" / "ui" / "portraits"
    portraits_dir.mkdir(parents=True, exist_ok=True)

    brain_dir = Path(r"C:\Users\PC\.gemini\antigravity\brain\fcbb9cf4-0532-4370-8c5c-15d04bf472c9")
    arturo_src = brain_dir / ".user_uploaded" / "media_1795712341651_c2f4da6b.jpg"

    source_map = {
        "arturo_morgan.png": arturo_src,
        "tipo_sin_apodo.png": brain_dir / "el_tipo_sin_apodo_v2_1795712539162.jpg",
        "yango_desencadenado.png": brain_dir / "yango_el_desencadenado_final_1795712558249.jpg",
        "gringo_camaleon.png": brain_dir / "gringo_el_camaleon_fixed_1795712538908.jpg",
        "mariachi_solitario.png": brain_dir / "el_mariachi_solitario_1795712531248.jpg",
        "jinete_calavera.png": brain_dir / "el_jinete_calavera_1795712527741.jpg",
    }

    for out_name, src_path in source_map.items():
        if not src_path.is_file():
            raise FileNotFoundError(f"Missing generated portrait source: {src_path}")
        with Image.open(src_path) as im:
            rgba = im.convert("RGBA").resize((512, 512), Image.Resampling.LANCZOS)
            rgba.save(portraits_dir / out_name, format="PNG")
            print(f"[Portraits] Installed {out_name} (512x512 RGBA)")

    with Image.open(arturo_src) as ref_im:
        leno_rgba = render_comisario_leno_organic(ref_im)
        leno_rgba.save(portraits_dir / "comisario_leno.png", format="PNG")
        print("[Portraits] Rendered seamless organic comisario_leno.png (512x512 RGBA)")


if __name__ == "__main__":
    main()
