shader_type canvas_item;
render_mode blend_mix;
// Kahraman çizimindeki +4 ve üstü eşyanın parıltısı (HeroFigure; Görkem 2026-12-15: "+4'ü geçmiş kılıcın üstünde
// parlama"). Doku eşyanın katmanının kendisi: eşyanın çevresinde nabız gibi atan hale (rim), eşyanın üstünde
// boydan boya süzülen ışık (strength) ve yer yer yanıp sönen pırıltılar (sparkle). Renkler ItemTile ile aynı.

uniform float strength = 0.0;
uniform float rim = 0.0;
uniform float sparkle = 0.0;
uniform float speed = 0.3;
uniform vec4 glow_color : source_color = vec4(1.0, 0.85, 0.45, 1.0);
// Halenin genişliği (doku pikseli).
uniform float radius = 9.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float a = texture(TEXTURE, UV).a;
	// Hale: çevrenin ortalama doluluğu (üç halkada 12 yön): eşyadan uzaklaştıkça yumuşakça söner.
	float sum = 0.0;
	for (int i = 0; i < 12; i++) {
		float ang = float(i) * 0.5236 + 0.26;
		vec2 dir = vec2(cos(ang), sin(ang)) * TEXTURE_PIXEL_SIZE * radius;
		sum += texture(TEXTURE, UV + dir * 0.35).a * 0.45;
		sum += texture(TEXTURE, UV + dir * 0.7).a * 0.33;
		sum += texture(TEXTURE, UV + dir).a * 0.22;
	}
	float blur = sum / 12.0;
	float solid = smoothstep(0.75, 0.98, a);
	float halo = clamp(blur * 2.6, 0.0, 1.0) * (1.0 - smoothstep(0.05, 0.6, a)) * rim * (0.65 + 0.35 * sin(TIME * 3.0));
	// Süzülen ışık: eşyanın üstünde aşağıdan yukarı, arada bekleyerek.
	float t = fract(TIME * speed);
	float pos = UV.y + UV.x * 0.35;
	float band = smoothstep(0.045, 0.0, abs(pos - (1.5 - t * 2.0))) * strength * solid;
	// Pırıltılar yalnızca eşyanın üstünde.
	vec2 grid = UV / TEXTURE_PIXEL_SIZE / 22.0;
	vec2 cell = floor(grid);
	float h = hash(cell);
	float twinkle = pow(max(0.0, sin(TIME * 2.4 + h * 40.0)), 16.0);
	vec2 f = fract(grid) - 0.5;
	float star = (smoothstep(0.2, 0.0, length(f)) + smoothstep(0.06, 0.0, abs(f.x)) * smoothstep(0.45, 0.0, abs(f.y))
			+ smoothstep(0.06, 0.0, abs(f.y)) * smoothstep(0.45, 0.0, abs(f.x))) * step(0.8, h) * twinkle * sparkle * solid;
	float alpha = clamp(halo + band + star, 0.0, 1.0);
	vec3 col = mix(glow_color.rgb, vec3(1.0, 1.0, 0.94), clamp(band + star, 0.0, 1.0));
	COLOR = vec4(col, alpha);
}
