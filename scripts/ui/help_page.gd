extends PanelContainer
## "Nasıl oynanır" sayfası (anasayfadan, Ayarlar'dan; ilk yeni oyunda bir kez kendiliğinden): önce tıklayarak geçilen
## kısa özet (HowToPlay: Giriş → Gelişme → Sonuç, görselli; Görkem'in isteği, 2026-12-13), "Ayrıntılı kılavuz" ile
## bölüm bölüm uzun metin ve kısayollar. Sayılar (rakip sayısı, tur süresi, unvanlar, Göçmen/Reis şartları) veriden.

const PAGE_ID := "help"
## Anasayfada gömülü kullanım (TitleScreen): `embedded` eklenmeden önce true yapılır; görünürlüğü sekmeler değil
## anasayfa yönetir (`open`), "×" ve Esc `closed` yayınlar.
signal closed
var embedded := false

var _body := VBoxContainer.new()
var _slides := HowToPlay.new()
var _scroll := ScrollContainer.new()
var _summary_button := Button.new()


func _ready() -> void:
	_build()
	hide()
	EventBus.view_changed.connect(func(view_id: String) -> void:
		if embedded:
			return
		var was_visible := visible
		visible = view_id == PAGE_ID
		if visible and not was_visible:
			_show_slides())


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("clear_selection"):
		get_viewport().set_input_as_handled()
		_close_page()


## Anasayfada açılır (gömülü).
func open() -> void:
	show()
	_show_slides()


## Kısa özet (baştan).
func _show_slides() -> void:
	_scroll.hide()
	_summary_button.hide()
	_slides.show()
	_slides.restart()


## Ayrıntılı kılavuz (uzun metin).
func _show_details() -> void:
	_fill()
	_slides.hide()
	_scroll.show()
	_summary_button.show()


func _close_page() -> void:
	if embedded:
		closed.emit()
	else:
		EventBus.view_requested.emit("")


func _build() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "Nasıl oynanır"
	title.theme_type_variation = &"TitleLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := Button.new()
	close.text = "×"
	close.theme_type_variation = &"GhostButton"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "Kapat (Esc)"
	close.pressed.connect(_close_page)
	close.visible = not embedded   # anasayfada geri, kartın sol üstündeki düğmeyle
	var overview := Button.new()
	overview.text = "Genel bakış: birlikler ve binalar"
	overview.theme_type_variation = &"GhostButton"
	overview.focus_mode = Control.FOCUS_NONE
	overview.pressed.connect(func() -> void: EventBus.overview_requested.emit("", ""))
	overview.visible = not embedded   # genel bakış oyunun içinde açılır
	_summary_button.text = "Kısa özet"
	_summary_button.theme_type_variation = &"GhostButton"
	_summary_button.focus_mode = Control.FOCUS_NONE
	_summary_button.pressed.connect(_show_slides)
	header.add_child(title)
	header.add_child(_summary_button)
	header.add_child(overview)
	header.add_child(close)
	column.add_child(header)
	column.add_child(HSeparator.new())
	_slides.finished.connect(_close_page)
	_slides.details_requested.connect(_show_details)
	column.add_child(_slides)
	_scroll.custom_minimum_size = Vector2(0, 760)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_theme_constant_override("separation", 6)
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	column.add_child(_scroll)


func _fill() -> void:
	if not GameState.is_running():
		return
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var db := GameState.db
	var titles: PackedStringArray = []
	for title in db.titles.titles:
		titles.append(str(title["name"]))
	var settler := _requirement_text(db, Villages.settler_units(db))
	var conqueror := _requirement_text(db, Rivals.conqueror_units(db))
	_section("KAYNAKLAR VE ARAZİLER", "Dört kaynak var: kereste, kil, demir ve tahıl. Araziler sekmesindeki 18 alanı "
			+ "yükselterek üretimi artırırsın. Depo ve Tahıl Ambarı ne kadar saklayabileceğini belirler; dolunca üretim boşa "
			+ "gider. Nüfus ve ordu saatte tahıl tüketir; tahıl eksiye düşerse askerler köyü terk eder.")
	_section("KÖY VE BİNALAR", "Aynı anda bir arazi ve bir köy inşaatı yapılabilir. Merkez Konak tüm inşaatları "
			+ "hızlandırır ve yeni binaların yolunu açar. Konak'tan atanan vali, sen yokken sıraya eklediklerini yapar: "
			+ "binalar, araziler, araştırmalar, donanım ve güçlendirmeler (kaynak yetmeyince \"Sıraya ekle\"). "
			+ "Kaynak yettiği anda o an yapılabilen işlerin en ucuzu başlar; bekleyen iş diğerlerini durdurmaz. Sağ üstteki rehber kartı ve Görevler sekmesi sıradaki hedefi gösterir; her görev kaynak ödülü verir.")
	_section("ORDU VE HARİTA", "Kışla ve Ahır'da asker eğit. Haritada eşkıya obalarını yağmala, vahaları temizleyip "
			+ "kahramanını göndererek ilhak et (üretime bonus), gözcülerle keşif yap (hedefte gözcü varsa gözcüler savaş gibi karşılaşır: gözleme gücün yüksekse köyü görürsün ama gücün oranında gözcün düşer, düşükse göremezsin ve bütün gözcülerin düşer; hedefteki gözcüler ölmez, köyündeki gözcüler de keşfe karşı korur). Eşkıyalar ara sıra köyüne en yakın obadan baskın yapar: ordu "
			+ "obadan yola çıkınca uyarı başlar, haritada yürüdüğünü görürsün (obayı temizlersen sonraki baskınlar durur, "
			+ "yeniden dolunca sürer). Eşkıyalar yoldayken o obaya yağma seferi gönderirsen orduların yolda karşılaşır; "
			+ "kazanırsan baskın köye ulaşmaz. Köyde Sur ve askerler savunur, Sığınak kaynak saklar. Kahramanın (Osmanlı'da Bey, Roma'da Tribunus) orduna katılır ve maceralara gider; Kahraman sekmesinden yönetilir. Kahraman seferdeyken "
			+ "başka maceralara \"dönünce yolla\" diyerek sıra kurabilirsin: dönünce yeterince iyileşip kendisi gider. "
			+ ("Haritada nehirler akar: nehri köprüsüz geçen her ordunun yoluna %s kare eklenir, ordular daha kısaysa "
			+ "en yakın köprüden dolanır (herkes için; eşkıyalar, rakipler ve kervanlar da). Nehre köy kurulmaz.")
			% String.num(db.world.river_crossing_penalty, 1).replace(".", ",").trim_suffix(",0"))
	_section("MEDENİYETLER", _civ_text(db))
	_section("KAHRAMAN VE TEÇHİZAT", _items_text(db))
	_section("MEDRESE VE ARAŞTIRMA AĞACI", _tree_text(db))
	_section("SARAY VE HÜKÜMDAR", _palace_text(db))
	_section("ALTIN", _gold_text(db))
	_section("KUŞATMA", _siege_text(db))
	_section("HAYVANCILIK", _livestock_text(db))
	_section("KERVANLAR VE OTOMATİK GELİŞTİRME", "Konak'ta vali atayıp \"Otomatik geliştir\"i açarsan vali, sıran "
			+ "boşken köyü kendisi kurar. Odağını seç: Ekonomi (önce araziler ve üretim binaları), Savunma (Sur, Sığınak, "
			+ "Mızrakçı), Saldırı (Kışla, Ahır, Kılıç Ustası ve Akıncı; yakındaki obaları ve vahaları kendisi yağmalar) "
			+ "veya Rehber (görev sırası). Askere gelirin en fazla %40'ını harcar. Pazar'dan \"Diğer köylere otomatik hammadde "
			+ "yolla\"yı açtığın köy, valisi kaynak bekleyen köylerine eksiğini kervanla gönderir (kendine deposunun "
			+ "yarısını ayırır; bir kervan Pazar seviyesi kadar taşır, yol süresi uzaklıkla). Pazar'daki hızlı takas "
			+ "düğmeleri tek tıkla 500 kaynak takas eder. Kışla/Ahır'daki \"Sürekli üret\" köy emriyle o köy seçtiğin "
			+ "birimi, eğitim sırası boşaldıkça kaynak yettiği kadar (valinin inşaatına dokunmadan, tahılı eksiye "
			+ "düşürmeden) kendisi eğitir.")
	_section("KASABA", "Bitişik karelere (çaprazlar dahil) kurduğun köyler bir kasaba olur: haritada tek surla "
			+ "çevrilir, kasabadaki en yüksek Sur hepsini korur (yan köyde Sur kurmana gerek yok) ve bir köye saldırılınca "
			+ "kasabanın tüm askerleri birlikte savunur. Ganimet yalnızca saldırılan köyden çalınır.")
	_section("RAKİP BEYLİKLER", "Haritada %d rakip var: %s; her biri kendi medeniyetinin birlikleriyle savunur. "
			% [World.size_rules(db, GameState.data).rivals, Civilizations.rival_kinds_text(db, "ve")] + "Zamanla güçlenir ve köyüne saldırırlar. Savunmasını kırdığın "
			+ "rakip, boş tabiiyet hakkın varsa (%s) tabi olur ve haraç öder. Ordunda" % UiText.vassal_slot_hint(db)
			+ " Reis varsa tabi etmek yerine sadakatini düşürür; "
			+ "sadakati sıfırlanan rakip köyün olur.")
	_section("KÖYLER VE UNVANLAR", "Köylerinin toplam nüfusu arttıkça unvan alırsın: %s. Her unvan daha fazla köy hakkı "
			% " → ".join(titles) + "verir; köy hakkı yalnızca Göçmenle kurulan köyleri sınırlar. Göçmen (%s) haritada boş bir kareye yeni köy kurar; Reis (%s) rakipleri fetheder (fetih köy hakkı istemez, fethedilen köy hakkı kullanmaz). "
			% [settler, conqueror] + "Köyler arasında üst çubuktaki seçiciyle veya PageUp / PageDown ile geçilir.")
	_section("ZAFER PUANI VE TUR", "Harita, rakip beyliklerin çevresinde bölgelere ayrılır. Bölgeyi, bölgedeki köylerinin "
			+ "nüfusu en yüksek olan tutar (rakip beylikler de yarışır; takımda üyelerin nüfusu toplanır) ve her gün Zafer "
			+ "Puanı (ZP) kazanır. ZP, bölgedeki köylerinde nüfuslarına göre paylaşılıp birikir; haritada bir köye "
			+ "tıklayınca biriken ZP'sini görürsün. Bir köyü Reis'le fethedersen ZP'si de seninle gelir; Mancınıkla bir "
			+ "köyün Merkez Konak'ını 0'a indirirsen (başkentte inmez) o köyün ZP'si silinir. Tur %d oyun günü sürer; "
			% roundi(db.victory.round_days) + "sonunda en çok ZP'si olan kazanır. Sıralamayı üst çubuktaki unvan düğmesinden izle.")
	_section("ÇOK OYUNCULU", "Açılış ekranındaki \"Çevrimiçi oyna\" ile arkadaşlarının sunucusuna bağlanırsın (ilk girişte "
			+ "adını ve şifreni sen seçersin) veya \"Oyun kur\" ile kendin sunucu olursun. Harita %s; başkentler ortadan uzakta bir halkadadır, "
			% UiText.map_sizes_text(db, GameStateData.MODE_MULTIPLAYER) + "haritanın ortasına yakın bölgeler daha çok "
			+ "ZP verir. Diğer oyuncuların köyleri kendi renkleriyle görünür. İlk %s oyun günü başlangıç korumasındasın: sana "
			% UiText.number(db.world.mp_protection_days) + "yalnızca keşif gönderilebilir; sen başka bir oyuncuya yağma "
			+ "gönderirsen koruman biter. Oyuncu köylerine keşif ve yağma gönderilebilir; Reis başkent dışındaki köylerin "
			+ "sadakatini düşürür, sıfırlanan köy fetheden oyuncuya geçer. Başkent fethedilemez.")
	var team_modes := PackedStringArray()
	for m in db.teams.modes:
		team_modes.append(str(m["name"]))
	_section("TAKIMLAR", ("Çevrimiçi oyunu kuran, takım modunu seçer (%s). Takımlı modda her oyuncu ilk girişte "
			% " / ".join(team_modes)) + "boş yeri olan bir takımı seçer; takımlar sonra değişmez. Takım arkadaşları "
			+ "haritada yan yana başlar ve yeşil görünür; birbirine keşif, yağma veya fetih gönderemez. Takım "
			+ "arkadaşına yapılan saldırıların raporu tüm takıma gelir. Takım arkadaşının köyüne destek birliği "
			+ "gönderebilirsin: orada kalır ve köyü savunur, tahılını sen ödersin; sağ panelden geri çağırırsın, ev sahibi "
			+ "de geri yollayabilir. Tur sonunda takımın Zafer Puanı toplamı yarışır, kazanan takımın tüm üyeleri kazanır "
			+ "(İstatistikler › Takımlar).")
	_section("KISAYOLLAR", "1–8 sekmeler · Esc kapat · Space seçili alanı/binayı yükselt · PageUp / PageDown köy "
			+ "değiştir · fare tekerleği yakınlaştır · sürükle kaydır.")


## "Merkez Konak 8" gibi: birimin bina gereksinimleri ve unvanı.
## Kahraman eşyaları bölümü (sayılar veriden).
static func _items_text(db: GameDb) -> String:
	var rules := db.hero.items
	var slots := PackedStringArray()
	for slot_id in rules.slot_ids:
		slots.append(rules.slot_names[slot_id])
	var tiers := PackedStringArray()
	for tier in rules.tiers:
		tiers.append(str(tier["name"]))
	return ("Kahraman sekmesinde kahramanın değerleri, puanları ve teçhizatı var. Sağ dönülen her macerada %%%s "
			+ "olasılıkla bir eşya bulunur (%s); nadirliği %s, uzak maceralarda daha iyidir. Çantadaki aynı eşyadan %d "
			+ "tanesini Birleştir ile bir üst nadirlikteki eşyaya çevirebilirsin; yanarsa hepsi gider. Silah saldırıyı, kalkan, zırh "
			+ "ve miğfer savunmayı artırır (zırh macerada can kaybını azaltır, miğfer iyileşmeyi hızlandırır), binek "
			+ "kahramanı hızlandırır. Her yuvaya bir eşya takılır; kahraman seferdeyken değiştirilemez. Çanta %d eşya "
			+ "alır, doluyken bulunan eşya kaybolur; fazlasını bozdurup altına çevirebilirsin.") % [
			UiText.percent(rules.find_chance), ", ".join(slots), " / ".join(tiers), rules.merge_count, rules.bag_size] \
			+ _upgrade_text(db)


## Altın bölümü (sayılar veriden).
static func _gold_text(db: GameDb) -> String:
	var g := db.gold
	var elite := 0
	for unit_id in db.unit_ids:
		elite = maxi(elite, db.units[unit_id].gold)
	return ("Altın nadir ve değerlidir: köy deposunda değil hazinende durur, sınırı yoktur ve yağmalanmaz (üst çubukta). "
			+ "Haritadaki az sayıdaki altın damarını vahşi hayvanlar korur; biriken altını yağmalayabilir ya da kahramanla "
			+ "ilhak edip saatte %s altın alabilirsin (ilhak hakkı harcar). Eşkıya obaları ve rakip beylikler de biraz "
			+ "altın biriktirir, yağmada ganimetle gelir; tabi beylikler seviye başına saatte %s altın haraç öder; kahraman "
			+ "maceralarda %%%s olasılıkla altın kesesi bulur. Seçkin birlikler (Yeniçeri ve karşılıkları) birim başına %d "
			+ "altın, hükümdarlar %d altın da ister. Saatlik değerler oyun hızıyla çarpılır.") % [
			UiText.decimal(g.vein_income_per_hour), UiText.decimal(g.rival_tribute_per_level_hour),
			UiText.percent(g.adventure_chance), elite, db.rulers.gold_cost]


## + basma (sayılar veriden).
static func _upgrade_text(db: GameDb) -> String:
	var rules := db.hero.items
	if rules.max_plus() <= 0:
		return ""
	var tiers := PackedStringArray()
	for tier in rules.scroll_tiers():
		tiers.append("%s: %s" % [rules.tiers[tier]["name"], UiText.scroll_odds_text(db, tier)])
	return (" Maceralarda %%%s olasılıkla %s da bulunur (uzak maceralarda daha nadiri); çantada derece başına bir yığın "
			+ "olur. Bir eşyayı seçip Geliştir (+) ile basarsın, her artı eşyanın etkisini %%%s artırır (en çok +%d). "
			+ "Başarısız basmada eşya yanar, parşömen her denemede harcanır; üst derece parşömenin başarısı daha yüksek "
			+ "(%s). Artılı eşyalar birleşmez.") % [UiText.percent(rules.scroll_chance), rules.scroll_name,
			UiText.percent(rules.bonus_per_plus), rules.max_plus(), "; ".join(tiers)]


## Medrese bölümü (sayılar veriden).
static func _tree_text(db: GameDb) -> String:
	var b := ResearchTree.building(db)
	if b == null:
		return "Araştırma ağacı bu sürümde kapalı."
	var tiers := PackedStringArray()
	for tier in range(1, db.research_tree.tiers.size() + 1):
		tiers.append(str(ResearchTree.tier_level(db, tier)))
	var branches := PackedStringArray()
	for branch_id in db.research_tree.branch_ids:
		branches.append(db.research_tree.branch_names[branch_id])
	return ("%s (%s) araştırma ağacını açar: %s dallarında genel gelişmeler (üretim, depo, inşaat ve eğitim süresi, "
			+ "saldırı ve savunma, taşıma, yürüyüş, Sığınak, kahraman, kervan). Kademeler %s seviye %s açılır; bir "
			+ "düğüm, çizgiyle bağlı olduğu düğümler istenen seviyeye gelince açılır. Aynı anda bir araştırma yapılır "
			+ "(Silahhane'yle paralel), bedel o an baktığın köyden ödenir, iptalde tamamı iade edilir. Ağaç senindir: "
			+ "araştırdığın her şey tüm köylerinde geçerli. Silahhane'nin donanımı birliğe özeldir, ağacın yüzdeleri "
			+ "ona eklenir. Medrese panelindeki \"Araştırma ağacını aç\" ile açılır.") % [b.name,
			"gerekir: " + UiText.requirements_text(db, b.requires),
			", ".join(branches), b.name, "%s%s" % [" / ".join(tiers), UiText.locative_suffix(int(tiers[tiers.size() - 1]))]]


static func _civ_text(db: GameDb) -> String:
	var parts: PackedStringArray = []
	for civ in db.civilizations.ids:
		parts.append("%s: %s Bonuslar: %s." % [db.civilizations.names[civ], db.civilizations.descriptions[civ],
				UiText.civ_bonuses_text(db, civ)])
	return ("Yeni oyunda medeniyetini seçersin; çevrimiçide her oyuncu kendininkini seçer. Binaların işleri ve görevler "
			+ "aynıdır, birlikler ve bonuslar farklıdır. Senin medeniyetin: %s.\n" % Civilizations.name_of(db,
			GameState.data.civilization)) + "\n".join(parts)


static func _requirement_text(db: GameDb, unit_ids: Array[String]) -> String:
	if unit_ids.is_empty():
		return ""
	var unit := db.units[unit_ids[0]]
	var parts: PackedStringArray = [UiText.requirements_text(db, unit.requires)]
	if not unit.requires_title.is_empty():
		parts.append("%s unvanı" % Titles.title_name(db, unit.requires_title))
	return ", ".join(parts)


## Kuşatma Atölyesi, koçbaşı ve mancınık (Siege; sayılar veriden).
static func _siege_text(db: GameDb) -> String:
	var b := db.balance
	return ("Kuşatma Atölyesi'nde (Merkez Konak 5, Silahhane 3) Koçbaşı, 5. seviyesinde Mancınık eğitilir. Koçbaşılar "
			+ "savaş başlamadan hedefin Surunu döver: Sur'u L seviyesinden bir aşağı indirmek %d + %d × L koçbaşı ister "
			+ "(Sur 5'ten 4'e 7, Sur 10'dan 9'a 12); savaş düşmüş Surla yapılır, saldırı kaybedilse de yıkım kalır. "
			+ "Oyuncu köylerinde kasabanın Surunu, rakip beyliklerde surun kendisini yıkar; rakibin suru her %s oyun "
			+ "saatinde bir seviye onarılır. Mancınıklar saldırıyı kazanırsan sağ kalanlarıyla oyuncu köyünde bir binayı "
			+ "aynı hesapla vurur; hedefi gönderirken seçersin (köyde yoksa rastgele bir bina). Sur'u mancınık vurmaz, "
			+ "Merkez Konak 1'in altına inmez; yıkılan binada süren inşaat yeni seviyeden devam eder. Kuşatma birimleri "
			+ "yavaştır, ganimet taşımaz; obalarda ve vahalarda sur olmadığı için yalnızca askerdir.") % [
			b.siege_units_base, b.siege_units_per_level, UiText.decimal(b.siege_rival_repair_hours)]


## Hayvancılık (Livestock, Workshop): sayılar livestock.json'dan.
static func _livestock_text(db: GameDb) -> String:
	var l := db.livestock
	var homes := PackedStringArray()
	for b in db.buildings_with_effect("herd"):
		homes.append("%s (%s)" % [b.name, ", ".join(Array(b.effects["herd"]).map(func(a: String) -> String:
				return l.name_of(a).to_lower()))])
	var start := PackedStringArray()
	for a in l.ids:
		if int(l.animals[a]["start"]) > 0:
			start.append("%d %s" % [int(l.animals[a]["start"]), l.name_of(a).to_lower()])
	var births := PackedStringArray()
	var products := PackedStringArray()
	for season in db.seasons.seasons:
		births.append("%s ×%s" % [str(season["name"]).to_lower(), UiText.decimal(float(l.season_births.get(str(season["id"]), 1.0)))])
		products.append("%s ×%s" % [str(season["name"]).to_lower(), UiText.decimal(float(l.season_products.get(str(season["id"]), 1.0)))])
	var users := PackedStringArray()
	for unit_id in db.units_of(db.display_civ):
		var cost := db.units[unit_id].animals
		for animal: String in cost:
			users.append("%s %d %s" % [db.units[unit_id].name, cost[animal], l.name_of(animal).to_lower()])
	var oxen := PackedStringArray()
	for k in l.field_oxen_by_level.size():
		oxen.append(str(l.field_oxen_by_level[k]))
	var sheep: Dictionary = l.animals[l.slaughter_animal]
	var yields := PackedStringArray()
	for id: String in l.slaughter_yield:
		yields.append("%d %s" % [l.slaughter_yield[id], l.product_name(id).to_lower()])
	var foods := PackedStringArray()
	for food_id in l.food_ids:
		var f: Dictionary = l.foods[food_id]
		foods.append("%s (%d et + %d tahıl, +%d can)" % [str(f["name"]), int(f["et"]), int(f["crop"]), roundi(float(f["heal"]))])
	var milk_price := int(l.products.get("sut", {}).get("sell_gold", 0))
	return ("Her köyün kendi sürüsü vardır; yeni köy %s ile başlar. Barınaklar: %s. Hayvanlar saatte barınağın seviyesine "
			+ "göre doğar, kapasiteye kadar; doğum mevsime bağlıdır (%s). Koyunlar yıl boyu saatte %s tahıl yer ve %s süt "
			+ "verir (ürünler mevsime göre: %s); öküz ve at kışın tahıl yer. Tahıl biterse önce hayvanlar ölür. ") % [
			", ".join(start), ", ".join(homes), ", ".join(births), UiText.decimal(float(sheep["upkeep"])),
			UiText.decimal(float((sheep["products"] as Dictionary).get("sut", 0.0))), ", ".join(products)] \
			+ ("Ağıl'da koyun kesilir: her biri %s verir; süt, deri ve et Ağıl'ın seviyesine göre birikir. Tarla "
			+ "yükseltmesi öküz harcar (seviye 1–10: %s). Eğitimde birim başına: %s. Tabakhane deriden kahramana zırh, "
			+ "miğfer, kalkan, çanta ve ayakkabı yapar (Genel, Sıradan, Nadir, Seçkin dereceler binanın 1, 4, 7, 10. seviyesinde). Aşhane "
			+ "etten yemek pişirir: %s; yemek çantaya gelir, kahraman yer. Çarşı'da %d'luk partilerle süt (%d altın) ve "
			+ "hayvanlar satılır. Saldırıyı kazanan sürünün %%%s'ini sürüp götürür.") % [", ".join(yields),
			" / ".join(oxen), ", ".join(users), ", ".join(foods), l.sell_batch, milk_price, UiText.percent(l.loot_share)]


func _section(title: String, text: String) -> void:
	var heading := Label.new()
	heading.text = GameState.civ_text(title)
	heading.theme_type_variation = &"EyebrowLabel"
	_body.add_child(heading)
	var body := Label.new()
	body.text = text if title == "MEDENİYETLER" else GameState.civ_text(text)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(body)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	_body.add_child(gap)


## Saray (ruler etkili bina), seçkin birlik ve hükümdarlar; adlar veriden (oyuncunun medeniyetine göre).
func _palace_text(db: GameDb) -> String:
	var b := Rulers.building(db)
	if b == null:
		return ""
	var s := GameState.data
	var names := PackedStringArray()
	for ruler_id in Rulers.ids(db, s):
		names.append("%s (%s)" % [Rulers.name_of(db, ruler_id), UiText.ruler_effects_text(db, ruler_id)])
	var elite := PackedStringArray()
	for unit_id in Training.units_trained_at(db, b.id, s.civilization):
		elite.append(db.units[unit_id].name)
	return ("%s yalnızca başkentte kurulur (Merkez Konak %d). Seçkin askeri (%s) burada yetişir. %d. seviyeden "
			+ "itibaren hükümdarları birer birer yetiştirirsin, her biri kalır. Başkentten çıkan yağma seferine "
			+ "katılabilirler (gönderirken \"… katılsın (hükümdar)\"): savaş güçlendirmeleri yalnızca katıldıkları orduda, "
			+ "diğerleri her yerde geçerlidir. Ordularının hiçbir askeri sağ kalmazsa düşerler; Sarayda aynı bedel ve "
			+ "süreyle yeniden yetiştirilirler. Hükümdarlar: %s.") % [
			b.name, int(b.requires.get("konak", 0)), ", ".join(elite), Rulers.unlock_level(db), "; ".join(names)]
