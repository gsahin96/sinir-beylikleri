class_name MapSizeDef
extends RefCounted
## Bir harita boyutu (world.json › map_sizes.list): kenar uzunluğu (tek sayı; köy (0,0) ortada), oba/vaha/rakip
## beylik sayıları, hangi kiplerde seçilebildiği; çok oyunculuda doğma halkası ve yer sırası.

## Kenar uzunluğu (kare): 15 → 15×15, yarıçap 7.
var size: int = 0
var camps: int = 0
var oases: int = 0
var rivals: int = 0
var single: bool = false
var multiplayer: bool = false
## Çok oyunculu: başkentlerin merkeze uzaklığı (kare) ve yerlerin dolma sırası (uzunluğu = en fazla oyuncu).
var spawn_ring_radius: float = 0.0
var spawn_order: Array[int] = []


func radius() -> int:
	return (size - 1) / 2


func max_players() -> int:
	return spawn_order.size()


static func parse(d: Dictionary, path: String, check: DataCheck) -> MapSizeDef:
	check.check_keys(d, path, ["size", "camps", "oases", "rivals", "single", "multiplayer", "spawn_ring_radius",
			"spawn_order"])
	var def := MapSizeDef.new()
	def.size = check.get_int(d, "size", path, 5)
	if def.size % 2 == 0:
		check.error(DataCheck.join(path, "size"), "tek sayı olmalı (köy haritanın tam ortasında)")
	def.camps = check.get_int(d, "camps", path, 0)
	def.oases = check.get_int(d, "oases", path, 0)
	def.rivals = check.get_int(d, "rivals", path, 0)
	def.single = d.get("single", false) == true
	def.multiplayer = d.get("multiplayer", false) == true
	if not def.single and not def.multiplayer:
		check.error(path, "single veya multiplayer true olmalı")
	if def.camps + def.oases + def.rivals >= def.size * def.size:
		check.error(path, "oba + vaha + beylik sayısı (%d) haritadaki kare sayısından (%d) az olmalı" % [
				def.camps + def.oases + def.rivals, def.size * def.size])
	if def.multiplayer:
		def.spawn_ring_radius = check.get_number(d, "spawn_ring_radius", path, 1.0, def.radius())
		def.spawn_order = check.get_int_list(d, "spawn_order", path, -1, 0)
		var sorted := def.spawn_order.duplicate()
		sorted.sort()
		for i in sorted.size():
			if sorted[i] != i:
				check.error(DataCheck.join(path, "spawn_order"),
						"0..%d sayılarının her biri bir kez geçmeli" % (sorted.size() - 1))
				break
		if def.spawn_order.is_empty():
			check.error(DataCheck.join(path, "spawn_order"), "en az bir doğma yeri olmalı")
	return def
