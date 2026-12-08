"""Kahramanın katmanlı tam boy çizimi (Kahraman sekmesi): assets/figures/hero_<katman>.svg, viewBox 200×300, saydam.
Katmanlar alttan üste: body (sade gömlek, şalvar, kemer; zırhsız) → armor_<d> → weapon_<d> → top (kollar, baş) →
helmet_<d> → shield_<d>; d = eşya derecesi 0/1/2/3 (Genel/Sıradan/Nadir/Seçkin). Binek ayrı çizim: hero_mount_<d>.svg
(yan görünüş at, 210×300). Kahraman sekmesi takılı eşyalara göre katmanları üst üste koyar (HeroFigure).
Kullanım: python tools/kahraman_figur.py (oyuna dahil değil; .svg.import dosyalarını importer keep yazar)."""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "figures")
INK = "#2A1B12"
SKIN = "#E2A57C"
GOLD = "#D9A441"
STEEL = "#AEB7C0"
STEEL_DARK = "#8C959E"


def svg(desc, body, w=200, h=300, shadow=False):
    sh = ('  <ellipse cx="%d" cy="%d" rx="%d" ry="9" fill="#2A1B12" opacity="0.16"/>\n'
          % (w // 2, h - 12, w // 3)) if shadow else ""
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">\n'
            '  <!-- %s -->\n%s'
            '  <g stroke="%s" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round">\n%s  </g>\n</svg>\n'
            % (w, h, w, h, desc, sh, INK, body))


LAYERS = {}

# --- Gövde: sade gömlek, şalvar, çizme, kemer ----------------------------------------------------------------
LAYERS["body"] = ("Kahraman gövdesi: sade keten gömlek, şalvar, çizme, kemer (zırhsız)", f"""
    <path d="M80 194 Q68 236 76 268 L99 268 Q101 236 100 198 Z" fill="#4A3F33"/>
    <path d="M100 198 Q99 236 101 268 L124 268 Q132 236 120 194 Z" fill="#5A4D3E"/>
    <path d="M74 264 L99 264 L99 287 L62 287 Q61 272 74 264 Z" fill="#6A4128"/>
    <path d="M101 264 L126 264 Q139 272 138 287 L101 287 Z" fill="#6A4128"/>
    <path d="M72 100 Q100 90 128 100 L136 206 Q100 214 64 206 Z" fill="#EDE3CB"/>
    <path d="M72 100 Q86 94 100 94 L100 212 Q80 212 64 206 Z" fill="#D9CDB1" stroke="none"/>
    <path d="M72 100 Q100 90 128 100 L136 206 Q100 214 64 206 Z" fill="none"/>
    <path d="M92 96 L100 116 L108 96" fill="none" stroke-width="2.5"/>
    <path d="M66 150 Q100 158 134 150 L135 165 Q100 173 65 165 Z" fill="#7A4A2A"/>
    <rect x="92" y="153" width="16" height="15" rx="3" fill="{GOLD}"/>
""", True)

# --- Zırh (gövdenin üstünde, kolların altında) ---------------------------------------------------------------
LAYERS["armor_1"] = ("Demir zırh: koyu demir levhalar, perçinler", """
    <path d="M76 100 Q100 94 124 100 L128 152 Q100 160 72 152 Z" fill="#6E7680"/>
    <path d="M76 116 L124 116 M75 132 L125 132 M100 98 L100 156" fill="none" stroke="#4A525C" stroke-width="2.5"/>
    <circle cx="86" cy="108" r="2" fill="#C9D1DE" stroke="none"/><circle cx="114" cy="108" r="2" fill="#C9D1DE" stroke="none"/>
    <circle cx="86" cy="124" r="2" fill="#C9D1DE" stroke="none"/><circle cx="114" cy="124" r="2" fill="#C9D1DE" stroke="none"/>
    <circle cx="86" cy="142" r="2" fill="#C9D1DE" stroke="none"/><circle cx="114" cy="142" r="2" fill="#C9D1DE" stroke="none"/>
    <path d="M76 100 Q100 94 124 100 L128 152 Q100 160 72 152 Z" fill="none"/>
""")
LAYERS["armor_2"] = ("Zincir zırh: gri halka örgü, omuzlarda deri", f"""
    <path d="M74 100 Q100 94 126 100 L130 160 Q100 168 70 160 Z" fill="#9AA3AD"/>
    <path d="M78 112 L122 112 M76 124 L124 124 M75 136 L125 136 M74 148 L126 148" fill="none" stroke="#6E7883"
          stroke-width="2" stroke-dasharray="3 3"/>
    <path d="M70 102 Q74 92 86 96 L84 108 Z M130 102 Q126 92 114 96 L116 108 Z" fill="#7A4A2A"/>
""")
LAYERS["armor_3"] = ("Pullu zırh: çelik pullar, altın kenar ve göğüs plakası", f"""
    <path d="M74 100 Q100 94 126 100 L130 162 Q100 170 70 162 Z" fill="{STEEL}"/>
    <path d="M78 114 Q84 120 90 114 Q96 120 102 114 Q108 120 114 114 Q120 120 124 116 M76 128 Q82 134 88 128 Q94 134 100 128 Q106 134 112 128 Q118 134 126 130 M74 142 Q80 148 86 142 Q92 148 98 142 Q104 148 110 142 Q116 148 128 144"
          fill="none" stroke="#6E7883" stroke-width="2.5"/>
    <path d="M74 100 Q100 94 126 100 L130 162 Q100 170 70 162 Z" fill="none" stroke="{GOLD}" stroke-width="2"/>
    <path d="M88 104 Q100 100 112 104 L110 122 Q100 128 90 122 Z" fill="{GOLD}"/>
""")

# --- Silah (sağ elde, kalkık; kolun altında) -----------------------------------------------------------------
def blade(top_y, width, color, guard, grip, pommel_gem=None):
    gem = f'    <circle cx="146" cy="128" r="3.5" fill="{pommel_gem}" stroke-width="2"/>\n' if pommel_gem else ""
    return f"""
    <path d="M150 {top_y} Q{168 + width} {top_y + 50} 150 132 L142 130 Q{156 + width} {top_y + 54} 140 {top_y + 6} Z" fill="{color}"/>
    <path d="M145 {top_y + 10} Q{158 + width} {top_y + 56} 147 126" fill="none" stroke="{STEEL_DARK}" stroke-width="2"/>
    <path d="M128 134 L162 128" fill="none" stroke="{INK}" stroke-width="8"/>
    <path d="M128 134 L162 128" fill="none" stroke="{guard}" stroke-width="4"/>
    <path d="M146 132 L148 152" fill="none" stroke="{INK}" stroke-width="7"/>
    <path d="M146 132 L148 152" fill="none" stroke="{grip}" stroke-width="3"/>
{gem}"""


LAYERS["weapon_1"] = ("Pala: kısa eğri kılıç", blade(56, 0, "#C9D1DE", "#7A4A2A", "#5A3A22"))
LAYERS["weapon_2"] = ("Yatağan: uzun eğri kılıç, pirinç balçak", blade(30, 4, "#D5DCE6", GOLD, "#7A4A2A"))
LAYERS["weapon_3"] = ("Ejder kılıcı: geniş ağız, altın balçak, mavi taş", blade(10, 10, "#E4EAF2", GOLD, "#B23A2E", "#2F6FBF"))

# --- Kollar ve baş (sol kol aşağıda, sağ kol kılıç tutar) ----------------------------------------------------
LAYERS["top"] = ("Kahraman: kollar, baş (kara sakal, bıyık, açık başlı)", f"""
    <path d="M74 102 Q60 108 58 152 L71 154 Q74 126 82 112 Z" fill="#E3D7BC"/>
    <circle cx="64" cy="158" r="8" fill="{SKIN}"/>
    <path d="M126 102 Q146 108 150 142 L138 148 Q130 124 118 114 Z" fill="#EDE3CB"/>
    <circle cx="146" cy="146" r="8.5" fill="{SKIN}"/>
    <rect x="92" y="78" width="16" height="18" fill="{SKIN}"/>
    <circle cx="76" cy="60" r="6" fill="{SKIN}"/>
    <circle cx="124" cy="60" r="6" fill="{SKIN}"/>
    <path d="M77 54 Q77 30 100 30 Q123 30 123 54 Q123 84 100 90 Q77 84 77 54 Z" fill="{SKIN}"/>
    <path d="M77 52 Q74 26 100 24 Q126 26 123 52 Q118 38 100 38 Q82 38 77 52 Z" fill="#3E2A1A"/>
    <path d="M80 66 Q80 94 100 100 Q120 94 120 66 Q112 78 100 77 Q88 78 80 66 Z" fill="#3E2A1A"/>
    <path d="M86 72 Q100 64 114 72 Q106 77 100 73 Q94 77 86 72 Z" fill="#2E1E12"/>
    <path d="M100 58 Q96 66 99 69 Q104 68 103 64" fill="none" stroke-width="2.5"/>
    <path d="M84 52 Q90 48 96 53 M104 53 Q110 48 116 52" fill="none" stroke-width="4"/>
    <ellipse cx="90" cy="59" rx="3.6" ry="3.2" fill="#FFFFFF" stroke-width="1.5"/><circle cx="90.6" cy="59.3" r="1.9" fill="{INK}" stroke="none"/>
    <ellipse cx="110" cy="59" rx="3.6" ry="3.2" fill="#FFFFFF" stroke-width="1.5"/><circle cx="109.4" cy="59.3" r="1.9" fill="{INK}" stroke="none"/>
""")

# --- Miğfer --------------------------------------------------------------------------------------------------
LAYERS["helmet_1"] = ("Börk: keçe başlık, kırmızı şerit", """
    <path d="M76 50 Q72 14 100 10 Q128 14 124 50 Z" fill="#B5864A"/>
    <path d="M100 10 Q120 16 120 48 L124 50 Q128 14 100 10 Z" fill="#9C6E3A" stroke="none"/>
    <path d="M74 44 Q100 52 126 44 L126 52 Q100 61 74 52 Z" fill="#B23A2E"/>
""")
LAYERS["helmet_2"] = ("Sivri miğfer: çelik, burunluk, pirinç kuşak", f"""
    <path d="M76 50 Q74 22 100 4 Q126 22 124 50 Z" fill="{STEEL}"/>
    <path d="M100 4 Q114 20 116 48 L124 50 Q126 22 100 4 Z" fill="{STEEL_DARK}" stroke="none"/>
    <path d="M73 44 Q100 54 127 44 L128 52 Q100 63 72 52 Z" fill="{GOLD}"/>
    <path d="M98 56 L102 56 L101.6 70 L98.4 70 Z" fill="{STEEL}" stroke-width="2"/>
    <circle cx="100" cy="4" r="3.5" fill="{GOLD}"/>
""")
LAYERS["helmet_3"] = ("Sorguçlu miğfer: altın işlemeli çelik, kırmızı sorguç, yanaklık", f"""
    <path d="M100 6 Q92 -6 106 -10 Q122 -12 118 4 Q110 0 104 8 Z" fill="#B23A2E" stroke-width="2.5"/>
    <path d="M76 52 Q74 20 100 8 Q126 20 124 52 Z" fill="#C9D1DE"/>
    <path d="M100 8 Q116 22 118 50 L124 52 Q126 20 100 8 Z" fill="{STEEL}" stroke="none"/>
    <path d="M80 34 Q100 26 120 34" fill="none" stroke="{GOLD}" stroke-width="3"/>
    <path d="M72 46 Q100 56 128 46 L128 54 Q100 65 72 54 Z" fill="{GOLD}"/>
    <path d="M74 54 L72 74 Q78 78 82 72 L82 58 Z M126 54 L128 74 Q122 78 118 72 L118 58 Z" fill="#C9D1DE"/>
    <path d="M98 58 L102 58 L101.6 72 L98.4 72 Z" fill="{GOLD}" stroke-width="2"/>
""")

# --- Kalkan (sol kolda, en üstte) ----------------------------------------------------------------------------
LAYERS["shield_1"] = ("Kalkan: ahşap yuvarlak kalkan, demir göbek", """
    <circle cx="56" cy="160" r="30" fill="#9C6A3E"/>
    <path d="M30 150 L82 150 M28 166 L84 166" fill="none" stroke="#7A4E2C" stroke-width="2.5"/>
    <circle cx="56" cy="160" r="30" fill="none"/>
    <circle cx="56" cy="160" r="7" fill="#8E98A3"/>
""")
LAYERS["shield_2"] = ("Sarmal kalkan: kırmızı zemin, altın kenar, sarmal desen", f"""
    <circle cx="56" cy="160" r="32" fill="{GOLD}"/>
    <circle cx="56" cy="160" r="26" fill="#B23A2E"/>
    <path d="M56 160 m0 -20 a20 20 0 1 1 -16 9 a14 14 0 1 0 12 -6 a9 9 0 1 1 -8 5" fill="none" stroke="#F1E3BF" stroke-width="4"/>
    <circle cx="56" cy="160" r="6" fill="#C9D1D8"/>
""")
LAYERS["shield_3"] = ("Tunç kalkan: parlak tunç, perçinler, güneş kabartması", f"""
    <circle cx="56" cy="160" r="34" fill="#C07A30"/>
    <circle cx="56" cy="160" r="28" fill="#E0A048"/>
    <path d="M56 140 L60 154 L74 152 L62 160 L74 168 L60 166 L56 180 L52 166 L38 168 L50 160 L38 152 L52 154 Z" fill="{GOLD}" stroke-width="2.5"/>
    <circle cx="30" cy="160" r="2.5" fill="#8A5A20" stroke="none"/><circle cx="82" cy="160" r="2.5" fill="#8A5A20" stroke="none"/>
    <circle cx="56" cy="134" r="2.5" fill="#8A5A20" stroke="none"/><circle cx="56" cy="186" r="2.5" fill="#8A5A20" stroke="none"/>
    <circle cx="56" cy="160" r="6" fill="#F3D88A"/>
""")


# --- Binek (yan görünüş, eyerli) -----------------------------------------------------------------------------
def horse(desc, coat, mane, saddle, blanket):
    return (desc, f"""
    <path d="M38 150 Q20 168 26 206 Q30 190 40 176" fill="{mane}"/>
    <path d="M44 196 L40 252 L46 284 L58 284 L56 250 L62 204 Z" fill="{coat}"/>
    <path d="M150 196 L156 250 L150 284 L162 284 L168 250 L166 200 Z" fill="{coat}"/>
    <path d="M40 150 Q36 204 70 210 L140 210 Q176 206 170 150 Q162 126 120 126 L70 128 Q44 130 40 150 Z" fill="{coat}"/>
    <path d="M68 200 L64 252 L72 284 L84 284 L80 250 L86 206 Z" fill="{coat}"/>
    <path d="M134 204 L138 252 L132 284 L144 284 L150 250 L150 200 Z" fill="{coat}"/>
    <path d="M42 280 H86 M128 280 H166" fill="none" stroke-width="6"/>
    <path d="M142 146 Q148 100 166 72 Q176 52 194 56 L206 76 Q208 88 196 90 L184 92 Q176 112 172 150 Z" fill="{coat}"/>
    <path d="M170 64 L166 48 L180 58 Z" fill="{coat}"/>
    <path d="M164 70 Q142 96 138 144 L148 146 Q152 104 172 80 Z" fill="{mane}"/>
    <circle cx="186" cy="68" r="3" fill="{INK}" stroke="none"/>
    <path d="M180 64 L200 84 M178 90 Q190 94 200 86" fill="none" stroke="#B23A2E" stroke-width="3"/>
    <circle cx="203" cy="80" r="1.8" fill="{INK}" stroke="none"/>
    <path d="M120 134 Q146 128 182 88" fill="none" stroke="#B23A2E" stroke-width="2.5"/>
    <path d="M68 126 Q100 116 132 128 L128 166 Q98 172 70 164 Z" fill="{blanket}"/>
    <path d="M76 140 Q100 136 124 142" fill="none" stroke="{GOLD}" stroke-width="3"/>
    <path d="M80 118 Q100 108 122 120 L120 134 Q100 128 82 132 Z" fill="{saddle}"/>
""", 210, 300)


LAYERS["mount_1"] = horse("Yük atı: kır-kahve, sade eyer", "#9C8466", "#5A4A36", "#6A4128", "#7A6A52")
LAYERS["mount_2"] = horse("Akıncı atı: doru, kırmızı eyer örtüsü", "#8A5A38", "#3E2A1E", "#6A4128", "#B23A2E")
LAYERS["mount_3"] = horse("Küheylan: beyaz Arap atı, lacivert-altın eyer örtüsü", "#EDE7DA", "#B8AE9E", "#7A4A2A", "#1F4E9C")


# --- Genel (en alt derece) -----------------------------------------------------------------------------------
LAYERS["armor_0"] = ("Deri zırh: sade deri yelek, bağcıklı", """
    <path d="M80 102 Q100 96 120 102 L122 150 Q100 156 78 150 Z" fill="#9C6A3E"/>
    <path d="M100 100 L100 154" fill="none" stroke="#6A4128" stroke-width="2.5"/>
    <path d="M94 110 L106 114 M94 122 L106 126 M94 134 L106 138" fill="none" stroke="#E8D9B8" stroke-width="2"/>
""")
LAYERS["weapon_0"] = ("Kama: kısa düz hançer", f"""
    <path d="M147 92 L153 92 L152 132 L146 132 Z" fill="#C9D1DE"/>
    <path d="M150 84 L153 92 L147 92 Z" fill="#C9D1DE"/>
    <path d="M136 134 L162 130" fill="none" stroke="{INK}" stroke-width="7"/>
    <path d="M136 134 L162 130" fill="none" stroke="#6A4128" stroke-width="3"/>
    <path d="M146 132 L148 150" fill="none" stroke="{INK}" stroke-width="7"/>
    <path d="M146 132 L148 150" fill="none" stroke="#5A3A22" stroke-width="3"/>
""")
LAYERS["helmet_0"] = ("Keçe külah: yumuşak keçe başlık", """
    <path d="M78 50 Q80 20 102 14 Q118 22 122 50 Z" fill="#C9B48A"/>
    <path d="M102 14 Q116 24 116 48 L122 50 Q118 22 102 14 Z" fill="#B09A70" stroke="none"/>
    <path d="M76 46 Q100 54 124 46 L124 52 Q100 60 76 52 Z" fill="#A08860"/>
""")
LAYERS["shield_0"] = ("Hasır kalkan: örme sepet kalkan", """
    <circle cx="56" cy="160" r="26" fill="#D9B870"/>
    <path d="M34 150 Q56 144 78 150 M32 160 Q56 154 80 160 M34 170 Q56 164 78 170" fill="none" stroke="#A88A48" stroke-width="2.5"/>
    <path d="M46 136 L46 184 M56 134 L56 186 M66 136 L66 184" fill="none" stroke="#A88A48" stroke-width="2"/>
    <circle cx="56" cy="160" r="26" fill="none"/>
""")
LAYERS["mount_0"] = horse("Katır: kül rengi, yular ve sade semer", "#8A8580", "#4E4A46", "#5A4A3A", "#7A6A58")

os.makedirs(OUT, exist_ok=True)
names = []
for lid, spec in LAYERS.items():
    desc, body = spec[0], spec[1]
    w, h = (spec[2], spec[3]) if len(spec) > 3 and type(spec[2]) is int else (200, 300)
    shadow = len(spec) > 2 and spec[2] is True
    path = os.path.join(OUT, "hero_" + lid + ".svg")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(svg(desc, body, w, h, shadow))
    with open(path + ".import", "w", encoding="utf-8", newline="\n") as f:
        f.write('[remap]\n\nimporter="keep"\n')
    names.append("assets/figures/hero_%s.svg" % lid)
print(" ".join(names))
