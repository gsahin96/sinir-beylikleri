class_name BalanceDef
extends RefCounted
## Genel denge ayarları ve başlangıç durumu. Kaynak: data/balance.json

var start_village_name: String = ""
var start_resources: Dictionary[String, int] = {}
## Başlangıçta 0'dan farklı olan bina seviyeleri (listede olmayanlar 0).
var start_building_levels: Dictionary[String, int] = {}
var start_field_level: int = 0
var speed_options: Array[int] = []
var default_speed: int = 1
## Çevrimiçi oyun kurarken önerilen hız.
var multiplayer_default_speed: int = 1
var cost_rounding: int = 1
## Seviyeye çıkınca eklenen nüfus (1. seviye ilk eleman; Görkem 2026-12-15: zamanla artar). Bkz. population_at.
var population_per_level: Array[int] = [1]
## population_at önbelleği: seviye → toplam nüfus.
var _population_cumulative: Array[int] = [0]
## Nüfusun ve ordunun saatlik tükettiği kaynak (tahıl).
var upkeep_resource: String = ""
## Savaşta kayıp oranı üssü: (zayıf / güçlü) ^ üs.
var combat_loss_exponent: float = 1.5
## Açlıkta her bu kadar birim tahıl açığında bir birlik köyü terk eder.
var starvation_deficit_per_desertion: float = 60.0
## Köy adının en fazla karakter sayısı.
var village_name_max_length: int = 24
## Köy emrinin (AutoTrain) seçilebilen eşikleri: kapasitenin bu oranı ayrılır (0 = eşiksiz).
var auto_train_thresholds: Array[float] = [0.0]
## Ayarlar sayfasında test araçları (hammaddeleri doldur) görünsün mü.
var test_tools: bool = false
## Kuşatma (bkz. Siege): L → L−1 için siege_units_base + siege_units_per_level × L birim; mancınıkla inilemeyecek
## seviyeler (bina → seviye); rakibin yıkık suru her siege_rival_repair_hours oyun saatinde bir seviye onarılır.
var siege_units_base: int = 2
var siege_units_per_level: int = 1
var siege_keep_levels: Dictionary[String, int] = {}
## Başkentte mancınığın inemeyeceği seviyeler (Görkem, 2026-12-16: başkentin Konak'ı 1'de kalır).
var siege_capital_keep_levels: Dictionary[String, int] = {}
var siege_rival_repair_hours: float = 6.0
## Turlu savaş (bkz. Battles; balance.json › battle). battle_rounds: [{max_units, rounds}] (max_units artan).
var battle_base_minutes: float = 8.0
var battle_per_sqrt_minutes: float = 1.5
var battle_max_hours: float = 3.0
var battle_siege_factor: float = 1.5
var battle_rounds: Array[Dictionary] = []
var battle_retreat_loss: float = 0.2
var tick_interval_sec: float = 0.25
var autosave_interval_sec: float = 3.0


static func parse(d: Dictionary, check: DataCheck, resource_ids: Array[String],
		building_ids: Array[String]) -> BalanceDef:
	check.check_keys(d, "", ["start", "game_speed", "cost_rounding", "population_per_level",
			"upkeep_resource", "combat_loss_exponent", "starvation_deficit_per_desertion", "village_name_max_length", "test_tools", "auto_train_thresholds",
			"simulation", "siege", "battle"])
	var def := BalanceDef.new()

	var start := check.get_dict(d, "start", "")
	check.check_keys(start, "start", ["village_name", "resources", "building_levels", "field_level"])
	def.start_village_name = check.get_string(start, "village_name", "start")
	def.start_resources = check.get_amounts(start, "resources", "start", resource_ids)
	def.start_building_levels = check.get_id_int_map(start, "building_levels", "start", building_ids, 0)
	def.start_field_level = check.get_int(start, "field_level", "start", 0)

	var speed := check.get_dict(d, "game_speed", "")
	check.check_keys(speed, "game_speed", ["options", "default", "multiplayer_default"])
	def.speed_options = check.get_int_list(speed, "options", "game_speed", -1, 1)
	if speed.has("options") and def.speed_options.is_empty():
		check.error("game_speed.options", "en az bir hız seçeneği olmalı")
	def.default_speed = check.get_int(speed, "default", "game_speed", 1)
	if speed.has("default") and not def.speed_options.is_empty() and def.default_speed not in def.speed_options:
		check.error("game_speed.default", "%d, seçenekler listesinde değil" % def.default_speed)
	def.multiplayer_default_speed = check.get_int(speed, "multiplayer_default", "game_speed", 1)
	if speed.has("multiplayer_default") and not def.speed_options.is_empty() 			and def.multiplayer_default_speed not in def.speed_options:
		check.error("game_speed.multiplayer_default", "%d, seçenekler listesinde değil" % def.multiplayer_default_speed)

	def.cost_rounding = check.get_int(d, "cost_rounding", "", 1)
	def.population_per_level.clear()
	for v: Variant in check.get_array(d, "population_per_level", "", -1, 1):
		if not (v is float or v is int) or int(v) < 0:
			check.error("population_per_level", "0 ya da daha büyük tam sayılar olmalı: %s" % v)
		def.population_per_level.append(maxi(0, int(v)))
	def.upkeep_resource = check.get_string(d, "upkeep_resource", "")
	if not def.upkeep_resource.is_empty() and def.upkeep_resource not in resource_ids:
		check.error("upkeep_resource", "'%s' tanımlı bir kaynak değil. Geçerli değerler: %s" % [
				def.upkeep_resource, ", ".join(resource_ids)])

	def.combat_loss_exponent = check.get_number(d, "combat_loss_exponent", "", 0.01)
	def.starvation_deficit_per_desertion = check.get_number(d, "starvation_deficit_per_desertion", "", 1.0)
	def.village_name_max_length = check.get_int(d, "village_name_max_length", "", 1)
	if d.has("auto_train_thresholds"):
		def.auto_train_thresholds.clear()
		for value: Variant in (d["auto_train_thresholds"] if d["auto_train_thresholds"] is Array else []):
			if (value is float or value is int) and float(value) >= 0.0 and float(value) < 1.0:
				def.auto_train_thresholds.append(float(value))
			else:
				check.error("auto_train_thresholds", "0 ile 1 arasında oranlar olmalı")
		if def.auto_train_thresholds.is_empty():
			def.auto_train_thresholds.append(0.0)
	def.test_tools = check.get_bool(d, "test_tools", "")
	if d.has("siege"):
		var siege := check.get_dict(d, "siege", "")
		check.check_keys(siege, "siege", ["units_base", "units_per_level", "keep_levels", "capital_keep_levels", "rival_repair_hours"])
		def.siege_units_base = check.get_int(siege, "units_base", "siege", 1)
		def.siege_units_per_level = check.get_int(siege, "units_per_level", "siege", 0)
		def.siege_keep_levels = check.get_id_int_map(siege, "keep_levels", "siege", building_ids, 0) \
				if siege.has("keep_levels") else ({} as Dictionary[String, int])
		def.siege_capital_keep_levels = check.get_id_int_map(siege, "capital_keep_levels", "siege", building_ids, 0) \
				if siege.has("capital_keep_levels") else ({} as Dictionary[String, int])
		def.siege_rival_repair_hours = check.get_number(siege, "rival_repair_hours", "siege", 0.01)
	if d.has("battle"):
		var battle := check.get_dict(d, "battle", "")
		check.check_keys(battle, "battle", ["base_minutes", "per_sqrt_minutes", "max_hours", "siege_factor", "rounds",
				"retreat_loss"])
		def.battle_base_minutes = check.get_number(battle, "base_minutes", "battle", 0.0)
		def.battle_per_sqrt_minutes = check.get_number(battle, "per_sqrt_minutes", "battle", 0.0)
		def.battle_max_hours = check.get_number(battle, "max_hours", "battle", 0.01)
		def.battle_siege_factor = check.get_number(battle, "siege_factor", "battle", 1.0)
		def.battle_retreat_loss = check.get_number(battle, "retreat_loss", "battle", 0.0, 1.0)
		var last := -1
		for row: Variant in check.get_array(battle, "rounds", "battle", -1, 1):
			var r: Dictionary = row if row is Dictionary else {}
			var max_units := int(r.get("max_units", 0))
			var rounds := int(r.get("rounds", 0))
			if max_units <= last or rounds < 1:
				check.error("battle.rounds", "max_units artan, rounds en az 1 olmalı")
			last = max_units
			def.battle_rounds.append({"max_units": max_units, "rounds": maxi(1, rounds)})

	var sim := check.get_dict(d, "simulation", "")
	check.check_keys(sim, "simulation", ["tick_interval_sec", "autosave_interval_sec"])
	def.tick_interval_sec = check.get_number(sim, "tick_interval_sec", "simulation", 0.01)
	def.autosave_interval_sec = check.get_number(sim, "autosave_interval_sec", "simulation", 0.5)
	return def


## Seviyeye (`level`) çıkınca eklenen nüfus (1. seviye için ilk eleman; listeden yüksekte son eleman).
func population_gain(level: int) -> int:
	if level <= 0 or population_per_level.is_empty():
		return 0
	return population_per_level[mini(level, population_per_level.size()) - 1]


## `level` seviyedeki alan ya da binanın toplam nüfusu (1..level kazançlarının toplamı).
func population_at(level: int) -> int:
	if level <= 0:
		return 0
	while _population_cumulative.size() <= level:
		var next := _population_cumulative.size()
		_population_cumulative.append(_population_cumulative[next - 1] + population_gain(next))
	return _population_cumulative[level]
