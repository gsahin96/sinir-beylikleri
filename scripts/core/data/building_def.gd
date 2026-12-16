class_name BuildingDef
extends RefCounted
## Bir köy binası. Kaynak: data/buildings.json › buildings
##
## Etkiler (effects) doğrulanmış halde tutulur. Geçerli anahtarlar ve biçimleri:
##   construction_time_factor: float              İnşaat süresi × değer^seviye
##   storage: {resources: [kaynak], capacity_by_level: [int]}
##   training_time_factor: float                  Eğitim süresi × değer^(seviye−1)
##   defense: {bonus_per_level: float, flat_per_level: float}
##   trade_rate: {base: float, per_level: float, quick_amount?: int, inflation?: {per_amount, step, min_factor,
##                half_life_hours}}   quick_amount: tek tıkla takas miktarı; inflation: alım baskısı (Market)
##   hide_by_level: [int]                         Baskında kaynak başına gizlenen
##   annex_levels_per_slot: int                   Her bu kadar seviye bir vaha ilhak hakkı verir
##   vassal_levels_per_slot: int                  Her bu kadar seviye bir rakip beyliği tabi etme hakkı verir
##   production_bonus: {resource: kaynak, per_level: float}   O kaynağın alan üretimine + per_level·seviye
##   heal_per_level: float                        Kazanılan savaşta düşenlerin bu oran × seviye kadarı iyileşir
##   cavalry_upkeep_reduction: float              Atlıların tahıl tüketimi × (1 − değer × seviye)
##   unit_upgrades: {per_level, max_level, cost_multiplier, siege_cost_multiplier?, cost_growth, time_multiplier,
##     time_growth}
##                                                Birlik donanımı araştırması (bkz. Research)
##   governor_plan: {base: int, levels_per_slot: int, auto?: {...}}   Vali buradan atanır; yuva başına sıra uzunluğu
##                                                = base + taban(seviye / levels_per_slot) (bkz. Governor)
##   caravan: {capacity_per_level, speed, reserve_ratio, check_interval_hours}   Köyler arası otomatik hammadde
##                                                (en fazla bir binada; bkz. Caravans)
##   research_tree: {tier_levels: [int], time_reduction_per_level: float}   Araştırma ağacı (Medrese; en fazla bir
##                                                binada): kademe k bu binanın tier_levels[k−1] seviyesinde açılır,
##                                                araştırma süresi × (1 − değer × seviye) (bkz. ResearchTree)
##   ruler: {unlock_level: int}                    Hükümdar bu seviyeden itibaren burada eğitilir (Saray; en fazla bir
##                                                binada; bkz. Rulers)
##   civ_effects: {medeniyet: [{type, per_level, blessing?}]}  Medeniyete göre değişen etkiler (Cami/Templum/Hof;
##                                                türler CivEffects.TYPES; medeniyetler GameDb'de doğrulanır). Değer =
##                                                per_level × güçlendirmenin köydeki seviyesi (Blessings; `blessing`
##                                                aynı olan etkiler birlikte araştırılır, yoksa türü)
##   blessings: {cost_multiplier, cost_growth, time_multiplier, time_growth}  civ_effects güçlendirmeleri Silahhane
##                                                gibi araştırılır (bkz. Blessings; civ_effects taşıyan binada)
##   crafting: {tier_levels: [int], time_reduction_per_level: float}   Tabakhane: deriden kahraman eşyası; derece k
##                                                tier_levels[k] seviyesinde açılır (livestock.json › crafting; Workshop)
##   cooking: {time_reduction_per_level: float}   Aşhane: etten yemek (livestock.json › foods; Workshop)
##   herd: [hayvan]                               Bu hayvanların barınağı (Ağıl, Ahır); doğum ve kapasite seviyeden
##                                                (livestock.json; GameDb doğrular; bkz. Livestock)

const EFFECT_KEYS: Array[String] = ["construction_time_factor", "storage", "training_time_factor",
		"defense", "trade_rate", "hide_by_level", "annex_levels_per_slot", "vassal_levels_per_slot", "production_bonus",
		"heal_per_level", "cavalry_upkeep_reduction", "unit_upgrades",
		"governor_plan", "caravan", "research_tree", "civ_effects", "ruler", "blessings", "herd", "crafting", "cooking"]

var id: String = ""
var name: String = ""
var description: String = ""
var max_level: int = 0
var base_cost: Dictionary[String, int] = {}
var base_time_sec: float = 0.0
## Bina kimliği → gereken en düşük seviye.
var requires: Dictionary[String, int] = {}
## Arazi türü → o türden en az bir alanın ulaşması gereken seviye (isteğe bağlı).
var requires_fields: Dictionary[String, int] = {}
## Gereken unvan (titles.json; "" = yok). GameDb doğrular.
var requires_title: String = ""
## Yalnızca başkentte kurulabilir (Saray).
var capital_only: bool = false
var effects: Dictionary = {}


func has_effect(key: String) -> bool:
	return effects.has(key)


static func parse(p_id: String, d: Dictionary, path: String, check: DataCheck,
		resource_ids: Array[String], building_ids: Array[String], field_type_ids: Array[String]) -> BuildingDef:
	check.check_keys(d, path, ["name", "description", "max_level", "base_cost", "base_time_sec",
			"requires", "requires_fields", "requires_title", "capital_only", "effects"])
	var def := BuildingDef.new()
	def.id = p_id
	def.name = check.get_string(d, "name", path)
	def.description = check.get_string(d, "description", path, true)
	def.max_level = check.get_int(d, "max_level", path, 1)
	def.base_cost = check.get_amounts(d, "base_cost", path, resource_ids)
	def.base_time_sec = check.get_number(d, "base_time_sec", path, 0.001)
	def.requires = check.get_id_int_map(d, "requires", path, building_ids, 1)
	if def.requires.has(p_id):
		check.error(DataCheck.join(path, "requires"), "bina kendisini gereksinim olarak gösteremez")
	if d.has("requires_fields"):
		def.requires_fields = check.get_id_int_map(d, "requires_fields", path, field_type_ids, 1)
	if d.has("requires_title"):
		def.requires_title = check.get_string(d, "requires_title", path)
	if d.has("capital_only"):
		def.capital_only = check.get_bool(d, "capital_only", path)
	var effects_src := check.get_dict(d, "effects", path)
	def.effects = _parse_effects(effects_src, DataCheck.join(path, "effects"), check, resource_ids, def.max_level)
	return def


static func _parse_effects(d: Dictionary, path: String, check: DataCheck,
		resource_ids: Array[String], max_level: int) -> Dictionary:
	check.check_keys(d, path, EFFECT_KEYS)
	var table_size := max_level + 1 if max_level >= 1 else -1
	var result := {}

	if d.has("herd"):
		result["herd"] = check.get_string_list(d, "herd", path, [], 1)

	if d.has("crafting"):
		var cp := DataCheck.join(path, "crafting")
		var src := check.get_dict(d, "crafting", path)
		check.check_keys(src, cp, ["tier_levels", "time_reduction_per_level"])
		result["crafting"] = {"tier_levels": check.get_int_list(src, "tier_levels", cp, -1, 1),
				"time_reduction_per_level": check.get_number(src, "time_reduction_per_level", cp, 0.0, 0.1)}

	if d.has("cooking"):
		var kp := DataCheck.join(path, "cooking")
		var src := check.get_dict(d, "cooking", path)
		check.check_keys(src, kp, ["time_reduction_per_level"])
		result["cooking"] = {"time_reduction_per_level": check.get_number(src, "time_reduction_per_level", kp, 0.0, 0.1)}

	if d.has("construction_time_factor"):
		result["construction_time_factor"] = check.get_number(d, "construction_time_factor", path, 0.001)

	if d.has("storage"):
		var p := DataCheck.join(path, "storage")
		var src := check.get_dict(d, "storage", path)
		check.check_keys(src, p, ["resources", "capacity_by_level"])
		result["storage"] = {
			"resources": check.get_string_list(src, "resources", p, resource_ids, 1),
			"capacity_by_level": check.get_int_list(src, "capacity_by_level", p, table_size, 0),
		}

	if d.has("training_time_factor"):
		result["training_time_factor"] = check.get_number(d, "training_time_factor", path, 0.001)

	if d.has("defense"):
		var p := DataCheck.join(path, "defense")
		var src := check.get_dict(d, "defense", path)
		check.check_keys(src, p, ["bonus_per_level", "flat_per_level"])
		result["defense"] = {
			"bonus_per_level": check.get_number(src, "bonus_per_level", p, 0.0),
			"flat_per_level": check.get_number(src, "flat_per_level", p, 0.0),
		}

	if d.has("trade_rate"):
		var p := DataCheck.join(path, "trade_rate")
		var src := check.get_dict(d, "trade_rate", path)
		check.check_keys(src, p, ["base", "per_level", "quick_amount", "inflation"])
		result["trade_rate"] = {
			"base": check.get_number(src, "base", p, 0.0),
			"per_level": check.get_number(src, "per_level", p, 0.0),
		}
		if src.has("quick_amount"):
			result["trade_rate"]["quick_amount"] = check.get_int(src, "quick_amount", p, 1)
		if src.has("inflation"):
			var ip := DataCheck.join(p, "inflation")
			var inf := check.get_dict(src, "inflation", p)
			check.check_keys(inf, ip, ["per_amount", "step", "min_factor", "half_life_hours"])
			result["trade_rate"]["inflation"] = {
				"per_amount": check.get_number(inf, "per_amount", ip, 1.0),
				"step": check.get_number(inf, "step", ip, 0.0, 1.0),
				"min_factor": check.get_number(inf, "min_factor", ip, 0.0, 1.0),
				"half_life_hours": check.get_number(inf, "half_life_hours", ip, 0.001),
			}

	if d.has("hide_by_level"):
		result["hide_by_level"] = check.get_int_list(d, "hide_by_level", path, table_size, 0)

	if d.has("annex_levels_per_slot"):
		result["annex_levels_per_slot"] = check.get_int(d, "annex_levels_per_slot", path, 1)

	if d.has("vassal_levels_per_slot"):
		result["vassal_levels_per_slot"] = check.get_int(d, "vassal_levels_per_slot", path, 1)

	if d.has("production_bonus"):
		var p := DataCheck.join(path, "production_bonus")
		var src := check.get_dict(d, "production_bonus", path)
		check.check_keys(src, p, ["resource", "per_level"])
		var res_id := check.get_string(src, "resource", p)
		if not res_id.is_empty() and res_id not in resource_ids:
			check.error(DataCheck.join(p, "resource"), "'%s' tanımlı bir kaynak değil. Geçerli değerler: %s" % [
					res_id, ", ".join(resource_ids)])
		result["production_bonus"] = {
			"resource": res_id,
			"per_level": check.get_number(src, "per_level", p, 0.0),
		}

	if d.has("heal_per_level"):
		result["heal_per_level"] = check.get_number(d, "heal_per_level", path, 0.0, 1.0)

	if d.has("cavalry_upkeep_reduction"):
		result["cavalry_upkeep_reduction"] = check.get_number(d, "cavalry_upkeep_reduction", path, 0.0, 1.0)

	if d.has("unit_upgrades"):
		var p := DataCheck.join(path, "unit_upgrades")
		var src := check.get_dict(d, "unit_upgrades", path)
		check.check_keys(src, p, ["per_level", "max_level", "cost_multiplier", "siege_cost_multiplier", "cost_growth",
				"time_multiplier", "time_growth"])
		result["unit_upgrades"] = {
			"per_level": check.get_number(src, "per_level", p, 0.0),
			"max_level": check.get_int(src, "max_level", p, 1),
			"cost_multiplier": check.get_number(src, "cost_multiplier", p, 0.0),
			# Kuşatma birimleri (Görkem, 2026-12-14): pahalı oldukları için ayrı çarpan; yoksa cost_multiplier.
			"siege_cost_multiplier": check.get_number(src, "siege_cost_multiplier", p, 0.0) if src.has("siege_cost_multiplier")
					else check.get_number(src, "cost_multiplier", p, 0.0),
			"cost_growth": check.get_number(src, "cost_growth", p, 0.001),
			"time_multiplier": check.get_number(src, "time_multiplier", p, 0.001),
			"time_growth": check.get_number(src, "time_growth", p, 0.001),
		}

	if d.has("governor_plan"):
		var p := DataCheck.join(path, "governor_plan")
		var src := check.get_dict(d, "governor_plan", path)
		check.check_keys(src, p, ["base", "levels_per_slot", "auto"])
		result["governor_plan"] = {
			"base": check.get_int(src, "base", p, 0),
			"levels_per_slot": check.get_int(src, "levels_per_slot", p, 1),
		}
		if src.has("auto"):
			var ap := DataCheck.join(p, "auto")
			var auto := check.get_dict(src, "auto", p)
			var keys: Array[String] = ["crop_margin_per_hour", "crop_field_priority", "konak_weight", "storage_weight",
					"storage_urgent_weight", "storage_full_ratio"]
			var allowed: Array[String] = keys.duplicate()
			allowed.append("focus")
			check.check_keys(auto, ap, allowed)
			var parsed := {}
			for key in keys:
				parsed[key] = check.get_number(auto, key, ap, 0.0)
			if auto.has("focus"):
				parsed["focus"] = _parse_focus(check.get_dict(auto, "focus", ap), DataCheck.join(ap, "focus"), check)
			result["governor_plan"]["auto"] = parsed

	if d.has("caravan"):
		var p := DataCheck.join(path, "caravan")
		var src := check.get_dict(d, "caravan", path)
		var keys: Array[String] = ["capacity_per_level", "speed", "reserve_ratio", "reserve_options", "check_interval_hours"]
		check.check_keys(src, p, keys)
		var ratio := check.get_number(src, "reserve_ratio", p, 0.0, 1.0)
		var options: Array[float] = []
		if src.has("reserve_options"):
			options = check.get_number_list(src, "reserve_options", p, -1, 0.0, 1.0)
		if options.is_empty():
			options = [ratio]
		if ratio not in options:
			check.error(DataCheck.join(p, "reserve_ratio"), "reserve_options içinde olmalı")
		result["caravan"] = {
			"capacity_per_level": check.get_int(src, "capacity_per_level", p, 1),
			"speed": check.get_number(src, "speed", p, 0.001),
			"reserve_ratio": ratio,
			"reserve_options": options,
			"check_interval_hours": check.get_number(src, "check_interval_hours", p, 0.001),
		}

	if d.has("research_tree"):
		var p := DataCheck.join(path, "research_tree")
		var src := check.get_dict(d, "research_tree", path)
		check.check_keys(src, p, ["tier_levels", "time_reduction_per_level"])
		var tier_levels := check.get_int_list(src, "tier_levels", p, -1, 1)
		for i in range(1, tier_levels.size()):
			if tier_levels[i] < tier_levels[i - 1]:
				check.error(DataCheck.join(p, "tier_levels"), "seviyeler artan sırada olmalı")
		for level in tier_levels:
			if level > max_level:
				check.error(DataCheck.join(p, "tier_levels"), "%d, binanın en yüksek seviyesini (%d) aşıyor" % [level, max_level])
		var reduction := check.get_number(src, "time_reduction_per_level", p, 0.0, 1.0)
		if reduction * max_level >= 1.0:
			check.error(DataCheck.join(p, "time_reduction_per_level"), "en yüksek seviyede süre sıfıra iner")
		result["research_tree"] = {"tier_levels": tier_levels, "time_reduction_per_level": reduction}

	if d.has("ruler"):
		var p := DataCheck.join(path, "ruler")
		var src := check.get_dict(d, "ruler", path)
		check.check_keys(src, p, ["unlock_level"])
		var unlock := check.get_int(src, "unlock_level", p, 1)
		if unlock > max_level:
			check.error(DataCheck.join(p, "unlock_level"), "binanın en yüksek seviyesini (%d) aşıyor" % max_level)
		result["ruler"] = {"unlock_level": unlock}

	if d.has("civ_effects"):
		var p := DataCheck.join(path, "civ_effects")
		var src := check.get_dict(d, "civ_effects", path)
		var by_civ := {}
		for civ in DataCheck.data_keys(src):
			var cp := DataCheck.join(p, civ)
			var list: Array[Dictionary] = []
			var entries: Variant = src[civ]
			if not entries is Array:
				check.error(cp, "liste olmalı")
				continue
			for i in (entries as Array).size():
				var ep := "%s[%d]" % [cp, i]
				var e: Variant = entries[i]
				if not e is Dictionary:
					check.error(ep, "nesne olmalı")
					continue
				check.check_keys(e, ep, ["type", "per_level", "blessing"])
				var type := check.get_string(e, "type", ep)
				if type not in CivEffects.TYPES:
					check.error(DataCheck.join(ep, "type"), "bilinmeyen tür '%s' (geçerli: %s)" % [type, ", ".join(CivEffects.TYPES)])
				var per_level := check.get_number(e, "per_level", ep, 0.0, 1.0)
				if type in CivEffects.REDUCING and per_level * max_level >= 1.0:
					check.error(DataCheck.join(ep, "per_level"), "en yüksek seviyede %100'e ulaşıyor" )
				var entry := {"type": type, "per_level": per_level}
				if e.has("blessing"):
					entry["blessing"] = check.get_string(e, "blessing", ep)
				list.append(entry)
			by_civ[civ] = list
		result["civ_effects"] = by_civ

	if d.has("blessings"):
		var p := DataCheck.join(path, "blessings")
		var src := check.get_dict(d, "blessings", path)
		check.check_keys(src, p, ["cost_multiplier", "cost_growth", "time_multiplier", "time_growth"])
		result["blessings"] = {
			"cost_multiplier": check.get_number(src, "cost_multiplier", p, 0.0),
			"cost_growth": check.get_number(src, "cost_growth", p, 0.001),
			"time_multiplier": check.get_number(src, "time_multiplier", p, 0.001),
			"time_growth": check.get_number(src, "time_growth", p, 0.001),
		}

	return result


## Valinin odakları (governor_plan.auto.focus). Bina ve birim kimlikleri GameDb'de doğrulanır.
static func _parse_focus(d: Dictionary, path: String, check: DataCheck) -> Dictionary:
	check.check_keys(d, path, ["default", "storage_ratio", "army_crop_share", "train_share", "train_batch_hours",
			"raid_radius", "raid_power_ratio", "raid_keep_share", "raid_max_active", "modes"])
	var result := {
		"default": check.get_string(d, "default", path),
		"storage_ratio": check.get_number(d, "storage_ratio", path, 0.0, 1.0),
		"army_crop_share": check.get_number(d, "army_crop_share", path, 0.0, 1.0),
		"train_share": check.get_number(d, "train_share", path, 0.0, 1.0),
		"train_batch_hours": check.get_number(d, "train_batch_hours", path, 0.001),
		"raid_radius": check.get_number(d, "raid_radius", path, 0.0),
		"raid_power_ratio": check.get_number(d, "raid_power_ratio", path, 1.0),
		"raid_keep_share": check.get_number(d, "raid_keep_share", path, 0.0, 1.0),
		"raid_max_active": check.get_int(d, "raid_max_active", path, 0),
		"modes": [],
	}
	var modes := check.get_array(d, "modes", path, -1, 1)
	var ids: Array[String] = []
	for i in modes.size():
		var p := "%s.modes[%d]" % [path, i]
		var src := check.as_dict(modes[i], p)
		check.check_keys(src, p, ["id", "name", "description", "crop_lead", "buildings", "train", "raid"])
		var id := check.get_string(src, "id", p)
		if id in ids:
			check.error(DataCheck.join(p, "id"), "'%s' iki kez tanımlı" % id)
		ids.append(id)
		(result["modes"] as Array).append({
			"id": id,
			"name": check.get_string(src, "name", p),
			"description": check.get_string(src, "description", p, true),
			"crop_lead": check.get_number(src, "crop_lead", p, 0.0),
			"buildings": check.get_string_list(src, "buildings", p),
			"train": check.get_string_list(src, "train", p),
			"raid": check.get_bool(src, "raid", p),
		})
	if not str(result["default"]).is_empty() and str(result["default"]) not in ids:
		check.error(DataCheck.join(path, "default"), "'%s' tanımlı bir mod değil" % result["default"])
	return result
