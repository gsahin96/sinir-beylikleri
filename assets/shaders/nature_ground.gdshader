// Yeni doğanın zemini (gorseller.md §4.72): çim dokusu altıgen örneklemeyle (tekrarı görünmez), 15-40 m'lik renk
// lekeleri ve seyrek çıplak toprak; çimin rengi mevsimle (küresel `season_ground`). Toprak yol maskeden gelir
// (GroundMask), kenarı gürültüyle kırılır. Dokular SurfaceTextures katmanları; zemin düz, dünya xz'siyle örneklenir.
shader_type spatial;

global uniform vec4 season_ground;
uniform sampler2DArray albedo_layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_mask : filter_linear, repeat_disable;
uniform float half_size = 112.0;
uniform int grass_layer = 10;
uniform int soil_layer = 12;
uniform int road_layer = 11;
uniform vec3 road_color : source_color = vec3(0.60, 0.54, 0.40);
uniform vec3 soil_color : source_color = vec3(0.41, 0.36, 0.25);
uniform float grass_size = 2.6;

varying vec2 at;

// Küresel renk sRGB gelir (Godot 4.7 source_color olsa da çevirmiyor; ölçüldü): burada doğrusala çevrilir.
vec3 linear(vec3 c) {
	return pow(c, vec3(2.2));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

// Tam sayılı karma: sin() tabanlısı komşu hücrelerde yuvarlama farkıyla düz dikiş bırakıyordu.
vec2 hash2(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + 32768) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	n ^= n >> 15u;
	n *= 2246822519u;
	return vec2(float(n & 65535u), float(n >> 16u)) / 65535.0;
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1.0, 0.0)).x, f.x),
			mix(hash2(i + vec2(0.0, 1.0)).x, hash2(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

// Dokunun kendi ortalamasına göre ayrıntısı (rengi shader verir).
vec3 detail(vec3 tex, int layer) {
	return min(tex / max(textureLod(albedo_layers, vec3(0.5, 0.5, float(layer)), 12.0).rgb, vec3(0.02)), vec3(1.8));
}

// Altıgen örnekleme: üçgen ızgaranın üç köşesinin rastgele kaydırılmış örnekleri, ağırlıkları keskinleştirilmiş.
vec3 hex_grass(vec2 uv) {
	vec2 skewed = mat2(vec2(1.0, 0.0), vec2(-0.57735027, 1.15470054)) * uv * 1.6;
	vec2 cell = floor(skewed);
	vec2 f = fract(skewed);
	bool upper = f.x + f.y > 1.0;
	vec2 c0 = upper ? cell + vec2(1.0) : cell;
	vec3 w = upper ? vec3(f.x + f.y - 1.0, 1.0 - f.y, 1.0 - f.x) : vec3(1.0 - f.x - f.y, f.x, f.y);
	w = pow(w, vec3(4.0));
	w /= w.x + w.y + w.z;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float l = float(grass_layer);
	return textureGrad(albedo_layers, vec3(uv + hash2(c0), l), dx, dy).rgb * w.x
			+ textureGrad(albedo_layers, vec3(uv + hash2(cell + vec2(1.0, 0.0)), l), dx, dy).rgb * w.y
			+ textureGrad(albedo_layers, vec3(uv + hash2(cell + vec2(0.0, 1.0)), l), dx, dy).rgb * w.z;
}

void fragment() {
	float broad = value_noise(at / 27.0) * 0.6 + value_noise(at / 11.0 + 7.3) * 0.4;
	float fine = value_noise(at * 1.7) * 0.6 + value_noise(at * 4.3 + 3.1) * 0.4;
	// Çim: koyu yeşilden sarımsı kuruya kayan geniş lekeler.
	vec3 grass = linear(season_ground.rgb) * mix(vec3(0.62, 0.78, 0.6), vec3(1.22, 1.1, 1.05), smoothstep(0.25, 0.75, broad))
			* mix(vec3(1.0), detail(hex_grass(at / grass_size), grass_layer), 0.75);
	// Seyrek çıplak toprak lekeleri.
	float bare = smoothstep(0.62, 0.8, value_noise(at / 6.0 + 19.0) * 0.7 + fine * 0.3) * 0.55;
	vec3 soil = soil_color * detail(texture(albedo_layers, vec3(at / 3.0, float(soil_layer))).rgb, soil_layer);
	vec3 color = mix(grass, soil, bare);
	// Yol: ortası açık ve düz, kenarı kırık; hemen yanında ezilmiş toprak.
	float mask = texture(road_mask, at / (2.0 * half_size) + 0.5).r;
	float ragged = mask + (fine - 0.5) * 0.9 * (1.0 - abs(mask * 2.0 - 1.0));
	vec3 road = road_color * mix(0.86, 1.06, fine)
			* detail(texture(albedo_layers, vec3(at / 2.5, float(road_layer))).rgb, road_layer);
	color = mix(color, soil, smoothstep(0.08, 0.4, ragged) * 0.6);
	color = mix(color, road, smoothstep(0.4, 0.75, ragged));
	ALBEDO = color;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
