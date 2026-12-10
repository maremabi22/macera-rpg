extends CanvasLayer
# Ekrandaki her şey: barlar, harita, joystick, düğmeler, üretim menüsü, başlangıç ve bitiş ekranları.

const D = preload("res://data.gd")

var g  # main.gd
var root: Control
var bars := {}
var era_label: Label
var goal_label: RichTextLabel
var tip_label: Label
var level_label: Label
var clock_label: Label
var target_label: Label
var toast_box: VBoxContainer
var act_btn: Button
var run_btn: Button
var eat_btn: Button
var craft_btn: Button
var ride_btn: Button
var map_small: Control
var map_big: Control
var map_tex: ImageTexture
var craft_panel: Panel
var inv_grid: GridContainer
var recipe_list: VBoxContainer
var craft_title: Label
var menu_panel: Panel
var end_panel: Panel
var end_label: Label
var banner: Label
var dead_label: Label

var joy_index := -1
var joy_center := Vector2.ZERO
var joy_vec := Vector2.ZERO
var joy_draw: Control
var act_held := false
var run_on := false

func _style(c: Color, radius := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _label(text: String, size := 18, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	return l

func _button(text: String, size := 20, col := Color(0.15, 0.2, 0.25, 0.85)) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("normal", _style(col, 16))
	b.add_theme_stylebox_override("hover", _style(col.lightened(0.15), 16))
	b.add_theme_stylebox_override("pressed", _style(col.lightened(0.3), 16))
	b.add_theme_stylebox_override("disabled", _style(Color(0.2, 0.2, 0.2, 0.6), 16))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.focus_mode = Control.FOCUS_NONE
	return b

func setup(game):
	g = game
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- sol üst: çağ, barlar ---
	var tl := PanelContainer.new()
	tl.add_theme_stylebox_override("panel", _style(Color(0, 0, 0, 0.45)))
	tl.position = Vector2(12, 12)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tl)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	tl.add_child(vb)
	era_label = _label("Taş Çağı", 22)
	vb.add_child(era_label)
	level_label = _label("Seviye 1", 15, Color(0.85, 0.85, 0.85))
	vb.add_child(level_label)
	for b in [["can", "Can", Color(0.85, 0.2, 0.2)], ["st", "Enerji", Color(0.95, 0.8, 0.2)],
			["food", "Açlık", Color(0.85, 0.5, 0.2)], ["water", "Su", Color(0.25, 0.6, 0.95)],
			["xp", "Deneyim", Color(0.6, 0.4, 0.95)]]:
		var row := HBoxContainer.new()
		var l := _label(b[1], 14)
		l.custom_minimum_size.x = 64
		row.add_child(l)
		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(170, 14)
		pb.show_percentage = false
		pb.add_theme_stylebox_override("background", _style(Color(0.1, 0.1, 0.1, 0.7), 5))
		var fill := _style(b[2], 5)
		fill.content_margin_top = 0
		fill.content_margin_bottom = 0
		pb.add_theme_stylebox_override("fill", fill)
		row.add_child(pb)
		vb.add_child(row)
		bars[b[0]] = pb

	# --- üst orta: hedef ve ipucu ---
	var tc := VBoxContainer.new()
	tc.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tc.position = Vector2(-260, 10)
	tc.custom_minimum_size = Vector2(520, 0)
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tc)
	var gp := PanelContainer.new()
	gp.add_theme_stylebox_override("panel", _style(Color(0, 0, 0, 0.45)))
	gp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tc.add_child(gp)
	goal_label = RichTextLabel.new()
	goal_label.bbcode_enabled = true
	goal_label.fit_content = true
	goal_label.scroll_active = false
	goal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	goal_label.add_theme_font_size_override("normal_font_size", 16)
	goal_label.add_theme_font_size_override("bold_font_size", 17)
	gp.add_child(goal_label)
	tip_label = _label("", 15, Color(1.0, 0.95, 0.6))
	tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tc.add_child(tip_label)

	# --- sağ üst: saat ve küçük harita ---
	map_tex = ImageTexture.create_from_image(g.terrain.map_image(256))
	map_small = Control.new()
	map_small.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	map_small.position = Vector2(-182, 12)
	map_small.custom_minimum_size = Vector2(170, 170)
	map_small.size = Vector2(170, 170)
	map_small.draw.connect(_draw_map.bind(map_small, false))
	map_small.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			toggle_map())
	root.add_child(map_small)
	clock_label = _label("Gündüz", 16)
	clock_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	clock_label.position = Vector2(-182, 186)
	root.add_child(clock_label)
	for z in [["+", -0.15, -72], ["−", 0.15, -36]]:
		var zb := _button(z[0], 22)
		zb.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		zb.position = Vector2(z[2] - 2, 184)
		zb.custom_minimum_size = Vector2(34, 34)
		zb.size = Vector2(34, 34)
		var dz: float = z[1]
		zb.pressed.connect(func(): g.cam_zoom = clampf(g.cam_zoom + dz, 0.5, 2.0))
		root.add_child(zb)

	# --- hedef bilgisi ---
	target_label = _label("", 18)
	target_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	target_label.position = Vector2(-300, -190)
	target_label.custom_minimum_size = Vector2(600, 0)
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(target_label)

	toast_box = VBoxContainer.new()
	toast_box.set_anchors_preset(Control.PRESET_CENTER)
	toast_box.position = Vector2(-300, -40)
	toast_box.custom_minimum_size = Vector2(600, 0)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_box)

	banner = _label("", 44, Color(1, 0.9, 0.5))
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.position = Vector2(-400, -150)
	banner.custom_minimum_size = Vector2(800, 0)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.add_theme_constant_override("outline_size", 10)
	banner.modulate.a = 0.0
	root.add_child(banner)

	dead_label = _label("Bayıldın...\nKulübende (ya da kumsalda) uyanacaksın.", 34, Color(1, 0.5, 0.5))
	dead_label.set_anchors_preset(Control.PRESET_CENTER)
	dead_label.position = Vector2(-400, -60)
	dead_label.custom_minimum_size = Vector2(800, 0)
	dead_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dead_label.visible = false
	root.add_child(dead_label)

	# --- joystick ---
	joy_draw = Control.new()
	joy_draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	joy_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy_draw.draw.connect(_draw_joy)
	root.add_child(joy_draw)

	# --- sağ alt düğmeler ---
	act_btn = _button("Topla", 24, Color(0.2, 0.5, 0.25, 0.9))
	act_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	act_btn.position = Vector2(-200, -200)
	act_btn.custom_minimum_size = Vector2(170, 170)
	act_btn.size = Vector2(170, 170)
	act_btn.button_down.connect(func(): act_held = true)
	act_btn.button_up.connect(func(): act_held = false)
	root.add_child(act_btn)
	run_btn = _button("Koş", 18)
	run_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	run_btn.position = Vector2(-320, -110)
	run_btn.custom_minimum_size = Vector2(100, 80)
	run_btn.size = Vector2(100, 80)
	run_btn.toggle_mode = true
	run_btn.toggled.connect(func(on): run_on = on)
	root.add_child(run_btn)
	eat_btn = _button("Ye / İç", 18)
	eat_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	eat_btn.position = Vector2(-320, -210)
	eat_btn.custom_minimum_size = Vector2(100, 80)
	eat_btn.size = Vector2(100, 80)
	eat_btn.pressed.connect(func(): g.eat_best())
	root.add_child(eat_btn)
	craft_btn = _button("Üret\nÇanta", 18, Color(0.45, 0.3, 0.15, 0.9))
	craft_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	craft_btn.position = Vector2(-200, -300)
	craft_btn.custom_minimum_size = Vector2(170, 80)
	craft_btn.size = Vector2(170, 80)
	craft_btn.pressed.connect(toggle_craft)
	root.add_child(craft_btn)
	ride_btn = _button("İn", 18, Color(0.5, 0.25, 0.4, 0.9))
	ride_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ride_btn.position = Vector2(-320, -310)
	ride_btn.custom_minimum_size = Vector2(100, 80)
	ride_btn.size = Vector2(100, 80)
	ride_btn.pressed.connect(func(): g.dismount())
	ride_btn.visible = false
	root.add_child(ride_btn)

	_build_craft()
	_build_big_map()
	_build_menu()
	_build_end()

# ---------------- üretim / çanta ----------------
func _build_craft():
	craft_panel = Panel.new()
	craft_panel.add_theme_stylebox_override("panel", _style(Color(0.08, 0.09, 0.1, 0.94), 18))
	craft_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	craft_panel.offset_left = 40
	craft_panel.offset_right = -40
	craft_panel.offset_top = 30
	craft_panel.offset_bottom = -30
	craft_panel.visible = false
	root.add_child(craft_panel)
	var hb := HBoxContainer.new()
	hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 16
	hb.offset_right = -16
	hb.offset_top = 16
	hb.offset_bottom = -16
	hb.add_theme_constant_override("separation", 16)
	craft_panel.add_child(hb)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 330
	hb.add_child(left)
	left.add_child(_label("Çanta", 24, Color(1, 0.85, 0.5)))
	var isc := ScrollContainer.new()
	isc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	isc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(isc)
	inv_grid = GridContainer.new()
	inv_grid.columns = 2
	inv_grid.add_theme_constant_override("h_separation", 10)
	isc.add_child(inv_grid)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(right)
	var top := HBoxContainer.new()
	right.add_child(top)
	craft_title = _label("Üretim", 24, Color(1, 0.85, 0.5))
	craft_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(craft_title)
	var close := _button("Kapat ✕", 20, Color(0.5, 0.2, 0.2, 0.9))
	close.pressed.connect(toggle_craft)
	top.add_child(close)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	recipe_list = VBoxContainer.new()
	recipe_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_list.add_theme_constant_override("separation", 8)
	sc.add_child(recipe_list)

func toggle_craft():
	craft_panel.visible = not craft_panel.visible
	if craft_panel.visible:
		map_big.visible = false
		refresh_craft()

func refresh_craft():
	if not craft_panel.visible:
		return
	for c in inv_grid.get_children():
		c.queue_free()
	for c in recipe_list.get_children():
		c.queue_free()
	var info := [
		"Alet: " + D.TOOLS[g.tool],
		"Giysi: " + D.CLOTHES[g.cloth],
		"Tekne: " + D.BOATS[g.boat],
	]
	for t in info:
		var l := _label(t, 16, Color(0.7, 0.9, 1.0))
		inv_grid.add_child(l)
		inv_grid.add_child(Control.new())
	var keys: Array = g.inv.keys()
	keys.sort()
	var any := false
	for k in keys:
		if g.inv[k] <= 0:
			continue
		any = true
		var row := HBoxContainer.new()
		var sw := ColorRect.new()
		sw.color = D.ITEMS[k]["color"] if D.ITEMS.has(k) else Color.WHITE
		sw.custom_minimum_size = Vector2(16, 16)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(sw)
		row.add_child(_label(" " + D.item_name(k), 16))
		inv_grid.add_child(row)
		inv_grid.add_child(_label("x" + str(g.inv[k]), 16, Color(1, 0.9, 0.6)))
	if not any:
		inv_grid.add_child(_label("Çantan boş. Bir şeyler topla!", 15, Color(0.7, 0.7, 0.7)))
	craft_title.text = "Üretim — " + D.ERAS[g.era]["name"]
	for era_i in range(g.era, -1, -1):
		var head := _label("— " + D.ERAS[era_i]["name"] + " —", 18, D.ERAS[era_i]["color"])
		recipe_list.add_child(head)
		for r in D.RECIPES:
			if r["era"] != era_i:
				continue
			recipe_list.add_child(_recipe_row(r))
	if g.era + 1 < D.ERAS.size():
		recipe_list.add_child(_label("Sonraki çağ: " + D.ERAS[g.era + 1]["name"] + " (çağ hedefini kurunca açılır)", 15, Color(0.6, 0.6, 0.6)))

func _recipe_row(r: Dictionary) -> Control:
	var p := PanelContainer.new()
	var ok: bool = g.can_craft(r)
	var owned: bool = g.recipe_owned(r)
	var goal: bool = r["kind"] == "build" and D.ERAS[g.era]["goal"] == r["id"]
	var bg := Color(0.18, 0.2, 0.22, 0.95)
	if goal:
		bg = Color(0.3, 0.25, 0.1, 0.95)
	p.add_theme_stylebox_override("panel", _style(bg, 10))
	var hb := HBoxContainer.new()
	p.add_child(hb)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	var title := D.recipe_name(r)
	if goal:
		title = "★ " + title
	vb.add_child(_label(title, 19, Color(1, 0.9, 0.5) if goal else Color.WHITE))
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.fit_content = true
	rt.scroll_active = false
	rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rt.add_theme_font_size_override("normal_font_size", 15)
	var txt := ""
	for k in r["needs"]:
		var have: int = g.inv.get(k, 0)
		var need: int = r["needs"][k]
		var col := "#8f8" if have >= need else "#f88"
		txt += "[color=%s]%s %d/%d[/color]   " % [col, D.item_name(k), have, need]
	if r.has("station"):
		var near: bool = g.near_building(r["station"])
		txt += "\n[color=%s]Yakınında olmalı: %s[/color]" % ["#8f8" if near else "#fb6", D.building_name(r["station"])]
	txt += "\n[color=#bbb]" + r["desc"] + "[/color]"
	rt.text = txt
	vb.add_child(rt)
	var b := _button("Sahipsin" if owned else "Üret", 20, Color(0.2, 0.5, 0.25, 0.95))
	b.custom_minimum_size = Vector2(120, 60)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = owned or not ok
	b.pressed.connect(func():
		g.craft(r)
		refresh_craft())
	hb.add_child(b)
	return p

# ---------------- harita ----------------
func _build_big_map():
	map_big = Control.new()
	map_big.set_anchors_preset(Control.PRESET_CENTER)
	map_big.position = Vector2(-300, -300)
	map_big.custom_minimum_size = Vector2(600, 600)
	map_big.size = Vector2(600, 600)
	map_big.visible = false
	map_big.draw.connect(_draw_map.bind(map_big, true))
	map_big.gui_input.connect(func(e):
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			toggle_map())
	root.add_child(map_big)

func toggle_map():
	map_big.visible = not map_big.visible
	if map_big.visible:
		craft_panel.visible = false

func _w2m(p: Vector2, size: float) -> Vector2:
	return (p + Vector2(g.terrain.HALF, g.terrain.HALF)) / (g.terrain.HALF * 2.0) * size

func _draw_map(c: Control, big: bool):
	var sz := c.size.x
	c.draw_rect(Rect2(Vector2(-4, -4), Vector2(sz + 8, sz + 8)), Color(0, 0, 0, 0.6))
	c.draw_texture_rect(map_tex, Rect2(Vector2.ZERO, Vector2(sz, sz)), false)
	var font := ThemeDB.fallback_font
	if big:
		for isl in g.terrain.islands:
			var p := _w2m(isl["c"], sz)
			var t: String = isl["name"]
			var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			c.draw_string_outline(font, p + Vector2(-w * 0.5, -isl["r"] * sz / 380.0 - 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color.BLACK)
			c.draw_string(font, p + Vector2(-w * 0.5, -isl["r"] * sz / 380.0 - 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		c.draw_string(font, Vector2(10, sz - 10), "Kapatmak için dokun", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.7))
	for b in g.buildings:
		c.draw_rect(Rect2(_w2m(b["pos"], sz) - Vector2(3, 3), Vector2(6, 6)), Color(1, 0.8, 0.2))
	for a in g.animals:
		if a.tamed:
			c.draw_circle(_w2m(a.flat_pos(), sz), 3.0, Color(0.4, 1.0, 0.5))
	var pp: Vector2 = _w2m(g.player_flat(), sz)
	var ang: float = g.player.rotation.y
	var fwd := Vector2(sin(ang), cos(ang))
	var side := Vector2(fwd.y, -fwd.x)
	var s := 7.0 if big else 5.0
	c.draw_colored_polygon(PackedVector2Array([pp + fwd * s * 1.6, pp + side * s - fwd * s, pp - side * s - fwd * s]), Color(1, 0.2, 0.2))

# ---------------- menüler ----------------
func _build_menu():
	menu_panel = Panel.new()
	menu_panel.add_theme_stylebox_override("panel", _style(Color(0.02, 0.08, 0.12, 0.88), 0))
	menu_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(menu_panel)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.position = Vector2(-320, -250)
	vb.custom_minimum_size = Vector2(640, 500)
	vb.add_theme_constant_override("separation", 14)
	menu_panel.add_child(vb)
	var t := _label("ADA: Taştan Uzaya", 52, Color(1, 0.85, 0.45))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var st := _label("Issız bir adaya çıplak düştün. Taş topla, alet yap, yaratıkları evcilleştir,\nçağdan çağa ilerle ve bir gün roketle uzaya kaç!", 18, Color(0.85, 0.9, 0.95))
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(st)
	var eras := ""
	for i in D.ERAS.size():
		eras += D.ERAS[i]["name"] + ("  →  " if i < D.ERAS.size() - 1 else "")
	var el := _label(eras, 15, Color(0.7, 0.8, 0.7))
	el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(el)
	var cont := _button("Devam Et", 28, Color(0.2, 0.5, 0.25, 0.95))
	cont.custom_minimum_size = Vector2(0, 70)
	cont.name = "devam"
	cont.pressed.connect(func(): g.start_game(false))
	vb.add_child(cont)
	var nw := _button("Yeni Oyun", 28, Color(0.25, 0.35, 0.55, 0.95))
	nw.custom_minimum_size = Vector2(0, 70)
	nw.pressed.connect(func(): g.start_game(true))
	vb.add_child(nw)
	var keys := _label("Klavye: WASD yürü · Shift koş · E/Boşluk topla-vur · C üret · F ye · M harita · R in", 14, Color(0.6, 0.6, 0.6))
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(keys)

func show_menu(has_save: bool):
	menu_panel.visible = true
	var c: Button = menu_panel.find_child("devam", true, false)
	c.visible = has_save

func _build_end():
	end_panel = Panel.new()
	end_panel.add_theme_stylebox_override("panel", _style(Color(0.0, 0.0, 0.05, 0.85), 0))
	end_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_panel.visible = false
	root.add_child(end_panel)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.position = Vector2(-340, -200)
	vb.custom_minimum_size = Vector2(680, 400)
	vb.add_theme_constant_override("separation", 20)
	end_panel.add_child(vb)
	var t := _label("UZAYA ULAŞTIN!", 56, Color(0.8, 0.7, 1.0))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	end_label = _label("", 22)
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(end_label)
	var b := _button("Adaya Geri Dön", 26, Color(0.25, 0.35, 0.55, 0.95))
	b.custom_minimum_size = Vector2(0, 70)
	b.pressed.connect(func():
		end_panel.visible = false
		g.return_from_space())
	vb.add_child(b)

func show_end(text: String):
	end_label.text = text
	end_panel.visible = true

func show_banner(text: String):
	banner.text = text
	var tw := create_tween()
	banner.modulate.a = 0.0
	banner.scale = Vector2(0.7, 0.7)
	banner.pivot_offset = Vector2(400, 30)
	tw.tween_property(banner, "modulate:a", 1.0, 0.4)
	tw.parallel().tween_property(banner, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(3.0)
	tw.tween_property(banner, "modulate:a", 0.0, 0.8)

func toast(text: String, color := Color.WHITE):
	var l := _label(text, 19, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_box.add_child(l)
	while toast_box.get_child_count() > 4:
		toast_box.get_child(0).free()
	var tw := l.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	tw.tween_callback(l.queue_free)

# ---------------- joystick ----------------
func _input(e):
	if menu_panel.visible or end_panel.visible:
		return
	var vs := root.get_viewport_rect().size
	if e is InputEventScreenTouch:
		if e.pressed and joy_index == -1 and e.position.x < vs.x * 0.42 and e.position.y > vs.y * 0.4 and not craft_panel.visible and not map_big.visible:
			joy_index = e.index
			joy_center = e.position
			joy_vec = Vector2.ZERO
		elif not e.pressed and e.index == joy_index:
			joy_index = -1
			joy_vec = Vector2.ZERO
		joy_draw.queue_redraw()
	elif e is InputEventScreenDrag and e.index == joy_index:
		var d: Vector2 = e.position - joy_center
		if d.length() > 70.0:
			joy_center += d - d.normalized() * 70.0
			d = d.normalized() * 70.0
		joy_vec = d / 70.0
		joy_draw.queue_redraw()

func _draw_joy():
	if joy_index == -1:
		var vs := root.get_viewport_rect().size
		var c := Vector2(150, vs.y - 150)
		joy_draw.draw_circle(c, 70, Color(1, 1, 1, 0.08))
		joy_draw.draw_arc(c, 70, 0, TAU, 40, Color(1, 1, 1, 0.25), 2.0)
		joy_draw.draw_circle(c, 28, Color(1, 1, 1, 0.2))
		return
	joy_draw.draw_circle(joy_center, 70, Color(1, 1, 1, 0.12))
	joy_draw.draw_arc(joy_center, 70, 0, TAU, 40, Color(1, 1, 1, 0.35), 2.0)
	joy_draw.draw_circle(joy_center + joy_vec * 70.0, 30, Color(1, 1, 1, 0.45))

func set_controls(on: bool):
	for c in [act_btn, run_btn, eat_btn, craft_btn, target_label, joy_draw]:
		c.visible = on
	ride_btn.visible = false

# ---------------- her kare ----------------
func refresh(delta: float):
	bars["can"].max_value = g.maxhp
	bars["can"].value = g.hp
	bars["st"].max_value = g.maxst
	bars["st"].value = g.stamina
	bars["food"].value = g.food
	bars["water"].value = g.water
	bars["xp"].max_value = g.xp_need()
	bars["xp"].value = g.xp
	era_label.text = D.ERAS[g.era]["name"]
	era_label.add_theme_color_override("font_color", D.ERAS[g.era]["color"])
	level_label.text = "Seviye %d   ·   %s   ·   %s" % [g.level, D.TOOLS[g.tool], D.CLOTHES[g.cloth]]
	clock_label.text = g.clock_text()
	goal_label.text = g.goal_text()
	tip_label.text = g.tip_text()
	var t: Dictionary = g.target
	if t.is_empty():
		act_btn.text = "Vur"
		target_label.text = ""
	else:
		act_btn.text = t["verb"]
		target_label.text = t["label"]
		target_label.add_theme_color_override("font_color", Color(1, 0.6, 0.5) if t.get("locked", false) else Color.WHITE)
	ride_btn.visible = g.riding != null and not g.launching
	run_btn.set_pressed_no_signal(run_on)
	if Engine.get_frames_drawn() % 6 == 0:
		map_small.queue_redraw()
		if map_big.visible:
			map_big.queue_redraw()
