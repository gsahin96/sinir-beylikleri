class_name AudioDef
extends RefCounted
## Sesler. Kaynak: data/audio.json (açıklama orada). Yalnızca veri; çalma `Sound` autoload'unda.
## Yollar ResourceLoader ile doğrulanır (dışa aktarılmış oyunda ses dosyaları içe aktarılmış kaynak olarak bulunur).
## Medeniyete özgü ses: `sounds`'ta "<medeniyet>:<kimlik>" anahtarı (ör. "japon:march"); oyuncunun medeniyetinde
## varsa o çalar, yoksa ortak kimlik (`sound_for`).

## Kodun çaldığı ses kimlikleri; veride hepsi olmalı (yazım hatası ve eksik yakalanır).
const SOUND_IDS: Array[String] = ["click", "select", "page_open", "page_close", "error", "confirm", "build_start",
		"build_done", "unit_trained", "march", "scout", "victory", "defeat", "horn", "war_drums", "coins", "quest_done",
		"fanfare", "select_military", "select_civic", "select_worship"]
## Müzik ve ortam sesi olan görünümler.
const VIEWS: Array[String] = ["fields", "village", "map"]
const VOLUME_KEYS: Array[String] = ["master", "music", "effects", "ambience"]

var volumes: Dictionary[String, float] = {}
var music_fade_sec: float = 2.0
## görünüm → çalma listesi (yollar).
var music: Dictionary[String, Array] = {}
## görünüm → {"file": yol, "volume_db": float}
var ambience: Dictionary[String, Dictionary] = {}
## ses kimliği (veya "<medeniyet>:<kimlik>") → {"files": Array[String], "volume_db": float}
var sounds: Dictionary[String, Dictionary] = {}
## bina kimliği → seçilince çalan ses kimliği (yoksa "select").
var building_select: Dictionary[String, String] = {}


## Medeniyete göre çalınacak anahtar: "<civ>:<sound_id>" tanımlıysa o, değilse `sound_id`.
func sound_for(civ: String, sound_id: String) -> String:
	var key := "%s:%s" % [civ, sound_id]
	return key if not civ.is_empty() and sounds.has(key) else sound_id


## Medeniyete özgü anahtarlar ("<civ>:<kimlik>"), veri sırasıyla (Ayarlar › Sesleri dinle).
func civ_sound_keys() -> Array[String]:
	var result: Array[String] = []
	for key: String in sounds:
		if ":" in key:
			result.append(key)
	return result


static func parse(d: Dictionary, check: DataCheck, civ_ids: Array[String] = [],
		building_ids: Array[String] = []) -> AudioDef:
	check.check_keys(d, "", ["volumes", "music", "ambience", "sounds", "building_select"])
	var def := AudioDef.new()
	var vol := check.get_dict(d, "volumes", "")
	check.check_keys(vol, "volumes", VOLUME_KEYS)
	for key in VOLUME_KEYS:
		def.volumes[key] = check.get_number(vol, key, "volumes", 0.0, 1.0)

	var mus := check.get_dict(d, "music", "")
	var mus_keys: Array[String] = ["fade_sec"]
	mus_keys.append_array(VIEWS)
	check.check_keys(mus, "music", mus_keys)
	def.music_fade_sec = check.get_number(mus, "fade_sec", "music", 0.0)
	for view in VIEWS:
		var list := check.get_array(mus, view, "music")
		var paths: Array[String] = []
		for i in list.size():
			var p := DataCheck.join("music", "%s[%d]" % [view, i])
			paths.append(_path(check, str(list[i]), p))
		def.music[view] = paths

	var amb := check.get_dict(d, "ambience", "")
	check.check_keys(amb, "ambience", VIEWS)
	for view in VIEWS:
		var ap := DataCheck.join("ambience", view)
		var src := check.get_dict(amb, view, "ambience")
		check.check_keys(src, ap, ["file", "volume_db"])
		def.ambience[view] = {"file": _path(check, check.get_string(src, "file", ap), DataCheck.join(ap, "file")),
				"volume_db": check.get_number(src, "volume_db", ap, -60.0, 12.0)}

	var snd := check.get_dict(d, "sounds", "")
	for id in DataCheck.data_keys(snd):
		var sp := DataCheck.join("sounds", id)
		var base := id.get_slice(":", 1) if ":" in id else id
		if ":" in id and id.get_slice(":", 0) not in civ_ids:
			check.error(sp, "'%s' bilinmeyen medeniyet. Geçerli: %s" % [id.get_slice(":", 0), ", ".join(civ_ids)])
			continue
		if base not in SOUND_IDS:
			check.error(sp, "'%s' bilinmeyen ses kimliği. Geçerli: %s" % [base, ", ".join(SOUND_IDS)])
			continue
		var src := check.get_dict(snd, id, "sounds")
		check.check_keys(src, sp, ["files", "volume_db"])
		var files: Array[String] = []
		var list := check.get_array(src, "files", sp)
		for i in list.size():
			files.append(_path(check, str(list[i]), DataCheck.join(sp, "files[%d]" % i)))
		if files.is_empty():
			check.error(sp, "en az bir dosya gerekli")
		def.sounds[id] = {"files": files, "volume_db": check.get_number(src, "volume_db", sp, -60.0, 12.0)}
	for id in SOUND_IDS:
		if not def.sounds.has(id):
			check.error(DataCheck.join("sounds", id), "eksik (kod bu sesi çalar)")

	var sel := check.get_dict(d, "building_select", "")
	for building_id in DataCheck.data_keys(sel):
		var bp := DataCheck.join("building_select", building_id)
		var sound_id := str(sel[building_id])
		if building_id not in building_ids:
			check.error(bp, "'%s' bilinmeyen bina" % building_id)
		elif sound_id not in SOUND_IDS:
			check.error(bp, "'%s' bilinmeyen ses kimliği" % sound_id)
		else:
			def.building_select[building_id] = sound_id
	return def


static func _path(check: DataCheck, path: String, where: String) -> String:
	if not path.begins_with("res://") or not ResourceLoader.exists(path):
		check.error(where, "ses dosyası bulunamadı: '%s'" % path)
	return path
