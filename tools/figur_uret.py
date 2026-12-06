"""Tam boy birlik çizimleri (Genel Bakış): assets/figures/<id>.svg, viewBox 200×300, saydam arka plan.
Ortak gövde parçaları aynı kalıptan; kıyafet ve eşyalar birliğe özgü. Portrelerle aynı tarz ve renkler.
Kullanım: python tools/figur_uret.py (oyuna dahil değil; .svg.import dosyalarını importer keep yazar)."""
import os

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "figures")
INK = "#2A1B12"
SKIN = "#E2A57C"
SKIN_DARK = "#C98A63"


def svg(desc, body, w=200, h=300):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">\n'
            '  <!-- %s -->\n'
            '  <ellipse cx="%d" cy="%d" rx="%d" ry="9" fill="#2A1B12" opacity="0.16"/>\n'
            '  <g stroke="%s" stroke-width="3.5" stroke-linejoin="round" stroke-linecap="round">\n%s  </g>\n</svg>\n'
            % (w, h, w, h, desc, w // 2, h - 12, w // 3, INK, body))


def legs(salvar, boot, salvar_dark=None):
    sd = salvar_dark or salvar
    return f"""
    <path d="M80 194 Q68 236 76 268 L99 268 Q101 236 100 198 Z" fill="{sd}"/>
    <path d="M100 198 Q99 236 101 268 L124 268 Q132 236 120 194 Z" fill="{salvar}"/>
    <path d="M74 264 L99 264 L99 287 L62 287 Q61 272 74 264 Z" fill="{boot}"/>
    <path d="M101 264 L126 264 Q139 272 138 287 L101 287 Z" fill="{boot}"/>
"""


def kaftan(color, dark, bottom=222, trim=None):
    t = ""
    if trim:
        t = f'    <path d="M100 100 L100 {bottom + 4}" fill="none" stroke="{trim}" stroke-width="5"/>\n' \
            f'    <path d="M100 100 L100 {bottom + 4}" fill="none" stroke-width="1.5"/>\n'
    return f"""
    <path d="M72 100 Q100 90 128 100 L142 {bottom} Q100 {bottom + 10} 58 {bottom} Z" fill="{color}"/>
    <path d="M72 100 Q86 94 100 94 L100 {bottom + 6} Q78 {bottom + 6} 58 {bottom} Z" fill="{dark}" stroke="none"/>
    <path d="M72 100 Q100 90 128 100 L142 {bottom} Q100 {bottom + 10} 58 {bottom} Z" fill="none"/>
{t}"""


def belt(color, buckle="#E9C46A"):
    return f"""
    <path d="M66 150 Q100 158 134 150 L135 165 Q100 173 65 165 Z" fill="{color}"/>
    <rect x="92" y="153" width="16" height="15" rx="3" fill="{buckle}"/>
"""


def head(skin=SKIN, beard=None, mustache=None, eyes="normal", stubble=False):
    s = f"""
    <rect x="92" y="78" width="16" height="18" fill="{skin}"/>
    <circle cx="76" cy="60" r="6" fill="{skin}"/>
    <circle cx="124" cy="60" r="6" fill="{skin}"/>
    <path d="M77 54 Q77 30 100 30 Q123 30 123 54 Q123 84 100 90 Q77 84 77 54 Z" fill="{skin}"/>
"""
    if beard:
        s += f'    <path d="M80 66 Q80 94 100 100 Q120 94 120 66 Q112 78 100 77 Q88 78 80 66 Z" fill="{beard}"/>\n'
    if stubble:
        s += '    <path d="M84 72 Q100 88 116 72" fill="none" stroke="#5A3A22" stroke-width="2" stroke-dasharray="2 4"/>\n'
    if mustache:
        s += f'    <path d="M86 72 Q100 64 114 72 Q106 77 100 73 Q94 77 86 72 Z" fill="{mustache}"/>\n'
    s += '    <path d="M100 58 Q96 66 99 69 Q104 68 103 64" fill="none" stroke-width="2.5"/>\n'
    if eyes == "squint":
        s += '    <path d="M84 52 L96 56 M116 52 L104 56" fill="none" stroke-width="4"/>\n'
        s += '    <path d="M86 60 Q90 57 94 60 M106 60 Q110 57 114 60" fill="none" stroke-width="3"/>\n'
    elif eyes == "kind":
        s += '    <path d="M84 52 Q90 49 96 52 M104 52 Q110 49 116 52" fill="none" stroke="#D8D8D8" stroke-width="4"/>\n'
        s += '    <path d="M85 59 Q90 55 95 59 M105 59 Q110 55 115 59" fill="none" stroke-width="3"/>\n'
    else:
        s += '    <path d="M84 52 Q90 48 96 53 M104 53 Q110 48 116 52" fill="none" stroke-width="4"/>\n'
        s += '    <ellipse cx="90" cy="59" rx="3.6" ry="3.2" fill="#FFFFFF" stroke-width="1.5"/><circle cx="90.6" cy="59.3" r="1.9" fill="#2A1B12" stroke="none"/>\n'
        s += '    <ellipse cx="110" cy="59" rx="3.6" ry="3.2" fill="#FFFFFF" stroke-width="1.5"/><circle cx="109.4" cy="59.3" r="1.9" fill="#2A1B12" stroke="none"/>\n'
    return s


def arm_down_left(sleeve, skin=SKIN):
    return f"""
    <path d="M74 102 Q60 108 58 152 L71 154 Q74 126 82 112 Z" fill="{sleeve}"/>
    <circle cx="64" cy="158" r="8" fill="{skin}"/>
"""


def arm_down_right(sleeve, skin=SKIN):
    return f"""
    <path d="M126 102 Q140 108 142 152 L129 154 Q126 126 118 112 Z" fill="{sleeve}"/>
    <circle cx="136" cy="158" r="8" fill="{skin}"/>
"""


def arm_hold_left(sleeve, hand_x=52, hand_y=140, skin=SKIN):
    """Viewer-left arm bent, hand holding a vertical pole at (hand_x, hand_y)."""
    return f"""
    <path d="M74 102 Q58 108 {hand_x + 2} {hand_y - 6} L{hand_x + 12} {hand_y + 2} Q70 126 82 114 Z" fill="{sleeve}"/>
    <circle cx="{hand_x + 2}" cy="{hand_y}" r="8.5" fill="{skin}"/>
"""


def arm_hold_right(sleeve, hand_x=148, hand_y=140, skin=SKIN):
    return f"""
    <path d="M126 102 Q142 108 {hand_x - 2} {hand_y - 6} L{hand_x - 12} {hand_y + 2} Q130 126 118 114 Z" fill="{sleeve}"/>
    <circle cx="{hand_x - 2}" cy="{hand_y}" r="8.5" fill="{skin}"/>
"""


def arm_raise_right(sleeve, hand_x=150, hand_y=66, skin=SKIN):
    return f"""
    <path d="M124 102 Q146 98 {hand_x - 2} {hand_y + 8} L{hand_x + 8} {hand_y + 12} Q152 112 128 116 Z" fill="{sleeve}"/>
    <circle cx="{hand_x + 2}" cy="{hand_y + 4}" r="8.5" fill="{skin}"/>
"""


FIGURES = {}

# 1) Mızrakçı ------------------------------------------------------------------------------------------------
FIGURES["mizrakci"] = ("Mızrakçı: sivri miğfer, zincir yakalık, kırmızı kaftan, sarmal kalkan, mızrak", f"""
    <rect x="47" y="34" width="8" height="252" rx="3" fill="#8A5A33"/>
    <path d="M51 2 L62 30 L51 40 L40 30 Z" fill="#C9D1D8"/>
    <rect x="44" y="38" width="14" height="7" rx="2" fill="#D9A441"/>
    <path d="M56 44 Q70 50 66 64 Q62 54 56 54 Z" fill="#B23A2E"/>
{legs("#2E3F5C", "#6A4128", "#26354E")}
{kaftan("#B23A2E", "#9A2F25", 222, "#D9A441")}
{belt("#D9A441")}
    <path d="M80 82 Q76 112 86 122 Q100 130 114 122 Q124 112 120 82 Z" fill="#8E98A3"/>
    <path d="M84 104 Q100 112 116 104" fill="none" stroke="#6E7883" stroke-width="2.5"/>
{arm_hold_left("#9A2F25", 46, 150)}
{head(beard="#5A3A22", mustache="#4A2E1A")}
    <path d="M76 50 Q74 22 100 4 Q126 22 124 50 Z" fill="#AEB7C0"/>
    <path d="M100 4 Q114 20 116 48 L124 50 Q126 22 100 4 Z" fill="#8C959E" stroke="none"/>
    <path d="M73 44 Q100 54 127 44 L128 52 Q100 63 72 52 Z" fill="#D9A441"/>
    <path d="M98 56 L102 56 L101.6 68 L98.4 68 Z" fill="#AEB7C0" stroke-width="2"/>
    <circle cx="100" cy="4" r="3.5" fill="#D9A441"/>
    <circle cx="146" cy="162" r="34" fill="#D9A441"/>
    <circle cx="146" cy="162" r="28" fill="#B23A2E"/>
    <path d="M146 162 m0 -22 a22 22 0 1 1 -18 10 a16 16 0 1 0 14 -7 a10 10 0 1 1 -9 6" fill="none" stroke="#F1E3BF" stroke-width="4.5"/>
    <circle cx="146" cy="162" r="7" fill="#C9D1D8"/>
    <circle cx="124" cy="152" r="8" fill="{SKIN}"/>
""")

# 2) Gözcü ---------------------------------------------------------------------------------------------------
FIGURES["gozcu"] = ("Gözcü: keçe börk, yeşil kısa kaftan, sırtta yay, eli alnında uzağa bakıyor", f"""
    <path d="M128 60 Q164 150 130 250" fill="none" stroke="{INK}" stroke-width="8"/>
    <path d="M128 60 Q164 150 130 250" fill="none" stroke="#9C6A3E" stroke-width="4"/>
    <path d="M128 60 L130 250" fill="none" stroke="#F1E3BF" stroke-width="1.5"/>
{legs("#8A7A55", "#5A3A22", "#776944")}
{kaftan("#3F7D4E", "#346A41", 206, "#D9A441")}
{belt("#7A4A2A")}
    <path d="M128 164 Q140 166 138 184 Q128 190 122 180 Z" fill="#9C6A3E"/>
{arm_down_left("#346A41")}
    <path d="M122 100 Q154 88 130 50 L110 56 Q128 84 114 112 Z" fill="#3F7D4E"/>
{head(mustache="#4A2E1A", eyes="squint", stubble=True)}
    <path d="M78 46 Q76 18 102 14 Q126 16 124 46 Z" fill="#B5864A"/>
    <path d="M102 14 Q118 4 140 22 Q128 22 122 30 Z" fill="#B5864A"/>
    <path d="M74 44 Q100 52 126 44 L126 51 Q100 60 74 51 Z" fill="#8A5A33"/>
    <path d="M136 18 Q150 8 152 22" fill="none" stroke="#B23A2E" stroke-width="4"/>
    <path d="M100 46 Q112 40 126 44 L124 50 Q112 46 102 52 Z" fill="{SKIN}"/>
    <circle cx="118" cy="47" r="8" fill="{SKIN}"/>
""")

# 3) Kılıç Ustası --------------------------------------------------------------------------------------------
FIGURES["kilic"] = ("Kılıç Ustası: sarıklı miğfer, pullu zırh, mavi kaftan, eğri kılıç", f"""
{legs("#7A2E26", "#3E2A1E", "#68271F")}
{kaftan("#2F4A7A", "#263D66", 224, "#D9A441")}
    <path d="M78 104 Q100 98 122 104 L124 150 Q100 158 76 150 Z" fill="#9AA3AD"/>
    <path d="M80 116 Q86 122 92 116 Q98 122 104 116 Q110 122 116 116 Q120 120 122 118 M78 130 Q84 136 90 130 Q96 136 102 130 Q108 136 114 130 Q120 136 124 132 M78 144 Q84 150 90 144 Q96 150 102 144 Q108 150 114 144 Q120 150 124 146" fill="none" stroke="#6E7883" stroke-width="2.5"/>
{belt("#B23A2E")}
{arm_down_left("#263D66")}
    <path d="M150 20 Q168 70 150 132 L142 130 Q156 74 140 26 Z" fill="#C9D1DE"/>
    <path d="M145 30 Q158 76 147 126" fill="none" stroke="#8C959E" stroke-width="2"/>
    <path d="M130 134 L160 128" fill="none" stroke="{INK}" stroke-width="8"/>
    <path d="M130 134 L160 128" fill="none" stroke="#D9A441" stroke-width="4"/>
    <path d="M146 132 L148 150" fill="none" stroke="{INK}" stroke-width="7"/>
    <path d="M146 132 L148 150" fill="none" stroke="#7A4A2A" stroke-width="3"/>
    <path d="M126 102 Q146 108 150 142 L138 148 Q130 124 118 114 Z" fill="#2F4A7A"/>
    <circle cx="146" cy="146" r="8.5" fill="{SKIN}"/>
{head(mustache="#3E2A1A", stubble=True)}
    <path d="M76 52 Q74 18 100 14 Q126 18 124 52 Z" fill="#AEB7C0"/>
    <path d="M100 14 Q116 22 118 50 L124 52 Q126 18 100 14 Z" fill="#8C959E" stroke="none"/>
    <path d="M72 44 Q100 34 128 44 Q130 56 126 58 Q100 50 74 58 Q70 56 72 44 Z" fill="#F6EEDC"/>
    <path d="M78 48 Q100 42 122 48 M76 54 Q100 46 124 54" fill="none" stroke="#D8CDB4" stroke-width="2.5"/>
    <path d="M100 14 L100 4" fill="none" stroke-width="3"/>
    <circle cx="100" cy="4" r="3.5" fill="#D9A441"/>
""")

# 4) Akıncı: atlı (yan görünüş) -----------------------------------------------------------------------------
FIGURES["akinci"] = ("Akıncı: kürklü kalpak ve tüy, turuncu kaftan, yay; doru atının üstünde", f"""
    <path d="M38 150 Q20 168 26 206 Q30 190 40 176" fill="#3E2A1E"/>
    <path d="M44 196 L40 252 L46 284 L58 284 L56 250 L62 204 Z" fill="#7E4E2E"/>
    <path d="M150 196 L156 250 L150 284 L162 284 L168 250 L166 200 Z" fill="#7E4E2E"/>
    <path d="M40 150 Q36 204 70 210 L140 210 Q176 206 170 150 Q162 126 120 126 L70 128 Q44 130 40 150 Z" fill="#8A5A38"/>
    <path d="M68 200 L64 252 L72 284 L84 284 L80 250 L86 206 Z" fill="#8A5A38"/>
    <path d="M134 204 L138 252 L132 284 L144 284 L150 250 L150 200 Z" fill="#8A5A38"/>
    <path d="M42 280 H86 M128 280 H166" fill="none" stroke-width="6"/>
    <path d="M142 146 Q148 100 166 72 Q176 52 194 56 L206 76 Q208 88 196 90 L184 92 Q176 112 172 150 Z" fill="#8A5A38"/>
    <path d="M170 64 L166 48 L180 58 Z" fill="#8A5A38"/>
    <path d="M164 70 Q142 96 138 144 L148 146 Q152 104 172 80 Z" fill="#3E2A1E"/>
    <circle cx="186" cy="68" r="3" fill="{INK}" stroke="none"/>
    <path d="M180 64 L200 84 M178 90 Q190 94 200 86" fill="none" stroke="#B23A2E" stroke-width="3"/>
    <circle cx="203" cy="80" r="1.8" fill="{INK}" stroke="none"/>
    <path d="M120 134 Q146 128 182 88" fill="none" stroke="#B23A2E" stroke-width="2.5"/>
    <path d="M70 128 Q100 118 128 130 L124 152 Q98 158 72 150 Z" fill="#B23A2E"/>
    <path d="M78 140 Q100 136 120 142" fill="none" stroke="#D9A441" stroke-width="3"/>
    <path d="M92 146 L88 192 L102 192 L104 150 Z" fill="#2E3F5C"/>
    <path d="M86 188 L104 188 L104 204 L82 204 Z" fill="#6A4128"/>
    <path d="M60 46 Q96 96 60 146" fill="none" stroke="{INK}" stroke-width="7"/>
    <path d="M60 46 Q96 96 60 146" fill="none" stroke="#9C6A3E" stroke-width="3.5"/>
    <path d="M60 46 L60 146" fill="none" stroke="#F1E3BF" stroke-width="1.5"/>
    <path d="M118 74 L136 70 L144 132 L128 136 Z" fill="#7A4A2A"/>
    <path d="M120 74 L114 58 M126 72 L124 54 M132 71 L134 54" fill="none" stroke-width="3"/>
    <path d="M84 84 Q100 78 116 84 L120 142 Q100 150 80 142 Z" fill="#D9792E"/>
    <path d="M84 84 Q92 80 100 80 L100 146 Q88 146 80 142 Z" fill="#BF6524" stroke="none"/>
    <path d="M84 84 Q100 78 116 84 L120 142 Q100 150 80 142 Z" fill="none"/>
    <path d="M80 124 Q100 130 120 124 L121 134 Q100 140 79 134 Z" fill="#7A4A2A"/>
    <path d="M84 88 Q70 92 66 96 L72 104 Q78 98 88 98 Z" fill="#BF6524"/>
    <circle cx="66" cy="96" r="7" fill="{SKIN}"/>
    <rect x="94" y="64" width="12" height="16" fill="{SKIN}"/>
    <path d="M82 44 Q82 24 100 24 Q118 24 118 44 Q118 66 100 72 Q82 66 82 44 Z" fill="{SKIN}"/>
    <path d="M88 56 Q100 50 112 56 Q112 70 110 76 Q108 64 100 60 Q92 64 90 76 Q88 70 88 56 Z" fill="#3E2A1A"/>
    <path d="M88 42 Q94 38 98 42 M102 42 Q106 38 112 42" fill="none" stroke-width="3"/>
    <circle cx="93" cy="47" r="2" fill="{INK}" stroke="none"/><circle cx="107" cy="47" r="2" fill="{INK}" stroke="none"/>
    <path d="M100 47 Q97 53 100 55" fill="none" stroke-width="2"/>
    <path d="M82 38 Q82 6 100 4 Q118 6 118 38 Z" fill="#B23A2E"/>
    <path d="M78 32 Q100 40 122 32 L122 42 Q100 50 78 42 Z" fill="#6A4A32"/>
    <path d="M80 36 L84 40 M88 38 L92 42 M96 39 L100 43 M104 39 L108 43 M112 38 L116 42" fill="none" stroke="#4A3220" stroke-width="2"/>
    <path d="M110 8 Q130 -2 138 10 Q124 8 116 16 Z" fill="#F6EEDC" stroke-width="2.5"/>
""", 210, 300)

# 5) Göçer ---------------------------------------------------------------------------------------------------
FIGURES["gocer"] = ("Göçer: keçe külah, yün pelerin, omzunda bohçalı asa, kır sakal", f"""
    <path d="M150 30 L148 286" fill="none" stroke="{INK}" stroke-width="9"/>
    <path d="M150 30 L148 286" fill="none" stroke="#9C6A3E" stroke-width="5"/>
    <path d="M150 34 Q172 30 176 52 Q174 74 152 72 Q140 64 142 48 Q144 36 150 34 Z" fill="#B5864A"/>
    <path d="M146 44 L174 60 M158 34 L164 70" fill="none" stroke="#8A5A33" stroke-width="2.5"/>
{legs("#7A6A52", "#5A3A22", "#6A5B45")}
    <path d="M68 100 Q100 88 132 100 L146 236 Q100 248 54 236 Z" fill="#9C8466"/>
    <path d="M68 100 Q84 92 100 92 L100 244 Q76 244 54 236 Z" fill="#8A7458" stroke="none"/>
    <path d="M68 100 Q100 88 132 100 L146 236 Q100 248 54 236 Z" fill="none"/>
    <path d="M60 200 Q100 210 140 200 M58 220 Q100 230 142 220" fill="none" stroke="#7A6448" stroke-width="2.5"/>
{belt("#5A3A22", "#B5864A")}
{arm_down_left("#8A7458")}
{arm_hold_right("#9C8466", 152, 128)}
{head(beard="#E6E1D6", mustache="#D8D3C8", eyes="kind")}
    <path d="M100 100 Q90 104 88 96" fill="none" stroke="#C7C2B6" stroke-width="2"/>
    <path d="M78 48 Q80 10 100 6 Q120 10 122 48 Z" fill="#C9A061"/>
    <path d="M100 6 Q114 14 116 46 L122 48 Q120 10 100 6 Z" fill="#B08A4E" stroke="none"/>
    <path d="M74 44 Q100 52 126 44 L126 52 Q100 60 74 52 Z" fill="#8A5A33"/>
""")

# 6) Subaşı --------------------------------------------------------------------------------------------------
FIGURES["subasi"] = ("Subaşı: büyük beyaz kavuk, kürk yakalı mor kaftan, omzunda gürz, kır sakal", f"""
{legs("#3E2A4A", "#5A3A22", "#352340")}
{kaftan("#6A3A7A", "#5A3068", 236, "#D9A441")}
    <path d="M72 100 Q100 88 128 100 L130 118 Q100 106 70 118 Z" fill="#B58A5A"/>
    <path d="M74 108 L78 116 M86 104 L88 112 M100 102 L100 110 M114 104 L112 112 M126 108 L122 116" fill="none" stroke="#8A6440" stroke-width="2"/>
    <path d="M100 118 L100 240" fill="none" stroke="#B58A5A" stroke-width="10"/>
    <path d="M100 118 L100 240" fill="none" stroke-width="1.5"/>
{belt("#B23A2E", "#D9A441")}
{arm_down_left("#5A3068")}
    <path d="M150 50 L130 150" fill="none" stroke="{INK}" stroke-width="8"/>
    <path d="M150 50 L130 150" fill="none" stroke="#7A4A2A" stroke-width="4"/>
    <circle cx="152" cy="44" r="15" fill="#AEB7C0"/>
    <path d="M152 26 L152 62 M134 44 L170 44 M140 32 L164 56 M164 32 L140 56" fill="none" stroke="#8C959E" stroke-width="3"/>
    <circle cx="152" cy="44" r="15" fill="none"/>
{arm_hold_right("#6A3A7A", 144, 120)}
{head(beard="#D8D3C8", mustache="#BDB8AD")}
    <path d="M72 46 Q66 8 100 4 Q134 8 128 46 Q100 38 72 46 Z" fill="#F6EEDC"/>
    <path d="M76 36 Q100 26 124 36 M74 26 Q100 14 126 26" fill="none" stroke="#D8CDB4" stroke-width="2.5"/>
    <path d="M92 6 Q100 -2 108 6 L106 14 Q100 10 94 14 Z" fill="#B23A2E"/>
    <path d="M118 12 Q132 2 138 14 Q128 12 122 20 Z" fill="#3F7D4E" stroke-width="2.5"/>
""")

# 7) Eşkıya --------------------------------------------------------------------------------------------------
FIGURES["eskiya"] = ("Eşkıya: sarılı kırmızı yemeni, yüz bezi, deri yelek, kalkık yatağan, çarık", f"""
{legs("#3A3A3A", "#7A5A3A", "#303030")}
    <path d="M74 264 L99 264 M101 264 L126 264" fill="none" stroke="#C9A061" stroke-width="3"/>
    <path d="M72 100 Q100 92 128 100 L136 206 Q100 214 64 206 Z" fill="#D8C8A4"/>
    <path d="M72 100 Q86 94 98 96 L98 210 Q80 210 64 206 Z" fill="#7A4A2A"/>
    <path d="M128 100 Q114 94 102 96 L102 210 Q120 210 136 206 Z" fill="#7A4A2A"/>
    <path d="M76 120 L84 116 M74 150 L82 146 M124 120 L116 116 M126 150 L118 146" fill="none" stroke-width="2.5"/>
    <path d="M64 168 Q100 180 136 168 L137 182 Q100 194 63 182 Z" fill="#A88A55"/>
    <path d="M96 186 L90 206 M104 188 L104 210" fill="none" stroke-width="3"/>
    <path d="M58 158 Q54 178 66 186 L74 180 Q66 172 68 160 Z" fill="#7A4A2A"/>
    <path d="M62 160 L64 182" fill="none" stroke="#C9D1D8" stroke-width="4"/>
{arm_down_left("#D8C8A4", SKIN_DARK)}
    <path d="M158 14 Q178 50 160 96 L152 92 Q168 52 148 20 Z" fill="#C9D1DE"/>
    <path d="M153 22 Q170 54 156 90" fill="none" stroke="#8C959E" stroke-width="2"/>
    <path d="M144 96 L166 92" fill="none" stroke="{INK}" stroke-width="8"/>
    <path d="M144 96 L166 92" fill="none" stroke="#D9A441" stroke-width="4"/>
{arm_raise_right("#D8C8A4", 150, 94, SKIN_DARK)}
{head(SKIN_DARK, eyes="squint")}
    <path d="M78 64 Q100 56 122 64 Q122 84 100 96 Q78 84 78 64 Z" fill="#4A3A32"/>
    <path d="M100 96 L94 110 L106 110 Z" fill="#4A3A32"/>
    <path d="M114 46 L120 60" fill="none" stroke="#8E4A3A" stroke-width="2.5"/>
    <path d="M74 50 Q70 18 100 12 Q130 18 126 50 Q100 40 74 50 Z" fill="#8E2F27"/>
    <path d="M76 38 Q100 28 124 38 M76 46 Q100 36 124 46" fill="none" stroke="#6E231D" stroke-width="2.5"/>
    <path d="M122 30 Q140 36 136 58 Q132 46 124 44 Z" fill="#8E2F27"/>
    <circle cx="77" cy="70" r="4" fill="none" stroke="#D9A441" stroke-width="2.5"/>
""")

# 8) Eşkıya Okçusu -------------------------------------------------------------------------------------------
FIGURES["okcu"] = ("Eşkıya Okçusu: kukuletalı yeşil pelerin, sırtta okluk, elde yay", f"""
    <path d="M118 34 L136 28 L150 120 L132 124 Z" fill="#7A4A2A"/>
    <path d="M120 34 L114 16 M126 32 L124 12 M132 30 L136 12" fill="none" stroke-width="3"/>
    <path d="M110 14 L118 18 L114 8 Z M120 10 L128 14 L126 4 Z M132 10 L140 16 L140 6 Z" fill="#F1E3BF" stroke-width="2"/>
{legs("#5A4A3A", "#3E2A1E", "#4E4032")}
    <path d="M66 100 Q100 88 134 100 L146 230 Q100 242 54 230 Z" fill="#4F6B3A"/>
    <path d="M66 100 Q84 92 100 92 L100 238 Q76 238 54 230 Z" fill="#435C31" stroke="none"/>
    <path d="M66 100 Q100 88 134 100 L146 230 Q100 242 54 230 Z" fill="none"/>
    <path d="M90 104 L100 118 L110 104" fill="none" stroke-width="3"/>
    <circle cx="100" cy="118" r="5" fill="#D9A441"/>
{belt("#7A4A2A", "#B5864A")}
    <path d="M40 40 Q80 140 40 240" fill="none" stroke="{INK}" stroke-width="9"/>
    <path d="M40 40 Q80 140 40 240" fill="none" stroke="#7A4A2A" stroke-width="5"/>
    <path d="M40 40 L40 240" fill="none" stroke="#F1E3BF" stroke-width="2"/>
{arm_hold_left("#435C31", 58, 140)}
{arm_down_right("#4F6B3A")}
{head(mustache="#3E2A1A", stubble=True)}
    <path d="M70 76 Q64 10 100 4 Q136 10 130 76 Q124 46 116 40 Q100 32 84 40 Q76 46 70 76 Z" fill="#5C7A44"/>
    <path d="M100 4 Q126 14 128 60 Q122 44 114 38 Z" fill="#4F6B3A" stroke="none"/>
    <path d="M84 40 Q100 32 116 40" fill="none" stroke-width="3.5"/>
""")

# 9) Kurt (yan görünüş) --------------------------------------------------------------------------------------
FIGURES["kurt"] = ("Kurt: yan görünüş, gri post, kabarık kuyruk, sarı göz", """
    <g transform="translate(4 22) scale(0.92)">
    <path d="M30 150 Q8 170 14 214 Q26 196 40 176 Z" fill="#7F8A91"/>
    <path d="M44 196 L38 256 L44 284 L56 284 L54 252 L62 206 Z" fill="#6D777E"/>
    <path d="M136 196 L142 254 L136 284 L148 284 L154 252 L152 200 Z" fill="#6D777E"/>
    <path d="M36 150 Q34 204 70 208 L138 206 Q168 200 164 150 Q156 124 118 126 L70 126 Q40 128 36 150 Z" fill="#8E99A0"/>
    <path d="M60 180 Q100 196 140 182 Q150 200 138 206 L70 208 Q52 202 60 180 Z" fill="#C9D0D4" stroke="none"/>
    <path d="M36 150 Q34 204 70 208 L138 206 Q168 200 164 150 Q156 124 118 126 L70 126 Q40 128 36 150 Z" fill="none"/>
    <path d="M70 200 L64 256 L72 284 L84 284 L80 252 L88 206 Z" fill="#8E99A0"/>
    <path d="M128 202 L130 256 L124 284 L136 284 L142 254 L144 200 Z" fill="#8E99A0"/>
    <path d="M144 162 Q140 122 156 104 Q166 92 178 96 L198 110 Q205 116 199 124 L180 132 Q176 148 170 162 Z" fill="#8E99A0"/>
    <path d="M178 112 L198 112 Q202 120 196 123 L180 126 Z" fill="#C9D0D4" stroke="none"/>
    <path d="M144 162 Q140 122 156 104 Q166 92 178 96 L198 110 Q205 116 199 124 L180 132 Q176 148 170 162 Z" fill="none"/>
    <path d="M158 104 L156 74 L176 98 Z" fill="#7F8A91"/>
    <path d="M160 100 L159 84 L170 96 Z" fill="#D9A88A" stroke-width="2.5"/>
    <path d="M180 132 L198 124 Q198 134 184 138 Z" fill="#9A3A34" stroke-width="2.5"/>
    <circle cx="200" cy="115" r="4" fill="#2A1B12"/>
    <path d="M168 106 Q174 102 180 107 Q174 111 168 106 Z" fill="#E8B830" stroke-width="2"/>
    <path d="M146 156 L138 136 L150 144 L150 124 L160 140" fill="#B9C1C6" stroke-width="2.5"/>
    </g>
""")

# 10) Yaban Domuzu (yan görünüş) -----------------------------------------------------------------------------
FIGURES["domuz"] = ("Yaban Domuzu: yan görünüş, koyu kıllı post, kıvrık dişler", """
    <g transform="translate(6 22) scale(0.92)">
    <path d="M30 170 Q20 176 22 190" fill="none" stroke-width="4"/>
    <path d="M52 216 L48 260 L56 284 L68 284 L66 256 L72 220 Z" fill="#4A3424"/>
    <path d="M128 216 L132 258 L128 284 L140 284 L144 256 L144 214 Z" fill="#4A3424"/>
    <path d="M30 186 Q28 228 70 230 L140 228 Q178 224 176 176 Q172 140 130 136 L70 140 Q30 146 30 186 Z" fill="#6E4E3A"/>
    <path d="M70 140 L76 122 L84 138 L92 118 L100 136 L108 116 L116 134 L124 118 L130 136" fill="#3E2A1E" stroke-width="2.5"/>
    <path d="M70 222 L66 262 L74 284 L86 284 L84 258 L90 226 Z" fill="#5A4030"/>
    <path d="M118 224 L120 260 L116 284 L128 284 L132 258 L134 222 Z" fill="#5A4030"/>
    <path d="M164 150 Q190 160 196 190 Q198 202 188 204 L166 200 Q156 186 160 166 Z" fill="#6E4E3A"/>
    <ellipse cx="192" cy="196" rx="7" ry="9" fill="#C99A84"/>
    <circle cx="192" cy="194" r="1.8" fill="#2A1B12" stroke="none"/>
    <path d="M182 200 Q184 180 196 176 Q190 188 188 200 Z" fill="#F6EEDC" stroke-width="2.5"/>
    <path d="M166 148 L162 128 L176 144 Z" fill="#5A4030"/>
    <circle cx="176" cy="166" r="3.5" fill="#2A1B12"/>
    </g>
""")

# 11) Ayı (arka ayakları üstünde) ----------------------------------------------------------------------------
FIGURES["ayi"] = ("Ayı: arka ayakları üstünde duran iri kahverengi ayı", """
    <path d="M66 220 Q58 262 62 284 L96 284 L94 236 Z" fill="#6A4128"/>
    <path d="M134 220 Q142 262 138 284 L104 284 L106 236 Z" fill="#6A4128"/>
    <path d="M58 282 L96 282 M104 282 L142 282" fill="none" stroke-width="5"/>
    <path d="M50 150 Q46 92 100 86 Q154 92 150 150 Q156 230 100 240 Q44 230 50 150 Z" fill="#7E5133"/>
    <path d="M74 140 Q100 128 126 140 Q132 200 100 222 Q68 200 74 140 Z" fill="#A8774F" stroke="none"/>
    <path d="M50 150 Q46 92 100 86 Q154 92 150 150 Q156 230 100 240 Q44 230 50 150 Z" fill="none"/>
    <path d="M56 108 Q24 120 26 168 L44 172 Q46 140 66 128 Z" fill="#7E5133"/>
    <path d="M144 108 Q176 120 174 168 L156 172 Q154 140 134 128 Z" fill="#7E5133"/>
    <circle cx="34" cy="172" r="12" fill="#6A4128"/>
    <circle cx="166" cy="172" r="12" fill="#6A4128"/>
    <path d="M26 178 L22 186 M32 182 L30 190 M38 182 L38 190 M174 178 L178 186 M168 182 L170 190 M162 182 L162 190" fill="none" stroke-width="3"/>
    <circle cx="68" cy="34" r="16" fill="#7E5133"/>
    <circle cx="68" cy="34" r="8" fill="#B88A64" stroke-width="2.5"/>
    <circle cx="132" cy="34" r="16" fill="#7E5133"/>
    <circle cx="132" cy="34" r="8" fill="#B88A64" stroke-width="2.5"/>
    <path d="M60 64 Q60 26 100 24 Q140 26 140 64 Q142 100 100 106 Q58 100 60 64 Z" fill="#8A5A38"/>
    <path d="M80 80 Q80 62 100 60 Q120 62 120 80 Q120 98 100 100 Q80 98 80 80 Z" fill="#C9A27A"/>
    <path d="M90 70 Q100 64 110 70 Q110 80 100 81 Q90 80 90 70 Z" fill="#2A1B12"/>
    <path d="M100 81 L100 88 M92 92 Q96 96 100 88 Q104 96 108 92" fill="none" stroke-width="3"/>
    <circle cx="84" cy="56" r="3.8" fill="#2A1B12"/>
    <circle cx="116" cy="56" r="3.8" fill="#2A1B12"/>
""")

os.makedirs(OUT, exist_ok=True)
names = []
for uid, spec in FIGURES.items():
    desc, body = spec[0], spec[1]
    w, h = (spec[2], spec[3]) if len(spec) > 2 else (200, 300)
    path = os.path.join(OUT, uid + ".svg")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(svg(desc, body, w, h))
    with open(path + ".import", "w", encoding="utf-8", newline="\n") as f:
        f.write('[remap]\n\nimporter="keep"\n')
    names.append("assets/figures/%s.svg" % uid)
print(" ".join(names))
