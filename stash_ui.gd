extends Control
class_name StashUI
## Ada evindeki sandık: çantadaki eşyaya dokununca sandığa, sandıktakine dokununca çantaya taşınır.

var game
var bag_slots: Array = []
var stash_slots: Array = []
var stash_grid: GridContainer
var bag_title: Label
var stash_title: Label
var msg_lbl: Label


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
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.07, 0.05, 0.97)
	sb.set_corner_radius_all(18)
	sb.set_content_margin_all(22)
	sb.border_color = Color("#8a5a2b")
	sb.set_border_width_all(3)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(1000, 620)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vb.add_child(head)
	head.add_child(_lbl("Sandık", 30, Color("#ffc94a")))
	msg_lbl = _lbl("Eşyaya dokun: çantadan sandığa, sandıktan çantaya taşınır.", 18, Color(1, 1, 1, 0.65))
	msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_child(msg_lbl)
	var close: Button = game._btn("Kapat", Color("#3a4152"))
	close.custom_minimum_size = Vector2(130, 52)
	close.pressed.connect(func(): game.close_stash())
	head.add_child(close)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 30)
	hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(hb)
	# çanta
	var lv := VBoxContainer.new()
	hb.add_child(lv)
	bag_title = _lbl("", 22, Color("#c8e0ff"))
	lv.add_child(bag_title)
	var bg := _grid()
	lv.add_child(bg)
	for i in Hero.BAG_SIZE:
		var s := ItemSlot.new(72.0)
		s.idx = i
		s.tapped.connect(_to_stash)
		bg.add_child(s)
		bag_slots.append(s)
	# sandık (kaydırılabilir)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(rv)
	stash_title = _lbl("", 22, Color("#ffd98a"))
	rv.add_child(stash_title)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(sc)
	stash_grid = _grid()
	sc.add_child(stash_grid)


func open() -> void:
	show()
	refresh()


func refresh() -> void:
	var hero: Hero = game.hero
	var st: Dictionary = game.island.st
	var cap: int = game.island.stash_cap()
	bag_title.text = "Çanta  %d/%d" % [hero.bag.size(), Hero.BAG_SIZE]
	stash_title.text = "Sandık  %d/%d   (%d sandık)" % [st["stash"].size(), cap, int(st["chests"])]
	for i in bag_slots.size():
		bag_slots[i].set_item(hero.bag[i] if i < hero.bag.size() else null)
	while stash_slots.size() < cap:
		var s := ItemSlot.new(72.0)
		s.idx = stash_slots.size()
		s.tapped.connect(_to_bag)
		stash_grid.add_child(s)
		stash_slots.append(s)
	for i in stash_slots.size():
		stash_slots[i].visible = i < cap
		stash_slots[i].set_item(st["stash"][i] if i < st["stash"].size() else null)


func _to_stash(slot: ItemSlot) -> void:
	var hero: Hero = game.hero
	if slot.idx >= hero.bag.size():
		return
	var st: Dictionary = game.island.st
	if st["stash"].size() >= game.island.stash_cap():
		_msg("Sandık dolu! Tüccar'dan yeni sandık alabilirsin.", Color("#ff6b6b"))
		return
	var it = hero.bag[slot.idx]
	hero.bag.remove_at(slot.idx)
	st["stash"].append(it)
	_msg("%s sandığa kondu" % it.get("name", "Eşya"), Color("#7dff9a"))
	Ses.play("ui_click", -6.0, 0.05)
	refresh()


func _to_bag(slot: ItemSlot) -> void:
	var st: Dictionary = game.island.st
	if slot.idx >= st["stash"].size():
		return
	var hero: Hero = game.hero
	if hero.bag.size() >= Hero.BAG_SIZE:
		_msg("Çantan dolu!", Color("#ff6b6b"))
		return
	var it = st["stash"][slot.idx]
	st["stash"].remove_at(slot.idx)
	hero.bag.append(it)
	_msg("%s çantaya alındı" % it.get("name", "Eşya"), Color("#9fe0ff"))
	Ses.play("ui_click", -6.0, 0.05)
	refresh()


func _msg(t: String, col: Color) -> void:
	msg_lbl.text = t
	msg_lbl.add_theme_color_override("font_color", col)


func _grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	return g


func _lbl(t: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	return l
