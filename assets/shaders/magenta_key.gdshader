shader_type canvas_item;
// Magenta zeminli videoyu saydam yapar (Gemini Omni'nin kahraman videoları; HeroFigure, 2026-12-13).
// Magentalık = min(kırmızı, mavi) − yeşil: zeminde ~0,86, ten ve beyaz kumaşta 0 ya da eksi.
// `low`un altı tam opak, `high`ın üstü tam saydam; arası kenar yumuşar. Kenardaki magenta taşması
// kırmızı ve maviden düşülür (pembe hale kalmasın).

uniform float low = 0.12;
uniform float high = 0.5;

void fragment() {
	// Godot 4'te gelen COLOR zaten doku rengi × köşe rengidir; doku yeniden okunup COLOR'la çarpılırsa renkler
	// karesiyle koyulaşır (ilk denemede öyle oldu). Bu yüzden COLOR'ın üstüne doğrudan yazılır.
	vec4 c = texture(TEXTURE, UV);
	float m = min(c.r, c.b) - c.g;
	float a = 1.0 - smoothstep(low, high, m);
	vec3 rgb = c.rgb;
	float spill = max(m, 0.0);
	rgb.r = max(rgb.r - spill, 0.0);
	rgb.b = max(rgb.b - spill, 0.0);
	COLOR = vec4(rgb, c.a * a);
}
