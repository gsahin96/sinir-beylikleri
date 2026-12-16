"""Kahraman eşyası, yuva ve sürü hayvanı simgelerini (SVG, 64 × 64) üretir: assets/icons/item_*.svg, at/sigir/koyun.svg.

Görkem'in beğendiği tarz (2026-12-16; referans resimler art/referans/simgeler, yalnızca tarz): koyu zeminde çapraz
duran, parlak metal ağızlı, ince konturlu ve gölgeli silahlar; profilden, yularlı, farklı renkte at başları. Derece
arttıkça eşya görkemlenir (Genel → Sıradan → Nadir → Seçkin). Çizimler Claude'un; dosyaları yeniden üretmek için:
    python tools/esya_simgeleri.py
"""

from __future__ import annotations

import math
import os

OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "icons")
LINE = "#150E09"   # kontur
W = 1.5            # kontur kalınlığı

# --- Renk degradeleri (soldan sağa / yukarıdan aşağı; ışık sol üstten) ---
STEEL = [(0, "#FFFFFF"), (0.42, "#D8DEE7"), (0.5, "#97A2B2"), (1, "#55606F")]
STEEL_DULL = [(0, "#E3E6EA"), (0.45, "#AEB4BC"), (0.5, "#858C96"), (1, "#4B525C")]
STEEL_BLUE = [(0, "#FFFFFF"), (0.4, "#DCEBFA"), (0.5, "#8CB0DA"), (1, "#3D5F94")]
GOLD = [(0, "#FFF2B0"), (0.45, "#F0C24F"), (1, "#8A5617")]
BRASS = [(0, "#F6DE9A"), (0.5, "#C99A45"), (1, "#6E4A1C")]
BRONZE = [(0, "#FBD39A"), (0.45, "#C9853A"), (1, "#5E3412")]
IRON = [(0, "#B9BEC4"), (0.5, "#7C838C"), (1, "#3C4249")]
WOOD = [(0, "#C48A52"), (0.5, "#94602F"), (1, "#5C3818")]
LEATHER = [(0, "#B57846"), (0.5, "#875128"), (1, "#4E2C12")]
DARK_LEATHER = [(0, "#7A5236"), (0.5, "#553521"), (1, "#2C1A0E")]
RED_LEATHER = [(0, "#E2584A"), (0.5, "#B02A23"), (1, "#5E1110")]
BONE = [(0, "#FFFBEF"), (0.5, "#E6D9BC"), (1, "#A8977A")]
STRAW = [(0, "#F4DB8E"), (0.5, "#D2AE55"), (1, "#8C6A2A")]
CLOTH = [(0, "#F1E6CC"), (0.5, "#D6C49C"), (1, "#9C8660")]
FELT = [(0, "#F7F2E6"), (0.5, "#DDD3BE"), (1, "#A99D86")]
RED = [(0, "#F0645A"), (0.5, "#C4302A"), (1, "#6E1414")]
WOOL = [(0, "#FFFFFF"), (0.55, "#E2DACB"), (1, "#8F8472")]
PARCH = [(0, "#FFF4D6"), (0.5, "#EBD5A2"), (1, "#B69660")]


class Svg:
    """Tek simgenin parçaları: tanımlar (degradeler) ve çizim satırları."""

    def __init__(self, comment: str) -> None:
        self.comment = comment
        self.defs: list[str] = []
        self.body: list[str] = []
        self._n = 0

    def grad(self, stops, x1=0.0, y1=0.0, x2=1.0, y2=0.0) -> str:
        self._n += 1
        gid = "g%d" % self._n
        s = "".join('<stop offset="%g" stop-color="%s"/>' % (o, c) for o, c in stops)
        self.defs.append('<linearGradient id="%s" x1="%g" y1="%g" x2="%g" y2="%g">%s</linearGradient>'
                         % (gid, x1, y1, x2, y2, s))
        return "url(#%s)" % gid

    def vgrad(self, stops) -> str:
        return self.grad(stops, 0, 0, 0, 1)

    def rgrad(self, stops, cx=0.4, cy=0.35, r=0.75) -> str:
        self._n += 1
        gid = "g%d" % self._n
        s = "".join('<stop offset="%g" stop-color="%s"/>' % (o, c) for o, c in stops)
        self.defs.append('<radialGradient id="%s" cx="%g" cy="%g" r="%g">%s</radialGradient>' % (gid, cx, cy, r, s))
        return "url(#%s)" % gid

    def add(self, text: str) -> None:
        self.body.append(text)

    def path(self, d: str, fill: str = "none", stroke: str = LINE, width: float = W, extra: str = "") -> None:
        st = ' stroke="%s" stroke-width="%g"' % (stroke, width) if stroke != "none" else ' stroke="none"'
        self.body.append('<path d="%s" fill="%s"%s%s/>' % (d, fill, st, (" " + extra) if extra else ""))

    def line(self, d: str, color: str, width: float, opacity: float = 1.0) -> None:
        op = ' stroke-opacity="%g"' % opacity if opacity < 1 else ""
        self.body.append('<path d="%s" fill="none" stroke="%s" stroke-width="%g"%s/>' % (d, color, width, op))

    def circle(self, cx, cy, r, fill, stroke=LINE, width=W, extra="") -> None:
        st = ' stroke="%s" stroke-width="%g"' % (stroke, width) if stroke != "none" else ""
        self.body.append('<circle cx="%g" cy="%g" r="%g" fill="%s"%s%s/>' % (cx, cy, r, fill, st,
                                                                          (" " + extra) if extra else ""))

    def ellipse(self, cx, cy, rx, ry, fill, stroke=LINE, width=W, extra="") -> None:
        st = ' stroke="%s" stroke-width="%g"' % (stroke, width) if stroke != "none" else ""
        self.body.append('<ellipse cx="%g" cy="%g" rx="%g" ry="%g" fill="%s"%s%s/>'
                         % (cx, cy, rx, ry, fill, st, (" " + extra) if extra else ""))

    def open_g(self, attrs: str) -> None:
        self.body.append("<g %s>" % attrs)

    def close_g(self) -> None:
        self.body.append("</g>")

    def text(self) -> str:
        out = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" width="64" height="64">',
               "<!-- %s (tools/esya_simgeleri.py) -->" % self.comment,
               '<g stroke-linejoin="round" stroke-linecap="round">']
        if self.defs:
            out.append("<defs>" + "".join(self.defs) + "</defs>")
        out.extend(self.body)
        out.append("</g></svg>")
        return "\n".join(out) + "\n"


def gem(g: Svg, cx, cy, r, color="#D8202A", light="#FF9A8A") -> None:
    g.circle(cx, cy, r, g.rgrad([(0, light), (0.55, color), (1, "#3A0606")], 0.35, 0.3, 0.8), width=1)
    g.circle(cx - r * 0.35, cy - r * 0.35, r * 0.28, "#FFFFFF", stroke="none", extra='fill-opacity="0.85"')


def rivet(g: Svg, cx, cy, r=1.3, fill="#E6E9EE") -> None:
    g.circle(cx, cy, r, fill, width=0.8)


def wraps(g: Svg, x0, x1, y0, y1, n, color=LINE, width=1.0) -> None:
    """Kabza sargısı: x0..x1 genişliğinde, y0..y1 arasında n çapraz çizgi."""
    step = (y1 - y0) / n
    for i in range(n):
        y = y0 + step * (i + 0.5)
        g.line("M%g %g L%g %g" % (x0, y + step * 0.35, x1, y - step * 0.35), color, width)


def diag_open(g: Svg, angle=45.0, scale=1.0) -> None:
    """Silah çizimleri yerel dik çerçevede (ucu yukarı, merkez 32,32); burada çapraza döner."""
    g.open_g('transform="rotate(%g 32 32) translate(32 32) scale(%g) translate(-32 -32)"' % (angle, scale))


# ====================================================================================== SİLAHLAR
def weapon_kama() -> str:
    g = Svg("Kama: kısa, düz, iki ağızlı hançer; demir balçak, ahşap sap (Genel)")
    diag_open(g, 45, 1.0)
    # ağız
    g.path("M32 8 L36.2 16 L36 44 L28 44 L27.8 16 Z", g.grad(STEEL_DULL))
    g.line("M32 10 L32 43", "#6B7480", 1.1)
    g.line("M30 17 L30 42", "#FFFFFF", 0.9, 0.7)
    # balçak
    g.path("M21 44 H43 Q45 46 43 48 H21 Q19 46 21 44 Z", g.vgrad(IRON))
    # sap
    g.path("M28.8 48 H35.2 L35.6 60 H28.4 Z", g.grad(WOOD))
    wraps(g, 28.6, 35.4, 49, 60, 4, "#3A220E", 0.9)
    # topuz
    g.circle(32, 62.5, 3.4, g.rgrad(IRON))
    g.close_g()
    return g.text()


def weapon_pala() -> str:
    g = Svg("Pala: geniş, eğri ağız, uca doğru yelmanlı; pirinç balçak, kemik sap, kuş başı kabza (Sıradan)")
    diag_open(g, 45, 1.1)
    blade = ("M29 46 C27.5 34 28 20 33.5 4 "        # sırt (sol), uca kadar
             "C38.5 9 41.5 15 41.8 21 "              # yelman ucu
             "L38.6 25.5 "                           # yelman basamağı
             "C37 33 35.6 40 35.4 46 Z")
    g.path(blade, g.grad([(0, "#FFFFFF"), (0.35, "#D9DFE8"), (0.55, "#A0AABA"), (1, "#56606F")]))
    g.line("M31 44 C30 34 30.5 22 34.5 9", "#FFFFFF", 1.0, 0.75)
    g.line("M34.4 40 C34.8 33 36 27 38.4 23", "#5A6474", 0.9)
    # balçak: aşağı kıvrık uçlu, top başlı
    g.path("M19 46.5 C24 44.5 40 44.5 45 46.5 C45.5 48.5 44.5 49.5 43 49.5 C38 48.4 26 48.4 21 49.5 "
           "C19.5 49.5 18.5 48.5 19 46.5 Z", g.vgrad(BRASS))
    g.circle(18.6, 50.3, 2.3, g.rgrad(BRASS))
    g.circle(45.4, 50.3, 2.3, g.rgrad(BRASS))
    # sap ve kuş başı kabza
    g.path("M29.3 49.6 H34.7 L35 58 C35.2 61 33.5 63.5 30 64.5 C27.6 65 26.4 63.5 27.6 62.2 "
           "C29.2 60.8 29.4 59.5 29.3 57 Z", g.grad(BONE))
    g.line("M29.4 53 H34.8 M29.4 56.5 H34.9", "#8C7A5C", 0.9)
    g.path("M28.6 49.4 H35.4 V51.6 H28.6 Z", g.vgrad(BRASS), width=1)
    g.close_g()
    return g.text()


def weapon_yatagan() -> str:
    g = Svg("Yatağan: öne kıvrık ağız, altın kakmalı; gümüş bilezik, kulaklı kemik kabza (Nadir)")
    diag_open(g, 45, 1.1)
    blade = ("M35.4 45 C36.4 34 35.6 22 31.6 10 C30.8 7.4 29.8 5 28.6 2.5 "   # sırt (sağ) öne kıvrılır
             "C27.4 6 26.8 10 27.2 15 C27.8 24 29.6 34 29 45 Z")             # ağız (sol), içbükey
    g.path(blade, g.grad([(0, "#FFFFFF"), (0.4, "#DDE3EC"), (0.6, "#A4AFBF"), (1, "#5A6475")]))
    g.line("M30.6 43 C31.2 33 29.6 23 28.4 14", "#FFFFFF", 0.9, 0.8)
    # altın kakma
    g.line("M33.8 41 C34.4 34 33.8 27 32.2 21", "#E8B847", 1.1)
    for y, x in ((38, 34.2), (33, 34.1), (28, 33.4)):
        g.circle(x - 1.3, y, 0.7, "#F2CB5C", stroke="none")
    # bilezik (gümüş + altın)
    g.path("M27.6 45 H36.8 L37.4 50 H27 Z", g.grad(STEEL), width=1.2)
    g.line("M27.3 47.5 H37.1", "#E3B23C", 1.4)
    # kemik sap
    g.path("M28.2 50 H36.2 L35.6 57 H28.8 Z", g.grad(BONE))
    g.line("M28.6 53.5 H35.9", "#A6936F", 0.8)
    # kulaklar
    g.path("M28.8 57 C25 57.6 22.4 60.6 23.2 64.2 C25.8 62.4 28.4 61.8 32.2 62 "
           "C36 61.8 38.6 62.4 41.2 64.2 C42 60.6 39.4 57.6 35.6 57 Z", g.grad(BONE))
    g.path("M31 57.4 H33.4 L33.2 61.6 H31.2 Z", "#E3B23C", width=0.8)
    g.close_g()
    return g.text()


def weapon_ejder() -> str:
    g = Svg("Ejder kılıcı: uzun, ışıldayan iki ağızlı kılıç; kanat gibi kalkık altın balçak, yakut, altın kabza (Seçkin)")
    diag_open(g, 45, 1.1)
    # ışıltı
    g.path("M32 -6 L38.5 5 L38 47 L26 47 L25.5 5 Z", "#7CC8FF", stroke="none", extra='fill-opacity="0.18"')
    g.path("M32 -3 L37 6 L36.6 46 L27.4 46 L27 6 Z", "#A9DEFF", stroke="none", extra='fill-opacity="0.28"')
    # ağız
    g.path("M32 -4 L35.8 5 L35.4 46 L28.6 46 L28.2 5 Z", g.grad(STEEL_BLUE))
    g.path("M31.2 6 H32.8 L32.6 40 H31.4 Z", "#5577AA", stroke="none")
    for y in (12, 19, 26, 33):
        g.path("M31.3 %g L32.7 %g M31.3 %g L32.7 %g" % (y, y + 2, y + 2, y), stroke="#F7D46A", width=0.7)
    g.line("M29.6 6 L29.8 44", "#FFFFFF", 0.9, 0.9)
    # kanat balçak
    g.path("M32 43.5 C27 45 22 44 17.5 38.5 C16.6 41.6 17.6 45.4 20.5 47.6 C23 49.4 27.5 50 32 50.5 "
           "C36.5 50 41 49.4 43.5 47.6 C46.4 45.4 47.4 41.6 46.5 38.5 C42 44 37 45 32 43.5 Z", g.vgrad(GOLD))
    g.line("M20 41.8 C23 45 27 46.4 30 46.6 M44 41.8 C41 45 37 46.4 34 46.6", "#8A5617", 0.9)
    gem(g, 32, 47, 2.6)
    # kabza
    g.path("M29.4 50.5 H34.6 L34.4 60 H29.6 Z", g.grad([(0, "#7A1E1E"), (0.5, "#4A0E10"), (1, "#22060A")]))
    wraps(g, 29.3, 34.7, 51, 60, 4, "#F0C24F", 1.1)
    g.path("M32 59.5 L36.4 62.5 L32 67 L27.6 62.5 Z", g.vgrad(GOLD))
    gem(g, 32, 62.8, 1.6, "#2A9D5C", "#9CF5C0")
    g.close_g()
    return g.text()


def slot_weapon() -> str:
    g = Svg("Yuva: silah (demir balçaklı düz kılıç)")
    diag_open(g, 45, 1.08)
    g.path("M32 0 L35.6 8 L35.2 45 L28.8 45 L28.4 8 Z", g.grad(STEEL))
    g.line("M32 3 L32 43", "#6E7888", 1.0)
    g.line("M30 9 L30.2 43", "#FFFFFF", 0.8, 0.8)
    g.path("M19 45 H45 Q47.5 47 45 49 H19 Q16.5 47 19 45 Z", g.vgrad(IRON))
    g.path("M29.2 49 H34.8 L35 59 H29 Z", g.grad(LEATHER))
    wraps(g, 29, 35, 49.5, 59, 4, "#2C1708", 0.9)
    g.circle(32, 61.6, 3.2, g.rgrad(IRON))
    g.close_g()
    return g.text()


# ====================================================================================== KALKANLAR
def _ring_dashes(g: Svg, r, color, width, dash, cx=32, cy=32, opacity=1.0) -> None:
    op = ' stroke-opacity="%g"' % opacity if opacity < 1 else ""
    g.add('<circle cx="%g" cy="%g" r="%g" fill="none" stroke="%s" stroke-width="%g" stroke-dasharray="%s"%s/>'
          % (cx, cy, r, color, width, dash, op))


def shield_hasir() -> str:
    g = Svg("Hasır kalkan: sarmal örülmüş saz, ahşap göbek (Genel)")
    g.circle(32, 32, 26, g.rgrad(STRAW, 0.38, 0.32, 0.8))
    for r in (22.5, 18.5, 14.5, 10.5):
        g.circle(32, 32, r, "none", stroke="#7A5A22", width=0.9)
        _ring_dashes(g, r + 2, "#FFF0B8", 1.0, "2.2 2.6", opacity=0.55)
    g.circle(32, 32, 26, "none", stroke="#6E5020", width=2.4)
    g.circle(32, 32, 26, "none", width=W)
    g.circle(32, 32, 6.5, g.rgrad(WOOD))
    g.circle(30.4, 30.4, 1.6, "#E2B27A", stroke="none")
    return g.text()


def shield_kalkan() -> str:
    g = Svg("Kalkan: ahşap tahta, demir kasnak ve göbek, perçinli (Sıradan)")
    g.circle(32, 32, 26, g.rgrad(WOOD, 0.4, 0.35, 0.8))
    for x in (20, 26, 32, 38, 44):
        h = math.sqrt(max(0.0, 24 ** 2 - (x - 32) ** 2))
        g.line("M%g %g L%g %g" % (x, 32 - h, x, 32 + h), "#4A2C12", 0.9)
    g.circle(32, 32, 25, "none", stroke=g.rgrad(IRON), width=4)
    g.circle(32, 32, 26.6, "none", width=W)
    g.circle(32, 32, 23.2, "none", width=0.9)
    for i in range(10):
        a = i * math.pi / 5
        rivet(g, 32 + 25 * math.cos(a), 32 + 25 * math.sin(a), 1.1)
    g.circle(32, 32, 8, g.rgrad(IRON, 0.35, 0.3, 0.8))
    g.ellipse(29.5, 29.3, 2.6, 1.8, "#FFFFFF", stroke="none", extra='fill-opacity="0.6"')
    return g.text()


def shield_sarmal() -> str:
    g = Svg("Sarmal kalkan: renkli ipekle sarılmış sarmal sırık (Osmanlı kalkanı), çelik göbek, altın (Nadir)")
    g.circle(32, 32, 26, g.rgrad([(0, "#F7E3A8"), (0.6, "#C9A24E"), (1, "#7A5A20")], 0.4, 0.35, 0.8))
    # sarmal ipek bantlar
    colors = ["#C4302A", "#E8C04E", "#2C5AA0", "#E8C04E"]
    pts = []
    for i in range(300):
        t = i / 299
        a = t * 2 * math.pi * 5.2
        r = 7.5 + 17.5 * t
        pts.append((32 + r * math.cos(a), 32 + r * math.sin(a)))
    seg = len(pts) // 16
    for k in range(16):
        part = pts[k * seg:(k + 1) * seg + 1]
        d = "M" + " L".join("%.2f %.2f" % p for p in part)
        g.line(d, colors[k % 4], 2.2)
    for k in range(0, len(pts) - 1, 6):
        x, y = pts[k]
        g.circle(x, y, 0.45, "#FFF6D0", stroke="none")
    g.circle(32, 32, 26, "none", stroke=g.rgrad(GOLD), width=2.6)
    g.circle(32, 32, 27.3, "none", width=W)
    g.circle(32, 32, 24.4, "none", width=0.8)
    g.circle(32, 32, 8.4, g.rgrad(STEEL, 0.35, 0.3, 0.8))
    for i in range(8):
        a = i * math.pi / 4
        g.line("M%g %g L%g %g" % (32 + 3.2 * math.cos(a), 32 + 3.2 * math.sin(a), 32 + 7.4 * math.cos(a),
                                  32 + 7.4 * math.sin(a)), "#D7A63A", 1.0)
    g.circle(32, 32, 2.6, g.rgrad(GOLD))
    return g.text()


def shield_tunc() -> str:
    g = Svg("Tunç kalkan: dövme tunç, kabartma halkalar ve güneş deseni, altın göbek, yakut (Seçkin)")
    g.circle(32, 32, 28, "#FFD27A", stroke="none", extra='fill-opacity="0.25"')
    g.circle(32, 32, 26.5, g.rgrad(BRONZE, 0.38, 0.32, 0.85))
    g.circle(32, 32, 26.5, "none", width=W)
    g.circle(32, 32, 23.5, "none", stroke="#FFE0A0", width=1.0)
    g.circle(32, 32, 22.5, "none", stroke="#5E3412", width=1.0)
    for i in range(16):
        a = i * math.pi / 8
        rivet(g, 32 + 25 * math.cos(a), 32 + 25 * math.sin(a), 0.95, "#FFE6A8")
    # güneş ışınları (kabartma)
    for i in range(12):
        a = i * math.pi / 6
        a1, a2 = a - 0.13, a + 0.13
        p = (32 + 10 * math.cos(a1), 32 + 10 * math.sin(a1), 32 + 20.5 * math.cos(a), 32 + 20.5 * math.sin(a),
             32 + 10 * math.cos(a2), 32 + 10 * math.sin(a2))
        g.path("M%.2f %.2f L%.2f %.2f L%.2f %.2f Z" % p, g.grad(GOLD) if i % 2 == 0 else "#B06E2A", width=0.8)
    g.circle(32, 32, 10, "none", stroke="#FFE7A8", width=1.2)
    g.circle(32, 32, 8.2, g.rgrad(GOLD, 0.35, 0.3, 0.85))
    gem(g, 32, 32, 3.6)
    return g.text()


def slot_shield() -> str:
    g = Svg("Yuva: kalkan (ahşap, demir kasnak)")
    g.circle(32, 32, 26, g.rgrad(LEATHER, 0.4, 0.35, 0.8))
    g.circle(32, 32, 25, "none", stroke=g.rgrad(IRON), width=4)
    g.circle(32, 32, 26.6, "none", width=W)
    g.circle(32, 32, 23.2, "none", width=0.9)
    g.path("M32 9 V55 M9 32 H55", stroke="#3A200C", width=1.0)
    g.circle(32, 32, 8, g.rgrad(IRON, 0.35, 0.3, 0.8))
    return g.text()


# ====================================================================================== ZIRHLAR
TORSO = ("M20 8 C23 10 27 12 32 12 C37 12 41 10 44 8 L54 13 C56 18 56 24 54 28 L49 27 L48 56 "
         "C40 59 24 59 16 56 L15 27 L10 28 C8 24 8 18 10 13 Z")
NECK = "M24 9.5 C26 16 38 16 40 9.5"


def torso_clip(g: Svg) -> None:
    """Gövde desenini (dikiş, halka, pul) gövdenin içine kırpar."""
    g.defs.append('<clipPath id="torso"><path d="%s"/></clipPath>' % TORSO)
    g.open_g('clip-path="url(#torso)"')


def armor_deri() -> str:
    g = Svg("Deri zırh: dikişli deri yelek, omuz kayışları, kemer (Genel)")
    g.path(TORSO, g.grad(LEATHER))
    g.path("M17 27 C24 29 40 29 47 27", stroke="#3A1F0A", width=1)
    g.line("M32 16 V56", "#3A1F0A", 1)
    g.add('<path d="M22 18 C21 30 21 44 22 54 M42 18 C43 30 43 44 42 54" fill="none" stroke="#E8C79A" '
          'stroke-width="0.8" stroke-dasharray="1.6 1.6"/>')
    g.path(NECK, g.vgrad(DARK_LEATHER))
    g.path("M15.5 44 H48.5 V49 H15.5 Z", g.vgrad(DARK_LEATHER))
    g.path("M29 43.5 H35 V49.5 H29 Z", "none", stroke="#C9A060", width=1.4)
    return g.text()


def armor_kece() -> str:
    g = Svg("Keçe zırh: kapitone, kalın keçe; kumaş yaka (Sıradan)")
    g.path(TORSO, g.grad([(0, "#E6DCC4"), (0.5, "#BFAE88"), (1, "#7C6C4E")]))
    # kapitone (baklava dikiş)
    torso_clip(g)
    g.open_g('fill="none" stroke="#6E5E40" stroke-width="0.8"')
    for k in range(-6, 8):
        x = 16 + k * 6
        g.add('<path d="M%g 14 L%g 58"/>' % (x, x + 26))
        g.add('<path d="M%g 14 L%g 58"/>' % (x + 26, x))
    g.close_g()
    g.close_g()
    g.path(TORSO, "none")
    g.path(NECK, g.vgrad([(0, "#4E77B5"), (1, "#22406E")]))
    g.path("M15.4 50 C24 52.5 40 52.5 48.6 50 L48.5 55.5 C40 58.5 24 58.5 15.5 55.5 Z",
           g.vgrad([(0, "#4E77B5"), (1, "#22406E")]))
    return g.text()


def armor_zincir() -> str:
    g = Svg("Zincir zırh: örme halkalı çelik gömlek, deri yaka ve kemer (Nadir)")
    g.path(TORSO, g.grad(STEEL_DULL))
    torso_clip(g)
    g.open_g('fill="none" stroke="#4C545E" stroke-width="0.7"')
    for row in range(16):
        y = 14 + row * 2.8
        off = 1.6 if row % 2 else 0
        x = 9 + off
        while x < 56:
            g.add('<path d="M%.1f %.1f a1.6 1.4 0 0 0 3.2 0"/>' % (x, y))
            x += 3.2
    g.close_g()
    g.close_g()
    g.path(TORSO, "none")
    g.path(NECK, g.vgrad(LEATHER))
    g.path("M15.6 45 C24 47 40 47 48.4 45 L48.3 50 C40 52 24 52 15.7 50 Z", g.vgrad(LEATHER))
    g.path("M29.2 45.4 H34.8 V51 H29.2 Z", "none", stroke="#D9D0BC", width=1.3)
    return g.text()


def armor_pullu() -> str:
    g = Svg("Pullu zırh: üst üste pullar, altın kenarlı; kırmızı astar, altın yaka ve tokalı kemer (Seçkin)")
    g.path(TORSO, g.grad(RED))
    # pullar
    torso_clip(g)
    rows = 9
    for row in range(rows):
        y = 15 + row * 4.4
        off = 2.4 if row % 2 else 0
        x = 11 + off
        while x < 54:
            fill = "url(#scale)"
            g.path("M%.1f %.1f h4.8 v3 c0 2.6 -2.4 3.6 -2.4 3.6 c0 0 -2.4 -1 -2.4 -3.6 Z" % (x, y), fill,
                   stroke="#3A2A12", width=0.6)
            x += 4.8
    g.defs.append('<linearGradient id="scale" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#FFFFFF"/>'
                  '<stop offset="0.5" stop-color="#B8C0CC"/><stop offset="1" stop-color="#5A6270"/></linearGradient>')
    g.close_g()
    g.add('<path d="%s" fill="none" stroke="%s" stroke-width="2.2"/>' % (TORSO, "#E8B847"))
    g.path(TORSO, "none")
    g.path(NECK, g.vgrad(GOLD))
    g.path("M15.6 47 C24 49 40 49 48.4 47 L48.3 52.5 C40 54.5 24 54.5 15.7 52.5 Z", g.vgrad(GOLD))
    gem(g, 32, 50.2, 2.4)
    return g.text()


def slot_armor() -> str:
    g = Svg("Yuva: zırh (çelik göğüslük)")
    g.path(TORSO, g.grad(STEEL_DULL))
    g.line("M32 14 V56", "#5A626C", 1)
    g.path("M17 27 C24 29 40 29 47 27", stroke="#5A626C", width=1)
    g.path(NECK, g.vgrad(LEATHER))
    g.path("M15.5 44 H48.5 V49 H15.5 Z", g.vgrad(LEATHER))
    return g.text()


# ====================================================================================== MİĞFERLER
def helm_kece_kulah() -> str:
    g = Svg("Keçe külah: yuvarlak tepeli, kıvrık kenarlı keçe başlık (Genel)")
    g.path("M14 44 C14 26 20 10 32 9 C44 10 50 26 50 44 Z", g.grad([(0, "#F4EBD6"), (0.55, "#D2C19C"), (1, "#8E7C58")]))
    g.line("M24 14 C21 24 20 34 20.5 43", "#FFFFFF", 1.0, 0.6)
    g.line("M32 10 C33.5 20 34 31 33.6 42", "#8E7C58", 0.9)
    g.circle(32, 9.4, 2.4, g.rgrad([(0, "#E0CDA4"), (1, "#7C6A48")]), width=1.1)
    g.path("M11 43 C18 40 46 40 53 43 C54 46 53.5 49 52 51 C44 48.5 20 48.5 12 51 C10.5 49 10 46 11 43 Z",
           g.vgrad([(0, "#B89C6C"), (1, "#6E5630")]))
    g.add('<path d="M14 47.4 C24 45 40 45 50 47.4" fill="none" stroke="#F0DDB0" stroke-width="0.8" '
          'stroke-dasharray="1.5 1.5"/>')
    return g.text()


def helm_bork() -> str:
    g = Svg("Börk: uzun beyaz keçe başlık, arkaya sarkan yatırma, altın alın levhası ve kaşıklık (Sıradan)")
    # yatırma (arkada sarkan kısım)
    g.path("M38 12 C48 12 54 20 55 34 C55.5 42 54 50 51 56 C48 54 46.5 46 46 38 C45.5 30 43 22 38 18 Z",
           g.grad([(0, "#E7DFCF"), (1, "#A39A86")]))
    # gövde
    g.path("M18 50 L20 14 C20 9 27 6 33 7 C38 8 41 11 41 15 L43 50 Z", g.grad(FELT))
    g.line("M24 13 L22.6 48", "#FFFFFF", 1.0, 0.7)
    # alın levhası + kaşıklık
    g.path("M16 44 C24 41.6 36 41.6 45 44 L45.4 52 C36 49.8 24 49.8 15.6 52 Z", g.vgrad(GOLD))
    g.path("M28.4 26 C28.4 23 35.6 23 35.6 26 L34.6 43 H29.4 Z", g.grad(BRASS))
    gem(g, 32, 29, 1.8, "#2C5AA0", "#9CC4FF")
    g.line("M18 48 C26 46 36 46 43.6 48", "#8A5617", 0.8)
    return g.text()


def helm_sivri() -> str:
    g = Svg("Sivri miğfer: konik çelik, burunluk, perçinli kenar, arkada zincir (Nadir)")
    # zincir peçe
    g.path("M13 38 C12 47 14 55 20 58 L44 58 C50 55 52 47 51 38 Z", g.grad(STEEL_DULL))
    g.open_g('fill="none" stroke="#4C545E" stroke-width="0.6"')
    for row in range(7):
        y = 41 + row * 2.4
        x = 13 + (1.4 if row % 2 else 0)
        while x < 50:
            g.add('<path d="M%.1f %.1f a1.4 1.2 0 0 0 2.8 0"/>' % (x, y))
            x += 2.8
    g.close_g()
    g.path("M13 38 C12 47 14 55 20 58 L44 58 C50 55 52 47 51 38 Z", "none")
    g.path("M12.5 40 C12.5 28 20 15 32 3 C44 15 51.5 28 51.5 40 Z", g.grad(STEEL))
    g.line("M32 4 V39", "#6E7888", 0.9)
    g.line("M27 12 C22 20 19 28 18.5 38", "#FFFFFF", 1.1, 0.8)
    g.path("M11.5 37 H52.5 V42.5 H11.5 Z", g.vgrad(IRON))
    for x in (15, 21, 27, 37, 43, 49):
        rivet(g, x, 39.8, 1.0)
    g.path("M29.8 37 H34.2 L33.6 55 L32 57 L30.4 55 Z", g.grad(STEEL))
    return g.text()


def helm_sorguclu() -> str:
    g = Svg("Sorguçlu miğfer: oluklu çelik kubbe, altın kakma, sorguç tüyü, burunluk ve yanaklıklar (Seçkin)")
    g.open_g('transform="translate(1.6 5.2) scale(0.95)"')
    # sorguç tüyleri
    g.path("M33 12 C30 6 31 1 35 -1 C34 4 37 6 38.5 9 C40 3 44 1 47 1 C43 4 42 9 38 13 Z",
           g.grad([(0, "#FFFFFF"), (0.6, "#E4DCD0"), (1, "#9A8E7E")]), width=1.1)
    g.path("M35 12.5 C36 7 39 4 42.5 3.5 C40 7 39 10 37.5 13 Z", "#C4302A", width=0.8)
    # yanaklıklar
    g.path("M14 38 L13 52 C15 55 19 55 21 52 L22 40 Z", g.grad(STEEL), width=1.2)
    g.path("M50 38 L51 52 C49 55 45 55 43 52 L42 40 Z", g.grad(STEEL), width=1.2)
    rivet(g, 17, 46, 0.9, "#F0C24F")
    rivet(g, 47, 46, 0.9, "#F0C24F")
    # kubbe
    g.path("M12 40 C12 24 20 13 32 12 C44 13 52 24 52 40 Z", g.grad(STEEL))
    g.open_g('fill="none" stroke="#5E6878" stroke-width="0.8"')
    for x0, x1 in ((19, 26), (25, 29.5), (39, 34.5), (45, 38)):
        g.add('<path d="M%g 39 C%g 28 %g 20 %g 14"/>' % (x0, x0 + (x1 - x0) * 0.3, x1, 32 + (x1 - 32) * 0.3))
    g.close_g()
    g.add('<path d="M15 31 C22 27 42 27 49 31" fill="none" stroke="#E3B23C" stroke-width="1.6"/>')
    g.add('<path d="M15 31 C22 27 42 27 49 31" fill="none" stroke="#7A4C12" stroke-width="0.5" '
          'stroke-dasharray="1 2"/>')
    # sorguç yuvası
    g.path("M30 9 H34.4 L35 14 H29.4 Z", g.vgrad(GOLD), width=1)
    gem(g, 32.2, 11.6, 1.3, "#2A9D5C", "#9CF5C0")
    # alın şeridi
    g.path("M11 37.5 H53 V43 H11 Z", g.vgrad(GOLD))
    for x in (16, 24, 40, 48):
        g.circle(x, 40.2, 1.0, "#FFF2B0", stroke="none")
    # burunluk
    g.path("M29.6 33 H34.4 L33.8 53 L32 55.5 L30.2 53 Z", g.grad(STEEL), width=1.2)
    g.path("M28.8 32 H35.2 L34.6 36 H29.4 Z", g.vgrad(GOLD), width=1)
    gem(g, 32, 41, 2.2)
    g.close_g()
    return g.text()


def slot_helmet() -> str:
    g = Svg("Yuva: miğfer (çelik, burunluk)")
    g.path("M12.5 42 C12.5 26 20 13 32 12 C44 13 51.5 26 51.5 42 Z", g.grad(STEEL_DULL))
    g.line("M26 16 C21 23 19 31 18.5 40", "#FFFFFF", 1.0, 0.6)
    g.path("M11.5 39 H52.5 V44.5 H11.5 Z", g.vgrad(IRON))
    g.path("M29.8 39 H34.2 L33.6 56 L32 58 L30.4 56 Z", g.grad(STEEL_DULL))
    g.path("M30 8 L34 8 L33 13 H31 Z", g.vgrad(IRON), width=1)
    return g.text()


# ====================================================================================== AT BAŞLARI
HEAD = ("M15 63 C14 47 17 29 27.5 15.5 L28.6 6.5 L33.4 13 "
        "C40 14.6 46.5 20.5 50.5 27.5 C53.5 32.5 57.5 37 57.4 41.6 C57.3 45.6 53.4 47.6 49.4 46.4 "
        "C45.6 45.6 42.6 44.4 40.4 42.6 C37.4 41 35.4 43 34.6 47 C33.8 52.5 35.6 58.5 38.4 63 Z")
EAR_BACK = "M25.4 16.5 L24.6 7.8 L29.4 13.6 Z"
MANE = ("M27.5 15.5 C23.5 18 19 26 16 34 C14 40 12.5 48 11.6 56 L9.8 63 L15 63 C14 47 17 29 27.5 15.5 Z")
JAW = "M35.4 25 C32.6 31 33 38 38.6 41.8"


def horse_head(comment, coat, dark, mane, muzzle=None, blaze=False, bridle=None, collar=None, extras=None,
               mule=False) -> str:
    g = Svg(comment)
    g.open_g('transform="translate(1.6 3.2) scale(0.95)"')
    body = g.grad([(0, coat[0]), (0.55, coat[1]), (1, coat[2])], 0.2, 0, 0.9, 1)
    head = HEAD
    ear_back = EAR_BACK
    if mule:   # uzun kulaklar, kısa dik yele
        head = head.replace("L28.6 6.5 L33.4 13", "L27 0.5 C29.5 1 32 8 33.4 13")
        ear_back = "M25.4 16.5 L22.6 2 C25 2.6 28 9 29.4 13.6 Z"
    g.path(ear_back, dark)
    if mule:
        g.path("M27.5 15.5 C24 18.5 19.5 26 16.6 34 C14.8 40 13.6 48 13 56 L12.5 63 L15 63 C14 47 17 29 27.5 15.5 Z",
               mane)
    else:
        g.path(MANE, mane)
    g.path(head, body)
    # yanak ve çene gölgesi
    g.path("M34.6 47 C33.8 52.5 35.6 58.5 38.4 63 L30 63 C29 56 30 49 33 44 Z", dark, stroke="none",
           extra='fill-opacity="0.35"')
    g.line(JAW, dark, 1.4)
    if muzzle:
        g.path("M51.5 33.4 C54 36 57.5 38 57.4 41.6 C57.3 45.6 53.4 47.6 49.4 46.4 C46.2 45.8 46 41 47.4 38 Z",
               muzzle, stroke="none")
    if blaze:
        g.path("M36 17.5 C40 19 45 24 48 29.5 C51 34.5 53.6 37.6 54.6 40 C52 39.6 49.6 36.6 47 32.6 "
               "C44 27.6 40.4 22.6 35.2 19.6 Z", "#FFFFFF", stroke="none", extra='fill-opacity="0.9"')
    g.path(head, "none")
    # yele perçemi
    if not mule:
        g.path("M29 12.8 C32.5 13.4 35 15.6 36.6 19.2 C33.6 18 31 17.6 28.6 17.4 Z", mane, width=1)
    # göz
    g.ellipse(40.2, 23.6, 2.2, 1.7, "#1A0F08", width=0.8)
    g.circle(39.5, 23, 0.7, "#FFFFFF", stroke="none")
    g.line("M37.8 21.6 C39.4 20.6 41.6 20.6 42.8 22", dark, 0.8)
    # burun deliği ve ağız
    g.path("M53.4 37.4 C55 37.4 55.8 38.6 55.2 39.8", stroke=LINE, width=1.2)
    g.line("M56.6 44 C54.6 44.6 52 44.4 50.2 43.6", LINE, 0.9)
    if bridle:
        b, metal = bridle
        g.path("M33.6 14.6 C35 22 37.4 30 41 36.6 L50.4 34.4 C51.8 37.6 52.6 41.4 52 44.2 L45.4 44.8", stroke=LINE,
               width=3.2)
        g.path("M33.6 14.6 C35 22 37.4 30 41 36.6 L50.4 34.4 C51.8 37.6 52.6 41.4 52 44.2 L45.4 44.8", stroke=b,
               width=2.0)
        g.path("M30.2 14.4 C32.6 15.8 35.8 16.6 38.6 16.4", stroke=LINE, width=3)
        g.path("M30.2 14.4 C32.6 15.8 35.8 16.6 38.6 16.4", stroke=b, width=1.8)
        g.circle(41, 36.6, 1.6, metal, width=0.8)
        g.circle(47.4, 44.6, 1.4, metal, width=0.8)
        g.circle(34.6, 16.2, 1.1, metal, width=0.7)
    if collar:
        g.path("M14.6 56 C21 52.6 31 51.6 35.8 55 L37.6 61.4 C31 58.6 21 59.2 15.2 62.6 Z", collar)
    if extras:
        extras(g)
    g.close_g()
    return g.text()


def _tassel(g: Svg, x, y, color) -> None:
    g.path("M%g %g L%g %g" % (x, y, x, y + 3), stroke=LINE, width=1)
    g.path("M%g %g L%g %g L%g %g Z" % (x - 1.8, y + 7, x, y + 2.4, x + 1.8, y + 7), color, width=0.8)


def mount_katir() -> str:
    return horse_head("Katır: boz, uzun kulaklı, ip yular (Genel)",
                      ("#B9A48C", "#8E7964", "#5C4C3C"), "#4A3C2E", "#3E3228", muzzle="#D9CDBA",
                      bridle=("#C9B48A", "#8C7A5A"), mule=True)


def mount_yuk_ati() -> str:
    def extras(g: Svg) -> None:
        pass
    return horse_head("Yük atı: koyu doru, kara yele, deri yular, keçe boyunluk (Sıradan)",
                      ("#8A5A36", "#5E3A22", "#341E10"), "#26150A", "#1C120C", muzzle="#4A3020",
                      bridle=("#3A2414", "#B9BEC4"), collar=g_collar_plain(), extras=extras)


def g_collar_plain() -> str:
    return "#6E7A4A"


def mount_akinci_ati() -> str:
    def extras(g: Svg) -> None:
        _tassel(g, 41, 37.6, "#C4302A")
        for x, y in ((19, 56.6), (25, 55.2), (31, 55.4)):
            g.circle(x, y, 1.3, "#E8C04E", width=0.7)
    return horse_head("Akıncı atı: al doru, akıtmalı, kırmızı dizgin, püsküllü kırmızı boyunluk (Nadir)",
                      ("#D98A4A", "#A5552A", "#5E2A12"), "#4A1E0C", "#3A1A0C", blaze=True,
                      bridle=("#C4302A", "#E8C04E"), collar="#B02A23", extras=extras)


def mount_kuheylan() -> str:
    def extras(g: Svg) -> None:
        _tassel(g, 41, 37.6, "#2C5AA0")
        _tassel(g, 47.4, 45.6, "#C4302A")
        gem(g, 34.6, 16.2, 1.5, "#2A9D5C", "#9CF5C0")
        for x, y in ((18, 57), (23.5, 55.4), (29, 55.2), (34, 56.4)):
            g.circle(x, y, 1.4, g.rgrad(GOLD), width=0.7)
        # nazarlık / hilal
        g.path("M26 60.5 C24 63.5 27 66 30 64.4 C27.6 64.2 26.6 62.6 26 60.5 Z", "#F0C24F", width=0.7)
    return horse_head("Küheylan: kır (beyaz) Arap atı, altın dizgin, mücevherli koşum, mavi-kırmızı püskül (Seçkin)",
                      ("#FFFFFF", "#E3E6EA", "#9EA6B2"), "#6E7682", "#C9CED6", muzzle="#B8B2B4",
                      bridle=("#E8B847", "#FFF2B0"), collar="#2C5AA0", extras=extras)


def slot_mount() -> str:
    return horse_head("Yuva: binek (doru at başı, deri yular)",
                      ("#B87A48", "#8A5530", "#4E2C14"), "#3A1E0C", "#24140A",
                      bridle=("#4A2C14", "#C9CED6"))


def herd_at() -> str:
    return horse_head("At (sürü): açık kula, kırmızı yular",
                      ("#F2CE8A", "#D39A52", "#8A5A26"), "#6E4A20", "#5A3C1C", muzzle="#B08458",
                      bridle=("#C4302A", "#E8C04E"))


# ====================================================================================== SIĞIR, KOYUN
def herd_sigir() -> str:
    g = Svg("Sığır (sürü): önden baş, kahverengi-beyaz, boynuzlu")
    g.path("M14 20 C10 16 6 16 3 18 C5 23 10 25 16 25 Z", g.grad([(0, "#B9876A"), (1, "#6E4A34")]))
    g.path("M50 20 C54 16 58 16 61 18 C59 23 54 25 48 25 Z", g.grad([(0, "#B9876A"), (1, "#6E4A34")]))
    g.path("M19 14 C15 10 13 5 15 2 C17 6 20 9 24 11 Z", g.vgrad(BONE))
    g.path("M45 14 C49 10 51 5 49 2 C47 6 44 9 40 11 Z", g.vgrad(BONE))
    g.path("M16 16 C18 10 25 8 32 8 C39 8 46 10 48 16 C49 26 46 36 44 44 L20 44 C18 36 15 26 16 16 Z",
           g.grad([(0, "#B07040"), (0.5, "#8A5230"), (1, "#4E2A14")]))
    g.path("M27 10 C30 15 31 22 32 30 C33 22 34 15 37 10 C35 9 29 9 27 10 Z", "#F7F2E6", stroke="none")
    g.path("M16 16 C18 10 25 8 32 8 C39 8 46 10 48 16 C49 26 46 36 44 44 L20 44 C18 36 15 26 16 16 Z", "none")
    g.path("M19 40 C19 34 25 32 32 32 C39 32 45 34 45 40 C45 50 40 56 32 56 C24 56 19 50 19 40 Z",
           g.vgrad([(0, "#F2C2B0"), (1, "#C08470")]))
    g.ellipse(26.5, 44, 2.3, 3, "#5A2A20", width=0.8)
    g.ellipse(37.5, 44, 2.3, 3, "#5A2A20", width=0.8)
    g.line("M26 51 C30 53 34 53 38 51", LINE, 1)
    g.ellipse(23.5, 24, 2.2, 2.6, "#1A0F08", width=0.8)
    g.ellipse(40.5, 24, 2.2, 2.6, "#1A0F08", width=0.8)
    g.circle(22.9, 23.2, 0.7, "#FFFFFF", stroke="none")
    g.circle(39.9, 23.2, 0.7, "#FFFFFF", stroke="none")
    return g.text()


def herd_koyun() -> str:
    g = Svg("Koyun (sürü): önden baş, kıvırcık beyaz yün, kara yüz")
    for cx, cy, r in ((20, 16, 8), (32, 11, 9), (44, 16, 8), (14, 27, 7), (50, 27, 7), (24, 24, 8), (40, 24, 8)):
        g.circle(cx, cy, r, g.rgrad(WOOL, 0.35, 0.3, 0.9), width=1.8)
    g.path("M13 30 C7 29 3 32 2 35 C7 38 12 37 16 34 Z", "#3A2E28")
    g.path("M51 30 C57 29 61 32 62 35 C57 38 52 37 48 34 Z", "#3A2E28")
    g.path("M22 26 C22 20 27 18 32 18 C37 18 42 20 42 26 C42 38 39 50 32 56 C25 50 22 38 22 26 Z",
           g.vgrad([(0, "#4A3C34"), (1, "#1E1612")]))
    g.circle(32, 19.5, 6, g.rgrad(WOOL, 0.35, 0.3, 0.9), width=1.4)
    g.ellipse(27, 31, 2, 2.4, "#F2E6C0", width=0.8)
    g.ellipse(37, 31, 2, 2.4, "#F2E6C0", width=0.8)
    g.circle(27, 31.3, 1, "#1A0F08", stroke="none")
    g.circle(37, 31.3, 1, "#1A0F08", stroke="none")
    g.path("M29 49 C31 50.5 33 50.5 35 49", stroke="#B0A090", width=1)
    return g.text()


# ====================================================================================== ÇANTALAR
def bag_bez_torba() -> str:
    g = Svg("Bez torba: keten çuval, ip bağlı, yamalı (Genel)")
    g.path("M24 14 C21 10 22 6 26 7 C28 4 36 4 38 7 C42 6 43 10 40 14 Z", g.vgrad(CLOTH))
    g.path("M24 16 C14 22 9 34 10 46 C11 56 20 60 32 60 C44 60 53 56 54 46 C55 34 50 22 40 16 Z",
           g.grad(CLOTH))
    g.line("M20 26 C17 34 16 42 18 50", "#FFFFFF", 1.2, 0.5)
    g.line("M30 20 C28 30 28 42 31 56 M38 22 C41 32 42 44 40 54", "#9C8660", 0.8)
    g.path("M23 14.5 C28 17.5 36 17.5 41 14.5 L41.6 18 C36 21 28 21 22.4 18 Z", g.vgrad(STRAW))
    g.path("M30 18.5 C27 22 25 26 26 29", stroke="#8C6A2A", width=1.4)
    g.path("M37 36 H47 V46 H37 Z", g.grad([(0, "#B8A47A"), (1, "#7E6C48")]), width=1)
    g.add('<path d="M36.5 35.5 H47.5 V46.5 H36.5 Z" fill="none" stroke="#3A2A12" stroke-width="0.6" '
          'stroke-dasharray="1.2 1.2"/>')
    return g.text()


def bag_deri_canta() -> str:
    g = Svg("Deri çanta: kapaklı, tokalı deri heybe, omuz kayışı (Sıradan)")
    g.path("M16 24 C16 8 48 8 48 24", stroke=LINE, width=4.4)
    g.path("M16 24 C16 8 48 8 48 24", stroke="#6E4020", width=2.6)
    g.path("M10 24 H54 L52 56 C52 58 50 60 48 60 H16 C14 60 12 58 12 56 Z", g.grad(LEATHER))
    g.add('<path d="M13.5 27 L15 56 M50.5 27 L49 56" fill="none" stroke="#E8C79A" stroke-width="0.7" '
          'stroke-dasharray="1.4 1.4"/>')
    g.path("M9 22 H55 V30 C55 40 46 44 32 44 C18 44 9 40 9 30 Z", g.grad(DARK_LEATHER))
    g.add('<path d="M12 25 V30 C12 38 20 41 32 41 C44 41 52 38 52 30 V25" fill="none" stroke="#C9A070" '
          'stroke-width="0.7" stroke-dasharray="1.4 1.4"/>')
    g.path("M29.5 38 H34.5 V52 H29.5 Z", g.vgrad(DARK_LEATHER), width=1)
    g.path("M27.6 44 H36.4 V50.4 H27.6 Z", "none", stroke="#D9C9A8", width=1.6)
    g.path("M27.6 44 H36.4 V50.4 H27.6 Z", "none", stroke=LINE, width=0.6)
    return g.text()


def _kilim(g: Svg, x0, y0, x1, y1) -> None:
    cx = (x0 + x1) / 2
    cy = (y0 + y1) / 2
    w = (x1 - x0) * 0.32
    h = (y1 - y0) * 0.3
    g.path("M%g %g L%g %g L%g %g L%g %g Z" % (cx, cy - h, cx + w, cy, cx, cy + h, cx - w, cy), g.vgrad(GOLD),
           width=0.8)
    g.path("M%g %g L%g %g L%g %g L%g %g Z" % (cx, cy - h * 0.5, cx + w * 0.5, cy, cx, cy + h * 0.5, cx - w * 0.5, cy),
           "#2C5AA0", width=0.6)
    for y in (y0 + 2.6, y1 - 2.6):
        x = x0 + 2
        while x < x1 - 2:
            g.path("M%g %g l1.6 -1.6 l1.6 1.6 l-1.6 1.6 Z" % (x, y), "#F0C24F", stroke="none")
            x += 4


def bag_sirma_heybe() -> str:
    g = Svg("Sırma heybe: kırmızı kilim dokulu çifte heybe, sırma (altın tel) işlemeli, püsküllü (Nadir)")
    g.path("M25 6 H39 V24 H25 Z", g.grad(RED_LEATHER))
    _kilim(g, 25, 6, 39, 24)
    for x0, x1 in ((5, 31), (33, 59)):
        g.path("M%g 20 H%g V54 C%g 57 %g 59 %g 59 H%g C%g 59 %g 57 %g 54 Z"
               % (x0, x1, x1, x1 - 2, x1 - 4, x0 + 4, x0 + 2, x0, x0), g.grad(RED_LEATHER))
        _kilim(g, x0, 20, x1, 58)
        g.add('<path d="M%g 22.5 H%g V56.5 H%g Z" fill="none" stroke="#F0C24F" stroke-width="0.7" '
              'stroke-dasharray="1.2 1"/>' % (x0 + 2.5, x1 - 2.5, x0 + 2.5))
    for x in (7, 29, 35, 57):
        _tassel(g, x, 57, "#F0C24F")
    return g.text()


def bag_ganimet() -> str:
    g = Svg("Ganimet heybesi: altınla taşan işlemeli heybe, mücevherler, inci dizisi (Seçkin)")
    g.circle(32, 34, 29, "#FFD66A", stroke="none", extra='fill-opacity="0.18"')
    g.path("M12 26 C8 36 8 50 14 56 C20 61 44 61 50 56 C56 50 56 36 52 26 Z", g.grad(RED_LEATHER))
    g.path("M14 40 C24 44 40 44 50 40", stroke="#F0C24F", width=1.6)
    g.path("M14 40 C24 44 40 44 50 40", stroke="#7A4C12", width=0.5)
    gem(g, 32, 49, 3, "#2A9D5C", "#9CF5C0")
    for x in (21, 43):
        gem(g, x, 47.5, 1.8, "#2C5AA0", "#9CC4FF")
    # taşan altınlar
    coins = [(18, 24, 5), (27, 20, 5.5), (37, 19, 5.5), (46, 23, 5), (22, 15, 4.6), (32, 12, 5), (42, 14, 4.6),
             (32, 24, 5)]
    for x, y, r in coins:
        g.ellipse(x, y, r, r * 0.8, g.rgrad(GOLD, 0.35, 0.3, 0.9), width=1)
        g.ellipse(x, y, r * 0.55, r * 0.42, "none", stroke="#B07A20", width=0.7)
    gem(g, 27, 11, 2.4)
    gem(g, 40, 25, 2.0, "#8E44AD", "#E0B0FF")
    # inci dizisi
    for i in range(7):
        t = i / 6
        x = 49 + 8 * t
        y = 28 + 18 * t * t
        g.circle(x, y, 1.4, "#FFFFFF", width=0.6)
    g.path("M10 27 C20 30 44 30 54 27 L54 23 C44 26 20 26 10 23 Z", g.vgrad(GOLD))
    return g.text()


def slot_bag() -> str:
    g = Svg("Yuva: çanta (büzgülü deri kese)")
    g.path("M24 18 C13 23 9 35 10 46 C11 56 20 60 32 60 C44 60 53 56 54 46 C55 35 51 23 40 18 Z", g.grad(LEATHER))
    g.path("M24 18 C22 12 25 8 28 9 C30 5 34 5 36 9 C39 8 42 12 40 18 Z", g.vgrad(LEATHER))
    g.path("M22.5 18 C28 21.5 36 21.5 41.5 18", stroke=LINE, width=3)
    g.path("M22.5 18 C28 21.5 36 21.5 41.5 18", stroke="#D9C49A", width=1.6)
    g.line("M19 28 C16 36 16 44 18 50", "#E0A878", 1.2, 0.6)
    return g.text()


# ====================================================================================== AYAKKABILAR
def boot_carik() -> str:
    g = Svg("Çarık: ham deri, çapraz sırımlı, yün dolaklı (Genel)")
    g.path("M18 8 H34 L35 40 H17 Z", g.grad(FELT))
    for y in (13, 19, 25, 31, 37):
        g.line("M17.5 %g L34.5 %g" % (y, y - 4), "#5C3818", 1.6)
    g.path("M14 40 C14 36 36 36 38 40 C46 41 54 44 57 48 C58.5 51 57 54 54 54 H14 C12 54 12 50 14 40 Z",
           g.grad([(0, "#D9A878"), (0.5, "#A67442"), (1, "#5E3A1A")]))
    g.path("M12.5 53.5 H55 C57 53.5 58 55 57 57 H13 C12 57 11.6 55 12.5 53.5 Z", "#3A2410", width=1)
    for x in (22, 28, 34, 40):
        g.line("M%g 40.5 L%g 50" % (x, x + 5), "#3A2410", 1.1)
        g.line("M%g 40.5 L%g 50" % (x + 5, x), "#3A2410", 1.1)
    return g.text()


def boot_mest() -> str:
    g = Svg("Mest: yumuşak sarı sahtiyan, bilekte (Sıradan)")
    g.path("M18 22 C22 20 32 20 36 22 L36 38 C44 39 53 42 57 47 C59 51 57 55 52 55 H16 C13 55 13 50 14 44 "
           "C15 36 16 28 18 22 Z", g.grad([(0, "#F7DC7E"), (0.5, "#D9A93A"), (1, "#8A6418")]))
    g.path("M17.6 21 C22 18.6 32 18.6 36.4 21 L36.4 25 C32 23 22 23 17.4 25 Z", g.vgrad([(0, "#B0302A"), (1, "#6E1414")]))
    g.path("M14.4 52.6 H54 C57 52.6 58 54 57.2 56 C57 57 55 57.6 53 57.6 H15 C13.4 57.6 13 55 14.4 52.6 Z",
           "#4A3010", width=1)
    g.add('<path d="M36 40 C42 41 50 44 54 48" fill="none" stroke="#7A5410" stroke-width="0.7" '
          'stroke-dasharray="1.3 1.3"/>')
    g.line("M21 27 C20 34 19 42 19 50", "#FFF4C0", 1.2, 0.6)
    return g.text()


def boot_cizme() -> str:
    g = Svg("Çizme: dize kadar kara deri, kalın taban ve topuk (Nadir)")
    g.path("M18 6 C24 5 32 5 37 6 L37 38 C45 39 53 42 57 47 C59 51 57 55 52 55 H24 L22 58 H15 L15 52 "
           "C15 40 16 22 18 6 Z", g.grad(DARK_LEATHER))
    g.path("M17 4 H38 V12 C32 10.6 23 10.6 17 12 Z", g.vgrad([(0, "#A67442"), (1, "#5C3818")]))
    g.line("M21.5 14 C20.5 26 20 40 20 50", "#C9A070", 1.2, 0.6)
    g.path("M24 52.6 H54 C57 52.6 58 54 57.2 56 C57 57 55 57.6 53 57.6 H24 Z", "#1A100A", width=1)
    g.path("M14.6 51 H24.6 V60 H14.6 Z", "#1A100A", width=1)
    g.path("M37 34 C34 36 34 41 37 42", stroke="#1A100A", width=0.9)
    return g.text()


def boot_akinci() -> str:
    g = Svg("Akıncı çizmesi: kırmızı sahtiyan, ucu kalkık, sırma işlemeli konç, altın mahmuz (Seçkin)")
    g.path("M18 6 C24 5 32 5 37 6 L37 38 C45 39 52 41 57 41 C61 40 62 37 61 35 C63 37 63 43 60 47 "
           "C57 52 54 55 50 55 H24 L22 58 H15 L15 52 C15 40 16 22 18 6 Z", g.grad(RED_LEATHER))
    g.path("M17 3.6 H38 V13 C32 11.6 23 11.6 17 13 Z", g.vgrad(GOLD))
    for x in (21, 27.5, 34):
        g.path("M%g 6.4 l2.4 2.4 l-2.4 2.4 l-2.4 -2.4 Z" % x, "#B02A23", width=0.6)
    g.line("M21.5 15 C20.5 26 20 40 20 50", "#FFB0A0", 1.2, 0.6)
    g.add('<path d="M37 40 C44 41.4 51 42.4 57 42.4" fill="none" stroke="#F0C24F" stroke-width="1"/>')
    g.add('<path d="M18.6 18 L36 18 M18.2 22 L36.2 22" fill="none" stroke="#F0C24F" stroke-width="0.8" '
          'stroke-dasharray="1 1.4"/>')
    g.path("M24 52.6 H50 C53 52.6 54 54 53.2 56 C53 57 51 57.6 49 57.6 H24 Z", "#3A1008", width=1)
    g.path("M14.6 51 H24.6 V60 H14.6 Z", g.vgrad(GOLD), width=1)
    # mahmuz
    g.path("M14.6 54 L8 54.6", stroke=LINE, width=2.6)
    g.path("M14.6 54 L8 54.6", stroke="#F0C24F", width=1.4)
    g.circle(6.6, 54.7, 2.2, g.rgrad(GOLD), width=0.8)
    return g.text()


def slot_boots() -> str:
    g = Svg("Yuva: ayakkabı (kahverengi deri çizme)")
    g.path("M18 10 C24 9 32 9 37 10 L37 38 C45 39 53 42 57 47 C59 51 57 55 52 55 H24 L22 58 H15 L15 52 "
           "C15 40 16 26 18 10 Z", g.grad(LEATHER))
    g.path("M17 8 H38 V15 C32 13.6 23 13.6 17 15 Z", g.vgrad(DARK_LEATHER))
    g.path("M24 52.6 H54 C57 52.6 58 54 57.2 56 C57 57 55 57.6 53 57.6 H24 Z", "#2C1A0E", width=1)
    g.path("M14.6 51 H24.6 V60 H14.6 Z", "#2C1A0E", width=1)
    return g.text()


# ====================================================================================== PARŞÖMENLER
def _scroll_body(g: Svg) -> None:
    g.path("M14 12 H48 C48 20 48 44 48 52 H18 C18 44 18 20 14 12 Z", g.grad(PARCH))
    for y in (22, 28, 34, 40):
        g.line("M23 %g H43" % y, "#9C7A48", 1.0, 0.8)
    g.path("M12 8 C8 8 8 16 12 16 H50 C54 16 54 8 50 8 Z", g.vgrad([(0, "#FFF4D6"), (1, "#B08A50")]))
    g.ellipse(12, 12, 2.6, 4, g.vgrad(WOOD), width=1)
    g.ellipse(50, 12, 2.6, 4, g.vgrad(WOOD), width=1)
    g.path("M16 48 C12 48 12 56 16 56 H52 C56 56 56 48 52 48 Z", g.vgrad([(0, "#FFF4D6"), (1, "#B08A50")]))
    g.ellipse(16, 52, 2.6, 4, g.vgrad(WOOD), width=1)
    g.ellipse(52, 52, 2.6, 4, g.vgrad(WOOD), width=1)


def scroll_upgrade() -> str:
    g = Svg("Parşömen (+ basma): açık parşömen, mavi kurdele ve kırmızı mühür")
    _scroll_body(g)
    g.path("M36 40 L38 58 L41 55 L44 58 L42 40 Z", "#2C5AA0", width=1)
    g.circle(39, 40, 5.4, g.rgrad(RED, 0.35, 0.3, 0.85))
    g.path("M39 36.6 L40 39 L42.4 39.2 L40.5 40.8 L41.2 43.2 L39 41.8 L36.8 43.2 L37.5 40.8 L35.6 39.2 L38 39 Z",
           "#F2A090", stroke="none")
    return g.text()


def scroll_revive() -> str:
    g = Svg("Canlandırma parşömeni: altın ışıltılı parşömen, kızıl anka tüyü ve yeşil mühür")
    g.circle(32, 32, 30, "#FFE27A", stroke="none", extra='fill-opacity="0.22"')
    g.circle(32, 32, 24, "#FFF0B0", stroke="none", extra='fill-opacity="0.25"')
    _scroll_body(g)
    # anka tüyü
    g.path("M24 50 C26 38 34 24 47 16 C46 26 40 38 28 47 Z", g.grad([(0, "#FFD36A"), (0.45, "#F07A2A"),
                                                                     (1, "#A3200F")], 0, 0, 1, 1))
    g.line("M24.5 50 C30 40 38 28 46 17", "#6E1A08", 1)
    for t in (0.3, 0.5, 0.7):
        x = 24.5 + 21.5 * t
        y = 50 - 33 * t
        g.line("M%g %g l-4 -1.4 M%g %g l3 3.4" % (x, y, x, y), "#FFE7A0", 0.7)
    g.line("M22 53 L24.5 50", LINE, 1.6)
    g.circle(41, 43, 4.6, g.rgrad([(0, "#9CF5C0"), (0.55, "#2A9D5C"), (1, "#0C3A20")], 0.35, 0.3, 0.85))
    g.path("M41 40.2 V45.8 M38.2 43 H43.8", stroke="#E8FFE8", width=1.2)
    return g.text()


ICONS = {
    # silahlar
    "item_kama": weapon_kama, "item_pala": weapon_pala, "item_yatagan": weapon_yatagan,
    "item_ejder_kilici": weapon_ejder, "item_weapon": slot_weapon,
    # kalkanlar
    "item_hasir_kalkan": shield_hasir, "item_kalkan": shield_kalkan, "item_sarmal_kalkan": shield_sarmal,
    "item_tunc_kalkan": shield_tunc, "item_shield": slot_shield,
    # zırhlar
    "item_deri_zirh": armor_deri, "item_kece_zirh": armor_kece, "item_zincir_zirh": armor_zincir,
    "item_pullu_zirh": armor_pullu, "item_armor": slot_armor,
    # miğferler
    "item_kece_kulah": helm_kece_kulah, "item_bork": helm_bork, "item_sivri_migfer": helm_sivri,
    "item_sorguclu_migfer": helm_sorguclu, "item_helmet": slot_helmet,
    # binekler
    "item_katir": mount_katir, "item_yuk_ati": mount_yuk_ati, "item_akinci_ati": mount_akinci_ati,
    "item_kuheylan": mount_kuheylan, "item_mount": slot_mount,
    # çantalar
    "item_bez_torba": bag_bez_torba, "item_deri_canta": bag_deri_canta, "item_sirma_heybe": bag_sirma_heybe,
    "item_ganimet_heybesi": bag_ganimet, "item_bag": slot_bag,
    # ayakkabılar
    "item_carik": boot_carik, "item_mest": boot_mest, "item_cizme": boot_cizme,
    "item_akinci_cizmesi": boot_akinci, "item_boots": slot_boots,
    # parşömenler
    "item_scroll": scroll_upgrade, "item_revive_scroll": scroll_revive,
    # sürü hayvanları
    "at": herd_at, "sigir": herd_sigir, "koyun": herd_koyun,
}


def main() -> None:
    for name, fn in ICONS.items():
        path = os.path.join(OUT_DIR, name + ".svg")
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write(fn())
    print("%d simge yazıldı: %s" % (len(ICONS), os.path.normpath(OUT_DIR)))


if __name__ == "__main__":
    main()
