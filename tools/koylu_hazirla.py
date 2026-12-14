"""Hazır CC0 köylüleri (Quaternius; Görkem 2026-12-14) oyuna hazırlar. Oyuna dahil değildir.

Girdi: art/hazir/quaternius/ altındaki üç ücretsiz zip (Modular Character Outfits - Fantasy, Universal Base
Characters, Universal Animation Library; [Standard], CC0). Çıktı: assets/characters/quaternius/
  - Kıyafetler: Male_Peasant, Female_Peasant, Male_Ranger, Female_Ranger (.gltf + .bin).
  - Baş ve eller: ücretsiz pakette yalnızca tam gövde var; kıyafetin altında kalan gövde üçgenleri atılır (baş ve boyun
    ile, kıyafetin kolu kısaysa önkol ve eller kalır): Male_Head(_Hands).gltf, Female_Head(_Hands).gltf.
  - Saçlar (başa bağlı): Hair_SimpleParted, Hair_Beard, Hair_Long, Hair_Buns, Eyebrows_*.
  - Animasyonlar: UAL1_Standard.glb (olduğu gibi).
  - Dokular küçültülür (renk 1024 px, normal / ORM / pürüzlülük 512 px).
Kullanım: python tools/koylu_hazirla.py
"""
import io
import json
import os
import struct
import sys
import zipfile

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "art", "hazir", "quaternius")
OUT = os.path.join(ROOT, "assets", "characters", "quaternius")

OUTFITS_ZIP = "Modular Character Outfits - Fantasy[Standard].zip"
BASE_ZIP = "Universal Base Characters[Standard].zip"
ANIM_ZIP = "Universal Animation Library[Standard].zip"
OUTFIT_DIR = "Modular Character Outfits - Fantasy[Standard]/Exports/glTF (Godot-Unreal)/Outfits/"
BASE_DIR = "Universal Base Characters[Standard]/Base Characters/Godot - UE/"
HAIR_DIR = "Universal Base Characters[Standard]/Hairstyles/Rigged to Head Bone/glTF (Godot -Unreal)/"
ANIM_FILE = "Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb"

OUTFITS = ["Male_Peasant", "Female_Peasant", "Male_Ranger", "Female_Ranger"]
HAIRS = ["Hair_SimpleParted", "Hair_Beard", "Hair_Long", "Hair_Buns", "Hair_Buzzed", "Eyebrows_Regular",
         "Eyebrows_Female"]
# Gövdeden kalacak kısım (bağ pozunda, T duruşu): baş ve boyun y >= NECK; kol kısa kıyafette |x| >= HANDS.
NECK = 1.50
HEADS = {
    # çıktı adı: (gövde dosyası, el sınırı; None = eller atılır)
    "Male_Head": ("Superhero_Male_FullBody", None),
    "Male_Head_Hands": ("Superhero_Male_FullBody", 0.48),
    "Female_Head": ("Superhero_Female_FullBody", None),
    "Female_Head_Hands": ("Superhero_Female_FullBody", 0.70),
}
COLOR_SIZE = 1024
DETAIL_SIZE = 512


def _image(data: bytes, name: str) -> bytes:
    img = Image.open(io.BytesIO(data))
    size = COLOR_SIZE if ("BaseColor" in name or "Dark" in name or "Brown" in name) else DETAIL_SIZE
    if max(img.size) > size:
        img = img.resize((size, size * img.size[1] // img.size[0]), Image.LANCZOS)
    out = io.BytesIO()
    img.save(out, "PNG", optimize=True)
    return out.getvalue()


def _copy_gltf(zf: zipfile.ZipFile, folder: str, name: str, available: set) -> dict:
    """gltf + bin + dokular OUT'a; olmayan doku adları (ör. *_png.png) var olanla değiştirilir."""
    gltf = json.loads(zf.read(folder + name + ".gltf"))
    for buf in gltf.get("buffers", []):
        data = zf.read(folder + buf["uri"])
        with open(os.path.join(OUT, buf["uri"]), "wb") as f:
            f.write(data)
    for img in gltf.get("images", []):
        uri = img["uri"]
        if folder + uri not in available:
            fixed = uri.replace("_png.png", ".png")
            if folder + fixed not in available:
                print("  doku yok, atlandı:", uri)
                continue
            img["uri"] = uri = fixed
        target = os.path.join(OUT, uri)
        if not os.path.exists(target):
            with open(target, "wb") as f:
                f.write(_image(zf.read(folder + uri), uri))
    return gltf


def _write(gltf: dict, name: str) -> None:
    with open(os.path.join(OUT, name + ".gltf"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(gltf, f, indent=1)


def _accessor(gltf: dict, buf: bytes, index: int) -> list:
    acc = gltf["accessors"][index]
    view = gltf["bufferViews"][acc["bufferView"]]
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    comps = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[acc["type"]]
    fmt = {5126: "f", 5125: "I", 5123: "H", 5121: "B"}[acc["componentType"]]
    size = struct.calcsize(fmt)
    stride = view.get("byteStride", comps * size)
    out = []
    for i in range(acc["count"]):
        vals = struct.unpack_from("<" + fmt * comps, buf, start + i * stride)
        out.append(vals if comps > 1 else vals[0])
    return out


def _cut_head(zf: zipfile.ZipFile, available: set, body: str, hands, name: str) -> None:
    """Gövde meshinden yalnızca baş/boyun (ve istenirse önkol/el) üçgenleri kalır; yeni indeks tamponu eklenir."""
    gltf = _copy_gltf(zf, BASE_DIR, body, available)
    bin_name = gltf["buffers"][0]["uri"]
    buf = bytearray(zf.read(BASE_DIR + bin_name))
    kept_total = 0
    for mesh in gltf["meshes"]:
        for prim in mesh["primitives"]:
            pos = _accessor(gltf, buf, prim["attributes"]["POSITION"])
            idx = _accessor(gltf, buf, prim["indices"])
            keep = []
            for t in range(0, len(idx), 3):
                tri = [pos[idx[t]], pos[idx[t + 1]], pos[idx[t + 2]]]
                head = all(p[1] >= NECK and abs(p[0]) < 0.25 for p in tri)
                hand = hands is not None and all(abs(p[0]) >= hands for p in tri)
                if head or hand:
                    keep += idx[t:t + 3]
            while len(buf) % 4:
                buf.append(0)
            offset = len(buf)
            buf += struct.pack("<%dI" % len(keep), *keep)
            gltf["bufferViews"].append({"buffer": 0, "byteOffset": offset, "byteLength": 4 * len(keep),
                                        "target": 34963})
            gltf["accessors"].append({"bufferView": len(gltf["bufferViews"]) - 1, "componentType": 5125,
                                      "count": len(keep), "type": "SCALAR"})
            prim["indices"] = len(gltf["accessors"]) - 1
            kept_total += len(keep) // 3
    new_bin = name + ".bin"
    gltf["buffers"][0]["uri"] = new_bin
    gltf["buffers"][0]["byteLength"] = len(buf)
    with open(os.path.join(OUT, new_bin), "wb") as f:
        f.write(buf)
    try:
        os.remove(os.path.join(OUT, bin_name))   # _copy_gltf'in koyduğu tam gövde tamponu
    except FileNotFoundError:
        pass
    _write(gltf, name)
    print("  %s: %d üçgen" % (name, kept_total))


def main() -> int:
    os.makedirs(OUT, exist_ok=True)
    with zipfile.ZipFile(os.path.join(SRC, OUTFITS_ZIP)) as zf:
        available = set(zf.namelist())
        for name in OUTFITS:
            _write(_copy_gltf(zf, OUTFIT_DIR, name, available), name)
            print("  kıyafet:", name)
    with zipfile.ZipFile(os.path.join(SRC, BASE_ZIP)) as zf:
        available = set(zf.namelist())
        for name, (body, hands) in HEADS.items():
            _cut_head(zf, available, body, hands, name)
        for name in HAIRS:
            _write(_copy_gltf(zf, HAIR_DIR, name, available), name)
            print("  saç:", name)
    with zipfile.ZipFile(os.path.join(SRC, ANIM_ZIP)) as zf:
        with open(os.path.join(OUT, "UAL1_Standard.glb"), "wb") as f:
            f.write(zf.read(ANIM_FILE))
        print("  animasyonlar: UAL1_Standard.glb")
    with open(os.path.join(OUT, "KAYNAK.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write("# Köylü modelleri (CC0)\n\nQuaternius, ücretsiz [Standard] sürümler, CC0 (atıf gerekmez):\n"
                "- Modular Character Outfits - Fantasy: https://quaternius.itch.io/modular-character-outfits-fantasy\n"
                "- Universal Base Characters: https://quaternius.itch.io/universal-base-characters\n"
                "- Universal Animation Library: https://quaternius.itch.io/universal-animation-library\n\n"
                "Ham zip'ler art/hazir/quaternius/ altında (git'te yok). Yeniden üretmek için: "
                "python tools/koylu_hazirla.py\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
