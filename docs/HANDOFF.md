# Sınır Beylikleri — Devir Notu (HANDOFF)

Son güncelleme: 2026-12-22 · Durum: **v0.10.0 yayında: kayıt v63, 870 test geçiyor.** v0.9.0 (kayıt v58) ile uyumsuz:
arkadaşlar yeni zip'i indirmeli. Ayrıntılı özet CLAUDE.md §8.

**Bu dosya kısa tutulur** (~10 KB): yalnızca son 2–3 oturum, açık konular ve tuzaklar. Yeni oturum notu en üste eklenir;
eskiyen notlar `docs/handoff_arsiv.md`'ye taşınır (orada ayrıca eski oturum günlükleri, mimari özeti, autoload/çekirdek
sınıf listesi, hızlı başlangıç tablosu ve eski plan var). Okuma sırası: `CLAUDE.md` (çekirdek) → bu dosya → işe göre
`docs/mimari/<konu>.md` (dizin CLAUDE.md §4.9) → ilgili `scripts/core/` dosyası. Komutlar CLAUDE.md §4.8.

## Son oturumlar

### ▶ 2026-12-22 (2): görsel yenileme Faz 1 ve v0.10.0 (YENİ SOHBET BURADAN)

- **Görsel yenileme Faz 1 (§4.72):** Köy surunun dışında dokulu ağaçlar (CC BY, atıf `dist/OKUBENI.txt`), zemin, yol
  maskesi, MSAA ×4. Görkem'in kararı: şimdilik iki tarz birlikte, arkadaşlarına gösterecek; o istemeden Faz 2 yok.
- **v0.10.0:** paketten çıkan exe ile sunucu + beş ağ denemesi, istemci, pck'dan köy ve harita görüntüsü, v58 dünyasının
  v63'e göçü denendi. `qa_sim` (tohum 7, 12 gün): tek işaret `ai_hero_dead_not_reviving` (26): YZ'nin kahramanı
  diriltmenin kaynak bedelini biriktirene kadar ölü bekliyor (12 günde 15 diriltme).
- **Kararlar (Görkem):** performanstan kayıp yok birinci kural (eski ve yeni sürüm `koy_onizle --bench 1` ile dönüşümlü
  ölçülür; tek CPU ölçümü yanıltır); yalnız lisansı gösterilen hazır model kullanılır (verilen kaya, fidan ve öteki
  çalıların lisansı görünmüyor). Plan `docs/superpowers/plans/2026-12-22-visual-overhaul.md`, brif
  `art/görkem_oluşturdu/` (ikisi de yalnızca Görkem'in bilgisayarında, git'te değil).
- **Açık (görsel):** arkadaşların tarz görüşü; sur içi ağaçları ile dışarıdaki eski ot, çiçek, yeşil tarla sonbaharda
  yeşil kalıyor; uzak katmanın yüksek ağaçları yol ve köprü kenarını örtebiliyor (`far.tree_near_height` boş); mevsim
  geçişinde küresel renkler her karede yazılıyor; `"nature": {}` (boş blok) hata verir, silinmeli; gök efektleri
  ayarını kapatmanın testi yok (görüntüyle denendi). Başka bilgisayarda ölçülmedi.
- **Tuzaklar:** yaprak normali değişince kış görüntüsüne de bak (kar efekti normale göre örtüyor, orman kaybolmuştu);
  köyün yakın katmanı uzak katmanın nehrini `avoid_rivers` ile bilir.

### ▶ 2026-12-18 – 2026-12-22: Görkem'in hata listesi, çevrimiçi 3v3 hataları, QA denemesi

- **Ana sohbet, 2026-12-18 (3fdcc23):** gönderme penceresinde adet 100'e kırpılmıyor (satırlar yeniden kurulunca
  SpinBox'ın varsayılan üst sınırı); ilhak hakları bütün köylerin ortak havuzu (`World.annex_slots/annexed_count`);
  koçbaşı önizlemesi ("Sur 5 → 3"); İbadethane üretimi seviye başına %0,5 → %2; puan sıfırlama parşömeni (§4.71,
  kayıt v59).
- **Alt oturum "Çevrimiçi hataları" (2026-12-21, main'e commit; Görkem'in 3v3 + 5 YZ oyunundan):** başkalarının ZP'si ve
  savaş puanları görüntüde, bölge panelinde takımın nüfusu (9a9dd77); istemci saati anasayfanın donmuş saatine
  kurulmuyor; binaların tıklama şekli modelin kendisi; kahraman taşıması 50/seviye; sıradaki maceralar kahramanı bekler;
  taşıma oyun hızının karekökü kadar artar; raporda taşıma kırılımı; rehber Tabakhane/Aşhane'yi gösterir; vaha
  hayvanları her gün %10 artar, ilhak serbest bırakılır; YZ'ler gelişir, beylik orduları oyuncu başına; Pazar takas
  menüsü; YZ zorluğu lobide (Kolay/Normal/Zor); yalnızca başkentte kurulan binalar (Saray, Medrese, İbadethane, Ağıl,
  Tabakhane, Aşhane), kasabada sonraki köyün Suru 10; mancınık beylik seviyesini düşürür; **tabi etme kalktı** (yenilen
  beylik savunma askeri büyütür). Kayıt v63. Ayrıntılar ilgili `docs/mimari/` dosyalarının sonunda.
- **QA denemesi, 2026-12-22 (Görkem: "sen bir oyun kurup 3v3 deneyip hataları bul"):** `tools/qa_sim.gd` (ağsız 3v3 + 5
  YZ, 30 oyun günü, günlük tutarlılık/kayıt/görüntü denetimi; iz kipi ve `tools/qa_step.gd`) + çok ajanlı hata avı
  (5 bulucu, 5 şüpheci doğrulayıcı). Düzeltilenler (87cafa6, ayrıntı `cok_oyunculu.md` sonu): beylik ordusu okumada
  kırpılıyordu, sıfırlama parşömeni yazımı okumada siliniyordu, okumadaki altınlı iadeler kayboluyordu, sağ kalan
  olmadan sürü sürülüyordu, ilhak görevleri başkalarının ilhakını sayıyordu, takım bölge sütunu, keşif raporu, vali
  yağması vaha gücü, YZ'nin savunma birlikleriyle ve tek askerle yağması, yinelenen destek, "Serbest bırak" düğmesi.
  **Sunucuyu donduran döngü (ae2a063):** eşzamanlı yağma + teslimde önbellek yanlış köyde siliniyordu;
  `Simulation.MAX_EVENTS_PER_ADVANCE` sınırı eklendi.
- **Görkem'in kararları (689dfcb, ee94e6d):** bölge kuralı aynı (beylik ailesi tam nüfusla); YZ Göçmenle köy kurar
  (`Bots._settle`); takımlı oyunda takım arkadaşları aynı bölgede başlar (`Rivals._team_anchors`, yeni dünyalar); YZ
  kahramanı savunur ve altınsız dirilir; YZ'lere eşkıya baskını yok; YZ desteği küçük yağmaya gitmez, saldırı bitince
  döner; beylik saldırı oranı 1,1 → 1,5. QA sonucu (tohum 42): YZ'ler 20. günde 5'er köy, iki takım 5. günden beri kendi
  bölgesinde, 30 gün tutarsızlıksız.
- **Açık:** YZ'ler ortak saldırıya katılmıyor, beylik saldırılarına destek yollamıyor; köy sayısı artınca simülasyon
  yavaşlıyor (×2'de önemsiz, ×200'de hissedilebilir); başka oyuncunun köyü istemcide okunurken zararsız uyarılar.
  Oyunda elle denenmedi: Görkem sunucuyu ve oyunu yeniden açmalı, takımlı yeni dünya kurmalı.

### ▶ 2026-12-18 (5): v0.9.0 yayınlandı

- Zip 310 MB (pck 230 → 279 MB: dokular, Konak .glb). OKUBENI'ye ZP, altın/Çarşı, mevsimler, hayvanlar, kahraman
  eşyaları, turlu savaş ipuçları; kısayollar 1–9. Zip'in exe'siyle beş ağ denemesi geçti; istemci exe'si temiz açıldı;
  köy sürümün pck'sıyla (`godot --main-pack …pck <sahne>`, sürüm exe'si sahne yolu almıyor) gece çizildi.

### ▶ 2026-12-18 (4): sur içi bostan ve meyve bahçeleri

- Yeni Gemini modeli gelmediği için Görkem sur içinin boş kuşaklarını seçti (ev değil, bostan/bahçe/dekor):
  `orchard` dekor türü, 13 yeni öğe (`gorseller.md` §4.63 sonu). 822 test.

### ▶ 2026-12-18 (3): denetim, QA raporu, mimari 4–7 hataları, gerçekçi görsel yön

- **Denetim (`/ponytail-audit`) ve düzeltmeleri:** ağdan gelen sayılar ±1e9 ile sınırlı (`Commands._as_int`; dev
  `count` taşıp bedava kaynak veriyordu); kayıt yazımı hatayı denetler, yerel kayıt da `ServerStorage.write_json`'u
  kullanır, sunucu `world.json` yoksa `.tmp`'yi okur; ad başına 5 yanlış şifrede 60 sn kilit (`too_many_tries`);
  davet kodu artıkları silindi; birleşmiş iki worktree kaldırıldı.
- **Gemini QA raporu** (Görkem'in Antigravity denemesi; `Downloads/qa_swarm_report.md`): doğrulanıp düzeltilenler:
  turlu savaşta Hamam çift sayımı, keşif bilgisi oyuncuya göre (`MapSite.intel` oyuncu kimliği → bilgi, `intel_of`;
  **kayıt v58**), lobi `--teams 3v3`'ü korur, yetim beylik köyleri sıralamada, karşılıksız takas reddi, hesap adında
  İ/I/ı/i tek harf, **turlu savaşın süresi küçük taraftan** (Görkem: `Battles.battle_units` = küçük taraf × 2, en çok
  toplam). Denge bulguları (K-3 beylikler 3v3'te bölgeleri kilitliyor, Y-2 tüccar +3 arbitrajı, O-3 Ahır altını, O-4,
  O-5) **Görkem'in kararını bekliyor**; ölçülmedi.
- **Mimari tarama 4–7'de bulunan 14 hata** (dört alt ajan, ana oturum doğruladı): fetihte atölye işleri silinir,
  araştırma iadesi ödeyen köye (`ResearchJob/TreeJob.village_id`), bekleyen köy emri önbelleğe "hiç" yazılmaz, mevsim
  sınırı simülasyon olayı, beylik ordusu olayı hedefin sahibine, keşif/geri çekilme/destek bildirimleri, çevrimiçinde
  turlu savaş/tüccar/kamp duyuruları ve yerel tahminin görüntüden önce yetiştirilmesi, Çarşı çantası yemekleri çizer.
  Bilinen ve denenmemiş: çevrimiçi duyurular gerçek sunucuda; sürü büyümesinin önbelleği (kanıtlanmadı).
- **Görsel yön değişti (Görkem):** gerçekçi görünüm, hazır paket serbest (indirmeler onayla); **bütün çizimler ve 3B
  modeller Gemini (Antigravity) ile, Görkem bitince haber verir, Claude denetleyip oyuna alır** (CLAUDE.md §2.3).
  - Işık ve atmosfer (`gorseller.md` §4.69): gökyüzü ortam ışığı, AgX, SSAO/SSIL, glow, güneş sol üstten, yumuşak
    gölge, MSAA ×8. RX 6700'de köy 8,6 → 11,7 ms.
  - Yüzey dokuları (§4.69): ambientCG 13 CC0 doku, `surface.gdshader` (triplanar, palet rengine ayrıntı),
    `SurfaceTextures` (palet anahtarı → katman); binalar, arsa, sur, araziler, çimen zemin. Kiremit dokusu düz kare
    taş gibi: daha kıvrık bir doku denenebilir.
  - Araştırma belgesi `docs/ARASTIRMA_GERCEKCI_GORSEL.md` (lisanslar, paketler, yapay zekâ yolları).
  - **Merkez Konak .glb** (Gemini, §4.70): `GlbBuildingModel` + Blender betikleri; denetlendi, arsa rengi/dokusu düzeltildi.
    Sıradaki: Görkem'in yeni Gemini modelleri gelince aynı denetim (köyde gündüz/gece, aşamalar, arsa, ölçek).
- **Hata:** havada kalan arazi (`EventFx.build_done` yer konumunu saklıyor; `ortam_ses.md` sonu).
- **Araçlar:** `tools/koy_onizle.tscn` `--view fields|map`; `tools/doku_hazirla.py`. Görkem'in kaydına dokunmadan
  bakmak: `save.json`'un kopyası ayrı APPDATA'da (ana sahne açılışta kaydı kaldırır; en yeni `save.old`'u `activate`).
- **Görkem'e sorulacaklar:** QA denge bulguları; zayıf bilgisayarlar için "gelişmiş ışık" ayarı gerekir mi.

## Açık konular (2026-12-16)

- **Görkem'de:** son sohbetteki değişikliklerin oyunda denenmesi (özellikle çevrimiçi: turlu savaş, beylik gelişmesi,
  takım raporları, hayvancılık); Ağıl, Japon B grubu, dekor ve zemin çizimleri.
- **Denge izlenecek:** beyliklerin sabrı tükenince neredeyse eşit güçle saldırması (iki taraf ağır kayıp), beylik
  köyleri 15×15 haritada kalabalık olabilir (`rivals.json › growth`), vahaların büyümesi.
- **Feodal Japonya, Roma ölçeği, köy yaşamı, nehir** notları değişmedi (arşivdeki 2026-12-13 açık konuları).
- Yeni sürüm akışı: `test_tools` false → dışa aktar → `python tools/paketle.py <sürüm>` → zip'ten çıkan exe ile sunucu +
  istemci denemesi (`net_smoke`, `net_pvp_smoke`, `net_team_smoke`, `net_joint_smoke`, `net_lobby_smoke`) → push → GitHub Release (push ve sürüm kararı
  Görkem'in).

### 6.2 Diğer küçük açık konular
| Konu | Durum / öneri |
|---|---|
| Prototip fontları | Eklenmedi (indirme izin ister) |
| `UiText.with_locative` | İsim tamlamasında "n" kaynaştırmasını bilmez ("Tahıl Ambarıda") |
| Test araçları | Dağıtım öncesi `balance.json › test_tools: false` |
| Denge | Görkem oynadıkça gözlem toplanıp **öneri** olarak sunulmalı (kendiliğinden değiştirme) |

---

## 5. Çalışma yöntemi ve öğrenilen tuzaklar

- **Onur'un kaydını koru.** Kayda dokunabilecek her headless/Movie Maker çalıştırmasından önce `save.json`'ı oturumun
  scratchpad'ine kopyala, sonra geri koy ve hash karşılaştır. Kayıttaki `save.old-…json` dosyaları Onur'un "Yeni oyun"undan; silme.
- **Geçici test kodu:** `scripts/main.gd`'ye `# GECICI` işaretli satırlar enjekte edilir (scratchpad'deki bir .py ile;
  `EventBus.view_requested.connect(show_view)` satırının arkasına), test sonrası dosya **kendi yedeğinden** geri konur
  ve `grep -c GECICI` 0 olmalı. `git checkout` kullanma. Kullanışlı enjeksiyonlar: seviyeleri ayarla, `show_view.call_deferred("village")`,
  `var cam: IsoCamera = $World/VillageView/Camera` + `cam.focus_on(...)`, `cam.size = …`, `EventBus.selection_requested.emit.call_deferred(...)`.
  Görüntüleri PIL ile kırpıp birleştirerek karşılaştır.
- **Satır içi betiklerde ters eğik çizgi kayboluyor:** Bash heredoc içindeki Python'da `\` + satır sonu (GDScript satır devamı)
  tek satıra birleşiyor veya harf olarak `n` oluyor. Ters eğik çizgi içeren düzenlemeleri Write ile scratchpad'e yazılmış
  bir .py dosyasından yap (`chr(92)`); sonra `git grep -nP '[^\t\n]\t{2,}(and|or|\+|\*)'` ile birleşmiş satır ara.
- **Uzun satır içi Python** bu ortamda bozuluyor. Betiği scratchpad'e yaz, `python <yol>` ile çalıştır; her değişiklikte
  `assert a in t` ile eşleşmeyi doğrula; bağımlı adımları `&&` ile zincirle. Bir betik yarıda kalırsa önceki dosyaların
  yazılmış olabileceğini unutma (yeniden çalıştırmadan önce hangi düzenlemenin uygulandığını kontrol et).
- **Headless girdi testi:** `get_viewport().push_input(event, true)`; fizik ışını tıklamadan sonra birkaç `physics_frame` bekler.
- **Godot/GDScript notları:** `Variant`'tan tür çıkarımı hata verir (`var x: float = d["k"]`, `var v: Vector3 = … * d["k"]`,
  `var n: int = [..][i]`); tamsayı bölmesi uyarısı için `floori(a / 2.0)`; `set_pressed_no_signal` düğme grubunu güncellemez;
  `String.to_upper` Türkçe i'yi bilmez (`UiText.upper_tr`); düğmeler `focus_mode = NONE`; üye değişkene `Node.new()` verip
  sonra üzerine yazmak sızıntı uyarısı üretir (tip ver, sonra ata); düğüm özellik adıyla (`position`) parametre adı kullanma;
  `CheckBox`/`CheckButton` temanın mavi düğme stilini alır → `theme_type_variation = &"GhostButton"`.
- **Testlerde** `TestCase.new_state()` baskınları ve maceraları kapalı, kahramanı ölü kurar; ilgili testler açıkça açar
  (`with_hero(s)`). Sürüm testlerinde `CURRENT_VERSION >= N` kullan (tam eşitlik bir sonraki sürümde kırılır).
- **Yeni dosya adı vermeden önce ara** (`ls assets/ui | grep ad`): 2026-12-16'da yeni bir doku `tomar_acik.png` adıyla
  kaydedildi ve kurulum ekranının aynı adlı dokusunu ezdi (0b73bcc ile geri getirildi).
- **`-s` betiklerinde autoload yok** (`Sound`, `GameState` derlenmez): saf hesapları `scripts/core/` ya da `*Def`
  sınıflarına koy (ör. `AudioDef.scape_window`), ölçüm betikleri onları çağırsın.
- **Pencerede fare benzetimi:** pencere küçülünce (1920×1009) görüntü ölçeklenir; olay konumu
  `get_viewport().get_final_transform() * pos` ile verilir, `Input.parse_input_event` + `flush_buffered_events`.
- **Geri alma:** birden çok commit'i `git revert --no-commit <yeni…eski>` ile tek commit'te al, sonra
  `git diff --cached <önceki commit> --stat` boş mu bak.
- **Ses dosyası seçerken** dinlenemediği için uzunluk ve RMS (ffmpeg `astats`) ile kes; kullanıcıya bunu söyle.
- **Bağlam:** konu bitince yeni sohbet (CLAUDE.md §2.7); bu sohbet iki kez sıfırlandı, bir dosya ezme hatası buna bağlı.
- Her adım sonunda Onur'a: ne değişti + Godot'da ne test etmeli (Türkçe, kısa). Effort uyarısı verilmez (Görkem hep High kullanır).
