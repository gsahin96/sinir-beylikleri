"""Roma kahramanının (Tribunus) katmanlı tam boy çizimi: assets/figures/hero_roma_<katman>.svg (viewBox 200×300, saydam).
Osmanlı kahramanıyla (tools/kahraman_figur.py) aynı iskelet ve katman sırası: body → armor_<d> → weapon_<d> → top →
helmet_<d> → shield_<d>; d = eşya derecesi 0/1/2/3. Binek Osmanlı atlarını kullanır (hero_mount_<d>). HeroFigure oyuncu
Roma'daysa hero_roma_<katman> dosyası varsa onu, yoksa Osmanlı katmanını kullanır.
Kullanım: python tools/kahraman_figur_roma.py (oyuna dahil değil; .svg.import dosyalarını importer keep yazar)."""
import os

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "figures")
INK = "#2A1B12"
SKIN = "#E2A57C"
GOLD = "#D9A441"
BRONZE = "#B8873E"
BRONZE_DARK = "#8C6A3A"
STEEL = "#AEB7C0"
STEEL_DARK = "#8C959E"
RED = "#A8322B"
RED_DARK = "#86271F"


def svg(desc, body, shadow=False):
    sh = '  <ellipse cx="100" cy="288" rx="66" ry="9" fill="#2A1B12" opacity="0.16"/>\n' if shadow else ""
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 300" width="200" height="300">\n'
            '  <!-- %s -->\n%s'
            '  <g stroke="%s" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round">\n%s  </g>\n</svg>\n'
            % (desc, sh, INK, body))


LAYERS = {}

# --- Gövde: kırmızı tunik, çıplak bacaklar, sandalet (caligae), kemer --------------------------------------
LAYERS["body"] = ("Roma kahramanı gövdesi: kırmızı tunik, sandaletler, kemer (zırhsız)", f"""
    <path d="M80 196 L78 266 L98 266 L99 200 Z" fill="{SKIN}"/>
    <path d="M101 200 L102 266 L122 266 L120 196 Z" fill="{SKIN}"/>
    <path d="M76 262 L99 262 L99 287 L62 287 Q61 274 76 262 Z" fill="#7A4E2D"/>
    <path d="M101 262 L124 262 Q139 274 138 287 L101 287 Z" fill="#7A4E2D"/>
    <path d="M78 246 L98 250 M80 236 L98 240 M102 250 L122 246 M102 240 L120 236" fill="none" stroke="#7A4E2D" stroke-width="3"/>
    <path d="M72 100 Q100 90 128 100 L134 204 Q100 212 66 204 Z" fill="{RED}"/>
    <path d="M72 100 Q86 94 100 94 L100 210 Q80 210 66 204 Z" fill="{RED_DARK}" stroke="none"/>
    <path d="M72 100 Q100 90 128 100 L134 204 Q100 212 66 204 Z" fill="none"/>
    <path d="M90 96 Q100 104 110 96" fill="none" stroke-width="2.5"/>
    <path d="M66 150 Q100 158 134 150 L135 164 Q100 172 65 164 Z" fill="#6A4128"/>
    <rect x="92" y="152" width="16" height="14" rx="3" fill="{BRONZE}"/>
""", True)

# --- Zırh ---------------------------------------------------------------------------------------------------
def pteruges(color, tip):
    strips = "".join('    <path d="M%d 160 L%d 186 L%d 186 L%d 160 Z" fill="%s" stroke-width="2.5"/>\n'
                     '    <path d="M%d 182 L%d 186" fill="none" stroke="%s" stroke-width="3"/>\n'
                     % (x, x, x + 9, x + 9, color, x + 1, x + 8, tip) for x in range(72, 128, 9))
    return strips


LAYERS["armor_0"] = ("Deri göğüslük: sade deri, altında deri şeritler", pteruges("#8A5A34", "#6A4128") + """
    <path d="M78 102 Q100 96 122 102 L124 156 Q100 162 76 156 Z" fill="#9C6A3E"/>
    <path d="M100 100 L100 158" fill="none" stroke="#6A4128" stroke-width="2.5"/>
    <path d="M84 118 Q100 112 116 118 M84 136 Q100 130 116 136" fill="none" stroke="#7A4E2D" stroke-width="2.5"/>
""")
LAYERS["armor_1"] = ("Halka zırh (lorica hamata): gri örgü, omuz kapakları", f"""
    <path d="M74 100 Q100 94 126 100 L130 164 Q100 172 70 164 Z" fill="#9AA3AD"/>
    <path d="M78 112 L122 112 M76 124 L124 124 M75 136 L125 136 M74 148 L126 148 M73 160 L127 160" fill="none" stroke="#6E7883"
          stroke-width="2" stroke-dasharray="3 3"/>
    <path d="M68 100 Q74 90 90 96 L88 116 L70 114 Z M132 100 Q126 90 110 96 L112 116 L130 114 Z" fill="#8C959E"/>
    <circle cx="100" cy="104" r="3.5" fill="{BRONZE}" stroke-width="2"/>
""")
LAYERS["armor_2"] = ("Şeritli zırh (lorica segmentata): çelik şeritler, pirinç tokalar", f"""
    <path d="M74 100 Q100 94 126 100 L130 166 Q100 174 70 166 Z" fill="{STEEL}"/>
    <path d="M74 118 Q100 124 126 118 M73 132 Q100 138 127 132 M72 146 Q100 152 128 146 M71 158 Q100 164 129 158"
          fill="none" stroke="{STEEL_DARK}" stroke-width="3"/>
    <path d="M66 98 Q72 86 88 92 L90 104 L72 112 Z M134 98 Q128 86 112 92 L110 104 L128 112 Z" fill="{STEEL}"/>
    <path d="M68 104 L86 98 M132 104 L114 98" fill="none" stroke="{STEEL_DARK}" stroke-width="2.5"/>
    <rect x="96" y="102" width="8" height="8" rx="1.5" fill="{GOLD}" stroke-width="2"/>
    <rect x="96" y="124" width="8" height="8" rx="1.5" fill="{GOLD}" stroke-width="2"/>
""")
LAYERS["armor_3"] = ("Kaslı göğüslük (lorica musculata): altın tunç, kırmızı-altın şeritler", pteruges(RED, GOLD) + f"""
    <path d="M74 100 Q100 92 126 100 L128 160 Q100 168 72 160 Z" fill="{GOLD}"/>
    <path d="M84 116 Q92 124 100 116 Q108 124 116 116 M88 136 Q94 142 100 136 Q106 142 112 136 M100 104 L100 156"
          fill="none" stroke="{BRONZE_DARK}" stroke-width="2.5"/>
    <path d="M74 100 Q100 92 126 100 L128 160 Q100 168 72 160 Z" fill="none"/>
    <path d="M66 150 Q100 158 134 150 L134 160 Q100 168 66 160 Z" fill="{RED}"/>
""")

# --- Silah: düz kılıçlar, sağ elde kalkık --------------------------------------------------------------------
def sword(top_y, w, blade, guard, grip, pommel, gem=None):
    g = f'    <circle cx="147" cy="155" r="3" fill="{gem}" stroke-width="2"/>\n' if gem else ""
    return f"""
    <path d="M{147 - w} 132 L{147 - w} {top_y + 10} L147 {top_y} L{147 + w} {top_y + 10} L{147 + w} 132 Z" fill="{blade}"/>
    <path d="M147 {top_y + 12} L147 128" fill="none" stroke="{STEEL_DARK}" stroke-width="2"/>
    <path d="M134 133 L160 133" fill="none" stroke="{INK}" stroke-width="8"/>
    <path d="M134 133 L160 133" fill="none" stroke="{guard}" stroke-width="4"/>
    <path d="M147 134 L147 150" fill="none" stroke="{INK}" stroke-width="7"/>
    <path d="M147 134 L147 150" fill="none" stroke="{grip}" stroke-width="3"/>
    <circle cx="147" cy="155" r="5.5" fill="{pommel}" stroke-width="2.5"/>
{g}"""


LAYERS["weapon_0"] = ("Pugio: kısa yaprak biçimli hançer", sword(94, 4, "#C9D1DE", BRONZE_DARK, "#5A3A22", BRONZE))
LAYERS["weapon_1"] = ("Gladius: kısa düz kılıç, ahşap kabza", sword(64, 5, "#C9D1DE", "#7A4E2D", "#9C6A3E", "#7A4E2D"))
LAYERS["weapon_2"] = ("Spatha: uzun düz kılıç, tunç balçak", sword(34, 4, "#D5DCE6", BRONZE, "#6A4128", BRONZE))
LAYERS["weapon_3"] = ("Altın spatha: geniş ağız, altın balçak, kırmızı taş", sword(14, 6, "#E4EAF2", GOLD, RED, GOLD, "#C0392B"))

# --- Kollar ve baş: kısa kırmızı kollar, çıplak ön kol, traşlı yüz, kısa saç ------------------------------------
LAYERS["top"] = ("Roma kahramanı: kollar, baş (traşlı, kısa kara saç)", f"""
    <path d="M60 124 Q58 140 58 152 L71 154 Q72 138 74 126 Z" fill="{SKIN}"/>
    <path d="M74 102 Q62 106 60 126 L75 128 Q76 114 82 110 Z" fill="{RED}"/>
    <circle cx="64" cy="158" r="8" fill="{SKIN}"/>
    <path d="M142 122 Q150 134 150 142 L138 148 Q134 136 130 126 Z" fill="{SKIN}"/>
    <path d="M126 102 Q140 106 144 124 L130 128 Q128 114 118 110 Z" fill="{RED}"/>
    <circle cx="146" cy="146" r="8.5" fill="{SKIN}"/>
    <rect x="92" y="78" width="16" height="18" fill="{SKIN}"/>
    <circle cx="76" cy="60" r="6" fill="{SKIN}"/>
    <circle cx="124" cy="60" r="6" fill="{SKIN}"/>
    <path d="M77 54 Q77 30 100 30 Q123 30 123 54 Q123 84 100 90 Q77 84 77 54 Z" fill="{SKIN}"/>
    <path d="M77 52 Q74 26 100 24 Q126 26 123 52 Q118 40 112 36 Q106 42 100 38 Q92 42 86 37 Q80 42 77 52 Z" fill="#2E1E12"/>
    <path d="M100 58 Q96 66 99 69 Q104 68 103 64" fill="none" stroke-width="2.5"/>
    <path d="M92 77 Q100 81 108 77" fill="none" stroke-width="2.5"/>
    <path d="M84 52 Q90 49 96 53 M104 53 Q110 49 116 52" fill="none" stroke-width="4"/>
    <ellipse cx="90" cy="59" rx="3.6" ry="3.2" fill="#FFFFFF" stroke-width="1.5"/><circle cx="90.6" cy="59.3" r="1.9" fill="{INK}" stroke="none"/>
    <ellipse cx="110" cy="59" rx="3.6" ry="3.2" fill="#FFFFFF" stroke-width="1.5"/><circle cx="109.4" cy="59.3" r="1.9" fill="{INK}" stroke="none"/>
""")

# --- Miğfer --------------------------------------------------------------------------------------------------
LAYERS["helmet_0"] = ("Pileus: keçe başlık", """
    <path d="M78 50 Q78 20 100 16 Q122 20 122 50 Z" fill="#C9B48A"/>
    <path d="M100 16 Q116 22 118 48 L122 50 Q122 20 100 16 Z" fill="#B09A70" stroke="none"/>
    <path d="M76 46 Q100 54 124 46 L124 52 Q100 60 76 52 Z" fill="#A08860"/>
""")
LAYERS["helmet_1"] = ("Montefortino: tunç başlık, tepe topuzu, yanaklıklar", f"""
    <path d="M76 52 Q74 18 100 14 Q126 18 124 52 Z" fill="{BRONZE}"/>
    <path d="M100 14 Q118 20 120 50 L124 52 Q126 18 100 14 Z" fill="{BRONZE_DARK}" stroke="none"/>
    <path d="M72 48 Q100 56 128 48 L128 54 Q100 63 72 54 Z" fill="{BRONZE_DARK}"/>
    <circle cx="100" cy="11" r="4.5" fill="{BRONZE}"/>
    <path d="M74 54 L72 74 Q78 78 82 72 L82 58 Z M126 54 L128 74 Q122 78 118 72 L118 58 Z" fill="{BRONZE}"/>
""")
LAYERS["helmet_2"] = ("Gal tipi çelik miğfer: alın siperi, yanaklıklar, ense korumalığı", f"""
    <path d="M66 46 Q70 58 78 54 L80 46 Z M134 46 Q130 58 122 54 L120 46 Z" fill="{STEEL_DARK}"/>
    <path d="M76 52 Q74 18 100 12 Q126 18 124 52 Z" fill="{STEEL}"/>
    <path d="M100 12 Q118 20 120 50 L124 52 Q126 18 100 12 Z" fill="{STEEL_DARK}" stroke="none"/>
    <path d="M78 36 Q100 30 122 36" fill="none" stroke="{GOLD}" stroke-width="3"/>
    <path d="M74 44 Q100 50 126 44 L126 50 Q100 57 74 50 Z" fill="{STEEL}"/>
    <path d="M74 52 L72 76 Q78 80 83 74 L82 56 Z M126 52 L128 76 Q122 80 117 74 L118 56 Z" fill="{STEEL}"/>
    <circle cx="77" cy="64" r="2" fill="{GOLD}" stroke="none"/><circle cx="123" cy="64" r="2" fill="{GOLD}" stroke="none"/>
""")
LAYERS["helmet_3"] = ("Subay miğferi: altın işlemeli, kırmızı enine sorguç", f"""
    <path d="M70 28 Q100 -16 130 28 Q118 14 100 14 Q82 14 70 28 Z" fill="{RED}"/>
    <path d="M78 22 Q100 2 122 22" fill="none" stroke="{RED_DARK}" stroke-width="2"/>
    <path d="M76 52 Q74 20 100 12 Q126 20 124 52 Z" fill="#C9D1DE"/>
    <path d="M100 12 Q118 22 120 50 L124 52 Q126 20 100 12 Z" fill="{STEEL}" stroke="none"/>
    <path d="M72 46 Q100 56 128 46 L128 54 Q100 65 72 54 Z" fill="{GOLD}"/>
    <path d="M80 34 Q100 26 120 34" fill="none" stroke="{GOLD}" stroke-width="3"/>
    <path d="M74 54 L72 76 Q78 80 83 74 L82 58 Z M126 54 L128 76 Q122 80 117 74 L118 58 Z" fill="{GOLD}"/>
""")

# --- Kalkan (sol kolda, en üstte) ----------------------------------------------------------------------------
LAYERS["shield_0"] = ("Parma: küçük yuvarlak ahşap kalkan, tunç göbek", f"""
    <circle cx="56" cy="160" r="24" fill="#9C6A3E"/>
    <path d="M34 156 L78 156 M34 166 L78 166" fill="none" stroke="#7A4E2C" stroke-width="2.5"/>
    <circle cx="56" cy="160" r="24" fill="none"/>
    <circle cx="56" cy="160" r="6" fill="{BRONZE}"/>
""")
LAYERS["shield_1"] = ("Oval kalkan: kırmızı zemin, altın kenar, orta sırt", f"""
    <ellipse cx="56" cy="160" rx="27" ry="37" fill="{GOLD}"/>
    <ellipse cx="56" cy="160" rx="21" ry="31" fill="{RED}" stroke-width="2.5"/>
    <path d="M56 130 L56 190" fill="none" stroke="{GOLD}" stroke-width="3"/>
    <circle cx="56" cy="160" r="6.5" fill="{BRONZE}"/>
""")
LAYERS["shield_2"] = ("Scutum: kırmızı dikdörtgen kalkan, altın kenar ve şimşek", f"""
    <path d="M28 122 Q56 114 84 122 L84 198 Q56 206 28 198 Z" fill="{RED}"/>
    <path d="M28 122 Q56 114 84 122 L84 198 Q56 206 28 198 Z" fill="none" stroke="{GOLD}" stroke-width="3"/>
    <path d="M38 138 L50 152 M74 138 L62 152 M38 182 L50 168 M74 182 L62 168" fill="none" stroke="{GOLD}" stroke-width="3"/>
    <path d="M56 124 L56 196" fill="none" stroke="{GOLD}" stroke-width="2.5"/>
    <circle cx="56" cy="160" r="8" fill="{BRONZE}"/>
""")
LAYERS["shield_3"] = ("Kartallı scutum: altın kanatlar, altın göbek", f"""
    <path d="M26 120 Q56 112 86 120 L86 200 Q56 208 26 200 Z" fill="{RED_DARK}"/>
    <path d="M26 120 Q56 112 86 120 L86 200 Q56 208 26 200 Z" fill="none" stroke="{GOLD}" stroke-width="4"/>
    <path d="M56 152 Q44 134 30 132 Q38 142 42 150 Q34 150 30 158 Q44 156 52 160 Z" fill="{GOLD}" stroke-width="2"/>
    <path d="M56 152 Q68 134 82 132 Q74 142 70 150 Q78 150 82 158 Q68 156 60 160 Z" fill="{GOLD}" stroke-width="2"/>
    <path d="M44 176 L56 168 L68 176 M44 188 L56 180 L68 188" fill="none" stroke="{GOLD}" stroke-width="2.5"/>
    <circle cx="56" cy="160" r="8" fill="#F3D88A"/>
""")

os.makedirs(OUT, exist_ok=True)
names = []
for lid, spec in LAYERS.items():
    desc, body = spec[0], spec[1]
    shadow = len(spec) > 2 and spec[2] is True
    path = os.path.join(OUT, "hero_roma_" + lid + ".svg")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(svg(desc, body, shadow))
    with open(path + ".import", "w", encoding="utf-8", newline="\n") as f:
        f.write('[remap]\n\nimporter="keep"\n')
    names.append("assets/figures/hero_roma_%s.svg" % lid)
print(" ".join(names))
