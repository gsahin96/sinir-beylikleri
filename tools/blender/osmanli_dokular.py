"""Osmanlı bina modelleri için paylaşımlı 512×512 seamless PBR dokuları üretir.

Çıktı dizini: assets/models/osmanli/textures/
Üretilenler (11 dosya):
  - stone_wall.png, stone_normal.png
  - cobble.png, cobble_normal.png
  - plaster.png, plaster_normal.png
  - timber.png, timber_normal.png
  - iznik_tile.png
  - roof_tiles.png, roof_normal.png

Çalıştırma: python tools/blender/osmanli_dokular.py
"""

import math
import os
import numpy as np
from PIL import Image, ImageDraw

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT_DIR = os.path.join(REPO_ROOT, "assets", "models", "osmanli", "textures")


def smooth_noise(rng: np.random.Generator, h: int, w: int, scale: int) -> np.ndarray:
    """Seamless (tileable) yumuşak gürültü haritası (0..1)."""
    small = rng.random((scale, scale), dtype=np.float32)
    # Kenarlarda sarmalı kırpma olmaması için 3x3 döşeyip ortayı kırp
    tiled = np.tile(small, (3, 3))
    img = Image.fromarray((tiled * 255.0).astype(np.uint8), mode="L").resize(
        (w * 3, h * 3), Image.Resampling.BICUBIC
    )
    arr = np.asarray(img, dtype=np.float32)[h : h * 2, w : w * 2] / 255.0
    return arr


def save_rgb(arr: np.ndarray, name: str) -> None:
    arr = np.clip(arr, 0, 255).astype(np.uint8)
    Image.fromarray(arr, mode="RGB").save(os.path.join(OUT_DIR, name))


def height_to_normal(height: np.ndarray, strength: float = 2.0) -> np.ndarray:
    """0..1 yükseklik haritasından OpenGL tangent-space normal map (RGB uint8) üretir."""
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * 0.5 * strength
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * 0.5 * strength
    nx = -dx
    ny = dy
    nz = np.ones_like(height, dtype=np.float32)
    inv_len = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz + 1e-8)
    nx *= inv_len
    ny *= inv_len
    nz *= inv_len
    rgb = np.stack([(nx * 0.5 + 0.5) * 255.0, (ny * 0.5 + 0.5) * 255.0, (nz * 0.5 + 0.5) * 255.0], axis=-1)
    return np.clip(rgb, 0, 255).astype(np.uint8)


def save_normal(height: np.ndarray, name: str, strength: float) -> None:
    Image.fromarray(height_to_normal(height, strength=strength), mode="RGB").save(
        os.path.join(OUT_DIR, name)
    )


def make_roof_tiles(rng: np.random.Generator, size: int = 512) -> None:
    cols = 12
    rows = 10
    y_idx, x_idx = np.mgrid[0:size, 0:size].astype(np.float32)
    col_w = size / cols
    row_h = size / rows

    col_i = np.floor(x_idx / col_w).astype(np.int32) % cols
    u_col = (x_idx % col_w) / col_w

    arch = 0.22 * np.sin(u_col * math.pi)
    v_shifted = (y_idx / row_h) - arch
    row_i = np.floor(v_shifted).astype(np.int32) % rows
    v_curved = v_shifted - np.floor(v_shifted)

    barrel = np.sin(u_col * math.pi) ** 0.72
    overlap_shadow = np.clip(v_curved / 0.18, 0.0, 1.0)
    lip_shadow = 0.62 + 0.38 * overlap_shadow
    lip_bright = 1.0 + 0.08 * np.clip((v_curved - 0.84) / 0.16, 0.0, 1.0)

    tile_rand = rng.uniform(-1.0, 1.0, (rows, cols))
    jitter = tile_rand[row_i, col_i]

    base_r, base_g, base_b = 192.0, 92.0, 55.0
    ridge_boost = (barrel - 0.55) * 32.0
    hue_var = jitter * 14.0

    r = (base_r + ridge_boost + hue_var) * lip_shadow * lip_bright
    g = (base_g + ridge_boost * 0.65 + hue_var * 0.55) * lip_shadow * lip_bright
    b = (base_b + ridge_boost * 0.45 + hue_var * 0.35) * lip_shadow * lip_bright

    valley_dark = np.where((u_col < 0.10) | (u_col > 0.90), 0.76, 1.0)
    n = (smooth_noise(rng, size, size, 24) - 0.5) * 12.0
    rgb = np.stack([r * valley_dark + n, g * valley_dark + n * 0.7, b * valley_dark + n * 0.5], axis=-1)
    save_rgb(rgb, "roof_tiles.png")

    height = (barrel * 0.68 + (1.0 - v_curved) * 0.25) * np.where(v_curved < 0.08, 0.55, 1.0)
    height += (n / 255.0) * 0.35
    save_normal(height, "roof_normal.png", strength=3.0)


def make_iznik_tile() -> None:
    w, h = 512, 128
    img = Image.new("RGB", (w, h), (242, 234, 216))
    draw = ImageDraw.Draw(img)

    cobalt = (34, 86, 152)
    deep_blue = (24, 58, 108)
    turq = (74, 146, 194)
    ivory = (244, 236, 218)
    grout = (196, 186, 166)

    draw.rectangle([0, 0, w, 12], fill=deep_blue)
    draw.rectangle([0, 12, w, 16], fill=ivory)
    draw.rectangle([0, h - 12, w, h], fill=deep_blue)
    draw.rectangle([0, h - 16, w, h - 12], fill=ivory)
    draw.rectangle([0, 16, w, h - 16], fill=cobalt)

    tile_w = 128
    cy = h // 2
    for i in range(4):
        x0 = i * tile_w
        cx = x0 + tile_w // 2
        draw.polygon([(x0, 16), (cx, 16), (x0, cy)], fill=ivory)
        draw.polygon([(x0 + tile_w, 16), (cx, 16), (x0 + tile_w, cy)], fill=ivory)
        draw.polygon([(x0, h - 16), (cx, h - 16), (x0, cy)], fill=ivory)
        draw.polygon([(x0 + tile_w, h - 16), (cx, h - 16), (x0 + tile_w, cy)], fill=ivory)
        draw.polygon([(cx, 20), (x0 + tile_w - 8, cy), (cx, h - 20), (x0 + 8, cy)], fill=cobalt, outline=ivory)
        draw.polygon([(cx, 32), (x0 + tile_w - 24, cy), (cx, h - 32), (x0 + 24, cy)], fill=turq, outline=ivory)
        draw.polygon([(cx, 46), (cx + 18, cy), (cx, h - 46), (cx - 18, cy)], fill=ivory)
        draw.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=deep_blue)
        for tx, ty in [(x0 + 18, 30), (x0 + tile_w - 18, 30), (x0 + 18, h - 30), (x0 + tile_w - 18, h - 30)]:
            draw.ellipse([tx - 6, ty - 6, tx + 6, ty + 6], fill=cobalt)
        draw.line([(x0, 0), (x0, h)], fill=grout, width=2)

    img.save(os.path.join(OUT_DIR, "iznik_tile.png"))


def make_stone_wall(rng: np.random.Generator, size: int = 512) -> None:
    img = Image.new("RGB", (size, size), (154, 136, 110))
    height_img = Image.new("L", (size, size), 50)
    draw = ImageDraw.Draw(img)
    hdraw = ImageDraw.Draw(height_img)

    rows = 8
    row_h = size // rows
    mortar = 5

    for r in range(rows):
        y0 = r * row_h + mortar
        y1 = (r + 1) * row_h - mortar
        widths = [96, 128, 88, 112, 88] if r % 2 == 0 else [112, 84, 124, 96, 96]
        x = 0 if r % 2 == 0 else -48
        for bw in widths + ([widths[0]] if x < 0 else []):
            x0 = x + mortar
            x1 = x + bw - mortar
            tone = int(rng.integers(-15, 16))
            base = (224 + tone, 199 + int(tone * 0.9), 156 + int(tone * 0.75))
            hi = (min(255, base[0] + 15), min(255, base[1] + 13), min(255, base[2] + 9))
            lo = (max(0, base[0] - 24), max(0, base[1] - 20), max(0, base[2] - 16))
            for ox in (0, size) if x0 < 0 else (0,):
                draw.rectangle([x0 + ox, y0, x1 + ox, y1], fill=base)
                draw.line([(x0 + ox, y0), (x1 + ox, y0)], fill=hi, width=2)
                draw.line([(x0 + ox, y0), (x0 + ox, y1)], fill=hi, width=2)
                draw.line([(x0 + ox, y1), (x1 + ox, y1)], fill=lo, width=2)
                draw.line([(x1 + ox, y0), (x1 + ox, y1)], fill=lo, width=2)
                hdraw.rectangle([x0 + ox, y0, x1 + ox, y1], fill=215)
            x += bw

    arr = np.asarray(img, dtype=np.float32)
    n = (smooth_noise(rng, size, size, 32) - 0.5) * 14.0
    save_rgb(arr + n[..., None], "stone_wall.png")

    h_arr = np.asarray(height_img, dtype=np.float32) / 255.0 + (n / 255.0) * 0.5
    save_normal(h_arr, "stone_normal.png", strength=2.4)


def make_plaster(rng: np.random.Generator, size: int = 512) -> None:
    n1 = smooth_noise(rng, size, size, 8)
    n2 = smooth_noise(rng, size, size, 24)
    mix = (n1 * 0.65 + n2 * 0.35) - 0.5
    base = np.array([244.0, 236.0, 217.0], dtype=np.float32)
    rgb = base[None, None, :] + mix[..., None] * 18.0
    save_rgb(rgb, "plaster.png")
    save_normal(mix + 0.5, "plaster_normal.png", strength=0.9)


def make_timber(rng: np.random.Generator, size: int = 512) -> None:
    n_x = smooth_noise(rng, size, size, 64)
    n_y = smooth_noise(rng, size, size, 8)
    grain = np.sin((np.linspace(0, 18, size)[None, :] + n_y * 2.5) * math.pi) * 0.5 + 0.5
    mix = grain * 0.55 + n_x * 0.45 - 0.5
    base = np.array([104.0, 68.0, 40.0], dtype=np.float32)
    rgb = base[None, None, :] + mix[..., None] * np.array([28.0, 20.0, 13.0])
    save_rgb(rgb, "timber.png")
    save_normal(mix + 0.5, "timber_normal.png", strength=1.5)


def make_cobble(rng: np.random.Generator, size: int = 512) -> None:
    grid = 7
    pts_list = []
    for gy in range(grid):
        for gx in range(grid):
            px = (gx + 0.5 + rng.uniform(-0.28, 0.28)) / grid
            py = (gy + 0.5 + rng.uniform(-0.28, 0.28)) / grid
            pts_list.append((px % 1.0, py % 1.0))
    pts = np.array(pts_list, dtype=np.float32)
    tones = rng.uniform(-14, 15, len(pts))

    y, x = np.mgrid[0:size, 0:size].astype(np.float32) / size
    best1 = np.full((size, size), 999.0, dtype=np.float32)
    best2 = np.full((size, size), 999.0, dtype=np.float32)
    best_id = np.zeros((size, size), dtype=np.int32)

    for idx, (px, py) in enumerate(pts):
        dx = np.abs(x - px)
        dx = np.minimum(dx, 1.0 - dx)
        dy = np.abs(y - py)
        dy = np.minimum(dy, 1.0 - dy)
        d = np.sqrt(dx * dx + dy * dy)
        m1 = d < best1
        best2 = np.where(m1, best1, np.minimum(best2, d))
        best1 = np.where(m1, d, best1)
        best_id = np.where(m1, idx, best_id)

    edge = best2 - best1
    seam = np.clip((edge - 0.010) / 0.012, 0.0, 1.0)
    stone_tone = tones[best_id]
    n = (smooth_noise(rng, size, size, 24) - 0.5) * 12.0

    stone_r = 212.0 + stone_tone + n
    stone_g = 194.0 + stone_tone * 0.9 + n * 0.9
    stone_b = 158.0 + stone_tone * 0.75 + n * 0.75

    dirt_r, dirt_g, dirt_b = 122.0, 106.0, 82.0
    rgb = np.stack(
        [
            dirt_r + (stone_r - dirt_r) * seam,
            dirt_g + (stone_g - dirt_g) * seam,
            dirt_b + (stone_b - dirt_b) * seam,
        ],
        axis=-1,
    )
    save_rgb(rgb, "cobble.png")

    h_arr = 0.25 + seam * 0.65 + (n / 255.0) * 0.3
    save_normal(h_arr, "cobble_normal.png", strength=2.2)


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    rng = np.random.default_rng(42)
    make_roof_tiles(rng)
    make_iznik_tile()
    make_stone_wall(rng)
    make_plaster(rng)
    make_timber(rng)
    make_cobble(rng)
    files = sorted(f for f in os.listdir(OUT_DIR) if f.endswith(".png"))
    print(f"Generated {len(files)} textures in {OUT_DIR}: {', '.join(files)}")


if __name__ == "__main__":
    main()
