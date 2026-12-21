extends SceneTree
## Çevrimiçi 3'e 3 dünyanın ağsız QA denemesi (oyuna dahil değil; Görkem'in isteği, 2026-12-21: "sen bir oyun kurup
## 3v3 deneyip hataları bul"). Sunucunun kullandığı Simulation.advance, SaveCodec ve ViewBuilder ile:
##   - çok oyunculu 3'e 3 dünya, 1 insan oyuncu (köylerinde vali + otomatik geliştirme + yağma, YZ gibi oynar) ve 5 YZ;
##   - her oyun saatinde advance, her oyun gününde tutarlılık denetimleri (ANOMALY satırları), kayıt gidiş-dönüşü
##     (ROUNDTRIP), her oyuncunun sunucu görüntüsü (VIEW) ve bir gün özeti (DAY);
##   - sonunda olay ve rapor sayıları (SUMMARY).
## Çalıştırma: godot --headless --path . -s res://tools/qa_sim.gd -- [tohum] [hız] [gün] [harita] [iz_günü] [iz_klasörü]
## (varsayılan 42 2 30 25). iz_günü > 0: o günden başlayarak her oyun saatinden önce "HOUR" satırı ve (iz_klasörü
## verildiyse) dünyanın kaydı (hour.json) yazılır; takılan saati bulmak için (bkz. tools/qa_step.gd). Kayda
## (user://save.json) dokunmaz.

const T0 := 1000000.0

var db: GameDb
var s: GameStateData
var anomalies := {}
var event_counts := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var seed := int(args[0]) if args.size() > 0 else 42
	var speed := int(args[1]) if args.size() > 1 else 2
	var days := int(args[2]) if args.size() > 2 else 30
	var size := int(args[3]) if args.size() > 3 else 25
	var trace_day := int(args[4]) if args.size() > 4 else 0
	var trace_dir := str(args[5]) if args.size() > 5 else ""
	db = GameDb.load_from_dir("res://data")
	if not db.errors.is_empty():
		print("DATA ERRORS: ", db.errors)
	s = GameStateData.create_new(db, T0, seed, GameStateData.MODE_MULTIPLAYER, speed, size, "osmanli", "3v3", 0)
	s.players[0].name = "Görkem"
	s.bot_difficulty = str(db.bots.difficulty("")["id"])
	var bots := Bots.add_bots(db, s, 5, T0)
	print("SETUP seed=%d speed=%d days=%d size=%d players=%d bots=%d sites=%d regions=%d" % [seed, speed, days, size,
			s.players.size(), bots.size(), s.sites.size(), s.regions.size()])
	# İnsan oyuncu da valiyle oynasın (YZ'nin kurulumu; saldırı kararları yok).
	var human := s.players[0]
	var previous := s.use_player(human)
	Bots._setup_villages(db, s, "economy")
	s.use_player(previous)
	for a in s.alliances:
		var names := PackedStringArray()
		for m in a.members:
			var p := s.player_by_id(m)
			names.append("%s(%d)%s" % [p.name, p.id, " ai" if p.ai else ""])
		print("TEAM %d %s: %s" % [a.id, a.name, ", ".join(names)])
	for p in s.players:
		var v := p.villages[0]
		print("PLAYER %d %s civ=%s ai=%s capital=(%d,%d) protected_until=+%.0fh" % [p.id, p.name, p.civilization, p.ai,
				v.x, v.y, (p.protected_until - T0) * speed / 3600.0])
	var now := T0
	var hour := 3600.0 / float(speed)
	for day in range(1, days + 1):
		for h in 24:
			if trace_day > 0 and day >= trace_day:
				print("HOUR day=%d hour=%d last=%.1f" % [day, h, s.last])
				if not trace_dir.is_empty():
					var f := FileAccess.open(trace_dir.path_join("hour.json"), FileAccess.WRITE)
					f.store_string(JSON.stringify(SaveCodec.encode(s)))
					f.close()
			now += hour
			var events: Array[Dictionary] = []
			events = Simulation.advance(db, s, now)
			for e in events:
				var t := str(e.get("type", "?"))
				event_counts[t] = int(event_counts.get(t, 0)) + 1
		_check(day, now)
		if trace_day <= 0:   # izlemede hız için kayıt ve görüntü denetimi atlanır
			_roundtrip(day, now)
			_views(day)
		_day_summary(day, now)
		if s.round_over:
			print("ROUND OVER at day %d" % day)
			break
	_final()
	quit(0)


func _anomaly(day: int, key: String, detail: String) -> void:
	var count := int(anomalies.get(key, 0))
	anomalies[key] = count + 1
	if count < 5:
		print("ANOMALY day=%d %s: %s" % [day, key, detail])


func _bad(x: float) -> bool:
	return is_nan(x) or is_inf(x)


func _check(day: int, now: float) -> void:
	var village_ids := {}
	var team_of := {}
	for a in s.alliances:
		for m in a.members:
			if team_of.has(m):
				_anomaly(day, "player_in_two_teams", "player %d" % m)
			team_of[m] = a.id
			if s.player_by_id(m) == null:
				_anomaly(day, "team_member_missing", "alliance %d member %d" % [a.id, m])
	for p in s.players:
		if p.villages.is_empty():
			_anomaly(day, "player_no_villages", p.name)
			continue
		var capitals := 0
		for v in p.villages:
			if village_ids.has(v.id):
				_anomaly(day, "duplicate_village_id", "%d" % v.id)
			village_ids[v.id] = p.id
			if v.capital:
				capitals += 1
			for r: String in v.resources:
				var x := v.resources[r]
				if _bad(x) or x < -0.001:
					_anomaly(day, "resource_bad", "%s/%s %s=%f" % [p.name, v.name, r, x])
			var previous := s.use_player(p)
			var prev_v := s.use_village(v)
			for r: String in v.resources:
				if r != "gold" and v.resources[r] > Economy.capacity(db, s, r) + 1.0:
					_anomaly(day, "resource_over_capacity", "%s/%s %s=%.0f cap=%.0f" % [p.name, v.name, r,
							v.resources[r], Economy.capacity(db, s, r)])
			s.use_village(prev_v)
			s.use_player(previous)
			for u: String in v.troops:
				if v.troops[u] < 0:
					_anomaly(day, "troops_negative", "%s/%s %s=%d" % [p.name, v.name, u, v.troops[u]])
				if not db.units.has(u):
					_anomaly(day, "unknown_unit", "%s/%s %s" % [p.name, v.name, u])
			for b: String in v.building_levels:
				var l := v.building_levels[b]
				if not db.buildings.has(b):
					_anomaly(day, "unknown_building", b)
				elif l < 0 or l > db.buildings[b].max_level:
					_anomaly(day, "building_level_range", "%s/%s %s=%d" % [p.name, v.name, b, l])
			for i in v.field_levels.size():
				if v.field_levels[i] < 0 or v.field_levels[i] > 10:
					_anomaly(day, "field_level_range", "%s/%s [%d]=%d" % [p.name, v.name, i, v.field_levels[i]])
			if _bad(v.vp) or v.vp < -0.001:
				_anomaly(day, "vp_bad", "%s/%s vp=%f" % [p.name, v.name, v.vp])
			if _bad(v.loyalty) or v.loyalty < -0.001 or v.loyalty > 100.001:
				_anomaly(day, "loyalty_range", "%s/%s %f" % [p.name, v.name, v.loyalty])
			for a: String in v.herd:
				if _bad(v.herd[a]) or v.herd[a] < -0.001:
					_anomaly(day, "herd_bad", "%s/%s %s=%f" % [p.name, v.name, a, v.herd[a]])
			for job_slot: String in v.queue:
				var job := v.queue[job_slot]
				if job != null and job.end_time < now - 1.0:
					_anomaly(day, "construction_overdue", "%s/%s %s end=%.0f now=%.0f" % [p.name, v.name, job_slot,
							job.end_time, now])
			for group in v.support:
				if s.player_by_id(group.owner) == null:
					_anomaly(day, "support_owner_missing", "%s/%s" % [p.name, v.name])
		if capitals != 1:
			_anomaly(day, "capital_count", "%s has %d capitals" % [p.name, capitals])
		if _bad(p.gold) or p.gold < -0.001:
			_anomaly(day, "gold_bad", "%s %f" % [p.name, p.gold])
		if _bad(p.hero_health) or p.hero_health < -0.001 or p.hero_health > db.hero.max_health + 0.001:
			_anomaly(day, "hero_health_range", "%s %f" % [p.name, p.hero_health])
		if p.hero_dead and p.hero_revive_end <= 0.0 and p.ai:
			_anomaly(day, "ai_hero_dead_not_reviving", p.name)
		if _bad(p.attack_points) or _bad(p.defense_points):
			_anomaly(day, "battle_points_bad", p.name)
		for m in p.moves:
			if m.end_time < now - 1.0:
				_anomaly(day, "move_overdue", "%s %s end=%.0f now=%.0f" % [p.name, m.type, m.end_time, now])
			for u: String in m.troops:
				if m.troops[u] < 0:
					_anomaly(day, "move_troops_negative", "%s %s" % [p.name, u])
	for region in s.regions:
		if _bad(region.vp_per_day):
			_anomaly(day, "region_vp_bad", region.name)
		var share_sum := 0.0
		for k: String in region.shares:
			share_sum += region.shares[k]
		if not region.shares.is_empty() and absf(share_sum - 1.0) > 0.01 and absf(share_sum - region.vp_per_day) > 0.01:
			_anomaly(day, "region_shares_sum", "%s sum=%f holder=%s shares=%s" % [region.name, share_sum, region.holder,
					str(region.shares)])
	for k: String in s.sites:
		var site: MapSite = s.sites[k]
		for u: String in site.troops:
			if site.troops[u] < 0:
				_anomaly(day, "site_troops_negative", "%s %s" % [k, u])
		if site.annexed and site.owner_village != 0 and not village_ids.has(site.owner_village):
			_anomaly(day, "annexed_owner_missing", "%s owner_village=%d" % [k, site.owner_village])
	for listing in s.bazaar_listings:
		if not Bazaar.valid_good(db, str(listing["good"])):
			_anomaly(day, "bazaar_invalid_good", str(listing))


func _roundtrip(day: int, now: float) -> void:
	var encoded := SaveCodec.encode(s)
	var text := JSON.stringify(encoded)
	var warnings := PackedStringArray()
	var loaded := SaveCodec.decode(db, JSON.parse_string(text), now, warnings)
	if loaded == null:
		_anomaly(day, "roundtrip_decode_null", "")
		return
	if not warnings.is_empty():
		_anomaly(day, "roundtrip_warnings", str(warnings.slice(0, 5)))
	var again := JSON.stringify(SaveCodec.encode(loaded))
	if again != text:
		# Bütün farklar (yalnızca ilki öbürlerini gizliyordu: beylik ordusu kırpılması böyle gözden kaçtı).
		var diffs := PackedStringArray()
		_diffs(JSON.parse_string(text), JSON.parse_string(again), "", diffs)
		if not diffs.is_empty():
			_anomaly(day, "roundtrip_diff", "%d fark: %s" % [diffs.size(), " | ".join(diffs.slice(0, 6))])


func _diffs(a: Variant, b: Variant, path: String, out: PackedStringArray) -> void:
	if typeof(a) != typeof(b):
		out.append("%s: type %s vs %s" % [path, type_string(typeof(a)), type_string(typeof(b))])
	elif a is Dictionary:
		for k: Variant in a:
			if not b.has(k):
				if not (typeof(a[k]) in [TYPE_INT, TYPE_FLOAT] and a[k] == 0):   # 0 adetli satır atılır: zararsız
					out.append("%s.%s missing after reload" % [path, k])
			else:
				_diffs(a[k], b[k], "%s.%s" % [path, k], out)
		for k: Variant in b:
			if not a.has(k):
				out.append("%s.%s added after reload" % [path, k])
	elif a is Array:
		if a.size() != b.size():
			out.append("%s: size %d vs %d" % [path, a.size(), b.size()])
		else:
			for i in a.size():
				_diffs(a[i], b[i], "%s[%d]" % [path, i], out)
	elif a != b:
		out.append("%s: %s vs %s" % [path, str(a).left(80), str(b).left(80)])


func _views(day: int) -> void:
	var encoded := SaveCodec.encode(s)
	for p in s.players:
		var view := ViewBuilder.build(s, p.id, encoded)
		if view.is_empty():
			_anomaly(day, "view_empty", p.name)
			continue
		var text := JSON.stringify(ServerCore.json_safe(view))
		if text.is_empty():
			_anomaly(day, "view_not_json", p.name)
		var warnings := PackedStringArray()
		var client := SaveCodec.decode(db, JSON.parse_string(text), s.last, warnings)
		if client == null:
			_anomaly(day, "view_decode_null", p.name)
		else:
			# Başka oyuncuların köylerinin herkese açık kaydında kaynak yok: istemci varsayılanla doldurur (beklenen).
			var real := Array(warnings).filter(func(w: String) -> bool: return not w.contains("kayıtta yoktu"))
			if not real.is_empty():
				_anomaly(day, "view_decode_warnings", "%s %s" % [p.name, str(real.slice(0, 3))])


func _day_summary(day: int, now: float) -> void:
	var parts := PackedStringArray()
	for p in s.players:
		var previous := s.use_player(p)
		var pop := 0
		var troops := 0
		var vp := 0.0
		for v in p.villages:
			var pv := s.use_village(v)
			pop += Economy.population(db, s)
			s.use_village(pv)
			for u: String in v.troops:
				troops += v.troops[u]
			vp += v.vp
		s.use_player(previous)
		parts.append("%s[v%d pop%d tr%d vp%.1f atk%.0f def%.0f g%.0f mv%d hero%s]" % [p.name.left(8), p.villages.size(),
				pop, troops, vp, p.attack_points, p.defense_points, p.gold, p.moves.size(),
				"x" if p.hero_dead else str(Hero.level(db, s if false else _ctx(p)))])
	var held := PackedStringArray()
	for region in s.regions:
		held.append("%s:%s(%d)" % [region.name.left(10), region.holder, region.population])
	print("DAY %d %s" % [day, " ".join(parts)])
	print("REGIONS %d %s" % [day, " ".join(held)])


## Hero.level gibi bağlam isteyen okumalar için oyuncuyu bağlam yapar (çağıran geri almaz; yalnızca okuma).
func _ctx(p: PlayerState) -> GameStateData:
	s.use_player(p)
	return s


func _final() -> void:
	s.use_player(s.players[0])
	print("SUMMARY events=%s" % str(event_counts))
	for p in s.players:
		var kinds := {}
		for r in p.reports:
			var k := "%s/%s" % [r.get("kind", "?"), "win" if bool(r.get("win", false)) else "loss"]
			kinds[k] = int(kinds.get(k, 0)) + 1
		print("REPORTS %s %s" % [p.name, str(kinds)])
	print("ANOMALY_COUNTS %s" % str(anomalies))
