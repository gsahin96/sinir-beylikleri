// 2B bina çizimindeki suyun üstüne konan hareketli katman (SpriteBuildingModel, params.water_mask): kameraya dönük
// levha (Sprite3D billboard'u gölgelendiricide); maskenin saydamlığı suyun yeri. Akış yönünde (`flow`, resmin UV'sinde)
// kayan açık şeritler ve parıltılar. Efektler kapalıyken (küresel `wind`'in z bileşeni 0) desen durur.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

global uniform vec4 wind;
uniform sampler2D mask : source_color, filter_linear_mipmap;
uniform vec2 flow = vec2(1.0, -0.55);
// Desen sıklığı (resmin genişliği başına), akış hızı (resim genişliği/sn) ve görünürlük.
uniform float scale = 18.0;
uniform float speed = 0.05;
uniform float strength = 0.6;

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
	// Billboard: levha hep kameraya dönük (Sprite3D'nin kendi malzemesi yerine).
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float m = texture(mask, UV).a;
	float t = wind.z > 0.0 ? TIME * speed : 0.0;
	vec2 dir = normalize(flow);
	vec2 p = UV * scale;
	// Akış boyunca uzun, enine kısa desen; akış yönünde kayar.
	vec2 q = vec2(dot(p, dir), dot(p, vec2(-dir.y, dir.x)));
	q.x -= t * scale;
	float n1 = noise(vec2(q.x * 0.5, q.y * 2.6));
	float n2 = noise(vec2(q.x * 1.2 + 5.0, q.y * 4.2));
	float streak = smoothstep(0.55, 0.82, n1 * 0.6 + n2 * 0.4);
	float glint = smoothstep(0.78, 0.92, noise(q * 2.8 + vec2(-t * scale * 0.8, 1.7)));
	ALBEDO = vec3(1.0);
	ALPHA = m * clamp(streak * 0.5 + glint * 0.9, 0.0, 1.0) * strength;
}
