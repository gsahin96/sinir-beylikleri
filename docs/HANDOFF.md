# Sınır Beylikleri — Devir Notu (HANDOFF)

Son güncelleme: 2026-12-16 gece · Durum: **main yayınlanmadı (origin'den ~75 commit önde), kayıt v57, `test_tools`
false, 793 test geçiyor.** Yayında olan hâlâ v0.8.2 (kayıt v43). Ayrıntılı özet CLAUDE.md §8.

**Bu dosya kısa tutulur** (~10 KB): yalnızca son 2–3 oturum, açık konular ve tuzaklar. Yeni oturum notu en üste eklenir;
eskiyen notlar `docs/handoff_arsiv.md`'ye taşınır (orada ayrıca eski oturum günlükleri, mimari özeti, autoload/çekirdek
sınıf listesi, hızlı başlangıç tablosu ve eski plan var). Okuma sırası: `CLAUDE.md` (çekirdek) → bu dosya → işe göre
`docs/mimari/<konu>.md` (dizin CLAUDE.md §4.9) → ilgili `scripts/core/` dosyası. Komutlar CLAUDE.md §4.8.

## Son oturumlar

### ▶ 2026-12-18 (2): mimari tarama, yürüyüş modülü

- `/improve-codebase-architecture` taraması yedi aday çıkardı (rapor geçici klasörde; özet: 1 Çarpışma, 2 Değer
  kaynakları, 3 Yürüyüş, 4 Duyuru, 5 Süreli işler, 6 Simülasyon saati, 7 Çanta içeriği). Görkem 3'ü seçti.
- **Yürüyüş modülü** (`ordu_harita_baskin.md` §4.66): `core/March`, yedi yolculuk tek yerde, sayılar aynı (anlık
  görüntüyle doğrulandı); gönderme penceresinin taşıma önizlemesi kahramanı ve çantayı sayıyor. Genel Bakış'ın hız
  dökümüne ayakkabı eklendi. 798 test.
- **Çarpışma modülü** (§4.67): `core/Engagement`, altı saldırı yolunun saldıran tarafı ve savaş sonrası tek yerde;
  215 rapor önce/sonra aynı. Kamp saldırısını kazananın Hamam'ı artık iyileştiriyor. 806 test.
- **Görkem'e sonra sorulacak:** kervanın medeniyet hızı, beylik ordularının bonusu (Viking beyliği), eşkıya baskınının
  sabit hızı (§4.66); ortak saldırıda iki ayrı güç birleştirme yöntemi ve ölen kahramanın çantasının rapordaki taşıma
  çarpanına girmemesi (§4.67).
- **Değer kaynakları** (§4.68): dört değerin toplamı ve Genel Bakış açıklaması aynı satırlardan; Osmanlı taşıma
  bonusu artık "Medrese › Heybe" diye görünmüyor. Sıradaki mimari adaylar 4–7. 805 test.

### ▶ 2026-12-18: proje becerileri

- `.claude/skills/`: mattpocock/skills'ten (commit 61703f8, MIT) dört beceri projeye uyarlandı: `/grill-me`,
  `diagnosing-bugs` (hata bildiriminde kendiliğinden), `/retro`, `/improve-codebase-architecture`. Türkçe konuşma,
  CLAUDE.md + `docs/mimari/` karar düzeni (GLOSSARY/ADR yok), Godot test ve görsel kontrol yolları eklendi. Ayrıntı
  `.claude/skills/README.md`.

### ▶ 2026-12-16 gece (4): kahraman çanta/ayakkabı/parşömen; alt oturumlarda simgeler ve sur

- **Kahraman (`kahraman.md` §4.65):** çanta (ordunun taşıması +%5…30), ayakkabı (kahramanlı ordunun hızı +%5…25),
  canlandırma parşömeni (elle, anında, bedelsiz; macera %3, Çarşı 80 altın, Medrese 5'te yazım). Kayıt v57. 792 test,
  5 ağ denemesi.
- **İnşaat bitme sesi kapalı** (`ortam_ses.md` sonu).
- **Alt oturumlar (kendi dallarında, birleşmedi):** [PNG→3B oturumu](#local_b3ae1358-c76d-4df9-b0d9-df2eb150d38f)
  eşya ve at simgelerini yeniden çiziyor (referanslar `art/referans/simgeler/`, takip edilmiyor; eşya başına
  `item_<kimlik>`, yeni çanta/ayakkabı/parşömen simgeleri); [köy görünümü oturumu](#local_f8d071d6-e08a-4bf7-831d-e18872484ee9)
  Ağıl ve sur dışındaki binaları içeri alıp suru genişletiyor. **İkisi de Görkem'in onayıyla main'e birleşti** (sur
  29 × 25 m, köy alanı 66 × 58 m; `gorseller.md` sonu). Açık: sur içindeki yeni arka ve sağ-ön kuşak seyrek.

### ▶ 2026-12-16 gece (3): bölgeyi nüfus tutar, zafer/yenilgi sesleri kaldırıldı

- **Bölge ve ZP (`zafer_unvan_tempo.md` §4.64):** bölgeyi bölgedeki nüfusu en yüksek taraf tutar (beylikler de yarışır,
  takımda toplam), ZP tutanın o bölgedeki köylerinde nüfusa göre birikir (`VillageState.vp`, `MapSite.vp`), Reis'le
  fetihte geçer, mancınık başkent olmayan köyün Konak'ını 0'a indirirse silinir. Harita karesi panelinde biriken ZP ve
  bölgenin tutanı. Kayıt v56 (eski bölge ZP'si merkezdekine aktarılır). 783 test.
- **Görkem'e sorulacak (denge):** tempo ölçümünde savaşmayan oyuncu bölgesini yalnızca ilk 2 gün tutuyor; beylikler
  büyüyüp köy kurunca bölgedeki nüfusları geçilemiyor. Öneri: beylik nüfusuna çarpan (ör. ×0,5) ya da beyliğin kurduğu
  köylerin sayılmaması. Sayı değişmedi.
- **Sesler:** zafer ve yenilgi sesleri silindi (`ortam_ses.md` sonu); yenilgi bildirimleri sessiz.

### ▶ 2026-12-16 gece (2): harita, macera, gözcü düzeltmeleri; köy görünümü dalı

- **Düzeltmeler:** harita bembeyazdı (3B dalından: `MapTileModel._init` `super()` çağırmıyordu, `gorseller.md` sonu);
  kahramanın gittiği macera yoldayken kayboluyordu (`kahraman.md` sonu); beylik aileleri ayrı ayrı keşif yapıyordu,
  artık bilgi ve keşif ailece (`rakipler.md` sonu; keşif yaklaşık yarıya indi). 770 test.
- **Görkem'e öneri bekleyen:** `rivals.json › attacks.intel_max_age_hours` 12 → 36 (keşif bir saldırı aralığı boyunca
  geçerli kalsın); yalnızca ana beyliğin saldırması.
- **Köy görünümü (birleşti, `gorseller.md` §4.63):** Ağıl/Tabakhane/Aşhane ve Kuşatma Atölyesi medeniyete göre 3B,
  binalar sokağa ya da meydana bakar (arka yüzler aynalanır), meydan ve sokak dekorları (`decor.enabled`), bina başına
  arsa boyutu (Sığınak 2,8 … Konak/Saray 6,5) ve yeni yerleşim (Konak meydanın arkasında). Görkem'in onayıyla main'e
  birleşti, 777 test. **Görkem'e sorulacak:** Konak/Saray çok baskın mı (`plot_fit.height_exponent`), Ağıl'ın biraz
  kayan yeri; önde ve sağda arkasını gösteren binaların avlu süsleri görünmüyor; köy yaşamı yolları eski yerleşime göre.

### ▶ 2026-12-16 gece: hayvancılık 2. sürüm, düzeltmeler, PNG→3B dalı (YENİ SOHBET BURADAN BAŞLASIN)

- **Hayvancılık 2. sürüm uygulandı** (`docs/mimari/hayvancilik.md` §4.61): koyun yıl boyu tahıl yer ve süt verir (Çarşı'da
  10 süt = 1 altın), Ağıl'da kesim (1 deri + 2 et), Tarla yükseltmesi öküz harcar (vali bekler), Tabakhane (deriden
  zırh/miğfer/kalkan), Aşhane (Çorba/Kebap/Ziyafet, çantada, kahraman yer), kışın ürün ×0,4, "Sığır" → "Öküz", kayıt
  v55, 12 görev. 1. sürümün koyun indirimi ve sığır bonusu kalktı.
- **Düzeltmeler (aynı gece):** inşaat süresi yeşil + ipucunda normal süre; kayıtlı oyun son kaydından sürer (editörden
  durdurulan oyunda tur bitiyordu, `gorevler_rehber.md` sonu); çevrimiçine geçişte anasayfa yağmuru susar; kahraman
  menüsü eşya takıp çıkarırken kaymaz.
- **PNG binalar yeniden 3B (birleşti):** ayrı oturum `claude/png-3b-binalar-6c89cb` dalında dört medeniyetin bütün köy
  binalarını kodla low-poly 3B yaptı (gece pencere ve bina önü ışıkları, `params.scale`, parça birleştirme;
  `docs/mimari/gorseller.md` §4.62, dalda §4.61 yazıyordu, birleştirirken numaralandı). Görkem'in onayıyla main'e
  birleşti, 769 test geçiyor. Açık: Japon aşama 3'leri birbirine benziyor; Atölye/Ağıl/Tabakhane/Aşhane her medeniyette
  aynı geçici model; mahalle evleri 2B; üç Japon binasında saçak arsadan ~0,1 m taşıyor.
- **Görkem'in denemesi gereken:** yeni oyunda tarla için öküz bekleme (başlangıç 4 öküz; köy otlağında saatte 0,2 ×
  mevsim × hız), koyunların tahılı (×25'te belirgin), kesim, Tabakhane ve Aşhane, yemekle can, süt satışı.

### ▶ 2026-12-16 akşam: hayvancılık (YENİ SOHBET BURADAN BAŞLASIN)

- Ağ denemelerinin beşi turlu savaştan sonra ve hayvancılıktan sonra kaynak koddan açılan sunucuda geçti (aşağıda).
- **Hayvancılık uygulandı** (Görkem kapsamı seçti, sayıları onayladı; `docs/mimari/hayvancilik.md` §4.60, tasarım
  `docs/TASARIM_HAYVANCILIK.md`): Ağıl (surun dışında, sol köşe; geçici low-poly model), köy başına koyun/sığır/at sürüsü,
  mevsimli doğum, kış yemi ve açlıkta önce hayvanlar, koyun tüketimi azaltır / sığır tahılı artırır, atlılar at,
  koçbaşı 2 / mancınık 4 sığır ister, Çarşı'da "Sürü sat", kazanan saldıran %15'ini götürür, üst çubukta Sürü, kayıt v54,
  Ağıl görevleri q213–q217. Commit'ler fc40397, 6313921 ve belge commit'i.
- **Görkem'in denemesi gereken:** yeni oyunda Ağıl kurup sürünün büyümesi, kışın tahıl dengesi (kış yemi ×25 hızda
  hissedilir), Akıncı eğitirken at beklemek (Ahır 1'de saatte 0,6 × hız), Çarşı'da satış, bir saldırıda sürü
  kaybı/kazancı. Ekran görüntüleriyle bakıldı, elle oynanmadı.
- **Açık:** Ağıl'ın Gemini çizimleri (`GEMINI_PROMPTLARI.md` §21); ikinci aşama (mera, yayla göçü, sürü baskınları,
  gezgin tüccardan hayvan, beylik sürüsü) oynandıktan sonra; denge (at doğumu, satış fiyatları, kış yemi) Görkem
  oynadıkça.

### ▶ 2026-12-14 akşam – 2026-12-16: YENİ SOHBET BURADAN BAŞLASIN (uzun sohbetin özeti; bağlam iki kez sıfırlandı)

Hepsi main'de, push yok. Ayrıntılar `docs/mimari/` dosyalarının sonlarında (dosya adı parantezde). Oyunda Görkem
denedikçe geri bildirim verdi; Claude ekran görüntüleri ve headless ölçümlerle baktı, sesleri dinleyemedi.

**Oyun kuralları (kayıt v46 → v53):**
- Mevsimler (yıl 30 gün; yaz tahıl +%15, sonbahar kereste +%10, kış tahıl −%25, yollar ×1,25), nüfus seviyeyle artar,
  tek oyunculuda zaman kapalıyken/anasayfadayken durur (`ortam_ses.md`, `zafer_unvan_tempo.md`, `gorevler_rehber.md`).
- Altın (hazine, damarlar, ganimet, haraç, kese; seçkin birlik ve hükümdar altın ister) ve Çarşı (eşya/parşömen alım
  satımı, %5 vergi, gezgin tüccar) (`altin_pazar.md`).
- Kahraman: + basma (parşömenler dereceli, +9'a kadar, yanma), el ile birleştirme (artısı farklı aynı eşyalar, en yüksek
  artı kalır, yanma %10/%20/%35), yağma kapasitesi, sürükle-bırak, diriltme her ölümde +%50 (en çok ×4) ve altın
  ister (`kahraman.md`).
- Turlu savaş: çevrimiçinde insan oyuncular arası savaşlar tur tur, destekler katılır, geri çekilme (`cok_oyunculu.md`
  §4.59). Takım raporları sekmesi (`takimlar_lobi.md`).
- Zorluk: baskınlar durmuştu (boşalan oba dolmuyordu) → düzeldi; çevrimiçinde baskınlar kapatılamaz; beylikler oyuncuya
  ayak uydurur ve sabrı tükenince bütün ordusuyla saldırır; vahalar ve damarlar büyür; **beylikler gelişir**: köy kurar,
  vaha alır, zayıf beyliğin ya da oyuncunun tuttuğu merkezi alır (`RivalGrowth`, kayıt v53) (`rakipler.md` sonu).
- Beylik sekmesi (9. sekme: ilhaklar, tabi beylikler, araştırmalar) (`gorunumler_arayuz.md`).

**Görünüş ve ses:**
- Gün ışığı, bulutlar, kuşlar; hava (mevsime göre yağmur, fırtına, kışın kar ve karla kaplı zemin); olay canlandırmaları;
  haritada yeni yürüyen ordular (`ArmyModel`, medeniyete göre); +4 ve üstü eşya parıltısı, kahraman çiziminde hale
  (`ortam_ses.md`, `gorseller.md`, `kahraman.md`).
- Müzik kapalı (beğenilmedi). Sesler büyük ölçüde değişti, hepsi CC0/kamu malı (`assets/audio/KAYNAKLAR.md`): yeni
  arayüz sesleri, gün düzeni veriden (`audio.json › scape`: gece cırcır/köpek/kurt, şafakta horoz, gündüz kalabalık,
  balta, demir, hayvanlar; her hızda ölçüldü), anasayfada ayrı yağmur ve seyrek gök gürültüsü, harita sessiz.
- **Kitap tasarımı denendi ve geri alındı** (defter, masa, parşömen harita, yer imleri, divan masası; Görkem beğenmedi;
  commit'leri `gorunumler_arayuz.md` sonunda). Hazır köylüler denendi, gizli.

**Sıradaki / açık:**
- Görkem'in elle denemesi gereken çok şey var: turlu savaş ve beylik gelişmesi gerçek çevrimiçi oyunda hiç
  oynanmadı; çevrimiçi sunucu yeni kurallar için yeniden açılmalı. **Ağ denemelerinin beşi de main'de, kaynak koddan
  açılan sunucuda geçti (2026-12-16 öğleden sonra):** `net_smoke`, `net_pvp_smoke` (Ali savaşı "tur 1 / 3" görür,
  fetih), `net_team_smoke`, `net_joint_smoke` (3 turluk ortak savaş), `net_lobby_smoke`. Lobi denemesi takım modlu
  sunucu ister: sunucu `--lobby --teams 2v2`, deneme `... A B --no-bots` (`test_tools` false iken YZ eklenemez);
  "Herkes tek" sunucuda `lobby_bad_command` verir. Dışa aktarılmış exe ile denenmedi (sürüm akışının adımı).
- **Hayvancılık:** uygulandı (yukarıdaki not).
- Japon B grubu çizimleri, dekor (§18) ve zemin dokuları (§19) Gemini'den bekleniyor (notları `docs/handoff_arsiv.md` en üstte).
- Sonraki sürüm (v0.8.3 ya da v0.9): kayıt v53, v0.8.2 ile uyumsuz; akış "Açık konular"da.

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
