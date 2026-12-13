class_name Pause
extends RefCounted
## Oyunu durdurma (Görkem'in isteği ve kararları, 2026-12-13). Saf.
## Durdurulunca oyunun saati durduğu anda kalır (`GameStateData.paused_at`, oyun saati; 0 = akıyor): üretim, inşaat,
## eğitim, seferler ve baskınlar ilerlemez. Durdurulmuşken her şey kilitli: oyun komutları reddedilir
## (Commands.execute, FAIL_PAUSED), yalnızca bakılır (köyler arası geçiş, raporu okundu saymak gibi görünüş komutları
## serbest). Devam edince saat durduğu andan sürer: saat kayması (tek oyunculuda GameClock.offset, sunucuda dünyanın
## `clock_offset`'i) gerçek saat + kayma = durduğu an olacak biçimde yeniden kurulur. Oyun kapalıyken zaman akar
## (çevrimdışı ilerleme aynen), yalnızca "Durdur" durdurur; durdurulmuş oyun kapatılıp açılınca yine durdurulmuştur.
## Tek oyunculuda oyuncu, çevrimiçide yalnızca kurucu (`host_id`) durdurup devam ettirir.

const RESULT_OK := ""
const FAIL_PAUSED := "paused"
const FAIL_NOT_HOST := "not_host"
const FAIL_NO_CHANGE := "no_change"

## Durdurulmuşken de çalışan komutlar (oyun durumunu ilerletmeyen, yalnızca görünüşü değiştirenler).
const ALLOWED_WHILE_PAUSED: Array[String] = ["switch_village", "mark_reports_read", "mark_help_seen", "set_guide_hidden"]


static func is_paused(s: GameStateData) -> bool:
	return s != null and s.paused_at > 0.0


## Oyunun şu anki saati: durdurulmuşsa durduğu an, değilse gerçek saat + kayma.
static func game_time(s: GameStateData, real_now: float, offset: float) -> float:
	return s.paused_at if is_paused(s) else real_now + offset


## Komut durdurulmuşken çalışabilir mi.
static func allows(command: String) -> bool:
	return command in ALLOWED_WHILE_PAUSED


## Kurucu: dünyayı kuran (lobide kurucu) oyuncu; kayıtta yoksa ya da artık yoksa yapay zekâ olmayan ilk oyuncu.
static func host_id(s: GameStateData) -> int:
	if s.host_player != 0 and s.player_by_id(s.host_player) != null:
		return s.host_player
	var best := 0
	for p in s.players:
		if not p.ai and (best == 0 or p.id < best):
			best = p.id
	return best


## Oyuncu oyunu durdurup devam ettirebilir mi (tek oyunculuda hep, çevrimiçide yalnızca kurucu).
static func can_control(s: GameStateData, player_id: int) -> bool:
	return not s.is_multiplayer() or player_id == host_id(s)


## `game_now` anında durdurur (oyun durumu önce bu ana ilerletilmiş olmalı).
static func pause(s: GameStateData, game_now: float) -> String:
	if is_paused(s):
		return FAIL_NO_CHANGE
	s.paused_at = maxf(game_now, 0.001)
	return RESULT_OK


## Devam ettirir; saatin durduğu andan sürmesi için gereken yeni saat kaymasını döndürür (gerçek saat + kayma =
## durduğu an). Durdurulmamışsa `offset`i aynen döndürür.
static func resume(s: GameStateData, real_now: float, offset: float) -> float:
	if not is_paused(s):
		return offset
	var new_offset := s.paused_at - real_now
	s.paused_at = 0.0
	return new_offset
