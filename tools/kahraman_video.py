"""Gemini Omni'nin kahraman videosunu bey ekranının teçhizatsız hâline çevirir (oyuna dahil değil; §4.18 sonu).

Girdi: magenta zeminli, kahramanın teçhizatsız taban figürünü (assets/figures/hero_<medeniyet>/body.png'nin çizimi)
canlandıran MP4 (Omni; dikey olabilir). Araç ilk karede figürü magenta zeminden ayırır, body.png ile aynı boy ve yere
oturacak ölçek ve kaydırmayı bulur (baş ve ayak hizası, yatayda en çok örtüşme), sonra videoyu ffmpeg ile:
  - sesi atar, ölçekler, 600 × 900 tuvale magenta zeminle yerleştirir,
  - HeroFigure.FIGURE_REGION bölgesini (146, 8, 384 × 843; çift boy için 844) keser,
  - Theora'ya çevirir → assets/figures/hero_<medeniyet>/idle.ogv.
Zemin oyunda HeroFigure'ın gölgelendiricisiyle (assets/shaders/magenta_key.gdshader) saydam olur.

  python tools/kahraman_video.py <girdi.mp4> <medeniyet>            # ör. art/gemini/japon_bey_hareket.mp4 japon
  python tools/kahraman_video.py <girdi.mp4> <medeniyet> --preview  # yalnızca hizalama önizlemesi (PNG), video yok
  --ffmpeg <yol>: ffmpeg PATH'te değilse. --quality 0–10 (varsayılan 8).
"""
import os
import shutil
import subprocess
import sys
import tempfile

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REGION = (146, 8, 384, 844)   # HeroFigure.FIGURE_REGION (yükseklik çift olsun diye 843 → 844)
PAD = 600
MAGENTA = "0xF810EC"          # Omni'nin zemini (~(246, 16, 236))


def option(name, default):
    if name in sys.argv:
        return sys.argv[sys.argv.index(name) + 1]
    return default


def figure_mask(img):
    """Magenta olmayan pikseller (r ve b yüksek, g düşük olanlar zemin)."""
    rgb = img.convert("RGB")
    px = rgb.load()
    w, h = rgb.size
    mask = Image.new("L", (w, h), 0)
    mp = mask.load()
    for y in range(h):
        for x in range(w):
            pr, pg, pb = px[x, y]
            mp[x, y] = 255 if min(pr, pb) - pg < 90 else 0
    return mask


def fit(frame, body):
    """Videodaki figürü body.png'ye oturtan (ölçek, dx, dy): baş-ayak hizası, yatayda en çok örtüşme."""
    vm = figure_mask(frame)
    vb = vm.getbbox()
    bm = body.getchannel("A").point(lambda a: 255 if a > 128 else 0)
    bb = bm.getbbox()
    scale = (bb[3] - bb[1]) / float(vb[3] - vb[1])
    dy = bb[1] - vb[1] * scale
    small = 4   # örtüşmeyi dörtte bir boyutta ara
    vs = vm.resize((round(vm.size[0] * scale / small), round(vm.size[1] * scale / small)))
    bs = bm.resize((bm.size[0] // small, bm.size[1] // small))
    bpx = bs.load()
    best, best_dx = -1, 0
    cx = (bb[0] + bb[2]) / 2.0 - (vb[0] + vb[2]) / 2.0 * scale
    for dx in range(int(cx) - 80, int(cx) + 81, small):
        canvas = Image.new("L", bs.size, 0)
        canvas.paste(vs, (round(dx / small), round(dy / small)))
        cp = canvas.load()
        score = 0
        for y in range(bs.size[1]):
            for x in range(bs.size[0]):
                if cp[x, y] and bpx[x, y]:
                    score += 1
                elif cp[x, y] or bpx[x, y]:
                    score -= 1
        if score > best:
            best, best_dx = score, dx
    return scale, best_dx, dy


def preview(frame, body, scale, dx, dy, path):
    w, h = frame.size
    sv = frame.convert("RGB").resize((round(w * scale), round(h * scale)), Image.LANCZOS)
    mask = figure_mask(sv)
    out = Image.new("RGBA", body.size, (40, 34, 30, 255))
    ghost = body.copy()
    ghost.putalpha(body.getchannel("A").point(lambda a: a // 2))
    layer = Image.new("RGBA", body.size, (0, 0, 0, 0))
    layer.paste(sv, (round(dx), round(dy)), mask)
    out.alpha_composite(layer)
    out.alpha_composite(ghost)
    out.convert("RGB").save(path)


def main():
    args = [a for i, a in enumerate(sys.argv[1:], 1)
            if not a.startswith("--") and not sys.argv[i - 1] in ("--ffmpeg", "--quality")]
    if len(args) != 2:
        print(__doc__)
        return 1
    src, civ = args
    ffmpeg = option("--ffmpeg", shutil.which("ffmpeg") or "")
    if not ffmpeg:
        print("ffmpeg bulunamadı (--ffmpeg <yol> ile verilebilir).")
        return 1
    folder = os.path.join(ROOT, "assets", "figures", "hero_%s" % civ)
    body = Image.open(os.path.join(folder, "body.png")).convert("RGBA")
    first = os.path.join(tempfile.gettempdir(), "kahraman_video_ilk_kare.png")
    subprocess.run([ffmpeg, "-y", "-loglevel", "error", "-i", src, "-frames:v", "1", first], check=True)
    frame = Image.open(first)
    scale, dx, dy = fit(frame, body)
    print("hizalama: ölçek %.4f, kaydırma (%.1f, %.1f)" % (scale, dx, dy))
    if "--preview" in sys.argv:
        path = os.path.join(tempfile.gettempdir(), "kahraman_video_hizalama.png")
        preview(frame, body, scale, dx, dy, path)
        print("önizleme:", path)
        return 0
    w, h = frame.size
    sw, sh = round(w * scale / 2) * 2, round(h * scale / 2) * 2
    x, y, cw, ch = REGION
    vf = ("scale=%d:%d,pad=%d:%d:%d:%d:color=%s,crop=%d:%d:%d:%d"
          % (sw, sh, sw + 2 * PAD, sh + 2 * PAD, PAD, PAD, MAGENTA, cw, ch, x - round(dx) + PAD, y - round(dy) + PAD))
    target = os.path.join(folder, "idle.ogv")
    subprocess.run([ffmpeg, "-y", "-loglevel", "error", "-i", src, "-an", "-vf", vf, "-c:v", "libtheora",
                    "-q:v", option("--quality", "8"), target], check=True)
    print("%s -> %s (%d KB)" % (src, os.path.relpath(target, ROOT), os.path.getsize(target) // 1024))
    return 0


if __name__ == "__main__":
    sys.exit(main())
