extends Control
class_name ShopUI
## Dükkân ekranı: "Satın al" (iksir, parşömen, eşya) ve "Sat" (çantadaki eşyalar) sekmeleri.

const POTIONS := ["can", "mana", "parsomen"]

var game
var hero: Hero
var gold_lbl: Label
var tab_buy: Button
var tab_sell: Button
var tab_pet: Button
var buy_box: VBoxContainer
var sell_box: VBoxContainer
var buy_list: VBoxContainer
var sell_grid: GridContainer
var sell_slots: Array = []
var msg_lbl: Label
var sell_btn: Button
var sell_info: Label
var sell_common: Button
var sel := -1
var cur_tab := "buy"
# parmakla kaydırma
var scroll: ScrollContainer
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
	panel.add_theme_stylebox_override("panel", _sb(Color(0.1, 0.09, 0.07, 0.97), 22))
	panel.custom_minimum_size = Vector2(900, 600)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	# başlık: Dükkân, altın, Kapat
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vb.add_child(head)
	var t := _lbl("Tüccar Dükkânı", 30, Color("#ffd23f"))
	head.add_child(t)
	gold_lbl = _lbl("", 26, Color("#ffd23f"))
	gold_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(gold_lbl)
	var close: Button = game._btn("Kapat", Color("#3a4152"))
	close.custom_minimum_size = Vector2(130, 52)
	close.pressed.connect(func(): game.close_shop())
	head.add_child(close)
	# sekmeler
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	vb.add_child(tabs)
	tab_buy = game._btn("Satın al")
	tab_sell = game._btn("Sat")
	tab_pet = game._btn("Evcil Hayvan")
	for b in [tab_buy, tab_sell, tab_pet]:
		b.custom_minimum_size = Vector2(190, 52)
		tabs.add_child(b)
	tab_pet.pressed.connect(_show_tab.bind("pet"))
	tab_buy.pressed.connect(_show_tab.bind("buy"))
	tab_sell.pressed.connect(_show_tab.bind("sell"))
	var tab_crop: Button = game._btn("Ürünler", Color("#5a9a2f"))
	tab_crop.custom_minimum_size = Vector2(170, 52)
	tab_crop.pressed.connect(func(): game.close_shop(); game.island.open_market())
	tabs.add_child(tab_crop)
	msg_lbl = _lbl("", 18, Color(1, 1, 1, 0.8))
	msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tabs.add_child(msg_lbl)
	# satın al
	buy_box = VBoxContainer.new()
	buy_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(buy_box)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.mouse_filter = Control.MOUSE_FILTER_IGNORE   # kaydırmayı _input yapıyor
	scroll = sc
	buy_box.add_child(sc)
	buy_list = VBoxContainer.new()
	buy_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_list.add_theme_constant_override("separation", 8)
	sc.add_child(buy_list)
	# sat
	sell_box = VBoxContainer.new()
	sell_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sell_box.add_theme_constant_override("separation", 10)
	vb.add_child(sell_box)
	var shb := HBoxContainer.new()
	shb.add_theme_constant_override("separation", 20)
	sell_box.add_child(shb)
	sell_grid = GridContainer.new()
	sell_grid.columns = 5
	sell_grid.add_theme_constant_override("h_separation", 8)
	sell_grid.add_theme_constant_override("v_separation", 8)
	shb.add_child(sell_grid)
	for i in 30:
		var b := ItemSlot.new(72.0)
		b.idx = i
		b.tapped.connect(_on_sell_tap)
		sell_grid.add_child(b)
		sell_slots.append(b)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 12)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shb.add_child(side)
	sell_info = _lbl("", 20, Color.WHITE)
	sell_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sell_info.custom_minimum_size = Vector2(300, 150)
	side.add_child(sell_info)
	sell_btn = game._btn("Sat", Color("#4cc26b"))
	sell_btn.pressed.connect(_sell_selected)
	side.add_child(sell_btn)
	sell_common = game._btn("Sıradanların hepsini sat", Color("#8a5a2b"))
	sell_common.pressed.connect(_sell_common)
	side.add_child(sell_common)


func open() -> void:
	hero = game.hero
	msg_lbl.text = ""
	sel = -1
	_show_tab("buy")
	show()


func _show_tab(tb: String) -> void:
	cur_tab = tb
	game._paint_btn(tab_buy, game.GOLD if tb == "buy" else Color("#3a4152"))
	game._paint_btn(tab_sell, game.GOLD if tb == "sell" else Color("#3a4152"))
	game._paint_btn(tab_pet, game.GOLD if tb == "pet" else Color("#3a4152"))
	buy_box.visible = tb == "buy" or tb == "pet"
	sell_box.visible = tb == "sell"
	refresh()


func refresh() -> void:
	gold_lbl.text = "Altın: %d" % hero.gold
	if cur_tab == "buy":
		_fill_buy()
	elif cur_tab == "pet":
		_fill_pets()
	else:
		_fill_sell()
	game.update_bag_btn()


# ---------------- Satın al ----------------
func _fill_buy() -> void:
	for c in buy_list.get_children():
		c.queue_free()
	for p in POTIONS:
		var info: Dictionary = game.potion_info(p)
		var row := _row()
		row.add_child(_potion_icon(p))
		var txt := _lbl("%s   (sende: %d)\n%s" % [info["name"], int(hero.potions.get(p, 0)), info["desc"]], 18, Color.WHITE)
		txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.get_child(0).add_sibling(txt)
		_buy_btn(row, int(info["price"]), _buy_potion.bind(p))
	# ada evine sandık
	var isl = game.island
	var nc := int(isl.st["chests"])
	var crow := _row()
	crow.add_child(_chest_icon())
	var ctxt := _lbl("Sandık   (sende: %d/%d)\nAdadaki evine konur, 20 eşya daha saklarsın." % [nc, Island.CHEST_MAX], 18, Color("#ffd98a"))
	ctxt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ctxt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(ctxt)
	if nc < Island.CHEST_MAX:
		_buy_btn(crow, Island.CHEST_PRICE, _buy_chest)
	else:
		crow.add_child(_lbl("En fazla", 18, Color(1, 1, 1, 0.5)))
	var sep := _lbl("Eşyalar (Sv. 1-10)  ·  güçlü eşyalar canavarlardan ve Pazar'dan çıkar", 18, Color(1, 1, 1, 0.6))
	sep.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	buy_list.add_child(sep)
	var stock: Array = game.shop_stock()
	for i in stock.size():
		var it: Dictionary = stock[i]
		var row := _row()
		var slot := ItemSlot.new(64.0)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.set_item(it)
		row.add_child(slot)
		var r := int(it["rarity"])
		var st := ""
		for k in Items.STAT_ORDER:
			if it["stats"].has(k):
				st += "%s +%d   " % [Items.STAT_NAMES[k], int(it["stats"][k])]
		var txt := _lbl("%s  ·  %s\n%s" % [it["name"], Items.RARITY_NAMES[r], st], 17, Items.rarity_color(r))
		txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(txt)
		_buy_btn(row, Items.buy_price(it), _buy_item.bind(i))


## Listeyi parmakla yukarı aşağı kaydırma. Parmak düğmenin üstünden başlasa da çalışır;
## kaydırma yapıldıysa parmak kalkınca yanlışlıkla satın alma olmaz.
func _input(ev: InputEvent) -> void:
	if not visible or not buy_box.visible or scroll == null:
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
			_sv = clampf(_sv - ev.relative.y, 0.0, maxf(0.0, buy_list.size.y - scroll.size.y))
			scroll.scroll_vertical = int(_sv)
	elif ev is InputEventMouseButton and ev.pressed and scroll.get_global_rect().has_point(ev.position):
		# fare tekerleği (bilgisayarda deneme için)
		if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll.scroll_vertical += 60
		elif ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll.scroll_vertical -= 60


func _guard(cb: Callable) -> Callable:
	return func() -> void:
		if not _dragged:
			cb.call()


func _row() -> HBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", _sb(Color(1, 1, 1, 0.05), 8))
	buy_list.add_child(pc)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	pc.add_child(row)
	return row


func _buy_btn(row: HBoxContainer, price: int, cb: Callable) -> void:
	var b: Button = game._btn("%d altın" % price, Color("#4cc26b") if hero.gold >= price else Color("#555a66"))
	b.custom_minimum_size = Vector2(150, 56)
	b.pressed.connect(_guard(cb))
	row.add_child(b)


func _potion_icon(p: String) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(64, 64)
	c.draw.connect(func(): game.overlay.draw_potion(c, p, Vector2(32, 34), 1.0))
	return c


func _buy_potion(p: String) -> void:
	var price := int(game.potion_info(p)["price"])
	if hero.gold < price:
		_msg("Altının yetmiyor!", Color("#ff6b6b"))
		return
	hero.gold -= price
	hero.potions[p] = int(hero.potions.get(p, 0)) + 1
	_msg("%s alındı" % game.potion_info(p)["name"], Color("#7dff9a"))
	game._save()
	refresh()


func _chest_icon() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(64, 64)
	c.draw.connect(func():
		c.draw_rect(Rect2(10, 26, 44, 28), Color("#7a4a22"))
		c.draw_rect(Rect2(8, 16, 48, 14), Color("#8a5a2b"))
		c.draw_rect(Rect2(18, 16, 5, 38), Color("#3a3a42"))
		c.draw_rect(Rect2(41, 16, 5, 38), Color("#3a3a42"))
		c.draw_rect(Rect2(28, 26, 8, 10), Color("#ffc94a")))
	return c


func _buy_chest() -> void:
	var isl = game.island
	if int(isl.st["chests"]) >= Island.CHEST_MAX:
		return
	if hero.gold < Island.CHEST_PRICE:
		_msg("Altının yetmiyor!", Color("#ff6b6b"))
		return
	hero.gold -= Island.CHEST_PRICE
	isl.st["chests"] = int(isl.st["chests"]) + 1
	if game.zone == "ada":
		isl.place_chests()
	_msg("Sandık alındı! Adadaki evinde duruyor.", Color("#7dff9a"))
	game._save()
	refresh()


func _buy_item(i: int) -> void:
	var stock: Array = game.shop_stock()
	if i >= stock.size():
		return
	var it: Dictionary = stock[i]
	var price := Items.buy_price(it)
	if hero.gold < price:
		_msg("Altının yetmiyor!", Color("#ff6b6b"))
		return
	if hero.bag.size() >= Hero.BAG_SIZE:
		_msg("Çanta dolu! Önce bir şey sat.", Color("#ff6b6b"))
		return
	hero.gold -= price
	hero.bag.append(it)
	stock.remove_at(i)
	_msg("%s çantana kondu" % it["name"], Items.rarity_color(int(it["rarity"])))
	game._save()
	refresh()


# ---------------- Evcil hayvan ----------------
func _fill_pets() -> void:
	for c in buy_list.get_children():
		c.queue_free()
	for k in Pet.LIST:
		var d: Dictionary = Pet.DATA[k]
		var row := _row()
		var ic := Control.new()
		ic.custom_minimum_size = Vector2(64, 64)
		ic.draw.connect(_pet_icon.bind(ic, k))
		row.add_child(ic)
		var owned: bool = hero.pets.has(k)
		var info := "%s  ·  %s" % [d["name"], d["role"]]
		if owned:
			var pd: Dictionary = hero.pets[k]
			info += "   (Sv. %d)" % int(pd["lvl"])
		var txt := _lbl("%s\n%s" % [info, d["desc"]], 17, Color.WHITE)
		txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		txt.custom_minimum_size = Vector2(520, 0)
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(txt)
		var b: Button
		if owned and hero.pet == k:
			b = game._btn("Yanında", Color("#3a8ee6"))
			b.pressed.connect(_guard(_pet_toggle.bind("")))
		elif owned:
			b = game._btn("Yanına al", Color("#4cc26b"))
			b.pressed.connect(_guard(_pet_toggle.bind(k)))
		elif hero.level < int(d["lvl"]):
			b = game._btn("Sv. %d" % int(d["lvl"]), Color("#555a66"))
		else:
			b = game._btn("%d altın" % int(d["price"]), Color("#4cc26b") if hero.gold >= int(d["price"]) else Color("#555a66"))
			b.pressed.connect(_guard(_buy_pet.bind(k)))
		b.custom_minimum_size = Vector2(150, 56)
		row.add_child(b)
	var hint := _lbl("Evcil hayvanın da sen yaratık yendikçe seviye atlar (en fazla senin seviyen kadar).\n\"Yanında\" tuşuna basarsan onu eve gönderirsin.", 16, Color(1, 1, 1, 0.6))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(800, 0)
	buy_list.add_child(hint)


func _pet_icon(c: Control, k: String) -> void:
	var col: Color = Pet.DATA[k]["col"]
	var ctr := Vector2(32, 34)
	c.draw_circle(ctr, 26, col.darkened(0.55))
	c.draw_circle(ctr + Vector2(0, 4), 16, col)
	c.draw_circle(ctr + Vector2(0, -12), 11, col)
	for sx in [-1.0, 1.0]:
		c.draw_circle(ctr + Vector2(4 * sx, -13), 2.5, Color("#1a1a1a"))
		if k == "kedi":
			c.draw_colored_polygon(PackedVector2Array([ctr + Vector2(9 * sx, -26), ctr + Vector2(3 * sx, -20), ctr + Vector2(11 * sx, -16)]), col)
		elif k != "kedi":
			c.draw_line(ctr + Vector2(12 * sx, 2), ctr + Vector2(26 * sx, -8), col.lightened(0.3) if k != "ejderha" else Color("#c84a3a"), 5)


func _buy_pet(k: String) -> void:
	var d: Dictionary = Pet.DATA[k]
	if hero.gold < int(d["price"]):
		_msg("Altının yetmiyor!", Color("#ff6b6b"))
		return
	if game.buy_pet(k):
		_msg("%s artık senin!" % d["name"], Color("#7dff9a"))
	refresh()


func _pet_toggle(k: String) -> void:
	game.set_pet(k)
	_msg("Evcil hayvan eve gönderildi" if k == "" else "%s yanında" % Pet.DATA[k]["name"], Color("#9fe0ff"))
	refresh()


# ---------------- Sat ----------------
func _fill_sell() -> void:
	for i in sell_slots.size():
		sell_slots[i].visible = i < Hero.BAG_SIZE
		sell_slots[i].set_item(hero.bag[i] if i < hero.bag.size() else null)
	if sel >= hero.bag.size():
		sel = -1
	if sel < 0:
		sell_info.text = "Satmak istediğin eşyaya dokun.\n\nGiydiğin eşyalar satılmaz; önce çantadan çıkar."
		sell_btn.disabled = true
		sell_btn.text = "Sat"
	else:
		var it: Dictionary = hero.bag[sel]
		var r := int(it["rarity"])
		sell_info.text = "%s\n%s  ·  Sv. %d\n\nSatış fiyatı: %d altın" % [it["name"], Items.RARITY_NAMES[r], int(it["lvl"]), Items.sell_price(it)]
		sell_info.add_theme_color_override("font_color", Items.rarity_color(r))
		sell_btn.disabled = false
		sell_btn.text = "Sat  (+%d altın)" % Items.sell_price(it)
	if sel < 0:
		sell_info.add_theme_color_override("font_color", Color.WHITE)
	var n := 0
	var tot := 0
	for it in hero.bag:
		if int(it["rarity"]) == 0:
			n += 1
			tot += Items.sell_price(it)
	sell_common.disabled = n == 0
	sell_common.text = "Sıradanların hepsini sat (%d → %d altın)" % [n, tot] if n > 0 else "Çantada Sıradan eşya yok"


func _on_sell_tap(slot: ItemSlot) -> void:
	if slot.idx >= hero.bag.size():
		return
	sel = slot.idx
	refresh()


func _sell_selected() -> void:
	if sel < 0 or sel >= hero.bag.size():
		return
	var it: Dictionary = hero.bag[sel]
	var g := Items.sell_price(it)
	hero.gold += g
	hero.bag.remove_at(sel)
	sel = -1
	_msg("+%d altın" % g, Color("#ffd23f"))
	game._save()
	refresh()


func _sell_common() -> void:
	var g := 0
	for i in range(hero.bag.size() - 1, -1, -1):
		if int(hero.bag[i]["rarity"]) == 0:
			g += Items.sell_price(hero.bag[i])
			hero.bag.remove_at(i)
	hero.gold += g
	sel = -1
	_msg("+%d altın" % g, Color("#ffd23f"))
	game._save()
	refresh()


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
