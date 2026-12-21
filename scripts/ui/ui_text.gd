class_name UiText
extends RefCounted
## Oyuncuya görünen metinlerin biçimlendirilmesi (sayılar, süreler, hata nedenleri).


## Tam sayıya indirip binlik ayırıcı olarak nokta kullanır: 12345.7 → "12.345"
static func number(value: float) -> String:
	var n := int(floorf(value))
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "." + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out


## Bir ondalık basamakla yazar, ",0"ı atar: 1.4 → "1,4", 2.0 → "2", 1234.56 → "1.234,6"
static func decimal(value: float) -> String:
	var tenths := roundi(value * 10.0)
	if tenths % 10 == 0:
		return number(tenths / 10.0)
	return "%s%s,%d" % ["-" if tenths < 0 else "", number(floori(absi(tenths) / 10.0)), absi(tenths) % 10]


## Saniyeyi "s:dd:ss" veya "d:ss" biçimine çevirir (yukarı yuvarlar).
static func duration(seconds: float) -> String:
	var total := int(ceilf(maxf(0.0, seconds)))
	var h := floori(total / 3600.0)
	var m := floori((total % 3600) / 60.0)
	var s := total % 60
	if h > 0:
		return "%d:%02d:%02d" % [h, m, s]
	return "%d:%02d" % [m, s]


## Uzun süreyi kaba yazar: "45 dakika", "7 saat", "1,2 gün", "30 gün" (tur süresi gibi).
static func long_duration(seconds: float) -> String:
	var hours := seconds / 3600.0
	if hours < 1.0:
		return "%d dakika" % maxi(1, roundi(seconds / 60.0))
	if hours < 36.0:
		return "%s saat" % decimal(hours) if hours < 10.0 else "%d saat" % roundi(hours)
	var days := hours / 24.0
	return "%s gün" % decimal(days) if days < 10.0 else "%d gün" % roundi(days)


## Construction.FAIL_* kodunun oyuncuya gösterilecek açıklaması.
static func construction_failure(code: String, slot: String = "") -> String:
	match code:
		Construction.FAIL_QUEUE_BUSY:
			return "Arazi kuyruğu dolu" if slot == GameStateData.SLOT_FIELD else "Köy kuyruğu dolu"
		Construction.FAIL_MAX_LEVEL:
			return "En yüksek seviyede"
		Construction.FAIL_REQUIREMENTS:
			return "Gereksinimler karşılanmadı"
		Construction.FAIL_CAPITAL_ONLY:
			return "Yalnızca başkentte kurulabilir"
		Construction.FAIL_CAPACITY:
			return "Depo kapasitesi yetersiz"
		Construction.FAIL_RESOURCES:
			return "Yeterli kaynak yok"
		Construction.FAIL_ANIMALS:
			return "Yeterli öküz yok: tarla yükseltmesi öküz ister (Ağıl'da yetişir)"
		_:
			return "Bu işlem yapılamaz"


## İnşaat işinin hedefinin adı ("Ormanlık", "Merkez Konak").
static func job_target_name(db: GameDb, job: ConstructionJob) -> String:
	if job.is_field():
		return Construction.field_type(db, job.field_index).name
	return db.buildings[job.building_id].name


## Maliyeti tek satır metin olarak yazar: "Kereste 65 · Kil 160 · ..."
static func cost(db: GameDb, amounts: Dictionary[String, int]) -> String:
	var parts: PackedStringArray = []
	for res_id in db.resource_ids:
		parts.append("%s %s" % [db.resources[res_id].name, number(amounts.get(res_id, 0))])
	return " · ".join(parts)


## Saatlik değişimi işaretli yazar: "+275/sa", "−12/sa"
static func rate(per_hour: float) -> String:
	var n := int(floorf(absf(per_hour)))
	if n == 0:
		return "0/sa"
	return "%s%s/sa" % ["+" if per_hour >= 0.0 else "−", number(n)]


## Unix zaman damgasını yerel saat olarak yazar: "22:15"
static func clock(unix_time: float) -> String:
	var bias_minutes: int = Time.get_time_zone_from_system().get("bias", 0)
	var t := Time.get_datetime_dict_from_unix_time(int(unix_time) + bias_minutes * 60)
	return "%02d:%02d" % [t["hour"], t["minute"]]


## Yerel tarih ve saat: "06.12.2026 14:05".
static func date_time(unix_time: float) -> String:
	var bias_minutes: int = Time.get_time_zone_from_system().get("bias", 0)
	var t := Time.get_datetime_dict_from_unix_time(int(unix_time) + bias_minutes * 60)
	return "%02d.%02d.%04d %02d:%02d" % [t["day"], t["month"], t["year"], t["hour"], t["minute"]]


## Tabiiyet hakkının nereden geldiği, veriden: "Merkez Konak her 3 seviyede 1 hak".
static func vassal_slot_hint(db: GameDb) -> String:
	var parts := PackedStringArray()
	for b in db.buildings_with_effect("vassal_levels_per_slot"):
		parts.append("%s her %d seviyede 1 hak" % [b.name, int(b.effects["vassal_levels_per_slot"])])
	return ", ".join(parts)


## İnşaat süresinin ipucu: geliştirmeler olmadan ne kadar süreceği, şimdiki süre ve kısaltanlar (Görkem, 2026-12-16).
## `seconds`: şimdiki süre (Construction.*_time_at); normal süre = seconds / build_time_factor.
static func build_time_tooltip(db: GameDb, s: GameStateData, seconds: float) -> String:
	var factor := Construction.build_time_factor(db, s)
	var lines := PackedStringArray()
	lines.append("Normalde: %s" % duration(seconds / factor if factor > 0.0 else seconds))
	lines.append("Geliştirmelerle: %s (−%%%s)" % [duration(seconds), percent(1.0 - factor)])
	for part in Construction.build_time_parts(db, s):
		var name := ""
		match str(part["kind"]):
			"building":
				name = "%s %d" % [db.buildings[str(part["id"])].name, s.building_level(str(part["id"]))]
			"tree":
				name = "Araştırma ağacı"
			"civ":
				name = "Medeniyet: %s" % db.civilizations.names.get(db.civilizations.valid_or_default(s.civilization), "")
			"ruler":
				name = "Hükümdar"
		lines.append("  %s: −%%%s" % [name, percent(1.0 - float(part["factor"]))])
	return "\n".join(lines)


## Bir binanın verilen seviyedeki etkileri, her biri bir satır ("İnşaat süresi −%8").
static func building_effects(db: GameDb, building: BuildingDef, level: int) -> PackedStringArray:
	var lines: PackedStringArray = []
	var fx := building.effects
	if fx.has("construction_time_factor"):
		lines.append("İnşaat süresi −%%%d" % roundi((1.0 - pow(fx["construction_time_factor"], level)) * 100.0))
	if fx.has("storage"):
		var stored: Array[String] = fx["storage"]["resources"]
		var table: Array[int] = fx["storage"]["capacity_by_level"]
		var capacity := number(table[clampi(level, 0, table.size() - 1)])
		if stored.size() == 1:
			lines.append("%s kapasitesi %s" % [db.resources[stored[0]].name, capacity])
		else:
			lines.append("Kapasite %s" % capacity)
	if fx.has("training_time_factor"):
		if level > 0:
			lines.append("Eğitim süresi −%%%d" % roundi((1.0 - pow(fx["training_time_factor"], level - 1)) * 100.0))
		else:
			lines.append("Eğitim kapalı")
	if fx.has("defense"):
		var defense: Dictionary = fx["defense"]
		lines.append("Savunma +%%%d, sabit +%s" % [roundi(defense["bonus_per_level"] * level * 100.0),
				number(db.raids.village_base_defense + defense["flat_per_level"] * level)])
	if fx.has("trade_rate"):
		if level > 0:
			var trade: Dictionary = fx["trade_rate"]
			lines.append("Takas oranı %%%d" % roundi((trade["base"] + trade["per_level"] * level) * 100.0))
		else:
			lines.append("Takas kapalı")
	if fx.has("annex_levels_per_slot"):
		lines.append("Vaha ilhak hakkı %d" % floori(level / float(fx["annex_levels_per_slot"])))
	if fx.has("vassal_levels_per_slot"):
		lines.append("Tabiiyet hakkı %d" % floori(level / float(fx["vassal_levels_per_slot"])))
	if fx.has("research_tree"):
		var tree: Dictionary = fx["research_tree"]
		var tiers: Array[int] = tree["tier_levels"]
		var open := 0
		for needed in tiers:
			if level >= needed:
				open += 1
		lines.append("Araştırma ağacı: %d / %d kademe açık" % [open, tiers.size()] if open > 0 else "Araştırma ağacı kapalı")
		if level > 0:
			lines.append("Araştırma süresi −%%%d" % roundi(minf(float(tree["time_reduction_per_level"]) * level, 1.0) * 100.0))
	if fx.has("ruler"):
		var unlock := int(fx["ruler"]["unlock_level"])
		lines.append("Hükümdar yetiştirilebilir" if level >= unlock else "Hükümdar %d. seviyede" % unlock)
	if fx.has("civ_effects"):
		# Güçlendirmeler araştırılır (Blessings); binanın seviyesi yalnızca üst sınırdır.
		var names := PackedStringArray()
		for id in Blessings.ids(db, db.display_civ):
			names.append(blessing_name(db.display_civ, id))
		lines.append("Güçlendirmeler en fazla seviye %d: %s" % [level, ", ".join(names)])
	if fx.has("hide_by_level"):
		var hide: Array[int] = fx["hide_by_level"]
		lines.append("Kaynak başına %s gizli" % number(hide[clampi(level, 0, hide.size() - 1)]))
	if fx.has("unit_upgrades"):
		var upgrades: Dictionary = fx["unit_upgrades"]
		var cap := mini(level, int(upgrades["max_level"]))
		lines.append("Donanım sınırı %d (en fazla +%%%d güç)" % [cap, roundi(upgrades["per_level"] * cap * 100.0)]
				if cap > 0 else "Güçlendirme kapalı")
	if fx.has("cavalry_upkeep_reduction"):
		lines.append("Atlı tahıl tüketimi −%%%d" % roundi(minf(fx["cavalry_upkeep_reduction"] * level, 1.0) * 100.0))
	if fx.has("heal_per_level"):
		lines.append("İyileşme oranı %%%d" % roundi(minf(fx["heal_per_level"] * level, 1.0) * 100.0))
	if fx.has("production_bonus"):
		var production: Dictionary = fx["production_bonus"]
		lines.append("%s üretimi +%%%d" % [db.resources[production["resource"]].name,
				roundi(production["per_level"] * level * 100.0)])
	if fx.has("herd"):
		for animal: String in fx["herd"]:
			var table: Array = db.livestock.animals[animal]["capacity"]
			var births: Array = db.livestock.animals[animal]["births"]
			var i := clampi(level, 0, table.size() - 1)
			lines.append("%s: en çok %s, saatte %s doğar" % [db.livestock.name_of(animal), number(int(table[i])),
					decimal(float(births[i]))])
	return lines


## Ağıl/Ahır panelindeki "Sürü" satırları: köydeki adet / kapasite ve şu anki doğum (hız ve mevsim dahil).
static func herd_lines(db: GameDb, s: GameStateData, building: BuildingDef) -> String:
	var lines := PackedStringArray()
	for animal: String in building.effects.get("herd", []):
		lines.append("%s %s / %s · %s" % [db.livestock.name_of(animal), number(Livestock.count(s, animal)),
				number(Livestock.capacity(db, s, animal)), herd_growth_text(db, s, animal)])
	lines.append("%s: doğum ×%s" % [Seasons.current(db, s)["name"], decimal(Livestock.season_birth_factor(db, s))])
	return "\n".join(lines)


## Rapordaki iyileşenler için bildirim eki: " · 3 asker iyileşti"; iyileşen yoksa "".
## Raporun fetih notu (Reis'li zafer): sadakat düşüşü, fetih veya hak yok; yoksa "".
## Raporun kuşatma satırları (Siege; raporda "siege"): [etiket, metin, yıkım oldu mu]. Saldıranın raporunda
## "Sur 5 → 3 (13 Koçbaşı)", savunanınkinde "Koçbaşılar Suru yıktı: 5 → 3". Birlik adları gönderilen birliklerden
## (dört medeniyette ortak: Koçbaşı, Mancınık).
static func siege_lines(db: GameDb, report: Dictionary) -> Array:
	var result := []
	var siege: Dictionary = report.get("siege", {}) if report.get("siege") is Dictionary else {}
	var defending: bool = report.get("kind") == Expeditions.REPORT_DEFENSE
	var sent: Dictionary = report.get("sent", {}) if report.get("sent") is Dictionary else {}
	if siege.get("wall") is Dictionary:
		var w: Dictionary = siege["wall"]
		var unit := _siege_unit_name(db, sent, UnitDef.SIEGE_WALL, "Koçbaşı")
		var before := int(w.get("before", 0))
		var after := int(w.get("after", 0))
		var wall_name := "Sur"
		if db.buildings.has(str(w.get("id", ""))):
			wall_name = db.buildings[str(w["id"])].name
		var where := " (%s köyünde)" % w["village_name"] if not str(w.get("village_name", "")).is_empty() else ""
		var text := ""
		if after < before:
			text = ("%s yıktı: %s %d → %d%s" % [unit, wall_name, before, after, where]) if defending \
					else ("%s %d → %d%s (%d %s)" % [wall_name, before, after, where, int(w.get("units", 0)), unit])
			if bool(w.get("rival", false)):
				text += "; geçici: her %s oyun saatinde bir seviye onarılır" % decimal(db.balance.siege_rival_repair_hours)
		elif before <= 0:
			text = "Sur yoktu; %s işe yaramadı." % unit if not defending else "Sur yoktu."
		else:
			text = ("%s Suru yıkamadı (%d %s; %d → %d için %d gerekir)." % [unit, int(w.get("units", 0)), unit,
					before, before - 1, Siege.units_for_level(db, before)])
		result.append([unit, text, after < before])
	if siege.get("building") is Dictionary:
		var b: Dictionary = siege["building"]
		var unit := _siege_unit_name(db, sent, UnitDef.SIEGE_BUILDING, "Mancınık")
		var id := str(b.get("id", ""))
		var name := db.buildings[id].name if db.buildings.has(id) else id
		var before := int(b.get("before", 0))
		var after := int(b.get("after", 0))
		var note := ""
		if not defending and bool(b.get("random", false)):
			var target := str(b.get("target", ""))
			note = " · hedef rastgele" if target.is_empty() or not db.buildings.has(target) \
					else " · %s kurulu değildi, rastgele" % db.buildings[target].name
		var text := ""
		if after < before:
			text = ("%s vuruldu %d → %d%s (%d %s)" % [name, before, after, note, int(b.get("units", 0)), unit]) \
					if not defending else ("%s vurdu: %s %d → %d" % [unit, name, before, after])
			if bool(b.get("razed", false)):   # Konak 0'a indi: köy yıkıldı, ZP silindi (Görkem, 2026-12-16)
				text += " · köy yıkıldı, %s Zafer Puanı silindi" % number(floori(float(b.get("vp_lost", 0.0))))
		else:
			text = "%s vurdu ama yıkamadı (%d %s; %d → %d için %d gerekir)%s." % [name, int(b.get("units", 0)), unit,
					before, before - 1, Siege.units_for_level(db, before), note] if not defending \
					else "%s vurdu ama yıkamadı: %s %d." % [unit, name, before]
		result.append([unit, text, after < before])
	return result


## Gönderilen birliklerdeki bu türden kuşatma biriminin adı (yoksa `fallback`).
static func _siege_unit_name(db: GameDb, sent: Dictionary, kind: String, fallback: String) -> String:
	for unit_id: Variant in sent:
		var unit: UnitDef = db.units.get(str(unit_id))
		if unit != null and unit.siege == kind:
			return unit.name
	return fallback


static func conquest_note(report: Dictionary) -> String:
	var c: Dictionary = report.get("conquest", {})
	if c.is_empty():
		return ""
	if report.has("team_owner_name"):
		return _team_conquest_note(report, c)
	if report.get("kind") == Expeditions.REPORT_DEFENSE:
		match str(c.get("result", "")):
			"conquered":
				return "Sadakat %d → 0: köyün fethedildi, artık %s yönetiminde." % [int(c["before"]),
						with_genitive(str(report.get("site_name", "")))]
			"no_conqueror":
				return ""
			_:
				return "Köyünün sadakati %d → %d düştü. Sıfıra inerse köy fethedilir; saatte toparlanır." % [
						int(c["before"]), int(c["after"])]
	var what := "köy" if str(report.get("site_kind", "")) == Pvp.SITE_KIND_PLAYER else "rakip"
	match str(c.get("result", "")):
		"conquered":
			return "Sadakat %d → 0: %s artık senin köyün. Reislerin köyün yönetimine geçti (dönmezler)." % [
					int(c["before"]), what]
		"no_slot":
			return "Sadakat %d → %d. Köy hakkın dolu olduğu için fethedilemedi (yeni unvanla artar)." % [
					int(c["before"]), int(c["after"])]
		"dropped":
			return "Sadakat %d → %d. Sıfıra inince %s köyün olur." % [int(c["before"]), int(c["after"]), what]
		_:
			return "Reislerin düştü; sadakat değişmedi (%d)." % int(c["before"])


## Takım arkadaşının raporunda fetih notu (üçüncü kişiyle).
static func _team_conquest_note(report: Dictionary, c: Dictionary) -> String:
	var who := str(report["team_owner_name"])
	var before := int(c["before"])
	var after := int(c.get("after", before))
	if report.get("kind") == Expeditions.REPORT_DEFENSE:
		match str(c.get("result", "")):
			"conquered":
				return "Sadakat %d → 0: %s köyü fethedildi, artık %s yönetiminde." % [before,
						with_genitive(who), with_genitive(str(report.get("site_name", "")))]
			"no_conqueror":
				return ""
			_:
				return "Köyün sadakati %d → %d düştü." % [before, after]
	match str(c.get("result", "")):
		"conquered":
			return "Sadakat %d → 0: köy artık %s." % [before, with_genitive(who)]
		"no_slot":
			return "Sadakat %d → %d. Köy hakkı dolu olduğu için fethedilemedi." % [before, after]
		"dropped":
			return "Sadakat %d → %d." % [before, after]
		_:
			return "Reisler düştü; sadakat değişmedi (%d)." % before


static func healed_suffix(report: Dictionary) -> String:
	var n := 0
	var healed: Dictionary = report.get("healed", {})
	for unit_id: Variant in healed:
		n += int(healed[unit_id])
	return " · Hamam: %d asker iyileşti" % n if n > 0 else ""


## Bina yükseltilemiyorsa oyuncuya gösterilecek ayrıntılı neden; yükseltilebiliyorsa "".
static func building_block_reason(db: GameDb, s: GameStateData, building_id: String) -> String:
	var result := Construction.check_building_upgrade(db, s, building_id)
	match result:
		Construction.RESULT_OK:
			return ""
		Construction.FAIL_QUEUE_BUSY:
			var job := s.job_in(GameStateData.SLOT_VILLAGE)
			if job != null and job.building_id == building_id:
				return "Bu bina şu an inşa ediliyor."
			return "Köy kuyruğu dolu. Mevcut inşaatın bitmesini bekle."
		Construction.FAIL_MAX_LEVEL:
			return "En yüksek seviyede."
		Construction.FAIL_CAPITAL_ONLY:
			return "Bu bina yalnızca başkentte kurulabilir."
		Construction.FAIL_REQUIREMENTS:
			var parts: PackedStringArray = []
			var unmet_fields := Construction.unmet_field_requirements(db, s, building_id)
			for type_id: String in unmet_fields:
				parts.append("bir %s %d" % [db.fields.types[type_id].name, unmet_fields[type_id]])
			var unmet := Construction.unmet_requirements(db, s, building_id)
			for req_id: String in unmet:
				parts.append("%s %d" % [db.buildings[req_id].name, unmet[req_id]])
			var title := Construction.missing_title(db, s, building_id)
			if not title.is_empty():
				parts.append("%s unvanı" % Titles.title_name(db, title))
			return "Gerekli: %s" % ", ".join(parts)
		Construction.FAIL_CAPACITY:
			return "Maliyet depo kapasitesini aşıyor. Önce depolama binalarını yükselt."
		Construction.FAIL_RESOURCES:
			return "Yeterli kaynak yok."
		_:
			return construction_failure(result, GameStateData.SLOT_VILLAGE)


## Sayının bulunma hâli eki, kesme işaretiyle: 2 → "'de", 3 → "'te", 6 → "'da", 40 → "'ta".
static func locative_suffix(n: int) -> String:
	return _number_suffix(n,
			["'da", "'de", "'de", "'te", "'te", "'te", "'da", "'de", "'de", "'da"],
			["'de", "'da", "'de", "'da", "'ta", "'de", "'ta", "'te", "'de", "'da"], "'de")


## Sayının yönelme hâli eki, kesme işaretiyle: 2 → "'ye", 3 → "'e", 6 → "'ya", 10 → "'a".
static func dative_suffix(n: int) -> String:
	return _number_suffix(n,
			["'a", "'e", "'ye", "'e", "'e", "'e", "'ya", "'ye", "'e", "'a"],
			["'e", "'a", "'ye", "'a", "'a", "'ye", "'a", "'e", "'e", "'a"], "'e")


## Ek, sayının okunuşundaki son kelimeye göre seçilir: son basamak (bir..dokuz), yoksa onlar
## basamağı (on..doksan), yoksa yüz/bin. İlk tablonun 0. elemanı "sıfır" içindir.
static func _number_suffix(n: int, by_last_digit: Array, by_tens: Array, hundreds: String) -> String:
	n = absi(n)
	if n == 0 or n % 10 != 0:
		return by_last_digit[n % 10]
	if n % 100 != 0:
		return by_tens[floori((n % 100) / 10.0)]
	return hundreds


## Alan yükseltilemiyorsa oyuncuya gösterilecek ayrıntılı neden; yükseltilebiliyorsa "".
static func field_block_reason(db: GameDb, s: GameStateData, index: int) -> String:
	var result := Construction.check_field_upgrade(db, s, index)
	match result:
		Construction.RESULT_OK:
			return ""
		Construction.FAIL_QUEUE_BUSY:
			var job := s.job_in(GameStateData.SLOT_FIELD)
			if job != null and job.field_index == index:
				return "Bu alan şu an yükseltiliyor."
			return "Arazi kuyruğu dolu. Mevcut inşaatın bitmesini bekle."
		Construction.FAIL_MAX_LEVEL:
			return "En yüksek seviyede."
		Construction.FAIL_CAPACITY:
			return "Maliyet depo kapasitesini aşıyor. Önce depolama binalarını yükselt."
		Construction.FAIL_RESOURCES:
			return "Yeterli kaynak yok."
		_:
			return construction_failure(result, GameStateData.SLOT_FIELD)


## Training.FAIL_* kodunun oyuncuya gösterilecek açıklaması.
static func training_failure(db: GameDb, s: GameStateData, unit_id: String, code: String) -> String:
	match code:
		Training.FAIL_LOCKED:
			return "Gerekli: %s" % unit_lock_text(db, s, unit_id)
		Training.FAIL_COUNT:
			return "Kaç birlik eğitileceğini gir"
		Training.FAIL_RESOURCES:
			return "En fazla %d %s eğitebilirsin" % [Training.max_affordable(db, s, unit_id), db.units[unit_id].name]
		Training.FAIL_GOLD:
			return "Hazinede yeterli altın yok (%s); en fazla %d %s" % [UiText.number(Gold.amount(s)),
					Training.max_affordable(db, s, unit_id), db.units[unit_id].name]
		Training.FAIL_ANIMALS:
			var needs := PackedStringArray()
			for animal: String in db.units[unit_id].animals:
				var home := Livestock.housing(db, animal)
				needs.append("%s %s (köyde %d%s)" % [UiText.number(db.units[unit_id].animals[animal]),
						db.livestock.name_of(animal).to_lower(), Livestock.count(s, animal),
						"; %s'da yetişir" % db.buildings[home].name if not home.is_empty() else ""])
			return "Birlik başına %s gerekir; en fazla %d %s" % [", ".join(needs),
					Training.max_affordable(db, s, unit_id), db.units[unit_id].name]
		_:
			return "Bu birlik eğitilemez"


## Sıradaki işin hedef adı ("Ormanlık", "Depo").
static func plan_item_name(db: GameDb, item: PlanItem) -> String:
	match item.slot:
		GameStateData.SLOT_FIELD:
			return Construction.field_type(db, item.field_index).name
		Governor.SLOT_TREE:
			return db.research_tree.nodes[item.target].name if db.research_tree.nodes.has(item.target) else item.target
		Governor.SLOT_RESEARCH:
			return "%s donanımı" % (db.units[item.target].name if db.units.has(item.target) else item.target)
		Governor.SLOT_BLESSING:
			return blessing_name(db.display_civ if not db.display_civ.is_empty() else db.civilizations.default_id,
					item.target)
	return db.buildings[item.building_id].name


## Sıra işinin başlığı: "Depo → 3", "Bereket → 2", "5 Mızrakçı" (eğitimde seviye yok).
static func plan_item_title(db: GameDb, s: GameStateData, item: PlanItem, level: int = -1) -> String:
	return "%s → %d" % [plan_item_name(db, item), level if level > 0 else Governor.target_level(s, item)]


## Valinin sıra başındaki işin kısa durumu (sağ panel).
static func plan_head_status(db: GameDb, s: GameStateData, item: PlanItem) -> String:
	if item.is_construction() and s.queue.has(item.slot):
		return "inşaat bitince"
	match Governor.head_status(db, s, item):
		Construction.FAIL_QUEUE_BUSY, ResearchTree.FAIL_BUSY:
			return "sırası gelince"
		Construction.RESULT_OK:
			return "başlıyor"
		Construction.FAIL_RESOURCES:
			var caravan := Caravans.en_route(s, s.village)
			if caravan != null:
				return "kervan yolda · ~%s" % duration(maxf(0.0, caravan.end_time - s.last))
			var wait := Governor.seconds_until_affordable(db, s, Governor.item_cost(db, s, item))
			return "kaynak bekleniyor · ~%s" % duration(wait) if wait < INF else "kaynak bekleniyor (üretim yok)"
		Construction.FAIL_CAPACITY:
			return "depo kapasitesi yetmiyor"
		Construction.FAIL_REQUIREMENTS, ResearchTree.FAIL_TIER, Research.FAIL_BUILDING_LEVEL, Research.FAIL_LOCKED:
			return "gereksinim bekleniyor"
		_:
			return "bekliyor"


## Governor.FAIL_* kodunun oyuncuya gösterilecek açıklaması.
static func plan_failure(db: GameDb, s: GameStateData, code: String) -> String:
	match code:
		Governor.FAIL_NOT_APPOINTED:
			return "Önce bir vali ata"
		Governor.FAIL_PLAN_FULL:
			var b := Governor.building(db)
			return "Valinin sırası dolu (en fazla %d; %s yükseldikçe artar)" % [Governor.plan_limit(db, s),
					b.name if b != null else "bina"]
		Governor.FAIL_MAX_LEVEL:
			return "Sıradakilerle birlikte en yüksek seviyeye ulaşıyor"
		Governor.FAIL_REQUIREMENTS:
			return "Gereksinimler sıra bitince de karşılanmıyor"
		_:
			return "Sıraya eklenemez"


## Kahramanın durumu: "Köyde", "Seferde", "Ölü", "Diriltiliyor · 12:30".
static func hero_status(s: GameStateData, now: float) -> String:
	if s.hero_dead:
		return "Diriltiliyor · %s" % duration(s.hero_revive_end - now) if Hero.is_reviving(s) else "Ölü"
	return "Seferde" if Hero.is_away(s) else "Köyde"


## Bir puan türünün bugünkü toplam etkisi: "+30 saldırı/savunma", "ordu saldırısı +%4".
static func hero_point_effect(db: GameDb, s: GameStateData, key: String) -> String:
	var value: float = db.hero.point_values[key] * Hero.points(s, key)
	match key:
		HeroDef.POINT_STRENGTH:
			return "+%s saldırı ve savunma" % number(value)
		HeroDef.POINT_ATTACK_BONUS:
			return "ordu saldırısı +%%%d" % roundi(value * 100.0)
		HeroDef.POINT_DEFENSE_BONUS:
			return "köy savunması +%%%d" % roundi(value * 100.0)
		HeroDef.POINT_PRODUCTION:
			return "tüm üretim +%%%d" % roundi(value * 100.0)
		_:
			return ""


## Rapordaki kahraman özeti: "+45 deneyim · −24 can · seviye 3'e çıktı" / "öldü"; kahraman yoksa "".
static func hero_report_line(report: Dictionary) -> String:
	var hero: Dictionary = report.get("hero", {})
	if hero.is_empty():
		return ""
	var parts: PackedStringArray = []
	if float(hero.get("xp", 0.0)) > 0.0:
		parts.append("+%s deneyim" % decimal(float(hero["xp"])))
	if float(hero.get("health_lost", 0.0)) > 0.0:
		parts.append("−%s can" % decimal(float(hero["health_lost"])))
	if bool(hero.get("died", false)):
		parts.append("öldü")
	elif int(hero.get("levels", 0)) > 0:
		var level := int(hero.get("level", 0))
		parts.append("seviye %d%s çıktı" % [level, dative_suffix(level)])
	return " · ".join(parts) if not parts.is_empty() else "zarar görmedi"


## Hero.FAIL_* kodunun oyuncuya gösterilecek açıklaması.
static func hero_failure(code: String) -> String:
	match code:
		Hero.FAIL_NO_POINTS:
			return "Dağıtılacak puan yok"
		Hero.FAIL_NOT_DEAD:
			return "Kahraman yaşıyor"
		Hero.FAIL_BUSY:
			return "Kahraman zaten diriltiliyor"
		Hero.FAIL_CAPACITY:
			return "Diriltme bedeli depo kapasitesini aşıyor"
		Hero.FAIL_RESOURCES:
			return "Diriltmek için yeterli kaynak yok"
		Gold.FAIL_GOLD:
			return "Diriltmek için hazinede yeterli altın yok"
		Hero.FAIL_NO_REVIVE_SCROLL:
			return "Çantada canlandırma parşömeni yok"
		Hero.FAIL_NO_RESET_SCROLL:
			return "Çantada sıfırlama parşömeni yok"
		Hero.FAIL_NOTHING_TO_RESET:
			return "Sıfırlanacak puan yok"
		_:
			return "Bu işlem yapılamaz"


## Maceradan çıkan canlandırma (ya da adı verilen sıfırlama) parşömeni ({"kept"}).
static func revive_found_text(db: GameDb, found: Dictionary, name: String = "") -> String:
	return ("%s buldun (çantada)" if bool(found.get("kept", false)) else "%s buldun ama çanta dolu, bırakıldı") \
			% (name if not name.is_empty() else db.hero.items.revive_name)


## Research.FAIL_* kodunun oyuncuya gösterilecek açıklaması.
static func research_failure(db: GameDb, s: GameStateData, unit_id: String, code: String) -> String:
	match code:
		Research.FAIL_BUSY:
			return "Silahhanede zaten bir araştırma sürüyor"
		Research.FAIL_LOCKED:
			return "Gerekli: %s" % unit_lock_text(db, s, unit_id)
		Research.FAIL_MAX_LEVEL:
			return "En yüksek donanım seviyesinde"
		Research.FAIL_BUILDING_LEVEL:
			var b := Research.building(db)
			return "Önce %s seviye %d olmalı" % [b.name if b != null else "araştırma binası",
					Research.level(s, unit_id) + 1]
		Research.FAIL_CAPACITY:
			return "Maliyet depo kapasitesini aşıyor"
		Research.FAIL_RESOURCES:
			return "Yeterli kaynak yok"
		_:
			return "Bu birlik güçlendirilemez"


## Bir değerin kaynak satırları (Görkem 2026-12-18): "Medrese +%10, Vikingler +%15". `parts`: March.bonus_parts,
## Combat.carry_parts (artış oranları) ya da Training.time_parts, Economy.upkeep_parts (`reducing`: çarpanlar, 1 − çarpan
## gösterilir). `unit_id`: eğitim binasının adı ve seviyesi için. Kaynak yoksa "Henüz geliştirme yok".
static func value_sources(db: GameDb, s: GameStateData, parts: Array[Dictionary], unit_id: String = "",
		reducing: bool = false) -> String:
	var lines := PackedStringArray()
	for part in parts:
		var label := "Medrese"
		match str(part["key"]):
			"ruler":
				label = "hükümdar orduya katılırsa"
			"settler_ruler":
				label = "hükümdar"
			"civ", "settler_civ", "infantry_civ":
				label = Civilizations.name_of(db, s.civilization)
			"boots":
				label = "kahraman orduya katılırsa ayakkabısı"
			"bag":
				label = "kahraman katılırsa çantası"
			"building":
				var building_id := Training.training_building(db, unit_id)
				label = "%s seviye %d" % [db.buildings[building_id].name, s.building_level(building_id)]
			"blessing":
				label = "%s (bu köy)" % db.buildings_with_effect("civ_effects")[0].name
			"stable":
				label = db.buildings_with_effect("cavalry_upkeep_reduction")[0].name
		var v := float(part["value"])
		lines.append("%s −%%%s" % [label, percent(1.0 - v)] if reducing else "%s +%%%s" % [label, percent(v)])
	return ", ".join(lines) if not lines.is_empty() else "Henüz geliştirme yok"


## Çarşı malının adı: eşya "Pala +3 (Sıradan)" ya da parşömen.
static func bazaar_good_name(db: GameDb, good: String) -> String:
	if good == Bazaar.GOOD_REVIVE:
		return db.hero.items.revive_name
	if good == Bazaar.GOOD_RESET:
		return db.hero.items.reset_name
	return scroll_name(db, Bazaar.scroll_tier_of(good)) if Bazaar.is_scroll(good) else item_name(db, good)


## Çarşı malının renkli adı (BBCode).
static func bazaar_good_bbcode(db: GameDb, good: String) -> String:
	if good == Bazaar.GOOD_REVIVE:
		return "[color=#B8860B]%s[/color]" % db.hero.items.revive_name
	if good == Bazaar.GOOD_RESET:
		return "[color=#178A8A]%s[/color]" % db.hero.items.reset_name
	return scroll_bbcode(db, Bazaar.scroll_tier_of(good)) if Bazaar.is_scroll(good) else item_bbcode(db, good)


## Parşömenin adı ve derecesi: "Yükseltme Parşömeni (Nadir)".
static func scroll_name(db: GameDb, tier: int) -> String:
	var tiers := db.hero.items.tiers
	return "%s (%s)" % [db.hero.items.scroll_name, tiers[clampi(tier, 0, tiers.size() - 1)]["name"]]


## Parşömenin derece renginde adı (BBCode).
static func scroll_bbcode(db: GameDb, tier: int) -> String:
	var t: Dictionary = db.hero.items.tiers[clampi(tier, 0, db.hero.items.tiers.size() - 1)]
	return "[outline_size=5][outline_color=#2A1B12][color=#%s]%s[/color][/outline_color][/outline_size] (%s)" % [
			(t["color"] as Color).to_html(false), db.hero.items.scroll_name, t["name"]]


## Parşömenin +4.. başarı olasılıkları kısa: "+4 %76 · +5 %62 …" (güvenli artılar "+1..+3 güvenli").
static func scroll_odds_text(db: GameDb, tier: int) -> String:
	var table: Array = db.hero.items.upgrade_success[clampi(tier, 0, db.hero.items.upgrade_success.size() - 1)]
	var parts := PackedStringArray()
	var safe := 0
	while safe < table.size() and float(table[safe]) >= 1.0:
		safe += 1
	if safe > 0:
		parts.append("+1..+%d güvenli" % safe)
	for i in range(safe, table.size()):
		parts.append("+%d %%%s" % [i + 1, percent(float(table[i]))])
	return " · ".join(parts)


## Raporun parşömen alanı: {"tier", "kept"} (v50 öncesi true = Genel, alındı).
static func scroll_report(value: Variant) -> Dictionary:
	if value is Dictionary:
		return {"tier": int(value.get("tier", 0)), "kept": bool(value.get("kept", true))}
	return {"tier": 0, "kept": true}


static func scroll_found_text(db: GameDb, value: Variant) -> String:
	var r := scroll_report(value)
	return ("Bulunan: %s" if r["kept"] else "Çanta dolu: %s bırakıldı") % scroll_name(db, int(r["tier"]))


## Kesim yapılamıyorsa nedeni (Livestock.check_slaughter kodu).
static func slaughter_failure(db: GameDb, code: String) -> String:
	match code:
		Livestock.FAIL_LOCKED:
			var parts := PackedStringArray()
			for building_id: String in db.livestock.slaughter_requires:
				parts.append("%s %d" % [db.buildings[building_id].name, db.livestock.slaughter_requires[building_id]])
			return "Kesim için %s gerekir" % ", ".join(parts)
		Livestock.FAIL_COUNT:
			return "O kadar %s yok" % db.livestock.name_of(db.livestock.slaughter_animal).to_lower()
	return "Kesim yapılamaz"


## Tabakhane / Aşhane / yemek işleminin nedeni (Workshop kodu).
static func workshop_failure(db: GameDb, code: String) -> String:
	match code:
		Workshop.FAIL_LOCKED:
			return "Binanın seviyesi yetmiyor"
		Workshop.FAIL_BUSY:
			return "Bu binada zaten bir iş sürüyor"
		Workshop.FAIL_BAG_FULL:
			return "Kahramanın çantası dolu: önce bir eşya boşalt"
		Workshop.FAIL_RESOURCES:
			return "Yeterli kaynak yok"
		Workshop.FAIL_CAPACITY:
			return "Depo kapasitesi yetersiz"
		Workshop.FAIL_GOLD:
			return "Hazinede yeterli altın yok"
		Workshop.FAIL_PRODUCTS:
			return "Yeterli deri ya da et yok: Ağıl'da koyun kes"
		Workshop.FAIL_HERO_DEAD:
			return "Kahraman ölü"
		Workshop.FAIL_FULL_HEALTH:
			return "Kahramanın canı zaten dolu"
		Workshop.FAIL_NO_FOOD:
			return "Bu yemekten kalmadı"
	return "Yapılamaz"


## Sürü satışı yapılamıyorsa nedeni (Livestock.check_sell kodu).
static func herd_sell_failure(db: GameDb, code: String) -> String:
	match code:
		Livestock.FAIL_LOCKED:
			var parts := PackedStringArray()
			for building_id: String in db.livestock.sell_requires:
				parts.append("%s %d" % [db.buildings[building_id].name, db.livestock.sell_requires[building_id]])
			return "Satmak için bir köyünde %s gerekir" % ", ".join(parts)
		Livestock.FAIL_COUNT:
			return "Yeterli hayvan yok: %d hayvanlık partilerle satılır" % db.livestock.sell_batch
		_:
			return "Bu hayvan satılamaz"


static func bazaar_failure(db: GameDb, code: String) -> String:
	match code:
		Bazaar.FAIL_CLOSED:
			var parts := PackedStringArray()
			for building_id: String in db.bazaar.requires:
				parts.append("%s %d" % [db.buildings[building_id].name, db.bazaar.requires[building_id]])
			return "%s için bir köyünde %s gerekir" % [db.bazaar.name, ", ".join(parts)]
		Bazaar.FAIL_PRICE:
			return "Fiyat %s ile %s altın arasında olmalı" % [number(db.bazaar.min_price), number(db.bazaar.max_price)]
		Bazaar.FAIL_LIMIT:
			return "En çok %d ilanın olabilir" % db.bazaar.max_listings
		Bazaar.FAIL_GOLD:
			return "Hazinede yeterli altın yok"
		Bazaar.FAIL_BAG_FULL:
			return "Çanta dolu: önce bir eşya bozdur ya da sat"
		Bazaar.FAIL_OWN:
			return "Kendi ilanını alamazsın"
		Bazaar.FAIL_NOT_OWNER:
			return "Bu ilan senin değil"
		_:
			return "Bu ilan artık yok"


## Eşyanın adı, artısı ve derecesi: "Yatağan +3 (Nadir)".
static func item_name(db: GameDb, item_id: String) -> String:
	var it := HeroItems.item(db, item_id)
	if it.is_empty():
		return item_id
	return "%s (%s)" % [item_short_name(db, item_id), db.hero.items.tiers[int(it["tier"])]["name"]]


## Eşyanın adı ve artısı, derecesiz: "Yatağan +3".
static func item_short_name(db: GameDb, item_id: String) -> String:
	var it := HeroItems.item(db, item_id)
	if it.is_empty():
		return item_id
	var plus := HeroItems.plus_of(item_id)
	return str(it["name"]) + (" +%d" % plus if plus > 0 else "")


## Eşyanın nadirlik renginde adı (BBCode; koyu kenarlıkla, beyaz da okunur) ve nadirliği: "[renkli]Yatağan[/] (Nadir)".
## Kipte seçilebilen harita boyutları: "25×25 veya 51×51".
static func map_sizes_text(db: GameDb, mode: String) -> String:
	var parts := PackedStringArray()
	for size in db.world.sizes_for(mode):
		parts.append(map_size_name(size))
	if parts.size() <= 1:
		return "".join(parts)
	return ", ".join(parts.slice(0, parts.size() - 1)) + " veya " + parts[parts.size() - 1]


## Medeniyetin bonusları, okunur metin (kurulum ekranı, Nasıl Oynanır).
static func civ_bonuses_text(db: GameDb, civ: String) -> String:
	var parts: PackedStringArray = []
	var totals: Dictionary = db.civilizations.bonuses.get(civ, {})
	for type: String in CivilizationsDef.BONUS_TYPES:
		var value := float(totals.get(type, 0.0))
		if value <= 0.0:
			continue
		match type:
			"raid_carry":
				parts.append("yağmada taşıma +%%%s" % percent(value))
			"settler_training_time":
				var settler := ""
				for unit_id in db.units_of(civ):
					if db.units[unit_id].settler:
						settler = db.units[unit_id].name
				parts.append("%s %%%s daha kısa sürede eğitilir" % [settler, percent(value)])
			"wall_bonus_per_level":
				for b in db.buildings_with_effect("defense"):
					var base := float(b.effects["defense"]["bonus_per_level"])
					if base > 0.0:
						parts.append("%s seviye başına savunma %%%s yerine %%%s" % [db.building_name_for(civ, b.id),
								percent(base), percent(base + value)])
			"construction_time":
				parts.append("inşaat süresi −%%%s" % percent(value))
			"march_speed":
				parts.append("ordular %%%s daha hızlı yürür" % percent(value))
			"attack":
				parts.append("saldırı gücü +%%%s" % percent(value))
			"infantry_training_time":
				parts.append("piyade %%%s daha kısa sürede eğitilir" % percent(value))
			"heal":
				parts.append("kazanılan savaşta iyileşme +%%%s" % percent(value))
	return ", ".join(parts) if not parts.is_empty() else "yok"


static func map_size_name(size: int) -> String:
	return "%d×%d" % [size, size]


static func item_bbcode(db: GameDb, item_id: String) -> String:
	var it := HeroItems.item(db, item_id)
	if it.is_empty():
		return item_id
	var tier: Dictionary = db.hero.items.tiers[int(it["tier"])]
	return "[outline_size=5][outline_color=#2A1B12][color=#%s]%s[/color][/outline_color][/outline_size] (%s)" % [
			(tier["color"] as Color).to_html(false), item_short_name(db, item_id), tier["name"]]


## Eşyanın etkileri: "Saldırı +35", "Savunma +40 · Macerada can kaybı −%20".
static func item_effects_text(db: GameDb, item_id: String) -> String:
	var parts := PackedStringArray()
	var fx := HeroItems.effects(db, item_id)
	for key: String in fx:
		var v := float(fx[key])
		match key:
			"attack":
				parts.append("Saldırı +%s" % decimal(v))
			"defense":
				parts.append("Savunma +%s" % decimal(v))
			"attack_pct":
				parts.append("Saldırı +%%%s" % percent(v))
			"defense_pct":
				parts.append("Savunma +%%%s" % percent(v))
			"speed":
				parts.append("Hız +%s kare/sa" % decimal(v))
			"adventure_damage":
				parts.append("Macerada can kaybı −%%%s" % percent(v))
			"regen":
				parts.append("İyileşme +%%%s" % percent(v))
			"carry":
				parts.append("Taşıma +%s" % number(roundi(v)))
			"army_carry_pct":
				parts.append("Ordunun taşıması +%%%s" % percent(v))
			"army_speed_pct":
				parts.append("Ordunun hızı +%%%s" % percent(v))
	return " · ".join(parts)


## Macera raporu / bildirimi: bulunan eşya.
static func item_found_text(db: GameDb, found: Dictionary) -> String:
	var name := item_name(db, str(found.get("item", "")))
	var text := "Bulunan eşya: %s" % name if found.get("kept", false) else "Çanta dolu: %s bırakıldı" % name
	for merged: Dictionary in found.get("merged", []):
		text += " · %d %s birleşti → %s" % [db.hero.items.merge_count,
				HeroItems.item(db, str(merged["from"])).get("name", ""), item_name(db, str(merged["to"]))]
	return text


static func item_failure(code: String) -> String:
	match code:
		HeroItems.FAIL_AWAY:
			return "Kahraman seferdeyken eşya değiştirilemez"
		HeroItems.FAIL_BAG_FULL:
			return "Çanta dolu: önce bir eşya bozdur"
		HeroItems.FAIL_EMPTY_SLOT:
			return "Bu yuvada eşya yok"
		HeroItems.FAIL_NO_SCROLL:
			return "Parşömen yok: kahraman maceralardan bulur"
		HeroItems.FAIL_MAX_PLUS:
			return "Eşya en yüksek artıda"
		_:
			return "Bu eşya kullanılamaz"


## Medrese araştırmasının neden başlatılamadığı.
static func tree_failure(db: GameDb, s: GameStateData, node_id: String, code: String) -> String:
	match code:
		ResearchTree.FAIL_BUSY:
			return "Medresede zaten bir araştırma sürüyor"
		ResearchTree.FAIL_MAX_LEVEL:
			return "En yüksek seviyede"
		ResearchTree.FAIL_TIER:
			var b := ResearchTree.building(db)
			var tier := db.research_tree.nodes[node_id].tier
			return "Kademe %d için %s seviye %d olmalı" % [tier, b.name if b != null else "Medrese",
					ResearchTree.tier_level(db, tier)]
		ResearchTree.FAIL_REQUIREMENTS:
			return "Gerekli: %s" % tree_requirements_text(db, ResearchTree.unmet(db, s, node_id))
		ResearchTree.FAIL_CAPACITY:
			return "Bedel depo kapasitesini aşıyor"
		ResearchTree.FAIL_RESOURCES:
			return "Yeterli kaynak yok"
		_:
			return "Bu araştırma yapılamaz"


## Rulers.FAIL_* kodunun açıklaması.
static func ruler_failure(db: GameDb, s: GameStateData, code: String) -> String:
	match code:
		Rulers.FAIL_LEVEL:
			var b := Rulers.building(db)
			return "Başkentte %s seviye %d gerekir" % [b.name if b != null else "Saray", Rulers.unlock_level(db)]
		Rulers.FAIL_BUSY:
			return "Sarayda zaten bir hükümdar yetiştiriliyor"
		Rulers.FAIL_CURRENT:
			return "Bu hükümdar zaten sende"
		Rulers.FAIL_CAPACITY:
			return "Bedel başkentin depo kapasitesini aşıyor"
		Rulers.FAIL_RESOURCES:
			return "Başkentte yeterli kaynak yok"
		Rulers.FAIL_GOLD:
			return "Hazinede yeterli altın yok (%d gerekir)" % db.rulers.gold_cost
		_:
			return "Bu hükümdar yetiştirilemez"


## Hükümdar etkisinin satırı (data/rulers.json türleri).
static func ruler_effect_text(type: String, value: float) -> String:
	var p := percent(value)
	match type:
		RulersDef.PRODUCTION:
			return "Tüm kaynak üretimi +%%%s" % p
		RulersDef.SETTLER_TRAINING_TIME:
			return "Göçmen eğitimi −%%%s" % p
		RulersDef.CONQUEST_LOYALTY:
			return "Katıldığı orduda fetih biriminin düşürdüğü sadakat +%%%s" % p
		RulersDef.WALLED_ATTACK:
			return "Katıldığı orduyla surlu hedeflere (beylik, şehir, oyuncu köyü) saldırı +%%%s" % p
		RulersDef.ATTACK:
			return "Katıldığı ordunun saldırısı +%%%s" % p
		RulersDef.MARCH_SPEED:
			return "Katıldığı ordunun hızı +%%%s" % p
		RulersDef.DEFENSE:
			return "Köylerin savunması +%%%s" % p
		RulersDef.UPKEEP:
			return "Tahıl tüketimi −%%%s" % p
		RulersDef.CONSTRUCTION_TIME:
			return "İnşaat süresi −%%%s" % p
		RulersDef.HEAL:
			return "Katıldığı ordu kazanınca iyileşme +%%%s" % p
	return "%s +%%%s" % [type, p]


## Hükümdarın yalnızca katıldığı orduda geçen etkileri (RulersDef.ARMY_TYPES); yoksa "savaş etkisi yok".
static func ruler_army_effects_text(db: GameDb, ruler_id: String) -> String:
	var parts := PackedStringArray()
	if db.rulers.has(ruler_id):
		var effects: Dictionary = db.rulers.rulers[ruler_id]["effects"]
		for type: String in effects:
			if type in RulersDef.ARMY_TYPES:
				parts.append(ruler_effect_text(type, float(effects[type])))
	return " · ".join(parts) if not parts.is_empty() else "savaş etkisi yok (etkileri her yerde)"


## Rapordaki hükümdar satırı: "Fatih Sultan Mehmet katıldı" / "… savaşta düştü"; katılmadıysa "".
static func rulers_report_line(db: GameDb, report: Dictionary) -> String:
	var rulers: Dictionary = report.get("rulers", {}) if report.get("rulers") is Dictionary else {}
	if rulers.is_empty():
		return ""
	var fallen: Array = rulers.get("fallen", [])
	var parts := PackedStringArray()
	for ruler_id: Variant in rulers.get("joined", []):
		var name := Rulers.name_of(db, str(ruler_id))
		parts.append("%s savaşta düştü (Sarayda yeniden yetiştirilir)" % name if ruler_id in fallen
				else "%s katıldı" % name)
	return " · ".join(parts)


## Hükümdarın etkileri tek satırda ("Tüm saldırılar +%12 · Ordu hızı +%15"); `separator` "\n" ise alt alta.
static func ruler_effects_text(db: GameDb, ruler_id: String, separator: String = " · ") -> String:
	var parts := PackedStringArray()
	if db.rulers.has(ruler_id):
		var effects: Dictionary = db.rulers.rulers[ruler_id]["effects"]
		for type: String in effects:
			parts.append(ruler_effect_text(type, float(effects[type])))
	return separator.join(parts)


## Birden çok hükümdarın toplam etkileri (aynı tür toplanır).
static func rulers_effects_text(db: GameDb, ruler_ids: Array[String], separator: String = " · ") -> String:
	var totals := {}
	var order: Array[String] = []
	for ruler_id in ruler_ids:
		if not db.rulers.has(ruler_id):
			continue
		var effects: Dictionary = db.rulers.rulers[ruler_id]["effects"]
		for type: String in effects:
			if not totals.has(type):
				order.append(type)
			totals[type] = float(totals.get(type, 0.0)) + float(effects[type])
	var parts := PackedStringArray()
	for type in order:
		parts.append(ruler_effect_text(type, float(totals[type])))
	return separator.join(parts)


## Düğüm gereksinimleri: {"hucum": 3} → "Hücum 3"
static func tree_requirements_text(db: GameDb, requires: Dictionary) -> String:
	var parts := PackedStringArray()
	for node_id: Variant in requires:
		parts.append("%s %d" % [db.research_tree.nodes[str(node_id)].name, int(requires[node_id])])
	return ", ".join(parts)


## Düğümün `level` seviyesindeki etkileri ("Tahıl üretimi +%10"). Seviye 0'da etki yok.
static func tree_effect_lines(db: GameDb, node: TreeNodeDef, level: int) -> PackedStringArray:
	var lines: PackedStringArray = []
	for e in node.effects:
		var type := str(e["type"])
		var label: String = TREE_EFFECT_LABELS.get(type, type)
		if type == ResearchTree.PRODUCTION:
			label = "%s üretimi" % db.resources[str(e["resource"])].name
		var sign := "−" if type in ResearchTreeDef.REDUCING_TYPES else "+"
		lines.append("%s %s%%%s" % [label, sign, percent(float(e["per_level"]) * level)])
	return lines


## Etki türlerinin oyuncuya görünen adları (production kaynağın adıyla yazılır).
const TREE_EFFECT_LABELS := {
	"construction_time": "İnşaat süresi", "storage": "Depo ve ambar kapasitesi", "caravan_capacity": "Kervan yükü",
	"caravan_speed": "Kervan hızı", "attack": "Tüm birliklerin saldırısı", "defense": "Tüm birliklerin savunması",
	"training_time": "Eğitim süresi", "upkeep": "Ordunun tahıl tüketimi", "carry": "Taşıma kapasitesi",
	"cavalry_attack": "Atlıların saldırısı", "infantry_defense": "Piyadelerin savunması", "march_speed": "Yürüyüş hızı",
	"hide": "Sığınak'ın gizlediği", "village_defense": "Köy savunma bonusu", "revive_time": "Kahraman diriltme süresi",
	"hero_regen": "Kahraman iyileşmesi",
}


## Oran → yüzde metni, gerekirse bir ondalık: 0.015 → "1,5", 0.1 → "10".
## Medeniyete göre değişen bina etkisinin satırı (Cami / Templum; CivEffects), değer o seviyedeki toplam.
## Medeniyete göre etkinin adı (metnin ":" öncesi); yoksa varsayılan ad (Osmanlı/Roma).
const CIV_EFFECT_NAMES := {
	"viking": {"attack": "Odin'in öfkesi", "production": "Freyr'in bereketi", "hero_revive": "Valhalla",
			"heal": "Eir'in şifası"},
	"japon": {"attack": "Hachiman'ın kudreti", "production": "Inari'nin bereketi", "hero_revive": "Susanoo",
			"heal": "Yakushi'nin şifası"},
}


## İbadethane güçlendirmelerinin adları (medeniyet → güçlendirme kimliği; Blessings). Yoksa kimlik.
const BLESSING_NAMES := {
	"osmanli": {"attack": "Gazâ ruhu", "population_upkeep": "İmaret", "infantry_training_time": "Asker toplama",
			"sadakat": "Sadakat"},
	"roma": {"village_defense": "Kutsal koruma", "heal": "Şifa", "lutuf": "Tanrıların lütfu", "production": "Pax Romana"},
	"viking": {"attack": "Odin'in öfkesi", "production": "Freyr'in bereketi", "hero_revive": "Valhalla",
			"heal": "Eir'in şifası"},
	"japon": {"attack": "Hachiman'ın kudreti", "production": "Inari'nin bereketi", "hero_revive": "Susanoo",
			"heal": "Yakushi'nin şifası"},
}


static func blessing_name(civ: String, blessing: String) -> String:
	return str(BLESSING_NAMES.get(civ, {}).get(blessing, blessing))


## Güçlendirmenin `level` seviyedeki etkileri (satır başına bir etki).
static func blessing_effects_text(db: GameDb, civ: String, blessing: String, level: int, separator: String = "\n") -> String:
	var parts := PackedStringArray()
	for e: Dictionary in Blessings.entries_of(db, civ, blessing):
		parts.append(civ_effect_text(str(e["type"]), float(e["per_level"]) * level, civ))
	return separator.join(parts)


static func caravan_failure(code: String) -> String:
	match code:
		Caravans.FAIL_NO_MARKET:
			return "Bu köyde Pazar yok"
		Caravans.FAIL_TARGET:
			return "Kendi başka bir köyünü seç"
		Caravans.FAIL_EMPTY:
			return "Gönderilecek miktar yok"
		Caravans.FAIL_CAPACITY:
			return "Kervan kapasitesi yetmiyor (yoldaki kervanlar varınca boşalır)"
		Caravans.FAIL_RESOURCES:
			return "Yeterli kaynak yok"
	return "Kervan gönderilemedi"


static func blessing_failure(db: GameDb, s: GameStateData, blessing: String, code: String) -> String:
	var b := Blessings.building(db)
	var temple := b.name if b != null else "İbadethane"
	match code:
		Blessings.FAIL_BUSY:
			return "%s zaten bir güçlendirmeyi araştırıyor" % UiText.with_locative(temple)
		Blessings.FAIL_MAX_LEVEL:
			return "En yüksek seviyede"
		Blessings.FAIL_BUILDING_LEVEL:
			return "Önce %s seviye %d olmalı" % [temple, Blessings.level(db, s, blessing) + 1]
		Blessings.FAIL_CAPACITY:
			return "Bedel depo kapasitesini aşıyor"
		Blessings.FAIL_RESOURCES:
			return "Yeterli kaynak yok"
		_:
			return "Bu güçlendirme araştırılamaz"


static func civ_effect_text(type: String, value: float, civ: String = "") -> String:
	var text := _civ_effect_text(type, value)
	var name: String = CIV_EFFECT_NAMES.get(civ, {}).get(type, "")
	var colon := text.find(": ")
	if not name.is_empty() and colon >= 0:
		return name + text.substr(colon)
	return text


static func _civ_effect_text(type: String, value: float) -> String:
	var p := percent(value)
	match type:
		CivEffects.ATTACK:
			return "Gazâ ruhu: bu köyden çıkan seferlerde saldırı +%%%s" % p
		CivEffects.POPULATION_UPKEEP:
			return "İmaret: nüfusun tahıl tüketimi −%%%s" % p
		CivEffects.INFANTRY_TRAINING:
			return "Asker toplama: piyade eğitimi −%%%s" % p
		CivEffects.LOYALTY_REGEN:
			return "Sadakat %%%s daha hızlı toparlanır (çevrimiçi)" % p
		CivEffects.LOYALTY_DROP:
			return "Fetih birimlerinin düşürdüğü sadakat −%%%s (çevrimiçi)" % p
		CivEffects.VILLAGE_DEFENSE:
			return "Kutsal koruma: köyün savunması +%%%s" % p
		CivEffects.HEAL:
			return "Şifa: kazanılan savaşta iyileşme +%%%s" % p
		CivEffects.HERO_REVIVE:
			return "Tanrıların lütfu: kahramanın diriltme süresi ve bedeli −%%%s" % p
		CivEffects.HERO_REGEN:
			return "Tanrıların lütfu: kahramanın iyileşmesi +%%%s" % p
		CivEffects.PRODUCTION:
			return "Pax Romana: tüm kaynak üretimi +%%%s" % p
	return "%s +%%%s" % [type, p]


static func percent(ratio: float) -> String:
	var value := ratio * 100.0
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	return ("%.1f" % value).replace(".", ",")


## Bina gereksinimlerini yazar: {"kisla": 3} → "Kışla 3"
## Çevrimiçi bağlantı/giriş hata kodunun açıklaması (ServerCore, ServerAccounts, GameState kodları).
static func net_error(code: String) -> String:
	match code:
		"connect_failed":
			return "Sunucuya bağlanılamadı. Adresi kontrol et (ör. ws://127.0.0.1:7777)."
		"no_response":
			return "Sunucu cevap vermiyor. Sunucu takılmış olabilir: sunucu penceresini kapatıp yeniden başlat."
		"closed_early":
			return "Sunucu bağlantıyı kapattı. Sunucu oyunun başka bir sürümüyle açılmış olabilir: sunucuyu kapatıp " \
					+ "yeniden başlat (ya da ad ve şifreni denetle)."
		"protocol":
			return "Oyunun sürümü sunucununkiyle uyuşmuyor. Aynı sürümü kullanın."
		"data_mismatch":
			return "Oyun verisi (denge dosyaları) sunucununkiyle aynı değil. Aynı sürümü kullanın."
		"bad_invite":
			return "Sunucu eski sürüm ve davet kodu istiyor. Sunucuyu oyunun yeni sürümüyle aç."
		"name_taken":
			return "Bu ad alınmış; başka bir ad seç."
		"wrong_password":
			return "Şifre yanlış."
		"too_many_tries":
			return "Bu ada art arda çok yanlış şifre girildi; bir dakika bekleyip yeniden dene."
		"bad_name":
			return "Ad 2–20 karakter olmalı."
		"bad_password":
			return "Şifre en az 4 karakter olmalı."
		"bad_login":
			return "Kullanıcı adı yanlış: bu adla bu dünyada oyuncu yok."
		"world_full":
			return "Dünyada boş yer kalmadı (en fazla oyuncu sayısına ulaşıldı)."
		"team_full":
			return "Seçtiğin takım dolu veya yok; \"Yenile\" ile takımlara yeniden bak."
		_:
			return "Bağlantı hatası (%s)." % code


## Lobi hata kodunun açıklaması (ServerLobby.FAIL_*).
static func lobby_error(code: String) -> String:
	match code:
		ServerLobby.FAIL_NOT_HOST:
			return "Bunu yalnızca oyunu kuran yapabilir."
		ServerLobby.FAIL_FULL:
			return "Lobi dolu: bu haritada daha fazla oyuncu olamaz."
		ServerLobby.FAIL_TEAM_FULL:
			return "Bu takım dolu."
		ServerLobby.FAIL_MAP:
			return "Lobideki oyuncular bu haritaya ya da düzene sığmıyor."
		ServerLobby.FAIL_NO_BOTS:
			return "Yapay zekâ oyuncu yalnızca test araçları açıkken eklenir."
		ServerLobby.FAIL_EMPTY:
			return "Oyunu kuran lobide değil."
		_:
			return "Lobi işlemi yapılamadı (%s)." % code


## Birimin karşılanmamış şartları (bina seviyeleri + unvan), "" = kilit yok.
static func unit_lock_text(db: GameDb, s: GameStateData, unit_id: String) -> String:
	var parts: PackedStringArray = []
	var unmet := Training.unmet_requirements(db, s, unit_id)
	if not unmet.is_empty():
		parts.append(requirements_text(db, unmet))
	var title := Training.missing_title(db, s, unit_id)
	if not title.is_empty():
		parts.append("%s unvanı" % Titles.title_name(db, title))
	return ", ".join(parts)


static func requirements_text(db: GameDb, requirements: Dictionary[String, int]) -> String:
	var parts: PackedStringArray = []
	for building_id: String in requirements:
		parts.append("%s %d" % [db.buildings[building_id].name, requirements[building_id]])
	return ", ".join(parts)


## Kelimeye bulunma hâli eki ekler (ünlü uyumu ve sertleşmeyle): "Kışla" → "Kışlada",
## "Merkez Konak" → "Merkez Konakta", "Depo" → "Depoda", "Sur" → "Surda", "Pazar" → "Pazarda".
## Sınır: isim tamlamalarındaki "n" kaynaştırmasını bilemez ("Tahıl Ambarı" → "Tahıl Ambarıda" olur,
## doğrusu "Ambarında"); böyle adlar için kullanılmamalı.
static func with_locative(word: String) -> String:
	const BACK_VOWELS := "aıouAIOU"
	const FRONT_VOWELS := "eiöüEİÖÜ"
	const HARD_CONSONANTS := "fstkçşhpFSTKÇŞHP"
	var back := true
	for i in range(word.length() - 1, -1, -1):
		var c := word[i]
		if BACK_VOWELS.contains(c):
			back = true
			break
		if FRONT_VOWELS.contains(c):
			back = false
			break
	var last := word.right(1)
	var consonant := "t" if HARD_CONSONANTS.contains(last) else "d"
	return word + consonant + ("a" if back else "e")


## Koordinat, prototipteki gibi: (x|−y)
static func coord(x: int, y: int) -> String:
	return "(%d|%d)" % [x, -y]


## Tamlayan eki: "Karaca Beyliği" → "Karaca Beyliği'nin" (özel ad; son ünlüye göre ek, ünlüden sonra "n").
static func with_genitive(name: String) -> String:
	if name.is_empty():
		return name
	var vowels := "aıoueiöüAIOUEİÖÜ"
	var last_vowel := ""
	for i in range(name.length() - 1, -1, -1):
		if vowels.contains(name[i]):
			last_vowel = name[i].to_lower()
			break
	var suffix := "in"
	match last_vowel:
		"a", "ı", "A", "I":
			suffix = "ın"
		"o", "u", "O", "U":
			suffix = "un"
		"ö", "ü", "Ö", "Ü":
			suffix = "ün"
	var ends_with_vowel := vowels.contains(name[name.length() - 1])
	return "%s'%s%s" % [name, "n" if ends_with_vowel else "", suffix]


## Harita yerinin adı: "Eşkıya Obası", "Demir Vahası", rakipte beyliğin adı ("Karaca Beyliği").
## İlhaklı vahanın / damarın getirisi: "+%25 Kereste" veya "saatte 100 altın" (hız dahil).
static func oasis_gain_text(db: GameDb, site: MapSite, speed: float) -> String:
	if Gold.is_vein(site):
		return "saatte %s altın" % decimal(db.gold.vein_income_per_hour * speed)
	return "+%%%d %s" % [roundi(db.world.oases.production_bonus * 100), db.resources[site.resource].name]


static func site_name(db: GameDb, site: MapSite) -> String:
	if site == null:
		return "Boş arazi"
	if site.is_rival() and not site.name.is_empty():
		return site.name
	return _site_name(db, site.kind, site.resource)


## Rapordaki yerin adı (yer sonradan değişmiş olsa da rapordaki bilgiden).
static func report_site_name(db: GameDb, report: Dictionary) -> String:
	if report.get("intercept", false):
		return "Eşkıya baskın birliği"
	if not str(report.get("site_name", "")).is_empty():
		return str(report["site_name"])
	return _site_name(db, str(report.get("site_kind", "")), str(report.get("site_resource", "")))


## Rakibin türü medeniyetine göre: "beylik" / "Roma şehri" / "Viking yurdu" (`capital` büyük harfle başlar).
static func rival_kind(db: GameDb, civ: String, capital: bool = false) -> String:
	var text := Civilizations.rival_kind(db, civ)
	return text[0].to_upper() + text.substr(1) if capital else text


static func _site_name(db: GameDb, kind: String, resource: String) -> String:
	match kind:
		MapSite.KIND_CAMP:
			return "Eşkıya Obası"
		MapSite.KIND_OASIS:
			if resource == Gold.ID:
				return "Altın Damarı"
			return "%s Vahası" % (db.resources[resource].name if db.resources.has(resource) else "")
		MapSite.KIND_RIVAL:
			return "Rakip"
		_:
			return "Bilinmeyen yer"


## Rapor başlığı: "Keşif: Eşkıya Obası (3|-2)", "Eşkıya baskını: köyün"
static func report_title(db: GameDb, report: Dictionary) -> String:
	if report.get("kind") == Expeditions.REPORT_DEFENSE:
		var place := "köyün"
		if report.has("team_owner_name"):   # Raporlar › Takım: takım arkadaşının kendi raporu
			place = "%s, %s köyü" % [report["team_owner_name"], report.get("village_name", "")]
		elif report.get("support_copy", false):
			place = "desteğin, %s köyünde" % report.get("village_name", "")
		elif report.get("ally_copy", false):
			place = "takım arkadaşın %s, %s köyü" % [report.get("host_name", ""), report.get("village_name", "")]
		if str(report.get("site_kind", "")) == MapSite.KIND_CAMP:
			return "Eşkıya baskını %s: %s" % [coord(int(report.get("x", 0)), int(report.get("y", 0))), place]
		if report.get("camp_defense", false):
			return "%s saldırısı: ortak saldırı kampı %s" % [report.get("site_name", ""),
					coord(int(report.get("x", 0)), int(report.get("y", 0)))]
		if report.has("joint"):
			return "Ortak saldırı (%s): %s" % [report.get("site_name", ""), place]
		if report.get("scout", false):
			return "%s keşfi: %s" % [report.get("site_name", ""), place]
		if not str(report.get("site_name", "")).is_empty():
			return "%s saldırısı: %s" % [report["site_name"], place]
		return "Eşkıya baskını: %s" % place
	if report.get("kind") == Expeditions.REPORT_ADVENTURE:
		return "Macera %s" % coord(int(report.get("x", 0)), int(report.get("y", 0)))
	if report.get("kind") == Expeditions.REPORT_REBELLION:
		return "İsyan: %s %s" % [report_site_name(db, report), coord(int(report.get("x", 0)), int(report.get("y", 0)))]
	if report.get("intercept", false):
		return "Yolda çarpışma: %s %s" % [report_site_name(db, report), coord(int(report.get("x", 0)), int(report.get("y", 0)))]
	var prefix := "Keşif" if report.get("kind") == Expeditions.REPORT_SCOUT else "Yağma"
	if report.has("joint") and str(report.get("site_kind", "")) != JointAttacks.SITE_KIND_CAMP:
		prefix = "Ortak saldırı"
	if report.get("kind") == Expeditions.REPORT_SCOUT and not report.get("win", true):
		prefix = "Keşif başarısız"
	return "%s: %s %s" % [prefix, report_site_name(db, report), coord(int(report.get("x", 0)), int(report.get("y", 0)))]


## Savaş gücü dökümünün bir satırının adı (BattlePower; raporda "power"). `attacking`: saldıran tarafın satırı mı.
static func power_line_label(db: GameDb, line: Dictionary, attacking: bool) -> String:
	var civ := str(line.get("civ", ""))
	match str(line.get("key", "")):
		BattlePower.UNITS:
			var share := float(line.get("share", 0.0))
			if not attacking and share > 0.005:
				return "Askerler (saldıranın atlı payı %%%d)" % roundi(share * 100.0)
			return "Askerler"
		BattlePower.EQUIPMENT:
			return "Donanım (%s)" % (db.buildings["silahhane"].name if db.buildings.has("silahhane") else "Silahhane")
		BattlePower.TREE:
			return "Medrese: köy savunması" if line.has("value") and not attacking else "Medrese araştırmaları"
		BattlePower.BLESSING:
			return "%s güçlendirmesi" % (db.building_name_for(civ, "cami") if db.buildings.has("cami") else "İbadethane")
		BattlePower.RULER:
			var names: PackedStringArray = []
			for ruler_id: Variant in line.get("ids", []):
				names.append(Rulers.name_of(db, str(ruler_id)))
			var who := ", ".join(names) if not names.is_empty() else "hükümdar"
			return "Hükümdar: %s%s" % [who, " (surlu hedefe)" if line.get("walled", false) else ""]
		BattlePower.CIV:
			return "Medeniyet: %s" % db.civilizations.names.get(civ, civ)
		BattlePower.HERO_BONUS:
			return "Kahraman: %s puanı" % ("saldırı" if attacking else "savunma")
		BattlePower.HERO:
			return "Kahramanın %s" % ("saldırısı" if attacking else "savunması")
		BattlePower.BASE:
			return "Köyün kendi savunması"
		BattlePower.BUILDING:
			var building_id := str(line.get("id", ""))
			var building_name := db.building_name_for(civ, building_id) if db.buildings.has(building_id) else building_id
			return "%s seviye %d" % [building_name, int(line.get("level", 0))]
		BattlePower.CIV_WALL:
			return "Medeniyet: güçlü sur (%s)" % db.civilizations.names.get(civ, civ)
		BattlePower.RIVAL_WALL:
			return "Rakibin suru (seviye %d)" % int(line.get("level", 0))
	return "Diğer"


## Savaş gücünün dökümü (ipucu; BattlePower tarafı): başlık, kalemler (ad, oran, katkı), toplam, kısa açıklama.
static func power_tooltip(db: GameDb, side: Dictionary, attacking: bool) -> String:
	var muted := "#8A8F98"
	var green := "#2E8B57"
	var red := "#C0392B"
	var rows := PackedStringArray()
	var first := true
	for line: Dictionary in side.get("lines", []):
		var name := power_line_label(db, line, attacking)
		var share := ""
		if line.has("value") and float(line["value"]) != 0.0:
			share = " [color=%s](%s%%%s)[/color]" % [muted, "+" if float(line["value"]) > 0.0 else "−",
					decimal(absf(float(line["value"])) * 100.0)]
		var amount := roundi(float(line["gain"]))
		var value := number(amount)
		if not first:
			value = "[color=%s]%s%s[/color]" % [green if amount >= 0 else red, "+" if amount >= 0 else "−", number(absi(amount))]
		first = false
		rows.append("[cell]%s%s[/cell][cell padding=18,0,0,0][right]%s[/right][/cell]" % [name, share, value])
	var lines := PackedStringArray()
	lines.append("[b]%s gücü[/b]" % ("Saldırı" if attacking else "Savunma"))
	lines.append("[table=2]%s[cell][b]Toplam[/b][/cell][cell padding=18,0,0,0][right][b]%s[/b][/right][/cell][/table]" \
			% ["".join(rows), number(roundi(float(side.get("total", 0.0))))])
	lines.append(("[color=%s]Saldırı gücü savunmadan büyükse saldıran kazanır. Oranlı bonuslar kendi tarafının ara "
			+ "toplamına uygulanır%s.[/color]") % [muted, "" if attacking
			else "; askerlerin savunması saldıranın atlı payına göre piyade ve atlı savunmasının karışımıdır"])
	return "\n".join(lines)


## Ortak saldırı komutlarının hata metni (JointAttacks.FAIL_*).
static func joint_failure(code: String) -> String:
	match code:
		JointAttacks.FAIL_NO_TEAM:
			return "Ortak saldırı yalnızca takım arkadaşlarıyla yapılır"
		JointAttacks.FAIL_TARGET:
			return "Ortak saldırının hedefi rakip bir oyuncunun köyü olmalı"
		JointAttacks.FAIL_CAMP:
			return "Kamp bu kareye kurulamaz (dolu, göl ya da hedefe çok yakın)"
		JointAttacks.FAIL_ALREADY_OPEN:
			return "Zaten açık bir ortak saldırın var"
		JointAttacks.FAIL_NOT_FOUND:
			return "Bu ortak saldırı artık yok"
		JointAttacks.FAIL_NOT_OWNER:
			return "Bunu yalnızca ortak saldırıyı açan yapabilir"
		JointAttacks.FAIL_NOT_GATHERING:
			return "Ordu çoktan yola çıktı"
		JointAttacks.FAIL_EMPTY:
			return "Kampta henüz asker yok"
		JointAttacks.FAIL_UNIT:
			return "Göçmen ortak saldırıya katılamaz"
		JointAttacks.FAIL_NO_GROUP:
			return "Kampta birliğin yok"
		Pvp.FAIL_PROTECTED:
			return "Bu oyuncu başlangıç korumasında"
		Pvp.FAIL_CAPITAL:
			return "Hedef başkent: Reis başkenti fethedemez"
		Pause.FAIL_PAUSED:
			return "Oyun durduruldu"
	return "Olmadı (%s)" % code


## Expeditions.FAIL_* kodunun açıklaması.
static func send_failure(code: String) -> String:
	match code:
		JointAttacks.FAIL_NOT_FOUND, JointAttacks.FAIL_NO_TEAM, JointAttacks.FAIL_UNIT:
			return joint_failure(code)
		Expeditions.FAIL_INVALID_TARGET:
			return "Bu kareye sefer gönderilemez"
		Expeditions.FAIL_VASSAL:
			return "Bu rakip sana tabi; saldırılamaz."
		Expeditions.FAIL_ANNEXED:
			return "Bu vaha zaten köyüne bağlı"
		Expeditions.FAIL_NO_TROOPS:
			return "Göndermek için birlik seç"
		Expeditions.FAIL_NOT_ENOUGH:
			return "Köyde o kadar birlik yok"
		Expeditions.FAIL_SCOUT_ONLY:
			return "Keşfe yalnızca keşifçi birlikler gidebilir"
		Expeditions.FAIL_HERO_UNAVAILABLE:
			return "Kahraman köyde değil (seferde, ölü veya diriltiliyor)"
		Expeditions.FAIL_HERO_ONLY:
			return "Maceraya yalnızca kahraman gidebilir"
		Expeditions.FAIL_NOT_OWN_VILLAGE:
			return "Takviye başka bir kendi köyüne gönderilir"
		Expeditions.FAIL_SETTLER_ONLY:
			return "Köy kurmaya yalnızca bir Göçmen gider"
		Expeditions.FAIL_RULER_UNAVAILABLE:
			return "Hükümdar başkentte değil (seferde ya da düşmüş)"
		Expeditions.FAIL_RULER_ARMY:
			return "Hükümdar yalnızca başkentten çıkan, askerli yağma seferine katılır"
		Villages.FAIL_TILE_OCCUPIED:
			return "Bu kareye köy kurulamaz (dolu veya göl)"
		Villages.FAIL_NO_SLOT:
			return "Köy hakkın dolu (yeni unvanla artar)"
		Pvp.FAIL_PROTECTED:
			return "Bu oyuncu başlangıç korumasında: yalnızca keşif gönderilebilir"
		Pvp.FAIL_CAPITAL:
			return "Başkent fethedilemez: Reis'i bu saldırıdan çıkar"
		Pvp.FAIL_ALLIED:
			return "Bu oyuncu takım arkadaşın: ona yalnızca destek gönderilebilir"
		Support.FAIL_NOT_ALLY:
			return "Destek yalnızca takım arkadaşlarının köylerine gönderilir"
		Support.FAIL_UNIT:
			return "Kahraman, Göçmen ve Reis destek olarak gönderilemez"
		_:
			return "Sefer gönderilemedi"


## "[KIZ]" gibi takım kısaltması (takımı yoksa boş).
static func alliance_tag(s: GameStateData, player_id: int) -> String:
	var alliance := Alliances.of(s, player_id)
	return "[%s]" % alliance.tag if alliance != null else ""


## World.FAIL_* (ilhak) kodunun açıklaması.
static func annex_failure(db: GameDb, s: GameStateData, code: String) -> String:
	match code:
		World.FAIL_NOT_OASIS:
			return "Yalnızca vahalar ilhak edilebilir"
		World.FAIL_ALREADY_ANNEXED:
			return "Bu vaha zaten ilhak edildi"
		World.FAIL_DEFENDED:
			return "Vahada hâlâ hayvanlar var"
		World.FAIL_NOT_ANNEXED:
			return "Bu vaha senin köylerine bağlı değil"
		World.FAIL_NO_SLOT:
			for b in db.buildings_with_effect("annex_levels_per_slot"):
				return "İlhak hakların dolu (%d / %d): herhangi bir köyde %s'ın her %d seviyesi bir hak" % [
						World.annexed_count(s), World.annex_slots(db, s), b.name, int(b.effects["annex_levels_per_slot"])]
			return "İlhak hakkın yok"
		_:
			return "İlhak edilemedi"


## Geçen süreyi yazar: "az önce", "12 dk önce", "3 sa önce", "2 gün önce".
static func ago(t: float, now: float) -> String:
	var minutes := roundi((now - t) / 60.0)
	if minutes < 1:
		return "az önce"
	if minutes < 60:
		return "%d dk önce" % minutes
	var hours := roundi(minutes / 60.0)
	if hours < 48:
		return "%d sa önce" % hours
	return "%d gün önce" % roundi(hours / 24.0)


## Birlik listesi: "12 Eşkıya, 3 Eşkıya Okçusu" (boşsa "yok").
## "Kereste 300, Kil 200" gibi kaynak listesi (sıfırlar atlanır).
static func resources_text(db: GameDb, amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for res_id in db.resource_ids:
		if int(amounts.get(res_id, 0)) > 0:
			parts.append("%s %s" % [db.resources[res_id].name, number(int(amounts[res_id]))])
	return ", ".join(parts) if not parts.is_empty() else "boş"


## Turlu savaşın ipucu (sağ panel, harita): tur, saldıranlar ve kalan askerleri, savunanın kaybı, son tur.
static func battle_tooltip(db: GameDb, s: GameStateData, b: Battle) -> String:
	var lines := PackedStringArray()
	var village := s.any_village_by_id(b.village_id)
	var defender := s.player_by_id(b.defender)
	lines.append("Savaş: %s köyü (%s) · tur %d / %d" % [village.name if village != null else "?",
			Pvp.display_name(defender) if defender != null else "?", b.done, b.rounds])
	for g in b.groups:
		var owner := s.player_by_id(int(g["owner"]))
		var state := str(g["state"])
		var note := " · çekildi" if state == Battle.STATE_RETREATED else (" · yenildi" if state == Battle.STATE_BEATEN else "")
		var troops: Dictionary = g.get("troops", {})
		lines.append("Saldıran: %s%s%s" % [Pvp.display_name(owner) if owner != null else "?",
				" (%s)" % troops_text(db, troops) if not troops.is_empty() else "", note])
	if not b.defender_lost.is_empty():
		lines.append("Savunanın kaybı: %s" % troops_text(db, b.defender_lost))
	if not b.log.is_empty():
		var last: Dictionary = b.log[b.log.size() - 1]
		lines.append("Son tur: saldırı %s / savunma %s · %s kazandı" % [number(int(last["attack"])),
				number(int(last["defense"])), "saldıran" if bool(last["attacker_won"]) else "savunan"])
	lines.append("Savaş sürerken gelen saldırı ve savunma destekleri sonraki turdan itibaren katılır.")
	return "\n".join(lines)


static func troops_text(db: GameDb, troops: Dictionary) -> String:
	var parts: PackedStringArray = []
	for unit_id: Variant in troops:
		var n := int(troops[unit_id])
		if n > 0 and db.units.has(str(unit_id)):
			parts.append("%d %s" % [n, db.units[str(unit_id)].name])
	return ", ".join(parts) if not parts.is_empty() else "yok"


## Sefer türünün adı.
static func move_type_name(type: String) -> String:
	match type:
		Expedition.TYPE_ATTACK:
			return "Yağma"
		Expedition.TYPE_SCOUT:
			return "Keşif"
		Expedition.TYPE_RETURN:
			return "Dönüş"
		Expedition.TYPE_ADVENTURE:
			return "Macera"
		Expedition.TYPE_REINFORCE:
			return "Takviye"
		Expedition.TYPE_SETTLE:
			return "Göç"
		Expedition.TYPE_SUPPORT:
			return "Destek"
		Expedition.TYPE_CARAVAN:
			return "Kervan"
		Expedition.TYPE_JOIN:
			return "Ortak saldırı"
		_:
			return "Sefer"


## Türkçe büyük harf: "i" → "İ", "ı" → "I" (String.to_upper Türkçe i'yi bilmez: "Keşif" → "KEŞIF").
static func upper_tr(text: String) -> String:
	return text.replace("i", "İ").replace("ı", "I").to_upper()


## Market.FAIL_* kodunun açıklaması.
static func trade_failure(db: GameDb, code: String, give: String) -> String:
	match code:
		Market.FAIL_NO_MARKET:
			return "Takas için önce Pazar inşa et"
		Market.FAIL_SAME_RESOURCE:
			return "Farklı iki kaynak seç"
		Market.FAIL_AMOUNT:
			return "Takas edilecek miktarı gir"
		Market.FAIL_NOT_ENOUGH:
			return "Yeterli %s yok" % (db.resources[give].name if db.resources.has(give) else "kaynak")
		Market.FAIL_NOTHING_RECEIVED:
			return "Bu miktara karşılık hiç kaynak gelmez; miktarı artır"
		_:
			return "Takas yapılamadı"


## Ses kimliğinin Türkçe adı (Ayarlar › Sesleri dinle).
static func sound_name(sound_id: String) -> String:
	const NAMES := {"click": "Düğme tıklaması", "select": "Seçim", "page_open": "Sayfa açıldı",
			"page_close": "Sayfa kapandı", "error": "Hata", "confirm": "Onay (sıraya alındı)",
			"build_start": "İnşaat başladı", "build_done": "İnşaat bitti", "unit_trained": "Birlik eğitildi",
			"march": "Sefer yola çıktı", "scout": "Keşif raporu",
			"horn": "Baskın uyarısı (borazan)", "war_drums": "Yaklaşan ordu (davul)", "coins": "Altın / takas",
			"quest_done": "Görev tamamlandı", "fanfare": "Unvan / seviye",
			"select_military": "Askerî bina seçildi (nara)", "select_civic": "Konak / Pazar seçildi",
			"select_worship": "İbadethane seçildi"}
	return str(NAMES.get(sound_id, sound_id))


## Binanın gereksinimleri, her biri bir satır, bağlam köyündeki durumla: "✓ Merkez Konak 4" / "✗ Kışla 1 (şu an 0)".
static func building_requirement_lines(db: GameDb, s: GameStateData, building_id: String) -> PackedStringArray:
	var building := db.buildings[building_id]
	var lines: PackedStringArray = []
	for req_id: String in building.requires:
		var have := s.building_level(req_id)
		var need: int = building.requires[req_id]
		lines.append("%s %s %d%s" % ["✓" if have >= need else "✗", db.buildings[req_id].name, need,
				"" if have >= need else " (şu an %d)" % have])
	for type_id: String in building.requires_fields:
		var have := Construction.highest_field_level(db, s, type_id)
		var need: int = building.requires_fields[type_id]
		lines.append("%s Bir %s %d%s" % ["✓" if have >= need else "✗", db.fields.types[type_id].name, need,
				"" if have >= need else " (en yükseği %d)" % have])
	if not building.requires_title.is_empty():
		var missing := Construction.missing_title(db, s, building_id)
		lines.append("%s %s unvanı" % ["✓" if missing.is_empty() else "✗", Titles.title_name(db, building.requires_title)])
	return lines


## Üst çubuktaki kaynak kutusunun ipucu (BBCode): kaynağın saatlik üretiminin nereden geldiği (Economy.production_breakdown;
## araziler, vahalar, üretim binası, araştırma ağacı, Cami/Templum/Hof, hükümdar, kahraman, haraç), tüketilen kaynakta
## tüketim ve net. Görkem'in isteği, 2026-12-11.
static func production_tooltip(db: GameDb, s: GameStateData, res_id: String) -> String:
	var parts: Array = Economy.production_breakdown(db, s).get(res_id, [])
	var base := 0.0
	var total := 0.0
	for part: Dictionary in parts:
		total += float(part["amount"])
		if part["source"] == Economy.SOURCE_FIELDS:
			base = float(part["amount"])
	var muted := "#8A8F98"
	var green := "#2E8B57"
	var rows := PackedStringArray()
	for part: Dictionary in parts:
		var amount := float(part["amount"])
		var name := _production_source_name(db, s, res_id, part)
		var share := ""
		if part["source"] not in [Economy.SOURCE_FIELDS, Economy.SOURCE_TRIBUTE] and base > 0.0:
			share = " [color=%s](%s%%%s)[/color]" % [muted, "−" if amount < 0.0 else "+", percent(absf(amount) / base)]
		var color := "" if part["source"] == Economy.SOURCE_FIELDS else (green if amount >= 0.0 else "#C0392B")
		var value := rate(amount)
		if not color.is_empty():
			value = "[color=%s]%s[/color]" % [color, value]
		rows.append("[cell]%s%s[/cell][cell padding=18,0,0,0][right]%s[/right][/cell]" % [name, share, value])
	var lines := PackedStringArray()
	lines.append("[b]%s[/b] · saatlik üretim" % db.resources[res_id].name)
	lines.append("[table=2]%s[cell][b]Toplam[/b][/cell][cell padding=18,0,0,0][right][b]%s[/b][/right][/cell][/table]" \
			% ["".join(rows), rate(total)])
	if res_id == db.balance.upkeep_resource:
		var army := Economy.army_upkeep(db, s)
		var upkeep := Economy.upkeep_per_hour(db, s)
		var feed := Livestock.feed_per_hour(db, s)
		var who := "nüfus %d%s%s" % [Economy.population(db, s), ", ordu %s" % decimal(army) if army > 0.0 else "",
				", hayvanlar %s" % decimal(feed) if feed > 0.0 else ""]
		lines.append(("[table=2][cell]Tüketim [color=%s](%s)[/color][/cell][cell padding=18,0,0,0][right][color=#C0392B]%s[/color]" \
				+ "[/right][/cell][cell][b]Net[/b][/cell][cell padding=18,0,0,0][right][b]%s[/b][/right][/cell][/table]") \
				% [muted, who, rate(-upkeep), rate(total - upkeep)])
	if parts.size() == 1:
		lines.append("[color=%s]Vaha, üretim binası, araştırma ağacı veya haraç eklenince burada görünür.[/color]" % muted)
	return "\n".join(lines)


static func _production_source_name(db: GameDb, s: GameStateData, res_id: String, part: Dictionary) -> String:
	match str(part["source"]):
		Economy.SOURCE_FIELDS:
			var type_name := ""
			var count := 0
			for i in s.field_levels.size():
				var type: FieldTypeDef = db.fields.types[db.fields.layout[i]]
				if type.resource == res_id:
					type_name = type.name
					count += 1
			return "Araziler (%d %s)" % [count, type_name]
		Economy.SOURCE_OASES:
			return "İlhaklı vahalar (%d)" % int(part.get("count", 0))
		Economy.SOURCE_BUILDING:
			var id := str(part["id"])
			return "%s · seviye %d" % [db.buildings[id].name, s.building_level(id)]
		Economy.SOURCE_TREE:
			return "Araştırma ağacı"
		Economy.SOURCE_CIV_BUILDING:
			var holy := db.buildings_with_effect("civ_effects")
			return holy[0].name if not holy.is_empty() else "Tapınak"
		Economy.SOURCE_RULER:
			return "Hükümdar%s: %s" % ["lar" if s.rulers.size() > 1 else "",
					", ".join(s.rulers.map(func(id: String) -> String: return Rulers.name_of(db, id)))]
		Economy.SOURCE_HERO:
			return "Kahraman: %s" % s.hero_name
		Economy.SOURCE_TRIBUTE:
			return "Haraç (%d tabi rakip)" % Rivals.vassal_count(s)
		Economy.SOURCE_SEASON:
			return "Mevsim: %s" % Seasons.current(db, s)["name"]
		Economy.SOURCE_HERD:
			return "Sürü (%s)" % herd_bonus_names(db, s, res_id)
	return str(part["source"])


## Sürünün ipucu (üst çubuk; düz metin): tür başına adet / kapasite ve saatlik doğum, mevsim, faydalar, kış yemi.
static func herd_tooltip(db: GameDb, s: GameStateData) -> String:
	var lines := PackedStringArray(["Sürü · %s" % s.village_name])
	for animal in db.livestock.ids:
		var home := Livestock.housing(db, animal)
		var cap := Livestock.capacity(db, s, animal)
		if cap <= 0 and Livestock.count(s, animal) <= 0:
			lines.append("  %s: yok (%s kurunca yetişir)" % [db.livestock.name_of(animal), db.buildings[home].name])
			continue
		lines.append("  %s: %s / %s · %s" % [db.livestock.name_of(animal), number(Livestock.count(s, animal)),
				number(cap), herd_growth_text(db, s, animal)])
	var season := Seasons.current(db, s)
	lines.append("Mevsim: %s (doğum ×%s)" % [season["name"], decimal(Livestock.season_birth_factor(db, s))])
	var cap := Livestock.product_capacity(db, s)
	for id in db.livestock.product_ids:
		var rate := Livestock.product_per_hour(db, s, id)
		lines.append("  %s: %s / %s%s" % [db.livestock.product_name(id), number(Livestock.product(s, id)), number(cap),
				" · saatte +%s" % decimal(rate) if rate > 0.0 else ""])
	lines.append("Hayvanlar saatte %s tahıl yer (koyun yıl boyu, öküz ve at kışın)." % decimal(Livestock.feed_per_hour(db, s)))
	lines.append("Tarla yükseltmesi ve kuşatma öküz, atlılar at ister. Ağıl'da koyun kes: deri (Tabakhane), et (Aşhane).")
	return "\n".join(lines)


## "saatte +1,5" ya da barınak doluysa "dolu" (kapasiteyi aşan doğum kaybolur).
static func herd_growth_text(db: GameDb, s: GameStateData, animal: String) -> String:
	if Livestock.count(s, animal) >= Livestock.capacity(db, s, animal):
		return "dolu"
	return "saatte +%s" % decimal(Livestock.births_per_hour(db, s, animal))


## Üretim bonusu veren hayvanlar ("40 sığır").
static func herd_bonus_names(db: GameDb, s: GameStateData, res_id: String) -> String:
	var parts := PackedStringArray()
	for animal in db.livestock.ids:
		var bonus: Dictionary = db.livestock.animals[animal]["bonus"]
		if not bonus.is_empty() and bonus["type"] == LivestockDef.BONUS_PRODUCTION and bonus["resource"] == res_id:
			parts.append("%s %s" % [number(Livestock.count(s, animal)), db.livestock.name_of(animal).to_lower()])
	return ", ".join(parts)


## Mevsimin etkileri, bildirime eklenecek biçimde (": tahıl −%25, ordular %25 yavaş"; etkisizse "").
static func season_effects_suffix(db: GameDb, season: Dictionary) -> String:
	var parts := PackedStringArray()
	var production: Dictionary = season["production"]
	for res_id: String in production:
		var v := float(production[res_id])
		parts.append("%s %s%%%s" % [db.resources[res_id].name.to_lower(), "+" if v >= 0.0 else "−", percent(absf(v))])
	var travel := float(season["travel_time"])
	if not is_equal_approx(travel, 1.0):
		parts.append("ordular %%%s %s" % [percent(absf(travel - 1.0)), "yavaş" if travel > 1.0 else "hızlı"])
	return (": " + ", ".join(parts)) if not parts.is_empty() else ""


## "Sen yokken neler oldu?" penceresinin bölümleri (AwaySummary.build sonucundan): [{title, lines: [String]}].
static func away_summary_sections(db: GameDb, summary: Dictionary) -> Array[Dictionary]:
	var sections: Array[Dictionary] = []
	var multi := false
	var names := {}
	for e: Dictionary in summary.get("buildings", []) + summary.get("fields", []):
		names[str(e["village_name"])] = true
	multi = names.size() > 1
	var build_lines: Array[String] = []
	for e: Dictionary in summary.get("buildings", []):
		var line := "%s: seviye %d → %d" % [db.buildings[str(e["building"])].name, int(e["from"]), int(e["to"])]
		build_lines.append(("%s · %s" % [e["village_name"], line]) if multi else line)
	for e: Dictionary in summary.get("fields", []):
		var type_def: FieldTypeDef = db.fields.types[str(e["field_type"])]
		var line := "%s: %d alan yükseldi (en yüksek seviye %d)" % [type_def.name, int(e["count"]), int(e["highest"])]
		build_lines.append(("%s · %s" % [e["village_name"], line]) if multi else line)
	for village_name: String in summary.get("new_villages", []):
		build_lines.append("Yeni köy kuruldu: %s" % village_name)
	if int(summary.get("governor_started", 0)) > 0:
		build_lines.append("Vali %d inşaatı kendisi başlattı." % int(summary["governor_started"]))
	if not build_lines.is_empty():
		sections.append({"title": "İNŞAAT", "lines": build_lines})
	var army_lines: Array[String] = []
	var trained: Dictionary = summary.get("trained", {})
	if not trained.is_empty():
		var parts: PackedStringArray = []
		for unit_id: String in trained:
			parts.append("%s %s" % [number(int(trained[unit_id])), db.units[unit_id].name])
		army_lines.append("Eğitilen askerler: " + ", ".join(parts))
	var deserted: Dictionary = summary.get("deserted", {})
	if not deserted.is_empty():
		var lost := 0
		for unit_id: String in deserted:
			lost += int(deserted[unit_id])
		army_lines.append("Açlıktan %s asker köyü terk etti." % number(lost))
	var r: Dictionary = summary.get("reports", {})
	if int(r.get("defense_won", 0)) + int(r.get("defense_lost", 0)) > 0:
		army_lines.append("Köylerine %d saldırı geldi: %d püskürtüldü, %d yağmalandı." % [
				int(r["defense_won"]) + int(r["defense_lost"]), int(r["defense_won"]), int(r["defense_lost"])])
	if int(r.get("attack_won", 0)) + int(r.get("attack_lost", 0)) > 0:
		army_lines.append("Seferler: %d zafer, %d yenilgi." % [int(r["attack_won"]), int(r["attack_lost"])])
	if int(r.get("scouts", 0)) > 0:
		army_lines.append("%d keşif raporu geldi." % int(r["scouts"]))
	if not army_lines.is_empty():
		sections.append({"title": "ORDU VE SEFERLER", "lines": army_lines})
	var research_lines: Array[String] = []
	for e: Dictionary in summary.get("research", []):
		research_lines.append("Donanım: %s seviye %d" % [db.units[str(e["unit"])].name, int(e["level"])])
	for e: Dictionary in summary.get("tree", []):
		research_lines.append("Araştırma ağacı: %s seviye %d" % [db.research_tree.nodes[str(e["node"])].name, int(e["level"])])
	var civ := db.display_civ
	for e: Dictionary in summary.get("blessings", []):
		research_lines.append("Güçlendirme: %s seviye %d" % [blessing_name(civ, str(e["blessing"])), int(e["level"])])
	for ruler_id: String in summary.get("rulers", []):
		research_lines.append("Yeni hükümdar: %s" % str(db.rulers.rulers[ruler_id].get("name", ruler_id)))
	if not research_lines.is_empty():
		sections.append({"title": "ARAŞTIRMA", "lines": research_lines})
	var other_lines: Array[String] = []
	if int(summary.get("title_rank", -1)) >= 0:
		other_lines.append("Yeni unvan: %s" % str(db.titles.titles[int(summary["title_rank"])]["name"]))
	var hero: Dictionary = summary.get("hero", {})
	if not hero.is_empty():
		other_lines.append("Kahramanın seviye %d → %d oldu." % [int(hero["from"]), int(hero["to"])])
	if int(r.get("adventures", 0)) > 0:
		other_lines.append("Kahraman %d maceradan döndü." % int(r["adventures"]))
	if not other_lines.is_empty():
		sections.append({"title": "KAHRAMAN VE YÜKSELİŞ", "lines": other_lines})
	return sections


## Sıralama satırının medeniyeti: oyuncuda medeniyetin adı, rakipte "Roma (Roma şehri)", ittifakta üyelerin
## medeniyetleri ("Osmanlı, Vikingler").
static func standings_row_civ(db: GameDb, s: GameStateData, row: Dictionary) -> String:
	match str(row.get("kind", "")):
		Victory.HOLDER_ALLIANCE:
			var names: PackedStringArray = []
			for member_id: int in row.get("members", []):
				var p := s.player_by_id(member_id)
				if p != null:
					var civ_name := Civilizations.name_of(db, p.civilization)
					if civ_name not in names:
						names.append(civ_name)
			return ", ".join(names)
		Victory.HOLDER_RIVAL:
			var civ := str(row.get("civ", ""))
			return "%s (%s)" % [Civilizations.name_of(db, civ), Civilizations.rival_kind(db, civ)]
	return Civilizations.name_of(db, _row_player_civ(s, row))


## Oyuncu satırının medeniyeti (eski kayıtların tur sonucunda "civ" yok: oyuncunun kendisinden).
static func _row_player_civ(s: GameStateData, row: Dictionary) -> String:
	if row.has("civ"):
		return str(row["civ"])
	var p := s.player_by_id(int(row.get("player_id", 0)))
	return p.civilization if p != null else ""


## Kazananın medeniyet kimliği (amblem için): oyuncu ve rakipte satırın medeniyeti, ittifakta ilk üyeninki.
static func winner_civ(db: GameDb, s: GameStateData, row: Dictionary) -> String:
	if str(row.get("kind", "")) == Victory.HOLDER_ALLIANCE:
		for member_id: int in row.get("members", []):
			var p := s.player_by_id(member_id)
			if p != null:
				return p.civilization
	if str(row.get("kind", "")) == Victory.HOLDER_PLAYER:
		return db.civilizations.valid_or_default(_row_player_civ(s, row))
	return db.civilizations.valid_or_default(str(row.get("civ", "")))


## Tur sonu penceresinin bölümleri (Görkem'in isteği, 2026-12-11; valinin "Sen yokken" penceresi gibi):
## [{title, lines}]. Sonuç (kazanan, yerin, ilk beş), turun özeti (genel bilgiler), senin turun.
static func round_summary_sections(db: GameDb, s: GameStateData) -> Array[Dictionary]:
	var sections: Array[Dictionary] = []
	var rows := s.round_result
	if rows.is_empty():
		return sections
	var winner := Victory.winner_row(s)
	var result_lines: Array[String] = []
	result_lines.append("Kazanan: %s  ·  %s  ·  %s Zafer Puanı" % [str(winner.get("name", "")),
			standings_row_civ(db, s, winner), number(floori(float(winner.get("vp", 0.0))))])
	var own: Array = rows.filter(func(r: Dictionary) -> bool: return Victory.is_own_row(s, r))
	if not own.is_empty():
		result_lines.append("Senin yerin: %d / %d  ·  %s Zafer Puanı" % [Victory.player_rank(rows, "vp", s.player.id),
				rows.size(), number(floori(float(own[0].get("vp", 0.0))))])
	for i in mini(5, rows.size()):
		var row: Dictionary = rows[i]
		result_lines.append("%d. %s  ·  %s  ·  %s ZP" % [i + 1, str(row.get("name", "")), standings_row_civ(db, s, row),
				number(floori(float(row.get("vp", 0.0))))])
	sections.append({"title": "SONUÇ", "lines": result_lines})
	var rivals := {}
	var regions_total := s.regions.size()
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		if site.is_rival():
			var kind := Civilizations.rival_kind(db, site.civ)
			rivals[kind] = int(rivals.get(kind, 0)) + 1
	var rival_parts: PackedStringArray = []
	for kind: String in rivals:
		rival_parts.append("%d %s" % [rivals[kind], kind])
	var info_lines: Array[String] = []
	info_lines.append("Tur süresi: %s oyun günü  ·  hız ×%d" % [decimal(db.victory.round_days), s.speed])
	info_lines.append("Harita: %d × %d  ·  %d bölge" % [s.map_size, s.map_size, regions_total])
	if s.players.size() > 1:
		info_lines.append("Oyuncular: %d" % s.players.size())
	if not rival_parts.is_empty():
		info_lines.append("Rakipler: %s" % ", ".join(rival_parts))
	info_lines.append("Eşkıya baskınları ve rakip saldırıları sona erdi; köylerin gelişmeye devam edebilir, Zafer Puanı donmuş kalır.")
	sections.append({"title": "TURUN ÖZETİ", "lines": info_lines})
	var mine: Array[String] = []
	var player_row: Dictionary = own[0] if not own.is_empty() else {}
	mine.append("Unvan: %s  ·  %d köy  ·  nüfus %s" % [Titles.current(db, s)["name"], s.villages.size(),
			number(Titles.total_population(db, s))])
	mine.append("Bölgeler: %d  ·  saldırı puanı %s  ·  savunma puanı %s" % [int(player_row.get("regions", 0)),
			number(floori(float(player_row.get("attack", 0.0)))), number(floori(float(player_row.get("defense", 0.0))))])
	mine.append("Kahraman: %s, seviye %d  ·  tamamlanan görev: %d / %d" % [s.hero_name, Hero.level(db, s),
			s.quests_claimed.size(), db.quests.size()])
	sections.append({"title": "SENİN TURUN", "lines": mine})
	return sections
