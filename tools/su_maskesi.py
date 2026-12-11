"""2B bina çizimlerindeki suyun maskesi (oyuna dahil değil): köyde çizimin üstüne konan hareketli su katmanı
(SpriteBuildingModel, params.water_mask) yalnızca maskenin beyaz yerlerinde parlar.

Su rengiyle tanınır ama yalnızca verilen bölgede (çizimlerde kurşun kubbeler ve İznik çinileri de mavi; bölge
dışı hiç sayılmaz). Çıktı: assets/buildings/<klasör>/<ad>_su.png (beyaz, saydamlık = su; kenarlar 1 px yumuşak).

  python tools/su_maskesi.py            # tablodakilerin hepsi
  python tools/su_maskesi.py hizarhane_3
"""
import os
import sys

from PIL import Image, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# ad → (klasör, bölge [sol, üst, sağ, alt] resmin oranı olarak)
MASKS = {
    "hizarhane_3": ("osmanli_hd", (0.3, 0.45, 1.0, 1.0)),
}


def is_water(r, g, b):
    return b - r > 28 and b > 95 and g <= b + 5 and b - g < 60


def make(name):
    folder, (x0, y0, x1, y1) = MASKS[name]
    src = os.path.join(ROOT, "assets", "buildings", folder, name + ".png")
    im = Image.open(src).convert("RGBA")
    w, h = im.size
    px = im.load()
    alpha = Image.new("L", (w, h), 0)
    ap = alpha.load()
    count = 0
    for y in range(int(h * y0), int(h * y1)):
        for x in range(int(w * x0), int(w * x1)):
            r, g, b, a = px[x, y]
            if a > 200 and is_water(r, g, b):
                ap[x, y] = 255
                count += 1
    alpha = alpha.filter(ImageFilter.GaussianBlur(1))
    out = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    out.putalpha(alpha)
    dst = os.path.join(ROOT, "assets", "buildings", folder, name + "_su.png")
    out.save(dst)
    print("%s -> %s (%d su pikseli)" % (name, os.path.relpath(dst, ROOT), count))


def main():
    names = sys.argv[1:] or sorted(MASKS)
    for name in names:
        make(name)


if __name__ == "__main__":
    main()
