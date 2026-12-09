extends Node
## Online kayıt (Supabase): kullanıcı adı + şifreyle hesap, karakter kaydını buluta gönderme / indirme.
## Otomatik yüklenir (autoload) ve "Online" adıyla her yerden kullanılır.
##
## Kurulum: Supabase projesinin adresi ve "anon public" anahtarı aşağıya yazılır.
## anon anahtarı gizli değildir (her oyuncunun telefonunda bulunur); kayıtları,
## Supabase'deki satır güvenliği (RLS) kuralları korur: herkes yalnızca kendi kaydını görür.

signal changed   # giriş durumu ya da son kayıt zamanı değişti

const SUPABASE_URL := "https://zknocidcfybwnzkhgcwo.supabase.co"
const ANON_KEY := "sb_publishable_uE91qv9k7UjXTazpZH5gMw_1HrbXZt6"   # herkese açık anahtar (gizli değil)
const HESAP_PATH := "user://hesap.cfg"
const MAIL_DOMAIN := "@oyuncu.macerarpg.app"   # kullanıcı adı e-postaya çevrilir (e-posta gönderilmez)
const PUSH_GAP := 45.0        # otomatik gönderim en sık bu kadar saniyede bir

var base_url := SUPABASE_URL  # testler sahte sunucu adresi verebilir
var api_key := ANON_KEY
const GM_NAME := "gamemaster1"   # Game Master hesabı
var username := ""
var user_id := ""
var access_token := ""
var refresh_token := ""
var expires_at := 0.0
var last_push := 0.0          # son başarılı gönderim (unix saniye)
var status := ""              # ekranda gösterilecek kısa durum yazısı
var busy := false
var ban_msg := ""             # hesap yasaklandıysa gösterilecek yazı

var _pending := ""            # gönderilmeyi bekleyen kayıt
var _push_t := 0.0
var _pushing := false


func _ready() -> void:
	_load_session()
	if logged_in() and configured():
		_check_ban()


func configured() -> bool:
	return base_url != "" and api_key != ""


## Bu hesap Game Master mı?
func is_gm() -> bool:
	return logged_in() and username == GM_NAME


func logged_in() -> bool:
	return user_id != "" and refresh_token != ""


## Kullanıcı adını kontrol eder: 3–16 harf, rakam ya da alt çizgi. Hata yoksa "" döner.
static func check_name(n: String) -> String:
	if n.length() < 3 or n.length() > 16:
		return "Kullanıcı adı 3–16 karakter olmalı."
	for ch in n:
		if not ((ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_"):
			return "Kullanıcı adında yalnızca İngilizce küçük harf, rakam ve _ olabilir."
	return ""


static func clean_name(n: String) -> String:
	n = n.strip_edges().to_lower()
	for pair in [["ç", "c"], ["ğ", "g"], ["ı", "i"], ["ö", "o"], ["ş", "s"], ["ü", "u"], [" ", "_"]]:
		n = n.replace(pair[0], pair[1])
	return n


# ---------------- Hesap ----------------
## Yeni hesap açar. cb(ok: bool, mesaj: String)
func register(uname: String, password: String, cb: Callable) -> void:
	await _auth("/auth/v1/signup", uname, password, cb, true)


## Giriş yapar. cb(ok: bool, mesaj: String)
func login(uname: String, password: String, cb: Callable) -> void:
	await _auth("/auth/v1/token?grant_type=password", uname, password, cb, false)


func _auth(path: String, uname: String, password: String, cb: Callable, is_new: bool) -> void:
	uname = clean_name(uname)
	var err := check_name(uname)
	if err != "":
		cb.call(false, err)
		return
	if password.length() < 6:
		cb.call(false, "Şifre en az 6 karakter olmalı.")
		return
	if not configured():
		cb.call(false, "Online kayıt henüz kurulmadı.")
		return
	busy = true
	var r := await _request(path, HTTPClient.METHOD_POST, {"email": uname + MAIL_DOMAIN, "password": password}, false)
	busy = false
	if r["code"] == 200 and r["data"] is Dictionary and r["data"].has("access_token"):
		username = uname
		_take_session(r["data"])
		if await _check_ban():
			busy = false
			cb.call(false, ban_msg)
			return
		status = "Giriş yapıldı"
		changed.emit()
		cb.call(true, "Hoş geldin, %s!" % uname)
		return
	cb.call(false, _auth_error(r, is_new))


func _auth_error(r: Dictionary, is_new: bool) -> String:
	if r["code"] == 0:
		return "İnternete bağlanılamadı."
	var msg := str(r["data"].get("msg", r["data"].get("error_description", r["data"].get("message", "")))) if r["data"] is Dictionary else ""
	var low := msg.to_lower()
	if "already" in low or "registered" in low or "exists" in low:
		return "Bu kullanıcı adı alınmış."
	if "invalid login" in low or "invalid_grant" in low or "credentials" in low:
		return "Kullanıcı adı ya da şifre yanlış."
	if "confirm" in low:
		return "Sunucuda e-posta onayı açık; kurulumda kapatılmalı."
	if r["code"] == 429:
		return "Çok fazla deneme yapıldı, biraz bekle."
	return ("Hesap açılamadı" if is_new else "Giriş yapılamadı") + " (%d)." % int(r["code"])


func logout() -> void:
	username = ""
	user_id = ""
	access_token = ""
	refresh_token = ""
	expires_at = 0.0
	last_push = 0.0
	_pending = ""
	status = ""
	_save_session()
	changed.emit()


## Hesabı ve buluttaki kaydı kalıcı olarak siler. cb(ok, mesaj)
func delete_account(cb: Callable) -> void:
	if not logged_in():
		cb.call(false, "Giriş yapılmadı.")
		return
	busy = true
	var r := await _request("/rest/v1/rpc/delete_me", HTTPClient.METHOD_POST, {}, true)
	busy = false
	if r["code"] >= 200 and r["code"] < 300:
		logout()
		cb.call(true, "Hesabın ve buluttaki kaydın silindi.")
	else:
		cb.call(false, "Hesap silinemedi (%d)." % int(r["code"]))


# ---------------- Kayıt gönderme / indirme ----------------
## Oyun kaydını buluta gönderir. force değilse en sık PUSH_GAP saniyede bir gönderir.
func push(text: String, force := false) -> void:
	if not logged_in() or not configured():
		return
	_pending = text
	if force:
		_push_t = 0.0
		_flush()


func _process(dt: float) -> void:
	_push_t -= dt
	if _pending != "" and _push_t <= 0.0 and not _pushing:
		_flush()


func _flush() -> void:
	if _pending == "" or _pushing:
		return
	var text := _pending
	_pending = ""
	_pushing = true
	_push_t = PUSH_GAP
	var body := {"user_id": user_id, "username": username, "data": text, "updated_at": Time.get_datetime_string_from_system(true) + "Z"}
	var r := await _request("/rest/v1/saves?on_conflict=user_id", HTTPClient.METHOD_POST, body, true,
		["Prefer: resolution=merge-duplicates,return=minimal"])
	_pushing = false
	if r["code"] >= 200 and r["code"] < 300:
		last_push = Time.get_unix_time_from_system()
		status = "Buluta kaydedildi"
	else:
		if _pending == "":
			_pending = text   # sonra yeniden dene
		_push_t = 20.0
		status = "Buluta kaydedilemedi (internet?)"
	_save_session()
	changed.emit()


## Buluttaki kaydı indirir. cb(ok: bool, metin: String) — kayıt yoksa ok=true, metin="".
func pull(cb: Callable) -> void:
	if not logged_in():
		cb.call(false, "")
		return
	busy = true
	var r := await _request("/rest/v1/saves?select=data&user_id=eq." + user_id, HTTPClient.METHOD_GET, null, true)
	busy = false
	if r["code"] == 200 and r["data"] is Array:
		if r["data"].is_empty():
			cb.call(true, "")
		else:
			cb.call(true, str(r["data"][0].get("data", "")))
	else:
		cb.call(false, "")


# ---------------- HTTP ----------------
## Supabase'e istek atar. Döner: {"code": durum kodu (0 = bağlantı yok), "data": çözülmüş JSON}
func _request(path: String, method: int, body, auth: bool, extra: Array = []) -> Dictionary:
	if auth:
		await _ensure_token()
	var headers := PackedStringArray(["apikey: " + api_key, "Content-Type: application/json"])
	if auth and access_token != "":
		headers.append("Authorization: Bearer " + access_token)
	elif not api_key.begins_with("sb_"):
		headers.append("Authorization: Bearer " + api_key)
	for h in extra:
		headers.append(h)
	var req := HTTPRequest.new()
	req.timeout = 15.0
	add_child(req)
	var err := req.request(base_url + path, headers, method, "" if body == null else JSON.stringify(body))
	if err != OK:
		req.queue_free()
		return {"code": 0, "data": null}
	var res: Array = await req.request_completed
	req.queue_free()
	var code: int = res[1]
	var txt := (res[3] as PackedByteArray).get_string_from_utf8()
	var data = JSON.parse_string(txt) if txt != "" else null
	if res[0] != HTTPRequest.RESULT_SUCCESS:
		code = 0
	return {"code": code, "data": data}


## Giriş anahtarının süresi dolmak üzereyse yeniler.
func _ensure_token() -> void:
	if refresh_token == "" or Time.get_unix_time_from_system() < expires_at - 60.0:
		return
	var r := await _request("/auth/v1/token?grant_type=refresh_token", HTTPClient.METHOD_POST, {"refresh_token": refresh_token}, false)
	if r["code"] == 200 and r["data"] is Dictionary and r["data"].has("access_token"):
		_take_session(r["data"])
	elif r["code"] == 400 or r["code"] == 401:
		# oturum geçersiz (ör. hesap silindi): çıkış yap
		logout()
		status = "Oturum sona erdi, yeniden giriş yap"


func _take_session(d: Dictionary) -> void:
	access_token = str(d["access_token"])
	refresh_token = str(d.get("refresh_token", refresh_token))
	expires_at = Time.get_unix_time_from_system() + float(d.get("expires_in", 3600))
	if d.has("user") and d["user"] is Dictionary:
		user_id = str(d["user"].get("id", user_id))
	_save_session()


func _save_session() -> void:
	var cf := ConfigFile.new()
	cf.set_value("h", "username", username)
	cf.set_value("h", "user_id", user_id)
	cf.set_value("h", "refresh", refresh_token)
	cf.set_value("h", "last_push", last_push)
	cf.save(HESAP_PATH)


func _load_session() -> void:
	var cf := ConfigFile.new()
	if cf.load(HESAP_PATH) != OK:
		return
	username = str(cf.get_value("h", "username", ""))
	user_id = str(cf.get_value("h", "user_id", ""))
	refresh_token = str(cf.get_value("h", "refresh", ""))
	last_push = float(cf.get_value("h", "last_push", 0.0))
	expires_at = 0.0   # ilk istekte yenilenir


# ---------------- Ban (yasaklama) ----------------
## Bu hesap banlı mı? Banlıysa çıkış yapar ve true döner.
func _check_ban() -> bool:
	var r := await _request("/rest/v1/bans?select=reason&username=eq." + username.uri_encode(), HTTPClient.METHOD_GET, null, true)
	if r["code"] == 200 and r["data"] is Array and not r["data"].is_empty():
		var why := str(r["data"][0].get("reason", ""))
		ban_msg = "Bu hesap Game Master tarafından yasaklandı." + ("\nSebep: " + why if why != "" and why != "<null>" else "")
		logout()
		status = ban_msg
		changed.emit()
		return true
	return false


func _ok(r: Dictionary) -> bool:
	return r["code"] >= 200 and r["code"] < 300

func _err(r: Dictionary) -> String:
	if r["code"] == 0:
		return "İnternete bağlanılamadı."
	if r["code"] == 404 or (r["data"] is Dictionary and str(r["data"].get("code", "")) == "42P01"):
		return "Sunucuda ban tablosu yok: supabase_ban.sql çalıştırılmalı."
	return "Sunucu hatası (%d)." % int(r["code"])


## GM: oyuncuyu banlar. Döner: [başarılı mı, mesaj]
func ban(uname: String, reason: String) -> Array:
	uname = clean_name(uname)
	if uname == GM_NAME:
		return [false, "GM kendini banlayamaz."]
	var body := {"username": uname, "reason": reason, "banned_by": username}
	var r := await _request("/rest/v1/bans?on_conflict=username", HTTPClient.METHOD_POST, body, true,
		["Prefer: resolution=merge-duplicates,return=minimal"])
	return [true, "%s banlandı." % uname] if _ok(r) else [false, _err(r)]


func unban(uname: String) -> Array:
	uname = clean_name(uname)
	var r := await _request("/rest/v1/bans?username=eq." + uname.uri_encode(), HTTPClient.METHOD_DELETE, null, true,
		["Prefer: return=representation"])
	if not _ok(r):
		return [false, _err(r)]
	if r["data"] is Array and r["data"].is_empty():
		return [false, "%s zaten banlı değil." % uname]
	return [true, "%s için ban kaldırıldı." % uname]


## GM: banlı oyuncular [[ad, sebep], ...] ya da hata yazısı (String)
func ban_list():
	var r := await _request("/rest/v1/bans?select=username,reason&order=created_at.desc", HTTPClient.METHOD_GET, null, true)
	if not _ok(r) or not (r["data"] is Array):
		return _err(r)
	var out := []
	for row in r["data"]:
		out.append([str(row.get("username", "")), str(row.get("reason", "")) if row.get("reason") != null else ""])
	return out


## GM: kayıtlı oyuncular [[ad, son kayıt], ...] ya da hata yazısı
func players():
	var r := await _request("/rest/v1/saves?select=username,updated_at&order=updated_at.desc&limit=50", HTTPClient.METHOD_GET, null, true)
	if not _ok(r) or not (r["data"] is Array):
		return _err(r)
	var out := []
	for row in r["data"]:
		out.append([str(row.get("username", "")), str(row.get("updated_at", "")).left(16).replace("T", " ")])
	return out


# ---------------- Pazar (oyuncular arası alım-satım) ----------------
## Sunucudan gelen eşyayı temizler: sadece bilinen alanlar, sayılar tam sayı. Bozuksa {}.
static func clean_item(d) -> Dictionary:
	if not (d is Dictionary) or not Items.SLOTS.has(str(d.get("slot", ""))) or not (d.get("stats") is Dictionary):
		return {}
	var st := {}
	for k in d["stats"]:
		if Items.STAT_ORDER.has(str(k)):
			st[str(k)] = clampi(int(d["stats"][k]), 0, 999999)
	var out := {"slot": str(d["slot"]), "name": str(d.get("name", "")).left(40), "rarity": clampi(int(d.get("rarity", 0)), 0, 4),
		"lvl": clampi(int(d.get("lvl", 1)), 1, 100), "stats": st}
	if d.get("base") is Dictionary and int(d.get("plus", 0)) > 0:
		var bs := {}
		for k in d["base"]:
			if Items.STAT_ORDER.has(str(k)):
				bs[str(k)] = clampi(int(d["base"][k]), 0, 999999)
		out["base"] = bs
		out["bname"] = str(d.get("bname", "")).left(40)
		Items.set_plus(out, int(d["plus"]))   # artılı özellikler tabandan yeniden hesaplanır
	return out


func _market_err(r: Dictionary) -> String:
	if r["code"] == 0:
		return "İnternete bağlanılamadı."
	var m := str(r["data"].get("message", "")) if r["data"] is Dictionary else ""
	var c := str(r["data"].get("code", "")) if r["data"] is Dictionary else ""
	if r["code"] == 404 or c == "42P01" or c == "PGRST202":
		return "Pazar sunucuda kurulu değil: supabase_pazar.sql çalıştırılmalı."
	if m.contains("ilan siniri"):
		return "En fazla 10 ilan verebilirsin."
	if m.contains("banli"):
		return "Hesabın yasaklı."
	return "Sunucu hatası (%d)." % int(r["code"])


## Açık ilanlar: [{id, seller, item, price}] ya da hata yazısı.
func market_open():
	var r := await _request("/rest/v1/market?select=id,seller,item,price&status=eq.open&order=created_at.desc&limit=60", HTTPClient.METHOD_GET, null, true)
	if not _ok(r) or not (r["data"] is Array):
		return _market_err(r)
	var out := []
	for row in r["data"]:
		var it := clean_item(row.get("item"))
		if not it.is_empty():
			out.append({"id": int(row["id"]), "seller": str(row.get("seller", "")), "item": it, "price": int(row.get("price", 0))})
	return out


## Benim ilanlarım (açık ve satılmış): [{id, item, price, status, buyer}] ya da hata yazısı.
func market_mine():
	var r := await _request("/rest/v1/market?select=id,item,price,status,buyer&seller_id=eq.%s&status=in.(open,sold)&order=created_at.desc&limit=30" % user_id, HTTPClient.METHOD_GET, null, true)
	if not _ok(r) or not (r["data"] is Array):
		return _market_err(r)
	var out := []
	for row in r["data"]:
		out.append({"id": int(row["id"]), "item": clean_item(row.get("item")), "price": int(row.get("price", 0)),
			"status": str(row.get("status", "")), "buyer": str(row.get("buyer", "")) if row.get("buyer") != null else ""})
	return out


## İlan ver. Döner: [başarılı mı, mesaj]
func market_list(it: Dictionary, price: int) -> Array:
	var r := await _request("/rest/v1/rpc/market_list", HTTPClient.METHOD_POST, {"p_item": clean_item(it), "p_price": price}, true)
	return [true, "Pazara kondu."] if _ok(r) else [false, _market_err(r)]


## Satın al. Döner: eşya (Dictionary) ya da hata yazısı. Başkası önce aldıysa "satıldı" yazısı.
func market_buy(id: int):
	var r := await _request("/rest/v1/rpc/market_buy", HTTPClient.METHOD_POST, {"p_id": id}, true)
	if not _ok(r):
		return _market_err(r)
	var it := clean_item(r["data"])
	return it if not it.is_empty() else "Bu eşya az önce satıldı ya da geri çekildi."


## İlanı geri çek. Döner: eşya ya da hata yazısı.
func market_cancel(id: int):
	var r := await _request("/rest/v1/rpc/market_cancel", HTTPClient.METHOD_POST, {"p_id": id}, true)
	if not _ok(r):
		return _market_err(r)
	var it := clean_item(r["data"])
	return it if not it.is_empty() else "Bu ilan zaten satıldı."


## Satılan eşyaların altını. Döner: altın (hata olursa 0).
func market_claim() -> int:
	var r := await _request("/rest/v1/rpc/market_claim", HTTPClient.METHOD_POST, {}, true)
	return int(r["data"]) if _ok(r) and (r["data"] is float or r["data"] is int) else 0
