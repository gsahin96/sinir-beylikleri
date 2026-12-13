class_name VisualsDef
extends RefCounted
## Varlık kimliği + seviye → sahne yolu (+ sahneye özel ayarlar) eşlemesi. Kaynak: data/visuals.json
## Her kural listesi min_level'a göre artan sıralıdır ve ilk kural min_level 0'dır.
## `params` isteğe bağlıdır; içeriğini sahne yorumlar (ör. renk, sur yarıçapı).

## Her eleman: {"min_level": int, "scene": String, "params": Dictionary}
var default_rules: Array[Dictionary] = []
var entity_rules: Dictionary[String, Array] = {}


## Verilen varlık ve seviye için kullanılacak sahnenin yolu.
func scene_for(entity_id: String, level: int) -> String:
	return str(rule_for(entity_id, level).get("scene", ""))


## Verilen varlık ve seviye için sahneye verilecek ayarlar.
func params_for(entity_id: String, level: int) -> Dictionary:
	return rule_for(entity_id, level).get("params", {})


## Medeniyete özgü görsel varsa onun kimliği ("roma:konak"), yoksa varlığın kendisi.
func entity_for(civ: String, entity_id: String) -> String:
	var key := "%s:%s" % [civ, entity_id]
	return key if entity_rules.has(key) else entity_id


## Varlığın aşama resimleri (arayüz; params.image, kurallar sırasıyla, tekrarsız). Yoksa boş.
func images_for(entity_id: String) -> Array[String]:
	var result: Array[String] = []
	for rule: Dictionary in entity_rules.get(entity_id, []):
		var image := str(rule.get("params", {}).get("image", ""))
		if not image.is_empty() and image not in result:
			result.append(image)
	return result


## Seviyeye uyan en yüksek min_level'lı kural.
func rule_for(entity_id: String, level: int) -> Dictionary:
	var rules: Array = entity_rules.get(entity_id, default_rules)
	var found: Dictionary = {}
	for rule: Dictionary in rules:
		if level >= int(rule["min_level"]):
			found = rule
	return found


## Portreler (2B, arayüz): birlik kimliği veya HERO_PORTRAIT → görsel yolu (SVG veya doku). Bkz. Portraits.
const HERO_PORTRAIT := "hero"
## Hükümdar portrelerinin anahtar öneki: "hukumdar_<data/rulers.json kimliği>" (Portraits.ruler_id).
const RULER_PORTRAIT_PREFIX := "hukumdar_"
## Valinin portresi ("Sen yokken neler oldu?" penceresi); medeniyete özgü "vali_<medeniyet>".
const GOVERNOR_PORTRAIT := "vali"
var portraits: Dictionary[String, String] = {}
## Arayüz simgeleri: simge kimliği (kaynak kimliği, population, time, vp, settings, build, tab_<sekme>) → yol. Icons.
var icons: Dictionary[String, String] = {}
## Tam boy birlik çizimleri (Genel Bakış sayfası): birlik kimliği veya HERO_PORTRAIT → SVG yolu.
var figures: Dictionary[String, String] = {}
## Kahraman çizimlerinin "canlı resim" hareketi (HeroMotion; Bey sayfası ve medeniyet seçim ekranı): ham sözlük,
## yorumu arayüzde. Bölümler `figure` ve `picture`, ikisinde de `civs.<medeniyet>`.
var hero_motion: Dictionary = {}


## Görsel dosyası var mı: SVG ham dosya olarak okunur (export_presets.cfg › include_filter onu pakete koyar);
## PNG gibi içe aktarılan resimler dışa aktarılmış oyunda yalnızca içe aktarılmış kaynak olarak bulunur, ham dosya
## pakette yoktur (FileAccess.file_exists orada false döner ve exe veri doğrulamasında durur).
static func asset_exists(path: String) -> bool:
	if not path.begins_with("res://"):
		return false
	if path.get_extension().to_lower() == "svg":
		return FileAccess.file_exists(path)
	return ResourceLoader.exists(path)


## `civ_ids`: medeniyete özgü kurallar "<medeniyet>:<varlık>" anahtarıyla yazılabilir (ör. "roma:konak").
static func parse(d: Dictionary, check: DataCheck, entity_ids: Array[String],
		portrait_ids: Array[String] = [], civ_ids: Array[String] = []) -> VisualsDef:
	check.check_keys(d, "", ["default", "entities", "portraits", "icons", "figures", "hero_motion"])
	var def := VisualsDef.new()
	if d.has("hero_motion"):
		var motion := check.get_dict(d, "hero_motion", "")
		for part: String in ["figure", "picture"]:
			if motion.has(part):
				var part_path := DataCheck.join("hero_motion", part)
				var civs := check.get_dict(check.get_dict(motion, part, "hero_motion"), "civs", part_path)
				for civ in DataCheck.data_keys(civs):
					if civ not in civ_ids:
						check.error(DataCheck.join(DataCheck.join(part_path, "civs"), civ),
								"'%s' tanımlı bir medeniyet değil" % civ)
		def.hero_motion = motion
	if d.has("icons"):
		var icon_src := check.get_dict(d, "icons", "")
		for id in DataCheck.data_keys(icon_src):
			var path := check.get_string(icon_src, id, "icons")
			if not asset_exists(path):
				check.error(DataCheck.join("icons", id), "simge dosyası bulunamadı: '%s'" % path)
				continue
			def.icons[id] = path
	if d.has("portraits"):
		var src := check.get_dict(d, "portraits", "")
		var allowed: Array[String] = portrait_ids.duplicate()
		allowed.append(HERO_PORTRAIT)
		for civ in civ_ids:
			allowed.append("%s_%s" % [HERO_PORTRAIT, civ])   # medeniyetin kahramanı (ör. hero_roma)
			allowed.append("%s_%s" % [GOVERNOR_PORTRAIT, civ])   # medeniyetin valisi ("Sen yokken" penceresi)
		allowed.append(GOVERNOR_PORTRAIT)
		for id in DataCheck.data_keys(src):
			var p := DataCheck.join("portraits", id)
			if id not in allowed and not id.begins_with(RULER_PORTRAIT_PREFIX):   # hükümdar: testte denetlenir
				check.error(p, "'%s' tanımlı bir birlik veya '%s' değil" % [id, HERO_PORTRAIT])
				continue
			var path := check.get_string(src, id, "portraits")
			if not asset_exists(path):
				check.error(p, "portre dosyası bulunamadı: '%s'" % path)
				continue
			def.portraits[id] = path
	if d.has("figures"):
		var fig_src := check.get_dict(d, "figures", "")
		var fig_allowed: Array[String] = portrait_ids.duplicate()
		fig_allowed.append(HERO_PORTRAIT)
		for id in DataCheck.data_keys(fig_src):
			var fp := DataCheck.join("figures", id)
			if id not in fig_allowed:
				check.error(fp, "'%s' tanımlı bir birlik veya '%s' değil" % [id, HERO_PORTRAIT])
				continue
			var fig_path := check.get_string(fig_src, id, "figures")
			if not asset_exists(fig_path):
				check.error(fp, "çizim dosyası bulunamadı: '%s'" % fig_path)
				continue
			def.figures[id] = fig_path
	def.default_rules = _parse_rules(d, "default", "", check)
	var entities := check.get_dict(d, "entities", "")
	for entity_id in DataCheck.data_keys(entities):
		var parts := entity_id.split(":")
		if parts.size() == 2 and parts[0] in civ_ids and parts[1] in entity_ids:
			def.entity_rules[entity_id] = _parse_rules(entities, entity_id, "entities", check)
			continue
		if entity_id not in entity_ids:
			check.error(DataCheck.join("entities", entity_id),
					"'%s' tanımlı bir bina, arazi türü veya görünüm varlığı değil" % entity_id)
			continue
		def.entity_rules[entity_id] = _parse_rules(entities, entity_id, "entities", check)
	return def


static func _parse_rules(d: Dictionary, key: String, path: String, check: DataCheck) -> Array[Dictionary]:
	var rules: Array[Dictionary] = []
	var p := DataCheck.join(path, key)
	var arr := check.get_array(d, key, path, -1, 1)
	for i in arr.size():
		var rp := "%s[%d]" % [p, i]
		var src := check.as_dict(arr[i], rp)
		check.check_keys(src, rp, ["min_level", "scene", "params"])
		var min_level := check.get_int(src, "min_level", rp, 0)
		var scene := check.get_string(src, "scene", rp)
		if not scene.is_empty():
			if not scene.begins_with("res://"):
				check.error(DataCheck.join(rp, "scene"), "yol res:// ile başlamalı: '%s'" % scene)
			elif not ResourceLoader.exists(scene):
				check.error(DataCheck.join(rp, "scene"), "sahne bulunamadı: '%s'" % scene)
		var params: Dictionary = check.get_dict(src, "params", rp) if src.has("params") else {}
		rules.append({"min_level": min_level, "scene": scene, "params": params})
	rules.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["min_level"] < b["min_level"])
	for i in range(1, rules.size()):
		if rules[i]["min_level"] == rules[i - 1]["min_level"]:
			check.error(p, "aynı min_level (%d) iki kez kullanılmış" % rules[i]["min_level"])
	if not rules.is_empty() and rules[0]["min_level"] != 0:
		check.error(p, "en düşük min_level 0 olmalı (her seviyenin bir sahnesi olsun)")
	return rules
