# Şu anki durum: tam geçmiş (CLAUDE.md §8)

> CLAUDE.md'den taşındı (2026-12-13). Metin aynen; CLAUDE.md §8'de kısa özet var.

## 8. Şu anki durum

- Web prototipi tamamlandı ve Onur tarafından beğenildi.
- Godot 4.7.2 kuruldu, proje oluşturuldu, git deposu açıldı (`main` dalı).
- **Faz 1 tamamlandı.** Adımlar:
  1. ✅ İskelet: klasör yapısı, `project.godot` ayarları, boş autoload'lar, `main.tscn`
  2. ✅ Veri: `data/*.json` + `GameData` yükleme/doğrulama + test çalıştırıcı
  3. ✅ Durum ve zaman: `GameState`, `GameClock`, çevrimdışı ilerleme, `SaveSystem`, headless testler
  4. ✅ Köy ekranı: izometrik kamera, arsalar, yer tutucu bloklar, seçim
  5. ✅ Arayüz ve inşaat: üst çubuk, sekmeler, seçim paneli, inşaat kuyruğu, bildirimler, `Theme`
- **Faz 2 tamamlandı:** EntityView + görünüm geçişi, Araziler görünümü (18 altıgen alan), seçim panelinde alanlar (üretim şimdi/sonra), sağ panelde üretim özeti. Kararlar (Onur): ayrı 3B görünüm, her görünüm kendi kamerası, seçim solda + özet sağda.
- **Faz 3 tamamlandı:** birlik verisi, eğitim kuralları ve kuyruğu, ordu tüketimi, kayıt v2 + göç, Kışla panelinden eğitim, Ordu sayfası (birlik kartları), sağ panelde eğitim kuyruğu ve köydeki ordu. Kararlar (Onur, son hali): Ordu sekmesi yalnızca arayüz paneli (3B sahne denendi, beğenilmedi, kaldırıldı); eğitim Kışla seçilince panelden, her birlik bir satır; Ordu sayfasında birlik kartları + özet; açlık Faz 5'te.
- **Faz 4 tamamlandı:** dünya çekirdeği (prototiple birebir harita üretimi), savaş, seferler (keşif, yağma, dönüş, ganimet), vaha ilhakı ve bonusu, kayıt v3 + göç, 3B harita, sefer gönderme, yoldaki seferler, Raporlar sayfası. Kararlar (Onur): 3B kare ızgara; seferler haritada işaret + sağ panel; Raporlar sayfa sekmesi; sefer gönderme seçim panelinden.
- **Faz 5 tamamlandı — prototipin birebir karşılığı hazır:** eşkıya baskınları (gerçek zamanlı, uyarı şeridi, haritada eşkıya sancağı, savunma raporu, sığınak), açlık, pazar takası (Pazar panelinde), görevler (sayfa + rozet, koşullar veriden), ayarlar (köy adı, hız, baskın aç/kapa, onaylı yeni oyun), kayıt v4 + göç. Kararlar (Onur): Görevler sayfa sekmesi + rozet; Ayarlar üst çubuktan sayfa; takas Pazar seçilince panelden; baskın için şerit + haritada eşkıyalar.
- **Devir notu:** `docs/HANDOFF.md` (mimari özeti, öğrenilen tuzaklar, açık konuların planı). Yeni oturumda CLAUDE.md'den sonra okunur.
- **Yol haritası 6 — temalı binalar seçildi (Onur).** Adım 1 ✅ üretim binaları (Değirmen, Hızarhane, Kiremithane, Dökümhane) + arazi gereksinimi. Adım 2 ✅ Hamam (iyileşme). Adım 3 ✅ Ahır (paralel eğitim, atlı tüketimi). Adım 4 ✅ Silahhane (donanım araştırması, kayıt v5). Ayrıntı §4.16.
- **Vali tamamlandı (Onur'un isteği, p2w karşıtı):** ücretsiz vali, köy + arazi sıraları, katı sıra, kaynak yetince otomatik başlatma (çevrimdışı dahil), kayıt v6. Ayrıntı §4.17.
- **Kahraman tamamlandı (yol haritası 6, Onur seçti):** çekirdek (kayıt v7), maceralar (kayıt v8), arayüz. Ayrıntı §4.18.
- **Stil (Onur'un isteği):** önce Merkez Konak denendi, beğenildi; ardından tüm köy binaları low-poly model, 3 aşama, ortak temel `BuildingModel`. Ayrıntı §4.19. Araziler de low-poly (4 aşama, §4.19), ortadaki köy altıgeni köyün minyatürü; harita kareleri de low-poly.
- **Köy yaşamı (Onur'un isteği):** yürüyen köylüler (nüfusa göre) ve surda nöbetçiler (köydeki birliklere göre). Ayrıntı §4.20.
- **Test aracı:** Ayarlar › "Tüm hammaddeleri doldur" (`balance.test_tools`; 2026-12-05 arkadaşlara dağıtım için false yapıldı, kendi denemen için geçici true).
- **Sıradaki iş (Onur seçti, 2026-09-30): görsel temizlik turu** — (1) ✅ animasyon hataları (köy yaşamı, §4.20; Onur'un Godot'da gördüğü başka hata varsa eklenecek), (2) ✅ Araziler'in ortasındaki köy altıgenine low-poly minyatür köy (§4.19), (3) ✅ harita karelerine low-poly stil (§4.19), (4) ✅ küçük arayüz pürüzleri (Ayarlar'da baskın düğmesi `GhostButton` + "Açık/Kapalı" yazısı duruma göre; harita etiketleri iki satır "Ad / Sv N", biraz küçük; arazi/harita tıklama alanı levha + çekirdek; Sur panelinde "Sonraki baskın" canlı geri sayım). **Görsel temizlik turu tamamlandı.**
- **Rakip beylikler (Onur seçti, 2026-09-30):** Adım 1 (haritada var olur, büyür; keşif/yağma) ✅ çekirdek (kayıt v9) + arayüz (§4.21) → Adım 2 uyarılı saldırılar ✅ (kayıt v10) → Adım 3 tabi etme + haraç ✅ (kayıt v11). Rakip beylikler tamamlandı.
- **Köy yaşamı 3. tur ✅** (oturanlar, yük taşıyanlar, pazar; §4.20). Ardından Onur animasyon işini iptal etti; köy yaşamı veriden kapatıldı.
- **Birden çok köy, adım 1 ✅ çekirdek ayrımı (kayıt v12), adım 2 ✅ konumlu seferler + Takviye (kayıt v13), adım 3 ✅ Göçer, köy kurma, köy seçici (kayıt v14), adım 4 ✅ fetih: Subaşı + sadakat, rakip beylik köye dönüşür (kayıt v15; §4.22).** Oyun planı adım 1 tamamlandı.
- **Oyun planı adım 2 ✅ bölgeler + Zafer Puanı** (kayıt v16; §4.23).
- **Oyun planı adım 3 ✅ unvanlar ve kilitler** (kayıt v17; §4.24).
- **Oyun planı adım 4 ✅ sıralama ve rekabet** (kayıt v18; §4.25).
- **Oyun planı adım 5 tempo/denge: 1. tur ✅** (üretim ×2, depo tavanı, baskınlar oyun saatiyle ve sınırlı; ölçüm aracı `tools/tempo_sim.gd`) **ve 2. tur ✅** (rakip büyümesi 18 sa, Göçer Konak 8; §4.26). 
- **Oyun planı adım 6 ✅ bitmiş oyun hissi** (kayıt v19; §4.27): görevler q11–q17, rehber kartı, açılış ekranı, Nasıl Oynanır, tur sonu penceresi. Test araçları Onur denemeyi bitirince kapatılacak. Test araçları Onur denemeyi bitirince kapatılacak.
- **Oyun planı adım 7 — çok oyunculu sunucu: tasarım onaylandı** (`docs/TASARIM_COK_OYUNCULU.md`, 2026-12-05): yetkili Godot headless sunucu + WebSocket, istemci aynı oyun (çevrimiçi kip, yerel tahmin), dünya/oyuncu ayrımı (bağlam oyuncu, `PlayerState`), 2–6 oyuncu + 6 yapay zekâ beyliği, 25×25 harita, davet kodu ile giriş, keşif/yağma/başkent dışı fetih, başlangıç koruması 3 oyun günü, ×2 hız; ilk deneme Onur'un bilgisayarı + Tailscale. Adım 1 ✅ durum ayrımı (kayıt v20), adım 2 ✅ komut katmanı, adım 3 ✅ sunucu çekirdeği + istemci çevrimiçi kipi (§4.28; kullanım `docs/SUNUCU.md`). Adım 4 oyuncular arası kurallar sürüyor: 4a ✅ büyük harita + doğma halkası (kayıt v21), 4b ✅ haritada diğer oyuncular, 4c ✅ oyuncu keşfi/yağması + başlangıç koruması (kayıt v22), 4d ✅ sadakat + başkent dışı fetih (kayıt v23), 4e ✅ uçtan uca deneme — adım 4 tamamlandı. Adım 5 yayına alma: hazırlık ✅ (`--server`, dışa aktarma ön ayarı, sunucu yönetimi, SUNUCU.md); Windows exe üretildi ve denendi; kalan `test_tools: false` + yeniden dışa aktarma + arkadaşlarla deneme (Onur).
- Oyun planı §7.1, adım 1 — birden çok köy + fetih. Tasarım onaylandı: `docs/TASARIM_COKLU_KOY.md` (Göçer ile yeni köy, Subaşı + sadakat ile fetih, fethedilen köyde Konak ve Sur 1 düşer, başkent fethedilemez, kervan sonra, donanım oyuncuya ait; 4 uygulama adımı, ilki çekirdek ayrımı + kayıt v12). Tempo/denge planın 5. adımı. Eski not — **denge turu, öncelik tempo (Onur, 2026-09-30).** Hedef: ×1 hızda köyün büyük ölçüde tamamlanması (binalar ve araziler üst seviyelere yakın, rakipler tabi edilebilir) **~1 ay**; Onur gerçek oyunda **×10** oynamayı düşünüyor. Analizde bulunan kesin sorunlar: Silahhane 8'de, Hamam ve Ahır 9'da takılıyor (tek kaynak maliyeti en büyük depo kapasitesi 11.800'ü aşıyor); eşkıya baskınları sınırsız büyüyor (her baskın +3 eşkıya). Onur'un kaydında: tüm kaynaklar depoda dolu, 18 alanın 11'i seviye 0 (fark etmemiş), ordu 10 Mızrakçı. Sayılar Onur'a önerilecek, kendiliğinden değiştirilmeyecek.
- **Elçilik ve ittifaklar tamamlandı (Görkem'in isteği, 2026-12-06; §4.30, `docs/TASARIM_ITTIFAK.md`):** Elçilik binası (tabiiyet hakkı Konak'tan taşındı), ittifak kurma/davet/ayrılma, müttefike sefer yasağı, destek birlikleri, ittifakın birlikte kazanması, İttifaklar sekmesi, müttefik raporları (kayıt v24–v25). Kalan: yeni sürüm (dışa aktar + `tools/paketle.py`) ve arkadaşlarla gerçek deneme.
- **Elçilik kaldırıldı, takım modları geldi (Görkem'in isteği, 2026-12-12; §4.45):** çevrimiçi oyunda Herkes tek / 2'ye 2 / 3'e 3, oyuncu katılırken takımını seçer, takım arkadaşları yan yana başlar; tabiiyet hakkı Konak'ta; kayıt v42. 607 test ve ağ denemesi geçti; oyunun içinde gözle denenmedi (yalnızca kurulum formu ayrı pencerede çizildi). Push edilmedi.
- **Yapay zekâ oyuncular (Görkem'in isteği, 2026-12-12; §4.46):** "Oyun kur" ekranında, yalnızca test araçları açıkken; valinin kurallarıyla gelişir, rakip oyunculara saldırır, takım arkadaşına destek yollar. `test_tools` v0.8.0 için false.
- **Medrese ve araştırma ağacı tamamlandı (Görkem'in isteği, 2026-12-07; §4.33, `docs/TASARIM_MEDRESE.md`):** Medrese binası (low-poly 3 aşama, 6 görev), 19 düğümlü 3 dallı 3 kademeli ağaç, 17 etki türü oyun kurallarına bağlı, ağaç sayfası (kayıt v30). Kalan: Görkem'in oyunda denemesi, yeni sürüm.
- **Medeniyetler (Görkem'in isteği, 2026-12-08; §4.35):** adım 1 çekirdek ✅ (kayıt v36), adım 2 seçim ve adlar ✅, adım 3 Roma
  rakipleri ✅ (kayıt v37), Roma unvanları/köy adları/simgeleri/kahraman çizimi ✅, tüm Gemini görselleri ✅ (karakterler,
  amblemler, 16 Roma bina resmi), 16 Roma binasının 3B modeli ✅. **v0.5.0 olarak yayınlandı (2026-12-09,
  GitHub Release).** Kalan: Görkem'in ve arkadaşlarının oyunda denemesi.
- **v0.6.0 yayınlandı (2026-12-10, GitHub Release):** yürüyen eşkıya baskınları ve yolda karşılaşma, kahramanın
  Gemini teçhizat katmanları, kayıtlı oyunlar, fethin köy hakkı istememesi (kayıt v38). Osmanlı bina
  çizimleri geldi (2026-12-10, Gemini §8): `tools/bina_resimleri.py osm_<bina>` → `assets/buildings/osmanli/`
  (`osm` → `osmanli`), visuals.json'daki Osmanlı (varsayılan) kurallarında `params.image`; 16 binanın hepsinde
  aşama resmi. 16 Osmanlı binasının 3B modeli de çizimlere göre yenilendi (§4.19 sonu); köyde ortam efektleri
  (§4.36).
- **Başlangıç menüsü: tam ekran medeniyet seçimi (Görkem'in isteği, 2026-12-11; §4.41).** Push edilmedi.
- **Haritada kurallı nehirler (Görkem'in kararları, 2026-12-11; §4.40):** kayıt v40. Hareketli su ve Köy/Araziler
  çevresindeki görsel nehir de eklendi (§4.36). Push edilmedi.
- **Saray, seçkin askerler, hükümdarlar (Görkem'in isteği, 2026-12-11; §4.39):** kayıt v39; Gemini §12 bekleniyor.
  Push edilmedi.
- **Şehir görünümü ve Cami (Görkem'in isteği, 2026-12-11; §4.38):** kalan 11 Osmanlı binasının temiz çizimleri
  oyunda; köy şehre benzedi (taş sokaklar, meydan, sur içi toprak ve ağaçlar); Cami/Templum binası geçici 3B modelle.
  Cami/Templum güçlendirmeleri oyunda. Gemini §11–§12 geldi: Cami ve Saray köyde 2B, mahalle evleri nüfusla
  çoğalıyor, hükümdar portreleri oyunda. Push edilmedi.
- **v0.7.0 yayınlandı (2026-12-11 gece, GitHub Release; kayıt v41):** v0.6.0'dan beri her şey (dört medeniyet,
  İbadethane, Saray ve hükümdarlar, tek havuz vali sırası, nehirler, gözcü karşılaşması, Gemini Osmanlı köyü, şehir
  görünümü, sur ayrıntıları). Kalan: arkadaşlarla deneme; Japonya'nın binaları ve Bushō'nun teçhizatı (Gemini).
- **v0.8.0 yayınlandı (2026-12-12 akşam, GitHub Release; kayıt v42):** takımlar ve oyun öncesi lobi, haritada belirgin oyuncular ve bölgeler, Japonya'nın çizimleri, Gemini çizimlerine göre yeni araziler, çevrimiçi kasma düzeltmeleri. `test_tools` false (YZ oyuncu yalnızca test araçlarıyla). Kalan: arkadaşlarla deneme.
- **v0.8.1 yayınlandı (2026-12-13; kayıt v42, veri aynı):** v0.8.0'da temizlenmiş oba varıştan önce dolarken baskın sonsuz döngüye girip sunucuyu donduruyordu (`Raids.departure_time`/`tick`); bağlanma zaman aşımı 25 sn, oyunda sunucu sessizliği uyarısı 30 sn.
- **Feodal Japonya (Görkem'in isteği, 2026-12-11; §4.43):** ayrı dalda başladı, Görkem'in isteğiyle main'e birleşti (dal silindi); adım 1 (çekirdek, adlar, geçici görseller) ✅, adım 2 (harita karesi, köy minyatürü) ✅, adım 3 (sur, sokaklar, simgeler) ✅, adım 4 (Gemini §15 prompt'ları) ✅, adım 5 çizimler ✅ (2026-12-12: Bushō'nun teçhizatı ve 16 bina; binalar tek aşama, üç aşamada aynı çizim).
- **2026-12-11 gece (Görkem'in istekleri; özet `docs/HANDOFF.md` başında):** valinin "Sen yokken" penceresi, görevlerde
  Araştırma sekmesi, köy emri eşiği düzeltmesi, sağ panel taşması, **vali sırası tek havuz + araştırma/donanım/
  güçlendirme/asker sırası**, mahalleli köy yerleşimi ve bağlı yollar, tur bitince saldırıların kesilmesi ve yeni tur
  sonu penceresi. 608 test; oyunda gözle denenmedi. **7 commit push edilmedi (`1d41ec1`…); sıradaki sürüm v0.7.0.**
- **Vikingler (Görkem'in isteği, 2026-12-11; §4.42):** üçüncü medeniyet; birlikler, hükümdarlar, Hof, Viking
  yurtları, simgeler, harita karesi, Gemini karakterleri ve 17 binanın 2B çizimi oyunda. Ayrı dalda yapıldı,
  2026-12-11'de main'e birleştirildi. Push edilmedi.
- **2026-12-11 akşamı (Görkem'in istekleri; özet `docs/HANDOFF.md` başında):** göller ve akan nehir (harita), şehir
  görünümü medeniyete göre, üretim dökümü ipucu, ibadethane güçlendirmeleri araştırılır ve tüm hükümdarlar (**kayıt
  v41**), Genel Bakış'ta tüm medeniyetler + hükümdar/kahraman sayfaları, köy emri eşiği, baskın ordusu obadan, elle
  kervan, vaha kahramanla ilhak, medeniyet bayrakları, gözcü karşılaşması ve rakip gözcüleri, arazi için Gemini §14
  prompt'ları. 590 test; oyunda gözle denenmedi. **Push edilmedi (v0.6.0'dan beri 45 commit); sıradaki sürüm v0.7.0.**
- **Oyun kurulum ekranı tamamlandı (Görkem'in isteği, 2026-12-08; §4.34):** yeni oyunda mod/hız/harita (15/25/51),
  oyunun içinden çevrimiçi oyun kurma (sunucuyu başlatır, davet kodları ve adresler), 51×51 harita performansı
  (kayıt v35). **v0.4.0 olarak yayınlandı (2026-12-08, GitHub Release).** Kalan: Görkem'in oyunda denemesi.
- Mobil uyarlama şimdilik planda yok.
- Açık notlar:
  - Prototip fontları (Alegreya SC/Sans, IBM Plex Mono) eklenmedi; varsayılan font kullanılıyor.
