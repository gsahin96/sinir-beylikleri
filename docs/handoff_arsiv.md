# Sınır Beylikleri — Devir Notu Arşivi

> `docs/HANDOFF.md`'den taşındı (2026-12-13; bağlamı küçültmek için). Metin aynen. 2026-12-12 öğleden sonradan
> önceki oturum günlükleri, eski mimari özeti ve eski plan burada. Güncel not: `docs/HANDOFF.md`.

## 2026-12-16 – 2026-12-18 oturum notları (HANDOFF'tan taşındı, 2026-12-22; metin aynen)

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

## 2026-12-14 – 2026-12-16 oturum notları (HANDOFF'tan taşındı, 2026-12-18; metin aynen)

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


## 2026-12-13 – 2026-12-14 oturum notları (HANDOFF'tan taşındı, 2026-12-16; metin aynen)

### ▶ 2026-12-14 akşam: beylikler ve obalar daha zeki ve güçlü (kayıt v46)
- Görkem'in seçimleri: keşif sonra yeterli ordu, intikam, koçbaşı; keşif raporlu; "Belirgin" hız/güç; obalar büyür.
  `core/RivalMind`, `rivals.json`, `world.json › camps.growth` (`docs/mimari/rakipler.md` sonu). 684 test; tempo:
  beylikler 15. günde sv ~10. Oyunda elle denenmedi; beylik paneli ve keşif raporu ekran görüntüsüyle bakıldı.
  Denge gözlemi gerekebilir (erken saldırılar seviye 2'den, gün 2'den sonra).

### ▶ 2026-12-14: Kuşatma Atölyesi, koçbaşı ve mancınık (kayıt v45)
- Görkem'in isteği: yeni bina + koçbaşı + mancınık. Görkem önerilerin hepsini seçti (`binalar_arastirma.md` §4.51):
  koçbaşı savaştan önce Suru yıkar (2 + L birim/seviye; rakibin suru 6 oyun saatinde bir seviye onarılır), mancınık
  zaferden sonra seçilen ya da rastgele binayı vurur. `core/Siege`, `tests/test_siege.gd`; 677 test geçiyor.
- **Görkem'de:** oyunda denemek (Konak 5 + Silahhane 3 → Atölye; Ayarlar'da test araçlarıyla kaynak); Gemini §20
  (6 bina resmi; makineler isteğe bağlı). Atölye şimdilik geçici low-poly model.

### ▶ 2026-12-14: savaş gücünün dökümü; asker gönderme kutusu
- Raporların altında SALDIRI GÜCÜ / SAVUNMA GÜCÜ dökümü (`BattlePower`, raporda `power`; `ordu_harita_baskin.md`
  §4.14 sonu).
- Asker gönderirken ok tuşları ve "Tümü" çalışmıyordu: canlı bilgi `NumberInput.read` (apply) ile eski yazıyı geri
  yazıyordu ve uzayan bilgi satırı kutuları kaydırıyordu; düzeldi (kervan kutusu da). Gerçek fare olaylarıyla denendi.
  Kural: value_changed'e bağlı güncellemede `NumberInput.value`, yalnızca düğmeye basınca `read`.

### ▶ 2026-12-14: ortak saldırı uygulandı (kayıt v44)
- Görkem "başla" dedi; tasarım §2 önerileriyle uygulandı: çekirdek, komutlar, sunucu görüntüsü, arayüz, raporlar
  (`docs/mimari/takimlar_lobi.md` §4.50). 655 test; `tools/net_joint_smoke.gd` gerçek sunucuda geçti; ekran
  görüntüleri ayrı APPDATA'yla. **v0.8.2 ile uyumsuz** (kayıt ve veri): sonraki sürümde herkes geçmeli.
- Dikkat: `--headless --path . --quit` ana sahneyi açar ve şu anki oyunu Kayıtlı Oyunlar'a kaldırır (2026-12-14'te
  bir derleme denetimi Görkem'in Kızılöz oyununu `save.old-2026-12-14T19-14-50.json`'a kaldırdı; kayıp yok). Derleme
  denetimi için yalnızca `--import` ve testler.

### ▶ 2026-12-14: ortak saldırı tasarımı
- Görkem arkadaşlarla orduları birleştirip ortak saldırı istiyor. Kararlar `docs/TASARIM_ORTAK_SALDIRI.md` §1: haritada
  boş bir karede kamp (açan seçer, oyun önerir), rakip kampı görür ve saldırabilir, açan elle "Saldır" der, yalnızca
  oyuncu köyleri, ganimet taşıma payına göre, kahraman/hükümdar kendi grubuna. §2'deki ayrıntılar öneri, onay bekliyor;
  §3 uygulama planı (kayıt v44). Henüz kod yok.

### ▶ 2026-12-13 gece (16): v0.8.2 yayınlandı
- GitHub Release v0.8.2 (`SinirBeylikleri_v0.8.2.zip`, 266 MB). Exe denemesinde bulunan hata düzeltildi: bugün
  eklenen `assets/icons/back.svg` doku olarak içe aktarılmıştı, pakete SVG girmediği için dışa aktarılan oyun ve
  sunucu veri denetiminde duruyordu → `importer="keep"`, test `test_svgs_are_kept_as_files`. Zip'teki exe ile
  sunucu + `net_smoke` ve takımlı lobi (`--teams 2v2 --lobby`, `net_lobby_smoke … --no-bots`: yayında YZ eklenemez)
  geçti; istemci exe'si ayrı APPDATA'yla hatasız açıldı. OKUBENI'nin tek oyunculu bölümü güncellendi.

### ▶ 2026-12-13 gece (15): zemin dokuları için Gemini istemleri
- Görkem gerçekçi görünüm istiyor (örnek `art/gemini/ortak/arayuz/ornek_koy_gercekci.png`); Claude resim çizemez, yol:
  Gemini dokuları/çizimleri + kod. `GEMINI_PROMPTLARI` §19: 12 ortak tekrarlanabilir zemin dokusu (çimen ×3, orman,
  toprak yol, kum, çakıl, kayalık, su, üç tarla) + 4 medeniyet sokağı; oyun tarafı planı (kenar birleştirme aracı,
  tek zemin gölgelendiricisi, tekrar gizleme) aynı bölümde. **Görkem'de:** resimler. Işık denemesi (gölge, ortam
  kapanması, ton eşleme) henüz yapılmadı.

### ▶ 2026-12-13 gece (14): vurgulu Ödülü al, görevler medeniyetlere göre, gerçekçi dekor tarzı
- "Ödülü al" düğmeleri `AccentButton` (kırmızı, altın çizgi; `gorunumler_arayuz.md` §4.12 sonu).
- Görevler: tek liste (202), her medeniyette aynı sayı ve sıra; medeniyetlerde bina/birlik ayrımı yok, yalnızca adlar.
  **Açık:** görev metinleri birlik adlarını çeviriyor (`text_replacements`) ama bina adlarını çevirmiyor (~120 görevde
  "Kışla", "Merkez Konak'ı", "Hızarhane"…; ayrıca "Bey", "beylik", "sancak"). Görkem'e soruldu.
- §18 dekor istemleri daha gerçekçi tarza çevrildi; ek `art/gemini/ortak/arayuz/ornek_koy_gercekci.png` (Görkem'in örneği).

### ▶ 2026-12-13 gece (13): ağaç, çalı, kaya PNG dekoru için Gemini istemleri
- Görkem çevre dekorunu (ağaç, çalı, kaya) binalar gibi 2B PNG istiyor; Claude serpiştirecek, performansa göre.
  `GEMINI_PROMPTLARI` §18: kurallar mesajı + 9 ortak + 7 medeniyete özel resim (bir resim = bir tür, 9–12 çeşit,
  düz magenta zemin). Uygulama planı (MultiMesh, tek atlas, alpha scissor, parçalı eleme) aynı bölümde.
  **Görkem'de:** resimler. Gelince: `tools/dekor_resimleri.py` + `Scenery`'nin çizimi.

### ▶ 2026-12-13 gece (12): köşeli arayüz, parşömen düğmeler, Değirmen temizliği
- Pencere ve düğmelerde köşe yuvarlatması yok; mavi düz düğmeler (ONAYLA, BAŞLA…) parşömen düğme; Değirmen ve
  Hızarhane'nin sundurma içindeki gri cepleri silindi (`gorunumler_arayuz.md` §4.12 sonu, `viking_japon.md` sonu).
  Ayrı APPDATA'yla anasayfa, medeniyet seçimi, kurulum, Araziler, Köy, seçim paneli, Ordu ve Ayarlar çizildi.

### ▶ 2026-12-13 gece (11): Japon B grubunun ilk üçü
- Sığınak, Değirmen, Hızarhane üç aşama yeni (insan ölçeğinde) çizimle oyunda; geçici büyütmeleri kalktı
  (`viking_japon.md` sonu). Görkem'in ilk gönderdiği 15 resim istemlere uymuyordu (çiftlik evi, balıkçı iskelesi…),
  Görkem onları kaldırıp doğrularını attı. **Görkem'de:** B grubunun kalan 15 resmi (Kiremithane, Dökümhane, Hamam,
  Ahır, Silahhane).

### ▶ 2026-12-13 akşam–gece: YENİ SOHBET BURADAN BAŞLASIN (oturum özeti)

**Durum:** main push EDİLMEDİ (origin'den 41 commit önde), kayıt v43, `test_tools` false, 640 test geçiyor. Bu
sohbetin tek tek notları `docs/handoff_arsiv.md` en üstte; ayrıntılar `docs/mimari/` dosyalarının sonlarında.

**Yapılanlar (hepsi main'de, oyunda gözle denenmedi; ekran görüntüleriyle bakıldı):**
- **Çevrimiçi giriş:** davet kodu kaldırıldı (bilinmeyen adla ilk giriş hesap açar); katılma formu bağlanmadan
  `{"t": "check"}` ile sorar: "Ad ve şifre doğru" + Bağlan / "Şifre yanlış" / "Yeni oyuncu olarak katıl"
  (`LoginCheck`, `ServerCore.check`; `cok_oyunculu.md` sonu). **v0.8.1 sunucusuyla uyumsuz:** herkes v0.8.2'ye geçmeli.
- **Kayıtlar:** oyuncunun kurduğu oyun hiç oynanmasa da Kayıtlı Oyunlar'a kalkar (`player_started`); iki oyun penceresi
  açıkken eski pencere kaldırılan kaydı geri yazıp kopya üretiyordu → `SaveSystem` sahibi olmadığı kayda yazmaz
  (`veri_durum_kayit.md` §4.10 başı); son oynanış zamanı kendi satırında.
- **Arayüz:** oyun içi tahta-parşömen tema (`tools/oyun_ici_arayuz.py` dokuları, `main_theme.tres`; kurulum seçenekleri
  parşömen tomarı `UiSkin`; `gorunumler_arayuz.md` §4.12); medeniyet seçiminde ONAYLA kaybolması, sayı kutusu oklarının
  çalışmaması (Kışla satırında maliyet adet kutusunu itiyordu) düzeldi; seçim ekranı Görkem'in temiz arka planlarıyla.
- **Bey ekranı:** Japon kahramanı teçhizatsızken Gemini Omni videosuyla hareketli (`idle.ogv`, `magenta_key`
  gölgelendiricisi, `tools/kahraman_video.py`; ffmpeg winget ile kurulu; `kahraman.md` sonu). Diğer medeniyetlerin
  videosu için istem `GEMINI_PROMPTLARI` §17.
- **Bayraklar:** sur kapılarının üstünde büyük medeniyet bayrağı; haritada oyuncu köylerinde medeniyet bayrağı ve yürüyen
  ordunun bayrağı dalgalanır; seçilen boş harita karesi artık değişmez (`harita_kurulum.md` sonu).
- **Japon binaları:** hepsi üç aşamalı. İnsan ölçeğiyle ölçüldü (`tools/model_onizle.gd … insan=1`, 1,75 m): Osmanlı
  doğru, Viking kabul edilebilir, Roma'nın çizimindeki insanlar yarı boy (karar açık), Japonlar çok küçüktü.
  `GEMINI_PROMPTLARI` §15.4 ile insan ölçeğinde yeniden çizim: **A grubu oyunda** (Konak, Depo, Ambar, Kışla, Pazar,
  Medrese, Jinja, Saray; ölçek Osmanlı'yla aynı, yalnızca Konak ×1,15). **B grubunun kalanı bekleniyor** (Sığınak, Değirmen,
  Hızarhane geldi, oyunda; Kiremithane, Dökümhane, Hamam, Ahır, Silahhane): şimdilik eski çizim + geçici büyütme (anchor ÷1,4 aşama
  1/3, ÷1,15 aşama 2); yeni çizimler gelince kesilir (`bina_resimleri.py --stage --shadow --cool`), büyütme kalkar
  (`viking_japon.md` sonu).
- **art/gemini klasörlü** (medeniyet/tür; `art/gemini/OKU.txt`); araçlar resmi adıyla bulur (`tools/gemini_yol.py`).
  Görkem yeni resimleri köke kaydeder, Claude adlandırıp taşır (`Gemini_Generated_Image_*` → tablodaki adlar).
- Temizlik: birleşmiş alt oturum dalları silindi (`.claude/worktrees/` altında 4 boş, kilitli klasör kaldı).

**Sıradaki / açık:**
- **Görkem'de:** §15.4 B grubu (24 resim) Gemini'ye; isteğe bağlı diğer medeniyetlerin kahraman videoları (§17);
  klasöründe Takayama'nın üç kopyası (fazlası Kayıtlı Oyunlar'dan "Sil"). Bu sohbetteki her şeyin oyunda denenmesi.
- Sonra **v0.8.2** (akış aşağıda "Açık konular"da); davet kodu değişikliği yüzünden arkadaşlar da yeni sürüme geçmeli.

### Açık konular (2026-12-13; HANDOFF'tan taşındı)

- **Görkem'de:** Japon B grubu çizimleri, bu sohbetteki değişikliklerin oyunda denenmesi, sonra v0.8.2. Lobi, takımlar
  ve yapay zekâ oyuncular gerçek oyunda henüz baştan sona denenmedi.
- **Feodal Japonya (CLAUDE.md §4.43):** B grubu binaları eski (küçük ölçekli) çizim + geçici büyütme; yüksek Japon suru
  (aşama 3) öndeki binaların alt kenarını biraz örtebilir; Değirmen'in su çarkı çizimde durağan.
- **Roma ölçeği:** çizimlerdeki insanlar ölçü insanının yarısı; kapı/sütunlar makul, değiştirilmedi (Görkem'e sorulabilir).
- **Köy yaşamı kapalı (§4.20):** yeniden açılırsa yolları Konak'tan çıkan varsayıyor, mahalleli yerleşime göre elden
  geçirilmeli (§4.11).
- **Haritada nehir kural, Köy/Araziler çevresinde yalnızca görsel** (§4.36, §4.40); haritaya başka bir kural eklenecekse
  Görkem'e sorulur.
- Yeni sürüm akışı: `test_tools` false → dışa aktar → `python tools/paketle.py <sürüm>` → zip'ten çıkan exe ile sunucu +
  istemci denemesi → push → GitHub Release (push ve sürüm kararı Görkem'in).

### 6.2 Diğer küçük açık konular
| Konu | Durum / öneri |
|---|---|
| Tahıl açığı | Onur'un köyünde net tahıl −900/sa (nüfus + kahraman tüketimi > tarla üretimi, hız ×100). Denge önerisi olarak konuşulabilir; istenirse "tahılı dolu tut" test aracı |
| Prototip fontları | Eklenmedi (indirme izin ister) |
| Kaydırma | Ordu sayfası (kahraman kartıyla) ve Silahhane paneli 1080'e ancak sığıyor; birlik artarsa `ScrollContainer` |
| `UiText.with_locative` | İsim tamlamasında "n" kaynaştırmasını bilmez ("Tahıl Ambarıda") |
| Test araçları | Dağıtım öncesi `balance.json › test_tools: false` |
| Denge | Onur oynadıkça gözlem toplanıp **öneri** olarak sunulmalı (kendiliğinden değiştirme) |

## 2026-12-12 – 2026-12-13 oturum notları (HANDOFF'tan taşındı, 2026-12-13 gece; metin aynen)

### ▶ 2026-12-13 gece (10): Japon A grubu insan ölçeğinde

- §15.4 A grubu (24 resim) oyunda, ölçek Osmanlı'yla aynı (`docs/mimari/viking_japon.md` sonu). **Görkem'de:** B grubu
  (24 resim) Gemini'ye. Köy seviye 2 / 5 / 10'da ekran görüntüsüyle bakıldı, oyunda gözle denenmedi.

### ▶ 2026-12-13 gece (9): Japon binaları yeniden çizilecek

- Görkem insan ölçeğinde yeniden çizimi seçti: `GEMINI_PROMPTLARI` §15.4 (kurallar mesajı + 48 istem; önce A grubu:
  Konak, Depo, Ambar, Kışla, Pazar, Saray, Jinja, Medrese). Ölçek örneği `bina_osm_konak_temiz.png`; kural: arsa 4 m,
  kapı 2 m, kat 3 m, az ama büyük yapı. **Görkem'de:** Gemini'ye çizdirmek. Gelince: eskileri `_eski/`'ye, kes, ölç,
  geçici ×1,4 / ×1,15 büyütmeyi kaldır.

### ▶ 2026-12-13 gece (8): bayraklar, boş harita karesi, insan ölçeği

- Sur kapılarının üstünde büyük medeniyet bayrağı; haritada oyuncu köylerinde medeniyet bayrağı ve yürüyen ordunun
  bayrağı dalgalanır; seçilen boş harita karesi artık değişmez (`docs/mimari/harita_kurulum.md` sonu).
- İnsan ölçeğiyle bütün binalar ölçüldü, Japon binaları ×1,4 / ×1,15 büyütüldü (`docs/mimari/viking_japon.md`
  sonu). Oyunda gözle denenmedi (ekran görüntüleriyle bakıldı).

### ▶ 2026-12-13 gece (7): Japon binaları tamam, art/gemini klasörlü

- §15.3 2. grup (20 resim) oyunda: bütün Japon binaları üç aşamalı (`docs/mimari/viking_japon.md` sonu). İsteğe bağlı
  Saray/Medrese aşama 3 yeniden çizimi bekleniyor.
- `art/gemini/` medeniyet ve türe göre klasörlere ayrıldı (Görkem'in isteği; `art/gemini/OKU.txt`); araçlar resmi
  adıyla bulur (`tools/gemini_yol.py`). Yeni resimler köke bırakılabilir, Claude adlandırıp taşır.

### ▶ 2026-12-13 gece (6): kayıtlı oyun kopyaları, son oynanış zamanı

- Aynı oyunun üç kopyası: iki pencere aynı anda açıkken eski pencere kaldırılan kaydı geri yazıyordu; artık yazmaz
  (`docs/mimari/veri_durum_kayit.md` §4.10 başı). Görkem'in klasöründe Takayama'nın üç kopyası duruyor
  (`save.old-2026-12-13T15-14-18/-14-40/-21-29`); fazlalarını Kayıtlı Oyunlar'dan "Sil"le kendisi siler.
- Kayıtlı Oyunlar satırında zaman kendi satırında.

### ▶ 2026-12-13 gece (5): sayı kutusu okları, Japon Konak boyu

- Sayı kutusunun oku ilk tıklamadan sonra çalışmıyordu: Kışla satırında adet artınca maliyet çipleri ikinci satıra
  taşıyıp adet kutusunu 38 px aşağı itiyordu, sonraki tıklama kutunun eski yerine düşüyordu. Adet kutusu ve düğmeler
  maliyetin üstünde (`training_row.gd`), `NumberInput.setup` kutuyu satır uzasa da üst kenarda sabitler. Oyunda gerçek
  fare tıklamasıyla denendi (1 → 2 → 3 → 2).
- Japon Konak'ı her aşamada büyütüldü (`docs/mimari/viking_japon.md` sonu); 2. grup Japon çizimlerinin istemleri hazır
  (`GEMINI_PROMPTLARI` §15.3: 20 resim + isteğe bağlı Saray/Medrese aşama 3). **Görkem'de:** Gemini'ye çizdirmek.

### ▶ 2026-12-13 gece (4): seçim ekranı ve kayıt düzeltmeleri, tahta-parşömen arayüz

- Aynı medeniyete ikinci kez basınca ONAYLA kartın dışına düşüyordu (hükümdar kutucukları yeniden kurulurken etiketler
  bir an çok uzun ölçülüyordu): seçili sancak yok sayılır, `_layout` kartı her seferinde yeniden dizer.
- Yeni oyun kurup oynamadan kapatınca açılışta "boş oyun" sayılıp Kayıtlı Oyunlar'a düşmüyordu: dünyada
  `player_started` (kayıt sürümü değişmedi; eskilerde yok = false), `GameState.is_fresh_state` buna bakar.
- Oyun içi arayüz Görkem'in örneğine göre tahta ve parşömen (`docs/mimari/gorunumler_arayuz.md` §4.12), kurulum
  seçenekleri parşömen tomarı. Oyunda gözle denenmedi (ekran görüntüleriyle bakıldı); diğer sayfalarda (Raporlar,
  İstatistikler, Harita seçim paneli) okunmayan yazı kalmış olabilir.

### ▶ 2026-12-13 gece (3): bey ekranında hareketli kahraman (Gemini Omni videosu)

- Görkem'in Japon kahraman videosu (Omni 1.2 Flash, magenta zemin) bey ekranında teçhizatsızken oynuyor; eşya takılınca
  durağan katmanlara döner. ffmpeg winget ile kuruldu (Görkem onayladı). Ayrıntı `docs/mimari/kahraman.md` sonu, istem
  `GEMINI_PROMPTLARI` §17. Seçim ekranı için `.ogv` arka plan yolu hazır, videosu yok. Diğer üç medeniyetin videosu
  bekleniyor.

### ▶ 2026-12-13 gece (2): davet kodu kapatıldı, girişte ad/şifre denetimi

- Görkem: davet kodları birikip "Oyuna geç"i karttan itiyordu → davet kodu tamamen kalktı; bilinmeyen adla ilk giriş
  hesap açar. Katılma formu bağlanmadan sunucuya sorar (`LoginCheck`, `ServerCore.check`): "Ad ve şifre doğru" +
  Bağlan, "Şifre yanlış", "Bu adla kayıtlı oyuncu yok" + "Yeni oyuncu olarak katıl". Ayrıntı
  `docs/mimari/cok_oyunculu.md` sonu; `OKUBENI.txt`, `Sunucu_Baslat.bat`, `docs/SUNUCU.md` güncellendi.
  **Eski sürümle uyumsuz:** v0.8.1 sunucusu davet kodu ister; herkes yeni sürüme geçmeli (v0.8.2).
- Arka plan denetimi: oyun/sunucu süreci yoktu (yalnızca editör), portlar boştu. Sunucu klasöründe eski yedekler
  (`world.2026-12-05…`, `world.2026-12-13T01-51-40.json`, üç `accounts.old-…`) ve üç Kasım tarihli `save.corrupt-…`
  duruyor (~220 KB, yük değil).

### ▶ 2026-12-13 gece: temizlik, Japon aşamaları (1. grup), temiz seçim arka planları

- Birleşmiş 5 alt oturum dalı ve worktree'si silindi (dört boş klasör `.claude/worktrees/` altında başka bir süreç
  kilitlediği için kaldı; uygulama kapanınca silinebilir). Takas sesi notu kaldırıldı (konu kapandı).
- Japon binalarının eksik aşamaları, 1. grup (11 resim): Saray, Medrese, Kışla, Ahır, Kiremithane için aşama 1 ve 3,
  Konak için aşama 2 (+ yedek çizim aşama 1). `bina_resimleri.py --stage --cool` (ayrıntı
  `docs/mimari/viking_japon.md` §4.43 sonu, `GEMINI_PROMPTLARI` §15.3). **Görkem'e soruldu:** Gemini aşama 3'leri
  2'den yüksek çizmedi; olduğu gibi mi kalsın, ölçekle mi büyütülsün, yeniden mi çizdirilsin.
- Medeniyet seçim ekranı Görkem'in temiz arka planlarıyla (`*_arkaplan.jpeg`); başlık oyunda çiziliyor
  (`docs/mimari/medeniyetler.md` §4.41 sonu). 636 test geçiyor. Oyunda gözle denenmedi (ekran görüntüsüyle bakıldı).

### ▶ 2026-12-13 akşam: YENİ SOHBET BURADAN BAŞLASIN (oturum özeti)

**Durum:** main push EDİLMEDİ; v0.8.1'den sonra yayınlanmamış çok iş var, **kayıt v43**, `test_tools` false, 636 test
geçiyor. Sıradaki doğal adım **v0.8.2** (Görkem isterse; akış aşağıdaki "Açık konular"da) — önce Görkem'in oyunda
denemesi.

**Bu sohbette yapılanlar (hepsi main'de, ayrıntı `docs/mimari/`):**
- Arkadaş denemesi düzeltmeleri: keşifte savunan gözcüler ölmez; SpinBox elle giriş (`NumberInput`); İbadethane kartı.
- Alt oturumlardan birleşenler: medeniyet sesleri, Roma 2B binaları, Japon Konak + `GEMINI_PROMPTLARI` §15.3 (Japon
  binalarının eksik aşamaları için 31 istem; çizimler gelince kesilecek), medeniyet seçim ekranı (Gemini arka planı).
  Bey "canlı resim" animasyonu yapıldı, Görkem beğenmedi, geri alındı.
- Hükümdarlar orduyla yürür (§4.39 sonu; 8 sa / 10.000; ordu yok olursa düşer).
- Anasayfa (§4.49, `gorevler_rehber.md`): Görkem'in salon resmi, sol üstte tahta menü, parşömen kart (örnek stilden),
  oklu Geri; açılışta bütün oyunlar kapalı (Aç/Sil); Kayıtlı Oyunlar'da tek kişilik + çevrimiçi (sunucu dünyaları ve
  katılınan oyunlar, şifre `client.cfg`'de, Görkem onayladı); Ayarlar (yalnızca ses+görüntü), Nasıl Oynanır (6 sayfalık
  görselli özet, `HowToPlay`), Genel Bakış ve lobi kartın içinde; durdurma (`core/Pause`, çevrimiçide kurucu).
- Yeni oyun: seçim ekranı tam ekran kaplar (başlıklar kesilmez), temsili köyler (`tools/temsili_koy.py`), sancaklar sol
  altta; ONAYLA'dan sonra kurulum aynı kartta (BAŞLA).
- Sunucu: kapalıyken geçen süre açılışta, port açılmadan önce işlenir ("Sunucu cevap vermiyor" düzeltmesi).
- **Tur bitince oyun biter** (Görkem'in kararı): dünya durur (`Victory.is_finished`), kazanan sayfası
  (`round_end_window.gd`), komutlar reddedilir. Simülasyon uzun boşlukta ~2,2 kat hızlı (köy başına önbellekler).

**Açık / bekleyen:** Görkem'in oyunda denemesi (anasayfa, çevrimiçi Aç, lobi kartta, kazanan sayfası, hükümdar
seferi); Japon binalarının Gemini çizimleri (§15.3); daha fazla hız gerekirse
valinin otomatik geliştirme seçimi (`AutoBuild.pick`, olay başına ~0,6 ms). Alt oturumların worktree'leri
(`.claude/worktrees/`) hâlâ duruyor; dalları birleşti, temizlenebilir (Görkem'e sorarak).

### ▶ 2026-12-13: anasayfa, oyundan anasayfaya dönüş, oyunu durdurma (uygulandı; §4.49)

- Anasayfa taş salon resmiyle tam ekran (oyun arkada görünmez), "Çıkış" düğmesi; üst çubukta "Anasayfa" ve
  "Durdur"/"Devam et". Durdurulmuşken her şey kilitli; zaman yalnızca Durdur'la durur (kapalıyken akar); çevrimiçide
  yalnızca kurucu. Ekran görüntüsüyle kontrol edildi (ayrı APPDATA), çevrimiçi durdurma gerçek sunucuda denenmedi
  (yalnızca `test_pause.gd`'deki sunucu testi).
- Bey animasyonu (canlı resim) yapıldı, birleştirildi; Görkem beğenmedi, geri alındı (`0cdfb92`).
- Anasayfa ikinci tur: Görkem'in boş salon resmi (`anasayfa_arka_plan.jpeg`), menü sol üstte (ortadaki kart beğenilmedi).
- Anasayfa üçüncü tur: Görkem'in örnek stili (tahta düğmeler, parşömen kart), Ayarlar ve Nasıl Oynanır kartın içinde,
  "Devam et" kalktı (şu anki oyun Kayıtlı Oyunlar'da en üstte). Ekran görüntüsüyle kontrol edildi.
- Dördüncü tur: açılışta bütün oyunlar kapalı (son oyun kayıtlı oyunlara kalkar), hepsinde Aç / Sil; anasayfa
  Ayarları yalnızca görüntü + ses; seçim ekranında Geri sol üstte; kurulum kartı genişledi.
- Nasıl Oynanır: görselli, tıklayarak geçilen 6 sayfalık özet (Giriş/Gelişme/Sonuç); Genel Bakış anasayfada.
- Çevrimiçi dünyalar Kayıtlı Oyunlar'da (Tek kişilik / Çevrimiçi); "Yeni dünya kur" port doluyken artık uyarır;
  temsili köyler seçim kartında büyük, sancaklar sol altta; Genel Bakış ipuçları okunur.
- Katılınan çevrimiçi oyunlar Kayıtlı Oyunlar'da (Aç ile yeniden bağlanır; şifre client.cfg'de düz metin);
  lobi anasayfanın kartında; kayıtlı dünyada "Kaç arkadaş" gizli. Ayrı portta lobili sunucuyla denendi.
- Kurulum (hız, mod, harita) medeniyet seçim ekranının kartında ikinci adım; seçim ekranı tam ekran kaplar;
  menü düğmesine ikinci basışta panelin kaybolması düzeldi.
- "Sunucu cevap vermiyor": kayıtlı dünyada kapalıyken geçen süre ilk girişte işleniyordu (×200'de 30+ sn);
  artık sunucu açılırken, port açılmadan önce işleniyor (`docs/mimari/cok_oyunculu.md` sonu). Optimizasyon
  önerisi uygulandı: simülasyon ~2,2 kat hızlı; tur bitince oyun biter, dünya durur, kazanan sayfası çıkar
  (Görkem'in kararı; "oyun serbest devam eder" kalktı).
- Effort uyarısı CLAUDE.md'den kaldırıldı (Görkem hep High kullanır).

### ▶ 2026-12-13: hükümdarlar orduyla yürüyor (uygulandı, kayıt v43; ayrıntı `docs/mimari/binalar_arastirma.md` §4.39 sonu)

Görkem'in isteği ve seçimleri (§4.39'daki "pasif, savaşa girmez, ölmez" kuralının yerini aldı; oyunda gözle denenmedi):
- Hükümdar orduyla sefere çıkar (gönderme penceresinde kahraman gibi seçilir). **Savaş etkileri yalnızca yanındaki
  orduda:** saldırı, ordu hızı, surlu hedefe saldırı, fetih sadakati, iyileşme. **Üretim, tahıl tüketimi, inşaat,
  Göçer süresi ve köy savunması eskisi gibi her yerde** (hükümdar sağken).
- **Ölüm:** kendi gücü yok; ordusu savaşı kaybedip tamamen yok olursa ölür, kazanırsa sağ döner. Ölen hükümdar
  Saraydan **ilk yetiştirmeyle aynı bedel ve süreyle** yeniden yetiştirilir.
- **Süre ve bedel:** 24 oyun saati / her kaynaktan 4.000 → **8 oyun saati / 10.000** (`rulers.json`).
- Alt oturumlar: Japon Konak boyutu (`japon-konak`), medeniyet seçim ekranı Gemini tasarımlarına göre
  (`civ-secim-ekrani`; `art/gemini/*_medeniyet_seçim_sayfası.jpeg`).

### ▶ 2026-12-13: arkadaş denemesinin geri bildirimleri

- **Keşif:** savunan gözcüler artık hiç ölmez; saldıranın kaybı savaştaki gibi (D/A)^1,5, başarısızlıkta hepsi
  (Görkem seçti; `Scouting.duel` `defender_ratio` hep 0; CLAUDE.md §5.7, Nasıl Oynanır metni).
- **Elle girilen sayılar:** SpinBox'a yazılan metin Enter/odak kaybına kadar değere geçmiyordu, odak kaybı da bir kare
  sonra işleniyordu ("Eğit"/"Takas et" eski değeri okuyordu); Pazar ve kervanda adım 50 yazılanı yuvarlıyordu.
  `NumberInput` (`scripts/ui/widgets/number_input.gd`): adım 1, oklar 50, yazdıkça değer, tıklayınca seçili; komuttan
  önce `NumberInput.read` (`SpinBox.apply`). Kışla/Ahır/Saray satırları, Pazar takası, kervan, sefer gönderme.
- **İbadethane kartı 00:00'da kalıyordu:** çevrimiçi görüntüde güçlendirmeler köy bölümünde, `blessings_changed`
  yayınlanmıyordu → sağ panel kartı bitmiş işi gösteriyordu (`GameState._emit_view_changes`). Ayrıca `BlessingBox`
  bedel renkleri artık canlı. Oyunda gözle denenmedi.
- Alt oturumlar (kendi worktree'lerinde): medeniyete özel sesler (`civ-sesler`), Roma binaları 2B PNG (`roma-png`);
  dalları Görkem'in onayıyla birleştirilecek.

### ▶ 2026-12-13: sıradaki adım

- Main push edildi. Performans düzeltmeleri (`b7f6dc5`) henüz bir sürümde değil: sıradaki sürüm **v0.8.2**
  (Görkem isterse; oyunda gözle denenmedi). Açık öneriler: kısmi sunucu görüntüsü, valinin sonucunu tick'ler arasında
  saklamak (aşağıdaki performans notu).
- CLAUDE.md 270 → 31 KB inceltildi (ayrıntılar `docs/mimari/`, dizin §4.9). Alt oturum kuralı CLAUDE.md §2 madde 7:
  görsel/ses işleri kendi worktree'sinde, oyun kuralları tek oturumda ana dalda; her konu yeni sohbet.

### ▶ 2026-12-13: performans ölçümü (×200, 51×51, 3'e 3 + 3 YZ)

- Görkem "nehir gibi özellikler oyunu yoruyorsa kaldıralım mı" diye sordu; önce ölçüldü. **Nehir yük değil:**
  `Rivers.travel_distance` önbellekli 1 µs (soğuk 131 µs), harita yenilemesine ~10 ms ekliyordu (artık kare başına
  önbellek), ilk harita açılışında ~380 ms'lik ayrıntılı kare kurulumu karelere yayılır.
- Asıl maliyetler ve düzeltmeler: (1) valinin "sıradaki an" taraması her olayda tüm köylerde, net üretimi köy başına
  3–6 kez hesaplıyordu → `Economy.begin_memo/end_memo` (saf hesap kapsamında net üretim ve kapasite bir kez) +
  `Simulation.advance`'ta vali sonucu yalnızca olayın oyuncusunun köylerinde yeniden hesaplanır (tek oyunculuda
  davranış aynı); (2) `Adventures.free_tiles` 51×51'de macera başına ~50 ms (6 oyuncu aynı tick'te → 300 ms) → dolu
  kareler bir kez toplanır, arazi `GameStateData.terrain_cache`'te; (3) haritada `construction_changed` → 20 ms'lik
  `_refresh_all` kaldırıldı; (4) sunucu dünyayı görüntü başına değil flush başına bir kez kodlar; (5) istemci aynı
  dünyada yol/arazi önbelleğini görüntüden görüntüye taşır.
- Sonuç: sunucu tick ort. 24 → 13–15 ms, en uzun 300–600 → 70–100 ms; istemci simülasyon adımı 17–19 → 10–11 ms.
  Kalan en büyük kalem: istemcide sunucu görüntüsünün işlenmesi (~23 ms, ~0,5/sn: decode 14 + JSON 5) — kısmi
  (değişen bölümler) görüntü önerildi, uygulanmadı. Ölçüm betikleri kalıcı değil (oturumun scratchpad'inde).

### ▶ 2026-12-13 gece: v0.8.0 sunucusu donuyordu (v0.8.1 ile düzeltildi)

- Görkem'in 3 kişilik çevrimiçi oyununda sunucu dondu, yeniden açılınca da aynı yerde takıldı ("Bağlanılıyor…").
  Neden: `Raids.departure_time` obayı varış anına göre seçiyordu, `_depart` çıkış anına göre; temizlenmiş ve varıştan
  önce dolan obada ordu kurulamıyor, `tick` "departed" deyip aynı anı sonsuza kadar işliyordu. Düzeltme: çıkış oba
  dolunca, kurulamazsa baskın ertelenir (test `test_raids.gd` sonu). İstemciye bağlanma zaman aşımı (25 sn) ve oyunda
  sunucu sessizliği uyarısı (30 sn). Görkem'in dünyasının kopyası (`world.json` 02:04) ile doğrulandı.
- **v0.8.1 yayınlandı (2026-12-13).** Zip'ten çıkan exe sunucusu Görkem'in donan dünyasının kopyasını açıp yetiştirdi ve cevap verdi; net_smoke geçti.
- Görkem için kalan: takılı eski sunucu penceresini kapatıp v0.8.1 ile "Oyun kur › Devam ettir"; arkadaşlar da
  v0.8.1'i indirmeli (eski istemcinin yerel simülasyonu da aynı hatayla donabilir). Sıradaki işi Görkem söyleyecek.

### ▶ v0.8.0 yayınlandı (2026-12-12 akşam; kayıt v42)

- GitHub Release `v0.8.0` (`build/SinirBeylikleri_v0.8.0.zip`, 242 MB); main push edildi. `test_tools` false.
- Zip'ten çıkan exe ile düz sunucu + `net_smoke` geçti; lobili sunucuda lobi akışı çalıştı, YZ ekleme beklendiği gibi
  `lobby_bots_off`. Exe denemesi sağ panelde "zaten bağlı" sinyal hatasını yakaladı (kasma düzeltmesinden; eğitim ve
  araştırma bölümleri yenilenmiyordu) → düzeltildi, yeniden dışa aktarıldı. İstemci exe'si ayrı kayıtla hatasız açıldı.
- `dist/OKUBENI.txt` lobiyi anlatıyor. Kalan: Görkem ve arkadaşlarının yeni dünyada denemesi.

### ▶ 2026-12-12 akşam: araziler Gemini çizimlerine göre low-poly

- Görkem "Gemini'ye arazi yaptırdım güzel oldu, kendin dener misin?" dedi: dört arazi türünün dört aşaması
  `art/gemini/arazi_*.jpg`'ye göre kodla yeniden kuruldu (CLAUDE.md §4.19 "Araziler Gemini çizimlerine göre").
  Kalın katmanlı blok, tek mesh (çizim çağrısı ~1.840 → ~306), alçak etiketler. Görkem'in dünyasının kopyasıyla
  oyunda ayrı pencerede çizildi; Görkem beğendi.

### ▶ 2026-12-12 akşam: çevrimiçi kasma giderildi

- Görkem'in 3'e 3 ×200 + 5 YZ oyununda kasma: (1) önceki oturumdan kalan takılmış test süreci 9 GB bellek tutuyordu
  (veri yarım düzenliyken başlatılmış; `run_tests.gd` artık veri bozuksa hemen durur); (2) sekme rozetleri her
  simülasyon adımında 202 görevi baştan denetliyordu (`Quests.is_available` O(n²), 25 ms; zincir önbelleği), (3) başka
  oyuncunun bina seviyesi değişince harita + bölge boyaması baştan kuruluyordu (`GameState._others_signature`).
- 2. tur (Görkem "hâlâ kasıyor"): vali + otomatik geliştirme açıkken istemci simülasyonu 12 ms'ydi
  (`production_per_hour` bonusu 18 kez hesaplıyordu; rehber seçimi yuva başına tekrar), gizli Araziler her inşaatta
  ~50 ms yenileniyordu (`EntityView` artık gizliyken erteler ve aynı bilgiyi yeniden uygulamaz), sağ panel aynı
  bölümü bir görüntüde birkaç kez kuruyordu (`_later`). Görkem'in dünyasının kopyası `--reset-password` ile kopyada
  açılıp kendi oyuncusuyla ölçüldü.
- Ölçüm yöntemi: ayrı portta lobili deneme sunucusu + ayrı APPDATA ile pencereli istemci, `-s` betiği autoload'lara
  `root.get_node("GameState")` ile erişir (derlemede autoload adları tanınmaz), sinyal bağlantılarını tek tek zamanlar.

### ▶ 2026-12-12 öğleden sonra: SIRADAKİ İŞ ve oturum özeti (yeni oturum buradan başlasın)

**Bu oturumda yapılanlar (hepsi commit'li, push EDİLMEDİ; v0.7.0'dan sonra; kayıt v42):**
1. Elçilik kaldırıldı, ittifaklar sabit takımlar oldu (CLAUDE.md §4.45): Herkes tek / 2'ye 2 / 3'e 3, tabiiyet hakkı
   yeniden Konak'ta.
2. Yapay zekâ oyuncular (§4.46, `core/Bots`, `data/bots.json`): valinin kurallarıyla gelişir, rakip oyunculara yağma,
   takım arkadaşına destek. Yalnızca `balance.test_tools` açıkken (ŞU AN TRUE — sürümden önce false yap).
   "Devam ettir"de eksik yapay zekâ sunucu açılırken eklenir (`--bots N`).
3. Japonya'nın Gemini çizimleri (§4.43 adım 5): Bushō teçhizatı + 16 bina (tek aşama, üç aşamada aynı çizim;
   `tools/bina_resimleri.py --paper --single`).
4. Açılış ekranı kartı kaydırılır; editörden sunucu konsollu açılır; SpinBox Enter'sız; giriş reddedilince
   "Bağlanılıyor…"da kalmıyor (sunucu hata mesajından sonra 0,5 sn bekleyip kapatır).
5. Haritada oyuncular ve sınırlar belirgin (§4.47): takım renkleri (sen mavi, arkadaş yeşil, rakip kırmızı), köyde halka
   + yüksek sancak + büyük etiket, kalın sınır + bölge boyaması, harita kutusu (`MapBox`: "Sınırlar" + oyuncu listesi).
6. **Oyun öncesi lobi (§4.48, son iş):** "Oyun kur › Yeni dünya kur" sunucuyu `--lobby` ile açar; Takım 1 / Takım 2
   sütunları, YZ ekle, kurucu ayarlar ve "Oyunu başlat" (`ServerLobby`, `LobbyScreen`). 620 test geçti; lobi ekranı ayrı
   pencerede çizildi. `tools/net_lobby_smoke.gd` gerçek sunucuda geçti (2026-12-12 akşam; sunucu:
   `--headless --path . res://scenes/server.tscn -- --port 7799 --data <geçici> --lobby --teams teams --invite 2`,
   sonra `-s res://tools/net_lobby_smoke.gd -- ws://127.0.0.1:7799 KOD1 KOD2`; `--teams teams` şart, yoksa lobi
   "Herkes tek" açılır — "Oyun kur" bunu kendisi verir). Takım arkadaşları yan yana, YZ karşıda başladı.
   **Kalan:** Görkem'in oyunda denemesi.

**Görkem'in makinesinde:** eski sunucu süreçleri açık kalabiliyor (Görev Yöneticisi'nden kapatıyor; Claude yalnızca
kendi başlattığı süreçleri kapatır). Sunucu dünyası `%APPDATA%/Godot/app_userdata/Sınır Beylikleri/server/`
(şu an yapay zekâsız 2'ye 2 dünya; lobiyi denemek için "Yeni dünya kur").

**Sıradaki:** ~~lobinin ağ denemesi~~ ✅ → Görkem'in denemesi → gelen geri bildirimler → yeni sürüm (v0.8.0; `test_tools`
false, dışa aktar, `tools/paketle.py`, zip exe ile sunucu + istemci denemesi, push, GitHub Release).

---

## Eski başlık (2026-12-13'e kadar)

Son güncelleme: 2026-12-13 (v0.8.1: sunucu donması düzeltildi) · Durum: **Faz 1–5 (prototipin birebir karşılığı) tamamlandı; yol haritası 6'dan
temalı binalar, vali, kahraman (+ maceralar), low-poly stil (tüm binalar + araziler) ve köy yaşamı tamamlandı.**
**Görsel temizlik turu (§6.1) tamamlandı; rakip beylikler tamamlandı; köy yaşamı kapatıldı. Oyun planı: `docs/OYUN_PLANI.md` (2026-09-30).**

## Eski oturum günlükleri

### ▶ 2026-12-12: Japonya'nın çizimleri oyunda (CLAUDE.md §4.43 adım 5)

- Bushō'nun tabanı + 16 eşya ve 16 bina (tek aşama; üç aşamada aynı çizim, Görkem'in kararı). Kâğıt dokulu zemin için
  `tools/bina_resimleri.py --paper --single`. Köy oyunun ışığıyla ayrı pencerede çizildi; oyunun içinde denenmedi.
  Push edilmedi.

### ▶ 2026-12-12: Yapay zekâ oyuncular (CLAUDE.md §4.46)

- "Oyun kur" ekranında "Yapay zekâ oyuncu" sayısı (yalnızca `balance.test_tools` açıkken; **şu an true, sürümden önce
  false yap**). Yapay zekâ valinin kurallarıyla gelişir, rakip oyunculara yağma, takım arkadaşına destek yollar
  (`core/Bots`, `data/bots.json`, sunucu `--bots N`). 615 test; gerçek sunucuda 2'ye 2 + 2 yapay zekâ denendi; panel ayrı
  pencerede çizildi. Oyunun içinde baştan sona denenmedi. Push edilmedi.

### ▶ 2026-12-12: Elçilik kaldırıldı, takım modları (kayıt v42; CLAUDE.md §4.45)

- Görkem'in isteği: Elçilik ve ittifak kurma kalktı; çevrimiçi oyun kurulurken Herkes tek / 2'ye 2 / 3'e 3 seçilir,
  oyuncu katılırken (davet kodunu yazınca) takımını seçer, takım arkadaşları halkada yan yana başlar. Tabiiyet hakkı
  yeniden Merkez Konak'ta. Destek, saldırı yasağı, rapor kopyası ve takımın birlikte kazanması aynen.
- 607 test, `tools/net_team_smoke.gd` gerçek sunucuda geçti; kurulum formu ve takım seçici ayrı pencerede çizildi.
  Oyunun içinde (gerçek "Oyun kur" akışı, harita) gözle denenmedi. Push edilmedi; yeni sürüm gerekir (kayıt v42).

### ▶ v0.7.0 yayınlandı (2026-12-11 gece; kayıt v41)

- GitHub Release `v0.7.0` (`build/SinirBeylikleri_v0.7.0.zip`); main push edildi. Zip'ten çıkan exe ile sunucu +
  `tools/net_smoke.gd` geçti, istemci exe'si ayrı kayıt klasörüyle (APPDATA geçici klasöre yönlendirilerek; Godot
  Windows'ta user:// yolunu APPDATA'dan alır, Görkem'in açık oyununun kaydına dokunmaz) hatasız açıldı.
  `assets/fields/*` (kullanılmayan 2B arazi resimleri) dışa aktarmadan hariç.
- Görkem ve arkadaşları deneyecek. Japonya'nın 17 binası ve Bushō'nun teçhizatı hâlâ Gemini bekliyor.

### ▶ 2026-12-11 gece, geç (yeni Gemini resimleri)

- Görkem'in kaydettiği 20 adsız resim tanınıp adlandırıldı ve işlendi: Daikan, Hatamoto (portre + tam boy), Bushō
  portresi, Japon amblemi (`civ_japon.png`; SVG silindi), dört Japon hükümdar ve dört vali portresi oyunda
  (`visuals.json`'daki geçici yollar gitti). `portre_resimleri.py` kâğıt beyazı kenarı, `figur_resimleri.py` magenta
  dışı çerçeveyi kendiliğinden kırpar (Viking portreleri de düzeldi). Tüm portrelerde mipmap açık.
- §14 arazilerin 16'sı da geldi (Ormanlık ve Tarla 0–1 yeniden; eski kareler `art/gemini/_kare/`); şablonun altıgenini
  tutmadılar, Görkem "olduğu gibi dene" dedi: Araziler 2B çizim (`SpriteFieldModel`, CLAUDE.md §4.44). Oyunun içinde
  denenmedi (ayrı pencerede oyunun ışığıyla çizildi): Görkem baksın, kötü duran arazi varsa yalnızca o yeniden çizdirilir.
  **Görkem beğenmedi, geri alındı** (low-poly araziler yeniden; 2B kod duruyor). Askerleri sıraya ekleme kaldırıldı.
- Bina adları tüm medeniyetlerde ortak (Kışla, Ahır, Elçilik…; Saray, İbadethane), özel ad seçim panelinde parantezde:
  "Kışla (Castra)", "Saray (Topkapı Sarayı)" (CLAUDE.md §4.35). Oyunun içinde denenmedi.
- Surlara ayrıntı (kaide, korniş, mazgal delikleri, alem, kapı çerçevesi, fenerler; Viking kalkanları, Japon taş
  fenerleri) ve kapılarda medeniyet bayrakları (CLAUDE.md §4.19 Sur). Ayrı pencerede dört medeniyetin üç aşaması çizildi.
- Japonya'dan kalan: Bushō tabanı + 16 eşya, 17 bina. Push edilmedi.

### ▶ SONRAKİ OTURUM BURADAN (2026-12-11 gece oturumunun tam özeti; ayrıntılar CLAUDE.md'de)

**Durum:** `main`, son commit `56a1061`. **GitHub'a gönderilmemiş 7 commit** (`1d41ec1`…`56a1061`; ondan öncekiler
2026-12-11 akşamı push edildi, `34744ec`'ye kadar). Sürüm (Release) çıkarılmadı; **sıradaki sürüm v0.7.0** (kayıt v41).
608 test geçiyor. Bu oturumdaki işlerin hiçbiri oyunun içinde denenmedi: Görkem oyunu açık tutuyordu; ekranlar ayrı
pencerede geçici SceneTree betikleriyle çizilip kontrol edildi (yöntem aşağıda "Yöntem"de).

**Bu oturumda yapılanlar (sırayla; hepsi Görkem'in isteği/kararı):**
1. **Feodal Japonya, dördüncü medeniyet** (CLAUDE.md §4.43): ayrı dalda başladı, Görkem'in isteğiyle main'e ileri
   sarılarak birleşti (dal ve klasörü silindi). Adım 1 çekirdek ve adlar (Buşido: piyade eğitimi −%15, iyileşme +%10;
   7 birlik, Jinja, 4 hükümdar, rakiplerin dörtte biri Japon klanı, tomoe bayrağı), adım 2 harita karesi ve köy
   minyatürü, adım 3 Japon suru, granit sokaklar ve kiraz ağaçları, 7 birlik simgesi, adım 4 Gemini §15 prompt'ları,
   adım 5 başladı: 5 birliğin (Ashigaru, Shinobi, Samuray, Kiba Musha, Kaitakusha) Gemini portre ve tam boy çizimi oyunda.
2. **Valinin "Sen yokken neler oldu?" penceresi** (§4.17; `core/AwaySummary`, `AwaySummaryWindow`); vali portreleri
   geçici, Gemini §16 bekleniyor.
3. **Görevlerde Araştırma sekmesi** + 15 yeni görev (ağaç toplamı, ibadethane güçlendirmeleri; §4.27; ödüller önerim).
4. **Düzeltmeler:** köy emri %25 eşiğinde asker çıkmıyordu (valinin otomatik işi eşiğin üstünü ayırıyordu; §4.13);
   rakip saldırısı raporunda saldırılan köyün adı (§4.31); sağ panelde uzun yazılar paneli ekranın dışına taşırıyordu,
   sayılar kesiliyordu.
5. **Valinin sırası tek havuz, en ucuz yapılabilen** (katı sıranın yerine; §4.17): araştırma ağacı, Silahhane donanımı,
   ibadethane güçlendirmeleri ve asker eğitimi de "Sıraya ekle" ile sıraya girer; sağ panelde tüm sıralar.
6. **Köy yerleşimi mahallelere ayrıldı** (askerî kapının solunda, geliştirme arkada, ekonomi sağda ve önde) ve yollar
   bağlı bir ağ oldu (§4.11 Köy).
7. **Tur sonu:** tur bitince eşkıya baskınları ve rakip saldırıları sona erer (`Victory.end_hostilities`); tur sonu
   penceresi yenilendi: kazanan medeniyetin amblemi ve adı, sonuç, turun özeti, senin turun (§4.27).

**Bekleyen / sıradaki:**
- **Gemini (Görkem çizdiriyor; DURUM bölümü güncel):** Japonya'nın kalan 37 resmi (Daikan, Hatamoto, Bushō portresi,
  amblem, 4 hükümdar, Bushō'nun tabanı + 16 eşya, 17 bina); §14 arazilerden 10'u alındı (`art/gemini/arazi_*.jpg`; Kil 0–3,
  Demir 0–3, Tarla 2–3), **Ormanlık 0–3 ve Tarla 0–1 kare çizildi, §14.4 ile yeniden** isteniyor; §16 4 vali portresi.
  Araziler 16'sı tamamlanınca oyuna konacak (Gemini şablonun boyutunu/yerini korumadı: her resim tek tek ölçülüp
  ölçeklenecek; `SpriteBuildingModel` kalıbı, seviye 0/1/4/8 → aşama 0/1/2/3).
- Resimler geldiğinde: `python tools/figur_resimleri.py japon_<rol>`, `portre_resimleri.py`, `amblem_resimleri.py`,
  `kahraman_katman.py japon`, `bina_resimleri.py japon_<bina>` (+ `--hd`), sonra `visuals.json`'daki geçici yollar.
  Gemini'nin adsız dosyaları (`Gemini_Generated_Image_…`) içerik görülerek adlandırılır (özet sayfası:
  `PIL` ile küçük resim ızgarası).
- **Gemini paylaşım bağlantısından indirme işe yaramıyor:** sayfa resimleri yalnızca kendi içinde tutuyor, dışarı
  aktarmayı (indirme, yerel alıcı, çerçeve) güvenlik kuralı engelliyor. Görkem resimleri kendisi `art/gemini/`'ye
  kaydediyor.
- **v0.7.0 sürümü** (önce sor): dışa aktar → `python tools/paketle.py 0.7.0` → zip'ten çıkan exe ile sunucu +
  `tools/net_smoke.gd` ve istemciyi aç → onayla push + `gh release create`. Yeni dosyalar exe'de denenmeli: Japon
  bayrağı ve amblemi (SVG), Japon simgeleri, yeni portre/çizim PNG'leri.
- **Görkem'in oyunda denemesi:** tek havuz sırası ve "Sıraya ekle" düğmeleri, valinin penceresi, yeni köy yerleşimi
  (üç medeniyette çizildi), Japon köyü, tur sonu penceresi.

### ▶ 2026-12-11 gece, son (Görkem'in 3 maddesi)

- Sağ panelde asker sayıları kesiliyordu (uzun yazılar paneli ekranın sağına taşırıyordu) → düzeltildi.
- Valinin sırası artık tek havuz, en ucuz yapılabilen (Görkem seçti); araştırma ağacı, donanım, güçlendirme ve asker
  eğitimi de "Sıraya ekle" ile sıraya girer (CLAUDE.md §4.17). Oyunda gözle denenmedi (ağaç sayfası ve sağ panel ayrı
  pencerede çizildi). Push edilmedi.

### ▶ 2026-12-11 gece (Japonya'dan sonra; Görkem'in 4 maddesi)

- GitHub'a 50 commit gönderildi (main 34744ec'ye kadar; Görkem "commit gönder" dedi). Sürüm (Release) çıkarılmadı.
- (1) Köy emri %25 eşiğinde asker çıkmıyordu: valinin otomatik seçtiği iş eşiğin üstünü de ayırıyordu → düzeltildi
  (CLAUDE.md §4.13). (2) "Sen yokken neler oldu?" penceresi, vali portreli (§4.17; portreler geçici, Gemini §16).
  (3) Görevlerde Araştırma sekmesi + 15 yeni görev (§4.27; ödüller önerim). (4) Savunma raporunda Bey ayrı: kasabada
  askerler komşu köydeyken doğru davranış; raporda saldırılan köyün adı eksikti → eklendi (§4.31).
- Oyunda gözle denenmedi (pencere ayrı pencerede örnek veriyle çizildi).

### ▶ Feodal Japonya (main'de; 2026-12-11 gece)

- Görkem dördüncü medeniyet istedi, ayrı dalda. Tasarım ve adım 1 CLAUDE.md §4.43: Buşido bonusları (piyade eğitimi
  −%15, iyileşme +%10), yedi birlik, Japon adları, Jinja, dört hükümdar, rakiplerin dörtte biri Japon klanı, bayrak.
  598 test geçiyor. Görseller geçici (Osmanlı karşılığı).
- Adım 2 ✅ haritada Japon klanı kalesi, oyuncu köyü ve Araziler minyatürü (CLAUDE.md §4.43).
- Görkem 3. adımda "mainden devam edelim" dedi: dal main'e ileri sarılarak birleşti, dal ve klasörü silindi.
- Adım 3 ✅ Japon suru (ishigaki + beyaz duvar + yagura + yaguramon), granit sokaklar ve kiraz ağaçları, yedi birlik simgesi.
- Adım 4 ✅ Gemini §15 prompt'ları (birlikler, Bushō ve teçhizatı, amblem, hükümdarlar, 17 bina); araçlar `japon_<rol>`'ü tanır.
- Sıradaki: (5) Görkem'in Gemini resimleri gelince
  yerleştirme (binalar köyde 2B, `japon:<bina>` kuralları; resim araçlarına `japon_<rol>` eşlemesi).
- Görkem'in örnek samuray resmi pngtree filigranlı stok görsel: kullanılmaz, Gemini'ye sözle tarif edilir.

### ▶ SONRAKİ OTURUM BURADAN (2026-12-11 akşamı oturumunun özeti; ayrıntılar CLAUDE.md'de)

**Durum:** `main` dalı, son commit `3dcb229`; **GitHub'a gönderilmemiş 45 commit** (v0.6.0'dan beri). **Kayıt v41.**
590 test geçiyor. Bu oturumdaki işlerin hiçbiri oyunda gözle denenmedi: Görkem oyunu açık tutuyordu (kayda dokunmamak
için oyun çalıştırılmadı); görsel işler ayrı pencerede çizen geçici betiklerle kontrol edildi (aşağıda "Yöntem").
Görkem'in açık oyunu eski (v40) kodla çalışıyordu: yeniden başlatınca kayıt v41'e göç eder.

**Bu oturumda yapılanlar (sırayla; hepsi Görkem'in isteği/kararı):**
1. **Vikingler main'e birleştirildi** (`claude/eloquent-kepler-d602da`; 9 dosyada çakışma çözüldü). Vikingler
   CLAUDE.md §4.42 (nehirler §4.40). Gemini §13.2'nin 17 Viking binası köyde 2B (Thing/Hof/Konungshöll adsız gelmişti,
   içerikten tanınıp `bina_viking_elcilik/cami/saray.jpg` adıyla kopyalandı); 4 Viking hükümdar portresi; başlangıç
   menüsünde Viking rengi ve Langhus önizlemesi. `tools/bina_resimleri.py --holes` (sundurma içindeki zemin cepleri).
2. **Harita ve nehirler (§4.40):** göller görünür oldu (çevre çayır levhası haritanın üstünden geçip gölleri
   örtüyordu → çerçeve + `map_floor_y`); nehir karelerinde akan su (`Rivers.flow`, `map_tile_model._flow_water`);
   yolundaki göller nehir olur, çıkmaz kollar atılır (`Rivers._tidy`, eski kayıtlarda da); nehir harita kenarından
   çevre ormanına uzanır (`map_view._river_extensions`, `Scenery` birden çok nehir).
3. **Şehir görünümü medeniyete göre** yeniden kurulur (`village_view._on_state_loaded`; Roma bazaltı ve Viking
   sokakları önceden hiç görünmüyordu). Viking sokakları tahta yerine gri taş, toprak açık ve daha çimenli.
4. **Üst çubuk:** kaynak ipucunda üretimin dökümü (`Economy.production_breakdown`, `UiText.production_tooltip`); tahılda
   "net" yazar (sağ panelin Üretim listesi brüt gösterir).
5. **Düzeltmeler:** baskınlar yeniden açılınca olağan aralıkla gelir (gerçek dakika gecikmesi kaldırıldı); kahraman
   sayfasında ve sık yenilenen panellerde düğmeler basınca tetiklenir.
6. **İbadethane güçlendirmeleri Silahhane gibi araştırılır** (köy başına, bedel taban × 2 × 1,3^seviye; §4.38,
   `core/Blessings`); **Saraydaki hükümdarların hepsine sahip olunur**, etkiler toplanır (§4.39). Kayıt v41.
7. **Genel Bakış:** medeniyet seçici, hükümdar ve kahraman sayfaları (§4.19).
8. **Köy emrine eşik** (%25/%50/%75; §4.13), **baskın ordusu obadaki askerlerle sınırlı** (sağ kalanlar döner; §4.15),
   **rapordaki oba başlığı haritada kareyi açar**, **Pazar'dan elle hammadde gönderme** (kapasite yoldaki kervanlarla
   paylaşılır; §4.32), takasta kaynak simgeleri.
9. **Kahraman silahı daha sık bulur** (yuva ağırlığı), **vaha kahramanla ilhak edilir** (tıklamayla ilhak kaldırıldı;
   §4.18), **sefer sancakları büyüdü ve medeniyet bayraklarını taşır** (`assets/flags/*.svg`, §4.40 sonu).
10. **Keşifte gözcüler savaş formülüyle karşılaşır** (`core/Scouting`, `scout_power`; CLAUDE.md §5.7 Keşif);
    **rakiplerin gözcüleri** 2 + 2 × seviye (saldırıya katılmazlar).
11. **Araziler için Gemini §14 prompt'ları** (16 resim) ve altıgen şablon (`art/gemini/sablon_arazi.png`,
    `tools/arazi_sablonu.gd`).

**Bekleyen / sıradaki:**
- **Gemini §14 arazi resimleri** (16): gelince macenta zeminden ayırıp şablondaki altıgene göre kes, Araziler'de 2B çizim
  yap (`SpriteBuildingModel` kalıbı; seviye 0/1/4/8 → aşama 0/1/2/3). Şablon 1024 px, altıgen alt kısımda; anchor
  şablondan ölçülebilir (aynı kamera).
- **Görkem'in oyunda denemesi:** yukarıdaki her şey (özellikle güçlendirme araştırması, çoklu hükümdar, Genel Bakış,
  eşik, elle kervan, keşif, vaha ilhakı, bayraklar, nehir).
- **v0.7.0 sürümü** (önce sor): dışa aktar → `python tools/paketle.py 0.7.0` → zip'ten çıkan exe ile sunucu +
  `tools/net_smoke.gd` ve istemciyi aç → onayla push + `gh release create`. Yeni dosya türleri: `assets/flags/*.svg`
  (`importer="keep"`, `export_presets.cfg` include'da), Viking PNG'leri; exe'de mutlaka dene.
- **Konuşulup bekletilen:** yolda eşkıyayla karşılaşmada ayrı "meydan muharebesi" kuralı (şimdilik saldıran = oyuncu,
  savunan = eşkıya; Görkem "şimdilik kalsın" dedi). Roma ev çizimleri yok (mahalle evleri yalnız Osmanlı).

**Yöntem (oyun açıkken görsel kontrol):** `GameState.data`'yı `GameStateData.create_new(...)` ile doğrudan kurup
`hud.tscn`/`map_view.tscn`'i ayrı pencerede açan geçici SceneTree betikleri (SaveSystem başlamaz, kayda dokunmaz);
görünüm geçişi için `EventBus.view_changed.emit(...)`, panel kaydırma `ScrollContainer.scroll_vertical`. Oyun
kapalıyken Movie Maker: `main.gd`'ye `# GECICI` satırları + kaydı önce yedekle, sonra geri koy (hash karşılaştır).
Kayıt yazılıyor mu: `save.json`'ın değişme saatine bak. Python ile dosya yazarken `newline=''` (yoksa CRLF).

### Vikingler (ayrıntı; önceki not)

- Görkem'in seçimleri ve kurallar CLAUDE.md §4.42'de: ordu hızı +%15 ve saldırı +%5, yedi Viking birliği (Karl,
  Njósnari, Berserker, Hirdman, Bóndi, Goði, Varang Muhafızı), İskandinav bina/unvan/köy adları, Hof (Odin, Freyr,
  Valhalla, Eir), dört hükümdar (Ragnar, Harald Hardrada, Kızıl Erik, Büyük Knut), rakiplerin üçte biri Viking yurdu.
- Görseller geçici: portre/çizimler Osmanlı karşılığınınki, binalar Osmanlı görünümü; simgeler SVG, harita karesi ve
  köy minyatürü kodla. Gemini §13 bekleniyor (gelince `figur_resimleri.py` / `portre_resimleri.py`'ye `viking_<rol>`
  eşlemesi eklenmeli).
- Sonra: Gemini §13.1 (Bey katmanları) ve §13.2 (17 Viking binası, temiz) promptları; Viking suru kodla (toprak sur +
  kazık çit + ahşap kuleler, CLAUDE.md §4.42) ve tahta döşeli Viking sokakları. Gemini'den 37 resim geldi ve oyunda (birlikler, Bey ve
  teçhizatı, amblem; hükümdar portreleri ham olarak `art/gemini/`'de); bekleyen §13.2 17 Viking binası.
- Kayıt sürümü değişmedi (v39); veri parmak izi değişti. 572 test geçiyordu (birleştirmeden önce). Oyunda gözle denenmedi (kurulum ekranında
  üçüncü düğme, Viking köyü, Hof/Konungshöll panelleri).
- Birleştirmede çakışabilecek dosyalar: `data/civilizations.json`, `data/units.json`, `data/rulers.json`,
  `data/buildings.json` (cami/saray açıklaması ve `civ_effects`), `data/rivals.json`, `data/visuals.json`,
  `scripts/ui/ui_text.gd` (`rival_kind` artık db alır, `civ_effect_text`), `scripts/ui/overview_page.gd`,
  `scripts/world/models/{building,map_tile,village_hex}_model.gd`, `CLAUDE.md`, `docs/GEMINI_PROMPTLARI.md`.

### ▶ 2026-12-10: eşkıya baskınları yürüyen ordu oldu + kahraman teçhizat görselleri sürüyor

- **▶ SONRAKİ OTURUM (Görkem'in 2026-12-11 soruları; ekran görüntüsü: tam gelişmiş Osmanlı köyü, 2B binalar):**
  1. ✅ **Hamam ve Ahır surun arkasında kalıyordu** (2026-12-11 çözüldü, Görkem "suru büyüt" dedi): sur elipsi
     21 × 14,5 → 24 × 17, köy zemini 48 × 36 → 56 × 42, uzak katmanın tarım kuşağı/açık halka +4 m. Ölçüm (aşama 3,
     duvar 2,1 m): önceden Ahır 1,3 m, Hamam 0,9, Dökümhane 0,5 örtülüyordu, şimdi hiçbir duvar arsa örtmüyor; yalnızca
     kapı kulelerinin külahları Hamam'ın sol ön köşesine biraz değiyor (Hamam kapıyla aynı ekran sütununda).
     Önizleme yöntemi: tüm binaları en yüksek aşamada arsalarına koyup oyunun kamerasıyla çizen geçici SceneTree
     betiği (`tools/model_onizle.gd` kalıbı), oyun kaydına dokunmaz.
  2. ✅ **Şehir görünümü** (2026-12-11, Görkem: "köyü şehre benzet"; Gemini'nin şehir çizimi `art/gemini/sehir_osm.jpg`
     örnek): CLAUDE.md §4.38. **Mahalle evleri** ✅ (2026-12-11): Gemini `ev_osm_1/2`, boş yerlere 2B levha,
     nüfusla çoğalır (CLAUDE.md §4.38). Roma için ev çizimi yok (istenirse Gemini'ye `ev_roma_1/2`). Açılış ekranı arka
     planı olarak şehir resmi istenmedi.
  3. ✅ **Taş döşeli, kıvrımlı yollar ve meydan** (2026-12-11; `TownStreets`, CLAUDE.md §4.38).
  3b. ✅ **Cami** (Roma'da Templum; 2026-12-11; CLAUDE.md §4.38): geçici 3B modelle oyunda; Görkem bedeli onayladı ve 8
     güçlendirmenin hepsini seçti (Osmanlı 4, Roma 4; CLAUDE.md §4.38, `core/CivEffects`). Gemini §11 geldi:
     Osmanlı Camisi köyde 2B, Templum 3B model + arayüz resmi.
  3c. ✅ **Saray, Yeniçeri/Praetorianus, hükümdarlar** (2026-12-11; CLAUDE.md §4.39; kayıt v39). Gemini §12 geldi:
     Topkapı Sarayı köyde 2B, Palatium 3B + arayüz resmi, birlik portre/çizimleri, hükümdar portreleri (Saray kutusu,
     sağ panel, başlangıç menüsü).
  6. ✅ **Başlangıç menüsü** (2026-12-11; CLAUDE.md §4.41): tam ekran medeniyet seçimi. Vikingler birleşti: renk verildi, önizleme §13.2'yi bekliyor. Önceki not: Vikingler dalı birleşince
     `civilizations.json`'da Vikinglere `color` ve `preview` verilmeli. Hükümdar portreleri bu ekranda da
     (medeniyet kartındaki HÜKÜMDARLAR, ipucunda etkileri).
  4. ✅ **Hareketli su efekti** (2026-12-11; CLAUDE.md §4.36 "Hareketli su"; başka bir 2B çizimin suyu da
     hareketlensin istenirse `tools/su_maskesi.py`'ye bölgesini ekle ve visuals.json'a `water_mask`). Önceki not: 3B suya (harita gölleri/vahalar, Hızarhane kanalı, ileride nehir) dalga ve parıltı
     kayan gölgelendirici; 2B çizimlerdeki suya (Hızarhane 3 kanalı) resmin mavi piksellerine kayan parıltı ekleyen
     sprite gölgelendiricisi.
  5. ✅ **Akan nehir (görsel)** (2026-12-11; CLAUDE.md §4.36 "Akan nehir"): Köy ve Araziler çevresinde, köprülü.
     ✅ Haritada kurallı nehir de yapıldı (CLAUDE.md §4.40; kayıt v40). Önceki not: evet. Önce yalnızca görsel: Köy ve Araziler çevresinde (`Scenery`) kıvrımlı nehir + köprü, akan
     su gölgelendiricisiyle. Haritada nehir (geçiş yavaşlatır mı, köprüler?) oyun kuralı olur; Görkem'e sorulacak.
  Ayrıca bekleyen: dönen kanat/çark hızının ve şehir görünümünün oyunda gözle denenmesi, yeni sürüm (v0.7.0; push
  edilmemiş çok sayıda commit var; veri parmak izi değişti). Kalan 11 temiz çizim 2026-12-11'de geldi ve oyunda.
  **Gemini paylaşımından indirme:** paylaşım sayfasındaki resimlerin sırası `performance` listesindekiyle aynı çıktı;
  küçükleri sayfada tuvale çizip (indirmeden) ekran görüntüsüyle tanımak yetti.

- **v0.6.0 yayınlandı (2026-12-10):** https://github.com/gsahin96/sinir-beylikleri/releases/tag/v0.6.0
  (`build/SinirBeylikleri_v0.6.0.zip`, 92,9 MB, kayıt v38; zip'ten çıkarılan exe 51×51 sunucu kipinde net_smoke'u
  geçti, istemci hatasız açılıp kaydı yükledi). Her şey push edildi. **Osmanlı bina çizimleri
  geldi ve oyunda** (2026-12-10; `assets/buildings/osmanli/`, visuals.json Osmanlı kurallarında `params.image`;
  push edilmedi, sonraki sürüme girecek). **16 Osmanlı binasının 3B modeli çizimlere göre yenilendi** (`OttomanModel`,
  CLAUDE.md §4.19 sonu; kırma çatıların ters dolanması düzeldi) ve **ortam efektleri** eklendi (bacalardan duman,
  rüzgârda sallanan ağaç ve bayraklar, uçuşan yapraklar; Köy ve Araziler; Ayarlar › Görüntü; CLAUDE.md §4.36).
  Push edilmedi. Ardından yapraklar kapatıldı, `docs/GEMINI_3B_DENEME.md` (Gemini'ye 3B model şartnamesi) yazıldı
  ve **2B çizim denemesi** yapıldı: Osmanlı Konak ve Depo köyde Gemini çiziminin kendisiyle görünüyor
  (`SpriteBuildingModel`, CLAUDE.md §4.37). **Karar: 2B.** 2026-12-11: Sur dışındaki 15 Osmanlı binası 2B (Konak, Depo, Değirmen, Hızarhane temiz yeni
  çizimlerle; kalan 11'i özgün çizimle, temiz sürümleri GEMINI_PROMPTLARI §9'dan bekleniyor), Değirmen kanadı ve
  Hızarhane çarkı ayrı resim olarak dönüyor (CLAUDE.md §4.37). Push edilmedi.

- **Fetih köy hakkı istemez** (Görkem'in kararı; CLAUDE.md §4.22 sonu): Göçerle hakları dolduran oyuncu bölge
  alamıyor, bölgesiz unvan/hak da alamıyordu. Fethedilen köyler hak kullanmıyor; Görkem'in kaydındaki çıkmaz açılır.
- **Kayıtlı oyunlar** (Görkem'in isteği; CLAUDE.md §4.10): açılış ekranında liste, "Yeni oyun" eskisini saklar,
  oynanmayan oyun dondurulur (kaydın saat kayması). Ordu satırlarında birlik adları. Oyunda gözle denenmedi
  (oyun açıkken gerçek kayıtlarla denemek çakışırdı; testler ayrı klasörde).

- **Eşkıya baskınları (Görkem'in isteği):** baskın artık obadan köye gerçekten yürüyen bir ordu (×200'de hızlı, en
  az 15 sn uyarı), kalkış obası sabit, yoldayken o obaya yağma seferi gönderilirse ordular **yolda karşılaşıp
  savaşır** (CLAUDE.md §4.15 "Yürüyen baskın ordusu"; kayıt v38; 548 test). Oyunda gözle denenmedi.
- **Kahraman teçhizat katmanları tamamlandı:** Gemini'den 38 resim (iki taban, 32 eşya, 4 binek) kesilip
  `assets/figures/hero_<medeniyet>/` ve `hero_mounts/`'a kondu, `HeroFigure` artık bu PNG katmanlarını kullanıyor;
  eski SVG katmanları kaldırıldı (CLAUDE.md §4.18). Gemini'den bekleyen görsel yok. Gemini paylaşımında resimler
  yükleme sırasında listelenir; bu kez 90 resmin küçükleri indirilip numaralı sayfada gözle etiketlendi, hizası
  tabanla farkı ölçülerek doğrulandı (yöntem işe yaradı).

### ▶ Önceki oturum (2026-12-09 gecesi — medeniyetler)

**Önce oku:** CLAUDE.md §4.34 (oyun kurulumu, harita boyutları) ve **§4.35 (medeniyetler — bu oturumun bütün işi)**,
`docs/TASARIM_MEDENIYET.md` (kararlar, Roma birlik sayıları, ölçüm), `docs/GEMINI_PROMPTLARI.md` (en başta **DURUM**:
hangi görsel geldi ✅ / bekliyor ⏳).

**Durum (hepsi commit'li, GitHub'a GÖNDERİLMEDİ; 542 test geçiyor; kayıt v37):**
- v0.4.0 yayında (oyun kurulum ekranı, 15/25/51 harita, oyunun içinden çevrimiçi kurma). Sonrası v0.5.0 olacak:
  medeniyetler + Gemini görselleri. Arkadaşların v0.4.0 exe'si v37 kaydını ve yeni veriyi açamaz.
- **Medeniyetler (Osmanlı + Klasik Roma):** adım 1 çekirdek (Roma birlikleri rolle eşlenir, bonuslar), adım 2
  kurulum ekranında / çevrimiçi kurmada / katılmada seçim + Roma adları (binalar, kahraman Tribunus, görev ve
  bildirim metinleri), adım 3 rakiplerin yarısı Roma şehri (gerçek antik Anadolu adları, Roma birlikleri), Roma
  unvanları (Decurio → Proconsul) ve köy adları (Apollonia…), Roma köyü haritada ve Araziler minyatüründe, Roma
  birlik simgeleri ve kahramanın katmanlı Roma çizimi. Eşyalar ortak (Görkem'in kararı).
- **Gemini görselleri:** tüm karakter çizimleri oyunda (13 tam boy + 19 portre: Osmanlı 7, Roma 7, NPC 5). Roma
  binalarından 5'i oyunda (3B model + arayüzde aşama resmi): Forum, Horreum, Granarium, Castra, Murus.
- **Gemini seti tamamlandı (2026-12-09 akşamı):** kalan 11 Roma binası arayüzde aşama resmi olarak (`roma:<bina>`
  kuralları; 3B'de şimdilik Osmanlı modeli) ve iki amblem medeniyet seçicide (`tools/amblem_resimleri.py`,
  `assets/icons/civ_*.png`). Gemini'den beklenen görsel kalmadı.
- **11 Roma binasının 3B modeli yazıldı (2026-12-09 gecesi):** Macellum, Cryptoporticus, Pistrinum, Serraria,
  Figlina, Fabrica, Thermae, Stabulum, Armamentarium, Curia, Bibliotheca (CLAUDE.md §4.35). Her biri
  `tools/model_onizle.gd` ile referans resimle yan yana karşılaştırıldı; gerçek oyunda Roma köyünde birlikte
  görülmedi.
- **v0.5.0 yayınlandı (2026-12-09):** https://github.com/gsahin96/sinir-beylikleri/releases/tag/v0.5.0
  (`build/SinirBeylikleri_v0.5.0.zip`, 87,7 MB, kayıt v37; zip'ten çıkarılan exe 51×51 sunucu kipinde net_smoke'u
  geçti, istemci hatasız açıldı). Her şey push edildi. **Sıradaki:** Görkem'in ve arkadaşlarının oynaması; çevrimiçi
  Roma katılımı gerçek arkadaş bağlantısıyla henüz denenmedi.
- **Yayında yakalanan hata (düzeltildi):** `VisualsDef` görselleri `FileAccess.file_exists` ile doğruluyordu; dışa
  aktarılan oyunda PNG'lerin ham dosyası pakette olmadığından exe veri doğrulamasında duruyordu (Gemini PNG'leri
  geldiğinden beri). Artık `VisualsDef.asset_exists`: SVG ham dosya, diğerleri `ResourceLoader.exists`. Ders: yeni
  türde dosya ekleyince dışa aktarılmış exe ile mutlaka dene (testler editörde çalıştığı için yakalamaz).
- **Bu turda öğrenilen:** paylaşım sayfasının `performance` kaynak listesi sayfa sırasında DEĞİL, yükleme sırasındadır
  (sayfa açılışta son yanıtı önce yükler: yeni resimler listenin BAŞINDA çıktı). Resimler sayfada `blob:` olduğundan
  adresle eşleşmez; güvenli yol: tüm adreslerin `=s300` küçüklerini indirip boyut/içerikten tanımak. Son yanıtta
  metin yoktu (yalnızca resimler), sıra prompt dosyasındaki sırayla aynıydı. Gemini bu kez JPEG verdi.

**Gemini görsellerini alma yöntemi (bu oturumda 4 kez yapıldı):**
1. Görkem `https://share.gemini.google/...` bağlantısı verir. Paylaşım, yayınlandığı andaki **dondurulmuş kopyadır**:
   yeni resimler için Görkem'in yeniden paylaşması gerekir.
2. Yerleşik tarayıcıda aç (`preview_start` url, `attestation: user_requested_site`); sayfa resimleri kaydırdıkça yükler:
   `document.querySelector('.content-container')` öğesini adım adım kaydır (bütün sayfayı birden kaydırma sekmeyi
   kapatabiliyor). Resim adresleri: `performance.getEntriesByType('resource')` içinde
   `https://lh3.googleusercontent.com/gg/...` (sayfadaki sırayla; `=` sonrası boyut ekini at, `=s0` ile tam boy).
   Yeni resimler listenin başında da olabilir (yükleme sırası; 17 → 27 → 37 → 50 resim). Sohbet metni (get_page_text / son
   "Siz şunu dediniz" bölümü) hangi resmin ne olduğunu sırayla yazar.
3. İndirme izni: CLAUDE.md §2.3 gereği dosya/kaynak/boyut söyleyip onay al (Görkem açıkça "indir" dediyse yeterli).
   `curl -sI "<url>=s0"` türü ve boyutu verir; `curl -sf "<url>=s0" -o art/gemini/<ad>.<png|jpg>` (var olanın üstüne
   yazma). İndirdikten sonra adlarla etiketli bir önizleme sayfası çizip **her resmin doğru ada gittiğini gözle doğrula**.
4. Oyuna koyma araçları (hepsi `art/gemini`'den okur):
   - bina: `python tools/bina_resimleri.py roma_<bina>` → `assets/buildings/roma/<bina>_<1..3>.png`; sonra
     `visuals.json`'a `"roma:<bina>"` kuralı (Osmanlı kuralının kopyası + `params.image`), 3B model
     `scripts/world/models/<roma_adı>_model.gd` (`RomanModel`'den; Forum/Horreum/Granarium/Castra örnek) + sahne
     (`scenes/models/konak_model.tscn`'den kopyala, script yolunu değiştir), `tools/model_onizle.gd -- roma:<bina>
     <png>` ile referansla karşılaştır.
   - tam boy: `python tools/figur_resimleri.py` (magenta zemini siler) → `assets/figures/<kimlik>.png`.
   - portre: `python tools/portre_resimleri.py` → `assets/portraits/<kimlik>.png` (yuvarlak çerçeve).
   - Yeni PNG'lerden sonra `--import`, sonra `.png.import` dosyalarında `mipmaps/generate=true`, tekrar `--import`.
   - Amblemler için henüz kod yok: `CivPicker` (`scripts/ui/widgets/civ_picker.gd`) düğmelerine simge olarak
     eklenecek (magenta zemin silinmeli; figur aracının `key_magenta`'sı kullanılabilir).
5. Her turdan sonra `docs/GEMINI_PROMPTLARI.md` › DURUM ve tablolardaki işaretleri (✅ / ☑️ / ⏳ / ➖) güncelle.
   Gemini kendi sohbetinde "md'yi güncelledim" der ama o yalnızca Gemini'deki kopyadır.

**Sonra:** Görkem'in oyunda Roma'yı denemesi; v0.5.0 paketleme (dışa aktar → `python tools/paketle.py 0.5.0` → exe
ile sunucu + `tools/net_smoke.gd` → GitHub Release, önce sor). Çevrimiçi Roma katılımı gerçek sunucuda denenmedi.
**Ayrı, sorulacak hata:** `BuildingModel._hip_roof_mesh` ters dolanıyor (Osmanlı çatılarının iç yüzleri görünüyor,
çatılar koyu); düzeltirse bütün Osmanlı çatıları açılır — Görkem'e sorulmadı.

**Öğrenilenler (bu oturum):** Godot'da ön yüz saat yönünde dolanır (SurfaceTool üçgenleri; `RomanModel._tri_mesh`
doğru örnek). Heredoc `\` satır devamını yiyor: GDScript düzenlemesini Write ile yazılmış .py dosyasından ya da Edit
aracıyla yap. Testlerde `real_db()` medeniyet bonuslarını kapatır, `civ_db()` açık veri verir. `-I` bayrağıyla
Python kullanıcı paketlerini (PIL) görmez. Godot önizleme için pencereli çalıştır (`tools/model_onizle.gd`,
`tools/svg_onizle.gd` headless çalışır).

### ▶ Önceki oturum (2026-12-07 gecesi)
- **Valinin odağı** (Görkem onayladı; `docs/TASARIM_VALI_ODAK.md`, CLAUDE.md §4.17 sonu): Rehber/Ekonomi/Savunma/
  Saldırı, varsayılan Ekonomi; odakla inşaat, eğitim (gelirin %40'ı) ve Saldırı'da otomatik oba/vaha yağması
  (`AutoRaid`), kayıt v33. Görkem oyunda denemedi.
- **Genel Bakış'ta geliştirmeler + macera sırası** (Görkem'in isteği): birlik değerleri "10 +1,3" (yeşil artış:
  Silahhane + Medrese), Silahhane/Medrese düğmeleri; kahraman seferdeyken "dönünce yolla" macera sırası (kayıt v32).
- **Kahraman sekmesi ve envanter tamamlandı** (Görkem onayladı; `docs/TASARIM_ENVANTER.md`, CLAUDE.md §4.18 sonu):
  maceralardan eşya (5 yuva, 3 derece, 15 eşya), tak/çıkar/bozdur, kayıt v31, yeni sekme 5 "Kahraman" (sekme
  numaraları kaydı: Raporlar 6, Görevler 7, İstatistikler 8). Sağ panelde köy ordusunda kahraman satırı.
  Rehber sırası: yeni görev eklenince `tools/quest_order.gd -- --write`.
- **Rehber en kolaydan en zora + vali rehberi izler** (Görkem'in isteği; CLAUDE.md §4.27 ve §4.17): sıra
  `tools/quest_difficulty.gd` tahminine göre (`tools/quest_order.gd -- --write`; yeni görev eklenince çalıştır, test
  denetler), otomatik geliştiren vali `AutoBuild.guide_job` ile rehber sırasındaki ilk inşaat işini (gereksinimleriyle)
  seçer. Görkem henüz oyunda denemedi.
- **Medrese + araştırma ağacı tamamlandı** (Görkem sayıları onayladı; CLAUDE.md §4.33, `docs/TASARIM_MEDRESE.md`):
  `data/research_tree.json` (19 düğüm, 3 dal, 3 kademe), `ResearchTree` çekirdeği (kayıt v30), 17 etki türü kurallara
  bağlı (üretim, depo, inşaat/eğitim süresi, tüketim, saldırı/savunma donanıma eklenir, taşıma, yürüyüş, Sığınak, Sur
  bonusu, kahraman, kervan), Medrese binası (arsa `[0,-11]`, low-poly 3 aşama, 6 görev; toplam 182 görev), ağaç
  sayfası (`TreePage`; Medrese panelinden ve sağ paneldeki Medrese kartından açılır). 4 commit; 478 test geçiyor.
- **Kalan:** Görkem'in oyunda denemesi (sayfa düzeni, denge hissi); sonra yeni sürüm (dışa aktar →
  `python tools/paketle.py X.Y.Z` → exe ile sunucu + `net_smoke` → GitHub Release, önce sor). Kayıt v30, veri değişti.
- Öğrenilen: Windows'ta Python metin kipinde yazınca dosyalar CRLF olur; `open(..., newline='')` (okuyup yazarken) kullan.
- Bu oturumun son işleri (hepsi commit'li, 454 test): kervan yedek oranı, baskınlar en yakın obadan, beylik büyümesi 1,3,
  rehber sırası + denetim testi, Sancakbeyi köy hakkı 5, Silahhane demiri 410 + bedel-depo testi, köy emri (sürekli
  üretim), sağ panel kaydırma, köy geçişi donması (harita yeniden kurulmuyor), otomatik geliştirme, kasaba, kervanlar.
- **Kayıt dosyası:** Görkem oyunu açık tutarak test ediyor; her Godot çalıştırmasından hemen önce `save.json`'ı al, hemen
  sonra geri koy (eski yedeği değil).

### ▶ Önceki not (2026-12-06 gecesi, Elçilik + ittifak işinden sonra)
- **Elçilik ve ittifaklar tamamlandı** (Görkem'in isteği; tasarım ve kararlar `docs/TASARIM_ITTIFAK.md`, ayrıntı
  CLAUDE.md §4.30; 5 adım, her biri ayrı commit): Elçilik binası (arsa `[11,-9]`, low-poly 3 aşama, tabiiyet hakkı
  Konak'tan Elçilik'e, 5 görev; toplam 176 görev), ittifak kurma/davet/katılma/ayrılma/çıkarma (Elçilik 3 kurar, 1
  katılır, en fazla 3 üye; kayıt v24), müttefike sefer yasağı, **destek birlikleri** (müttefik köyünde kalır, savunur,
  tahılını gönderen öder, geri çağırma/yollama; kayıt v25), ittifakın tur sonunda **birlikte kazanması**
  (`Victory.team_standings`, `round_teams`), İstatistikler › İttifaklar, müttefiklere saldırı raporu kopyası,
  haritada yeşil müttefik rengi + "[KISA]". Testler 425; `tools/net_alliance_smoke.gd` ve `net_pvp_smoke.gd` gerçek
  sunucuda geçti. Gerçek iki istemcili (arkadaşlarla) deneme yapılmadı.
- **Ardından (Görkem'in test isteği, 2026-12-06):** kahraman daha hızlı seviye atlar (eşik 60×L, savaş ÷4, macera
  50+15×uzaklık), **otomatik geliştirme** (vali sırası boşken köyü kendisi kurar; Konak panelinde kutu; kayıt v26; CLAUDE.md
  §4.17 sonu), **kasaba** (8 yönde bitişik kendi köyler tek surla, en yüksek Sur, birlikte savunma; §4.31); ×200 test
  hızı, Pazar'da 500'lük tek tıkla takas, **kervanlar** (Pazar'dan otomatik hammadde; kayıt v27; §4.32); sağ panel
  kaydırılır; köy geçişinde harita yeniden kurulmaz (~5 sn → ~0,3 sn); **köy emri: sürekli üretim** (kayıt v28; §4.13);
  baskınlar en yakın obadan (temizlenirse durur; §4.15), beylik büyümesi 1,3, kervan yedek oranı %50/%25/%10 (v29),
  rehber sırası düzeltildi + denetim testi (§4.27). 453 test.
- Sancakbeyi köy hakkı 4 → 5 (Görkem onayladı): Göçerle köy kuran oyuncu da 3 bölge tutup Beylerbeyi olabilir.
- **Sıradaki öneri:** yeni sürüm (v0.3.0?): dışa aktar → `python tools/paketle.py X.Y.Z` → zip'i çıkarıp exe ile
  sunucu + `net_smoke` denemesi → GitHub Release (önce Görkem'e sor; yayın dışa açık işlem). Kayıt v25 ve veri
  değişti: herkes ve sunucu yeni sürüme geçmeli.
- **Dikkat (kayıt dosyası):** Görkem oyunu oturum sırasında açık tutuyor (`Godot… --path beylikler`, 3 sn'de bir
  kaydediyor). Godot çalıştırmaları (testler dahil) `save.json`'ı yazar: her çalıştırmadan hemen önce o anki kaydı
  al, hemen sonra geri koy; oturum başındaki eski yedeği geri koyma.
- Önceki oturumun (2026-12-06 akşamı) notları aşağıda.
- **Önceki SIRADAKİ İŞ notu (yapıldı):** köye yeni arsa + Elçilik + ittifak sistemi.
- **v0.4.0 yayınlandı** (2026-12-08; `build/SinirBeylikleri_v0.4.0.zip`, kayıt v35: oyun kurulum ekranı, harita
  boyutları 15/25/51, oyunun içinden çevrimiçi oyun kurma; dışa aktarılan exe 51×51 sunucu kipinde net_smoke'u geçti).
  **GitHub Release:** https://github.com/gsahin96/sinir-beylikleri/releases/tag/v0.4.0.
- **v0.3.0 yayınlandı** (2026-12-08; `build/SinirBeylikleri_v0.3.0.zip`, kayıt v34; dışa aktarılan exe sunucu kipinde
  net_smoke'u geçti). **GitHub Release olarak yayınlandı** (2026-12-08, https://github.com/gsahin96/sinir-beylikleri/releases/tag/v0.3.0).
- **v0.2.0 yayınlandı** (2026-12-05; GitHub Release). O günden beri yapılanlar **GitHub'a gönderilmedi**; sonraki sürüm
  zip adı `SinirBeylikleri_vX.Y.Z.zip` (`python tools/paketle.py X.Y.Z`). Veri değişti → herkes ve sunucu yeni sürüme geçmeli.
- **Bu oturumda yapılanlar (2026-12-05/06, hepsi commit'li, 395 test geçiyor):**
  - Dışa aktarma: `.svg.import` dosyaları `importer="keep"` olmalı (yoksa SVG exe'ye girmez, veri doğrulaması durur).
  - Raporlar Travian düzeninde tablo (`ReportSide`): Saldıran/Savunan etiketleri, birlik **silah simgeleri** sütun başlığı
    (`assets/icons/unit_<id>.svg`), Askerler/Kayıplar/İyileşen, Ganimet/Bilgi satırları (§4.14).
  - NPC portreleri (kullanılmıyor), **Genel Bakış** sayfası (birlik/bina ansiklopedisi, tam boy SVG çizimler
    `assets/figures/`, `tools/figur_uret.py`, değer simgeleri `stat_*`, "‹ Geri" düğmesi; §4.19).
  - **Ses** (§4.29): CC0 müzik/ortam/efekt (`assets/audio/`, `KAYNAKLAR.md`), `Sound` autoload, `data/audio.json`,
    Ayarlar'da ses seviyeleri ve "Sesleri dinle". Paket 1 → ~29 MB. Seçimler dinlenmeden yapıldı; Görkem beğenmezse değiştir.
  - **Görevler 17 → 171**, beş kategori ve sekmeler, **zincirler** (bir adım öncekinin ödülü alınınca görünür;
    `Quests.chain_key/is_available`), sayaçlar (`PlayerState.counters`: adventures, trades, camps_won, scouts,
    raids_repelled, hero_camps, healed), yeni koşullar (governor, hero_level, research_level, vassals, hero_named,
    hero_points, adventures, trades, fields_all, counter, population, vp). Ödül kuralları ve listeler §4.27.
  - Arayüz düzeltmeleri: üst çubuk kayması (ana düzen yalnızca aşağı büyür, seçim paneli kaydırılır), kahraman/köy adı
    yazılamıyordu (`LineEdit.max_length` her yenilemede atanıyordu), Görevler/Ordu rozetleri saniyede bir,
    seçim paneli ana düğmesi basınca tetiklenir (Sıraya ekle bazen kayboluyordu), birlik adları yeşil bağlantı
    (Genel Bakış'ı açar), bina panelinde ✓/✗ gereksinimler, köydeki ordu ve birlik gönderme satırlarında simgeler.
  - Oyun: ilk macera oyun başında köye yakın; maceralar 3 oyun saatinde bir, en fazla 5; Hamam kuralı aynı, panelde
    "Nasıl çalışır" ve iyileşen sayısı; haritada sefer sancağının arkasında yürüyen bölük.
- Kahraman kaydı Genel Bakış'ta hâlâ yok; NPC baş portreleri kullanılmıyor (silinebilir).

### ▶ Önceki not (2026-12-05 akşamı, görsel/arayüz turundan sonra)
- **Oyun planı adım 1–7 tamamlandı** (çok oyunculu: büyük harita, oyuncular arası keşif/yağma/fetih, başlangıç
  koruması, yaklaşan saldırı uyarısı; CLAUDE.md §4.28). **Dağıtım:** herkese açık depo
  https://github.com/gsahin96/sinir-beylikleri, son Release **v0.2.0** (2026-12-05; portreler, simgeler,
  İstatistikler, çevre ormanları, yaklaşan saldırı uyarısı). Paketleme: dışa aktar
  (`--export-release "Windows Desktop"`) → `python tools/paketle.py X.Y.Z` → `gh release create vX.Y.Z build/SinirBeylikleri_vX.Y.Z.zip`
  (gh: `C:\Program Files\GitHub CLI\gh.exe`; commit e-postası GitHub gizli adresi, depoda ayarlı). Kılavuzlar
  `docs/SUNUCU.md`, oyuncu kılavuzu `dist/OKUBENI.txt` (+ `Sunucu_Baslat.bat`, `Sunucu_Sifre_Sifirla.bat`).
- **Görsel/arayüz turu (Görkem'in istekleri):** hazır asset yok, her şey kodla/elle SVG. Görünüm çevreleri ve uzak
  katmanlar (`Scenery`: Araziler, Köy, Harita; orman, yollar, tarım kuşağı; kareler arasında üretim), birlik ve
  kahraman portreleri (`assets/portraits`, `Portraits`), arayüz simgeleri (`assets/icons`, `Icons`), 7. sekme
  İstatistikler (Oyuncular/Köyler/Kahramanlar/Unvanlar/Genel). Ayrıntı CLAUDE.md §4.19 sonu ve §4.28 sonu.
- Testler 383, hepsi geçiyor; test çalıştırıcı betik hatalarını da yakalar. Açılış ~7,7 sn, 72–75 fps.
- **v0.2.0 yayınlandı (2026-12-05).** Sürümde bulunan tuzak: `.svg.import` dosyaları `importer="keep"` olmalı,
  yoksa SVG'ler exe'ye girmez ve veri doğrulaması durur (CLAUDE.md §4.19). Sürüm çıkarırken zip'i çıkarıp
  exe'yle sunucu + `tools/net_smoke.gd` denemesi yap; kaynak koddan çalışan testler bunu yakalamaz.
- **Sonraki öneriler:** arkadaşlarla ilk gerçek deneme ve geri bildirim; NPC (eşkıya,
  hayvan) portreleri raporlarda; ses/müzik (yok); ordu kuran yapay oyuncuyla tempo ölçümü (§4.26 "Sonra").

### ▶ Önceki not (2026-12-05, çok oyunculu adım 3'ten sonra) (2026-12-05, çok oyunculu adım 3'ten sonra)
- **Oyun planı adım 1–6 tamamlandı** (CLAUDE.md §4.22–§4.27). **Adım 7 çok oyunculu sürüyor**; tasarım
  **`docs/TASARIM_COK_OYUNCULU.md`**, sunucu kullanımı **`docs/SUNUCU.md`**. Uygulama adımları 1 ✅ durum ayrımı (v20),
  2 ✅ komut katmanı, 3 ✅ sunucu çekirdeği + istemci çevrimiçi kipi (§4.28). Testler 351, hepsi geçiyor; uçtan uca ağ
  denemesi `tools/net_smoke.gd` ile geçti, gerçek istemci sunucuya bağlanıp oynadı.
- **Adım 4 başladı (2026-12-05):** alt adımlar ve Onur'un kararları CLAUDE.md §4.28. 4a ✅ büyük harita + doğma halkası
  (kayıt v21, `GameStateData.mode`), 4b ✅ haritada diğer oyuncular (`PlayerColors`), 4c ✅ oyuncu keşfi/yağması
  + başlangıç koruması (`core/Pvp`, kayıt v22). 4d ✅ sadakat + başkent dışı fetih (kayıt v23), 4e ✅ uçtan uca deneme
  (`tools/net_pvp_smoke.gd`, gerçek sunucuda geçti). **Adım 4 tamamlandı.** Adım 5 hazırlığı ✅ (oyun `--server` ile sunucu,
  `export_presets.cfg`, `--players`/`--reset-password`, `docs/SUNUCU.md` yapılacaklar listesi). Şablonlar kuruldu, exe üretildi ve
  denendi (`build/windows/`, zip `build/SinirBeylikleri-<sürüm>.zip`). **Kalan (Onur):** `test_tools: false` →
  yeniden dışa aktar (SUNUCU.md §1) → Tailscale ile arkadaşlarla deneme.
  Yaklaşan oyuncu saldırısı uyarısı eklendi (Onur onayladı; `Pvp.incoming`, görüntüde `incoming`).
  **GitHub (2026-12-05):** herkese açık depo https://github.com/gsahin96/sinir-beylikleri (`origin`), Release v0.1.0
  (`SinirBeylikleri-windows.zip`, test araçları kapalı). Commit e-postası GitHub gizli adresi
  (`198047047+gsahin96@users.noreply.github.com`, depoda `git config user.email`); geçmiş bu yüzden yeniden yazıldı
  (eski commit kimlikleri geçersiz). `gh` kurulu: `C:\Program Files\GitHub CLI\gh.exe`.
  Test çalıştırıcı artık betik hatalarını yakalıyor (önceden sessizce geçiyordu).
- Eski not — **uygulama adımı 4 — oyuncular arası kurallar:** büyük harita (25×25) ve doğma halkası (tek oyunculu 15×15
  ve prototip harita testi korunmalı), başka oyuncuların köyleri haritada (map_view şimdilik yalnızca kendi köylerini
  çiziyor; `any_village_at`), oyuncu köyüne keşif/yağma (`Raids.defend` ile savunma, iki tarafa rapor, savaş puanları),
  oyuncu köylerinde sadakat + Subaşı ile başkent dışı fetih, başlangıç koruması (3 oyun günü), merkeze yakın bölge
  değeri (çok oyunculuda). Tasarım §5–§6. High effort.
- **Dikkat (süreçler):** sunucuyu denemelerde kapatırken `taskkill /IM …console.exe` kullanma (başka Godot süreçlerini
  de kapatır); başlattığın sürecin kimliğiyle kapat (`& SRV=$!` … `kill $SRV`).
- Bekleyen: Onur'un tek oyunculu denemesi; arkadaşlara vermeden önce `balance.json › test_tools: false`.
- Mimari not: **bağlam köyü** (`s.village`; `s.resources` vb. ona yönlenir; bağlamı yalnızca Simulation, GameState ve bir olayı
  belirli köyde çözen çekirdek yardımcılar değiştirip geri koyar).
- **Kayıt klasörü paylaşılıyor:** Documents altındaki başka proje kopyaları (`beylikler_claude_yaptii`, `beylikler_gemini_orchestra`,
  `beylikler_neon_orchestra` …) aynı oyun adıyla aynı `user://` klasörünü kullanıyor; 2026-12-04'te biri eşzamanlı çalışıp kendi
  v1/v2 kayıtlarını yazdı, klasörde başka kopyaların v15/v16 kayıtları var. `save.json` artık "Onur'un kaydı" olmayabilir.
  Her Godot çalıştırmasında yine yedekle/geri koy; projeye özel `user://` klasörü önerildi, Onur "şimdilik kalsın" dedi.
- Tuzak: zincirlenmiş düzenleme betiklerinde (`a && b && c`) biri başarısız olursa arkadakiler sessizce çalışmaz; her betiği ayrı
  çalıştırıp `echo $?` ile doğrula. Python kalıplarında sekme sayısını dosyayla birebir eşleştir. Ters eğik çizgi içeren
  düzenlemeleri scratchpad'e yazılmış .py dosyasından yap.

> Bu dosya yeni bir oturuma hızlı başlangıç içindir. Kalıcı kurallar ve kararların tek kaynağı
> **`CLAUDE.md`**'dir (her oturumun başında okunur). Burası onu özetler, bağlamı ve açık konuların
> planını ekler. Çelişki olursa CLAUDE.md geçerlidir.

---

## 1. Hızlı başlangıç

| İş | Komut / yer |
|---|---|
| Godot (console) | `C:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe` (dikkat: `…win64.exe` bir **klasör**) |
| Yeni dosya sonrası içe aktarma | `godot --headless --path . --import` |
| Betik hatası kontrolü | `godot --headless --path . --quit` (çıktıda `error`/`warn`/`leaked` olmamalı) |
| Testler (205 test) | `godot --headless --path . -s res://tests/run_tests.gd` (başarısızlıkta çıkış kodu 1) |
| Görsel kontrol | `godot --path . --windowed --write-movie <klasör>/f.png --fixed-fps 10 --quit-after 12` (kısa bir pencere açar; kenarlar kırpılmış görünebilir) |
| Prototip harita verisi | `node tests/fixtures/prototype_world.js > tests/fixtures/prototype_world.json` |
| Onur'un kaydı | `%APPDATA%\Godot\app_userdata\Sınır Beylikleri\save.json` (Onur gerçekten oynuyor, **koru**; şu an hız ×100) |
| Test aracı | Ayarlar › "Tüm hammaddeleri doldur" (`balance.json › test_tools: true`; dağıtımda false) |
| Git | `main` dalı, her anlamlı adımda Türkçe commit, sonunda `Co-Authored-By` satırı |

Okuma sırası önerisi: `CLAUDE.md` → bu dosya → `scripts/autoload/game_state.gd` (komutlar ve olaylar) →
`scripts/core/simulation.gd` (zaman akışı) → ilgili sistemin `core/` dosyası. Görsel iş için:
`scripts/world/models/building_model.gd` → `field_model.gd` → `scripts/world/village_life.gd`.

---

## 2. Mimari

### 2.1 Katmanlar ve veri akışı

```
data/*.json ──► GameDb (core/data, doğrulanmış tipli tanımlar) ──► GameData.db (autoload)
                                                                        │
            ┌──────────── GameStateData (tek durum nesnesi, saf veri) ◄─┤
            │                     ▲                                     │
            │   core/ kuralları (saf static fonksiyonlar: db + s alır)  │
            │                     │                                     │
 GameClock ─┴─► GameState.advance(now) ─► Simulation.advance ─► olaylar ─► EventBus sinyalleri
 (0,25 sn)        GameState.request_*(…) ──► core komutu ──► sonuç kodu ─┘        │
                        ▲                                                         ▼
                 arayüz / 3B görünümler (yalnızca OKUR, komut İSTER) ◄──── dinler, yeniden çizer
                 SaveSystem ◄─► SaveCodec (kayıt biçimi + göç)
```

- **`scripts/core/`**: Node'a, sahneye ve arayüze bağlı değildir. Her kural `db: GameDb` ve `s: GameStateData`
  alan `static` fonksiyonlardır. İleride sunucuya taşınabilir, headless test edilir.
- **Komutlar** (`GameState.request_*`) önce `advance(now)` çağırır, sonra core komutunu uygular. Core komutu
  sonuç kodu döndürür (`RESULT_OK = ""` / `FAIL_*`). Türkçe metin yalnızca `scripts/ui/ui_text.gd` (`UiText`) içinde üretilir.
- **Arayüz durumu asla doğrudan değiştirmez.** Görsel katman (modeller, köy yaşamı) da yalnızca okur.
- **Olay adımlı simülasyon:** `Simulation.advance` araya giren en erken olaya kadar kaynakları biriktirir, olayı uygular,
  devam eder. Olaylar: inşaat bitişi, birlik teslimi, sefer varışı, baskın, araştırma bitişi, **vali başlatma/düşürme**
  (kaynağın yeteceği an net üretimden hesaplanır), **kahraman dirilişi**, **macera çıkma/kaybolma**, açlıktan terk.
  Canlı oyun ve çevrimdışı ilerleme aynı fonksiyondur. Kahramanın iyileşmesi `_accumulate` içinde.

### 2.2 Autoload'lar (yükleme sırası)
`EventBus` (yalnızca sinyaller) · `GameData` (`db`) · `GameState` (`data` + `request_*` + olay→sinyal/bildirim) ·
`GameClock` (`now()`, düzenli `advance`) · `SaveSystem` (yükle/kaydet/kenara al, 3 sn otomatik, kapanışta kayıt).
Açılış sırası `scripts/main.gd` içinde: veri → kayıt → `GameState.boot` (çevrimdışı ilerleme + "sen yokken" özeti) → saat → otomatik kayıt.

### 2.3 Çekirdek sınıflar (`scripts/core/`)

| Dosya | Sorumluluk |
|---|---|
| `game_state_data.gd` | Tüm durum: kaynaklar, alan/bina seviyeleri, kuyruk, birlikler, eğitim siparişleri, donanım seviyeleri + araştırma, vali + sıra, kahraman (`hero_*`), maceralar, harita yerleri, seferler, raporlar, işaretler, baskın, açlık, görevler, `next_id` |
| `economy.gd` | Kapasite, üretim (vaha + bina + kahraman bonusu, toplanır), nüfus, tüketim (nüfus + ordu + kahraman; atlı indirimi `unit_upkeep`), biriktirme + açlık, `fill_to_capacity` (test aracı) |
| `construction.gd`, `construction_job.gd` | Maliyet/süre (`*_cost_at`, `*_time_at`: belirli seviyeden), bina + **arazi** gereksinimi, 1 arazi + 1 köy paralel kuyruk, iptal/iade |
| `training.gd`, `training_batch.gd` | Birlik kilidi, maliyet, süre (eğitim binasının çarpanı), her eğitim binası için paralel sıra (tek dizide), birer birer teslim |
| `research.gd`, `research_job.gd` | Silahhane donanım araştırması: maliyet, süre, sınır, tek iş, iptal, güç çarpanları |
| `governor.gd`, `plan_item.gd` | Vali: yuva başına sıra, öngörülen seviyeler/gereksinimler, kaynak yetme anı, otomatik başlatma/düşürme |
| `hero.gd` (+ `data/hero_def.gd`) | Kahraman: seviye/deneyim/puanlar, savaş değerleri, can, ölüm, diriltme, savaş sonrası özet |
| `adventures.gd`, `adventure.gd` (+ `data/adventures_def.gd`) | Maceralar: tohumlu çıkma/kaybolma, macera sonucu |
| `world.gd`, `map_site.gd`, `seeded_random.gd` | Tohumdan arazi, oba/vaha üretimi (**prototiple birebir**), ganimet büyümesi, yeniden dolma, ilhak, vaha bonusu |
| `combat.gd` | Savaş formülü (+ birim güç çarpanları, kahraman gücü ve saldırı çarpanı, kayıp oranları), iyileşme (Hamam), ganimet, taşıma |
| `expeditions.gd`, `expedition.gd` | Sefer türleri attack/scout/return/**adventure**, kahraman bayrağı, yol süresi, varış, dönüş, raporlar |
| `raids.gd` | Eşkıya baskınları (gerçek zaman), köy savunması (+ isteğe bağlı kahraman), sığınak, savunma raporu |
| `market.gd`, `quests.gd` | Pazar takası; görev koşulları ve ödül |
| `simulation.gd` | Zamanı ilerleten tek yer, olay listesi döndürür |
| `save_codec.gd` | Kayıt biçimi (şu an **v20**; oyuncular `players` listesinde, köyler `villages` listesinde, seferler çıkış köyünü bilir), hoşgörülü okuma, sürüm göçü, tutarsızlık düzeltme |
| `data/*.gd` | `GameDb` + `DataCheck` + tipli tanımlar (`*Def`) |

### 2.4 Veri dosyaları (`data/`)
`resources` · `fields` · `buildings` (etkiler anahtarla: `construction_time_factor, storage, training_time_factor, defense,
trade_rate, hide_by_level, annex_levels_per_slot, production_bonus, heal_per_level, cavalry_upkeep_reduction,
unit_upgrades, governor_plan`; isteğe bağlı `requires_fields`) · `balance` (başlangıç, hızlar, yuvarlama, tüketim kaynağı,
kayıp üssü, açlık eşiği, köy adı uzunluğu, `test_tools`, zamanlama) · `units` (oyuncu + NPC) · `world` · `raids` ·
`quests` · `hero` (kahraman + `adventures`) · `visuals` (sahne + `params`; ayrıca `village_life`) · `village_layout` · `fields_layout`.
Her dosyada `_aciklama` alanı var; bilinmeyen anahtar hata verir; hatalı veri oyunu açmaz, hataları ekranda listeler.

### 2.5 Görünümler, modeller ve arayüz
- **3B görünümler** (`scripts/world/`, hepsi `EntityView`'dan türer): `fields` (18 altıgen), `village` (binalar, sur, köy yaşamı),
  `map` (15×15, sefer/eşkıya sancakları, maceralar). Her birinin kendi `IsoCamera`'sı var (`focus_on(point)` ile odaklanır).
- **Modeller** (`scripts/world/models/`, sahneler `scenes/models/`): `BuildingModel` ortak temel (sözleşme, palet, parçalar,
  dönen parçalar, kancalar `_rebuild_plot/_fit_shape/_label_text/_plot_color/_builds_at_level_zero`); her bina `<id>_model`;
  `WallModel` (sur halkası, ayrı); `FieldModel` (altıgen arazi temeli) + `wood/clay/iron/crop_field_model`. Aşamalar
  `visuals.json › params.stage`. Harita kareleri `map_tile_model` (parçalar tek meshte birleşir). Yer tutucular yalnızca `default` kuralı/geri dönüş.
- **Köy yaşamı** (`scripts/world/village_life.gd`, `scenes/views/village_life.tscn`): köylüler ve nöbetçiler (CLAUDE.md §4.20).
- **Sayfa sekmeleri** (`army` [kahraman kartı + birlik kartları], `reports`, `quests`, `settings`): arkadaki 3B görünüm
  duraklatılır, `PageBackdrop` karartır.
- **HUD** (`scenes/ui/hud.tscn`): üst çubuk, baskın şeridi, sekmeler (rozetli), seçim paneli (bina/alan/kare; Konak'ta vali,
  Kışla/Ahır'da eğitim, Silahhane'de güçlendirme, Pazar'da takas, karede sefer/macera), sayfalar, sağ panel (inşaat + vali
  sıraları, araştırma, eğitim, seferler, ordu, üretim), bildirimler. Tema `scenes/ui/main_theme.tres`.

---

## 3. Mimari kurallar (özet — ayrıntı CLAUDE.md §4)

1. Mantık ile görüntü ayrı; core saf ve test edilebilir.
2. Arayüz okur, `request_*` ile ister; değişiklikler `EventBus` ile yayılır.
3. **Kodda sabit denge sayısı yok** (formül çarpanları dahil); her şey `data/`'da. Bina/birlik kimliği kodda sabit yazılmaz:
   etkiler `db.buildings_with_effect(key)`, eğitim binası `Training.training_building/units_trained_at` ile bulunur
   (köy yaşamı da Sur'u `defense` etkisinden bulur). Model geometrisi (ölçüler) sanattır, kodda durabilir; görsel
   ayarlanabilir sayılar (köy yaşamı hızları, aşama eşikleri, renkler) `visuals.json`'da.
4. Görseller `visuals.json` ile değiştirilebilir; oyun kodu değişmez.
5. Sabit ölçek: 1 birim = 1 m; kamera ortografik −30°/45°; kapı/pencereler kameranın gördüğü +x ve +z yüzlerinde.
6. Zamanlar Unix saniye; oyun hızı üretim/süre/NPC büyümesine uygulanır; **baskın aralığı gerçek zaman**.
7. Kayıt biçimi değişince `SaveCodec.CURRENT_VERSION` artar + `_migrate_step` dalı eklenir; eski kayıt silinmez.
8. GDScript statik tipli; oyuncu metinleri Türkçe, kod adları İngilizce.
9. Denge sayılarını Claude kendi başına değiştirmez, önerir. Emin olunmayan tasarım kararı Onur'a sorulur.
10. **Oyun p2w olmayacak (Onur):** hiçbir şey parayla hızlandırılmaz.

---

## 4. Tamamlananlar ve Onur'un kararları

| İş | İçerik | Onur'un kararları |
|---|---|---|
| Faz 1 İskelet | Proje, autoload'lar, JSON + doğrulama, durum/zaman/kayıt, köy, HUD, Theme | — |
| Faz 2 Araziler | `EntityView`, 18 altıgen alan, üretim özeti | Ayrı 3B görünüm; her görünüm kendi kamerası; seçim solda, özet sağda |
| Faz 3 Ordu | Birlikler, eğitim, ordu tüketimi (v2) | 3B ordu sahnesi denendi, kaldırıldı; eğitim bina panelinden |
| Faz 4 Harita | Harita üretimi (prototiple birebir), savaş, seferler, ilhak, raporlar (v3) | 3B kare ızgara; seferler sancak + sağ panel |
| Faz 5 Kalanlar | Baskınlar, açlık, pazar, görevler, ayarlar (v4) | Görevler sayfa + rozet; ayarlar üst çubuktan |
| Temalı binalar | Değirmen, Hızarhane, Kiremithane, Dökümhane (+ arazi gereksinimi), Hamam, Ahır, Silahhane (v5) | Sayılar CLAUDE.md §5.4; Ahır ayrı paralel eğitim kuyruğu, eğitim çarpanı binaya özel; Silahhane tek donanım seviyesi %2 |
| Vali | Ücretsiz, köy + arazi sıraları, katı sıra, kaynak yetince otomatik başlatma (v6) | p2w karşıtı; sıra 2 + taban(Konak/2) |
| Kahraman | Çekirdek (v7), maceralar (v8), arayüz (Ordu sayfası kartı, sefer seçeneği, harita maceraları, rapor satırı) | Güçlü birlik + ordu bonusu; can + diriltme; puan dağıtımı; baskın savunması seçmeli (varsayılan kapalı); tüketim 4/sa |
| Stil | Tüm köy binaları low-poly, 3 aşama; araziler 4 aşama | Godot içinde, düz renk, aşamalı |
| Köy yaşamı | Köylüler (nüfusa göre), nöbetçiler (birliklere göre), kollar/eller, yavaş yürüyüş, sohbet | Görsel; ayarlar `visuals.json` |
| Test aracı | Ayarlar › "Tüm hammaddeleri doldur" | `test_tools` ile kapatılabilir |

**Kayıt sürümleri:** v1 → v2 ordu → v3 harita/sefer/rapor → v4 baskın/açlık/görev → v5 donanım/araştırma →
v6 vali → v7 kahraman → v8 maceralar. Onur'un kaydı her geçişte uyarısız taşındı (her sürümde gerçek kayıtla denendi).

**Doğrulama güvenceleri:** 205 headless test. Harita üretimi prototipin JavaScript koduyla (Node) birebir karşılaştırılıyor.
Her görsel adımda Movie Maker ile gerçek görüntü kontrol edildi.

---

## 6. Açık konular ve plan

### 6.1 Sıradaki iş: görsel temizlik turu (Onur seçti, 2026-09-30)
Sırayla, her biri ayrı küçük adım + commit:
1. ✅ **Animasyon hataları** (2026-09-30; Onur "hepsini düzelt" dedi, ayrıntı CLAUDE.md §4.20). Onur Godot'da başka bir hata
   görürse eklenecek. Düzeltilen adaylar: köylüler Konak çevresinde yol değiştirirken (daire) ve yol köşelerinde yana
   kayma (`_pose_on` segment normali köşede sıçrar); nöbetçiler burçların içinden geçiyor; sohbette iki köylü yine de
   bazen hafif iç içe; binaya "girip" kaybolma anlık (solma yok); aynı yolda aynı yöne yürüyen köylüler üst üste binebiliyor.
2. ✅ **Araziler'in ortasındaki köy altıgeni** (2026-09-30, `village_hex_model`; CLAUDE.md §4.19) (`fields_view._build_static` › `VillageHex`, mavi "Köye gir"): köyü temsil eden
   küçük bir low-poly minyatür (Konak, birkaç ev, sur halkası; Konak/Sur seviyesine göre değişebilir), tıklanınca Köy'e geçme korunmalı.
3. ✅ **Harita kareleri** (2026-09-30, `map_tile_model`; CLAUDE.md §4.19). Eski not:: low-poly stil — çayır, orman (zaten ağaçlı), tepe,
   göl; köy, oba (çadırlar/ateş), vaha (su + hurma/ağaç), ilhaklı vaha işareti, macera sandığı. Sözleşme `apply_visual(info)`
   ve `info` alanları (`terrain, site_kind, site_level, site_color, annexed, label`) korunmalı.
4. ✅ Küçük arayüz pürüzleri (2026-09-30; ayrıntı CLAUDE.md §8). Eski not: Ayarlar'daki baskın `CheckButton`'u mavi dolu görünüyor (`GhostButton` varyasyonu);
   harita/arazi etiketleri üst üste binebiliyor; arazi modellerinin tıklama prizması tüm altıgeni modelin en yüksek
   noktası kadar kaplıyor (ör. köy altıgeninin öne bakan kenarına tıklayınca öndeki Tarla'nın prizmasına çarpılabiliyor).

### 6.3 Yol haritası 6'dan kalanlar (Onur seçecek; başlamadan önce öncelik ve kapsam sorulmalı)
1. **Yapay zekâ rakip beylikler** — ✅ Adım 1 çekirdek + arayüz (2026-09-30, CLAUDE.md §4.21; kayıt v9). Adım 2 saldırılar ✅ (kayıt v10); Adım 3 tabi etme + haraç ✅ (kayıt v11) — rakip beylikler tamamlandı; Adım 3 tabi etme + haraç. Eski not: haritada yeni yer türü (`MapSite.kind = "rival"`), zamanla büyüyen durum, kendi baskınları
   (`Raids` genellemesi), diplomasi? Veri `data/rivals.json`. Tasarım turu + High effort.
2. **Birden fazla köy** — köye ait durum ayrı bir `VillageState`'e; `GameStateData.villages[]` + etkin köy; core fonksiyonları köy
   alır; vali/kahraman/araştırma köy mü oyuncu mu kararı. Kayıt göçü: mevcut durum → tek köy. **Önce tasarım oturumu, High effort.**
3. **Mobil uyarlama** — büyük dokunma hedefleri, dar ekran yerleşimi (paneller çekmece), kısayolların dokunmatik karşılıkları.
4. **Çok oyunculu sunucu** — core saf; yetkili sunucu, zaman/hile, veritabanı kararları. **Tasarım oturumu, High effort.**
5. **Denge turu** — Onur'un gözlemleri üzerine öneriler.
