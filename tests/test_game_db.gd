extends TestCase
## data/ dosyalarının yüklenmesi, prototiple uyumu ve doğrulayıcının hataları yakalaması.

const DATA_DIR := "res://data"


## Gerçek veri dosyalarının değiştirilebilir bir kopyası.
func _raw() -> Dictionary:
	var errors := PackedStringArray()
	var files := GameDb.read_files(DATA_DIR, errors)
	check(errors.is_empty(), "veri dosyaları okunamadı: %s" % errors)
	return files.duplicate(true)


func test_real_data_is_valid() -> void:
	var db := GameDb.load_from_dir(DATA_DIR)
	check(db.is_valid(), "gerçek veri geçersiz:\n        %s" % "\n        ".join(db.errors))


func test_resources_match_prototype() -> void:
	var db := GameDb.load_from_dir(DATA_DIR)
	check_eq(db.resource_ids, ["wood", "clay", "iron", "crop"] as Array[String], "kaynak sırası")
	check_eq(db.resources["crop"].name, "Tahıl")
	check_eq(db.resources["wood"].color.to_html(false), "3f7d4e", "kereste rengi")


func test_fields_match_prototype() -> void:
	var db := GameDb.load_from_dir(DATA_DIR)
	check_eq(db.fields.max_level, 10)
	check_eq(db.fields.production_per_hour.size(), 11)
	# Tempo turu (2026-12-05, Onur): prototipin üretim tablosu ×2.
	check_eq(db.fields.production_per_hour[0], 4.0)
	check_eq(db.fields.production_per_hour[10], 400.0)
	check_eq(db.fields.layout.size(), 18, "alan sayısı")
	check_eq(db.fields.layout.count("crop"), 6, "tarla sayısı")
	check_eq(db.fields.layout.count("wood"), 4, "ormanlık sayısı")
	check_eq(db.fields.types["iron"].base_cost["iron"], 30, "demir madeni demir maliyeti")
	check_eq(db.fields.types["crop"].name, "Tarla")
	check_approx(db.fields.cost_growth, 1.62)


func test_buildings_match_prototype() -> void:
	var db := GameDb.load_from_dir(DATA_DIR)
	check_eq(db.building_ids, ["konak", "depo", "ambar", "kisla", "sur", "pazar", "siginak",
			"degirmen", "hizarhane", "kiremithane", "dokumhane", "hamam", "ahir", "silahhane", "medrese", "cami", "saray", "atolye", "agil", "tabakhane", "ashane"] as Array[String])
	check_eq(db.buildings["kisla"].base_cost["iron"], 260)
	check_eq(db.buildings["kisla"].requires, {"konak": 3} as Dictionary[String, int])
	check_eq(db.buildings["pazar"].requires, {"konak": 3, "depo": 1} as Dictionary[String, int])
	check_approx(db.buildings["konak"].effects["construction_time_factor"], 0.92)
	var capacity: Array[int] = db.buildings["depo"].effects["storage"]["capacity_by_level"]
	check_eq(capacity[0], 800)
	check_eq(capacity[10], 16000, "tempo turu: son iki seviye 12.000 / 16.000")
	check_eq(db.buildings_with_effect("storage").size(), 2, "depolama binası sayısı")


func test_balance_match_prototype() -> void:
	var db := GameDb.load_from_dir(DATA_DIR)
	check_eq(db.balance.start_resources["wood"], 750)
	check_eq(db.balance.start_building_levels, {"konak": 1} as Dictionary[String, int])
	check_eq(db.balance.default_speed, 25)
	check_eq(db.balance.cost_rounding, 5)


func test_visual_lookup() -> void:
	var db := GameDb.load_from_dir(DATA_DIR)
	check_eq(db.visuals.scene_for("sur", 3), "res://scenes/models/wall_model.tscn", "Sur halka olduğu için 3B")
	check_eq(db.visuals.scene_for("roma:kisla", 3), "res://scenes/models/castra_model.tscn",
			"binalar yeniden low-poly 3B (2026-12-16)")
	check_eq(db.visuals.scene_for("viking:konak", 3), "res://scenes/models/viking_konak_model.tscn")
	check_eq(db.visuals.scene_for("japon:konak", 3), "res://scenes/models/japon_konak_model.tscn")
	check_eq(db.visuals.scene_for("roma:sur", 3), "res://scenes/models/wall_model.tscn", "Roma suru 3B kalır")
	check_eq(db.visuals.params_for("degirmen", 2).get("stage"), 2, "en fazla seviye 5 olan binalarda eşikler 0/2/4")
	for building_id in db.building_ids:
		check(db.visuals.scene_for(building_id, 1).begins_with("res://scenes/models/"), "%s modelli" % building_id)
	check_eq(db.visuals.scene_for("konak", 3), "res://scenes/models/glb_building_model.tscn",
			"Osmanlı Merkez Konak Blender .glb sarmalayıcısını kullanır (§4.70)")
	# Hiçbir bina kuralı 2B çizim kullanmaz (2026-12-16; gece ışığı ve ölçü için); medeniyete özgü kurallar dahil.
	# Seçim panelinin resmi (params.image) kalır.
	for building_id: String in db.visuals.entity_rules:
		for rule: Dictionary in db.visuals.entity_rules.get(building_id, []):
			check(not str(rule["scene"]).ends_with("sprite_building_model.tscn"), "%s 3B modelli" % building_id)
			check(ResourceLoader.exists(str(rule["scene"])), "%s sahnesi var" % building_id)
	check_eq(db.visuals.params_for("konak", 3).get("stage"), 1)
	check_eq(db.visuals.params_for("konak", 4).get("stage"), 2)
	check_eq(db.visuals.params_for("konak", 10).get("stage"), 3)
	check_eq(db.visuals.scene_for("bilinmeyen", 0), "res://scenes/placeholders/building_block.tscn",
			"listede olmayan varlık varsayılanı kullanmalı")


func test_visual_picks_highest_matching_level() -> void:
	var files := _raw()
	files["visuals"]["entities"]["konak"] = [
		{"min_level": 5, "scene": "res://scenes/main.tscn"},
		{"min_level": 0, "scene": "res://scenes/placeholders/building_block.tscn"},
	]
	var db := GameDb.from_dicts(files)
	check(db.is_valid(), str(db.errors))
	check_eq(db.visuals.scene_for("konak", 4), "res://scenes/placeholders/building_block.tscn")
	check_eq(db.visuals.scene_for("konak", 5), "res://scenes/main.tscn")


func test_missing_cost_field_is_reported() -> void:
	var files := _raw()
	files["buildings"]["buildings"]["kisla"]["base_cost"].erase("wood")
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["buildings.json", "kisla.base_cost.wood", "eksik"])


func test_typo_key_is_reported() -> void:
	var files := _raw()
	var konak: Dictionary = files["buildings"]["buildings"]["konak"]
	konak["base_tiem_sec"] = konak["base_time_sec"]
	konak.erase("base_time_sec")
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["konak.base_tiem_sec", "bilinmeyen alan"])
	check_error_contains(db.errors, ["konak.base_time_sec", "eksik"])


func test_wrong_type_is_reported() -> void:
	var files := _raw()
	files["fields"]["max_level"] = "on"
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["fields.json", "max_level", "sayı olmalı"])


func test_non_integer_cost_is_reported() -> void:
	var files := _raw()
	files["fields"]["types"]["wood"]["base_cost"]["clay"] = 100.5
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["types.wood.base_cost.clay", "tam sayı"])


func test_unknown_requirement_is_reported() -> void:
	var files := _raw()
	files["buildings"]["buildings"]["sur"]["requires"] = {"kale": 2}
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["sur.requires.kale", "tanımlı değil"])


func test_requirement_above_max_level_is_reported() -> void:
	var files := _raw()
	files["buildings"]["buildings"]["sur"]["requires"] = {"konak": 11}
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["sur.requires.konak", "en fazla seviye 10"])


func test_capacity_table_length_is_checked() -> void:
	var files := _raw()
	(files["buildings"]["buildings"]["depo"]["effects"]["storage"]["capacity_by_level"] as Array).pop_back()
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["depo.effects.storage.capacity_by_level", "11 eleman olmalı"])


func test_missing_storage_for_resource_is_reported() -> void:
	var files := _raw()
	(files["buildings"]["buildings"]["ambar"]["effects"] as Dictionary).erase("storage")
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["crop", "depolayan bina yok"])


func test_unknown_effect_is_reported() -> void:
	var files := _raw()
	files["buildings"]["buildings"]["konak"]["effects"]["build_speed"] = 2
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["konak.effects.build_speed", "bilinmeyen alan"])


func test_unknown_field_type_in_layout_is_reported() -> void:
	var files := _raw()
	(files["fields"]["layout"] as Array)[3] = "gold"
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["layout[3]", "'gold' tanımlı değil"])


func test_default_speed_must_be_an_option() -> void:
	var files := _raw()
	files["balance"]["game_speed"]["default"] = 7
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["game_speed.default", "seçenekler listesinde değil"])


func test_missing_visual_scene_is_reported() -> void:
	var files := _raw()
	files["visuals"]["entities"]["depo"] = [{"min_level": 0, "scene": "res://yok/depo.tscn"}]
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["entities.depo[0].scene", "sahne bulunamadı"])


func test_comment_keys_are_ignored() -> void:
	var files := _raw()
	files["buildings"]["buildings"]["konak"]["_not"] = "Onur'un notu"
	var db := GameDb.from_dicts(files)
	check(db.is_valid(), "'_' ile başlayan anahtar hata vermemeli: %s" % db.errors)


func test_missing_file_is_reported() -> void:
	var files := _raw()
	files.erase("balance")
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["balance.json", "eksik"])


func test_village_layout_loaded() -> void:
	var db := GameDb.load_from_dir(DATA_DIR)
	check_eq(db.village_layout.ground_size, Vector2(66, 58))
	check_eq(db.village_layout.plots["depo"], Vector2(8.8, 0))
	check_eq(db.village_layout.plots.size(), db.building_ids.size(), "her binanın arsası var")
	check(db.village_layout.roads.size() > 0, "yollar okunmalı")


func test_missing_plot_is_reported() -> void:
	var files := _raw()
	(files["village_layout"]["plots"] as Dictionary).erase("pazar")
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["village_layout.json", "'pazar' binasının arsası yok"])


func test_bad_plot_coordinate_is_reported() -> void:
	var files := _raw()
	files["village_layout"]["plots"]["depo"] = [3]
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["plots.depo", "iki sayılık"])


func test_visual_params() -> void:
	var db := GameDb.load_from_dir(DATA_DIR)
	check_eq(db.visuals.scene_for("sur", 0), "res://scenes/models/wall_model.tscn")
	check_eq(db.visuals.params_for("sur", 9).get("stage"), 3)
	check_eq(db.visuals.params_for("pazar", 5).get("stage"), 2)
	check_eq(db.visuals.params_for("bilinmeyen", 0).get("color"), "#9A8F7A", "varsayılan kuralın ayarları")


func test_visual_params_must_be_object() -> void:
	var files := _raw()
	files["visuals"]["entities"]["depo"][0]["params"] = "kırmızı"
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["entities.depo[0].params", "nesne"])


func test_fields_layout_loaded() -> void:
	var db := GameDb.load_from_dir(DATA_DIR)
	check_eq(db.fields_layout.rings, 2)
	check_approx(db.fields_layout.hex_radius(), 2.0)


func test_incomplete_ring_is_reported() -> void:
	var files := _raw()
	(files["fields"]["layout"] as Array).pop_back()
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["fields_layout.json", "17 alan tam halka oluşturmuyor"])


func test_production_buildings_loaded() -> void:
	var db := GameDb.load_from_dir(DATA_DIR)
	check_eq(db.buildings["degirmen"].requires_fields, {"crop": 5} as Dictionary[String, int])
	check_eq(db.buildings["degirmen"].max_level, 5)
	check_eq(db.buildings["depo"].requires_fields, {} as Dictionary[String, int], "isteğe bağlı alan")
	check_eq(db.buildings_with_effect("production_bonus").size(), 4)
	for b in db.buildings_with_effect("production_bonus"):
		check_approx(b.effects["production_bonus"]["per_level"], 0.05, 0.0001, b.id)


func test_unknown_field_requirement_is_reported() -> void:
	var files := _raw()
	files["buildings"]["buildings"]["degirmen"]["requires_fields"] = {"gold": 5}
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["degirmen.requires_fields.gold", "tanımlı değil"])


func test_field_requirement_above_max_level_is_reported() -> void:
	var files := _raw()
	files["buildings"]["buildings"]["degirmen"]["requires_fields"] = {"crop": 11}
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["degirmen.requires_fields.crop", "en fazla seviye 10"])


func test_field_requirement_without_fields_is_reported() -> void:
	var files := _raw()
	var layout: Array = files["fields"]["layout"]
	for i in layout.size():
		if layout[i] == "iron":
			layout[i] = "wood"
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["dokumhane.requires_fields.iron", "alan yok"])


func test_unknown_production_bonus_resource_is_reported() -> void:
	var files := _raw()
	files["buildings"]["buildings"]["degirmen"]["effects"]["production_bonus"]["resource"] = "gold"
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["degirmen.effects.production_bonus.resource", "tanımlı bir kaynak değil"])


func test_heal_per_level_above_one_is_reported() -> void:
	var files := _raw()
	files["buildings"]["buildings"]["hamam"]["effects"]["heal_per_level"] = 1.5
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["hamam.effects.heal_per_level"])


func test_npc_units_have_description_and_animal_flag() -> void:
	var db := real_db()
	for id in db.npc_unit_ids:
		check(not db.units[id].description.is_empty(), "%s açıklaması" % id)
	check(db.units["kurt"].animal and db.units["domuz"].animal and db.units["ayi"].animal, "hayvanlar")
	check(not db.units["eskiya"].animal and not db.units["okcu"].animal, "eşkıyalar hayvan değil")


func test_every_unit_has_figure_and_icon() -> void:
	var db := real_db()
	for id in db.units:
		check(db.visuals.figures.has(id), "%s tam boy çizimi" % id)
		check(db.visuals.icons.has("unit_" + id), "%s simgesi" % id)


func test_unknown_figure_unit_is_reported() -> void:
	var files := _raw()
	files["visuals"]["figures"]["ejderha"] = "res://assets/figures/kurt.svg"
	var db := GameDb.from_dicts(files)
	check_error_contains(db.errors, ["figures.ejderha"])


func test_audio_data_is_validated() -> void:
	var db := real_db()
	for id in AudioDef.SOUND_IDS:
		check(db.audio.sounds.has(id), "%s sesi tanımlı" % id)
	for view in AudioDef.VIEWS:
		check(not db.audio.music[view].is_empty(), "%s müziği" % view)
	var files := _raw()
	files["audio"]["sounds"]["patlama"] = {"files": ["res://assets/audio/sfx/click.ogg"], "volume_db": 0}
	files["audio"]["sounds"].erase("click")
	files["audio"]["ambience"]["map"]["file"] = "res://assets/audio/yok.ogg"
	var bad := GameDb.from_dicts(files)
	check_error_contains(bad.errors, ["sounds.patlama", "bilinmeyen ses"])
	check_error_contains(bad.errors, ["sounds.click", "eksik"])
	check_error_contains(bad.errors, ["ambience.map.file", "bulunamadı"])


func test_civ_sounds_override_shared_ones() -> void:
	var real := real_db()
	for civ in real.civilizations.ids:
		for sound_id: String in ["select_military", "unit_trained", "march", "select_civic", "select_worship"]:
			check_eq(real.audio.sound_for(civ, sound_id), "%s:%s" % [civ, sound_id], "%s %s sesi" % [civ, sound_id])
	var files := _raw()
	files["audio"]["sounds"]["japon:march"] = {"files": ["res://assets/audio/sfx/horn.ogg"], "volume_db": 0}
	files["audio"]["sounds"].erase("roma:march")
	var db := GameDb.from_dicts(files)
	check(db.errors.is_empty(), "medeniyet sesi geçerli: %s" % [db.errors])
	check_eq(db.audio.sound_for("japon", "march"), "japon:march", "Japon'un kendi sefer sesi")
	check_eq(db.audio.sound_for("roma", "march"), "march", "Roma'nın sesi yoksa ortak ses")
	check_eq(db.audio.sound_for("", "march"), "march", "medeniyet yoksa ortak ses")
	check("japon:march" in db.audio.civ_sound_keys(), "Ayarlar listesinde")
	check_eq(db.audio.building_select.get("kisla", ""), "select_military", "Kışla askerî ses")
	var bad_files := _raw()
	bad_files["audio"]["sounds"]["atlantis:march"] = {"files": ["res://assets/audio/sfx/horn.ogg"], "volume_db": 0}
	bad_files["audio"]["sounds"]["roma:patlama"] = {"files": ["res://assets/audio/sfx/horn.ogg"], "volume_db": 0}
	bad_files["audio"]["building_select"]["kule"] = "select_military"
	bad_files["audio"]["building_select"]["pazar"] = "yok"
	var bad := GameDb.from_dicts(bad_files)
	check_error_contains(bad.errors, ["sounds.atlantis:march", "bilinmeyen medeniyet"])
	check_error_contains(bad.errors, ["sounds.roma:patlama", "bilinmeyen ses"])
	check_error_contains(bad.errors, ["building_select.kule", "bilinmeyen bina"])
	check_error_contains(bad.errors, ["building_select.pazar", "bilinmeyen ses"])


func test_vassal_slots_and_team_modes() -> void:
	var db := real_db()
	check_eq(db.buildings_with_effect("vassal_levels_per_slot")[0].id, "konak", "tabiiyet hakkı Merkez Konak'ta")
	check(not db.buildings.has("elcilik"), "Elçilik kaldırıldı")
	check(db.teams.has_mode(TeamsDef.FFA))
	check_eq(db.teams.player_count("3v3"), 6)
	for size in db.world.sizes_for(GameStateData.MODE_MULTIPLAYER):
		check_eq(db.teams.modes_for(db.world.size_def(size).spawn_order.size()).size(), db.teams.modes.size(),
				"her mod %d×%d haritaya sığar" % [size, size])
	var errors := PackedStringArray()
	var files := GameDb.read_files("res://data", errors).duplicate(true)
	files["teams"]["modes"].append({"id": "1v1v1", "name": "x", "teams": 1, "team_size": 1})
	files["teams"]["default"] = "yok"
	files["teams"]["team_names"] = ["Tek"]
	var bad := GameDb.from_dicts(files)
	check_error_contains(bad.errors, ["teams", "en az 2"])
	check_error_contains(bad.errors, ["default", "bilinmeyen mod"])
	check_error_contains(bad.errors, ["team_names", "en az"])


func test_test_speed_and_quick_trade() -> void:
	var db := real_db()
	check(200 in db.balance.speed_options, "test için ×200 hız")
	check_eq(Market.quick_amount(db), 500, "Pazar'da tek tıkla takas miktarı")


## Her yükseltme ve araştırma bedeli en büyük depoya (o kaynağı saklayan binanın en yüksek seviyesi) sığmalı;
## yoksa o seviyeye hiç çıkılamaz (ör. Silahhane 9→10 eskiden 18.455 demir istiyordu, depo 16.000).
func test_every_cost_fits_the_largest_storage() -> void:
	var db := real_db()
	var s := new_state()
	var largest: Dictionary[String, int] = {}
	for b in db.buildings_with_effect("storage"):
		var table: Array[int] = b.effects["storage"]["capacity_by_level"]
		for res_id: String in b.effects["storage"]["resources"]:
			largest[res_id] = maxi(largest.get(res_id, 0), table[table.size() - 1])
	var problems := PackedStringArray()
	for building_id in db.building_ids:
		for level in db.buildings[building_id].max_level:
			var cost := Construction.building_cost_at(db, building_id, level)
			for res_id: String in cost:
				if cost[res_id] > largest[res_id]:
					problems.append("%s %d→%d: %s %d > %d" % [building_id, level, level + 1, res_id, cost[res_id],
							largest[res_id]])
	for level in db.fields.max_level:
		for i in s.field_levels.size():
			var cost := Construction.field_cost_at(db, i, level)
			for res_id: String in cost:
				if cost[res_id] > largest[res_id]:
					problems.append("alan %d %d→%d: %s %d" % [i, level, level + 1, res_id, cost[res_id]])
	for unit_id in db.unit_ids:
		if not db.units[unit_id].upgradable():
			continue
		for level in Research.max_level(db):
			s.unit_levels[unit_id] = level
			var cost := Research.cost(db, s, unit_id)
			for res_id: String in cost:
				if cost[res_id] > largest[res_id]:
					problems.append("donanım %s %d→%d: %s %d" % [unit_id, level, level + 1, res_id, cost[res_id]])
	check(problems.is_empty(), "depoya sığmayan bedeller:\n" + "\n".join(problems))


## Dışa aktarılan oyun SVG'leri dosya olarak okur (VisualsDef.asset_exists, Icons): export_presets.cfg bu klasörlerin
## .svg'lerini olduğu gibi alır, ama .import'u "texture" olan SVG pakete yalnızca doku olarak girer ve oyun açılışta
## "simge dosyası bulunamadı" der (v0.8.2 öncesi, back.svg). Her SVG "keep" ile içe aktarılmalı.
func test_svgs_are_kept_as_files() -> void:
	for dir_path: String in ["res://assets/icons", "res://assets/portraits", "res://assets/figures", "res://assets/flags"]:
		var dir := DirAccess.open(dir_path)
		check(dir != null, "%s açılamadı" % dir_path)
		if dir == null:
			continue
		for file: String in dir.get_files():
			if file.get_extension().to_lower() != "svg":
				continue
			var import_path := "%s/%s.import" % [dir_path, file]
			if not FileAccess.file_exists(import_path):
				continue
			var text := FileAccess.get_file_as_string(import_path)
			check(text.contains("importer=\"keep\""), "%s/%s \"keep\" ile içe aktarılmalı (yoksa dışa aktarılan oyunda bulunamaz)" % [dir_path, file])


## Görkem (2026-12-21, Japon köyü): "Merkez Konak'tan dolayı Medrese'ye tıklayamıyorum". Tıklama kutusu arsa × tepe
## yüksekliğindeydi; yüksek binanın görünmez kutusu arkadakilerin tıklamasını kapıyordu. Artık alçak arsa levhası +
## modelin yüzeyleri (ModelShape). Köydeki ölçüm (geçici araç): Japon Medrese'si tıklamaların %35'inden %89'una.
## Testte @onready kurulmadığı için düğümlerini kendi bağlayan .glb Konak'ıyla (aynı BuildingModel._fit_shape).
func test_building_click_shape_follows_model() -> void:
	var db := real_db()
	var tree := Engine.get_main_loop() as SceneTree
	var model := (load("res://scenes/models/glb_building_model.tscn") as PackedScene).instantiate() as GlbBuildingModel
	tree.root.add_child(model)
	var info := {"id": "konak", "name": "Merkez Konak", "level": 10, "params": db.visuals.params_for("konak", 10),
			"selected": false, "under_construction": false, "plot_size": 6.5, "facing": 0}
	model.apply_visual(info)
	var box := (model.get_node("Body/Shape") as CollisionShape3D).shape as BoxShape3D
	check_approx(box.size.y, model.ground_height, 0.001, "arsa levhası alçak")
	var model_shape := model.get_node_or_null("Body/ModelShape") as CollisionShape3D
	check(model_shape != null and model_shape.shape is ConcavePolygonShape3D, "modelin yüzeylerinden şekil")
	if model_shape == null or not model_shape.shape is ConcavePolygonShape3D:
		tree.root.remove_child(model)
		model.free()
		return
	var shape := model_shape.shape as ConcavePolygonShape3D
	var top := 0.0
	for p in shape.get_faces():
		top = maxf(top, p.y)
	check(top > 4.0, "şekil binanın tepesine kadar: %s" % top)
	info["selected"] = true
	model.apply_visual(info)
	check(model_shape.shape == shape, "yalnızca seçim değişince şekil yeniden kurulmaz")
	info["level"] = 1
	info["params"] = db.visuals.params_for("konak", 1)
	model.apply_visual(info)
	check(model_shape.shape != shape, "aşama değişince şekil yenilenir")
	tree.root.remove_child(model)
	model.free()


func test_glb_buildings_load_with_shared_textures_smoke_and_glow() -> void:
	var db := real_db()
	for entity_id: String in db.visuals.entity_rules:
		for rule: Dictionary in db.visuals.entity_rules[entity_id]:
			var glb_path := str(rule.get("params", {}).get("glb", ""))
			if not glb_path.is_empty():
				check(ResourceLoader.exists(glb_path), "%s .glb kaynağı var: %s" % [entity_id, glb_path])

	var packed := load("res://scenes/models/glb_building_model.tscn") as PackedScene
	check(packed != null, "glb_building_model.tscn yüklenebilmeli")
	if packed == null:
		return

	var tree := Engine.get_main_loop() as SceneTree
	var model := packed.instantiate() as GlbBuildingModel
	check(model != null, "GlbBuildingModel örneklendi")
	if model == null:
		return
	tree.root.add_child(model)

	var tops: Array[float] = []
	var stone_textures: Array[Texture2D] = []
	var smoke_counts: Array[int] = []
	for lvl: int in [1, 5, 10]:
		var info := {
			"id": "konak",
			"name": "Merkez Konak",
			"level": lvl,
			"max_level": 10,
			"params": db.visuals.params_for("konak", lvl),
			"selected": true,
			"under_construction": false,
			"plot_size": 6.5,
			"plot_fit": [1.625, 1.275],
			"facing": 0,
		}
		model.apply_visual(info)
		tops.append(model._top)
		check(not model.glb_materials().is_empty(), "konak seviye %d seçilebilir malzemeler yüklenmeli" % lvl)
		for mat: StandardMaterial3D in model.glb_materials():
			check(mat.emission_enabled, "seçiliyken parıltı açık")

		# WindowGlass seçim vurgusundan etkilenmemeli (NightLights yönetir), StoneWall ortak dokuyu paylaşmalı
		var model_root := model.get_node("Model") as Node3D
		check_approx(model_root.scale.x, 1.625, 0.001, "plot_fit taban ölçeği uygulanmalı")
		check_approx(model_root.scale.y, 1.275, 0.001, "plot_fit yükseklik ölçeği uygulanmalı")
		var live_smoke := 0
		var live_lights := 0
		for ch: Node in model_root.get_children():
			if ch.is_queued_for_deletion():
				continue
			if ch is GPUParticles3D:
				live_smoke += 1
			elif ch is OmniLight3D:
				live_lights += 1
		var live_glb_root := model.glb_root()
		check(live_glb_root != null, "live GlbRoot mevcut olmalı")
		check(live_lights >= 1, "gece nokta ışığı kurulmalı")
		if live_glb_root != null:
			for n: Node in live_glb_root.find_children("*", "MeshInstance3D", true, false):
				var mi := n as MeshInstance3D
				var base_name := mi.name.get_slice(".", 0).to_lower()
				var mat := mi.get_active_material(0) as StandardMaterial3D
				if base_name == "stonework" and mat != null:
					stone_textures.append(mat.albedo_texture)
				elif base_name == "windowglass" and mat != null:
					check(mat.emission != model.selected_color or not mat.emission_enabled,
							"WindowGlass seçiliyken de seçim rengiyle parlamamalı")
		smoke_counts.append(live_smoke)

		info["selected"] = false
		model.apply_visual(info)
		for mat: StandardMaterial3D in model.glb_materials():
			check(not mat.emission_enabled, "seçim kalkınca parıltı kapalı")

	check(tops.size() == 3 and tops[0] > 2.0 and tops[1] > tops[0] and tops[2] > tops[1],
			"Konak aşama boyları yükseliyor: %s" % [tops])
	check(smoke_counts[0] >= 1 and smoke_counts[1] >= 1 and smoke_counts[2] >= 2,
			"Konak baca dumanları eksik: %s" % [smoke_counts])
	check(stone_textures.size() == 3 and stone_textures[0] != null and stone_textures[0] == stone_textures[2],
			"StoneWall ortak doku bellek referansını paylaşmalı")

	tree.root.remove_child(model)
	model.free()
