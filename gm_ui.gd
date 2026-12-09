extends Control
class_name GMUI
## Game Master paneli: güçler, karakter, eşya, ışınlanma, canavar çağırma/temizleme.

var game
var power_btns := {}       # güç adı → düğme
var mob_lbl: Label
var mob_i := 0
var info: Label
var look_btn: Button
const MOBS := ["sumuk", "tavsan", "mantar", "kaplumbaga", "kurt", "orumcek", "zmantar", "kral_sumuk", "kralice"]
const POWERS := [["gm_god", "Ölümsüzlük"], ["gm_oneshot", "Tek vuruş"], ["gm_fast", "Hızlı koşu"], ["fly", "Uçuş"]]
const PURPLE := Color("#7b3fe4")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.06, 0.4)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.05, 0.16, 0.96)
	sb.border_color = Color("#b07bff")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(20)
	sb.set_content_margin_all(20)
	sb.shadow_color = Color(0.45, 0.2, 1.0, 0.35)
	sb.shadow_size = 18
	panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	vb.add_child(game._lbl("Game Master Paneli", 30, Color("#d9b8ff")))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 22)
	vb.add_child(cols)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.custom_minimum_size = Vector2(500, 0)
	cols.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.custom_minimum_size = Vector2(500, 0)
	cols.add_child(right)

	# --- güçler ---
	left.add_child(_head("Güçler"))
	var pg := _grid(left)
	for p in POWERS:
		var b := _b(p[1], PURPLE)
		b.pressed.connect(_toggle.bind(p[0]))
		pg.add_child(b)
		power_btns[p[0]] = b
	# --- karakter ---
	left.add_child(_head("Karakter"))
	var kg := _grid(left)
	look_btn = _b("GM görünümü", PURPLE)
	look_btn.pressed.connect(func():
		game.set_gm_look(not game.gm_look)
		_say("GM görünümü açıldı." if game.gm_look else "GM görünümü kapandı: kendi karakterinle oynuyorsun. Panel ve komutlar sende kalır.")
		refresh())
	kg.add_child(look_btn)
	_add(kg, "Seviye +1", Color("#3a8ee6"), _level.bind(1))
	_add(kg, "Seviye +5", Color("#3a8ee6"), _level.bind(5))
	_add(kg, "+10.000 altın", Color("#c99a1c"), _gold)
	_add(kg, "Can, mana, iksir doldur", Color("#2f9a5a"), _refill)
	_add(kg, "Efsanevi eşya seti", Color("#d0731c"), _items)
	_add(kg, "Tüm evcil hayvanlar", Color("#c2549a"), _pets)

	# --- ışınlanma ---
	right.add_child(_head("Işınlan"))
	var tg := _grid(right)
	for z in ["cayir", "orman", "dag", "magara", "yuva", "buzmagara", "ada"]:
		_add(tg, str(game.ZONES[z]["name"]), Color("#2f6f8f"), _teleport.bind(z))
	# --- canavarlar ---
	right.add_child(_head("Canavarlar"))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	right.add_child(hb)
	var prev := _b("◀", Color("#3a4152"))
	prev.custom_minimum_size = Vector2(64, 54)
	prev.pressed.connect(_mob_step.bind(-1))
	hb.add_child(prev)
	mob_lbl = game._lbl("", 22, Color("#ffd23f"))
	mob_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(mob_lbl)
	var nxt := _b("▶", Color("#3a8ee6"))
	nxt.custom_minimum_size = Vector2(64, 54)
	nxt.pressed.connect(_mob_step.bind(1))
	hb.add_child(nxt)
	var mg := _grid(right)
	_add(mg, "Yanıma çağır", Color("#8a3a3a"), _summon)
	_add(mg, "Bölgeyi temizle", Color("#5a2a6a"), _clear)
	info = game._lbl("", 18, Color(0.75, 0.8, 1.0))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size = Vector2(500, 50)
	right.add_child(info)
	var bot := _grid(right)
	_add(bot, "Komut yaz  /", Color("#5a2fb0"), func(): game.close_gm(); game.open_console())
	_add(bot, "Kapat", Color("#3a4152"), game.close_gm)
	refresh()


func _head(t: String) -> Label:
	var l: Label = game._lbl(t, 20, Color("#b8a2ff"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l

func _grid(parent: Control) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 8)
	parent.add_child(g)
	return g

func _b(t: String, col: Color) -> Button:
	var b: Button = game._btn(t, col)
	b.custom_minimum_size = Vector2(245, 54)
	b.add_theme_font_size_override("font_size", 20)
	return b

func _add(g: GridContainer, t: String, col: Color, cb: Callable) -> void:
	var b := _b(t, col)
	b.pressed.connect(cb)
	g.add_child(b)


func _say(t: String) -> void:
	info.text = t
	Ses.play("coin", -4.0)


func _toggle(key: String) -> void:
	var h: Hero = game.hero
	h.set(key, not bool(h.get(key)))
	refresh()


func _level(n: int) -> void:
	game.gm_level(n)
	_say("Seviye %d oldun." % game.hero.level)

func _gold() -> void:
	game.hero.gold += 10000
	_say("10.000 altın eklendi. Toplam: %d" % game.hero.gold)

func _refill() -> void:
	game.gm_refill()
	_say("Can, mana ve iksirler dolduruldu.")

func _items() -> void:
	var n: int = game.gm_items()
	_say("%d efsanevi eşya çantana kondu." % n if n > 0 else "Çantan dolu! Önce yer aç.")

func _pets() -> void:
	game.gm_pets()
	_say("Tüm evcil hayvanlar senin, seviyeleri seninle aynı.")

func _teleport(z: String) -> void:
	game.close_gm()
	if z != game.zone:
		game._travel(z)

func _mob_step(d: int) -> void:
	mob_i = posmod(mob_i + d, MOBS.size())
	refresh()

func _summon() -> void:
	game.gm_summon(MOBS[mob_i])
	_say("%s yanına çağrıldı." % Monster.NAMES[MOBS[mob_i]])

func _clear() -> void:
	var n: int = game.gm_clear()
	_say("%d canavar silindi. Bölge değişince geri gelirler." % n)


func refresh() -> void:
	if game.hero == null:
		return
	for k in power_btns:
		var on := bool(game.hero.get(k))
		var b: Button = power_btns[k]
		var nm := ""
		for p in POWERS:
			if p[0] == k:
				nm = p[1]
		b.text = "%s: %s" % [nm, "Açık" if on else "Kapalı"]
		game._paint_btn(b, Color("#7b3fe4") if on else Color("#3a3550"))
	look_btn.text = "GM görünümü: %s" % ("Açık" if game.gm_look else "Kapalı")
	game._paint_btn(look_btn, Color("#7b3fe4") if game.gm_look else Color("#3a3550"))
	mob_lbl.text = Monster.NAMES[MOBS[mob_i]]
