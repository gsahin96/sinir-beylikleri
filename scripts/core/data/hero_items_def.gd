class_name HeroItemsDef
extends RefCounted
## Kahraman eşyaları. Kaynak: data/hero.json › items (açıklama orada). Kurallar: HeroItems.

## Eşya etkileri (kod bunları okur).
const EFFECT_KEYS: Array[String] = ["attack", "defense", "attack_pct", "defense_pct", "speed", "adventure_damage",
		"regen", "carry", "army_carry_pct", "army_speed_pct"]

var find_chance: float = 0.0
var bag_size: int = 0
## Aynı eşyadan bu kadar olunca bir üst dereceye birleşir (0 = birleşme yok).
var merge_count: int = 0
## El ile birleştirmede yanma olasılığı, birleşen eşyanın derecesine göre (HeroItems.combine).
var merge_burn: Array[float] = []
## Dereceler sırayla: {"name": String, "color": Color, "sell": int}.
var tiers: Array[Dictionary] = []
## Uzaklığa göre derece ağırlıkları: {"max_distance": float, "weights": Array[float]} (max_distance artan).
var tier_by_distance: Array[Dictionary] = []
var slot_ids: Array[String] = []
var slot_names: Dictionary[String, String] = {}
## Bulunan eşyanın yuvası bu ağırlıklarla seçilir (yoksa 1).
var slot_weights: Dictionary[String, float] = {}
## + basma (HeroItems.upgrade): parşömenin adı, maceradan bulma olasılığı, artı başına etki artışı (temel değerin
## oranı) ve +N → +N+1 başarı olasılıkları (uzunluk = en yüksek artı).
var scroll_name: String = ""
var scroll_chance: float = 0.0
var bonus_per_plus: float = 0.0
## Derece başına başarı tabloları: upgrade_success[derece][N] (+N → +N+1); hepsi aynı uzunlukta (en yüksek artı).
var upgrade_success: Array[Array] = []
## Bulunan parşömenin derecesi: {"max_distance", "weights"} (tier_by_distance gibi).
var scroll_tier_by_distance: Array[Dictionary] = []
## Eşyalar (verideki sırayla): kimlik → {"id", "name", "slot", "tier": int, "effects": {etki: değer}}.
var item_ids: Array[String] = []
var items: Dictionary[String, Dictionary] = {}
## Canlandırma parşömeni (Görkem, 2026-12-16; HeroItems.revive_*): adı, maceradan bulma olasılığı ve Medrese'de yazımı
## {"level": Medrese seviyesi, "cost_each": her kaynaktan, "gold", "hours": oyun saati}. Adı boşsa parşömen yok.
var revive_name: String = ""
var revive_find_chance: float = 0.0
var revive_scribe: Dictionary = {}
## Puan sıfırlama parşömeni (Görkem, 2026-12-18; HeroItems.reset_*): revive_* ile aynı biçim. Adı boşsa yok.
var reset_name: String = ""
var reset_find_chance: float = 0.0
var reset_scribe: Dictionary = {}


## Canlandırma / sıfırlama parşömeni: {"name", "find_chance", "scribe": {level, cost_each, gold, hours} ya da {}}.
static func _parse_special(d: Dictionary, key: String, path: String, check: DataCheck) -> Dictionary:
	var result := {"name": "", "find_chance": 0.0, "scribe": {}}
	if not d.has(key):
		return result
	var rv := check.get_dict(d, key, path)
	var rp := DataCheck.join(path, key)
	check.check_keys(rv, rp, ["name", "find_chance", "scribe"])
	result["name"] = check.get_string(rv, "name", rp)
	result["find_chance"] = check.get_number(rv, "find_chance", rp, 0.0, 1.0)
	if rv.has("scribe"):
		var sc := check.get_dict(rv, "scribe", rp)
		var sp := DataCheck.join(rp, "scribe")
		check.check_keys(sc, sp, ["level", "cost_each", "gold", "hours"])
		result["scribe"] = {"level": check.get_int(sc, "level", sp, 1), "cost_each": check.get_int(sc, "cost_each", sp, 0),
				"gold": check.get_int(sc, "gold", sp, 0), "hours": check.get_number(sc, "hours", sp, 0.0)}
	return result


static func parse(d: Dictionary, path: String, check: DataCheck) -> HeroItemsDef:
	check.check_keys(d, path, ["find_chance", "bag_size", "merge_count", "merge_burn", "upgrade", "tiers", "tier_by_distance",
			"slots", "list", "revive", "reset"])
	var def := HeroItemsDef.new()
	def.find_chance = check.get_number(d, "find_chance", path, 0.0, 1.0)
	def.bag_size = check.get_int(d, "bag_size", path, 1)
	if d.has("merge_count"):
		def.merge_count = check.get_int(d, "merge_count", path, 2)
	if d.has("merge_burn"):
		def.merge_burn = check.get_number_list(d, "merge_burn", path, -1, 0.0, 1.0)
	if d.has("upgrade"):
		var up := check.get_dict(d, "upgrade", path)
		var up_path := DataCheck.join(path, "upgrade")
		check.check_keys(up, up_path, ["scroll_name", "scroll_chance", "bonus_per_plus", "success",
				"scroll_tier_by_distance"])
		def.scroll_name = check.get_string(up, "scroll_name", up_path)
		def.scroll_chance = check.get_number(up, "scroll_chance", up_path, 0.0, 1.0)
		def.bonus_per_plus = check.get_number(up, "bonus_per_plus", up_path, 0.0)
		var tables := check.get_array(up, "success", up_path, -1, 1)
		for k in tables.size():
			var row: Array[float] = []
			if tables[k] is Array:
				for chance: Variant in tables[k]:
					row.append(clampf(float(chance), 0.0, 1.0) if (chance is float or chance is int) else 0.0)
			else:
				check.error(DataCheck.join(up_path, "success[%d]" % k), "sayı listesi olmalı")
			if k > 0 and row.size() != def.upgrade_success[0].size():
				check.error(DataCheck.join(up_path, "success[%d]" % k), "her derecenin tablosu aynı uzunlukta olmalı")
			def.upgrade_success.append(row)
		if up.has("scroll_tier_by_distance"):
			for row_src: Variant in check.get_array(up, "scroll_tier_by_distance", up_path, -1, 1):
				var row_dict: Dictionary = row_src if row_src is Dictionary else {}
				var weights: Array[float] = []
				for w: Variant in row_dict.get("weights", []):
					weights.append(float(w) if (w is float or w is int) else 0.0)
				def.scroll_tier_by_distance.append({"max_distance": float(row_dict.get("max_distance", 999)),
						"weights": weights})
	var revive := _parse_special(d, "revive", path, check)
	def.revive_name = revive["name"]
	def.revive_find_chance = revive["find_chance"]
	def.revive_scribe = revive["scribe"]
	var reset := _parse_special(d, "reset", path, check)
	def.reset_name = reset["name"]
	def.reset_find_chance = reset["find_chance"]
	def.reset_scribe = reset["scribe"]
	var tier_list := check.get_array(d, "tiers", path, -1, 1)
	for i in tier_list.size():
		var p := "%s.tiers[%d]" % [path, i]
		var src := check.as_dict(tier_list[i], p)
		check.check_keys(src, p, ["name", "color", "sell"])
		def.tiers.append({"name": check.get_string(src, "name", p), "color": check.get_color(src, "color", p),
				"sell": check.get_int(src, "sell", p, 0)})
	var rows := check.get_array(d, "tier_by_distance", path, -1, 1)
	var last := -INF
	for i in rows.size():
		var p := "%s.tier_by_distance[%d]" % [path, i]
		var src := check.as_dict(rows[i], p)
		check.check_keys(src, p, ["max_distance", "weights"])
		var max_distance := check.get_number(src, "max_distance", p, 0.0)
		if max_distance <= last:
			check.error(DataCheck.join(p, "max_distance"), "artan sırada olmalı")
		last = max_distance
		var weights := check.get_number_list(src, "weights", p, def.tiers.size(), 0.0)
		var total := 0.0
		for w in weights:
			total += w
		if weights.size() == def.tiers.size() and total <= 0.0:
			check.error(DataCheck.join(p, "weights"), "en az bir ağırlık sıfırdan büyük olmalı")
		def.tier_by_distance.append({"max_distance": max_distance, "weights": weights})
	var slot_list := check.get_array(d, "slots", path, -1, 1)
	for i in slot_list.size():
		var p := "%s.slots[%d]" % [path, i]
		var src := check.as_dict(slot_list[i], p)
		check.check_keys(src, p, ["id", "name", "weight"])
		var slot_id := check.get_string(src, "id", p)
		if slot_id in def.slot_ids:
			check.error(DataCheck.join(p, "id"), "'%s' yuvası iki kez tanımlı" % slot_id)
		def.slot_ids.append(slot_id)
		def.slot_names[slot_id] = check.get_string(src, "name", p)
		def.slot_weights[slot_id] = check.get_number(src, "weight", p, 0.0) if src.has("weight") else 1.0
	var list := check.get_dict(d, "list", path)
	var lp := DataCheck.join(path, "list")
	def.item_ids = DataCheck.data_keys(list)
	for id in def.item_ids:
		var p := DataCheck.join(lp, id)
		var src := check.as_dict(list[id], p)
		check.check_keys(src, p, ["name", "slot", "tier", "effects"])
		var slot := check.get_string(src, "slot", p)
		if not slot.is_empty() and slot not in def.slot_ids:
			check.error(DataCheck.join(p, "slot"), "'%s' tanımlı bir yuva değil. Geçerli: %s" % [slot, ", ".join(def.slot_ids)])
		var effects_src := check.get_dict(src, "effects", p)
		check.check_keys(effects_src, DataCheck.join(p, "effects"), EFFECT_KEYS)
		var effects: Dictionary[String, float] = {}
		for key: String in DataCheck.data_keys(effects_src):
			var max_value := 0.99 if key == "adventure_damage" else INF
			effects[key] = check.get_number(effects_src, key, DataCheck.join(p, "effects"), 0.0, max_value)
		def.items[id] = {"id": id, "name": check.get_string(src, "name", p), "slot": slot,
				"tier": check.get_int(src, "tier", p, 0, maxi(0, def.tiers.size() - 1)), "effects": effects}
	# Her yuva ve derece için en az bir eşya olmalı (macerada her biri bulunabilir).
	for slot_id in def.slot_ids:
		for tier in def.tiers.size():
			if def.items_for(slot_id, tier).is_empty():
				check.error(lp, "'%s' yuvasında %d. derece (%s) eşyası yok" % [slot_id, tier + 1, def.tiers[tier]["name"]])
	return def


## En yüksek artı (0 = + basma yok).
func max_plus() -> int:
	return upgrade_success[0].size() if not upgrade_success.is_empty() else 0


## Parşömen derecesi sayısı (eşya dereceleriyle aynı adlar; tablo sayısı).
func scroll_tiers() -> int:
	return mini(upgrade_success.size(), tiers.size())


## Yuva ve derecedeki eşya kimlikleri (verideki sırayla).
func items_for(slot_id: String, tier: int) -> Array[String]:
	var result: Array[String] = []
	for id in item_ids:
		if items[id]["slot"] == slot_id and int(items[id]["tier"]) == tier:
			result.append(id)
	return result
