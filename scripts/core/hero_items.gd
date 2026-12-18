class_name HeroItems
extends RefCounted
## Kahramanın eşyaları (docs/TASARIM_ENVANTER.md). Saf fonksiyonlar; bağlam oyuncusu üzerinde çalışır.
## Kurallar data/hero.json › items:
##   Sağ dönülen macerada find_chance olasılıkla bir eşya: yuva rastgele, derece maceranın uzaklığına göre
##   (tier_by_distance). Rastgelelik oyuncunun eşya üretecinden (s.hero_item_rng): macera sonuçlarını değiştirmez.
##   Çanta bag_size; doluyken bulunan eşya kaybolur. Her yuvaya bir eşya takılır; takma/çıkarma kahraman seferde
##   değilken (ölüyken de olur). Takılı eşya ölümde kaybolmaz. Çantadaki eşya bozdurulunca derecenin `sell`'i kadar
##   her kaynaktan bağlam köyüne.
## Birleştirme (Görkem'in isteği, 2026-12-08; 2026-12-15'ten beri el ile, combine): çantadaki aynı (artısız) eşyadan
## merge_count tanesi bir üst dereceden aynı yuvanın eşyasına birleştirilir; merge_burn[derece] olasılıkla yanar ve
## hepsi yok olur. Otomatik birleşme (merge) artık çağrılmaz.
## Etkiler: attack_pct/defense_pct (kahramanın kendi değerinin yüzdesi) ve attack/defense (düz; Hero.attack/
## defense), speed (Hero.speed), adventure_damage (Adventures, can kaybı ×
## (1 − değer)), regen (Hero.regenerate, × (1 + değer)).
## + basma (Görkem'in isteği, 2026-12-15; hero.json › items.upgrade): artılı eşyanın kimliği "<kimlik>+N" (N 1..en
## yüksek artı; +0 düz kimlik). Her artı bütün etkileri temel değerin bonus_per_plus kadarı artırır. Parşömenler
## oyuncuda derece başına sayaç (s.hero_scrolls[derece]; 2026-12-15'ten beri dereceli, çantada derece başına bir yığın
## = bir eşya yeri); maceradan sağ dönüşte scroll_chance olasılıkla bulunur (derece uzaklığa göre). Basma (upgrade) bir
## parşömen harcar; başarı olasılığı success[N], başarısızlıkta eşya yanar. Artılı eşyalar birleşmez (merge yalnızca
## düz kimlikleri sayar).

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
## Kahraman seferde: eşya değişmez.
const FAIL_AWAY := "away"
const FAIL_BAG_FULL := "bag_full"
const FAIL_EMPTY_SLOT := "empty_slot"
const FAIL_NO_SCROLL := "no_scroll"
const FAIL_NOT_ENOUGH := "not_enough"
const FAIL_MAX_PLUS := "max_plus"
const PLUS_SEP := "+"


## Takılı eşyaların bu etkideki toplamı.
static func bonus(db: GameDb, s: GameStateData, effect: String) -> float:
	var total := 0.0
	for slot: String in s.hero_equipped:
		total += float(effects(db, s.hero_equipped[slot]).get(effect, 0.0))
	return total


## Eşyanın verideki tanımı (artısı ne olursa olsun; geçersizse {}).
static func item(db: GameDb, item_id: String) -> Dictionary:
	return db.hero.items.items.get(base_id(item_id), {}) if plus_valid(db, item_id) else {}


## "pala+3" → "pala".
static func base_id(item_id: String) -> String:
	var at := item_id.find(PLUS_SEP)
	return item_id if at < 0 else item_id.substr(0, at)


## "pala+3" → 3; artısız 0; bozuksa −1.
static func plus_of(item_id: String) -> int:
	var at := item_id.find(PLUS_SEP)
	if at < 0:
		return 0
	var digits := item_id.substr(at + 1)
	return int(digits) if digits.is_valid_int() and str(int(digits)) == digits and int(digits) > 0 else -1


## Artının biçimi ve sınırı doğru mu (eşyanın kendisi ayrıca item ile denetlenir).
static func plus_valid(db: GameDb, item_id: String) -> bool:
	var plus := plus_of(item_id)
	return plus >= 0 and plus <= db.hero.items.max_plus()


## Temel kimlik ve artıdan kimlik (+0 düz kimlik).
static func with_plus(item_id: String, plus: int) -> String:
	var base := base_id(item_id)
	return base if plus <= 0 else "%s%s%d" % [base, PLUS_SEP, plus]


## Eşyanın artısıyla birlikte etkileri.
static func effects(db: GameDb, item_id: String) -> Dictionary[String, float]:
	var result: Dictionary[String, float] = {}
	var it := item(db, item_id)
	if it.is_empty():
		return result
	var factor := 1.0 + plus_of(item_id) * db.hero.items.bonus_per_plus
	var base: Dictionary = it["effects"]
	for key: String in base:
		result[key] = float(base[key]) * factor
	return result


## Yuvadaki takılı eşyanın kimliği ("" = boş).
static func equipped(s: GameStateData, slot: String) -> String:
	return s.hero_equipped.get(slot, "")


static func bag_full(db: GameDb, s: GameStateData) -> bool:
	return bag_used(s) >= db.hero.items.bag_size


## Çantada dolu yer: eşyalar + parşömen yığınları (derece başına bir) + yemek yığınları (tür başına bir; Workshop)
## + canlandırma parşömeni yığını (varsa bir).
static func bag_used(s: GameStateData) -> int:
	return s.hero_items.size() + scroll_stacks(s) + Workshop.food_stacks(s) + (1 if s.hero_revives > 0 else 0) \
			+ (1 if s.hero_resets > 0 else 0)


# --- Canlandırma parşömeni (Görkem, 2026-12-16; hero.json › items.revive) ---

## Oyunda canlandırma parşömeni var mı (veride tanımlı).
static func revive_enabled(db: GameDb) -> bool:
	return not db.hero.items.revive_name.is_empty()


## Parşömen ekler/çıkarır (eksiye inmez).
static func add_revives(s: GameStateData, n: int) -> void:
	s.hero_revives = maxi(0, s.hero_revives + n)


## Bir canlandırma parşömeni çantaya sığar mı (yığını varsa her zaman).
static func revive_fits(db: GameDb, s: GameStateData) -> bool:
	return s.hero_revives > 0 or not bag_full(db, s)


## Maceradan sağ dönüşte canlandırma parşömeni bulma (oyuncunun eşya üretecinden). Dönen: {} ya da {"kept": bool}.
static func roll_revive(db: GameDb, s: GameStateData) -> Dictionary:
	var chance := db.hero.items.revive_find_chance
	if not revive_enabled(db) or chance <= 0.0:
		return {}
	var rng := SeededRandom.new(s.hero_item_rng)
	var found := rng.next_float() < chance
	s.hero_item_rng = rng.state()
	if not found:
		return {}
	var kept := revive_fits(db, s)
	if kept:
		add_revives(s, 1)
	return {"kept": kept}


# --- Puan sıfırlama parşömeni (Görkem, 2026-12-18; hero.json › items.reset; canlandırmanın kalıbı) ---

static func reset_enabled(db: GameDb) -> bool:
	return not db.hero.items.reset_name.is_empty()


static func add_resets(s: GameStateData, n: int) -> void:
	s.hero_resets = maxi(0, s.hero_resets + n)


static func reset_fits(db: GameDb, s: GameStateData) -> bool:
	return s.hero_resets > 0 or not bag_full(db, s)


## Maceradan sağ dönüşte sıfırlama parşömeni bulma (canlandırmadan sonra, aynı üreteçten). Dönen: {} ya da {"kept"}.
static func roll_reset(db: GameDb, s: GameStateData) -> Dictionary:
	var chance := db.hero.items.reset_find_chance
	if not reset_enabled(db) or chance <= 0.0:
		return {}
	var rng := SeededRandom.new(s.hero_item_rng)
	var found := rng.next_float() < chance
	s.hero_item_rng = rng.state()
	if not found:
		return {}
	var kept := reset_fits(db, s)
	if kept:
		add_resets(s, 1)
	return {"kept": kept}


## `tier` dereceli parşömen sayısı.
static func scroll_count(s: GameStateData, tier: int) -> int:
	return s.hero_scrolls[tier] if tier >= 0 and tier < s.hero_scrolls.size() else 0


static func total_scrolls(s: GameStateData) -> int:
	var n := 0
	for c in s.hero_scrolls:
		n += c
	return n


## Çantadaki parşömen yığını sayısı.
static func scroll_stacks(s: GameStateData) -> int:
	var n := 0
	for c in s.hero_scrolls:
		if c > 0:
			n += 1
	return n


## Parşömen ekler/çıkarır (sayaç büyür; eksiye inmez).
static func add_scrolls(s: GameStateData, tier: int, n: int) -> void:
	if tier < 0:
		return
	while s.hero_scrolls.size() <= tier:
		s.hero_scrolls.append(0)
	s.hero_scrolls[tier] = maxi(0, s.hero_scrolls[tier] + n)


## Bu dereceden bir parşömen çantaya sığar mı (yığını varsa her zaman).
static func scroll_fits(db: GameDb, s: GameStateData, tier: int) -> bool:
	return scroll_count(s, tier) > 0 or not bag_full(db, s)


## Çantadaki parşömen yığınlarının dereceleri (artan).
static func scroll_tiers_owned(s: GameStateData) -> Array[int]:
	var result: Array[int] = []
	for tier in s.hero_scrolls.size():
		if s.hero_scrolls[tier] > 0:
			result.append(tier)
	return result


## Çantadaki `index`. eşyayı yuvasına takar; yuvada eşya varsa o çantada aynı yere geçer.
static func equip(db: GameDb, s: GameStateData, index: int) -> String:
	if index < 0 or index >= s.hero_items.size() or item(db, s.hero_items[index]).is_empty():
		return FAIL_INVALID
	if Hero.is_away(s):
		return FAIL_AWAY
	var item_id := s.hero_items[index]
	var slot: String = item(db, item_id)["slot"]
	var previous := equipped(s, slot)
	s.hero_equipped[slot] = item_id
	if previous.is_empty():
		s.hero_items.remove_at(index)
	else:
		s.hero_items[index] = previous
	return RESULT_OK


## Yuvadaki eşyayı çantaya koyar.
static func unequip(db: GameDb, s: GameStateData, slot: String) -> String:
	if slot not in db.hero.items.slot_ids:
		return FAIL_INVALID
	if equipped(s, slot).is_empty():
		return FAIL_EMPTY_SLOT
	if Hero.is_away(s):
		return FAIL_AWAY
	if bag_full(db, s):
		return FAIL_BAG_FULL
	s.hero_items.append(s.hero_equipped[slot])
	s.hero_equipped.erase(slot)
	return RESULT_OK


## Bozdurma bedeli (altın): derecenin sell × Çarşı'nın artı çarpanı^artı (Görkem, 2026-12-18).
static func sell_value(db: GameDb, item_id: String) -> int:
	var it := item(db, item_id)
	if it.is_empty():
		return 0
	return roundi(int(db.hero.items.tiers[int(it["tier"])]["sell"]) * pow(db.bazaar.plus_factor, plus_of(item_id)))


## Çantadaki eşyayı bozdurur: sell_value altın hazineye (Görkem, 2026-12-18; önceden her kaynaktan köye).
static func sell(db: GameDb, s: GameStateData, index: int) -> String:
	if index < 0 or index >= s.hero_items.size():
		return FAIL_INVALID
	Gold.add(s, sell_value(db, s.hero_items[index]))
	s.hero_items.remove_at(index)
	return RESULT_OK


## +N'den +N+1'e `scroll_tier` dereceli parşömenle basmanın başarı olasılığı (en yüksek artıdaysa 0).
static func upgrade_chance(db: GameDb, item_id: String, scroll_tier: int = 0) -> float:
	var plus := plus_of(item_id)
	var tables := db.hero.items.upgrade_success
	if tables.is_empty():
		return 0.0
	var table: Array = tables[clampi(scroll_tier, 0, tables.size() - 1)]
	return table[plus] if plus >= 0 and plus < table.size() else 0.0


## Bir parşömenle eşyayı basar: `index` ≥ 0 ise çantadaki, değilse `slot` yuvasındaki takılı eşya. Parşömen harcanır;
## başarıda eşya bir artı yükselir, başarısızlıkta yanar. `scroll_tier`: kullanılan parşömenin derecesi (başarı
## tablosu onun). Dönen: {"code", "item": önceki kimlik, "success": bool, "result": yeni kimlik ("" = yandı),
## "chance": başarı olasılığı, "scroll_tier"}. Takılı eşya kahraman seferdeyken basılmaz.
static func upgrade(db: GameDb, s: GameStateData, index: int, slot: String, scroll_tier: int = 0) -> Dictionary:
	var item_id := ""
	if index >= 0:
		item_id = s.hero_items[index] if index < s.hero_items.size() else ""
	elif slot in db.hero.items.slot_ids:
		item_id = equipped(s, slot)
	var fail := {"code": FAIL_INVALID, "item": item_id, "success": false, "result": item_id, "chance": 0.0,
			"scroll_tier": scroll_tier}
	if item(db, item_id).is_empty() or scroll_tier < 0 or scroll_tier >= db.hero.items.scroll_tiers():
		return fail
	if index < 0 and Hero.is_away(s):
		fail["code"] = FAIL_AWAY
		return fail
	if plus_of(item_id) >= db.hero.items.max_plus():
		fail["code"] = FAIL_MAX_PLUS
		return fail
	if scroll_count(s, scroll_tier) <= 0:
		fail["code"] = FAIL_NO_SCROLL
		return fail
	var chance := upgrade_chance(db, item_id, scroll_tier)
	var rng := SeededRandom.new(s.hero_item_rng)
	var success := chance >= 1.0 or rng.next_float() < chance
	s.hero_item_rng = rng.state()
	add_scrolls(s, scroll_tier, -1)
	var result := with_plus(item_id, plus_of(item_id) + 1) if success else ""
	if index >= 0:
		if success:
			s.hero_items[index] = result
		else:
			s.hero_items.remove_at(index)
	elif success:
		s.hero_equipped[slot] = result
	else:
		s.hero_equipped.erase(slot)
	return {"code": RESULT_OK, "item": item_id, "success": success, "result": result, "chance": chance,
			"scroll_tier": scroll_tier}


## Maceradan sağ dönüşte parşömen bulma (oyuncunun eşya üretecinden; derece uzaklığa göre). Dönen: {} (bulunmadı)
## veya {"tier", "kept": çantaya girdi mi (yeni derece ve çanta dolu: bırakıldı)}.
static func roll_scroll(db: GameDb, s: GameStateData, distance: float = 0.0) -> Dictionary:
	var rules := db.hero.items
	if rules.max_plus() <= 0 or rules.scroll_chance <= 0.0 or rules.scroll_tiers() <= 0:
		return {}
	var rng := SeededRandom.new(s.hero_item_rng)
	var found := rng.next_float() < rules.scroll_chance
	var tier := 0
	if found and not rules.scroll_tier_by_distance.is_empty():
		var weights: Array[float] = rules.scroll_tier_by_distance[rules.scroll_tier_by_distance.size() - 1]["weights"]
		for row in rules.scroll_tier_by_distance:
			if distance <= float(row["max_distance"]):
				weights = row["weights"]
				break
		tier = mini(Bazaar._weighted(weights, rng.next_float()), rules.scroll_tiers() - 1)
	s.hero_item_rng = rng.state()
	if not found:
		return {}
	var kept := scroll_fits(db, s, tier)
	if kept:
		add_scrolls(s, tier, 1)
	return {"tier": tier, "kept": kept}


## Çantadaki `item_id` (artısız) sayısı (el ile birleştirme).
static func bag_count(s: GameStateData, item_id: String) -> int:
	var base := base_id(item_id)
	var n := 0
	for id in s.hero_items:
		if base_id(id) == base:
			n += 1
	return n


## Birleştirmede harcanacak eşyalar (Görkem, 2026-12-15: artısı ne olursa olsun aynı eşyalar birleşir, en yüksek artı
## kalır): çantadaki en yüksek artılı kopya ve en düşük artılı merge_count − 1 kopya. Yetmezse boş.
static func combine_picks(db: GameDb, s: GameStateData, item_id: String) -> Array[String]:
	var base := base_id(item_id)
	var same: Array[String] = []
	for id in s.hero_items:
		if base_id(id) == base:
			same.append(id)
	var need := db.hero.items.merge_count
	if same.size() < need or need < 1:
		return [] as Array[String]
	same.sort_custom(func(a: String, b: String) -> bool: return plus_of(a) < plus_of(b))
	var picks: Array[String] = [same[same.size() - 1]]
	picks.append_array(same.slice(0, need - 1))
	return picks


## Birleştirmenin sonucu artısıyla (harcanacakların en yüksek artısı); birleşemezse "".
static func combine_result(db: GameDb, s: GameStateData, item_id: String) -> String:
	var target := combine_target(db, item_id)
	var picks := combine_picks(db, s, item_id)
	if target.is_empty():
		return ""
	return with_plus(target, plus_of(picks[0]) if not picks.is_empty() else 0)


## Birleştirmenin sonucu olacak eşya (bir üst derece, aynı yuva); birleşemezse "".
static func combine_target(db: GameDb, item_id: String) -> String:
	var it := item(db, item_id)
	if it.is_empty() or int(it["tier"]) >= db.hero.items.tiers.size() - 1:
		return ""
	var targets := db.hero.items.items_for(str(it["slot"]), int(it["tier"]) + 1)
	return targets[0] if not targets.is_empty() else ""


## Birleştirmede yanma olasılığı (birleşen eşyanın derecesine göre).
static func combine_burn(db: GameDb, item_id: String) -> float:
	var it := item(db, item_id)
	var burns := db.hero.items.merge_burn
	if it.is_empty() or burns.is_empty():
		return 0.0
	return burns[clampi(int(it["tier"]), 0, burns.size() - 1)]


## Çantadaki aynı eşyadan merge_count tanesini birleştirir (el ile; Görkem 2026-12-15). Artısı farklı olanlar da
## birleşir, sonuç en yüksek artıyı taşır (combine_picks). Yanarsa hepsi yok olur.
## Dönen: {"code", "item", "success": bool, "result": yeni kimlik ("" = yandı), "chance": başarı olasılığı}.
static func combine(db: GameDb, s: GameStateData, item_id: String) -> Dictionary:
	var target := combine_target(db, item_id)
	var fail := {"code": FAIL_INVALID, "item": item_id, "success": false, "result": "", "chance": 0.0}
	var need := db.hero.items.merge_count
	if target.is_empty() or need < 2:
		return fail
	if bag_count(s, item_id) < need:
		fail["code"] = FAIL_NOT_ENOUGH
		return fail
	var picks := combine_picks(db, s, item_id)
	var result := with_plus(target, plus_of(picks[0]))
	var chance := 1.0 - combine_burn(db, item_id)
	var rng := SeededRandom.new(s.hero_item_rng)
	var success := chance >= 1.0 or rng.next_float() < chance
	s.hero_item_rng = rng.state()
	for id in picks:
		s.hero_items.erase(id)
	if success:
		s.hero_items.append(result)
	return {"code": RESULT_OK, "item": item_id, "success": success, "result": result if success else "",
			"chance": chance}


## Uzaklığa göre derece ağırlıkları.
static func tier_weights(db: GameDb, distance: float) -> Array[float]:
	var rows := db.hero.items.tier_by_distance
	for row in rows:
		if distance <= float(row["max_distance"]):
			return row["weights"]
	return rows[rows.size() - 1]["weights"]


## Maceradan dönüşte eşya bulma. Dönen: {} (bulunmadı) veya {"item": kimlik, "kept": çantaya girdi mi}.
static func roll(db: GameDb, s: GameStateData, distance: float) -> Dictionary:
	var rules := db.hero.items
	if rules.item_ids.is_empty():
		return {}
	var rng := SeededRandom.new(s.hero_item_rng)
	var found := rng.next_float() < rules.find_chance
	var slot := _pick_slot(rules, rng.next_float())
	var weights := tier_weights(db, distance)
	var total := 0.0
	for w in weights:
		total += w
	var pick := rng.next_float() * total
	var tier := 0
	for i in weights.size():
		if pick < weights[i]:
			tier = i
			break
		pick -= weights[i]
		tier = i
	var candidates := rules.items_for(slot, tier)
	var item_id := candidates[rng.next_int(candidates.size())] if not candidates.is_empty() else ""
	s.hero_item_rng = rng.state()
	if not found or item_id.is_empty():
		return {}
	var kept := not bag_full(db, s)
	if kept:
		s.hero_items.append(item_id)
	return {"item": item_id, "kept": kept, "merged": [] as Array[Dictionary]}


## Yuvayı ağırlıklarla seçer (`roll` 0..1; HeroItemsDef.slot_weights).
static func _pick_slot(rules: HeroItemsDef, roll: float) -> String:
	var total := 0.0
	for slot_id in rules.slot_ids:
		total += rules.slot_weights.get(slot_id, 1.0)
	var pick := roll * total
	for slot_id in rules.slot_ids:
		var w: float = rules.slot_weights.get(slot_id, 1.0)
		if pick < w:
			return slot_id
		pick -= w
	return rules.slot_ids[rules.slot_ids.size() - 1]


## Eşyanın kaç tanesi var (çanta + takılıysa 1).
static func owned_count(db: GameDb, s: GameStateData, item_id: String) -> int:
	var n := s.hero_items.count(item_id)
	var it := item(db, item_id)
	if not it.is_empty() and equipped(s, str(it["slot"])) == item_id:
		n += 1
	return n


## Bu eşya bir tane daha gelince birleşir mi.
static func completes_merge(db: GameDb, s: GameStateData, item_id: String) -> bool:
	var rules := db.hero.items
	var it := item(db, item_id)
	return rules.merge_count > 1 and not it.is_empty() and int(it["tier"]) < rules.tiers.size() - 1 \
			and owned_count(db, s, item_id) + 1 >= rules.merge_count


## Aynı eşyadan merge_count tane olanları bir üst dereceye birleştirir (zincirleme). Önce çantadakiler harcanır;
## takılı olan da gerekirse harcanır ve sonuç onun yerine takılır. Dönen: [{"from": kimlik, "to": kimlik}].
static func merge(db: GameDb, s: GameStateData) -> Array[Dictionary]:
	var rules := db.hero.items
	var results: Array[Dictionary] = []
	if rules.merge_count < 2:
		return results
	var changed := true
	while changed:
		changed = false
		for item_id in rules.item_ids:
			var it := item(db, item_id)
			var tier := int(it["tier"])
			if tier >= rules.tiers.size() - 1 or owned_count(db, s, item_id) < rules.merge_count:
				continue
			var targets := rules.items_for(str(it["slot"]), tier + 1)
			if targets.is_empty():
				continue
			var need := rules.merge_count
			var used_equipped := false
			while need > 0 and s.hero_items.has(item_id):
				s.hero_items.erase(item_id)
				need -= 1
			if need > 0:
				s.hero_equipped.erase(str(it["slot"]))
				used_equipped = true
			if used_equipped:
				s.hero_equipped[str(it["slot"])] = targets[0]
			else:
				s.hero_items.append(targets[0])
			results.append({"from": item_id, "to": targets[0]})
			changed = true
			break
	return results
