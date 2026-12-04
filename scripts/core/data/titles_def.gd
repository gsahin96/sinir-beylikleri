class_name TitlesDef
extends RefCounted
## Unvanlar (düşükten yükseğe). Kaynak: data/titles.json (açıklama orada).

## Her eleman: {id, name, min_population: int, min_regions: int, village_slots: int}
var titles: Array[Dictionary] = []
var ids: Array[String] = []


## Unvanın sırası (0 = ilk); bilinmiyorsa −1.
func rank_of(title_id: String) -> int:
	return ids.find(title_id)


static func parse(d: Dictionary, check: DataCheck) -> TitlesDef:
	check.check_keys(d, "", ["titles"])
	var def := TitlesDef.new()
	var list := check.get_array(d, "titles", "", -1, 1)
	for i in list.size():
		var p := "titles[%d]" % i
		var src := check.as_dict(list[i], p)
		check.check_keys(src, p, ["id", "name", "min_population", "min_regions", "village_slots"])
		var title := {
			"id": check.get_string(src, "id", p),
			"name": check.get_string(src, "name", p),
			"min_population": check.get_int(src, "min_population", p, 0),
			"min_regions": check.get_int(src, "min_regions", p, 0),
			"village_slots": check.get_int(src, "village_slots", p, 1),
		}
		if title["id"] in def.ids:
			check.error(DataCheck.join(p, "id"), "'%s' iki kez tanımlı" % title["id"])
		if i == 0 and (title["min_population"] != 0 or title["min_regions"] != 0):
			check.error(p, "ilk unvanın şartları 0 olmalı (oyuncu onunla başlar)")
		if i > 0:
			var prev: Dictionary = def.titles[i - 1]
			for key: String in ["min_population", "min_regions", "village_slots"]:
				if title[key] < prev[key]:
					check.error(DataCheck.join(p, key), "önceki unvandakinden (%d) küçük olamaz" % prev[key])
		def.titles.append(title)
		def.ids.append(title["id"])
	return def
