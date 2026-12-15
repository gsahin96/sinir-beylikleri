shader_type canvas_item;
render_mode blend_mix;
// Artılı eşya kutusunun parıltısı (ItemTile; Görkem 2026-12-15): kutunun üstünde renkli katman (açık parşömen
// zemininde toplamalı ışık görünmüyordu).
// strength: çapraz süzülen ışık bandı, rim: nabız gibi atan kenar ışığı, sparkle: yer yer yanıp sönen pırıltılar.

uniform float strength = 0.0;
uniform float rim = 0.0;
uniform float sparkle = 0.0;
uniform float speed = 0.3;
uniform vec4 glow_color : source_color = vec4(1.0, 0.85, 0.45, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	// Süzülen ışık: kutunun köşegeni boyunca, arada bekleyerek.
	float t = fract(TIME * speed);
	float pos = uv.x + uv.y * 0.6;
	float band = smoothstep(0.14, 0.0, abs(pos - (t * 3.2 - 0.6)));
	// Kenar ışığı.
	vec2 d = min(uv, 1.0 - uv);
	float edge = min(d.x, d.y);
	float r = smoothstep(0.14, 0.0, edge) * rim * (0.6 + 0.4 * sin(TIME * 3.0));
	// Pırıltılar: ızgaranın bazı hücrelerinde kısa yanıp sönen yıldızlar.
	vec2 cell = floor(uv * 5.0);
	float h = hash(cell);
	float twinkle = pow(max(0.0, sin(TIME * 2.2 + h * 40.0)), 20.0);
	vec2 f = fract(uv * 5.0) - 0.5;
	float star = (smoothstep(0.16, 0.0, length(f)) + smoothstep(0.05, 0.0, abs(f.x)) * smoothstep(0.3, 0.0, abs(f.y))
			+ smoothstep(0.05, 0.0, abs(f.y)) * smoothstep(0.3, 0.0, abs(f.x))) * step(0.72, h) * twinkle * sparkle;
	float a = clamp(band * strength + r + star, 0.0, 1.0);
	// Bandın ortası ve yıldızlar beyaza kaçar (parlak), kenar ışığı rengindedir.
	vec3 col = mix(glow_color.rgb, vec3(1.0, 1.0, 0.92), clamp(band * strength * 0.5 + star, 0.0, 1.0));
	COLOR = vec4(col, a);
}
