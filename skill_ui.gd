extends Control
class_name SkillUI
## Yetenek (skill) sayfası: her yetenek bir dal; seviye atladıkça gelen puanlar yeteneklere verilir.
## Suikastçı burada yolunu seçer: Gölge Yolu (hançer) ya da Okçu Yolu (yay).

var game
var hero: Hero
var pts_lbl: Label
var path_box: HBoxContainer
var list: VBoxContainer
var msg_lbl: Label


class IconCtl extends Control:
	var id := ""
	var col := Color.WHITE
	var on := true
	func _init(i: String, c: Color, o: bool) -> void:
		id = i
		col = c
		on = o
		custom_minimum_size = Vector2(96, 96)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c := size / 2.0
		draw_circle(c, 44, Color(0.05, 0.06, 0.1, 0.95))
		for k in 6:
			var f := float(k) / 6.0
			draw_circle(c, 44 * (1.0 - f * 0.75), Color(col.darkened(0.75 - f * 0.45), 0.55 if on else 0.2))
		SkillIcons.icon(self, id, c, Color.WHITE)
		draw_arc(c, 44, 0, TAU, 40, Color(col, 0.95 if on else 0.3), 3.0, true)
		if not on:
			draw_circle(c, 44, Color(0, 0, 0, 0.5))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _sb(Color(0.08, 0.07, 0.12, 0.97), 22))
	panel.custom_minimum_size = Vector2(920, 600)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vb.add_child(head)
	head.add_child(_lbl("Yetenekler", 30, Color("#c9a6ff")))
	pts_lbl = _lbl("", 24, Color("#ffd23f"))
	pts_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pts_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(pts_lbl)
	var close: Button = game._btn("Kapat", Color("#3a4152"))
	close.custom_minimum_size = Vector2(130, 52)
	close.pressed.connect(func(): game.close_skills())
	head.add_child(close)
	path_box = HBoxContainer.new()
	path_box.add_theme_constant_override("separation", 10)
	vb.add_child(path_box)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(list)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	vb.add_child(foot)
	var info := _lbl("Sv. 3'ten itibaren her seviye 1 puan. Her puan: %%%d daha güçlü, %%%d daha kısa bekleme (en fazla %d puan)." % [int(Classes.SKILL_PWR * 100), int(Classes.SKILL_CDR * 100), Classes.SKILL_MAX], 15, Color(1, 1, 1, 0.6))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	foot.add_child(info)
	msg_lbl = _lbl("", 17, Color("#7cc4ff"))
	foot.add_child(msg_lbl)
	var rs: Button = game._btn("Puanları sıfırla", Color("#8a5a2b"))
	rs.custom_minimum_size = Vector2(200, 52)
	rs.pressed.connect(_reset)
	foot.add_child(rs)


func open() -> void:
	hero = game.hero
	msg_lbl.text = ""
	show()
	refresh()


func refresh() -> void:
	pts_lbl.text = "Yetenek puanı: %d" % hero.skill_points_free()
	for c in path_box.get_children():
		c.queue_free()
	path_box.visible = Classes.PATHS.has(hero.cls)
	if path_box.visible:
		path_box.add_child(_lbl("Yol:", 20, Color(1, 1, 1, 0.75)))
		for pd in Classes.PATHS[hero.cls]:
			var cur: bool = hero.path == pd[0]
			var b: Button = game._btn("%s  ·  %s" % [pd[1], pd[2]], game.GOLD if cur else Color("#3a4152"))
			b.custom_minimum_size = Vector2(380, 52)
			b.pressed.connect(_set_path.bind(str(pd[0])))
			path_box.add_child(b)
	for c in list.get_children():
		c.queue_free()
	var free := hero.skill_points_free()
	var oc: Dictionary = game.overlay.SKILL_COL
	for sk in game.skills():
		var id := str(sk["id"])
		var open_ := hero.level >= int(sk["lvl"])
		var rk := hero.skill_rank(id)
		var pc := PanelContainer.new()
		pc.add_theme_stylebox_override("panel", _sb(Color(1, 1, 1, 0.05), 10))
		list.add_child(pc)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		pc.add_child(row)
		row.add_child(IconCtl.new(id, oc.get(id, Color("#7fb0ff")), open_))
		var mid := VBoxContainer.new()
		mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(mid)
		mid.add_child(_lbl("%s%s" % [sk["name"], "" if open_ else "   (Sv. %d'de açılır)" % int(sk["lvl"])], 22, Color.WHITE if open_ else Color(1, 1, 1, 0.5)))
		var d := _lbl(str(Classes.SKILL_INFO.get(id, "")), 16, Color(1, 1, 1, 0.7))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		mid.add_child(d)
		var cdv := float(sk["cd"]) * (1.0 - Classes.SKILL_CDR * rk)
		mid.add_child(_lbl("Güç +%%%d   ·   Bekleme %.1f sn   ·   Mana %d" % [int(Classes.SKILL_PWR * 100 * rk), cdv, int(sk["mana"])], 16, Color("#9fe07f") if rk > 0 else Color(1, 1, 1, 0.55)))
		# puan çubuğu
		var bar := HBoxContainer.new()
		bar.add_theme_constant_override("separation", 4)
		mid.add_child(bar)
		for k in Classes.SKILL_MAX:
			var cr := ColorRect.new()
			cr.custom_minimum_size = Vector2(26, 10)
			cr.color = oc.get(id, Color.WHITE) if k < rk else Color(1, 1, 1, 0.12)
			bar.add_child(cr)
		row.add_child(_lbl("%d/%d" % [rk, Classes.SKILL_MAX], 24, Color("#ffd23f")))
		var plus: Button = game._btn("+", Color("#4cc26b") if open_ and free > 0 and rk < Classes.SKILL_MAX else Color("#555a66"))
		plus.custom_minimum_size = Vector2(70, 64)
		plus.add_theme_font_size_override("font_size", 34)
		plus.pressed.connect(_add.bind(id, open_))
		row.add_child(plus)


func _add(id: String, open_: bool) -> void:
	if not open_:
		_msg("Bu yetenek henüz açılmadı.", Color("#ff6b6b"))
		return
	if hero.skill_points_free() <= 0:
		_msg("Yetenek puanın yok. Seviye atla!", Color("#ff6b6b"))
		return
	if hero.skill_rank(id) >= Classes.SKILL_MAX:
		_msg("Bu yetenek en üst seviyede.", Color("#ff6b6b"))
		return
	hero.skill_pts[id] = hero.skill_rank(id) + 1
	_msg("", Color.WHITE)
	Ses.play("ui_ok")
	game._save()
	refresh()


func _reset() -> void:
	hero.skill_pts.clear()
	_msg("Puanlar geri alındı.", Color("#7cc4ff"))
	game._save()
	refresh()


func _set_path(p: String) -> void:
	if p == hero.path:
		return
	game.set_path(p)
	_msg("Yol değişti: " + ("Okçu" if p == "okcu" else "Gölge"), Color("#7cc4ff"))
	refresh()


func _msg(t: String, col: Color) -> void:
	msg_lbl.text = t
	if t != "" and col == Color("#ff6b6b"):
		Ses.play("ui_error")
	msg_lbl.add_theme_color_override("font_color", col)


func _sb(col: Color, margin: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(margin)
	return sb


func _lbl(t: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l
