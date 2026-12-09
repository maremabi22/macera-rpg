extends Control
class_name UpgradeUI
## Artı basma: büyülü küreye çantadan bir eşya ve eşyanın kalitesine uygun artı kağıdı konur.
## +4'e kadar kesin geçer; +5 ve sonrasını küre rastgele belirler. Tutmazsa eşya yanar (yok olur).
## "Kağıt Al" sekmesi Rün Ustası'nın dükkânıdır.

const ANIM_TIME := 1.8

var game
var hero: Hero
var gold_lbl: Label
var title_lbl: Label
var tabs: Dictionary = {}
var up_box: HBoxContainer
var buy_box: VBoxContainer
var slots: Array = []
var orb: OrbView
var info: RichTextLabel
var go_btn: Button
var luck_chk: CheckButton
var msg_lbl: Label
var sel := -1
var busy := false
var cur_tab := "up"


## Kürenin 2B çizimi: dönen halkalar, parıltı; artı basarken hızlanır, sonuçta parlar.
class OrbView extends Control:
	var t := 0.0
	var power := 0.0          # 0 sakin, 1 artı basılıyor
	var flash := 0.0
	var flash_col := Color.WHITE
	var item_col := Color(0, 0, 0, 0)

	func _process(dt: float) -> void:
		t += dt * (1.0 + power * 6.0)
		flash = maxf(0.0, flash - dt * 1.2)
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) * 0.3
		# sehpa
		var base := PackedVector2Array([c + Vector2(-r * 0.55, r * 1.05), c + Vector2(r * 0.55, r * 1.05),
			c + Vector2(r * 0.85, r * 1.55), c + Vector2(-r * 0.85, r * 1.55)])
		draw_colored_polygon(base, Color("#4a3b5c"))
		draw_rect(Rect2(c + Vector2(-r * 0.95, r * 1.5), Vector2(r * 1.9, r * 0.18)), Color("#2f2540"))
		# parıltı
		var glow := Color(0.55, 0.35, 1.0).lerp(Color(1.0, 0.85, 0.4), power)
		for i in 6:
			var k := 1.0 - i / 6.0
			draw_circle(c, r * (1.0 + 0.55 * k + 0.08 * sin(t * 2.0)), Color(glow.r, glow.g, glow.b, 0.06 * (1.0 + power)))
		draw_circle(c, r, Color(0.16, 0.1, 0.32))
		draw_circle(c, r * 0.92, Color(0.35, 0.22, 0.7, 0.9))
		# içinde dönen bulut
		for i in 5:
			var a := t * (0.7 + i * 0.25) + i * 1.3
			var p := c + Vector2(cos(a), sin(a * 1.3)) * r * 0.45
			draw_circle(p, r * (0.32 - i * 0.04), Color(0.7, 0.55, 1.0, 0.25))
		if item_col.a > 0.0:
			draw_circle(c, r * 0.28, Color(item_col.r, item_col.g, item_col.b, 0.8))
		draw_circle(c + Vector2(-r * 0.35, -r * 0.4), r * 0.18, Color(1, 1, 1, 0.35))
		# dönen halkalar ve rünler
		for j in 2:
			var rr := r * (1.18 + j * 0.16)
			var sp := (1.0 if j == 0 else -0.7)
			draw_arc(c, rr, t * sp, t * sp + PI * 1.4, 40, Color(glow.r, glow.g, glow.b, 0.75), 3.0, true)
			for k in 6:
				var a: float = t * sp + k * TAU / 6.0
				draw_circle(c + Vector2(cos(a), sin(a)) * rr, 4.0 + power * 3.0, Color(1, 0.95, 0.7, 0.9))
		if flash > 0.0:
			draw_circle(c, r * (1.0 + (1.0 - flash) * 1.2), Color(flash_col.r, flash_col.g, flash_col.b, flash * 0.7))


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
	panel.add_theme_stylebox_override("panel", _sb(Color(0.07, 0.07, 0.13, 0.97), 22))
	panel.custom_minimum_size = Vector2(980, 620)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	vb.add_child(head)
	title_lbl = _lbl("Büyülü Küre", 30, Color("#c9a6ff"))
	head.add_child(title_lbl)
	gold_lbl = _lbl("", 26, Color("#ffd23f"))
	gold_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(gold_lbl)
	var close: Button = game._btn("Kapat", Color("#3a4152"))
	close.custom_minimum_size = Vector2(130, 52)
	close.pressed.connect(func(): if not busy: game.close_upgrade())
	head.add_child(close)
	var tb := HBoxContainer.new()
	tb.add_theme_constant_override("separation", 10)
	vb.add_child(tb)
	for t in [["up", "Artı Bas"], ["buy", "Kağıt Al"]]:
		var b: Button = game._btn(t[1])
		b.custom_minimum_size = Vector2(180, 52)
		b.pressed.connect(func(): if not busy: _show_tab(t[0]))
		tb.add_child(b)
		tabs[t[0]] = b
	msg_lbl = _lbl("", 20, Color.WHITE)
	msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tb.add_child(msg_lbl)
	# --- artı basma ---
	up_box = HBoxContainer.new()
	up_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	up_box.add_theme_constant_override("separation", 20)
	vb.add_child(up_box)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	up_box.add_child(grid)
	for i in 30:
		var s := ItemSlot.new(72.0)
		s.idx = i
		s.tapped.connect(_on_slot)
		grid.add_child(s)
		slots.append(s)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_box.add_child(side)
	orb = OrbView.new()
	orb.custom_minimum_size = Vector2(300, 230)
	side.add_child(orb)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	info.fit_content = true
	info.scroll_active = false
	info.custom_minimum_size = Vector2(360, 150)
	info.add_theme_font_size_override("normal_font_size", 19)
	info.add_theme_font_size_override("bold_font_size", 21)
	side.add_child(info)
	luck_chk = CheckButton.new()
	luck_chk.text = "Şans Taşı kullan (+%%%d)" % Items.LUCK_BONUS
	luck_chk.add_theme_font_size_override("font_size", 19)
	luck_chk.add_theme_color_override("font_color", Color("#7dffd0"))
	luck_chk.toggled.connect(func(_on): _fill_up())
	side.add_child(luck_chk)
	go_btn = game._btn("Artı Bas", Color("#8a4cff"))
	go_btn.custom_minimum_size = Vector2(0, 60)
	go_btn.pressed.connect(_upgrade)
	side.add_child(go_btn)
	# --- kağıt al ---
	buy_box = VBoxContainer.new()
	buy_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	buy_box.add_theme_constant_override("separation", 10)
	vb.add_child(buy_box)


func open(tab: String) -> void:
	hero = game.hero
	sel = -1
	busy = false
	orb.power = 0.0
	msg_lbl.text = ""
	show()
	_show_tab(tab)


func _show_tab(t: String) -> void:
	cur_tab = t
	for k in tabs:
		game._paint_btn(tabs[k], game.GOLD if k == t else Color("#3a4152"))
	up_box.visible = t == "up"
	buy_box.visible = t == "buy"
	title_lbl.text = "Büyülü Küre" if t == "up" else "Rün Ustası"
	_gold()
	if t == "up":
		_fill_up()
	else:
		_fill_buy()


func _gold() -> void:
	gold_lbl.text = "Altın: %d" % hero.gold


func _msg(t: String, col: Color) -> void:
	msg_lbl.text = t
	msg_lbl.add_theme_color_override("font_color", col)


# ---------- artı basma ----------
func _fill_up() -> void:
	for i in slots.size():
		slots[i].visible = i < Hero.BAG_SIZE
		slots[i].set_item(hero.bag[i] if i < hero.bag.size() else null)
		slots[i].modulate = Color(1.4, 1.3, 0.8) if i == sel else Color.WHITE
	if sel >= hero.bag.size():
		sel = -1
	var stones := int(hero.potions.get(Items.LUCK_KEY, 0))
	luck_chk.disabled = busy or stones <= 0
	if stones <= 0:
		luck_chk.button_pressed = false
	luck_chk.text = "Şans Taşı kullan (+%%%d)   sende: %d" % [Items.LUCK_BONUS, stones]
	if sel < 0:
		orb.item_col = Color(0, 0, 0, 0)
		info.text = "Çantandan artı basmak istediğin eşyaya dokun.\n\n[color=#9aa3ad]+4'e kadar her zaman geçer.\n+5 ve sonrası şansa bağlı: tutmazsa [color=#ff6b6b]eşya yanar[/color].\nHer artı eşyanın özelliklerini %10 artırır.[/color]"
		go_btn.disabled = true
		return
	var it: Dictionary = hero.bag[sel]
	var r := int(it["rarity"])
	var p := int(it.get("plus", 0))
	orb.item_col = Items.rarity_color(r)
	var col := Items.rarity_color(r).to_html(false)
	var t := "[b][color=#%s]%s[/color][/b]\n" % [col, it["name"]]
	if p >= Items.PLUS_MAX:
		t += "Bu eşya en yüksek artıda (+%d)." % Items.PLUS_MAX
		info.text = t
		go_btn.disabled = true
		return
	var ch := chance(p, luck_chk.button_pressed)
	var key := Items.scroll_key(r)
	var have := int(hero.potions.get(key, 0))
	var chc := "#7dff8a" if ch >= 100 else ("#ffd23f" if ch >= 50 else "#ff6b6b")
	t += "+%d  →  [b]+%d[/b]     Başarı: [b][color=%s]%%%d[/color][/b]" % [p, p + 1, chc, ch]
	if luck_chk.button_pressed and int(Items.PLUS_CHANCE[p + 1]) < 100:
		t += "  [color=#7dffd0](Şans Taşı ile)[/color]"
	t += "\n"
	t += "Gerekli: [color=#%s]%s[/color]  (sende: %d)\n" % [col, Items.SCROLL_NAMES[r], have]
	var parts := []
	for k in Items.STAT_ORDER:
		if (it["stats"] as Dictionary).has(k):
			var now := int(it["stats"][k])
			var nxt := maxi(1, roundi(float(it.get("base", it["stats"])[k]) * (1.0 + Items.PLUS_STEP * (p + 1))))
			parts.append("%s %d→[color=#7dff8a]%d[/color]" % [Items.STAT_NAMES.get(k, k), now, nxt])
	t += "  ".join(parts)
	if ch < 100:
		t += "\n[color=#ff6b6b]Dikkat: tutmazsa eşya yanar![/color]"
	if have <= 0:
		t += "\n[color=#9aa3ad]Kağıdı Rün Ustası'ndan alabilirsin (Kağıt Al).[/color]"
	info.text = t
	go_btn.disabled = busy or have <= 0


## Başarı şansı; Şans Taşı yalnızca %100 olmayan basmalarda işe yarar.
func chance(p: int, luck: bool) -> int:
	var ch: int = Items.PLUS_CHANCE[p + 1]
	if luck and ch < 100:
		ch = mini(100, ch + Items.LUCK_BONUS)
	return ch


func _on_slot(slot: ItemSlot) -> void:
	if busy or slot.idx >= hero.bag.size():
		return
	sel = slot.idx
	msg_lbl.text = ""
	_fill_up()


func _upgrade() -> void:
	if busy or sel < 0 or sel >= hero.bag.size():
		return
	var it: Dictionary = hero.bag[sel]
	var p := int(it.get("plus", 0))
	var key := Items.scroll_key(int(it["rarity"]))
	if p >= Items.PLUS_MAX or int(hero.potions.get(key, 0)) <= 0:
		return
	var luck := luck_chk.button_pressed and int(Items.PLUS_CHANCE[p + 1]) < 100 and int(hero.potions.get(Items.LUCK_KEY, 0)) > 0
	var ch := chance(p, luck)
	hero.potions[key] = int(hero.potions[key]) - 1
	if luck:
		hero.potions[Items.LUCK_KEY] = int(hero.potions[Items.LUCK_KEY]) - 1
	busy = true
	go_btn.disabled = true
	_msg("Küre eşyayı yokluyor...", Color("#c9a6ff"))
	Ses.play("cast")
	var tw := create_tween()
	tw.tween_property(orb, "power", 1.0, ANIM_TIME)
	await tw.finished
	var ok := randi() % 100 < ch
	orb.power = 0.0
	orb.flash = 1.0
	if ok:
		Items.set_plus(it, p + 1)
		orb.flash_col = Color("#ffd23f")
		_msg("Başarılı! %s" % it["name"], Color("#ffd23f"))
		Ses.play("levelup")
	else:
		hero.bag.remove_at(sel)
		sel = -1
		orb.flash_col = Color("#ff3b3b")
		_msg("Tutmadı... %s yandı!" % it["name"], Color("#ff6b6b"))
		Ses.play("boss_die")
	busy = false
	game._save()
	_fill_up()


# ---------- kağıt al ----------
func _fill_buy() -> void:
	for c in buy_box.get_children():
		c.queue_free()
	var note := _lbl("Her kağıt yalnızca kendi kalitesindeki eşyaya basılır (Efsanevi eşyaya Efsanevi kağıt).", 18, Color(1, 1, 1, 0.65))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	buy_box.add_child(note)
	for r in 5:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", _sb(Color(1, 1, 1, 0.05), 10))
		buy_box.add_child(row)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		row.add_child(hb)
		var ic := ColorRect.new()
		ic.color = Items.rarity_color(r)
		ic.custom_minimum_size = Vector2(16, 44)
		hb.add_child(ic)
		var nl := _lbl("%s\nsende: %d" % [Items.SCROLL_NAMES[r], int(hero.potions.get(Items.scroll_key(r), 0))], 19, Items.rarity_color(r))
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(nl)
		var price: int = Items.SCROLL_PRICE[r]
		for n in [1, 5]:
			var b: Button = game._btn("%d al · %d altın" % [n, price * n], Color("#2f8f8a"))
			b.custom_minimum_size = Vector2(220, 52)
			b.disabled = hero.gold < price * n
			b.pressed.connect(_buy.bind(r, n))
			hb.add_child(b)
	_luck_row()


func _luck_row() -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _sb(Color(0.3, 1, 0.8, 0.08), 10))
	buy_box.add_child(row)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	row.add_child(hb)
	var ic := ColorRect.new()
	ic.color = Color("#7dffd0")
	ic.custom_minimum_size = Vector2(16, 44)
	hb.add_child(ic)
	var nl := _lbl("Şans Taşı  (+%%%d başarı, +5 ve sonrası)\nsende: %d" % [Items.LUCK_BONUS, int(hero.potions.get(Items.LUCK_KEY, 0))], 19, Color("#7dffd0"))
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(nl)
	for n in [1, 5]:
		var b: Button = game._btn("%d al · %d altın" % [n, Items.LUCK_PRICE * n], Color("#2f8f8a"))
		b.custom_minimum_size = Vector2(220, 52)
		b.disabled = hero.gold < Items.LUCK_PRICE * n
		b.pressed.connect(_buy.bind(-1, n))
		hb.add_child(b)


func _buy(r: int, n: int) -> void:
	var cost: int = (Items.LUCK_PRICE if r < 0 else Items.SCROLL_PRICE[r]) * n
	if hero.gold < cost:
		Ses.play("ui_error")
		return
	hero.gold -= cost
	var key := Items.LUCK_KEY if r < 0 else Items.scroll_key(r)
	hero.potions[key] = int(hero.potions.get(key, 0)) + n
	Ses.play("buy")
	_msg("%d × %s alındı" % [n, "Şans Taşı" if r < 0 else Items.SCROLL_NAMES[r]], Color("#7dff8a"))
	game._save()
	_gold()
	_fill_buy()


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
