class_name ServerAccounts
extends RefCounted
## Sunucu hesapları (çok oyunculu tasarım §7): kullanıcılar (ad → tuz, şifre karması, oyuncu kimliği).
## Şifre düz metin saklanmaz: SHA-256(tuz + şifre). Dosya biçimi:
##   {"users": {"ad_küçük": {"name", "salt", "hash", "player_id"}}} (eski dosyalardaki "invites" yok sayılır)
## Davet kodu kapalı (Görkem, 2026-12-13: kodlar birikip lobiyi dolduruyordu; arkadaşlar zaten yalnızca Tailscale
## adresini biliyor): bilinmeyen bir adla ilk giriş hesabı açar; var olan hesapta şifre denetlenir.
## Saf veri + dosyaya yazma/okuma yardımcıları (yol parametreyle).

const RESULT_OK := ""
## Hesap var, şifre yanlış.
const FAIL_WRONG_PASSWORD := "wrong_password"
const FAIL_NAME_TAKEN := "name_taken"
const FAIL_BAD_NAME := "bad_name"
const FAIL_BAD_PASSWORD := "bad_password"
const FAIL_BAD_LOGIN := "bad_login"
const NAME_MIN := 2
const NAME_MAX := 20
const PASSWORD_MIN := 4

var users: Dictionary = {}


## Ad kurallara uyuyor mu (boşluklar kırpılmış, 2–20 karakter).
static func clean_name(raw: String) -> String:
	var name := raw.strip_edges()
	return name if name.length() >= NAME_MIN and name.length() <= NAME_MAX else ""


## Yeni hesap açar (oyuncu kimliği çağıran verir). Dönen sonuç kodu.
func register(raw_name: String, password: String, player_id: int) -> String:
	var check := can_register(raw_name, password)
	if check != RESULT_OK:
		return check
	var name := clean_name(raw_name)
	var salt := _random_hex(16)
	users[key_of(name)] = {"name": name, "salt": salt, "hash": hash_password(salt, password), "player_id": player_id}
	return RESULT_OK


## Bu adla hesap var mı.
func has_user(raw_name: String) -> bool:
	return users.has(key_of(raw_name))


## Hesap açılabilir mi (ad ve şifre kuralları, ad boşta), oyuncu kurmadan önce kontrol için.
func can_register(raw_name: String, password: String) -> String:
	var name := clean_name(raw_name)
	if name.is_empty():
		return FAIL_BAD_NAME
	if users.has(key_of(name)):
		return FAIL_NAME_TAKEN
	if password.length() < PASSWORD_MIN:
		return FAIL_BAD_PASSWORD
	return RESULT_OK


## Giriş: doğruysa oyuncu kimliği, değilse 0.
func login(raw_name: String, password: String) -> int:
	var user: Dictionary = users.get(key_of(raw_name), {})
	if user.is_empty():
		return 0
	return int(user["player_id"]) if hash_password(str(user["salt"]), password) == str(user["hash"]) else 0


## Ad ve şifre doğru mu (oyuncu kimliğinden bağımsız: lobide hesabın henüz oyuncusu yok).
func verify(raw_name: String, password: String) -> bool:
	var user: Dictionary = users.get(key_of(raw_name), {})
	return not user.is_empty() and hash_password(str(user["salt"]), password) == str(user["hash"])


## Hesap anahtarı: küçük harfli ad; Türkçe noktalı/noktasız i ayrılmaz (İ, I, ı, i hepsi "i"). to_lower "İrem" ile
## "Irem"i birleştirip "ırem"i ayırıyordu (QA raporu, 2026-12-18).
static func key_of(raw_name: String) -> String:
	return raw_name.strip_edges().to_lower().replace("ı", "i")


## Hesabın oyuncu kimliği (lobide kurulan dünyada oyun başlayınca atanır).
func set_player_id(key: String, player_id: int) -> void:
	if users.has(key):
		users[key]["player_id"] = player_id


## Şifreyi değiştirir (sunucu yöneticisi; unutulan şifre). Dönen sonuç kodu.
func set_password(raw_name: String, password: String) -> String:
	var key := key_of(raw_name)
	if not users.has(key):
		return FAIL_BAD_LOGIN
	if password.length() < PASSWORD_MIN:
		return FAIL_BAD_PASSWORD
	var salt := _random_hex(16)
	users[key]["salt"] = salt
	users[key]["hash"] = hash_password(salt, password)
	return RESULT_OK


## Hesabın görünen adı (yoksa "").
func display_name(raw_name: String) -> String:
	return str(users.get(key_of(raw_name), {}).get("name", ""))


static func hash_password(salt: String, password: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update((salt + password).to_utf8_buffer())
	return ctx.finish().hex_encode()


static func _random_hex(bytes: int) -> String:
	return Crypto.new().generate_random_bytes(bytes).hex_encode()


func to_dict() -> Dictionary:
	return {"users": users.duplicate(true)}


static func from_dict(d: Dictionary) -> ServerAccounts:
	var a := ServerAccounts.new()
	if d.get("users") is Dictionary:
		# Anahtarlar key_of'la yeniden kurulur (eski dosyalarda "ı"lı anahtarlar; çakışırsa ilk kalır).
		for old_key: Variant in d["users"]:
			var user: Variant = d["users"][old_key]
			if not user is Dictionary:
				continue
			var key := key_of(str((user as Dictionary).get("name", old_key)))
			if not a.users.has(key):
				a.users[key] = user
	return a


static func load_file(path: String) -> ServerAccounts:
	if not FileAccess.file_exists(path):
		return ServerAccounts.new()
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_warning("[Sunucu] Hesap dosyası okunamadı: %s" % path)
		return ServerAccounts.new()
	return from_dict(json.data)


func save_file(path: String) -> bool:
	return ServerStorage.write_json(path, to_dict())
