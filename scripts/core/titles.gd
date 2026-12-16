class_name Titles
extends RefCounted
## Unvanlar (oyun planı adım 3; kurallar data/titles.json). Saf fonksiyonlar.
##   Oyuncunun unvanı, şartlarını (tüm köylerin toplam nüfusu, tutulan bölge sayısı: bölgede en yüksek nüfus) karşıladığı en
##   yüksek unvandır; kazanılan unvan düşmez (s.title_rank yalnızca artar). Unvan köy hakkını belirler
##   (village_slots) ve requires_title taşıyan binaların/birimlerin kilidini açar. Terfi Simulation olayıdır
##   (EVENT_TITLE): her olaydan sonra update ile denetlenir.


## Tüm köylerin toplam nüfusu.
static func total_population(db: GameDb, s: GameStateData) -> int:
	var context := s.village
	var total := 0
	for v in s.villages:
		s.village = v
		total += Economy.population(db, s)
	s.village = context
	return total


## Oyuncunun (kendisi ya da takımıyla) tuttuğu ve köyü olan bölge sayısı.
static func regions_held(s: GameStateData) -> int:
	var n := 0
	for region in s.regions:
		if Victory.is_player_held(s, region):
			n += 1
	return n


## Bu sıradaki unvanın şartları şu an karşılanıyor mu.
static func qualifies(db: GameDb, s: GameStateData, rank: int) -> bool:
	var title: Dictionary = db.titles.titles[rank]
	return total_population(db, s) >= int(title["min_population"]) and regions_held(s) >= int(title["min_regions"])


## Şartları şu an karşılanan en yüksek unvanın sırası.
static func earned_rank(db: GameDb, s: GameStateData) -> int:
	var best := 0
	for rank in db.titles.titles.size():
		if qualifies(db, s, rank):
			best = rank
	return best


## Unvanı günceller (yalnızca yükselir). Yükseldiyse yeni sırayı, yoksa −1 döndürür.
static func update(db: GameDb, s: GameStateData) -> int:
	var earned := earned_rank(db, s)
	if earned <= s.title_rank:
		return -1
	s.title_rank = earned
	return earned


static func current(db: GameDb, s: GameStateData) -> Dictionary:
	return db.titles.titles[clampi(s.title_rank, 0, db.titles.titles.size() - 1)]


## Bir sonraki unvan ({} = en yüksekte).
static func next(db: GameDb, s: GameStateData) -> Dictionary:
	return db.titles.titles[s.title_rank + 1] if s.title_rank + 1 < db.titles.titles.size() else {}


## Unvan şartı karşılanıyor mu ("" = şart yok).
static func has(db: GameDb, s: GameStateData, title_id: String) -> bool:
	return title_id.is_empty() or s.title_rank >= db.titles.rank_of(title_id)


## En fazla köy sayısı (unvandan).
static func village_slots(db: GameDb, s: GameStateData) -> int:
	return int(current(db, s)["village_slots"])


## Unvanın adı (bilinmiyorsa kimliği).
static func title_name(db: GameDb, title_id: String) -> String:
	var rank := db.titles.rank_of(title_id)
	return str(db.titles.titles[rank]["name"]) if rank >= 0 else title_id
