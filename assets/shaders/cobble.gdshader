shader_type spatial;
// Arnavut kaldırımı (köy sokakları ve meydan; TownStreets): dünya konumundan Voronoi hücreleri, her taş üç
// renkten birinin karışımı, kenarları koyulaşır (yuvarlak taş), aralarında harç. Renkler ve taş boyu visuals.json ›
// village_town.params.cobble.

uniform vec4 stone_a : source_color = vec4(0.73, 0.68, 0.60, 1.0);
uniform vec4 stone_b : source_color = vec4(0.65, 0.61, 0.52, 1.0);
uniform vec4 stone_c : source_color = vec4(0.78, 0.74, 0.65, 1.0);
uniform vec4 mortar : source_color = vec4(0.49, 0.45, 0.38, 1.0);
// Taşın ortalama boyu (m).
uniform float cell = 0.26;
// Taşın kenarında koyulaşan bant (hücre boyuna oranla) ve koyulaşma miktarı.
uniform float bevel = 0.22;
uniform float bevel_dark = 0.22;
// Harç çizgisinin kalınlığı (hücre boyuna oranla).
uniform float joint = 0.05;

varying vec3 world_pos;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz / cell;
	vec2 base = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 id = base;
	vec2 r1 = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 o = 0.15 + 0.7 * hash2(base + g);
			vec2 r = g + o - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = base + g;
				r1 = r;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	// Kenara yaklaşık uzaklık (hücre biriminde).
	float edge = (sqrt(d2) - sqrt(d1)) * 0.5;
	vec2 h = hash2(id + 17.0);
	vec3 stone = h.x < 0.5 ? mix(stone_a.rgb, stone_b.rgb, h.y) : mix(stone_a.rgb, stone_c.rgb, h.y);
	stone *= 1.0 - bevel_dark * (1.0 - smoothstep(0.0, bevel, edge));
	// Işık sol üstten: taşın o tarafı biraz açık.
	stone *= 1.0 + 0.08 * clamp(-(r1.x + r1.y), -1.0, 1.0);
	float aa = fwidth(edge) * 1.2;
	ALBEDO = mix(mortar.rgb, stone, smoothstep(joint, joint + aa + 0.01, edge));
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
