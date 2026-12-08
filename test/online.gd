extends Node
# Online kayıt testi (sahte Supabase sunucusuyla: 127.0.0.1:8765).
var g
func _ready():
	Online.base_url = "http://127.0.0.1:8765"
	Online.api_key = "test"
	Online.logout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = await _fresh()
	# 1) yeni karakter, sonra hesap aç
	g.name_edit.text = "Ada"
	g._start_new()
	await _wait(0.4)
	g.hero.level = 5
	g.hero.gold = 777
	g._save()
	g.open_account()
	await _wait(0.3)
	_shot("hesap_giris")
	g.account_ui.user_edit.text = "Ada_Kahraman"
	g.account_ui.pass_edit.text = "gizli123"
	g.account_ui._register()
	await _wait(1.5)
	print("1) giriş=", Online.logged_in(), " ad=", Online.username, " mesaj=", g.account_ui.msg.text)
	_shot("hesap_acildi")
	print("   sunucu: ", await _debug())
	# 2) aynı adla tekrar hesap açma + yanlış şifre
	Online.logout()
	g.account_ui.refresh()
	g.account_ui.user_edit.text = "ada_kahraman"
	g.account_ui.pass_edit.text = "baska123"
	g.account_ui._register()
	await _wait(1.0)
	print("2) alınmış: ", g.account_ui.msg.text)
	g.account_ui.user_edit.text = "ada_kahraman"
	g.account_ui.pass_edit.text = "yanlis99"
	g.account_ui._login()
	await _wait(1.0)
	print("   yanlış şifre: ", g.account_ui.msg.text)
	g.account_ui.user_edit.text = "ç"
	g.account_ui.pass_edit.text = "yanlis99"
	g.account_ui._login()
	await _wait(0.3)
	print("   kısa ad: ", g.account_ui.msg.text)
	g.close_account()
	# 3) "yeni telefon": telefonda kayıt yok, giriş yapınca buluttaki gelir
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g.queue_free()
	await _wait(0.2)
	g = await _fresh()
	print("3) yeni telefonda devam düğmesi görünür mü: ", g.btn_cont.visible)
	g.open_account()
	g.account_ui.user_edit.text = "ada_kahraman"
	g.account_ui.pass_edit.text = "gizli123"
	g.account_ui._login()
	await _wait(1.5)
	print("   sonra: ", g.btn_cont.visible, " '", g.btn_cont.text, "' altın=", g.saved.get("gold"), " mesaj=", g.account_ui.msg.text)
	_shot("hesap_yuklendi")
	g.close_account()
	await _wait(0.3)
	_shot("menu_online")
	# 4) çakışma: çıkış yap, başka karakterle oyna, tekrar giriş yap
	Online.logout()
	g.name_edit.text = "Bora"
	g._start_new()
	await _wait(0.4)
	g.open_account()
	g.account_ui.user_edit.text = "ada_kahraman"
	g.account_ui.pass_edit.text = "gizli123"
	g.account_ui._login()
	await _wait(1.5)
	_shot("hesap_secim")
	g.account_ui._use_local()
	await _wait(1.0)
	print("4) telefondaki seçildi: ", await _debug())
	# 5) otomatik gönderim ve hesabı silme
	g.hero.level = 9
	g._save(true)
	await _wait(0.8)
	print("5) otomatik: ", (await _debug())["data"])
	g.account_ui._ask_delete()
	await _wait(0.2)
	_shot("hesap_sil")
	g.account_ui._delete()
	await _wait(1.0)
	print("   silindi: giriş=", Online.logged_in(), " ", await _debug(), " mesaj=", g.account_ui.msg.text)
	get_tree().quit()

func _fresh():
	var m = load("res://main.tscn").instantiate()
	add_child(m)
	await _wait(0.8)
	return m

func _wait(t):
	await get_tree().create_timer(t).timeout

func _debug() -> Dictionary:
	var r := HTTPRequest.new()
	add_child(r)
	r.request("http://127.0.0.1:8765/debug")
	var res = await r.request_completed
	r.queue_free()
	return JSON.parse_string(res[3].get_string_from_utf8())

func _shot(n):
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://test/%s.png" % n))
	print("SHOT ", n)
