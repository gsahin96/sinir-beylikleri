"""Gemini portrelerini oyun içi resimlere çevirir (oyuna dahil değil).

Girdi: art/gemini/portre_<osm|roma|viking|japon>_<rol>.(jpg|png) veya portre_<npc>.(jpg|png) — kare, gökyüzü ve tepe zeminli (aynı adla hem .jpg hem .png
varsa .jpg kullanılır; eski deneme .png olarak duruyor).
Çıktı: assets/portraits/<kimlik>.png — 512 × 512, yuvarlak köşeli (eski SVG portrelerle aynı: köşe yarıçapı
%11, koyu kahve kontur). Rol → kimlik: osm_<rol> = <rol>, osm_hero = hero, roma_<rol> = Roma'nın o roldeki birimi,
roma_hero = hero_roma, viking_<rol> ve viking_hero = hero_viking (CIV_UNITS); roma_<birim> = o birim
(ör. roma_praetorianus); hukumdar_<kimlik> = hukumdar_<kimlik> (Saray hükümdarları, data/rulers.json).

  python tools/portre_resimleri.py
"""
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "gemini")
OUT = os.path.join(ROOT, "assets", "portraits")
SIZE = 512
RADIUS = 56
STROKE = 8
OUTLINE = (42, 27, 18, 255)   # #2A1B12
SUPERSAMPLE = 4
# Medeniyetin kısa adı → rol → birim kimliği (osm: rolün kendisi).
CIV_UNITS = {
    "roma": {"mizrakci": "triarius", "gozcu": "explorator", "kilic": "legionarius", "akinci": "eques",
             "gocer": "colonus", "subasi": "legatus", "yeniceri": "praetorianus", "hero": "hero_roma", "vali": "vali_roma"},
    "viking": {"mizrakci": "karl", "gozcu": "njosnari", "kilic": "berserker", "akinci": "hirdman",
               "gocer": "bondi", "subasi": "godi", "yeniceri": "varang", "hero": "hero_viking", "vali": "vali_viking"},
    "japon": {"mizrakci": "ashigaru", "gozcu": "shinobi", "kilic": "samuray", "akinci": "kiba_musha",
              "gocer": "kaitakusha", "subasi": "daikan", "yeniceri": "hatamoto", "hero": "hero_japon", "vali": "vali_japon"},
}
ROMA = CIV_UNITS["roma"]


def unit_id(name):
    if "_" not in name:
        return name   # NPC (eskiya, okcu, kurt, domuz, ayi)
    civ, role = name.split("_", 1)
    if civ == "hukumdar":
        return "hukumdar_" + role   # hükümdar portresi (data/rulers.json kimliği)
    if civ == "osm":
        return "hero" if role == "hero" else role
    return CIV_UNITS[civ].get(role, role)   # rol ya da doğrudan birim kimliği (ör. praetorianus)


def frame_masks():
    """Yuvarlak köşeli maske ve kontur, kenarları yumuşak (büyük çizilip küçültülür)."""
    big = SIZE * SUPERSAMPLE
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, big - 1, big - 1), RADIUS * SUPERSAMPLE, fill=255)
    ring = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(ring)
    half = STROKE * SUPERSAMPLE // 2
    d.rounded_rectangle((half, half, big - 1 - half, big - 1 - half), (RADIUS - STROKE // 2) * SUPERSAMPLE,
            outline=255, width=STROKE * SUPERSAMPLE)
    return mask.resize((SIZE, SIZE), Image.LANCZOS), ring.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    mask, ring = frame_masks()
    sources = {}
    for f in sorted(os.listdir(SRC)):
        if not f.startswith("portre_") or not f.lower().endswith((".png", ".jpg", ".jpeg")):
            continue
        name = f[len("portre_"):].rsplit(".", 1)[0]
        if "_" in name and name.split("_", 1)[0] not in ("osm", "roma", "viking", "japon", "hukumdar"):
            continue
        if name in sources and not f.lower().endswith((".jpg", ".jpeg")):
            continue   # aynı adla .jpg varsa o kullanılır
        sources[name] = f
    os.makedirs(OUT, exist_ok=True)
    for name, f in sorted(sources.items()):
        im = Image.open(os.path.join(SRC, f)).convert("RGBA")
        side = min(im.size)
        im = im.crop(((im.width - side) // 2, (im.height - side) // 2, (im.width + side) // 2, (im.height + side) // 2))
        im = im.resize((SIZE, SIZE), Image.LANCZOS)
        im.putalpha(mask)
        outline = Image.new("RGBA", (SIZE, SIZE), OUTLINE)
        outline.putalpha(ring)
        im.alpha_composite(outline)
        target = os.path.join(OUT, "%s.png" % unit_id(name))
        im.save(target, optimize=True)
        print("%s -> %s" % (f, os.path.relpath(target, ROOT)))


if __name__ == "__main__":
    main()
