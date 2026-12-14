# Sınır Beylikleri — Devir Notu (HANDOFF)

Son güncelleme: 2026-12-13 gece · Durum: **v0.8.2 yayında (kayıt v43, `test_tools` false).** Faz 1–5, yol haritası 6 ve oyun
planı adım 1–7 tamamlandı; ayrıntılı özet CLAUDE.md §8.

**Bu dosya kısa tutulur** (~10 KB): yalnızca son 2–3 oturum, açık konular ve tuzaklar. Yeni oturum notu en üste eklenir;
eskiyen notlar `docs/handoff_arsiv.md`'ye taşınır (orada ayrıca eski oturum günlükleri, mimari özeti, autoload/çekirdek
sınıf listesi, hızlı başlangıç tablosu ve eski plan var). Okuma sırası: `CLAUDE.md` (çekirdek) → bu dosya → işe göre
`docs/mimari/<konu>.md` (dizin CLAUDE.md §4.9) → ilgili `scripts/core/` dosyası. Komutlar CLAUDE.md §4.8.

## Son oturumlar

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

## Açık konular (2026-12-13)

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
- Her adım sonunda Onur'a: ne değişti + Godot'da ne test etmeli (Türkçe, kısa). Effort uyarısı verilmez (Görkem hep High kullanır).
