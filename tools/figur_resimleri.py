"""Gemini tam boy birlik çizimlerini oyun içi resimlere çevirir (oyuna dahil değil).

Girdi: art/gemini/figur_<medeniyet>_<rol>.(png|jpg) veya figur_<npc>.(png|jpg) — saydam PNG veya düz magenta (#FF00FF) zeminli.
Çıktı: assets/figures/<birlik kimliği>.png — 600 × 900 (2:3) saydam tuval, figür ortada ve ayakları altta
(eski SVG çizimlerle aynı kalıp). Rol → kimlik: osm_<rol> = <rol>, roma_<rol> / viking_<rol> / japon_<rol> = o medeniyetin o roldeki birimi (CIV_UNITS).

  python tools/figur_resimleri.py            # tümü
  python tools/figur_resimleri.py osm_akinci # yalnızca biri
"""
import gemini_yol
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "gemini")
OUT = os.path.join(ROOT, "assets", "figures")
CANVAS = (600, 900)
BOX = (560, 850)          # figürün sığacağı en büyük alan
FOOT_MARGIN = 24          # ayakların tuvalin altından uzaklığı
# Medeniyetin kısa adı → rol → birim kimliği (osm: rolün kendisi).
CIV_UNITS = {
    "roma": {"mizrakci": "triarius", "gozcu": "explorator", "kilic": "legionarius", "akinci": "eques",
             "gocer": "colonus", "subasi": "legatus", "yeniceri": "praetorianus", "hero": "hero_roma"},
    "viking": {"mizrakci": "karl", "gozcu": "njosnari", "kilic": "berserker", "akinci": "hirdman",
               "gocer": "bondi", "subasi": "godi", "yeniceri": "varang", "hero": "hero_viking"},
    "japon": {"mizrakci": "ashigaru", "gozcu": "shinobi", "kilic": "samuray", "akinci": "kiba_musha",
              "gocer": "kaitakusha", "subasi": "daikan", "yeniceri": "hatamoto", "hero": "hero_japon"},
}
ROMA = CIV_UNITS["roma"]
KEY_HARD = 150            # magenta-lık (min(R,B) − G) bunun üstündeyse tamamen saydam
KEY_SOFT = 60             # bunun üstünde kısmi saydamlık ve renk arındırma


def unit_id(name):
    if "_" not in name:
        return name   # NPC (eskiya, okcu, kurt, domuz, ayi)
    civ, role = name.split("_", 1)
    return role if civ == "osm" else CIV_UNITS[civ].get(role, role)   # rol ya da doğrudan birim kimliği


def key_magenta(im):
    """Magenta zemini saydam yapar; kenarlardaki pembe sızıntıyı giderir."""
    im = im.convert("RGBA")
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            m = min(r, b) - g
            if m >= KEY_HARD:
                px[x, y] = (0, 0, 0, 0)
            elif m > KEY_SOFT:
                t = (m - KEY_SOFT) / (KEY_HARD - KEY_SOFT)
                # Pembe payı çıkar: R ve B'yi G'ye doğru çek.
                r = int(r - (r - g) * t)
                b = int(b - (b - g) * t)
                px[x, y] = (r, g, b, int(a * (1.0 - t)))
    return im


def crop_to_key(im):
    """Magenta zeminin dışında kalan çerçeveyi (Gemini bazen beyaz kenar ekliyor) atar."""
    rgb = im.convert("RGB")
    m = Image.new("L", rgb.size)
    m.putdata([255 if min(pr, pb) - pg >= KEY_HARD else 0 for pr, pg, pb in rgb.getdata()])
    box = m.getbbox()
    if box is None or box == (0, 0, im.width, im.height):
        return im
    inset = 4   # çerçevenin yumuşak kenarı da gitsin
    return im.crop((box[0] + inset, box[1] + inset, box[2] - inset, box[3] - inset))


def convert(name, path):
    im = Image.open(path)
    im = im.convert("RGBA") if im.mode == "RGBA" else key_magenta(crop_to_key(im))
    box = im.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    im = im.crop(box)
    scale = min(BOX[0] / im.width, BOX[1] / im.height)
    im = im.resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))), Image.LANCZOS)
    canvas = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    canvas.alpha_composite(im, ((CANVAS[0] - im.width) // 2, CANVAS[1] - FOOT_MARGIN - im.height))
    os.makedirs(OUT, exist_ok=True)
    target = os.path.join(OUT, "%s.png" % unit_id(name))
    canvas.save(target, optimize=True)
    print("%s -> %s" % (name, os.path.relpath(target, ROOT)))


def main():
    wanted = sys.argv[1:]
    for f in sorted(gemini_yol.names()):
        if not f.startswith("figur_") or not f.lower().endswith((".png", ".jpg", ".jpeg")):
            continue
        name = f[len("figur_"):].rsplit(".", 1)[0]
        if wanted and name not in wanted:
            continue
        convert(name, gemini_yol.path(f))


if __name__ == "__main__":
    main()
