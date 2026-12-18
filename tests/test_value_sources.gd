extends TestCase
## Değer kaynakları (Görkem'in onayı, 2026-12-18): ordu hızı, taşıma, eğitim süresi ve tüketim toplamları kaynak
## satırlarından kurulur; toplamlar eski formüllerle aynı, Genel Bakış ipuçları gerçek kaynakları gösterir.


func _state(civ: String) -> GameStateData:
	var s := new_state()
	s.civilization = civ
	return s


## Değişiklikten önceki formüller (sayılar aynı kalsın kararı): yeni toplamlar bunlarla aynı.
func test_totals_match_previous_formulas() -> void:
	var db := civ_db()
	for civ in ["osmanli", "roma", "viking", "japon"]:
		var s := _state(civ)
		s.building_levels["kisla"] = 7
		s.building_levels["ahir"] = 6
		bless(db, s, 5)
		check_approx(March.march_bonus(db, s), ResearchTree.bonus(db, s, ResearchTree.MARCH_SPEED)
				+ Rulers.bonus(db, s, RulersDef.MARCH_SPEED) + Civilizations.bonus(db, s, "march_speed"), 1e-12, civ)
		check_approx(Combat.carry_factor(db, s), ResearchTree.factor(db, s, ResearchTree.CARRY)
				+ Civilizations.bonus(db, s, "raid_carry"), 1e-12, civ)
		for unit_id in ["mizrakci", "akinci", "gocer"]:
			if not db.units.has(unit_id):
				continue
			var unit := db.units[unit_id]
			var civ_factor := (1.0 - Civilizations.bonus(db, s, "settler_training_time")) \
					* Rulers.reduction(db, s, RulersDef.SETTLER_TRAINING_TIME) if unit.settler else 1.0
			if not (unit.cavalry or unit.settler or unit.conqueror):
				civ_factor *= CivEffects.reduction(CivEffects.village(db, s, CivEffects.INFANTRY_TRAINING)) \
						* (1.0 - Civilizations.bonus(db, s, "infantry_training_time"))
			check_approx(Training.unit_time(db, s, unit_id), unit.train_time_sec * Training.time_factor(db, s, unit_id)
					* civ_factor * ResearchTree.reduction(db, s, ResearchTree.TRAINING_TIME) / s.speed, 1e-6,
					"%s %s eğitim" % [civ, unit_id])
			var stable := 1.0 - 0.03 * 6 if unit.cavalry else 1.0
			check_approx(Economy.unit_upkeep(db, s, unit_id), unit.upkeep * stable
					* ResearchTree.reduction(db, s, ResearchTree.UPKEEP), 1e-12, "%s %s tüketim" % [civ, unit_id])


## Görkem'in onayıyla düzeltilen kayma: Genel Bakış taşıma ipucu medeniyetin bonusunu "Medrese › Heybe" diye
## gösteriyordu (Osmanlı +%15 yağma taşıması, Medrese'de araştırma yokken bile).
func test_carry_tooltip_names_civilization_bonus() -> void:
	var db := civ_db()
	var s := _state("osmanli")
	check_eq(Combat.carry_parts(db, s), [{"key": "civ", "value": 0.15}] as Array[Dictionary])
	check_eq(UiText.value_sources(db, s, Combat.carry_parts(db, s)), "%s +%%15" % Civilizations.name_of(db, "osmanli"))


func test_training_parts_name_every_source() -> void:
	var db := civ_db()
	var s := _state("osmanli")
	s.building_levels["kisla"] = 3
	bless(db, s, 5)
	var keys := Training.time_parts(db, s, "mizrakci").map(func(p: Dictionary) -> String: return p["key"])
	check_eq(keys, ["building", "blessing"], "Kışla seviyesi ve Cami (piyade)")
	var settler := Training.time_parts(db, s, "gocer").map(func(p: Dictionary) -> String: return p["key"])
	check("settler_civ" in settler, "Osmanlı Göçmen indirimi")
	check(not "blessing" in settler, "Cami yalnızca piyadeye")
	check_eq(UiText.value_sources(db, _state("osmanli"), Training.time_parts(db, _state("osmanli"), "mizrakci"), "mizrakci",
			true), "Henüz geliştirme yok")
