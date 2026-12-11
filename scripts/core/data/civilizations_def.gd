class_name CivilizationsDef
extends RefCounted
## Medeniyetler. Kaynak: data/civilizations.json (açıklama orada). Bkz. Civilizations.

## Bilinen bonus türleri ve azaltan olanlar (toplamı 1'den küçük olmalı).
## march_speed: ordu yürüyüş hızı (Expeditions.travel_time), attack: tüm saldırılarda saldırı gücü (Research.battle_factor).
const BONUS_TYPES: Array[String] = ["raid_carry", "settler_training_time", "wall_bonus_per_level", "construction_time",
		"march_speed", "attack", "infantry_training_time", "heal"]
const REDUCING_TYPES: Array[String] = ["settler_training_time", "construction_time", "infantry_training_time"]

## Medeniyet kimlikleri (verideki sırayla) ve varsayılan.
var ids: Array[String] = []
var default_id: String = ""
var names: Dictionary[String, String] = {}
var descriptions: Dictionary[String, String] = {}
## Medeniyet → bonus türü → toplam değer.
var bonuses: Dictionary[String, Dictionary] = {}
## Görünen adlar (isteğe bağlı): yeni oyunda kahramanın adı, bina kimliği → ad, metin değişimleri [[eski, yeni]].
var hero_names: Dictionary[String, String] = {}
var building_names: Dictionary[String, Dictionary] = {}
var text_replacements: Dictionary[String, Array] = {}
## Unvan kimliği → görünen ad; köy adları (ilk köy ve yeni köyler). İsteğe bağlı.
var title_names: Dictionary[String, Dictionary] = {}
var village_names: Dictionary[String, Array] = {}
## Rakiplerinin adı ("beylik", "Roma şehri"; yoksa medeniyetin adı + " şehri") ve köy adları bitince "<ad> N"
## (yoksa "Yeni Köy N"). İsteğe bağlı.
var rival_kinds: Dictionary[String, String] = {}
var village_fallbacks: Dictionary[String, String] = {}
## Başlangıç menüsü (CivSelectScreen; isteğe bağlı): medeniyetin rengi ve şehir önizleme resmi.
var colors: Dictionary[String, Color] = {}
var previews: Dictionary[String, String] = {}
## Haritadaki sefer sancaklarının bezi (SVG; isteğe bağlı; yoksa düz renk).
var flags: Dictionary[String, String] = {}


func has(civ: String) -> bool:
	return civ in ids


## Bilinmeyen veya boş kimlikte varsayılan.
func valid_or_default(civ: String) -> String:
	return civ if has(civ) else default_id


func bonus(civ: String, type: String) -> float:
	return float(bonuses.get(valid_or_default(civ), {}).get(type, 0.0))


static func parse(d: Dictionary, check: DataCheck, building_ids: Array[String] = [],
		title_ids: Array[String] = []) -> CivilizationsDef:
	check.check_keys(d, "", ["default", "civilizations"])
	var def := CivilizationsDef.new()
	var src := check.get_dict(d, "civilizations", "")
	def.ids = DataCheck.data_keys(src)
	if d.has("civilizations") and def.ids.is_empty():
		check.error("civilizations", "en az bir medeniyet tanımlanmalı")
	def.default_id = check.get_string(d, "default", "")
	if not def.default_id.is_empty() and not def.ids.is_empty() and not def.has(def.default_id):
		check.error("default", "'%s' tanımlı bir medeniyet değil. Geçerli: %s" % [def.default_id, ", ".join(def.ids)])
	for id in def.ids:
		var path := DataCheck.join("civilizations", id)
		var c := check.as_dict(src[id], path)
		check.check_keys(c, path, ["name", "description", "bonuses", "hero_name", "building_names", "text_replacements",
				"title_names", "village_names", "rival_kind", "village_fallback", "color", "preview", "flag"])
		def.colors[id] = Color("#4A4A5A")
		if c.has("color"):
			def.colors[id] = Color.from_string(check.get_string(c, "color", path), Color("#4A4A5A"))
		if c.has("preview"):
			var preview := check.get_string(c, "preview", path)
			if not ResourceLoader.exists(preview):
				check.error(DataCheck.join(path, "preview"), "resim bulunamadı: '%s'" % preview)
			def.previews[id] = preview
		if c.has("flag"):
			var flag := check.get_string(c, "flag", path)
			if not FileAccess.file_exists(flag) and not ResourceLoader.exists(flag):
				check.error(DataCheck.join(path, "flag"), "resim bulunamadı: '%s'" % flag)
			def.flags[id] = flag
		var titles := {}
		var src_titles := check.get_dict(c, "title_names", path) if c.has("title_names") else {}
		for title_id: String in DataCheck.data_keys(src_titles):
			if not title_ids.is_empty() and title_id not in title_ids:
				check.error(DataCheck.join(path, "title_names"), "'%s' tanımlı bir unvan değil" % title_id)
				continue
			titles[title_id] = check.get_string(src_titles, title_id, DataCheck.join(path, "title_names"))
		def.title_names[id] = titles
		var towns: Array = []
		if c.has("village_names"):
			towns.assign(check.get_string_list(c, "village_names", path))
		def.village_names[id] = towns
		if c.has("rival_kind"):
			def.rival_kinds[id] = check.get_string(c, "rival_kind", path)
		if c.has("village_fallback"):
			def.village_fallbacks[id] = check.get_string(c, "village_fallback", path)
		if c.has("hero_name"):
			def.hero_names[id] = check.get_string(c, "hero_name", path)
		var names := {}
		var src_names := check.get_dict(c, "building_names", path) if c.has("building_names") else {}
		for building_id: String in DataCheck.data_keys(src_names):
			if not building_ids.is_empty() and building_id not in building_ids:
				check.error(DataCheck.join(path, "building_names"), "'%s' tanımlı bir bina değil" % building_id)
				continue
			names[building_id] = check.get_string(src_names, building_id, DataCheck.join(path, "building_names"))
		def.building_names[id] = names
		var pairs: Array = []
		var src_pairs := check.get_array(c, "text_replacements", path) if c.has("text_replacements") else []
		for i in src_pairs.size():
			var pair: Variant = src_pairs[i]
			if not (pair is Array) or pair.size() != 2 or not (pair[0] is String) or not (pair[1] is String) \
					or str(pair[0]).is_empty():
				check.error("%s.text_replacements[%d]" % [path, i], "[\"eski\", \"yeni\"] biçiminde iki metin olmalı")
				continue
			pairs.append([str(pair[0]), str(pair[1])])
		def.text_replacements[id] = pairs
		def.names[id] = check.get_string(c, "name", path)
		def.descriptions[id] = check.get_string(c, "description", path, true)
		var totals := {}
		var list := check.get_array(c, "bonuses", path)
		for i in list.size():
			var bp := "%s.bonuses[%d]" % [path, i]
			var b := check.as_dict(list[i], bp)
			check.check_keys(b, bp, ["type", "value"])
			var type := check.get_string(b, "type", bp)
			if not type.is_empty() and type not in BONUS_TYPES:
				check.error(DataCheck.join(bp, "type"), "'%s' bilinmeyen bonus türü. Geçerli: %s" % [type, ", ".join(BONUS_TYPES)])
				continue
			totals[type] = float(totals.get(type, 0.0)) + check.get_number(b, "value", bp, 0.0)
		for type: String in REDUCING_TYPES:
			if float(totals.get(type, 0.0)) >= 1.0:
				check.error(DataCheck.join(path, "bonuses"), "%s toplamı 1'den küçük olmalı" % type)
		def.bonuses[id] = totals
	return def
