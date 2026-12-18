shader_type spatial;
render_mode cull_disabled;
// Yüzey dokuları (CLAUDE.md §4.69; SurfaceTextures): köşe rengi paletin rengi, UV.x malzeme katmanı (0 = dokusuz,
// n = Texture2DArray'in n−1. katmanı). Doku dünyaya göre üç eksenden sarılır (triplanar; model UV istemez) ve
// "ayrıntı" olarak uygulanır: dokunun rengi kendi ortalamasına bölünür, palet rengiyle çarpılır. Renkler paletten
// kalır (Osmanlı kiremidi kırmızı, Japon kiremidi gri), yüzey gerçek taş, kiremit, ahşap olur.

uniform sampler2DArray albedo_layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normal_layers : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Katman başına: dokunun bir tekrarının boyu (m) ve ayrıntının gücü (0 = düz palet rengi, 1 = tam).
uniform float layer_size[16];
uniform float layer_strength[16];
uniform float normal_strength = 0.8;
// ≥ 0 ise köşe UV'si yerine bu katman (tek malzemeli parçalar: sur); renk de base_color'dan (köşe rengi yok: beyaz).
uniform int fixed_layer = -1;
uniform vec4 base_color : source_color = vec4(1.0);
uniform float roughness = 0.9;
// Seçim vurgusu (BuildingModel.set_selected).
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;

varying vec3 world_pos;
varying vec3 world_normal;
varying flat int layer;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	layer = fixed_layer >= 0 ? fixed_layer : int(UV.x + 0.5) - 1;
}

void fragment() {
	// Palet renkleri sRGB (StandardMaterial3D'deki vertex_color_is_srgb gibi doğrusala çevrilir).
	vec3 c = COLOR.rgb;
	vec3 base = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
	base *= base_color.rgb;
	ALBEDO = base;
	ROUGHNESS = roughness;
	EMISSION = emission_color * emission_energy;
	if (layer >= 0) {
		vec3 n = normalize(world_normal);
		vec3 w = pow(abs(n), vec3(4.0));
		w /= (w.x + w.y + w.z);
		vec3 p = world_pos / max(layer_size[layer], 0.01);
		float l = float(layer);
		vec3 cx = texture(albedo_layers, vec3(p.zy, l)).rgb;
		vec3 cy = texture(albedo_layers, vec3(p.xz, l)).rgb;
		vec3 cz = texture(albedo_layers, vec3(p.xy, l)).rgb;
		vec3 tex = cx * w.x + cy * w.y + cz * w.z;
		// Dokunun ortalaması (en küçük mip): ayrıntı ortalamada 1, rengi palet verir.
		vec3 mean = max(textureLod(albedo_layers, vec3(0.5, 0.5, l), 12.0).rgb, vec3(0.02));
		vec3 detail = clamp(tex / mean, vec3(0.0), vec3(1.8));
		ALBEDO = base * mix(vec3(1.0), detail, layer_strength[layer]);
		// Kabartma: üç izdüşümün normalleri dünya normaline yeşil-kanal ("UDN") karışımıyla.
		vec3 tx = texture(normal_layers, vec3(p.zy, l)).xyz * 2.0 - 1.0;
		vec3 ty = texture(normal_layers, vec3(p.xz, l)).xyz * 2.0 - 1.0;
		vec3 tz = texture(normal_layers, vec3(p.xy, l)).xyz * 2.0 - 1.0;
		float k = normal_strength * layer_strength[layer];
		vec3 nx = vec3(n.x, tx.y * k + n.y, tx.x * k + n.z);
		vec3 ny = vec3(ty.x * k + n.x, n.y, ty.y * k + n.z);
		vec3 nz = vec3(tz.x * k + n.x, tz.y * k + n.y, n.z);
		vec3 world_n = normalize(nx * w.x + ny * w.y + nz * w.z);
		NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	}
}
