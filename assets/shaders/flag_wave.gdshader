// Rüzgârda dalgalanan bayrak bezi (BuildingModel._flag): bölünmüş dörtgen; direğe bağlı kenar (UV.x = 0) sabit,
// serbest uca doğru dalga büyür; `hanging` ise üst kenar (UV.y = 0) sabit, alt uç salınır (asılı sancak). Rüzgâr küresel `wind` (z bileşeni güç; 0 = efektler kapalı, bayrak düz durur).
shader_type spatial;
render_mode cull_disabled;

global uniform vec4 wind;
uniform vec4 color : source_color = vec4(0.72, 0.2, 0.18, 1.0);
uniform vec4 highlight : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float highlight_energy = 0.0;
uniform float amplitude = 0.07;
uniform float speed = 4.0;
uniform bool hanging = false;
// Medeniyet bayrağı (WallModel kapıları): doku varsa renk yerine o çizilir; asılı sancakta yatay bayrak 90° döner.
uniform bool use_texture = false;
uniform sampler2D flag_texture : source_color, filter_linear_mipmap;

void vertex() {
	if (wind.z > 0.0) {
		vec3 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float phase = world.x * 0.9 + world.z * 0.7;
		float t = hanging ? UV.y : UV.x;
		float wave = sin(TIME * speed - t * 5.0 + phase) + 0.4 * sin(TIME * speed * 1.9 - t * 9.0 + phase * 1.3);
		VERTEX.z += wave * amplitude * wind.z * t;
		VERTEX.y += cos(TIME * speed * 0.8 - t * 4.0 + phase) * amplitude * 0.3 * wind.z * t;
	}
}

void fragment() {
	if (use_texture) {
		vec2 uv = hanging ? vec2(UV.y, 1.0 - UV.x) : UV;
		ALBEDO = texture(flag_texture, uv).rgb;
	} else {
		ALBEDO = color.rgb;
	}
	ROUGHNESS = 0.9;
	EMISSION = highlight.rgb * highlight_energy;
}
