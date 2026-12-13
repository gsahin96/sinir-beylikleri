shader_type canvas_item;
// Kahraman çizimlerinin "canlı resim" hareketi (HeroMotion; visuals.json › hero_motion). Doku yerinde kalır, yalnızca
// örnekleme noktası kayar: nefes (bölge ayaklardan yukarı hafifçe uzar), rüzgâr dalgası (bayrak, sancak, tüy, pelerin,
// duman; bağlı kenar sabit, serbest uç en çok oynar) ve titreyen ışıklar. Tüm bölgeler doku UV'sinde (0–1); kenarlarda
// yumuşakça sönerler, kesim izi kalmaz.

const int MAX_WAVES = 6;
const int MAX_LIGHTS = 6;
const float TAU_ = 6.2831853;

uniform bool enabled = true;
uniform vec4 breath_rect = vec4(0.0);   // x0, y0, x1, y1
uniform float breath_feet = 1.0;        // ayak çizgisi (y)
uniform float breath_amount = 0.0;      // uzama (UV, en üstte)
uniform float breath_period = 4.0;
uniform float edge = 0.02;              // nefes bölgesinin sönme genişliği
uniform float wave_edge = 0.01;         // dalga bölgelerinin sönme genişliği
uniform int wave_count = 0;
uniform vec4 wave_rects[MAX_WAVES];
uniform vec4 wave_params[MAX_WAVES];    // genlik, dalga boyu, hız (rad/sn), bağlı kenar (0 sol, 1 sağ, 2 üst, 3 alt)
uniform int light_count = 0;
uniform vec4 lights[MAX_LIGHTS];        // x, y, yarıçap (yükseklik kesri), güç
uniform float flicker_speed = 7.0;
uniform float aspect = 1.7777778;       // dokunun genişlik / yüksekliği (ışıklar yuvarlak olsun)

float box_weight(vec2 uv, vec4 r, float e) {
	float wx = smoothstep(r.x, r.x + e, uv.x) * (1.0 - smoothstep(r.z - e, r.z, uv.x));
	float wy = smoothstep(r.y, r.y + e, uv.y) * (1.0 - smoothstep(r.w - e, r.w, uv.y));
	return wx * wy;
}

void fragment() {
	vec2 uv = UV;
	vec3 glow = vec3(0.0);
	if (enabled) {
		if (breath_amount > 0.0) {
			// Yanlara doğru geniş sönme (bölgenin genişliğinin %30'u): kahramanın arkasındaki zemin fark edilmeden durur.
			float side = (breath_rect.z - breath_rect.x) * 0.3;
			float w = smoothstep(breath_rect.x, breath_rect.x + side, UV.x)
					* (1.0 - smoothstep(breath_rect.z - side, breath_rect.z, UV.x))
					* smoothstep(breath_rect.y, breath_rect.y + edge, UV.y);
			float rise = clamp((breath_feet - UV.y) / max(0.001, breath_feet - breath_rect.y), 0.0, 1.0);
			float b = 0.5 - 0.5 * cos(TIME * TAU_ / breath_period);
			uv.y += breath_amount * b * rise * w;
		}
		for (int i = 0; i < MAX_WAVES; i++) {
			if (i >= wave_count) {
				break;
			}
			vec4 r = wave_rects[i];
			vec4 p = wave_params[i];
			float wr = box_weight(UV, r, wave_edge);
			if (wr <= 0.0) {
				continue;
			}
			int anchor = int(p.w + 0.5);
			if (anchor <= 1) {
				// Kenarından bağlı bayrak: dikey dalga, boyunca ilerler.
				float t = anchor == 0 ? (UV.x - r.x) / (r.z - r.x) : (r.z - UV.x) / (r.z - r.x);
				float phase = UV.x / p.y * TAU_ - TIME * p.z;
				uv.y += p.x * t * sin(phase) * wr;
			} else {
				// Asılı sancak, tüy, pelerin, duman: yatay salınım, boyunca ilerler.
				float t = anchor == 2 ? (UV.y - r.y) / (r.w - r.y) : (r.w - UV.y) / (r.w - r.y);
				float phase = UV.y / p.y * TAU_ - TIME * p.z;
				uv.x += p.x * t * sin(phase) * wr;
			}
		}
		for (int i = 0; i < MAX_LIGHTS; i++) {
			if (i >= light_count) {
				break;
			}
			vec4 l = lights[i];
			float d = length((UV - l.xy) * vec2(aspect, 1.0));
			float f = 1.0 - smoothstep(0.0, l.z, d);
			float fi = float(i);
			float n = 0.5 * sin(TIME * flicker_speed + fi * 1.7) + 0.3 * sin(TIME * flicker_speed * 2.3 + fi * 4.1)
					+ 0.2 * sin(TIME * flicker_speed * 0.6 + fi * 2.9);
			glow += vec3(1.0, 0.72, 0.42) * f * l.w * n;
		}
	}
	vec4 c = texture(TEXTURE, uv);
	c.rgb += c.rgb * glow;
	COLOR = c;
}
