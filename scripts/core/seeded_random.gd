class_name SeededRandom
extends RefCounted
## Tohuma dayalı, platformdan bağımsız rastgelelik (prototipteki JavaScript fonksiyonlarıyla aynı).
##   next_float(): mulberry32 üreteci, [0, 1)
##   hash2(x, y, seed): konumdan [0, 1) değer
##   value_noise(x, y, seed): yumuşak değer gürültüsü, [0, 1)
## JavaScript'in 32 bit tam sayı işlemleri (Math.imul, >>>, |0) maskelerle taklit edilir;
## tüm ara değerler işaretsiz 32 bit olarak tutulur.

const MASK := 0xFFFFFFFF
const TWO_32 := 4294967296.0

var _state: int = 0


func _init(p_seed: int = 0) -> void:
	_state = p_seed & MASK


## mulberry32: sıradaki [0, 1) sayı.
func next_float() -> float:
	_state = (_state + 0x6D2B79F5) & MASK
	var t := imul(_state ^ (_state >> 15), 1 | _state)
	t = ((t + imul(t ^ (t >> 7), 61 | t)) & MASK) ^ t
	return float((t ^ (t >> 14)) & MASK) / TWO_32


## Üretecin iç durumu (kayda yazılıp sonra `SeededRandom.new(durum)` ile sürdürülebilir).
func state() -> int:
	return _state


## 0..n−1 arası tam sayı.
func next_int(n: int) -> int:
	return floori(next_float() * n)


## JavaScript Math.imul: iki 32 bit sayının çarpımının alt 32 biti (işaretsiz döner).
static func imul(a: int, b: int) -> int:
	a &= MASK
	b &= MASK
	var ah := (a >> 16) & 0xFFFF
	var al := a & 0xFFFF
	var bh := (b >> 16) & 0xFFFF
	var bl := b & 0xFFFF
	return (al * bl + (((ah * bl + al * bh) << 16) & MASK)) & MASK


## Konuma bağlı [0, 1) değer.
static func hash2(x: int, y: int, p_seed: int) -> float:
	var h := (imul(x, 374761393) + imul(y, 668265263) + imul(p_seed, 1442695041)) & MASK
	h = imul(h ^ (h >> 13), 1274126177)
	return float((h ^ (h >> 16)) & MASK) / TWO_32


## İki boyutlu değer gürültüsü (köşe değerleri hash2, arada yumuşak geçiş).
static func value_noise(x: float, y: float, p_seed: int) -> float:
	var xi := floori(x)
	var yi := floori(y)
	var xf := x - xi
	var yf := y - yi
	var a := hash2(xi, yi, p_seed)
	var b := hash2(xi + 1, yi, p_seed)
	var c := hash2(xi, yi + 1, p_seed)
	var d := hash2(xi + 1, yi + 1, p_seed)
	var u := xf * xf * (3.0 - 2.0 * xf)
	var v := yf * yf * (3.0 - 2.0 * yf)
	return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v
