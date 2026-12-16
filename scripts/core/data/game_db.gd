class_name GameDb
extends RefCounted
## Tüm oyun verisinin doğrulanmış ve tipli hali. Saf veridir; Node'a veya sahneye bağlı değildir,
## bu yüzden testlerde ve ileride sunucuda da aynen kullanılabilir.
##
## Kullanım:
##   var db := GameDb.load_from_dir("res://data")
##   if not db.is_valid(): print(db.errors)

## visuals.json'da bina ve arazi türleri dışında görsel tanımı olan varlıklar.
const VIEW_ENTITY_IDS: Array[String] = ["map_tile", "village_life", "village_hex", "fields_scenery", "village_scenery", "map_scenery", "ambience", "village_town"]

## Okunan dosyalar (uzantısız). Her biri data/<ad>.json
const FILES: Array[String] = ["resources", "fields", "buildings", "balance", "visuals", "village_layout", "fields_layout", "units", "world", "raids", "quests", "hero", "rivals", "victory", "titles", "audio", "teams", "bots", "research_tree", "civilizations", "rulers", "seasons", "gold", "bazaar", "livestock"]

var errors: PackedStringArray = []
## Veri dosyalarının parmak izi (çok oyunculu: istemci ve sunucu aynı veriyi kullanmalı). from_dicts'te boş.
var fingerprint: String = ""

var resource_ids: Array[String] = []
var resources: Dictionary[String, ResourceDef] = {}
var fields: FieldsDef = FieldsDef.new()
var building_ids: Array[String] = []
var buildings: Dictionary[String, BuildingDef] = {}
var building_cost_growth: float = 1.0
var building_time_growth: float = 1.0
var balance: BalanceDef = BalanceDef.new()
var visuals: VisualsDef = VisualsDef.new()
var village_layout: VillageLayoutDef = VillageLayoutDef.new()
var fields_layout: FieldsLayoutDef = FieldsLayoutDef.new()
## Tüm medeniyetlerin oyuncu birlikleri (verideki sırayla). Bir oyuncunun eğitebildikleri: units_of(medeniyet).
var unit_ids: Array[String] = []
var civilizations: CivilizationsDef = CivilizationsDef.new()
## Medeniyet → o medeniyetin birlikleri (verideki sırayla).
var civ_unit_ids: Dictionary[String, Array] = {}
## Eşkıya ve hayvanlar.
var npc_unit_ids: Array[String] = []
## Tüm birlikler (oyuncu + NPC).
var units: Dictionary[String, UnitDef] = {}
var world: WorldDef = WorldDef.new()
var raids: RaidsDef = RaidsDef.new()
var hero: HeroDef = HeroDef.new()
var rivals: RivalsDef = RivalsDef.new()
var victory: VictoryDef = VictoryDef.new()
var titles: TitlesDef = TitlesDef.new()
var audio: AudioDef = AudioDef.new()
var teams: TeamsDef = TeamsDef.new()
var bots: BotsDef = BotsDef.new()
var research_tree: ResearchTreeDef = ResearchTreeDef.new()
var rulers: RulersDef = RulersDef.new()
var seasons: SeasonsDef = SeasonsDef.new()
var gold: GoldDef = GoldDef.new()
var bazaar: BazaarDef = BazaarDef.new()
var livestock: LivestockDef = LivestockDef.new()
## Görevler (verideki sırayla).
var quests: Array[QuestDef] = []
## Görev kategorileri (sıralı): kimlik → ad. quests.json › categories.
var quest_category_ids: Array[String] = []
var quest_category_names: Dictionary[String, String] = {}


func is_valid() -> bool:
	return errors.is_empty()


## Medeniyetin birlikleri (bilinmeyen medeniyette varsayılanınkiler).
func units_of(civ: String) -> Array[String]:
	var result: Array[String] = []
	result.assign(civ_unit_ids.get(civilizations.valid_or_default(civ), []))
	return result


## Medeniyetin bu roldeki birimi (rol = varsayılan medeniyetteki birim kimliği; yoksa "").
func unit_for_role(civ: String, role: String) -> String:
	for unit_id in units_of(civ):
		if units[unit_id].role == role:
			return unit_id
	return ""


## Arayüzün gösterdiği medeniyet: unvan adlarını o medeniyetinkilere çevirir (civilizations.json › title_names).
## Bina adları değişmez: her medeniyette ortak ad (Görkem'in kararı, 2026-12-11: özel adlarla binanın ne olduğu
## anlaşılmıyordu), özel ad `building_special_name` ile parantez içinde gösterilir. Yalnızca görüntü içindir (istemci
## kendi oyuncusunun medeniyetini verir); kurallar adlara bakmaz. Sunucu çağırmaz.
func set_display_civ(civ: String) -> void:
	display_civ = civilizations.valid_or_default(civ)
	if _base_title_names.is_empty():
		for title in titles.titles:
			_base_title_names[str(title["id"])] = str(title["name"])
	var title_names: Dictionary = civilizations.title_names.get(civilizations.valid_or_default(civ), {})
	for title in titles.titles:
		title["name"] = str(title_names.get(str(title["id"]), _base_title_names[str(title["id"])]))


## Arayüzün gösterdiği medeniyet (set_display_civ; boşsa varsayılan).
var display_civ := ""
var _base_title_names: Dictionary[String, String] = {}


## Unvanın bu medeniyetteki adı (set_display_civ'den bağımsız; başka oyuncuların unvanı için).
func title_name_for(civ: String, rank: int) -> String:
	var title: Dictionary = titles.titles[clampi(rank, 0, titles.titles.size() - 1)]
	var names: Dictionary = civilizations.title_names.get(civilizations.valid_or_default(civ), {})
	return str(names.get(str(title["id"]), _base_title_names.get(str(title["id"]), title["name"])))


## Binanın görünen adı: her medeniyette ortak ad (`civ` yalnızca eski çağrılarla uyum için).
func building_name_for(_civ: String, building_id: String) -> String:
	return buildings[building_id].name


## Binanın bu medeniyetteki özel adı (civilizations.json › building_names; ör. Roma'da Kışla "Castra"); ortak adla
## aynıysa veya yoksa "".
func building_special_name(civ: String, building_id: String) -> String:
	var names: Dictionary = civilizations.building_names.get(civilizations.valid_or_default(civ), {})
	var special := str(names.get(building_id, ""))
	return "" if special == buildings[building_id].name else special


## "Kışla (Castra)": ortak ad ve varsa medeniyetin özel adı (seçim paneli, Genel Bakış).
func building_title_for(civ: String, building_id: String) -> String:
	var special := building_special_name(civ, building_id)
	var name := buildings[building_id].name
	return name if special.is_empty() else "%s (%s)" % [name, special]


## Birimin rolü (NPC'de kendi kimliği).
func unit_role(unit_id: String) -> String:
	var unit: UnitDef = units.get(unit_id)
	return unit.role if unit != null and not unit.role.is_empty() else unit_id


## Bu etkiye sahip binalar (verideki sırayla).
func buildings_with_effect(effect_key: String) -> Array[BuildingDef]:
	var result: Array[BuildingDef] = []
	for id in building_ids:
		if buildings[id].has_effect(effect_key):
			result.append(buildings[id])
	return result


## Klasördeki tüm veri dosyalarını okur ve doğrular.
static func load_from_dir(dir: String) -> GameDb:
	var read_errors := PackedStringArray()
	var files := read_files(dir, read_errors)
	if not read_errors.is_empty():
		var db := GameDb.new()
		db.errors = read_errors
		return db
	var loaded := from_dicts(files)
	loaded.fingerprint = JSON.stringify(files, "", true).md5_text()
	return loaded


## Dosyaları yalnızca JSON olarak okur (doğrulama yapmaz). Dönen sözlük: dosya adı → içerik.
static func read_files(dir: String, out_errors: PackedStringArray) -> Dictionary:
	var files := {}
	for file_id in FILES:
		var path := "%s/%s.json" % [dir, file_id]
		var file_label := "%s.json" % file_id
		if not FileAccess.file_exists(path):
			out_errors.append("%s: dosya bulunamadı (%s)" % [file_label, path])
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) != OK:
			out_errors.append("%s: JSON sözdizimi hatası, satır %d: %s" % [
					file_label, json.get_error_line() + 1, json.get_error_message()])
			continue
		if not json.data is Dictionary:
			out_errors.append("%s: dosyanın en dışı { } nesnesi olmalı" % file_label)
			continue
		files[file_id] = json.data
	return files


## Önceden okunmuş sözlüklerden veriyi kurar ve doğrular (testler bu yolu kullanır).
static func from_dicts(files: Dictionary) -> GameDb:
	var db := GameDb.new()
	db._parse_all(files)
	return db


func _parse_all(files: Dictionary) -> void:
	for file_id in FILES:
		if not files.has(file_id):
			errors.append("%s.json: dosya eksik" % file_id)
	if not is_valid():
		return

	_parse_resources(_check_for("resources"), files["resources"])
	if resource_ids.is_empty():
		return  # Kaynaklar olmadan diğer dosyalar anlamlı doğrulanamaz.

	# Araziler binalardan önce: bina gereksinimleri arazi türlerine başvurabilir.
	var fields_check := _check_for("fields")
	fields = FieldsDef.parse(files["fields"], fields_check, resource_ids)
	_collect(fields_check)

	# Unvanlar binalardan ve birimlerden önce: requires_title onlara başvurur.
	var titles_check := _check_for("titles")
	titles = TitlesDef.parse(files["titles"], titles_check)
	_collect(titles_check)

	var teams_check := _check_for("teams")
	teams = TeamsDef.parse(files["teams"], teams_check)
	_collect(teams_check)

	var bots_check := _check_for("bots")
	bots = BotsDef.parse(files["bots"], bots_check)
	_collect(bots_check)

	var buildings_check := _check_for("buildings")
	_parse_buildings(buildings_check, files["buildings"])
	for id in building_ids:
		_check_title(buildings_check, DataCheck.join(DataCheck.join("buildings", id), "requires_title"),
				buildings[id].requires_title)

	var tree_check := _check_for("research_tree")
	research_tree = ResearchTreeDef.parse(files["research_tree"], tree_check, resource_ids)
	for b in buildings_with_effect("research_tree"):
		var count: int = b.effects["research_tree"]["tier_levels"].size()
		if count != research_tree.tiers.size():
			tree_check.error("tiers", "%d kademe var ama %s binasının research_tree.tier_levels listesinde %d seviye" % [
					research_tree.tiers.size(), b.id, count])
	_collect(tree_check)

	var balance_check := _check_for("balance")
	balance = BalanceDef.parse(files["balance"], balance_check, resource_ids, building_ids)
	_cross_check_balance(balance_check)
	_collect(balance_check)

	var civ_check := _check_for("civilizations")
	civilizations = CivilizationsDef.parse(files["civilizations"], civ_check, building_ids, titles.ids)
	_collect(civ_check)

	# Mevsimler ve hayvancılık birliklerden önce: birlikler hayvan harcar (units.json › animals).
	var seasons_check := _check_for("seasons")
	seasons = SeasonsDef.parse(files["seasons"], seasons_check, resource_ids)
	_collect(seasons_check)

	var livestock_check := _check_for("livestock")
	var season_ids: Array[String] = []
	for season in seasons.seasons:
		season_ids.append(str(season.get("id", "")))
	livestock = LivestockDef.parse(files["livestock"], livestock_check, resource_ids, building_ids, season_ids)
	_check_herd(livestock_check)
	_collect(livestock_check)

	_parse_units(_check_for("units"), files["units"])
	_check_focus(_check_for("buildings"))
	_check_bot_focus(_check_for("bots"))
	_check_civ_effects(_check_for("buildings"))

	var rulers_check := _check_for("rulers")
	rulers = RulersDef.parse(files["rulers"], rulers_check, civilizations.ids)
	_collect(rulers_check)

	var gold_check := _check_for("gold")
	gold = GoldDef.parse(files["gold"], gold_check)
	_collect(gold_check)

	var world_check := _check_for("world")
	world = WorldDef.parse(files["world"], world_check, npc_unit_ids)
	_collect(world_check)

	var raids_check := _check_for("raids")
	raids = RaidsDef.parse(files["raids"], raids_check, npc_unit_ids)
	_collect(raids_check)

	var hero_check := _check_for("hero")
	hero = HeroDef.parse(files["hero"], hero_check, world.terrain_ids)
	var livestock_slots_check := _check_for("livestock")
	for slot in livestock.craft_slots:
		if slot not in hero.items.slot_ids:
			livestock_slots_check.error("crafting.slots", "bilinmeyen yuva '%s' (hero.json › items.slots)" % slot)
	_collect(livestock_slots_check)
	var bazaar_check := _check_for("bazaar")
	bazaar = BazaarDef.parse(files["bazaar"], bazaar_check, building_ids, hero.items.tiers.size())
	_collect(bazaar_check)
	_collect(hero_check)

	var rivals_check := _check_for("rivals")
	rivals = RivalsDef.parse(files["rivals"], rivals_check, unit_ids, building_ids, civilizations.ids)
	var most_rivals := 0
	for size_def in world.map_sizes:
		most_rivals = maxi(most_rivals, size_def.rivals)
	var pattern: Array = rivals.civ_pattern if not rivals.civ_pattern.is_empty() else [civilizations.default_id]
	for civ in civilizations.ids:
		var share := pattern.count(civ)
		if share == 0:
			continue
		var needed := ceili(most_rivals * share / float(pattern.size()))
		var pool: Array = rivals.names if civ == civilizations.default_id else rivals.civ_names.get(civ, [])
		if pool.size() < needed:
			rivals_check.error("names" if civ == civilizations.default_id else "civ_names.%s" % civ,
					"en az %d ad olmalı (world.json › map_sizes'taki en çok rakibin %s payı)" % [needed, civ])
	_collect(rivals_check)

	var victory_check := _check_for("victory")
	victory = VictoryDef.parse(files["victory"], victory_check)
	_collect(victory_check)

	var audio_check := _check_for("audio")
	audio = AudioDef.parse(files["audio"], audio_check, civilizations.ids, building_ids)
	_collect(audio_check)

	var quests_check := _check_for("quests")
	_parse_quests(quests_check, files["quests"])
	_collect(quests_check)

	var visuals_check := _check_for("visuals")
	var entity_ids: Array[String] = building_ids.duplicate()
	entity_ids.append_array(fields.type_ids)
	entity_ids.append_array(VIEW_ENTITY_IDS)
	var portrait_ids: Array[String] = []
	portrait_ids.assign(units.keys())
	visuals = VisualsDef.parse(files["visuals"], visuals_check, entity_ids, portrait_ids, civilizations.ids)
	_collect(visuals_check)

	var layout_check := _check_for("village_layout")
	village_layout = VillageLayoutDef.parse(files["village_layout"], layout_check, building_ids)
	_collect(layout_check)

	var fields_layout_check := _check_for("fields_layout")
	fields_layout = FieldsLayoutDef.parse(files["fields_layout"], fields_layout_check, fields.layout.size())
	_collect(fields_layout_check)


func _check_for(file_id: String) -> DataCheck:
	return DataCheck.new("%s.json" % file_id)


func _collect(check: DataCheck) -> void:
	errors.append_array(check.errors)


func _parse_resources(check: DataCheck, d: Dictionary) -> void:
	check.check_keys(d, "", ["resources"])
	var src := check.get_dict(d, "resources", "")
	for res_id in DataCheck.data_keys(src):
		var path := DataCheck.join("resources", res_id)
		resources[res_id] = ResourceDef.parse(res_id, check.as_dict(src[res_id], path), path, check)
		resource_ids.append(res_id)
	if d.has("resources") and resource_ids.is_empty():
		check.error("resources", "en az bir kaynak tanımlanmalı")
	_collect(check)


func _parse_buildings(check: DataCheck, d: Dictionary) -> void:
	check.check_keys(d, "", ["cost_growth", "time_growth", "buildings"])
	building_cost_growth = check.get_number(d, "cost_growth", "", 0.001)
	building_time_growth = check.get_number(d, "time_growth", "", 0.001)
	var src := check.get_dict(d, "buildings", "")
	building_ids = DataCheck.data_keys(src)
	if d.has("buildings") and building_ids.is_empty():
		check.error("buildings", "en az bir bina tanımlanmalı")
	for id in building_ids:
		var path := DataCheck.join("buildings", id)
		buildings[id] = BuildingDef.parse(id, check.as_dict(src[id], path), path, check, resource_ids, building_ids,
				fields.type_ids)

	# Gereksinimler, gereken binanın en yüksek seviyesini aşmamalı.
	for id in building_ids:
		for req_id: String in buildings[id].requires:
			var req_level: int = buildings[id].requires[req_id]
			if req_level > buildings[req_id].max_level:
				check.error("buildings.%s.requires.%s" % [id, req_id],
						"%d istenmiş ama %s en fazla seviye %d olabilir" % [req_level, req_id, buildings[req_id].max_level])
		# Arazi gereksinimi: o türden alan olmalı ve seviye alanların üst sınırını aşmamalı.
		for type_id: String in buildings[id].requires_fields:
			var p := "buildings.%s.requires_fields.%s" % [id, type_id]
			if buildings[id].requires_fields[type_id] > fields.max_level:
				check.error(p, "%d istenmiş ama alanlar en fazla seviye %d olabilir" % [
						buildings[id].requires_fields[type_id], fields.max_level])
			if type_id not in fields.layout:
				check.error(p, "köyde '%s' türünde alan yok, gereksinim karşılanamaz" % type_id)

	# Araştırma (unit_upgrades), vali (governor_plan), kervan vb. en fazla birer binada olabilir.
	for effect_key: String in ["unit_upgrades", "governor_plan", "caravan", "research_tree", "ruler",
			"blessings"]:
		var owners_of := buildings_with_effect(effect_key)
		if owners_of.size() > 1:
			var ids := PackedStringArray()
			for b in owners_of:
				ids.append(b.id)
			check.error("buildings", "%s etkisi en fazla bir binada olabilir (%s)" % [effect_key, ", ".join(ids)])

	# Her kaynak tam olarak bir depolama binasına bağlı olmalı.
	var owners := {}
	for b in buildings_with_effect("storage"):
		for res_id: String in b.effects["storage"]["resources"]:
			if owners.has(res_id):
				check.error("buildings.%s.effects.storage" % b.id,
						"'%s' kaynağı hem %s hem %s tarafından depolanıyor" % [res_id, owners[res_id], b.id])
			owners[res_id] = b.id
	for res_id in resource_ids:
		if not owners.has(res_id):
			check.error("buildings", "'%s' (%s) kaynağını depolayan bina yok (effects.storage)" % [
					res_id, resources[res_id].name])
	_collect(check)


func _parse_quests(check: DataCheck, d: Dictionary) -> void:
	check.check_keys(d, "", ["categories", "quests"])
	var cats := check.get_array(d, "categories", "", -1, 1)
	for i in cats.size():
		var cp := "categories[%d]" % i
		var src := check.as_dict(cats[i], cp)
		check.check_keys(src, cp, ["id", "name"])
		var cat_id := check.get_string(src, "id", cp)
		if cat_id in quest_category_ids:
			check.error(DataCheck.join(cp, "id"), "'%s' kategorisi iki kez tanımlı" % cat_id)
		quest_category_ids.append(cat_id)
		quest_category_names[cat_id] = check.get_string(src, "name", cp)
	var list := check.get_array(d, "quests", "")
	var seen := {}
	for i in list.size():
		var path := "quests[%d]" % i
		var quest := QuestDef.parse(check.as_dict(list[i], path), path, check, self)
		if seen.has(quest.id):
			check.error(DataCheck.join(path, "id"), "'%s' kimliği iki kez kullanılmış" % quest.id)
		seen[quest.id] = true
		quests.append(quest)


func _check_title(check: DataCheck, path: String, title_id: String) -> void:
	if not title_id.is_empty() and title_id not in titles.ids:
		check.error(path, "'%s' tanımlı bir unvan değil (titles.json). Geçerli: %s" % [title_id, ", ".join(titles.ids)])


## Hayvancılık: her hayvanın bir barınağı olmalı (etkisi herd olan tek bina), tabloları o binanın seviyeleriyle aynı
## uzunlukta; herd'deki kimlikler livestock.json'da tanımlı olmalı.
func _check_herd(check: DataCheck) -> void:
	var housed: Dictionary[String, String] = {}
	for b in buildings_with_effect("herd"):
		for animal_id: String in b.effects["herd"]:
			if not livestock.has(animal_id):
				check.error("animals", "buildings.json › %s.effects.herd: '%s' tanımlı değil" % [b.id, animal_id])
			elif housed.has(animal_id):
				check.error(DataCheck.join("animals", animal_id), "iki barınağı var: %s ve %s" % [housed[animal_id], b.id])
			else:
				housed[animal_id] = b.id
	var crafters := buildings_with_effect("crafting")
	var cooks := buildings_with_effect("cooking")
	if crafters.size() != 1 or cooks.size() != 1:
		check.error("crafting", "tam bir Tabakhane (crafting) ve bir Aşhane (cooking) binası olmalı")
	else:
		var tiers: Array = crafters[0].effects["crafting"]["tier_levels"]
		if tiers.size() != livestock.craft_hide.size():
			check.error("crafting.deri", "%d derece var ama %s.tier_levels %d elemanlı" % [livestock.craft_hide.size(),
					crafters[0].id, tiers.size()])
		for food_id in livestock.food_ids:
			if int(livestock.foods[food_id]["level"]) > cooks[0].max_level:
				check.error(DataCheck.join("foods", food_id), "level, %s'nin en yüksek seviyesini aşıyor" % cooks[0].id)
	if not livestock.product_capacity.is_empty() and housed.has(livestock.slaughter_animal):
		var size: int = buildings[housed[livestock.slaughter_animal]].max_level + 1
		if livestock.product_capacity.size() != size:
			check.error("product_capacity", "%d elemanlı olmalı" % size)
	for animal_id in livestock.ids:
		if not housed.has(animal_id):
			check.error(DataCheck.join("animals", animal_id), "barınağı yok (buildings.json'da effects.herd)")
			continue
		var size: int = buildings[housed[animal_id]].max_level + 1
		var births: Array = livestock.animals[animal_id]["births"]
		if births.size() != size:
			check.error(DataCheck.join("animals", animal_id), "births_per_hour ve capacity %d elemanlı olmalı (%s seviye 0..%d)" % [
					size, housed[animal_id], size - 1])


func _parse_units(check: DataCheck, d: Dictionary) -> void:
	check.check_keys(d, "", ["player_units", "npc_units"])
	var player := check.get_dict(d, "player_units", "")
	var npc := check.get_dict(d, "npc_units", "")
	unit_ids = DataCheck.data_keys(player)
	npc_unit_ids = DataCheck.data_keys(npc)
	if d.has("player_units") and unit_ids.is_empty():
		check.error("player_units", "en az bir birlik tanımlanmalı")
	for id in unit_ids:
		var path := DataCheck.join("player_units", id)
		units[id] = UnitDef.parse_player(id, check.as_dict(player[id], path), path, check, resource_ids, building_ids,
				livestock.ids)
		_check_title(check, DataCheck.join(path, "requires_title"), units[id].requires_title)
	for id in npc_unit_ids:
		var path := DataCheck.join("npc_units", id)
		if units.has(id):
			check.error(path, "'%s' hem oyuncu hem NPC birimi olarak tanımlanmış" % id)
			continue
		units[id] = UnitDef.parse_npc(id, check.as_dict(npc[id], path), path, check)
	_check_unit_civs(check)
	# Gereksinimler, gereken binanın en yüksek seviyesini aşmamalı.
	for id in unit_ids:
		for req_id: String in units[id].requires:
			if units[id].requires[req_id] > buildings[req_id].max_level:
				check.error("player_units.%s.requires.%s" % [id, req_id],
						"%d istenmiş ama %s en fazla seviye %d olabilir" % [
						units[id].requires[req_id], req_id, buildings[req_id].max_level])
	_collect(check)


## Birimlerin medeniyetleri ve rolleri: her medeniyette varsayılan medeniyetin her rolünden tam bir birim, aynı
## türde (keşif, göçmen, fetih, atlı).
func _check_unit_civs(check: DataCheck) -> void:
	var default_civ: String = civilizations.default_id
	for id in unit_ids:
		var unit := units[id]
		if unit.civ.is_empty():
			unit.civ = default_civ
		elif not civilizations.has(unit.civ):
			check.error("player_units.%s.civ" % id, "'%s' tanımlı bir medeniyet değil. Geçerli: %s" % [
					unit.civ, ", ".join(civilizations.ids)])
			continue
		if not civ_unit_ids.has(unit.civ):
			civ_unit_ids[unit.civ] = []
		civ_unit_ids[unit.civ].append(id)
	var roles: Array[String] = []
	for id in unit_ids:
		if units[id].civ == default_civ:
			if units[id].role != id:
				check.error("player_units.%s.role" % id, "varsayılan medeniyetin birimlerinin rolü kendi kimliği olmalı")
			roles.append(id)
	for civ in civilizations.ids:
		var list: Array = civ_unit_ids.get(civ, [])
		for role in roles:
			var matches := list.filter(func(u: String) -> bool: return units[u].role == role)
			if matches.size() != 1:
				check.error("player_units", "%s medeniyetinde '%s' rolünde tam bir birim olmalı (%d var)" % [civ, role, matches.size()])
				continue
			var u: UnitDef = units[matches[0]]
			var r: UnitDef = units[role]
			if u.scout != r.scout or u.settler != r.settler or u.conqueror != r.conqueror or u.cavalry != r.cavalry \
					or u.siege != r.siege:
				check.error("player_units.%s" % u.id, "'%s' rolündeki birimle aynı türde olmalı (keşif, göçmen, fetih, atlı, kuşatma)" % role)
		for id: String in list:
			if units[id].role not in roles:
				check.error("player_units.%s.role" % id, "'%s' varsayılan medeniyette bir birim değil" % units[id].role)


## civ_effects'teki medeniyetler (medeniyetler binalardan sonra okunur).
func _check_civ_effects(check: DataCheck) -> void:
	for b in buildings_with_effect("civ_effects"):
		for civ: String in b.effects["civ_effects"]:
			if civ not in civilizations.ids:
				check.error("buildings.%s.effects.civ_effects.%s" % [b.id, civ], "bilinmeyen medeniyet")
	_collect(check)


## Valinin odaklarındaki bina ve birim kimlikleri (birimler binalardan sonra okunur).
func _check_focus(check: DataCheck) -> void:
	for b in buildings_with_effect("governor_plan"):
		var auto: Dictionary = b.effects["governor_plan"].get("auto", {})
		if not auto.has("focus"):
			continue
		var p := "buildings.%s.effects.governor_plan.auto.focus" % b.id
		for mode: Dictionary in auto["focus"]["modes"]:
			for id: String in mode["buildings"]:
				if not buildings.has(id):
					check.error("%s.%s.buildings" % [p, mode["id"]], "'%s' tanımlı bir bina değil" % id)
			for id: String in mode["train"]:
				if id not in unit_ids:
					check.error("%s.%s.train" % [p, mode["id"]], "'%s' tanımlı bir oyuncu birimi değil" % id)
	_collect(check)


## Yapay zekâların odakları valinin odak modlarından olmalı.
func _check_bot_focus(check: DataCheck) -> void:
	var ids := {}
	for b in buildings_with_effect("governor_plan"):
		var auto: Dictionary = b.effects["governor_plan"].get("auto", {})
		if auto.has("focus"):
			for mode: Dictionary in auto["focus"]["modes"]:
				ids[mode["id"]] = true
	for id in bots.focus_cycle:
		if not ids.has(id):
			check.error("focus_cycle", "'%s' valinin odak modlarından değil" % id)
	_collect(check)


func _cross_check_balance(check: DataCheck) -> void:
	for id: String in balance.start_building_levels:
		var level: int = balance.start_building_levels[id]
		if level > buildings[id].max_level:
			check.error("start.building_levels.%s" % id,
					"%d, binanın en yüksek seviyesini (%d) aşıyor" % [level, buildings[id].max_level])
	if fields.max_level >= 1 and balance.start_field_level > fields.max_level:
		check.error("start.field_level", "%d, alanların en yüksek seviyesini (%d) aşıyor" % [
				balance.start_field_level, fields.max_level])
