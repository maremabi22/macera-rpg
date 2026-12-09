extends Control
class_name BagUI
## Çanta ekranı: dönen karakter görüntüsü, giyilen eşyalar, güç bilgileri ve çanta kutucukları.

var game
var hero: Hero
var preview: Hero
var vp: SubViewport
var equip_slots := {}
var bag_slots: Array = []
var stats_lbl: RichTextLabel
var free_lbl: Label
var attr_lbls := {}
var attr_btns := {}
var bag_title: Label
var name_lbl: Label
var detail: Control
var d_name: Label
var d_sub: Label
var d_body: RichTextLabel
var d_equip: Button
var d_drop: Button
var sel_bag := -1
var sel_slot := ""
var drop_armed := false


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
	panel.add_theme_stylebox_override("panel", _sb(Color(0.08, 0.1, 0.15, 0.97), 22))
	cc.add_child(panel)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 26)
	panel.add_child(hb)

	# sol: karakter ve giyilen eşyalar
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	hb.add_child(left)
	name_lbl = _lbl("", 24, Color("#ffd23f"))
	left.add_child(name_lbl)
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = Vector2(300, 290)
	left.add_child(svc)
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	svc.add_child(vp)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9fb3d1")
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 35.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.3, 4.0), Vector3(0, 1.0, 0))
	cam.current = true
	var eg := GridContainer.new()
	eg.columns = 4
	eg.add_theme_constant_override("h_separation", 8)
	eg.add_theme_constant_override("v_separation", 8)
	left.add_child(eg)
	for s in Items.SLOTS:
		var b := ItemSlot.new(68.0)
		b.hint = s
		b.slot_key = s
		b.is_equip = true
		b.tapped.connect(_on_tap)
		eg.add_child(b)
		equip_slots[s] = b

	# orta: statlar (puan dağıtma) ve güç bilgileri
	var mid := VBoxContainer.new()
	mid.custom_minimum_size = Vector2(250, 0)
	mid.add_theme_constant_override("separation", 6)
	hb.add_child(mid)
	mid.add_child(_lbl("Statlar", 26, Color.WHITE))
	free_lbl = _lbl("", 18, Color("#ffd23f"))
	mid.add_child(free_lbl)
	for a in Classes.ATTRS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		mid.add_child(row)
		var l := _lbl("", 19, Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.tooltip_text = Classes.ATTR_INFO[a]
		row.add_child(l)
		attr_lbls[a] = l
		var b: Button = game._btn("+", Color("#4cc26b"))
		b.custom_minimum_size = Vector2(50, 46)
		b.pressed.connect(_add_point.bind(a))
		row.add_child(b)
		attr_btns[a] = b
	var sep := HSeparator.new()
	sep.add_theme_constant_override("separation", 10)
	mid.add_child(sep)
	stats_lbl = RichTextLabel.new()
	stats_lbl.bbcode_enabled = true
	stats_lbl.fit_content = true
	stats_lbl.scroll_active = false
	stats_lbl.custom_minimum_size = Vector2(250, 0)
	stats_lbl.add_theme_font_size_override("normal_font_size", 17)
	stats_lbl.add_theme_font_size_override("bold_font_size", 17)
	stats_lbl.add_theme_constant_override("line_separation", 3)
	mid.add_child(stats_lbl)

	# sağ: çanta
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	hb.add_child(right)
	var head := HBoxContainer.new()
	right.add_child(head)
	bag_title = _lbl("Çanta", 26, Color.WHITE)
	bag_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.add_child(bag_title)
	var close: Button = game._btn("Kapat", Color("#3a4152"))
	close.custom_minimum_size = Vector2(120, 52)
	close.pressed.connect(func(): game.close_bag())
	head.add_child(close)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	right.add_child(grid)
	for i in Hero.BAG_SIZE:
		var b := ItemSlot.new(76.0)
		b.idx = i
		b.tapped.connect(_on_tap)
		grid.add_child(b)
		bag_slots.append(b)
	right.add_child(_lbl("Bilgisini görmek için bir eşyaya dokun", 15, Color(1, 1, 1, 0.6)))
	_build_detail()


func _build_detail() -> void:
	detail = Control.new()
	detail.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(detail)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	detail.add_child(cc)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _sb(Color(0.1, 0.12, 0.18, 1.0), 26))
	panel.custom_minimum_size = Vector2(460, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	d_name = _lbl("", 32, Color.WHITE)
	vb.add_child(d_name)
	d_sub = _lbl("", 18, Color(1, 1, 1, 0.7))
	vb.add_child(d_sub)
	d_body = RichTextLabel.new()
	d_body.bbcode_enabled = true
	d_body.fit_content = true
	d_body.scroll_active = false
	d_body.custom_minimum_size = Vector2(400, 0)
	d_body.add_theme_font_size_override("normal_font_size", 21)
	d_body.add_theme_font_size_override("bold_font_size", 21)
	d_body.add_theme_constant_override("line_separation", 6)
	vb.add_child(d_body)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	d_equip = game._btn("Giy", Color("#4cc26b"))
	d_drop = game._btn("At", Color("#c0392b"))
	var back: Button = game._btn("Geri", Color("#3a4152"))
	for b in [d_equip, d_drop, back]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(b)
	d_equip.pressed.connect(_do_equip)
	d_drop.pressed.connect(_do_drop)
	back.pressed.connect(func(): detail.hide())
	detail.hide()


func open() -> void:
	hero = game.hero
	if preview == null or preview.gender != hero.gender or preview.cls != hero.cls or preview.path != hero.path:
		if preview != null:
			preview.queue_free()
		preview = Hero.new()
		preview.path = hero.path
		preview.setup(hero.gender, "", hero.cls)
		vp.add_child(preview)
	detail.hide()
	refresh()
	show()


func refresh() -> void:
	ItemSlot.hero_level = 999 if hero.gm else hero.level
	name_lbl.text = "%s  ·  %s  ·  Sv. %d" % [hero.hero_name, hero.cdata()["name"], hero.level]
	var fp := hero.free_points()
	free_lbl.text = "Dağıtılacak puan: %d" % fp if fp > 0 else "Her seviyede +%d puan" % Classes.POINTS_PER_LEVEL
	free_lbl.add_theme_color_override("font_color", Color("#ffd23f") if fp > 0 else Color(1, 1, 1, 0.55))
	var main_a: String = hero.cdata()["main"]
	for a in Classes.ATTRS:
		attr_lbls[a].text = "%s%s  %d" % [Classes.ATTR_NAMES[a], " ★" if a == main_a else "", hero.attr(a)]
		attr_btns[a].visible = fp > 0
	for s in equip_slots:
		equip_slots[s].set_item(hero.gear.get(s))
	for i in bag_slots.size():
		bag_slots[i].set_item(hero.bag[i] if i < hero.bag.size() else null)
	bag_title.text = "Çanta  %d / %d" % [hero.bag.size(), Hero.BAG_SIZE]
	stats_lbl.text = "Can: [b]%d[/b]   Mana: [b]%d[/b]\nSaldırı: [b]%d[/b]   Savunma: [b]%d[/b]\nKritik: [b]%%%d[/b]   Hız: [b]%%%d[/b]\n[color=#9aa3ad]★ ana stat: saldırını artırır[/color]" % [
		int(hero.max_hp()), int(hero.max_mana()), int(hero.atk()), int(hero.defense()),
		roundi(hero.crit_chance() * 100.0), roundi(hero.move_speed() / 5.5 * 100.0 - 100.0)]
	var extra := ""
	if hero.wing > 0:
		extra += "[color=#e0b3ff]✦ %s[/color]  " % Wings.STAGES[hero.wing]["name"]
	var at := Wings.aura_tier(hero.level)
	if at > 0:
		var ac: Color = Wings.AURAS[at - 1][2]
		extra += "[color=#%s]◉ %s[/color]" % [ac.to_html(false), Wings.AURAS[at - 1][1]]
	if extra != "":
		stats_lbl.text = stats_lbl.text.replace("[color=#9aa3ad]★", extra + "\n[color=#9aa3ad]★")
	preview.gear = hero.gear
	preview.apply_gear()
	preview.level = hero.level
	if preview.wing != hero.wing:
		preview.set_wing(hero.wing)
		if preview.wing_node != null:
			preview.wing_node.scale *= 0.6  # önizlemede sığsın
	game.update_bag_btn()


func _add_point(a: String) -> void:
	var hp_frac := hero.hp / hero.max_hp()
	if hero.add_point(a):
		hero.hp = hero.max_hp() * hp_frac
		refresh()
		game._save()


func _process(dt: float) -> void:
	if visible and preview != null:
		preview.facing += dt * 0.7


func _on_tap(slot: ItemSlot) -> void:
	if slot.is_equip:
		if not hero.gear.has(slot.slot_key):
			return
		sel_slot = slot.slot_key
		sel_bag = -1
		_show_detail(hero.gear[sel_slot], null, true)
	else:
		if slot.idx >= hero.bag.size():
			return
		sel_bag = slot.idx
		sel_slot = ""
		var it: Dictionary = hero.bag[sel_bag]
		_show_detail(it, hero.gear.get(it["slot"]), false)


func _show_detail(it: Dictionary, cmp, equipped: bool) -> void:
	var r := int(it["rarity"])
	d_name.text = it["name"]
	d_name.add_theme_color_override("font_color", Items.rarity_color(r))
	d_sub.text = "%s  ·  %s  ·  Sv. %d" % [Items.RARITY_NAMES[r], Items.SLOT_NAMES[it["slot"]], int(it["lvl"])]
	var t := ""
	for st in Items.STAT_ORDER:
		var v := float(it["stats"].get(st, 0))
		var cv := float(cmp["stats"].get(st, 0)) if cmp != null else 0.0
		if v == 0.0 and cv == 0.0:
			continue
		t += "%s: [b]%d[/b]" % [Items.STAT_NAMES[st], int(v)]
		if cmp != null:
			var d := int(v - cv)
			if d > 0:
				t += "   [color=#5fd35f](+%d)[/color]" % d
			elif d < 0:
				t += "   [color=#ff6b6b](%d)[/color]" % d
		t += "\n"
	if cmp != null:
		t += "[color=#9aa3ad]Parantez içi: şu an giydiğinle farkı[/color]"
	elif not equipped:
		t += "[color=#9aa3ad]Bu bölmede şu an eşya yok[/color]"
	d_body.text = t
	d_equip.text = "Çıkar" if equipped else "Giy"
	var locked := not equipped and not hero.can_wear(it)
	d_equip.disabled = locked
	if locked:
		d_equip.text = "Sv.%d gerekli" % int(it["lvl"])
		t = "[color=#ff6b6b]Bu eşyayı giymek için en az Sv.%d olmalısın.[/color]\n" % int(it["lvl"]) + t
		d_body.text = t
	d_drop.visible = not equipped
	d_drop.text = "At"
	drop_armed = false
	detail.show()


func _do_equip() -> void:
	if sel_bag >= 0:
		hero.equip(sel_bag)
	elif sel_slot != "":
		if not hero.unequip(sel_slot):
			d_body.text = "[color=#ff6b6b]Çanta dolu! Önce bir eşya at.[/color]"
			return
	detail.hide()
	refresh()


func _do_drop() -> void:
	if not drop_armed:
		drop_armed = true
		d_drop.text = "Emin misin?"
		return
	if sel_bag >= 0 and sel_bag < hero.bag.size():
		hero.bag.remove_at(sel_bag)
	detail.hide()
	refresh()


func _sb(col: Color, margin: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(20)
	sb.set_content_margin_all(margin)
	return sb

func _lbl(t: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
