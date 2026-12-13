"""Gemini Omni videosunu medeniyet seçim ekranının hareketli arka planına çevirir (oyuna dahil değil; §4.41).

Godot 4 yalnızca Ogg Theora (.ogv) oynatır; Omni MP4 (H.264 + ses) verir. Bu araç ffmpeg ile:
  - sesi atar,
  - ekranı kaplayacak biçimde 1920×1080'e ölçekler (oran farklıysa ortadan kırpar),
  - Theora'ya çevirir → assets/ui/secim_<kimlik>.ogv.

  python tools/video_cevir.py <girdi.mp4> <medeniyet kimliği>        # ör. art/gemini/osmanli_hareket.mp4 osmanli
  python tools/video_cevir.py <girdi.mp4> <kimlik> --quality 8         # Theora kalitesi 0–10 (varsayılan 7)
  python tools/video_cevir.py <girdi.mp4> <kimlik> --ffmpeg <yol>      # ffmpeg PATH'te değilse

Kimlikler: osmanli, roma, viking, japon (civilizations.json).
"""
import os
import shutil
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "ui")
WIDTH, HEIGHT = 1920, 1080
CIVS = ("osmanli", "roma", "viking", "japon")


def option(name, default):
    if name in sys.argv:
        return sys.argv[sys.argv.index(name) + 1]
    return default


def main():
    args = [a for i, a in enumerate(sys.argv[1:], 1)
            if not a.startswith("--") and not sys.argv[i - 1].startswith("--")]
    if len(args) != 2 or args[1] not in CIVS:
        print(__doc__)
        return 1
    src, civ = args
    ffmpeg = option("--ffmpeg", shutil.which("ffmpeg") or "")
    if not ffmpeg:
        print("ffmpeg bulunamadı (--ffmpeg <yol> ile verilebilir).")
        return 1
    quality = option("--quality", "7")
    target = os.path.join(OUT, "secim_%s.ogv" % civ)
    scale = "scale=%d:%d:force_original_aspect_ratio=increase,crop=%d:%d" % (WIDTH, HEIGHT, WIDTH, HEIGHT)
    cmd = [ffmpeg, "-y", "-loglevel", "error", "-i", src, "-an", "-vf", scale,
           "-c:v", "libtheora", "-q:v", quality, target]
    subprocess.run(cmd, check=True)
    print("%s -> %s (%d KB)" % (src, os.path.relpath(target, ROOT), os.path.getsize(target) // 1024))
    return 0


if __name__ == "__main__":
    sys.exit(main())
