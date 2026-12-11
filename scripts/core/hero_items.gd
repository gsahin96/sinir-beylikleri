class_name HeroItems
extends RefCounted
## Kahramanın eşyaları (docs/TASARIM_ENVANTER.md). Saf fonksiyonlar; bağlam oyuncusu üzerinde çalışır.
## Kurallar data/hero.json › items:
##   Sağ dönülen macerada find_chance olasılıkla bir eşya: yuva rastgele, derece maceranın uzaklığına göre
##   (tier_by_distance). Rastgelelik oyuncunun eşya üretecinden (s.hero_item_rng): macera sonuçlarını değiştirmez.
##   Çanta bag_size; doluyken bulunan eşya kaybolur. Her yuvaya bir eşya takılır; takma/çıkarma kahraman seferde
##   değilken (ölüyken de olur). Takılı eşya ölümde kaybolmaz. Çantadaki eşya bozdurulunca derecenin `sell`'i kadar
##   her kaynaktan bağlam köyüne.
## Birleştirme (Görkem'in isteği, 2026-12-08): aynı eşyadan merge_count tane olunca (çanta + takılı) bir üst
## dereceden aynı yuvanın eşyası olur; birleşenlerden biri takılıysa sonuç takılı kalır; zincirleme sürer (merge).
## Çanta doluyken bulunan eşya bir birleşmeyi tamamlıyorsa yine alınır.
## Etkiler: attack_pct/defense_pct (kahramanın kendi değerinin yüzdesi) ve attack/defense (düz; Hero.attack/
## defense), speed (Hero.speed), adventure_damage (Adventures, can kaybı ×
## (1 − değer)), regen (Hero.regenerate, × (1 + değer)).

const RESULT_OK := ""
const FAIL_INVALID := "invalid"
## Kahraman seferde: eşya değişmez.
const FAIL_AWAY := "away"
const FAIL_BAG_FULL := "bag_full"
const FAIL_EMPTY_SLOT := "empty_slot"


## Takılı eşyaların bu etkideki toplamı.
static func bonus(db: GameDb, s: GameStateData, effect: String) -> float:
	var total := 0.0
	for slot: String in s.hero_equipped:
		var item: Dictionary = db.hero.items.items.get(s.hero_equipped[slot], {})
		if not item.is_empty():
			total += float((item["effects"] as Dictionary).get(effect, 0.0))
	return total


static func item(db: GameDb, item_id: String) -> Dictionary:
	return db.hero.items.items.get(item_id, {})


## Yuvadaki takılı eşyanın kimliği ("" = boş).
static func equipped(s: GameStateData, slot: String) -> String:
	return s.hero_equipped.get(slot, "")


static func bag_full(db: GameDb, s: GameStateData) -> bool:
	return s.hero_items.size() >= db.hero.items.bag_size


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


## Bozdurma bedeli (her kaynaktan).
static func sell_value(db: GameDb, item_id: String) -> int:
	var it := item(db, item_id)
	return int(db.hero.items.tiers[int(it["tier"])]["sell"]) if not it.is_empty() else 0


## Çantadaki eşyayı bozdurur: her kaynaktan sell_value bağlam köyüne (depoya sığdığı kadar).
static func sell(db: GameDb, s: GameStateData, index: int) -> String:
	if index < 0 or index >= s.hero_items.size():
		return FAIL_INVALID
	var value := sell_value(db, s.hero_items[index])
	s.hero_items.remove_at(index)
	var amounts: Dictionary[String, int] = {}
	for res_id in db.resource_ids:
		amounts[res_id] = value
	Economy.gain(db, s, amounts)
	return RESULT_OK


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
	var kept := not bag_full(db, s) or completes_merge(db, s, item_id)
	var merged: Array[Dictionary] = []
	if kept:
		s.hero_items.append(item_id)
		merged = merge(db, s)
	return {"item": item_id, "kept": kept, "merged": merged}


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
