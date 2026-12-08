extends Control
class_name Overlay
## Ekran üstü çizimler: can/EXP barları, yaratık isimleri, hasar sayıları, joystick ve Saldır tuşu.

var game
var pops: Array = []
var big_t := 0.0
var big_title := ""
var big_sub := ""
var big_col := Color.WHITE
var notes: Array = []
var region_t := 0.0
var region_name := ""
var region_sub := ""
var font: Font
var panel_sb: StyleBoxFlat
var minimap: Control
const MINI := 180.0

const GOLD := Color("#ffd23f")


func _ready() -> void:
	font = ThemeDB.fallback_font
	panel_sb = StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.07, 0.09, 0.14, 0.78)
	panel_sb.set_corner_radius_all(16)
	# mini harita (sağ üstte, çanta tuşunun altında)
	minimap = Control.new()
	minimap.clip_contents = true
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.anchor_left = 1.0
	minimap.anchor_right = 1.0
	minimap.offset_left = -36 - MINI
	minimap.offset_right = -36
	minimap.offset_top = 96
	minimap.offset_bottom = 96 + MINI
	add_child(minimap)
	minimap.draw.connect(_draw_minimap)


func minimap_rect() -> Rect2:
	return minimap.get_global_rect().grow(10)


func _draw_minimap() -> void:
	if game == null or not game.playing:
		return
	var h: Hero = game.hero
	var sz := minimap.size
	minimap.draw_rect(Rect2(Vector2.ZERO, sz), Color(0, 0, 0, 0.6))
	MapDraw.draw(minimap, game, sz / 2.0, sz.x / 2.0 / 38.0, Vector2(h.position.x, h.position.z), true)
	minimap.draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 1, 1, 0.55), false, 3.0)
	var t := "Harita"
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	minimap.draw_rect(Rect2(Vector2(sz.x - w - 14, sz.y - 24), Vector2(w + 14, 24)), Color(0, 0, 0, 0.6))
	minimap.draw_string(font, Vector2(sz.x - w - 7, sz.y - 7), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)


func pop_text(p: Vector3, text: String, col: Color, big: bool) -> void:
	pops.append({"p": p, "text": text, "col": col, "t": 0.0, "big": big})

func level_up(n: int) -> void:
	banner("SEVİYE ATLADIN!", "Seviye %d  ·  Can, saldırı ve savunma arttı" % n, GOLD)

func banner(title: String, sub: String, col: Color) -> void:
	big_title = title
	big_sub = sub
	big_col = col
	big_t = 2.8

func notify(text: String, col: Color) -> void:
	notes.append({"text": text, "col": col, "t": 0.0})
	if notes.size() > 4:
		notes.pop_front()

func show_region(a: String, b: String) -> void:
	region_name = a
	region_sub = b
	region_t = 4.0


func _process(dt: float) -> void:
	for p in pops:
		p["t"] += dt
	pops = pops.filter(func(p): return p["t"] < 1.0)
	big_t -= dt
	for n in notes:
		n["t"] += dt
	notes = notes.filter(func(n): return n["t"] < 3.0)
	region_t -= dt
	queue_redraw()
	minimap.queue_redraw()


func _draw() -> void:
	if game == null or not game.playing:
		return
	var cam: Camera3D = game.cam
	var hero: Hero = game.hero
	# yaratık isimleri ve can barları
	for m in game.monsters:
		if not m.is_alive() or (m.is_boss and m == game.boss):
			continue
		var wp: Vector3 = m.position + Vector3(0, m.top_h() + 0.35, 0)
		if wp.distance_to(hero.position) > 26.0 or cam.is_position_behind(wp):
			continue
		var sp := cam.unproject_position(wp)
		var col := Color.WHITE
		if m.is_boss:
			col = Color("#ff9a2e")
		elif m.elite:
			col = GOLD
		elif m.level >= hero.level + 3:
			col = Color("#ff6b6b")
		_text_c(sp + Vector2(0, -12), "%s  Sv.%d" % [m.display_name, m.level], 16, col)
		if m.stun_t > 0.0:
			_text_c(sp + Vector2(0, -34), "Sersem", 16, GOLD)
		if not m.is_boss and (m.hp < m.max_hp or wp.distance_to(hero.position) < 14.0):
			# bar genişliği canavarın gücüne göre: elitler geniş, sayı her zaman yazılı
			var w := 96.0 if m.elite else 74.0
			_bar(sp + Vector2(-w / 2, -4), Vector2(w, 11), m.hp / m.max_hp, Color("#e74c3c"))
			_text_c(sp + Vector2(0, 6), "%d / %d" % [ceili(m.hp), ceili(m.max_hp)], 11, Color.WHITE)
	# uçan hasar yazıları
	for p in pops:
		var wp: Vector3 = p["p"] + Vector3(0, float(p["t"]) * 1.3, 0)
		if cam.is_position_behind(wp):
			continue
		var c: Color = p["col"]
		c.a = 1.0 - float(p["t"])
		_text_c(cam.unproject_position(wp), p["text"], 32 if p["big"] else 24, c)
	_hud(hero)
	_controls()
	_boss_bar(hero)
	if big_t > 0.0:
		var a := clampf(big_t, 0.0, 1.0)
		var cy := size.y * 0.32
		_text_c(Vector2(size.x / 2, cy), big_title, 58, Color(big_col, a))
		_text_c(Vector2(size.x / 2, cy + 46), big_sub, 24, Color(1, 1, 1, a))
	for i in notes.size():
		var n: Dictionary = notes[i]
		var c: Color = n["col"]
		c.a = clampf(3.0 - float(n["t"]), 0.0, 1.0)
		_text_c(Vector2(size.x / 2, size.y * 0.62 + i * 32), n["text"], 22, c)
	if region_t > 0.0:
		var a := clampf(region_t, 0.0, 1.0)
		_text_c(Vector2(size.x / 2, size.y * 0.22), region_name, 50, Color(1, 1, 1, a))
		_text_c(Vector2(size.x / 2, size.y * 0.22 + 38), region_sub, 24, Color(0.85, 0.95, 0.8, a))


func _boss_bar(h: Hero) -> void:
	var b: Monster = game.boss
	if b == null or not is_instance_valid(b) or not b.is_alive():
		return
	if Vector2(b.position.x - h.position.x, b.position.z - h.position.z).length() > 24.0:
		return
	var w := minf(560.0, size.x - 840.0)
	var x := (size.x - w) / 2.0
	_text_c(Vector2(size.x / 2, 72), "%s  ·  Sv. %d" % [b.display_name, b.level], 24, Color("#ff9a2e"))
	_bar(Vector2(x, 82), Vector2(w, 18), b.hp / b.max_hp, Color("#d8342a"))
	_text_c(Vector2(size.x / 2, 97), "%d / %d" % [ceili(b.hp), int(b.max_hp)], 14, Color.WHITE)


func _hud(h: Hero) -> void:
	var x := 36.0
	var y := 18.0
	panel_sb.draw(get_canvas_item(), Rect2(x, y, 340, 166))
	_text_l(Vector2(x + 18, y + 34), h.hero_name, 22, Color.WHITE)
	var cn: String = h.cdata()["name"]
	var nw := font.get_string_size(h.hero_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	if h.gm:
		_text_l(Vector2(x + 26 + nw, y + 33), "[GM]", 17, Color("#c98bff"))
	else:
		_text_l(Vector2(x + 26 + nw, y + 33), cn, 16, h.cdata()["col"])
	var lv := "Sv. %d" % h.level
	var lw := font.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_text_l(Vector2(x + 322 - lw, y + 34), lv, 22, GOLD)
	_bar(Vector2(x + 18, y + 48), Vector2(304, 22), h.hp / h.max_hp(), Color("#e74c3c"))
	_text_c(Vector2(x + 170, y + 66), "%d / %d" % [ceili(h.hp), int(h.max_hp())], 16, Color.WHITE)
	_bar(Vector2(x + 18, y + 78), Vector2(304, 20), h.mana / h.max_mana(), Color("#3a6cf0"))
	_text_c(Vector2(x + 170, y + 94), "Mana %d / %d" % [int(h.mana), int(h.max_mana())], 14, Color.WHITE)
	_bar(Vector2(x + 18, y + 106), Vector2(304, 18), float(h.xp) / h.xp_need(), Color("#b98bff"))
	if h.level >= Hero.MAX_LEVEL:
		_text_c(Vector2(x + 170, y + 121), "EN YÜKSEK SEVİYE", 14, Color.WHITE)
	else:
		_text_c(Vector2(x + 170, y + 121), "EXP %%%.2f" % (100.0 * h.xp / h.xp_need()), 14, Color.WHITE)
	_quest_tracker(Vector2(x, y + 176))
	draw_coin(self, Vector2(x + 30, y + 146), 9.0)
	_text_l(Vector2(x + 46, y + 153), "%d altın" % h.gold, 18, GOLD)
	_text_c(Vector2(size.x / 2, 36), game.ZONES[game.zone]["name"], 20, Color(1, 1, 1, 0.85))


## Sol tarafta aktif görevler.
func _quest_tracker(pos: Vector2) -> void:
	var lines: Array = game.quest_lines()
	if lines.is_empty():
		return
	var h := 12.0 + lines.size() * 24.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.09, 0.14, 0.6)
	sb.set_corner_radius_all(12)
	sb.draw(get_canvas_item(), Rect2(pos, Vector2(340, h)))
	var yy := pos.y + 26.0
	for ln in lines:
		_text_l(Vector2(pos.x + 14, yy), ln[0], 17, ln[1])
		yy += 24.0


func _controls() -> void:
	var base: Vector2 = game.joy_origin if game.joy_index >= 0 else Vector2(180, size.y - 170)
	draw_circle(base, 78, Color(1, 1, 1, 0.12))
	draw_arc(base, 78, 0, TAU, 48, Color(1, 1, 1, 0.4), 3, true)
	draw_circle(base + game.joy_vec * 78.0, 34, Color(1, 1, 1, 0.5))
	var ac: Vector2 = game.attack_center()
	var held: bool = game.atk_held
	draw_circle(ac, 80, Color(0.85, 0.25, 0.2, 0.95 if held else 0.75))
	draw_arc(ac, 80, 0, TAU, 48, Color(1, 0.9, 0.6, 0.9), 4, true)
	match game.hero.cls:
		"buyucu", "destek":  # asa ve parlayan top
			var oc: Color = game.hero.cdata()["bolt"]
			draw_line(ac + Vector2(-24, 28), ac + Vector2(12, -14), Color("#8a5a2b"), 7)
			draw_circle(ac + Vector2(17, -20), 14, oc)
			draw_circle(ac + Vector2(17, -20), 7, Color.WHITE)
		"suikastci":  # çapraz iki hançer
			for sx in [-1.0, 1.0]:
				draw_line(ac + Vector2(-18 * sx, 18), ac + Vector2(16 * sx, -22), Color.WHITE, 6)
				draw_line(ac + Vector2(-22 * sx, 10), ac + Vector2(-10 * sx, 22), GOLD, 5)
		_:
			draw_line(ac + Vector2(-20, 14), ac + Vector2(22, -28), Color.WHITE, 9)
			draw_line(ac + Vector2(-28, 2), ac + Vector2(-8, 22), GOLD, 8)
			draw_line(ac + Vector2(-22, 16), ac + Vector2(-34, 28), Color("#6b4423"), 8)
	_text_c(ac + Vector2(0, 52), "Saldır", 20, Color.WHITE)
	for i in 3:
		_skill_btn(i)
	for i in 3:
		_potion_btn(i)


func _potion_btn(i: int) -> void:
	var c: Vector2 = game.potion_center(i)
	var p: String = game.POTION_KEYS[i]
	var n := int(game.hero.potions.get(p, 0))
	var cd: float = game.potion_cd
	draw_circle(c, 34, Color(0.1, 0.12, 0.18, 0.75))
	draw_arc(c, 34, 0, TAU, 32, Color(1, 1, 1, 0.35 if n > 0 else 0.15), 2, true)
	draw_potion(self, p, c + Vector2(0, -2), 0.72 if n > 0 else 0.6)
	if n <= 0:
		draw_circle(c, 34, Color(0, 0, 0, 0.45))
	elif cd > 0.0 and p != "parsomen":
		draw_circle(c, 34, Color(0, 0, 0, 0.4))
	# adet rozeti
	draw_circle(c + Vector2(24, 22), 13, Color("#1b1f2a"))
	_text_c(c + Vector2(24, 28), str(n), 16, Color.WHITE if n > 0 else Color(1, 1, 1, 0.5))


## Altın para simgesi.
func draw_coin(ci: CanvasItem, c: Vector2, r: float) -> void:
	ci.draw_circle(c, r, Color("#e8a91c"))
	ci.draw_circle(c, r * 0.72, GOLD)
	ci.draw_rect(Rect2(c - Vector2(r * 0.15, r * 0.45), Vector2(r * 0.3, r * 0.9)), Color("#e8a91c"))


## İksir şişesi ya da parşömen simgesi (dükkânda da kullanılır).
func draw_potion(ci: CanvasItem, p: String, c: Vector2, k: float) -> void:
	if p == "parsomen":
		ci.draw_rect(Rect2(c + Vector2(-18, -14) * k, Vector2(36, 28) * k), Color("#efe0b8"))
		for sx in [-1.0, 1.0]:
			ci.draw_circle(c + Vector2(20 * sx, 0) * k, 7 * k, Color("#c9b183"))
		ci.draw_circle(c, 6 * k, Color("#a070ff"))
		return
	var col := Color("#e8443a") if p == "can" else Color("#3a7cf0")
	ci.draw_circle(c + Vector2(0, 8) * k, 18 * k, col)
	ci.draw_rect(Rect2(c + Vector2(-6, -20) * k, Vector2(12, 16) * k), col.lightened(0.2))
	ci.draw_rect(Rect2(c + Vector2(-8, -26) * k, Vector2(16, 7) * k), Color("#8a5a2b"))
	ci.draw_circle(c + Vector2(-6, 3) * k, 5 * k, Color(1, 1, 1, 0.55))


func _skill_btn(i: int) -> void:
	var c: Vector2 = game.skill_center(i)
	var sk: Dictionary = game.skills()[i]
	var h: Hero = game.hero
	var locked := h.level < int(sk["lvl"])
	var cd: float = game.skill_cd[i]
	var r := 46.0
	draw_circle(c, r, Color(0.25, 0.26, 0.32, 0.7) if locked else Color(0.16, 0.3, 0.7, 0.88))
	draw_arc(c, r, 0, TAU, 40, Color(1, 1, 1, 0.25) if locked else Color(0.7, 0.85, 1.0, 0.95), 3, true)
	if locked:
		_text_c(c + Vector2(0, 8), "Sv.%d" % int(sk["lvl"]), 20, Color(1, 1, 1, 0.6))
		return
	_skill_icon(str(sk["id"]), c, Color.WHITE)
	if cd > 0.0:
		var frac: float = cd / float(sk["cd"])
		var pts := PackedVector2Array([c])
		var n := 28
		for k in n + 1:
			var a := -PI / 2.0 + TAU * frac * float(k) / n
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		if frac > 0.02:
			draw_colored_polygon(pts, Color(0, 0, 0, 0.6))
		_text_c(c + Vector2(0, 10), str(ceili(cd)), 28, Color.WHITE)
	elif h.mana < float(sk["mana"]):
		draw_circle(c, r, Color(0, 0, 0.15, 0.55))


func _skill_icon(id: String, c: Vector2, col: Color) -> void:
	match id:
		"spin":  # dönen ok
			draw_arc(c, 20, -PI * 0.2, PI * 1.35, 24, col, 6, true)
			var tip := c + Vector2(cos(-PI * 0.2), sin(-PI * 0.2)) * 20
			draw_colored_polygon(PackedVector2Array([tip + Vector2(-8, -10), tip + Vector2(10, -4), tip + Vector2(-2, 10)]), col)
		"dash":  # ileri oklar
			for k in 3:
				var x := -16.0 + k * 13.0
				draw_polyline(PackedVector2Array([c + Vector2(x, -13), c + Vector2(x + 11, 0), c + Vector2(x, 13)]), col, 5, true)
		"slam":  # yere vuruş
			draw_line(c + Vector2(0, -22), c + Vector2(0, 4), col, 6)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 0), c + Vector2(10, 0), c + Vector2(0, 12)]), col)
			draw_line(c + Vector2(-24, 18), c + Vector2(24, 18), col, 5)
			draw_line(c + Vector2(-20, 8), c + Vector2(-28, 2), col, 3)
			draw_line(c + Vector2(20, 8), c + Vector2(28, 2), col, 3)
		"fire":  # alev
			draw_circle(c + Vector2(0, 6), 13, Color("#ff7a2a"))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 4), c + Vector2(0, -24), c + Vector2(13, 4)]), Color("#ff7a2a"))
			draw_circle(c + Vector2(0, 8), 7, Color("#ffd23f"))
		"ice":  # kar tanesi
			for k in 3:
				var a := k * PI / 3.0
				var d := Vector2(cos(a), sin(a)) * 22
				draw_line(c - d, c + d, Color("#bff0ff"), 5)
			draw_circle(c, 6, Color.WHITE)
		"meteor":  # düşen taşlar
			for k in 3:
				var p := c + Vector2(-12 + k * 12, -8 + k * 6)
				draw_line(p + Vector2(-12, -12), p, Color("#ffb060"), 4)
				draw_circle(p, 6, Color("#ff7a2a"))
		"shadow":  # gölge ve ok
			draw_circle(c + Vector2(-8, 0), 12, Color("#8a6cff"))
			draw_polyline(PackedVector2Array([c + Vector2(4, -12), c + Vector2(18, 0), c + Vector2(4, 12)]), col, 5, true)
		"knives":  # yelpaze bıçaklar
			for k in 5:
				var a := -PI / 2.0 + (k - 2) * 0.35
				draw_line(c + Vector2(0, 14), c + Vector2(0, 14) + Vector2(cos(a), sin(a)) * 30, col, 4)
		"stealth":  # yarım ay pelerin
			draw_circle(c, 18, Color("#b9a6ff"))
			draw_circle(c + Vector2(8, -5), 16, Color(0.16, 0.3, 0.7))
		"heal":  # artı işareti
			draw_rect(Rect2(c - Vector2(6, 20), Vector2(12, 40)), Color("#6dff8a"))
			draw_rect(Rect2(c - Vector2(20, 6), Vector2(40, 12)), Color("#6dff8a"))
		"shield":  # kalkan
			draw_colored_polygon(PackedVector2Array([c + Vector2(-17, -18), c + Vector2(17, -18), c + Vector2(15, 4), c + Vector2(0, 22), c + Vector2(-15, 4)]), Color("#ffe28a"))
			draw_line(c + Vector2(0, -14), c + Vector2(0, 16), Color(0.16, 0.3, 0.7), 4)
		"holy":  # ışın patlaması
			for k in 8:
				var a := k * TAU / 8.0
				draw_line(c + Vector2(cos(a), sin(a)) * 9, c + Vector2(cos(a), sin(a)) * 22, Color("#ffe28a"), 4)
			draw_circle(c, 8, Color.WHITE)


func _bar(pos: Vector2, sz: Vector2, frac: float, col: Color) -> void:
	draw_rect(Rect2(pos, sz), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(pos, Vector2(sz.x * clampf(frac, 0.0, 1.0), sz.y)), col)

func _text_l(pos: Vector2, text: String, fs: int, col: Color) -> void:
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, col.a * 0.8))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func _text_c(pos: Vector2, text: String, fs: int, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_text_l(pos - Vector2(w / 2.0, 0), text, fs, col)
