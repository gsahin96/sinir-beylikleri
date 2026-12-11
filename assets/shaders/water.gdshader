// Hareketli su (Görkem'in isteği, 2026-12-11; Ambience.water_material): yüzeyde kayan iki katman dalga, açık
// lekeler ve parıltılar. Modellerde düz renk (`color`); haritada köşe rengi (`use_vertex_color`): yalnızca rengi
// water_a / water_b'ye yakın ve yukarı bakan yüzler su sayılır (göl karesinin üstü, vaha göleti), kalanı köşe rengiyle
// olduğu gibi çizilir. Efektler kapalıyken (küresel `wind`'in z bileşeni 0) desen durur.
shader_type spatial;
render_mode cull_disabled;

global uniform vec4 wind;
uniform vec4 color : source_color = vec4(0.37, 0.56, 0.69, 1.0);
uniform bool use_vertex_color = false;
// Köşe rengiyle karşılaştırılan su renkleri (ham sRGB; source_color değil, köşe rengi de ham gelir).
uniform vec4 water_a = vec4(0.5, 0.7, 0.77, 1.0);
uniform vec4 water_b = vec4(0.37, 0.56, 0.69, 1.0);
uniform float tolerance = 0.03;
uniform vec4 highlight : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float highlight_energy = 0.0;
// Dalga sıklığı (1/m), akış hızı (m/sn), parıltı ve leke güçleri.
uniform float scale = 1.4;
uniform float speed = 0.25;
uniform float sparkle = 0.55;
uniform float ripple = 0.22;
// Nehir (Scenery): UV.x akış boyunca metre, UV.y enine metre; desen akış yönünde `flow_speed` katı hızla kayar.
uniform bool uv_flow = false;
uniform float flow_speed = 3.0;

varying vec3 world_pos;
varying float facing_up;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

vec3 srgb_to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing_up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).y;
}

void fragment() {
	vec3 base = color.rgb;
	bool water = facing_up > 0.7;   // yalnızca yüzey; yan yüzler düz renk
	if (use_vertex_color) {
		vec3 raw = COLOR.rgb;
		base = srgb_to_linear(raw);
		float d = min(distance(raw, water_a.rgb), distance(raw, water_b.rgb));
		water = water && d < tolerance;
	}
	vec3 c = base;
	if (water) {
		float t = wind.z > 0.0 ? TIME * speed : 0.0;
		vec2 p = world_pos.xz * scale;
		vec2 drift = vec2(t, t * 0.6);
		if (uv_flow) {
			// Akış boyunca uzamış desen, akış yönünde kayar.
			p = vec2(UV.x * 0.6, UV.y * 1.6) * scale;
			drift = vec2(-t * flow_speed, 0.0);
		}
		float w1 = noise(p + drift);
		float w2 = noise(p * 2.1 + drift * 1.3 + 3.7);
		float waves = w1 * 0.6 + w2 * 0.4;
		c *= 1.0 - ripple * 0.5 + ripple * waves;
		float glint = noise(p * 5.5 + (uv_flow ? drift * 4.0 : vec2(-t * 1.6, t * 1.1)) + 7.1) * waves;
		c = mix(c, vec3(1.0), smoothstep(0.43, 0.5, glint) * sparkle);
		ROUGHNESS = 0.3;
		SPECULAR = 0.6;
	} else {
		ROUGHNESS = 1.0;
		SPECULAR = 0.3;
	}
	ALBEDO = c;
	EMISSION = highlight.rgb * highlight_energy;
}
