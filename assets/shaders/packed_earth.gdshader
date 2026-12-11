shader_type spatial;
// Sur içinin sıkıştırılmış toprak zemini (TownStreets): iki renk arasında değer gürültüsüyle lekeler ve ince
// kum tanesi; isteğe bağlı çimen lekeleri. Renkler visuals.json › village_town.params.earth.

uniform vec4 color_a : source_color = vec4(0.79, 0.71, 0.55, 1.0);
uniform vec4 color_b : source_color = vec4(0.73, 0.64, 0.48, 1.0);
uniform vec4 grass : source_color = vec4(0.55, 0.62, 0.35, 1.0);
// Çimen lekelerinin payı (0 = yok).
uniform float grass_amount = 0.0;
// Lekelerin boyu (m).
uniform float scale = 3.0;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz / scale;
	float n = noise(p) * 0.6 + noise(p * 2.7 + 5.3) * 0.3 + noise(p * 7.1 + 1.7) * 0.1;
	vec3 c = mix(color_a.rgb, color_b.rgb, smoothstep(0.3, 0.75, n));
	float g = noise(p * 0.55 + 11.3) * 0.75 + noise(p * 3.1 + 2.1) * 0.25;
	c = mix(c, grass.rgb * (0.92 + 0.16 * n), smoothstep(1.0 - grass_amount, 1.0 - grass_amount + 0.08, g));
	c *= 0.96 + 0.08 * hash(floor(world_pos.xz * 14.0));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
