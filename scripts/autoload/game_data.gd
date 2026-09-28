extends Node
## `data/` altındaki JSON dosyalarını açılışta yükler ve doğrular.
## Asıl iş saf `GameDb` sınıfındadır; bu autoload yalnızca onu yükleyip herkese sunar.
## Kullanım: `GameData.db.buildings["konak"].name`

const DATA_DIR := "res://data"

var db: GameDb


func _init() -> void:
	# _ready yerine _init: diğer autoload'lar _ready'de veriye güvenebilsin.
	reload()


## Verileri diskten yeniden okur. Geçerliyse true döner.
func reload() -> bool:
	db = GameDb.load_from_dir(DATA_DIR)
	if db.is_valid():
		print("[GameData] Veri yüklendi: %d kaynak, %d bina, %d arazi türü, %d alan" % [
				db.resource_ids.size(), db.building_ids.size(), db.fields.type_ids.size(), db.fields.layout.size()])
	else:
		push_error("[GameData] Veri dosyalarında %d hata var:" % db.errors.size())
		for e in db.errors:
			push_error("  " + e)
	return db.is_valid()


func is_valid() -> bool:
	return db != null and db.is_valid()
