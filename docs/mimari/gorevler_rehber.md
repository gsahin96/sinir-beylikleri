# Bitmiş oyun hissi: görevler, rehber, açılış ekranı, tur sonu

> CLAUDE.md'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen; bölüm numaraları korunur.
> Bu konudaki kararlar burada güncellenir; CLAUDE.md'deki dizin satırı gerekirse düzeltilir.

### 4.27 Bitmiş oyun hissi (oyun planı adım 6; uygulandı)
- **Kararlar (Onur, 2026-12-05):** açılış ekranı var; görevler oyunun sonuna kadar uzar (q11–q17); rehber kartı sağ panelin üstünde; Nasıl Oynanır sayfası; tur sonu penceresi; **test araçları Onur denemeyi bitirince kapatılacak** (`balance.test_tools: false`, arkadaşlara vermeden önce).
- **Görevler:** yeni koşul türleri `title` (unvan), `villages` (köy sayısı), `regions` (tutulan bölge). q11 Zaim 1.000 · q12 Konak 8 1.200 · q13 ikinci köy 1.500 · q14 Alaybeyi 1.500 · q15 Subaşı 2.000 · q16 ilk fetih (1 bölge) 3.000 · q17 Sancakbeyi 3.000 (her kaynaktan). `Quests.current` (ödülü alınmamış ilk görev), `Quests.number`. **Ara görevler (Görkem onayladı, 2026-12-06):** toplam 42 görev; q18–q42 mevcutların arasına yerleşir (dosyadaki sıra = rehber sırası; kimlikler kayıtta `quests_claimed`, değiştirilmez): Ambar, Sığınak, Vali, tüm Ormanlık/Kil Ocağı/Demir Madeni 2, 3 Gözcü, ilk macera, baskın püskürtme, Pazar, ilk takas, 10 Kılıç Ustası, Hamam, kahraman 5, Değirmen, Ahır, 5 Akıncı, Silahhane, donanım 1, tabi beylik, Depo 8, 2 vaha, 3 köy, 3 bölge, Beylerbeyi (ödüller 150 → 5.000). Yeni koşul türleri `governor` (herhangi bir köyde vali), `hero_level`, `research_level` (herhangi bir birliğin donanımı), `vassals` (`Quests.own_vassals`: kendi köylerine bağlı tabi beylik); yeni işaretler `raid_repelled` (`Raids.resolve`, eşkıya baskını kazanıldı), `traded` (`Market.trade`), `adventure_done` (`Adventures`, macera sonuçlandı). **Bina görevleri (Görkem'in kuralı, 2026-12-06):** her bina ilk kurulduğunda ve 3. seviyede görev ödülü verir (q43–q58 eksikleri tamamladı; toplam 58 görev; aşamalı sabit ödül: Sur 200, üretim binaları kurulum 700, seviye 3: Sığınak 250, Depo/Ambar 300, Kışla/Pazar 400, Hamam 700, Ahır/Silahhane 900, üretim binaları 1.000). Yeni bina eklenince bu iki görev de eklenmeli; `test_every_building_has_build_and_level3_quests` yakalar. Macera görevi (q25) yalnızca haritadaki macera karelerini sayar (vaha/oba saldırısı değil); rehberin "Göster"i haritada ilk macerayı seçer. **Görev kategorileri (Görkem'in isteği, 2026-12-06):** `quests.json › categories` (İnşaat, Ekonomi, Askerî, Kahraman, Yükseliş) ve her görevde `category` (`QuestDef.category`, `GameDb.quest_category_ids/names`; bina/vali → İnşaat, arazi/takas/vaha → Ekonomi, birlik/keşif/oba/baskın/donanım/tabi → Askerî, kahraman → Kahraman, unvan/köy/bölge → Yükseliş). **Kahraman görevleri (Görkem onayladı, 2026-12-06):** q59 Beyin adı (`hero_named`) 100, q60 İlk puan (`hero_points` 1) 200, q61 Beyle ganimet (işaret `hero_camp_won`: kahramanın katıldığı seferde oba yağmalandı) 400, q62 Maceracı (`adventures` 5: sağ dönülen macera, sayaç `PlayerState.counters["adventures"]`, kayıtta `counters`, eksikse 0; kayıt sürümü değişmedi) 600, q63 Usta bey (seviye 10) 1.500, q64 Efsanevi bey (seviye 15) 3.000. **Ekonomi görevleri (Görkem onayladı, 2026-12-06):** q65 tüm Tarlalar 2 (250), q66–q69 bir Ormanlık/Kil Ocağı/Demir Madeni/Tarla 5 (600; ilgili üretim binasının görevinden hemen önce), q70 Tüccar 10 takas (`trades`, sayaç `Market.COUNTER`) 800, q71 Toprak beyi (`fields_all` 5: bir köyün 18 arazisinin hepsi) 1.500, q72 Üçüncü vaha (3 ilhak) 2.500. **Görev zincirleri (Görkem'in isteği, 2026-12-06):** aynı binanın/birliğin/arazi türü+kipin/sayacın/unvanın görevleri zincirdir (`Quests.chain_key`, eşik `chain_threshold`); bir adım, zincirdeki daha düşük eşikli adımların hepsinin ödülü alınınca görünür (`Quests.is_available`; Görevler sayfası gizler, rehber ve rozet saymaz, `check_claim` → `FAIL_LOCKED`). Her binaya seviye 5 görevi eklendi (q73–q86; Sığınak/Depo/Ambar 500, Sur/Kışla/Pazar 700, Konak 800, Hamam 1.000, Ahır/Silahhane 1.200, üretim binaları 1.500): zincir kurulum → 3 → 5 (Depo'da → 8). Toplam 86 görev; `test_every_building_has_build_and_level3_quests` seviye 5'i de ister. **Genişletilmiş zincirler (Görkem onayladı, 2026-12-06):** q87–q148 (62 görev, hepsi listede Beylerbeyi'nden önce; rehber ana yolu önce gösterir, Görevler sayfasında açıldıkları an görünür): birlik sayıları (Mızrakçı 10/15/25/50/100, Gözcü 5/10/20, Kılıç 20/30/50/100, Akıncı 10/20/40/75, Subaşı 3; ödül = 0,6 × birliğin ortalama maliyeti × adet), sayaçlar (yeni koşul `counter` + `QuestDef.KNOWN_COUNTERS`; `camps_won` 3/10/25, `scouts` 5/15, `raids_repelled` 3/10; `Quests.count`), donanım 3/5/10, tabi 2/3, arazi türleri 8 ve 10, tüm araziler 8/10, takas 25/50, en yüksek seviyesi 10 olan binalara 8 ve 10 (ödül = 0,6 × o seviyenin ortalama maliyeti), kahraman 20, macera 10/25. İşaret görevleri sayaç zincirinin ilk adımıdır (`Quests.FLAG_COUNTERS`: ilk oba → 3 oba …). Zincirde ödül azalmaz (her adım en az öncekinin 1,25 katı; test eder). **Kahraman ve Yükseliş zincirleri (Görkem onayladı, 2026-12-06):** kahraman seviye 2/3/4 (150/250/400; ilk macera görevinin arkasında), puan dağıt 5/10/20, kahramanla oba yağma 5/15 (sayaç `hero_camps`; `hero_camp_won` işareti ilk adım), nüfus 50/150/250/400/500/800 (yeni koşul `population`: tüm köylerin toplamı), köy 4/5/6, bölge 2/4/5, Zafer Puanı 10/50/100 (yeni koşul `vp`). Toplam 171 görev. Görevler sayfasında sekmeler (Tümü + kategoriler, "alınan/toplam" ve alınabilir ödül sayısı ●); rehber kartında kategori adı. Rehber sırası değişmedi. Rehber kartının "Göster"i yeni türlerde ilgili binayı (etkiden: `governor_plan`, `unit_upgrades`, `trade_rate`, `defense`) veya Ordu sayfasını açar. Görevler sayfası kaydırılır ve "Rehberi göster/gizle" düğmesi var.
- **Araştırma sekmesi (Görkem'in isteği, 2026-12-11):** yeni kategori `arastirma` "Araştırma"; donanım görevleri
  (q36, q111–q113) ve İlk araştırma (q178) buraya taşındı; yeni görevler q193–q198 araştırma ağacı toplamı 3 / 6 / 10 /
  20 / 35 / 60 (800 → 5.500), q199–q203 ibadethane güçlendirmesi (yeni koşul `blessing_level`: bir köyde bir
  güçlendirme bu seviyede, ibadethanenin seviyesiyle sınırlı) 1 / 3 / 5 / 8 / 10 (700 → 4.000), q204–q207 güçlendirme
  toplamı (yeni koşul `blessing_total`, `Quests.blessing_total`: tüm köyler) 4 / 12 / 24 / 40 (900 → 6.000). Ödüller
  Claude'un önerisi (zincir kuralına uygun; Görkem değiştirebilir). Rehber "Göster"i ibadethaneyi seçer; vali ve zorluk
  aracı yeni koşulları bilir (`AutoBuild`, `tools/quest_difficulty.gd › _blessings`). Toplam 207 görev; Elçilik'in 5 görevi (q172–q176) 2026-12-12'de kalktı: 202.
- **Rehber en kolaydan en zora (Görkem'in isteği, 2026-12-07; önceki elle düzenlemenin yerini aldı):** sıra
  `tools/quest_difficulty.gd`'nin tahmini oyun gününe göre (görevi yeni oyundan karşılamak için en az kaynak:
  hedef + gereksinim zinciri, unvan nüfusu için en ucuz seviyeler, gerekirse yeni köyler, ordular (hedefi 2 kat güçle
  yenen en ucuz birlik), araştırma/takas bedelleri; tempo ölçümünün nüfus kilometre taşlarıyla güne çevrilir; süre
  kapıları: macera ~4,5 sa (ilki yürüyüş kadar), baskın aralığı, ZP günde 2; köy/bölge görevi hakkı veren unvandan
  önce bitemez). `tools/quest_order.gd` (`-- --sorted` gösterir, `-- --write` quests.json'ı dizer; metin aynen
  korunur) sıralar ve gereksinim/zincir kısıtlarını korur. `test_guide_is_sorted_by_difficulty` denetler: **yeni görev
  ekleyince `--write` çalıştır.** İlk görevler: Beyin adı, İlk puan, Vali, Saklı hazine, İlk macera, …; Bereketli
  tarlalar 19., Zaim 140., en sonda Zafer Puanı 100. Kimlikler değişmedi.
- **Rehber sırası denetimi (Görkem'in isteği, 2026-12-06):** rehber ödülü alınmamış ilk görevde takıldığı için sıra gelişmeye uygun olmalı. Düzeltilenler (kimlikler aynı, yalnızca sıra): İlk puan (q60) en başa, Bey 3–4 (q150–151) Tecrübeli bey'in önüne, Merkez Konak 5 (q79) Hamam ve üretim binalarından önce, Kışla 5 (q77) Ahır'dan önce, Tüccar (q70) Pazar 5'ten sonra, Elçilik 5 (q174) Elçilik 3'ün arkasına, Usta/Efsanevi bey (q63–64) kahraman zincirinin sonuna, Merkez Konak 10 (q128) Subaşı'dan önce, Üçüncü vaha (q72) Konak 10'un arkasına. `test_guide_order_respects_requirements` bina/birlik görevlerinin bina ve arazi gereksinimlerinin listede daha önce karşılandığını denetler (yeni görev eklerken sıraya dikkat).
- **Rehber kartı** (`guide_card.gd`, `hud.tscn › Right/GuideCard`): "REHBER · GÖREV n / N", başlık, açıklama; "Göster" koşula göre ekrana geçer ve seçer (arazi: o türün en düşük alanı; bina: binası; birlik: eğitim binası; unvan: Sıralama; deri eşya (`crafted`) Tabakhane, yemek (`cooked`) Aşhane
  (Görkem 2026-12-21: haritaya atıyordu); diğerleri: harita); tamamlanınca "Ödülü al (+N her kaynak)"; × gizler (`GameState.request_set_guide_hidden`, EventBus `guide_changed`).
- **Açılış ekranı** (`title_screen.gd`, HUD'un son çocuğu, karartma rengi sahnede): kayıt özeti (köy, unvan, turun günü, ZP), "Devam et" (ilk açılışta "Başla"), "Kayıtlı oyunlar" (§4.10), "Nasıl oynanır", "Yeni oyun" (şu anki oyunu kayıtlı oyunlara kaldırır); açıkken klavye kısayolları dünyaya geçmez; oyun gerçek zamanlı olduğu için zaman akar.
- **Nasıl Oynanır** (`help_page.gd`, `PAGE_TABS` içinde `help`): kaynaklar ve araziler, köy ve binalar, ordu ve harita, rakip beylikler, köyler ve unvanlar, Zafer Puanı ve tur, kısayollar; sayılar veriden (rakip sayısı, tur günü, unvan adları, Göçer/Subaşı şartları). Açılış ekranından ve Ayarlar › Yardım'dan; ilk yeni oyunda bir kez kendiliğinden (`GameStateData.help_seen`, `GameState.request_mark_help_seen`).
- **Tur sonu penceresi** (`round_end_window.gd`, EventBus `round_ended` ile; artık Sıralama sayfası kendiliğinden açılmıyor): "Kazandın!" / "X kazandı", "N beylik arasında n. oldun · ZP", özet (unvan, köy, nüfus, bölge, saldırı/savunma puanı); "Sıralamaya bak", "Oynamaya devam et", onaylı "Yeni tur başlat". **2026-12-13'ten beri (Görkem): biten oyunun sayfası** — oyun bitince dünya durur ve sayfa oyunun önünde kalır (her durum yüklenişinde `Victory.is_finished` ise; Esc kapatmaz): arkada anasayfanın taş salonu, parşömen kartta kazanan medeniyetin köy çizimi, amblemi, "Kazanan: <medeniyet>", "Kazandın!" / "X kazandı", "30 oyun günü sonunda N Zafer Puanı" ve yalnızca "Anasayfa". Biten oyunda valinin "Sen yokken" penceresi açılmaz.
  **Yeniden (Görkem'in isteği, 2026-12-11; valinin "Sen yokken" penceresi gibi):** solda kazanan medeniyetin amblemi
  (`UiText.winner_civ`), "Kazanan medeniyet: X" (`UiText.standings_row_civ`: oyuncu medeniyeti, rakipte "Roma (Roma
  şehri)", ittifakta üyelerin medeniyetleri), bölümler `UiText.round_summary_sections`: Sonuç (kazanan, yerin, ilk
  beş), Turun özeti (süre, hız, harita, bölge, oyuncu ve rakip sayıları, baskınların bittiği), Senin turun (unvan,
  köy, nüfus, bölge, puanlar, kahraman, tamamlanan görev). Sıralama satırlarında oyuncunun da `civ`'i (eski
  kayıtlarda oyuncunun kendisinden). **Tur bitince eşkıya baskınları ve rakip saldırıları sona erer**
  (`Victory.end_hostilities`: her oyuncunun baskınları ve rakip saldırıları kapanır, yoldaki ordular döner; Ayarlar'da
  iki düğme tur bitince kilitli). Test `test_victory.gd › test_round_end_stops_hostilities`.
- Kayıt **v19** (`guide {hidden, help_seen}`; v18'den göçte rehber görünür, yardım görülmüş sayılır).

### 4.49 Anasayfa, oyundan anasayfaya dönüş, oyunu durdurma (Görkem'in isteği ve kararları, 2026-12-13; uygulandı)
- **Anasayfa:** `TitleScreen` artık oyunun önünde yarı saydam değil, tam ekran: Görkem'in verdiği boş taş salon /
  harita masası resmi (`art/gemini/anasayfa_arka_plan.jpeg` → `assets/ui/anasayfa.jpg`, `tools/anasayfa_resmi.py`
  boyutlandırır). **Menü sol üstte** (Görkem'in isteği; ilk denemede ortada kart vardı, beğenilmedi): oyunun adı, son
  oyunun özeti ve düğmeler: Yeni Oyun, Kayıtlı Oyunlar, Çevrimiçi Oyna, Ayarlar, Nasıl Oynanır, (çevrimiçide "Oyuna
  dön" ve "Tek oyunculuya dön"), **Çıkış** (kaydedip kapatır). **"Devam et" yok; açılışta bütün oyunlar kapalı** (Görkem,
  2026-12-13): `Main._ready` oynanmış son oyunu yüklemeden olduğu gibi kayıtlı oyunlara kaldırır
  (`SaveSystem.archive_current(null)`; dondurulur, kapalıyken geçen süre açılınca işlenir) ve arkada oynanmamış boş bir
  oyun kurar (`boot(..., {"quiet": true})`, listede görünmez). "Oynanmamış" = `GameState.is_fresh_state`: tek köy,
  nüfus ≤ 1, süren inşaat, eğitim, sefer ve asker yok (geçen süreye bakılmaz; yoksa bekleyen boş oyun zamanla listeye
  düşerdi). Kayıtlı Oyunlar en son oynanış tarih ve saatine göre; her satırda **Aç** ve **Sil** (oyundan anasayfaya
  dönüldüyse açık olan oyunda Aç yalnızca anasayfayı kapatır, Sil `GameState.request_delete_current`: çöp kutusuna,
  yerine boş oyun). Anasayfadaki **Ayarlar yalnızca görüntü ve ses**; oyuna özgü ayarlar (köy adı, hız, baskınlar,
  rakip saldırıları, yeni oyun, test araçları) oyunun içindeki Ayarlar'da (`SettingsPage.embedded` gizler). Medeniyet
  seçim ekranında da Geri sol üstte, oklu tahta düğme (`CivSelectScreen._back`, çizimin başlığının altında,
  `BACK_POSITION`); ONAYLA'nın yanındaki GERİ kalktı. Kart genişliği 780 (kurulumun hız seçenekleri tek sırada).
- **Nasıl Oynanır kısa özeti (Görkem'in isteği, 2026-12-13):** `HowToPlay` (`scripts/ui/how_to_play.gd`), tıklayarak
  geçilen altı sayfa: Giriş (amaç: tur sonunda en çok ZP; ZP bölge merkezlerinden), Gelişme (ekonomi, askerî güç ve
  fetih, diplomasi: tabiiyet, takım, hükümdar), Sonuç (tur sonu, unvanlar). Her sayfada oyunun kendi çizimleri
  (Osmanlı binaları `assets/buildings/osmanli/*_3.png`, asker çizimleri `assets/figures/`, şehir `sehir_osmanli.jpg`);
  tur süresi veriden. ‹ Önceki / Sonraki › (← → tuşları), son sayfada "Bitir"; "Ayrıntılı kılavuz" eski uzun metni
  açar (başlıkta "Kısa özet" geri getirir). Hem anasayfada hem oyunun içindeki Nasıl Oynanır'da (`HelpPage`).
- **Genel Bakış anasayfada:** menüde "Genel Bakış" (Nasıl Oynanır'ın altında); `OverviewPage` `embedded` kipinde
  kartın içinde, kart genişler (`WIDE_CARD_WIDTH` 1180). Medeniyet seçiciyle tüm medeniyetlerin askerleri, binaları,
  hükümdarları ve kahramanı görülür. Kartın Geri'si önce sayfa içi geçmişte döner (`can_go_back` / `go_back`), sonra
  menüye; oyunun sekmelerine götüren düğmeler (Silahhane, Medrese, Kahraman sekmesi) anasayfada kapalı. Kartın
  temasında `TooltipLabel` açık renk (Label'ın koyu mürekkebi ipuçlarına geçip okunmuyordu).
- **Çevrimiçi dünyalar Kayıtlı Oyunlar'da (Görkem, 2026-12-13):** liste tek kişilik oyunlarla bu bilgisayardaki sunucu
  dünyalarını (`ServerSettings.list_worlds`) birlikte, en son oynanan önde gösterir; satırın başında "Tek kişilik" /
  "Çevrimiçi". Çevrimiçi satırda Aç (dünyayı şu anki yapar, sunucu kurma panelini "Devam ettir" seçili açar) ve Sil;
  sunucu çalışıyorsa dokunulmaz, uyarı yazılır. `HostPanel` artık listeyi göstermez; "Devam ettir" / "Yeni dünya kur"
  seçiminin altında ne olacağı yazar (`_choice_note`); çevrimiçi kutudaki "Oyun kur" yeni dünya seçili açar. **"Yeni
  dünya kur çalışmıyor":** port doluyken (eski sunucu penceresi açık) "Sunucuyu başlat" yeni dünya yerine eski
  sunucuya sessizce bağlanıyordu; artık yeni dünya seçiliyken durur ve önce o pencereyi kapatmasını söyler.
  "Kaç arkadaş" yalnızca yeni dünyada (kayıtlı dünyada davet kodu üretilmez; hesaplar zaten var).
- **Katılınan çevrimiçi oyunlar Kayıtlı Oyunlar'da (Görkem, 2026-12-13):** arkadaşlar ilk kez "Çevrimiçi Oyna"dan girer
  (adres, ad, şifre, davet kodu); giriş başarılı olunca (`net_status "online"`) bilgiler ve oyunun özeti
  `user://client.cfg › joined`'a yazılır (**şifre dahil, düz metin, yalnızca bu bilgisayarda**; Görkem onayladı, 2026-12-13;
  `TitleScreen._remember_joined`). Listede "Çevrimiçi · <başkent> · <medeniyet>", "sunucu … · adın …"; Aç aynı
  bilgilerle yeniden bağlanır (`_on_connect`), Sil kaydı unutur (sunucudaki oyun durur). Bu bilgisayardaki sunucuya
  (127.0.0.1) girişler listelenmez, o dünya zaten sunucu dünyası satırı olarak görünür.
- **Lobi anasayfanın kartında (Görkem, 2026-12-13):** `LobbyScreen` artık `VBoxContainer` (tam ekran yarı saydam
  katman değil; `hud.tscn`'den kalktı), `TitleScreen` kartında geniş açılır (`_open_lobby`: `lobby_changed`, katılanın
  "lobby" durumu, kurucunun `HostPanel.finished`'i). Kartın Geri'si lobiden ayrılır (`LobbyScreen.leave_lobby`).
- **Tek oyunculu kurulum seçim ekranında (Görkem, 2026-12-13):** medeniyet seçim ekranında ONAYLA kartı ikinci adıma
  geçirir (`CivSelectScreen._show_setup_page`): başlık (medeniyet) ve köy çizimi kalır, altında oyun modu, hız ve harita
  (`GameSetupForm.show_civ = false`; koyu karta göre tema, iri yazı, tahta seçenekler), gerekirse "şu anki oyunun
  Kayıtlı Oyunlar'a kaldırılır" notu ve BAŞLA (`start_requested(options)` → `TitleScreen._start_with_options`).
  Sancaklar bu adımda gizli; Geri özete döner. Kart kurulumu (`_setup_box`) tek oyunculuda artık kullanılmaz.
  Seçim ekranının çizimi ekranı **kaplar** (yanlarda boşluk kalmaz; kart/sancak/Geri ekranda sınırlanır). Çizime
  gömülü başlıklar kaymasın diye dikeyde taşan kısım yalnızca alttan, yatayda iki yana bölünür ama soldan en fazla
  sol başlık (`TITLE_LEFT`) kesilmeyecek kadar kırpılır. Kart ölçüsü ertelenir (`_set_card_width` → `_fit_card.call_deferred`): aynı menü düğmesine ikinci kez
  basınca kart boşken ölçülüp yalnızca Geri kadar kalıyordu.
- **Temsili köyler (Görkem'in Gemini çizimleri, 2026-12-13):** `tools/temsili_koy.py` `art/gemini/*_temsili_köy.jpeg` ve
  `sehir_osm.jpg`'nin gri zeminini saydam yapıp kırpar → `assets/ui/sehir_<civ>.png` (`civilizations.json › preview`,
  Nasıl Oynanır'ın ilk sayfası). Seçim kartında önizleme 330 px (kart uzadı, `CARD_RECT`), sancaklar sol altta
  (`BANNER_POSITION`); `tools/secim_resimleri.py`'nin bulanık bölgeleri buna göre (kart 0,04–0,985; alt bant solda
  0'dan). **Stil Görkem'in örneğinden**
  (`art/gemini/kayıtlı_oyunlar_menüsü_örnek_görsel.jpeg`; `tools/anasayfa_resmi.py` keser): menü düğmeleri tahta
  (`assets/ui/tahta_dugme.png`, üstüne gelince `tahta_dugme_acik.png`; `StyleBoxTexture`, başlıklar gerilmez), paneller
  tahta çerçeveli, köşeleri demirli parşömen kart (`assets/ui/parsomen_kart.png`, dokuz parça; örnekteki yazılar medyan
  süzgeciyle silinir, kenar şeritlerine yalnızca temiz dar dilim girer); kartın içinde tahta düğmeler, koyu mürekkep
  yazılar (`TitleScreen._card_theme`). Yeni oyun / kayıtlı oyunlar / çevrimiçi / **Ayarlar ve Nasıl Oynanır** (sayfalar
  `embedded` kipinde kartın içinde; "×" ve Esc `closed` yayınlar, oyunun içine geçilmez) menünün sağında kart olarak
  açılır (`_set_card`: yeni panel açılınca öncekiler kapanır), menü hep görünür. **Geri** (Görkem, 2026-12-13): her
  panelde kartın sol üstünde tek oklu düğme (`_card_back`, simge `assets/icons/back.svg`; `_go_back`: sunucu kurma
  formundan çevrimiçi girişe, diğerlerinden menüye; Esc de); panellerin kendi Geri / Vazgeç / × düğmeleri kalktı. Arkadaki oyun görünmez (renk opak).
  Oyun yine açılışta yüklenir (özet için), zaman akar.
- **Oyundan anasayfaya:** üst çubukta "Anasayfa" (`EventBus.home_requested` → `TitleScreen._show_main`); kayıtlı
  oyunlara geçmek için Ayarlar › Yeni oyun › Geri yolu gerekmez. Çevrimiçide anasayfa bağlantıyı koparmaz
  ("Yeniden bağlan" / "Tek oyunculuya dön" eskisi gibi).
- **Durdurma** (`core/Pause`): Ayarlar'da (2026-12-15 öncesi üst çubukta) "Durdur" / "Devam et" (tek oyunculuda; çevrimiçide yalnızca kurucu) ve
  durdurulmuşken altında kırmızı şerit (`PauseBanner`, kurucuda "Devam et" düğmesi). **Kararlar:** durdurulmuşken her
  şey kilitli (oyun komutları `Pause.FAIL_PAUSED`; `Pause.ALLOWED_WHILE_PAUSED`: köy geçişi, raporları okundu sayma,
  yardım/rehber; yönetici komutları serbest), zaman yalnızca "Durdur"la durur: anasayfada ve oyun kapalıyken akar
  (çevrimdışı ilerleme aynen); durdurulmuş oyun kapatılıp açılınca yine durdurulmuştur (`GameState.boot` durma anına
  ilerletir). Kayıtta dünyada `paused_at` (oyun saati; 0 = akıyor) ve `host_player` (**kayıt v43**, eskilerde yok).
  Saat: `GameClock.now()` durdurulmuşken `data.paused_at` döner; devam edince `Pause.resume` saat kaymasını
  (tek oyunculuda `GameClock.offset`, sunucuda dünyanın `clock_offset`'i) gerçek saat + kayma = durduğu an olacak
  biçimde kurar. **Sunucu:** `ServerCore.game_now(real)` dünyanın saati (handle_message ve tick girişte çevirir;
  görüntülerin ve welcome'ın `server_time`'ı dünyanın saati), `{"t": "cmd", "cmd": "pause" | "resume"}`
  (`_pause_command`, yalnızca `Pause.can_control`; herkese görüntü, `pause_changed` ile dünya hemen kaydedilir).
  Kurucu: lobide kurucunun oyuncusu, lobisiz dünyada dünyayı kuran; kayıtta yoksa yapay zekâ olmayan ilk oyuncu
  (`Pause.host_id`). İstemci görüntüde durma durumu değişince saat kaymasını `server_time`'dan yeniden kurar ve
  `pause_changed` yayınlar. Durdurulmuşken reddedilen komutların hata bildirimleri gizlenir, yerine tek "Oyun
  durduruldu" uyarısı (`GameState._notify_paused`, `ToastArea`). Testler `tests/test_pause.gd`.
- **Kapalıyken ve anasayfadayken zaman durur (Görkem, 2026-12-15: "dün oyunu 14. günde kapatmıştım, bugün oyun bitmiş.
  Çarpıya veya anasayfaya basarak oyundan çıktığımda oyun zamanı dursun"):** önceden pencere kapanınca oyun
  kaydediliyor, sonraki açılışta kayıtlı oyunlara kaldırılırken dondurma anı olarak açılış anı yazılıyordu; aradaki
  süre işleniyordu. Şimdi kapanışta (`NOTIFICATION_WM_CLOSE_REQUEST`) kayda `closed_at` yazılır
  (`SaveSystem.save_state(state, true)`); `archive_current` dondurma anını ondan alır, doğrudan yüklenirse aradaki
  süre de düşülür. Anasayfaya dönünce (`EventBus.home_requested`) `GameClock.freeze()`: `now()` donduğu anı verir,
  otomatik kayıt donduğu anın saat kaymasını yazar (`saved_offset`); "Devam et" (`TitleScreen._close`) `unfreeze()`.
  Yeni durum yüklenince donma çözülür. Çevrimiçide dondurulmaz. Testler `test_saved_games.gd`.
- **Üst çubukta mevsim ve saat** (aynı gün, "ilkbahar ve saat yazısı net gözükmüyor"): ZP düğmesiyle aynı çerçeveli
  düğme ve saat simgesi.
- **Anasayfada ses ve sahne de durur (Görkem, 2026-12-15: "anasayfaya döndüğümde müzikler ve efektler durmuyor"):**
  `EventBus.home_requested`'te `Sound._set_game_paused(true)` (müzik, ortam ve vakit sesi `stream_paused`, efekt
  sesleri susar) ve `Main` `World.process_mode = DISABLED` (bulut, kuş, efekt, görünümler); `TitleScreen._close` →
  `EventBus.home_closed`: kaldığı yerden sürer. Müzik görünümler arasında zaten değişmiyor (medeniyet listesi,
  §4.29 sonu); parça yalnızca bitince sıradakine geçer (ölçüldü).
- **Kahraman kartı:** saldırı ve savunma simgeli çipte, büyük yazıyla; ipucu 360 px, 16 pt, üretim ipucunun renkleri.
- **Arazilerin üretim sayıları küçük** (Görkem: "çok büyük"): `EventFx.GAIN_PIXEL` 0,011 (0,022'den), alana 1,8 m.
- **Kayıtlı oyun açınca bitiyordu (Görkem, 2026-12-15: "turun 1. günü yazıyor ama açmaya çalıştığımda oyun direk
  bitiyor"):** anasayfadayken saat donuk (`GameClock._frozen_at`, bırakılan oyunun saati); kayıtlı oyun açılırken
  `SaveSystem.load_state` kaydı `GameClock.now()` ile, yani bu donmuş anla okuyordu. Açılan oyun kaldırıldığı günden
  bugüne ilerletiliyor, tur bitiyordu. Artık `load_state` önce donmayı kaldırır (`GameClock.clear_freeze`); oyunun
  saati kendi kaydından (`archived_at`) kurulur. Test `test_saved_games.gd › test_saved_game_opened_from_home_keeps_its_day`
  (düzeltmesiz başarısız olduğu denendi). Bu hatayla açılıp biten oyunlar geri gelmez.
- **Üst çubuk sadeleşti (Görkem, 2026-12-15: "üst menü çok kalabalık"):** "Durdur" ve hız seçici üst çubuktan kalktı;
  ikisi de Ayarlar'da ("Oyun hızı", "Oyunu durdur": Durdur / Devam et, yalnızca durdurabilen oyuncuya). Durunca
  şeritteki "Devam et" yerinde. Ayarlar'daki not düzeltildi (tek oyunculuda kapalıyken zaman durur).
- **Hareketli anasayfa (Görkem, 2026-12-15; Gemini Omni videosu `art/gemini/Candid_candles_storm_window_view_45670e84_t0.8-8.mp4`,
  1280 × 720, 7,2 sn):** `TitleScreen` durağan resmin üstünde `assets/ui/anasayfa.ogv`'yi sessiz ve döngüde oynatır
  (mumlar titrer, pencerede fırtına ve şimşek); anasayfa gizliyken durur (`visibility_changed`). Video olduğu gibi
  dönünce ilk ve son kare çok farklıydı (ölçüldü: komşu karelerin ~8 katı); `python tools/video_cevir.py <mp4>
  anasayfa --loop 1` ilk saniyeyi sona çapraz geçişle karıştırır (6,2 sn, dikişsiz; 1920 × 1080 Theora, 3,6 MB) ve
  ilk kareyi `assets/ui/anasayfa_video.jpg` olarak çıkarır: video varken durağan resim bu (Gemini'nin
  `anasayfa.jpg`'si biraz farklı kadrajlı, video başlarken sıçrıyordu; video yoksa yine o). Pencerede kare kare
  denetlendi. **Sesli (Görkem, aynı gün: "sesi de çalsın"):** `--sound` ile videonun fırtına sesi Vorbis olarak
  `.ogv`'nin içinde (döngüde aynı çapraz geçişle, `acrossfade`), `VideoStreamPlayer.bus` "Ambience": Ayarlar'daki
  "Ortam sesleri" ve "Genel ses" ayarlar; anasayfa gizlenince sesiyle durur (oyunun müziği anasayfada zaten duraklıyor).
  Dosya 3,7 MB. Kanala ses aktığı ölçüldü (Dummy ses sürücüsüyle tepe −14,7 dB).
- **Kapalıyken zaman durur, editörden durdurmada da (Görkem, 2026-12-16: "15. günde olan bir oyuna tıklayınca yine tur
  bitti"):** oyun Godot editöründen durdurulunca (ya da çökünce) kapanış bildirimi gelmiyor, kayda `closed_at`
  yazılmıyordu; açılışta kayıtlı oyunlara kaldırılırken dondurma anı o an sayılıyor, kapalı geçen süre oyuna
  ekleniyordu. `SaveSystem.load_state` artık saat kaymasını kaydın son anından kurar (`offset = last − şimdi`; son
  otomatik kayıt en çok 3 sn eski); `archived_at` / `closed_at` yalnızca `last`'ı olmayan çok eski kayıtlarda. Test
  `test_saved_games.gd › test_game_stopped_without_close_does_not_age`. Çevrimiçine lobiden geçişte anasayfa artık
  kapanıyor (`TitleScreen._close`, `home_closed`): yağmur sesi sürüyordu.
