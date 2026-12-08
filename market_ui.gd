extends Control
class_name MarketUI
## Pazar: oyuncular birbirine altınla eşya satar. Sekmeler: Satın al, Sat, İlanlarım.
## Bütün işlemler Online (Supabase) üzerinden; sunucu aynı eşyanın iki kez satılmasını engeller.

var game
var hero: Hero
var gold_lbl: Label
var tabs: Dictionary = {}
var msg_lbl: Label
var list_box: VBoxContainer
var list: VBoxContainer
var scroll: ScrollContainer
var sell_box: HBoxContainer
var sell_slots: Array = []
var sell_info: Label
var price_edit: LineEdit
var list_btn: Button
var sel := -1
var cur_tab := "buy"
var busy := false
var _drag_i := -1
var _drag_start := Vector2.ZERO
var _dragged := false
var _sv := 0.0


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
	panel.add_theme_stylebox_override("panel", _sb(Color(0.07, 0.09, 0.13, 0.97), 22))
	panel.custom_minimum_size = Vector2(900, 600)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vb.add_child(head)
	head.add_child(_lbl("Pazar", 30, Color("#7cc4ff")))
	gold_lbl = _lbl("", 26, Color("#ffd23f"))
	gold_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(gold_lbl)
	var close: Button = game._btn("Kapat", Color("#3a4152"))
	close.custom_minimum_size = Vector2(130, 52)
	close.pressed.connect(func(): game.close_market())
	head.add_child(close)
	var tb := HBoxContainer.new()
	tb.add_theme_constant_override("separation", 10)
	vb.add_child(tb)
	for t in [["buy", "Satın al"], ["sell", "Sat"], ["mine", "İlanlarım"]]:
		var b: Button = game._btn(t[1])
		b.custom_minimum_size = Vector2(180, 52)
		b.pressed.connect(_show_tab.bind(t[0]))
		tb.add_child(b)
		tabs[t[0]] = b
	var rf: Button = game._btn("Yenile", Color("#3a4f7a"))
	rf.custom_minimum_size = Vector2(130, 52)
	rf.pressed.connect(func(): _show_tab(cur_tab))
	tb.add_child(rf)
	msg_lbl = _lbl("", 18, Color(1, 1, 1, 0.8))
	msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tb.add_child(msg_lbl)
	# liste (Satın al ve İlanlarım)
	list_box = VBoxContainer.new()
	list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(list_box)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list_box.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	# sat: çanta + fiyat
	sell_box = HBoxContainer.new()
	sell_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sell_box.add_theme_constant_override("separation", 20)
	vb.add_child(sell_box)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sell_box.add_child(grid)
	for i in 30:
		var s := ItemSlot.new(72.0)
		s.idx = i
		s.tapped.connect(_on_slot)
		grid.add_child(s)
		sell_slots.append(s)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 12)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_box.add_child(side)
	sell_info = _lbl("", 19, Color.WHITE)
	sell_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sell_info.custom_minimum_size = Vector2(300, 140)
	side.add_child(sell_info)
	side.add_child(_lbl("Fiyat (altın):", 18, Color(1, 1, 1, 0.7)))
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 8)
	side.add_child(ph)
	var minus: Button = game._btn("−", Color("#3a4152"))
	minus.custom_minimum_size = Vector2(56, 52)
	minus.pressed.connect(_nudge.bind(0.8))
	ph.add_child(minus)
	price_edit = LineEdit.new()
	price_edit.custom_minimum_size = Vector2(150, 52)
	price_edit.add_theme_font_size_override("font_size", 24)
	price_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	price_edit.max_length = 8
	price_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	ph.add_child(price_edit)
	var plus: Button = game._btn("+", Color("#3a4152"))
	plus.custom_minimum_size = Vector2(56, 52)
	plus.pressed.connect(_nudge.bind(1.25))
	ph.add_child(plus)
	list_btn = game._btn("Pazara koy", Color("#4cc26b"))
	list_btn.custom_minimum_size = Vector2(0, 56)
	list_btn.pressed.connect(_list_selected)
	side.add_child(list_btn)
	var note := _lbl("Pazara koyduğun eşya çantandan çıkar. Satılınca altını\nPazar'ı açtığında hesabına geçer. En fazla 10 ilan.", 15, Color(1, 1, 1, 0.55))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	side.add_child(note)


func open() -> void:
	hero = game.hero
	sel = -1
	msg_lbl.text = ""
	show()
	_show_tab("buy")
	_claim()


func _show_tab(t: String) -> void:
	cur_tab = t
	for k in tabs:
		game._paint_btn(tabs[k], game.GOLD if k == t else Color("#3a4152"))
	list_box.visible = t != "sell"
	sell_box.visible = t == "sell"
	_gold()
	if t == "sell":
		_fill_sell()
	else:
		_load_list()


func _gold() -> void:
	gold_lbl.text = "Altın: %d" % hero.gold


## Satılan eşyaların altınını hesaba geçir.
func _claim() -> void:
	var g: int = await Online.market_claim()
	if g > 0:
		hero.gold += g
		_gold()
		_msg("Pazardaki eşyaların satıldı: +%d altın" % g, Color("#ffd23f"))
		game._save()


func _clear_list() -> void:
	for c in list.get_children():
		c.queue_free()


func _load_list() -> void:
	_clear_list()
	if not Online.logged_in():
		list.add_child(_lbl("Pazar için hesabınla giriş yapmalısın (Ayarlar → Hesap).", 20, Color(1, 1, 1, 0.75)))
		return
	list.add_child(_lbl("Yükleniyor...", 20, Color(1, 1, 1, 0.6)))
	var tab := cur_tab
	var res
	if tab == "buy":
		res = await Online.market_open()
	else:
		res = await Online.market_mine()
	if tab != cur_tab or not visible:
		return
	_clear_list()
	if res is String:
		list.add_child(_lbl(res, 20, Color("#ff8a8a")))
		return
	if res.is_empty():
		list.add_child(_lbl("Pazarda şu an eşya yok." if tab == "buy" else "Hiç ilanın yok. \"Sat\" sekmesinden eşya koyabilirsin.", 20, Color(1, 1, 1, 0.65)))
		return
	for e in res:
		if tab == "buy":
			_buy_row(e)
		else:
			_mine_row(e)


func _item_row(it: Dictionary, extra: String) -> HBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _sb(Color(1, 1, 1, 0.05), 8))
	list.add_child(pc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	pc.add_child(row)
	var slot := ItemSlot.new(64.0)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.set_item(it)
	row.add_child(slot)
	var r := int(it.get("rarity", 0))
	var st := ""
	for k in Items.STAT_ORDER:
		if it.get("stats", {}).has(k):
			st += "%s +%d   " % [Items.STAT_NAMES[k], int(it["stats"][k])]
	var txt := _lbl("%s  ·  %s  ·  Sv.%d\n%s\n%s" % [it.get("name", "?"), Items.RARITY_NAMES[r], int(it.get("lvl", 1)), st, extra], 16, Items.rarity_color(r))
	txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(txt)
	return row


func _buy_row(e: Dictionary) -> void:
	var mine: bool = e["seller"] == Online.username
	var row := _item_row(e["item"], "Satıcı: %s" % e["seller"] + ("  (senin ilanın)" if mine else ""))
	var price: int = e["price"]
	var b: Button = game._btn("%d altın" % price, Color("#4cc26b") if hero.gold >= price and not mine else Color("#555a66"))
	b.custom_minimum_size = Vector2(160, 56)
	b.disabled = mine
	b.pressed.connect(_guard(_buy.bind(e)))
	row.add_child(b)


func _mine_row(e: Dictionary) -> void:
	if e["item"].is_empty():
		return
	var sold: bool = e["status"] == "sold"
	var row := _item_row(e["item"], ("Satıldı → %s" % e["buyer"]) if sold else "Satışta")
	var pl := _lbl("%d altın" % int(e["price"]), 20, Color("#ffd23f"))
	row.add_child(pl)
	if not sold:
		var b: Button = game._btn("Geri çek", Color("#8a5a2b"))
		b.custom_minimum_size = Vector2(140, 56)
		b.pressed.connect(_guard(_cancel.bind(e)))
		row.add_child(b)


func _buy(e: Dictionary) -> void:
	if busy:
		return
	var price: int = e["price"]
	if hero.gold < price:
		_msg("Altının yetmiyor!", Color("#ff6b6b"))
		return
	if hero.bag.size() >= Hero.BAG_SIZE:
		_msg("Çanta dolu!", Color("#ff6b6b"))
		return
	busy = true
	var res = await Online.market_buy(int(e["id"]))
	busy = false
	if res is String:
		_msg(res, Color("#ff6b6b"))
	else:
		hero.gold -= price
		hero.bag.append(res)
		_msg("%s çantana kondu" % res["name"], Items.rarity_color(int(res["rarity"])))
		game._save()
	_show_tab("buy")


func _cancel(e: Dictionary) -> void:
	if busy:
		return
	if hero.bag.size() >= Hero.BAG_SIZE:
		_msg("Çanta dolu! Önce yer aç.", Color("#ff6b6b"))
		return
	busy = true
	var res = await Online.market_cancel(int(e["id"]))
	busy = false
	if res is String:
		_msg(res, Color("#ff6b6b"))
	else:
		hero.bag.append(res)
		_msg("%s çantana geri döndü" % res["name"], Color("#7cc4ff"))
		game._save()
	_show_tab("mine")
	_claim()


# ---------------- Sat ----------------
func _fill_sell() -> void:
	for i in sell_slots.size():
		sell_slots[i].visible = i < Hero.BAG_SIZE
		sell_slots[i].set_item(hero.bag[i] if i < hero.bag.size() else null)
	if sel >= hero.bag.size():
		sel = -1
	var ok := Online.logged_in()
	if not ok:
		sell_info.text = "Pazar için hesabınla giriş yapmalısın (Ayarlar → Hesap)."
		sell_info.add_theme_color_override("font_color", Color.WHITE)
	elif sel < 0:
		sell_info.text = "Pazara koymak istediğin eşyaya dokun."
		sell_info.add_theme_color_override("font_color", Color.WHITE)
	else:
		var it: Dictionary = hero.bag[sel]
		var r := int(it["rarity"])
		sell_info.text = "%s\n%s  ·  Sv. %d\n\nTüccara satarsan: %d altın" % [it["name"], Items.RARITY_NAMES[r], int(it["lvl"]), Items.sell_price(it)]
		sell_info.add_theme_color_override("font_color", Items.rarity_color(r))
	list_btn.disabled = not ok or sel < 0 or busy
	price_edit.editable = ok and sel >= 0


func _on_slot(slot: ItemSlot) -> void:
	if slot.idx >= hero.bag.size():
		return
	sel = slot.idx
	price_edit.text = str(Items.buy_price(hero.bag[sel]))
	_fill_sell()


func _nudge(k: float) -> void:
	if sel < 0:
		return
	var p := maxi(1, int(price_edit.text.to_int() * k))
	if k > 1.0 and p == price_edit.text.to_int():
		p += 1
	price_edit.text = str(clampi(p, 1, 10000000))


func _list_selected() -> void:
	if busy or sel < 0 or sel >= hero.bag.size():
		return
	var price := price_edit.text.to_int()
	if price < 1 or price > 10000000:
		_msg("Geçerli bir fiyat yaz.", Color("#ff6b6b"))
		return
	# eşya önce çantadan çıkar (aynı eşya iki kez satılamasın); sunucu reddederse geri konur
	var it: Dictionary = hero.bag[sel]
	hero.bag.remove_at(sel)
	sel = -1
	busy = true
	game._save()
	_fill_sell()
	var res: Array = await Online.market_list(it, price)
	busy = false
	if res[0]:
		_msg("%s pazara kondu: %d altın" % [it["name"], price], Color("#7cc4ff"))
	else:
		hero.bag.append(it)
		_msg(res[1], Color("#ff6b6b"))
	game._save()
	_fill_sell()


# ---------------- Yardımcılar ----------------
func _input(ev: InputEvent) -> void:
	if not visible or not list_box.visible:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if scroll.get_global_rect().has_point(ev.position):
				_drag_i = ev.index
				_drag_start = ev.position
				_dragged = false
				_sv = scroll.scroll_vertical
		elif ev.index == _drag_i:
			_drag_i = -1
	elif ev is InputEventScreenDrag and ev.index == _drag_i:
		if not _dragged and ev.position.distance_to(_drag_start) > 14.0:
			_dragged = true
		if _dragged:
			_sv = clampf(_sv - ev.relative.y, 0.0, maxf(0.0, list.size.y - scroll.size.y))
			scroll.scroll_vertical = int(_sv)
	elif ev is InputEventMouseButton and ev.pressed and scroll.get_global_rect().has_point(ev.position):
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll.scroll_vertical += 60
		elif ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll.scroll_vertical -= 60


func _guard(cb: Callable) -> Callable:
	return func() -> void:
		if not _dragged:
			cb.call()


func _msg(t: String, col: Color) -> void:
	msg_lbl.text = t
	Ses.play("ui_error" if col == Color("#ff6b6b") else "buy")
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
