// Doğa setinin yaprakları (gorseller.md §4.72): kart ağaçlar, tek atlas, MultiMesh. Karanlık durmasın diye normal karta
// değil gövdeden dışa, tepede yukarı bakar (hep yukarı baksa kar ağacı bütünüyle örter); ağaç gölge düşürür ama
// almaz (kartlar birbirini karartıyordu), dibi hafif koyudur. Yaprak dökenlerin rengi mevsimle (küresel `season_leaf`), iğne yapraklılar
// atlastaki yeşilinde kalır. Rüzgâr wind_sway.gdshader ile aynı. Mesh'in boyu 1, tabanı 0 (nature.glb).
shader_type spatial;
render_mode cull_disabled, world_vertex_coords, shadows_disabled;

global uniform vec4 wind;
global uniform vec4 season_leaf;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float deciduous = 0.0;
uniform float alpha_cut = 0.4;
// Doku koyu taranmış: leaf_gain yaprak dökenin parlaklığını (doku parlaklığı × mevsim rengi), needle_gain iğnelininkini açar.
uniform float leaf_gain = 7.0;
uniform float needle_gain = 2.3;
uniform float sway_height = 1.8;
uniform float amplitude = 0.07;
uniform float frequency = 1.3;

varying float shade;

// Küresel renk sRGB gelir (Godot 4.7 source_color olsa da çevirmiyor; ölçüldü): burada doğrusala çevrilir.
vec3 linear(vec3 c) {
	return pow(c, vec3(2.2));
}

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec3 local = (VERTEX - origin) / length(MODEL_MATRIX[1].xyz);
	shade = INSTANCE_CUSTOM.r * mix(0.6, 1.0, smoothstep(0.1, 0.8, local.y));
	NORMAL = normalize(mix(NORMAL, normalize(vec3(local.x, 0.06 * local.y, local.z)), 0.9));
	float h = clamp((VERTEX.y - origin.y) / sway_height, 0.0, 1.6);
	if (wind.z > 0.0) {
		float phase = origin.x * 0.31 + origin.z * 0.23;
		float gust = 0.65 + 0.35 * sin(TIME * 0.27 + phase * 0.11);
		float swing = sin(TIME * frequency + phase);
		vec2 dir = normalize(wind.xy);
		float bend = amplitude * wind.z * h * h * gust;
		VERTEX.xz += dir * bend * (0.55 + 0.45 * swing) + vec2(-dir.y, dir.x) * bend * 0.25 * sin(TIME * frequency * 1.7 + phase);
	}
}

void fragment() {
	vec4 tex = texture(atlas, UV);
	// Kabuk şeridi (atlasın sağ altı) mevsimle boyanmaz.
	float leaf = deciduous * (1.0 - step(0.92, UV.x) * step(0.58, UV.y));
	float lum = dot(tex.rgb, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(tex.rgb * needle_gain, clamp(lum * leaf_gain, 0.3, 1.4) * linear(season_leaf.rgb), leaf) * shade;
	ALPHA = tex.a;
	ALPHA_SCISSOR_THRESHOLD = alpha_cut;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
