extends Node
## Oyun genelindeki sinyaller. Durum (GameState) değişince burada yayın yapılır,
## arayüz ve sahneler bu sinyalleri dinleyerek kendini günceller.
## Burada mantık yoktur; yalnızca sinyal tanımları durur.

@warning_ignore_start("unused_signal")

## Kayıt yüklendi veya yeni oyun kuruldu; her şey baştan çizilmeli.
signal state_loaded

## Simülasyon ilerledi (GameClock her adımda yayınlar). `now` Unix zaman damgasıdır.
signal simulation_advanced(now: float)

## Kaynak miktarları veya kapasiteleri değişti.
signal resources_changed

## Bir inşaat başladı, bitti veya iptal edildi.
signal construction_changed

## Bir kaynak alanının seviyesi değişti.
signal field_level_changed(index: int, level: int)

## Bir binanın seviyesi değişti.
signal building_level_changed(building_id: String, level: int)

## Köydeki birlik sayıları değişti (teslim, ileride kayıp/sefer).
signal troops_changed

## Eğitim kuyruğu değişti (sipariş eklendi veya bitti).
signal training_changed

## Oyun hızı değişti.
signal game_speed_changed(speed: int)

## Görünümlerde seçim değişti. `kind`: "building", "field", "unit" (Faz 4'te "tile"),
## seçim kalktıysa "". `id`: seçilenin kimliği.
signal selection_changed(kind: String, id: String)

## Arayüz bir seçim yapılmasını istiyor (ör. panelin kapat düğmesi: kind "" = seçimi kaldır).
## İlgili görünüm seçimi yapar ve selection_changed yayınlar.
signal selection_requested(kind: String, id: String)

## Arayüz bir görünüme geçilmesini istiyor ("fields", "village", "army"; Faz 4'te "map").
signal view_requested(view_id: String)

## Etkin görünüm değişti.
signal view_changed(view_id: String)

## Oyuncuya kısa süreli bir bildirim gösterilmesi istendi.
## `kind`: "info", "success", "warning", "error"
signal notification_posted(text: String, kind: String)

@warning_ignore_restore("unused_signal")
