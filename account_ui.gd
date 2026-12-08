extends Control
class_name AccountUI
## Online kayıt penceresi: giriş yap / hesap aç, hesap bilgisi, buluttaki ve telefondaki kayıttan birini seçme.

var game
var body: VBoxContainer
var msg: Label
var user_edit: LineEdit
var pass_edit: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.1, 0.14, 0.97)
	sb.border_color = Color("#4cc2ff")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(20)
	sb.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(620, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	vb.add_child(game._lbl("Online Kayıt", 32, Color("#ffd23f")))
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	vb.add_child(body)
	msg = game._lbl("", 20, Color("#ffb3b3"))
	msg.custom_minimum_size = Vector2(560, 0)
	vb.add_child(msg)
	Online.changed.connect(func(): if visible and not Online.busy: refresh())


func open() -> void:
	msg.text = ""
	refresh()
	show()


func _clear() -> void:
	for c in body.get_children():
		c.queue_free()


func _text(t: String, col := Color.WHITE, fs := 21) -> Label:
	var l: Label = game._lbl(t, fs, col)
	l.custom_minimum_size = Vector2(560, 0)
	body.add_child(l)
	return l


func _buttons(list: Array) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	body.add_child(hb)
	for b in list:
		var btn: Button = game._btn(b[0], b[1])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 58)
		btn.pressed.connect(b[2])
		hb.add_child(btn)


func _edit(ph: String, secret: bool) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = ph
	e.secret = secret
	e.max_length = 16 if not secret else 64
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size = Vector2(0, 56)
	e.add_theme_font_size_override("font_size", 24)
	e.add_theme_stylebox_override("normal", game._style(Color("#1c2333")))
	e.add_theme_stylebox_override("focus", game._style(Color("#263049")))
	body.add_child(e)
	return e


## Pencerenin içeriğini duruma göre kurar.
func refresh() -> void:
	_clear()
	if not Online.configured():
		_text("Online kayıt bu sürümde henüz kurulmadı.", Color(1, 1, 1, 0.8))
		_buttons([["Kapat", Color("#3a4152"), game.close_account]])
		return
	if not Online.logged_in():
		_text("Hesabınla giriş yaparsan karakterin internette saklanır.\nTelefon değiştirince aynı hesapla giriş yap.", Color(1, 1, 1, 0.75), 19)
		user_edit = _edit("Kullanıcı adı", false)
		pass_edit = _edit("Şifre (en az 6 karakter)", true)
		_buttons([["Giriş yap", Color("#3a8ee6"), _login], ["Hesap aç", Color("#4cc26b"), _register]])
		_buttons([["Kapat", Color("#3a4152"), game.close_account]])
		return
	_text("Hesap: [ %s ]" % Online.username, Color("#7dff9a"), 24)
	var t := "Kayıt otomatik olarak buluta gönderilir."
	if Online.last_push > 0.0:
		var d := Time.get_datetime_dict_from_unix_time(int(Online.last_push + Time.get_time_zone_from_system()["bias"] * 60))
		t += "\nSon buluta kayıt: %02d.%02d  %02d:%02d" % [d["day"], d["month"], d["hour"], d["minute"]]
	if Online.status != "":
		t += "\n" + Online.status
	_text(t, Color(1, 1, 1, 0.8), 19)
	_buttons([["Şimdi kaydet", Color("#4cc26b"), _push_now], ["Çıkış yap", Color("#8a5a2b"), _logout]])
	_buttons([["Hesabı sil", Color("#8a3a3a"), _ask_delete], ["Kapat", Color("#3a4152"), game.close_account]])


func _wait(t: String) -> void:
	_clear()
	_text(t, Color(1, 1, 1, 0.8))
	msg.text = ""


func _login() -> void:
	var u := user_edit.text
	var p := pass_edit.text
	_wait("Giriş yapılıyor…")
	Online.login(u, p, _after_auth)


func _register() -> void:
	var u := user_edit.text
	var p := pass_edit.text
	_wait("Hesap açılıyor…")
	Online.register(u, p, _after_auth)


func _after_auth(ok: bool, m: String) -> void:
	if not ok:
		refresh()
		if user_edit != null:
			user_edit.text = Online.clean_name(user_edit.text)
		msg.add_theme_color_override("font_color", Color("#ffb3b3"))
		msg.text = m
		return
	_wait("Buluttaki kayıt kontrol ediliyor…")
	Online.pull(_after_pull)


## Girişten sonra: buluttaki kayıtla telefondakini karşılaştır.
func _after_pull(ok: bool, cloud: String) -> void:
	if not ok:
		refresh()
		_note("Buluttaki kayıt okunamadı (internet?).", false)
		return
	var local: String = game.local_save_text()
	if cloud == "":
		refresh()
		if local != "":
			game.push_save(true)
			_note("Telefondaki karakterin buluta gönderildi.", true)
		else:
			_note("Giriş yapıldı. Oynadıkça karakterin buluta kaydedilecek.", true)
		return
	if local == "" or local == cloud:
		_use_cloud(cloud)
		return
	var cs: Dictionary = game.save_summary(cloud)
	var ls: Dictionary = game.save_summary(local)
	if cs["name"] == ls["name"] and cs["cls"] == ls["cls"] and float(cs["at"]) >= float(ls["at"]) - 1.0 and int(cs["level"]) >= int(ls["level"]):
		_use_cloud(cloud)
		return
	_clear()
	_text("İki farklı kayıt var. Hangisi kalsın?", Color("#ffd23f"), 22)
	_text("Bulutta:  %s" % cs["text"], Color("#7cc4ff"), 20)
	_text("Telefonda:  %s" % ls["text"], Color("#ffffff"), 20)
	_text("Seçmediğin kayıt silinir.", Color(1, 0.7, 0.7, 0.8), 17)
	_buttons([["Buluttakini kullan", Color("#3a8ee6"), _use_cloud.bind(cloud)], ["Telefondakini kullan", Color("#4cc26b"), _use_local]])


func _use_cloud(cloud: String) -> void:
	refresh()
	_note("Buluttaki karakterin yüklendi.", true)
	game.apply_cloud_save(cloud)


func _use_local() -> void:
	game.push_save(true)
	refresh()
	_note("Telefondaki karakterin buluta gönderildi.", true)


func _push_now() -> void:
	if game.local_save_text() == "":
		_note("Henüz kaydedilecek bir karakter yok.", false)
		return
	game.push_save(true)
	_note("Gönderiliyor…", true)


func _logout() -> void:
	Online.logout()
	refresh()
	_note("Çıkış yapıldı. Telefondaki kayıt yerinde duruyor.", true)


func _ask_delete() -> void:
	_clear()
	_text("Hesabın ve buluttaki kaydın kalıcı olarak silinecek.\nTelefondaki kayıt kalır. Emin misin?", Color("#ffb3b3"), 21)
	_buttons([["Evet, sil", Color("#c23a3a"), _delete], ["Vazgeç", Color("#3a4152"), refresh]])


func _delete() -> void:
	_wait("Siliniyor…")
	Online.delete_account(func(ok: bool, m: String) -> void:
		refresh()
		_note(m, ok))


func _note(t: String, good: bool) -> void:
	msg.add_theme_color_override("font_color", Color("#9dffb0") if good else Color("#ffb3b3"))
	msg.text = t
