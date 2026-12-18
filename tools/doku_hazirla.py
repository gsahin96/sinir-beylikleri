"""Yüzey dokularını hazırlar (geliştirme aracı; oyuna dahil değil; CLAUDE.md §4.69).

ambientCG'den indirilen CC0 zip'ler art/hazir/ambientcg/ altında (git'te yok). Bu betik her dokunun renk (Color) ve
kabartma (NormalGL) haritasını 512 px'e küçültüp LAYERS sırasıyla yan yana dizer:
  assets/textures/surface_albedo.jpg, assets/textures/surface_normal.jpg  (13 × 512 = 6656 × 512)
Godot bunları Texture2DArray olarak alır (.import: 2d_array_texture, slices/horizontal = katman sayısı).
Sıra scripts/world/models/surface_textures.gd › LAYERS ile aynı olmalı.

    python tools/doku_hazirla.py
"""
import io
import os
import zipfile

from PIL import Image

LAYERS = [
    "Plaster001", "Bricks113A", "Bricks085", "RoofingTiles006", "ThatchedRoof001A", "WoodSiding008", "Planks037A",
    "Marble012", "PavingStones150", "Rock030", "Grass004", "Ground054", "Ground037",
]
SIZE = 512
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "hazir", "ambientcg")
DST = os.path.join(ROOT, "assets", "textures")


def _map(asset: str, suffix: str) -> Image.Image:
    with zipfile.ZipFile(os.path.join(SRC, f"{asset}_1K-JPG.zip")) as z:
        name = next(n for n in z.namelist() if n.endswith(suffix))
        return Image.open(io.BytesIO(z.read(name))).convert("RGB").resize((SIZE, SIZE), Image.LANCZOS)


def main() -> None:
    for kind, suffix in (("albedo", "_Color.jpg"), ("normal", "_NormalGL.jpg")):
        strip = Image.new("RGB", (SIZE * len(LAYERS), SIZE))
        for i, asset in enumerate(LAYERS):
            strip.paste(_map(asset, suffix), (i * SIZE, 0))
        out = os.path.join(DST, f"surface_{kind}.jpg")
        strip.save(out, quality=92)
        print(out, os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main()
