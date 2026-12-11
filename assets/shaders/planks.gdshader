shader_type spatial;
// Tahta döşeli sokak (Viking köyü; TownStreets, visuals.json › viking:village_town.params.planks): yola enine dizilmiş
// tahtalar. UV metre cinsinden: x yol boyunca, y yola enine (meydanda dünya x, z). Her tahta üç renkten birinin
// karışımı, boyuna ince damar, aralarında koyu derz; enine uzun tahtalar plank_length'te bir kesilir (kaydırmalı).

uniform vec4 wood_a : source_color = vec4(0.55, 0.42, 0.29, 1.0);
uniform vec4 wood_b : source_color = vec4(0.47, 0.35, 0.24, 1.0);
uniform vec4 wood_c : source_color = vec4(0.62, 0.49, 0.34, 1.0);
uniform vec4 gap : source_color = vec4(0.22, 0.16, 0.11, 1.0);
// Tahtanın genişliği (yol boyunca, m) ve boyu (yola enine, m).
uniform float board = 0.24;
uniform float plank_length = 2.4;
// Derzin kalınlığı (tahta genişliğine oranla).
uniform float joint = 0.07;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = UV;
	float i = floor(p.x / board);
	float fx = fract(p.x / board);
	float shift = hash(vec2(i, 3.0)) * plank_length;
	float j = floor((p.y + shift) / plank_length);
	float fy = fract((p.y + shift) / plank_length);
	float h = hash(vec2(i, j));
	vec3 wood = h < 0.5 ? mix(wood_a.rgb, wood_b.rgb, h * 2.0) : mix(wood_a.rgb, wood_c.rgb, (h - 0.5) * 2.0);
	// Damar: tahta boyunca ince açık-koyu çizgiler.
	wood *= 0.93 + 0.07 * sin(fx * 31.0 + h * 17.0 + sin(p.y * 3.0 + h * 9.0) * 1.5);
	// Kenarlar biraz koyu (yuvarlatılmış tahta).
	float edge_x = min(fx, 1.0 - fx);
	float edge_y = min(fy, 1.0 - fy) * plank_length / board;
	float edge = min(edge_x, edge_y);
	wood *= 1.0 - 0.18 * (1.0 - smoothstep(0.0, 0.2, edge));
	float aa = fwidth(p.x / board) * 1.2;
	ALBEDO = mix(gap.rgb, wood, smoothstep(joint, joint + aa + 0.01, edge));
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
}
