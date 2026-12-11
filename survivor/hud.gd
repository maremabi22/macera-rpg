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
var weapon_btn: Button
var fly_btn: Button
var pets_btn: Button
var pets_panel: Panel
var pets_list: VBoxContainer
var pets_tab := "dostlar"
var trade_panel: Panel
var trade_list: VBoxContainer
var trade_title: Label
var trade_npc = null
var region_label: Label
var fps_label: Label
var gm: GMKonsol
var gm_btn: Button
var report_panel: PanelContainer
var report_label: Label
var banner: Label
var dead_label: Label

var joy_index := -1
var joy_center := Vector2.ZERO
var joy_vec := Vector2.ZERO
var joy_draw: Control
var act_held := false
# çoklu dokunma: ikinci parmakla basılan düğmeler
var touch_btns: Array = []
var touch_map := {}
# sol dost düğmeleri
var pet_box: Control
var pet_name_l: Label
var pet_follow_b: Button
var pet_ride_b: Button
var pet_free_b: Button
var pet_cur = null
var free_confirm_t := 0.0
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
	target_label.position = Vector2(-300, -240)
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

	# --- sol dost düğmeleri (joystick'in üstünde) ---
	pet_box = Control.new()
	pet_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pet_box.position = Vector2(16, -330)
	pet_box.size = Vector2(300, 96)
	pet_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pet_box.visible = false
	root.add_child(pet_box)
	pet_name_l = Label.new()
	pet_name_l.position = Vector2(4, 0)
	pet_name_l.add_theme_font_size_override("font_size", 15)
	pet_name_l.add_theme_color_override("font_outline_color", Color.BLACK)
	pet_name_l.add_theme_constant_override("outline_size", 5)
	pet_box.add_child(pet_name_l)
	pet_follow_b = _button("Bekle", 15, Color(0.2, 0.4, 0.3, 0.9))
	pet_ride_b = _button("Bin", 15, Color(0.45, 0.3, 0.15, 0.9))
	pet_free_b = _button("Serbest\nBırak", 13, Color(0.5, 0.2, 0.2, 0.9))
	var px := 0
	for b in [pet_follow_b, pet_ride_b, pet_free_b]:
		b.position = Vector2(px, 26)
		b.custom_minimum_size = Vector2(90, 64)
		b.size = Vector2(90, 64)
		pet_box.add_child(b)
		px += 98
	pet_follow_b.pressed.connect(func():
		if pet_cur != null and is_instance_valid(pet_cur):
			g.pet_toggle(pet_cur))
	pet_ride_b.pressed.connect(func():
		if pet_cur != null and is_instance_valid(pet_cur):
			g.pet_ride(pet_cur))
	pet_free_b.pressed.connect(func():
		if pet_cur == null or not is_instance_valid(pet_cur):
			return
		if free_confirm_t > 0.0:
			free_confirm_t = 0.0
			g.pet_release(pet_cur)
		else:
			free_confirm_t = 3.0
			pet_free_b.text = "Emin\nmisin?")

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

	weapon_btn = _button("Silah", 14, Color(0.45, 0.2, 0.2, 0.9))
	weapon_btn.clip_text = true
	weapon_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	weapon_btn.position = Vector2(-440, -110)
	weapon_btn.custom_minimum_size = Vector2(110, 80)
	weapon_btn.size = Vector2(110, 80)
	weapon_btn.pressed.connect(func(): g.cycle_weapon())
	root.add_child(weapon_btn)
	fly_btn = _button("Uç", 18, Color(0.2, 0.35, 0.55, 0.9))
	fly_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	fly_btn.position = Vector2(-440, -210)
	fly_btn.custom_minimum_size = Vector2(110, 80)
	fly_btn.size = Vector2(110, 80)
	fly_btn.pressed.connect(func(): g.toggle_fly())
	fly_btn.visible = false
	root.add_child(fly_btn)
	pets_btn = _button("Dostlar", 18, Color(0.2, 0.45, 0.35, 0.9))
	pets_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pets_btn.position = Vector2(-182, 222)
	pets_btn.custom_minimum_size = Vector2(170, 50)
	pets_btn.size = Vector2(170, 50)
	pets_btn.pressed.connect(toggle_pets)
	root.add_child(pets_btn)
	region_label = _label("", 15, Color(0.8, 0.95, 0.8))
	region_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	region_label.position = Vector2(-182, 278)
	region_label.custom_minimum_size = Vector2(170, 0)
	region_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	region_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(region_label)
	fps_label = _label("", 13, Color(0.8, 0.8, 0.8))
	fps_label.position = Vector2(14, 196)
	root.add_child(fps_label)
	gm_btn = _button("GM", 15, Color(0.35, 0.2, 0.55, 0.9))
	gm_btn.position = Vector2(80, 194)
	gm_btn.custom_minimum_size = Vector2(56, 34)
	gm_btn.pressed.connect(open_gm)
	root.add_child(gm_btn)
	touch_btns = [act_btn, run_btn, eat_btn, craft_btn, ride_btn, weapon_btn, fly_btn, pets_btn, gm_btn, pet_follow_b, pet_ride_b, pet_free_b]

	_build_craft()
	_build_big_map()
	_build_pets()
	_build_trade()
	_build_menu()
	_build_report()
	gm = GMKonsol.new()
	gm.g = g
	gm.hud = self
	gm.visible = false
	root.add_child(gm)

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
	var isc := _scroll()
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
	var dr := _button("Donma Raporu", 16, Color(0.4, 0.15, 0.15, 0.9))
	dr.pressed.connect(func(): show_report(""))
	top.add_child(dr)
	var close := _button("Kapat ✕", 20, Color(0.5, 0.2, 0.2, 0.9))
	close.pressed.connect(toggle_craft)
	top.add_child(close)
	var sc := _scroll()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	recipe_list = VBoxContainer.new()
	recipe_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_list.add_theme_constant_override("separation", 8)
	sc.add_child(recipe_list)

# Telefonda parmakla kaydırılabilen liste: kalın kaydırma çubuğu + sürükleme eşiği.
func _scroll() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.scroll_deadzone = 8
	var vs := sc.get_v_scroll_bar()
	vs.custom_minimum_size.x = 26
	var grab := _style(Color(0.7, 0.6, 0.4, 0.8), 8)
	vs.add_theme_stylebox_override("grabber", grab)
	vs.add_theme_stylebox_override("grabber_highlight", grab)
	vs.add_theme_stylebox_override("grabber_pressed", grab)
	vs.add_theme_stylebox_override("scroll", _style(Color(0.2, 0.2, 0.2, 0.6), 8))
	return sc

# Liste içindeki satırlar dokunuşu yutmasın: sürükleme kaydırma alanına ulaşsın, düğmeler yine çalışsın.
func _pass_touch(n: Node):
	for c in n.get_children():
		if c is Control and not (c is ScrollBar):
			if (c as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
				(c as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		_pass_touch(c)

func toggle_craft():
	var on := not craft_panel.visible
	close_panels()
	craft_panel.visible = on
	if on:
		refresh_craft()

func open_gm():
	close_panels()
	gm.open()
	gm.move_to_front()

func any_panel_open() -> bool:
	return gm.visible or craft_panel.visible or map_big.visible or pets_panel.visible or trade_panel.visible or menu_panel.visible

func close_panels():
	craft_panel.visible = false
	map_big.visible = false
	pets_panel.visible = false
	trade_panel.visible = false

func _make_panel(title: String) -> Array:
	var pn := Panel.new()
	pn.add_theme_stylebox_override("panel", _style(Color(0.08, 0.09, 0.1, 0.94), 18))
	pn.set_anchors_preset(Control.PRESET_FULL_RECT)
	pn.offset_left = 80
	pn.offset_right = -80
	pn.offset_top = 30
	pn.offset_bottom = -30
	pn.visible = false
	root.add_child(pn)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 16
	vb.offset_right = -16
	vb.offset_top = 14
	vb.offset_bottom = -14
	vb.add_theme_constant_override("separation", 8)
	pn.add_child(vb)
	var top := HBoxContainer.new()
	vb.add_child(top)
	var tl := _label(title, 24, Color(1, 0.85, 0.5))
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tl)
	var sc := _scroll()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	sc.add_child(list)
	return [pn, top, tl, list]

# ---------------- dostlar (evcil yaratıklar) ve ansiklopedi ----------------
func _build_pets():
	var r := _make_panel("Dostlar")
	pets_panel = r[0]
	pets_list = r[3]
	var top: HBoxContainer = r[1]
	for t in [["dostlar", "Dostlarım"], ["ansiklopedi", "Ansiklopedi"]]:
		var b := _button(t[1], 18, Color(0.2, 0.35, 0.3, 0.95))
		var id: String = t[0]
		b.pressed.connect(func():
			pets_tab = id
			refresh_pets())
		top.add_child(b)
	var close := _button("Kapat ✕", 20, Color(0.5, 0.2, 0.2, 0.9))
	close.pressed.connect(toggle_pets)
	top.add_child(close)

func toggle_pets():
	var on := not pets_panel.visible
	close_panels()
	pets_panel.visible = on
	if on:
		refresh_pets()

func refresh_pets():
	_refresh_pets_inner()
	_pass_touch(pets_list)

func _refresh_pets_inner():
	for c in pets_list.get_children():
		c.queue_free()
	if pets_tab == "ansiklopedi":
		_refresh_dex()
		return
	var ps: Array = g.pets()
	if ps.is_empty():
		pets_list.add_child(_label("Henüz evcil dostun yok.\nNasıl evcilleştirilir: Dodo ve Yaban Domuzu gibi uysal yaratıkları elinde yemle besle.\nDiğerlerini sopa, sapan ya da narkotik okla bayılt (mor bar), sonra sevdiği yemle besle.\nYem tarifleri Kamp Ateşi'nde: Otçul Yemi, Etçil Yemi; Ergitme Ocağı'nda Dev Yemi.", 17, Color(0.85, 0.85, 0.85)))
		return
	var allrow := HBoxContainer.new()
	for t in [["Hepsi takip etsin", "takip"], ["Hepsi beklesin", "bekle"]]:
		var b := _button(t[0], 17, Color(0.25, 0.35, 0.45, 0.95))
		var m: String = t[1]
		b.pressed.connect(func():
			g.pets_all(m)
			refresh_pets())
		allrow.add_child(b)
	pets_list.add_child(allrow)
	for a in ps:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", _style(Color(0.16, 0.2, 0.18, 0.95), 10))
		var hb := HBoxContainer.new()
		p.add_child(hb)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)
		var title := "%s — %s Sv.%d" % [a.pet_name, a.info["name"], a.lvl]
		vb.add_child(_label(title, 19, Color(0.7, 1.0, 0.7)))
		var extra := []
		if a.can_ride():
			extra.append("binilebilir")
		if a.is_flyer():
			extra.append("uçar")
		if a.is_sea():
			extra.append("yüzer")
		if a.info.has("gather"):
			var gl := []
			for k in a.info["gather"]:
				gl.append(D.RES[k]["name"] if D.RES.has(k) else k)
			extra.append("toplar: " + ", ".join(gl))
		var d: float = a.flat_pos().distance_to(g.player_flat())
		vb.add_child(_label("Can %d/%d · Hasar %d · %s · %dm uzakta%s" % [int(a.hp), int(a.maxhp), int(a.dmg),
			"Takip ediyor" if a.mode == "takip" else "Bekliyor", int(d), ("  (" + ", ".join(extra) + ")") if extra.size() > 0 else ""], 15, Color(0.85, 0.85, 0.85)))
		var mb := _button("Beklesin" if a.mode == "takip" else "Takip etsin", 16, Color(0.25, 0.35, 0.45, 0.95))
		mb.pressed.connect(func():
			g.pet_toggle(a)
			refresh_pets())
		hb.add_child(mb)
		var rb := _button("Serbest bırak", 16, Color(0.5, 0.2, 0.2, 0.95))
		rb.pressed.connect(func():
			g.pet_release(a)
			refresh_pets())
		hb.add_child(rb)
		pets_list.add_child(p)

func _refresh_dex():
	var seen := 0
	for k in D.ANIMALS:
		if g.seen.has(k):
			seen += 1
	pets_list.add_child(_label("Keşfedilen türler: %d/%d · Evcilleştirilen türler: %d" % [seen, D.ANIMALS.size(), g.tamed_kinds.size()], 18, Color(0.7, 0.9, 1.0)))
	for k in D.ANIMALS:
		var info: Dictionary = D.ANIMALS[k]
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", _style(Color(0.16, 0.18, 0.22, 0.95), 10))
		var vb := VBoxContainer.new()
		p.add_child(vb)
		if not g.seen.has(k):
			vb.add_child(_label("??? — henüz görmedin", 17, Color(0.5, 0.5, 0.5)))
			pets_list.add_child(p)
			continue
		var t: String = info["name"]
		if g.tamed_kinds.has(k):
			t += "  ✔ evcilleştirdin (%d)" % g.tamed_kinds[k]
		vb.add_child(_label(t, 18, Color(1, 0.9, 0.6)))
		var mood: String = {"kac": "Ürkek: kaçar", "sakin": "Sakin: vurulunca saldırır", "vahsi": "Vahşi: görünce saldırır"}[info["mood"]]
		var lines := [mood]
		if info.has("tame"):
			var fl := []
			for f in D.foods_for(k):
				fl.append(D.item_name(f))
			lines.append(("Elden beslenir" if info.get("passive", false) else "Bayılt ve besle") + " · Yem: " + ", ".join(fl))
		else:
			lines.append("Evcilleştirilemez")
		var ab := []
		if info.get("ride", false):
			ab.append("binilebilir")
		if info.get("fly", false):
			ab.append("uçar")
		if info.get("sea", false):
			ab.append("denizde yüzer")
		if info.has("gather"):
			ab.append("kaynak toplar")
		if ab.size() > 0:
			lines.append("Özellik: " + ", ".join(ab))
		var dl := []
		for d in info["drops"]:
			dl.append(D.item_name(d))
		lines.append("Ganimet: " + ", ".join(dl))
		var l := _label("\n".join(lines), 15, Color(0.85, 0.85, 0.85))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(l)
		pets_list.add_child(p)

# ---------------- takas ----------------
func _build_trade():
	var r := _make_panel("Takas")
	trade_panel = r[0]
	trade_title = r[2]
	trade_list = r[3]
	var close := _button("Kapat ✕", 20, Color(0.5, 0.2, 0.2, 0.9))
	close.pressed.connect(close_panels)
	r[1].add_child(close)

func open_trade(npc):
	close_panels()
	trade_npc = npc
	trade_panel.visible = true
	refresh_trade()

func refresh_trade():
	_refresh_trade_inner()
	_pass_touch(trade_list)

func _refresh_trade_inner():
	for c in trade_list.get_children():
		c.queue_free()
	var d: Dictionary = trade_npc["data"]
	trade_title.text = d["name"]
	var hello := _label("“" + d["hello"] + "”", 17, Color(0.9, 0.9, 0.75))
	hello.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	trade_list.add_child(hello)
	for o in d["offers"]:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", _style(Color(0.2, 0.18, 0.14, 0.95), 10))
		var hb := HBoxContainer.new()
		p.add_child(hb)
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.fit_content = true
		rt.scroll_active = false
		rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rt.add_theme_font_size_override("normal_font_size", 17)
		var locked: bool = o["era"] > g.era
		var txt := "Ver: "
		for k in o["give"]:
			var have: int = g.inv.get(k, 0)
			txt += "[color=%s]%s %d/%d[/color]  " % ["#8f8" if have >= o["give"][k] else "#f88", D.item_name(k), have, o["give"][k]]
		txt += "   →   Al: [color=#ffd060]"
		for k in o["get"]:
			txt += "%s x%d  " % [D.item_name(k), o["get"][k]]
		txt += "[/color]"
		if locked:
			txt += "\n[color=#999]%s gelince açılır[/color]" % D.ERAS[o["era"]]["name"]
		rt.text = txt
		hb.add_child(rt)
		var b := _button("Takas", 18, Color(0.55, 0.4, 0.15, 0.95))
		b.custom_minimum_size = Vector2(110, 50)
		b.disabled = locked or not g.can_trade(o)
		b.pressed.connect(func():
			g.trade(o)
			refresh_trade())
		hb.add_child(b)
		trade_list.add_child(p)

func refresh_craft():
	if not craft_panel.visible:
		return
	_refresh_craft_inner()
	_pass_touch(inv_grid)
	_pass_touch(recipe_list)

func _refresh_craft_inner():
	for c in inv_grid.get_children():
		c.queue_free()
	for c in recipe_list.get_children():
		c.queue_free()
	var info := [
		"Alet: " + D.TOOLS[g.tool],
		"Giysi: " + D.CLOTHES[g.cloth],
		"Tekne: " + D.BOATS[g.boat],
		"Silah: " + D.WEAPONS[g.weapon]["name"],
		"Seviye: %d" % g.level,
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
		inv_grid.add_child(Control.new())
	# statlar
	inv_grid.add_child(_label("Statlar (puan: %d)" % g.stat_pts, 19, Color(0.8, 0.6, 1.0)))
	inv_grid.add_child(Control.new())
	for sid in D.STATS:
		var st: Dictionary = D.STATS[sid]
		var l := _label("%s: %d" % [st["name"], g.stats[sid]], 16)
		l.tooltip_text = st["desc"]
		inv_grid.add_child(l)
		var pb := _button("+", 18, Color(0.4, 0.25, 0.55, 0.95))
		pb.custom_minimum_size = Vector2(44, 34)
		pb.disabled = g.stat_pts <= 0
		var sid2: String = sid
		pb.pressed.connect(func(): g.add_stat(sid2))
		inv_grid.add_child(pb)
	var sd := _label("Can %d · Enerji %d · Hasar x%.2f" % [int(g.maxhp), int(g.maxst), g.dmg_mult()], 14, Color(0.75, 0.75, 0.75))
	inv_grid.add_child(sd)
	inv_grid.add_child(Control.new())
	# alet rehberi
	inv_grid.add_child(_label("Alet Rehberi", 19, Color(0.7, 0.9, 1.0)))
	inv_grid.add_child(Control.new())
	for i in D.TOOLS.size():
		var have: bool = g.tool >= i
		var tl := _label(("✔ " if have else "✖ ") + D.TOOLS[i], 15, Color(0.6, 1.0, 0.6) if have else Color(0.75, 0.75, 0.75))
		inv_grid.add_child(tl)
		var gl := _label(D.TOOL_GUIDE[i], 13, Color(0.8, 0.8, 0.7))
		gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		gl.custom_minimum_size.x = 150
		inv_grid.add_child(gl)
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
	else:
		recipe_list.add_child(_label("En ileri çağdasın. Macera bitmez: alfaları avla, tüm türleri evcilleştir!", 15, Color(0.7, 0.7, 1.0)))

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
	var on := not map_big.visible
	close_panels()
	map_big.visible = on

func _w2m(p: Vector2, size: float) -> Vector2:
	return (p + Vector2(g.terrain.HALF, g.terrain.HALF)) / (g.terrain.HALF * 2.0) * size

func _draw_map(c: Control, big: bool):
	var sz := c.size.x
	c.draw_rect(Rect2(Vector2(-4, -4), Vector2(sz + 8, sz + 8)), Color(0, 0, 0, 0.6))
	c.draw_texture_rect(map_tex, Rect2(Vector2.ZERO, Vector2(sz, sz)), false)
	var font := ThemeDB.fallback_font
	var scale: float = sz / (g.terrain.HALF * 2.0)
	if big:
		var names := []
		for isl in g.terrain.islands:
			names.append([isl["name"], isl["c"] - Vector2(0, isl["r"] + 6.0), Color.WHITE, 15])
		for rg in g.terrain.regions:
			names.append([rg["name"], rg["c"], Color(1, 0.95, 0.75), 13])
		for n in g.npcs:
			c.draw_circle(_w2m(n["pos"], sz), 5.0, Color(1, 0.8, 0.2))
			c.draw_arc(_w2m(n["pos"], sz), 5.0, 0, TAU, 12, Color.BLACK, 1.5)
			names.append([n["data"]["name"].split(" ")[-1], n["pos"] + Vector2(0, 9), Color(1, 0.85, 0.3), 12])
		for nm in names:
			var p := _w2m(nm[1], sz)
			var t: String = nm[0]
			var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, nm[3]).x
			c.draw_string_outline(font, p + Vector2(-w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, nm[3], 4, Color.BLACK)
			c.draw_string(font, p + Vector2(-w * 0.5, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, nm[3], nm[2])
		c.draw_string(font, Vector2(10, sz - 10), "Kapatmak için dokun · Sarı: tüccar · Yeşil: dostların", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 1, 1, 0.7))
	else:
		for n in g.npcs:
			c.draw_circle(_w2m(n["pos"], sz), 2.5, Color(1, 0.8, 0.2))
	for b in g.buildings:
		if b.get("npc", false):
			continue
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
	var st := _label("Issız bir adaya çıplak düştün. Taş topla, alet yap, yaratıkları evcilleştir,\nçağdan çağa ilerle ve adayı ileri teknolojiyle fethet. Macera hiç bitmez!", 18, Color(0.85, 0.9, 0.95))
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
	var qb := _button("Grafik Kalitesi: " + ["Düşük", "Orta", "Yüksek"][g.quality], 20, Color(0.3, 0.3, 0.35, 0.95))
	qb.custom_minimum_size = Vector2(0, 50)
	qb.pressed.connect(func(): g.set_quality((g.quality + 1) % 3))
	vb.add_child(qb)
	var rb := _button("Donma Raporu (/donma)", 18, Color(0.45, 0.15, 0.15, 0.95))
	rb.custom_minimum_size = Vector2(0, 44)
	rb.pressed.connect(func(): show_report(""))
	vb.add_child(rb)
	var keys := _label("Klavye: WASD yürü · Shift koş · E/Boşluk eylem · C üret · F ye · M harita · R in · Q silah · J uç · P dostlar", 14, Color(0.6, 0.6, 0.6))
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(keys)

func show_menu(has_save: bool):
	menu_panel.visible = true
	var c: Button = menu_panel.find_child("devam", true, false)
	c.visible = has_save
	var rep := KaraKutu.take_new_report()
	if rep != "":
		show_report("⚠ Oyun son açılışta dondu! Bu ekranın görüntüsünü alıp gönder:\n\n" + rep)

# ---------------- donma raporu ----------------
func _build_report():
	report_panel = PanelContainer.new()
	var st := _style(Color(0.22, 0.04, 0.04, 0.96), 14)
	st.set_content_margin_all(16)
	report_panel.add_theme_stylebox_override("panel", st)
	report_panel.set_anchors_preset(Control.PRESET_CENTER)
	report_panel.position = Vector2(-380, -250)
	report_panel.custom_minimum_size = Vector2(760, 0)
	report_panel.visible = false
	root.add_child(report_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	report_panel.add_child(vb)
	report_label = _label("", 16, Color(1, 0.85, 0.85))
	report_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	report_label.custom_minimum_size.x = 720
	vb.add_child(report_label)
	var close := _button("Kapat", 20, Color(0.5, 0.2, 0.2, 0.95))
	close.custom_minimum_size = Vector2(0, 50)
	close.pressed.connect(func(): report_panel.visible = false)
	vb.add_child(close)

func show_report(text: String):
	if text == "":
		var r := KaraKutu.last_report()
		text = ("Son donma kaydı (ekran görüntüsünü gönder):\n\n" + r) if r != "" else "Donma kaydı yok. Oyun hiç 4 saniyeden uzun donmadı."
	report_label.text = text.strip_edges()
	report_panel.visible = true
	report_panel.move_to_front()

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
	if menu_panel.visible:
		return
	var vs := root.get_viewport_rect().size
	if e is InputEventScreenTouch:
		if not any_panel_open() and _multi_touch(e):
			root.get_viewport().set_input_as_handled()
			return
		if e.pressed and joy_index == -1 and e.position.x < vs.x * 0.42 and e.position.y > vs.y * 0.4 and not any_panel_open() \
				and _touch_btn_at(e.position) == null:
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

func _refresh_pet_bar(delta: float):
	if free_confirm_t > 0.0:
		free_confirm_t -= delta
		if free_confirm_t <= 0.0:
			pet_free_b.text = "Serbest\nBırak"
	if Engine.get_frames_drawn() % 6 != 0:
		return
	var a = null if (g.player_dead or any_panel_open() or not act_btn.visible) else g.nearest_pet()
	if a != pet_cur:
		pet_cur = a
		free_confirm_t = 0.0
		pet_free_b.text = "Serbest\nBırak"
	pet_box.visible = a != null
	if a == null:
		return
	pet_name_l.text = "%s (%s Sv.%d)" % [a.pet_name, a.info["name"], a.lvl]
	pet_follow_b.text = "Bekle" if a.mode == "takip" else "Takip\nEt"
	pet_ride_b.visible = a.can_ride() and g.riding == null and not g.flying
	pet_free_b.position.x = 196 if pet_ride_b.visible else 98

# ikinci, üçüncü parmak: Godot yalnız ilk parmağı fareye çevirir,
# diğerlerini burada elle düğmelere iletiyoruz (yürürken ye/ateş et).
func _touch_btn_at(pos: Vector2) -> Button:
	for b in touch_btns:
		if b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(pos):
			return b
	return null

func _multi_touch(e: InputEventScreenTouch) -> bool:
	if e.pressed:
		if e.index == 0:
			return false
		var b := _touch_btn_at(e.position)
		if b == null:
			return false
		touch_map[e.index] = b
		b.button_down.emit()
		if b == act_btn:
			act_held = true
		return true
	if not touch_map.has(e.index):
		return false
	var b: Button = touch_map[e.index]
	touch_map.erase(e.index)
	if b == act_btn:
		act_held = false
	b.button_up.emit()
	if b.toggle_mode:
		b.button_pressed = not b.button_pressed
	elif b.get_global_rect().grow(30).has_point(e.position):
		b.pressed.emit()
	return true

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
	era_label.text = D.ERAS[g.era]["name"] + ("   (+%d stat puanı!)" % g.stat_pts if g.stat_pts > 0 else "")
	era_label.add_theme_color_override("font_color", D.ERAS[g.era]["color"])
	level_label.text = "Seviye %d   ·   %s   ·   %s" % [g.level, D.TOOLS[g.tool], D.CLOTHES[g.cloth]]
	if Engine.get_frames_drawn() % 10 == 0:
		clock_label.text = g.clock_text()
		var gt: String = g.goal_text()
		if goal_label.text != gt:
			goal_label.text = gt
		var tt: String = g.tip_text()
		if tip_label.text != tt:
			tip_label.text = tt
	var t: Dictionary = g.target
	if t.is_empty():
		act_btn.text = "Vur"
		target_label.text = ""
	else:
		act_btn.text = t["verb"]
		target_label.text = t["label"]
		target_label.add_theme_color_override("font_color", Color(1, 0.6, 0.5) if t.get("locked", false) else Color.WHITE)
	ride_btn.visible = g.riding != null
	_refresh_pet_bar(delta)
	fly_btn.visible = (g.jetpak or g.gm_fly) and g.riding == null
	fly_btn.text = "İn" if g.flying else "Uç"
	var w: Dictionary = D.WEAPONS[g.weapon]
	var wt: String = w["name"]
	if w.has("ammo"):
		wt += "\n%s: %d" % [D.item_name(w["ammo"]), g.inv.get(w["ammo"], 0)]
	weapon_btn.text = wt
	weapon_btn.visible = g.weapons.size() > 1
	if Engine.get_frames_drawn() % 15 == 0:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()
	region_label.text = g.terrain.region_name(g.player.position.x, g.player.position.z)
	if pets_panel.visible and Engine.get_frames_drawn() % 30 == 0:
		refresh_pets()
	run_btn.set_pressed_no_signal(run_on)
	if Engine.get_frames_drawn() % 20 == 0:
		map_small.queue_redraw()
		if map_big.visible:
			map_big.queue_redraw()
