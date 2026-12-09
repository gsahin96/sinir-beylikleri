// Görünüm çevresinin (Scenery) tek meshi: köşe rengi + rüzgârda sallanma. Zeminden yükseldikçe (ground_y'den
// sway_height m'de tam) yaprak ve otlar rüzgâr yönüne eğilir ve salınır; zemin, tarla ve yollar kıpırdamaz.
// Rüzgâr küresel değişken `wind` (x, z: yön; z bileşeni güç, 0 = efektler kapalı; Ambience ayarlar).
shader_type spatial;
render_mode cull_back;

global uniform vec4 wind;
uniform float ground_y = 0.0;
uniform float sway_height = 1.8;
uniform float amplitude = 0.07;
uniform float frequency = 1.3;

void vertex() {
	// Köşe rengi sRGB'de (StandardMaterial3D'nin vertex_color_is_srgb dönüşümü).
	vec3 c = COLOR.rgb;
	COLOR.rgb = mix(pow((c + vec3(0.055)) * (1.0 / 1.055), vec3(2.4)), c * (1.0 / 12.92), lessThan(c, vec3(0.04045)));
	float h = clamp((VERTEX.y - ground_y) / sway_height, 0.0, 1.6);
	if (h > 0.0 && wind.z > 0.0) {
		vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float phase = world.x * 0.31 + world.z * 0.23;
		float gust = 0.65 + 0.35 * sin(TIME * 0.27 + phase * 0.11);
		float swing = sin(TIME * frequency + phase);
		vec2 dir = normalize(wind.xy);
		float bend = amplitude * wind.z * h * h * gust;
		VERTEX.xz += dir * bend * (0.55 + 0.45 * swing) + vec2(-dir.y, dir.x) * bend * 0.25 * sin(TIME * frequency * 1.7 + phase);
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
}
