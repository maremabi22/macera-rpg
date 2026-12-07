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

const GOLD := Color("#ffd23f")


func _ready() -> void:
	font = ThemeDB.fallback_font
	panel_sb = StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.07, 0.09, 0.14, 0.78)
	panel_sb.set_corner_radius_all(16)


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


func _draw() -> void:
	if game == null or not game.playing:
		return
	var cam: Camera3D = game.cam
	var hero: Hero = game.hero
	# yaratık isimleri ve can barları
	for m in game.monsters:
		if not m.is_alive():
			continue
		var wp: Vector3 = m.position + Vector3(0, m.top_h() + 0.35, 0)
		if wp.distance_to(hero.position) > 26.0 or cam.is_position_behind(wp):
			continue
		var sp := cam.unproject_position(wp)
		var col := Color.WHITE
		if m.elite:
			col = GOLD
		elif m.level >= hero.level + 3:
			col = Color("#ff6b6b")
		_text_c(sp + Vector2(0, -12), "%s  Sv.%d" % [m.display_name, m.level], 16, col)
		if m.hp < m.max_hp:
			_bar(sp + Vector2(-32, -4), Vector2(64, 8), m.hp / m.max_hp, Color("#e74c3c"))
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


func _hud(h: Hero) -> void:
	var x := 36.0
	var y := 18.0
	panel_sb.draw(get_canvas_item(), Rect2(x, y, 340, 112))
	_text_l(Vector2(x + 18, y + 34), h.hero_name, 22, Color.WHITE)
	var lv := "Sv. %d" % h.level
	var lw := font.get_string_size(lv, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_text_l(Vector2(x + 322 - lw, y + 34), lv, 22, GOLD)
	_bar(Vector2(x + 18, y + 48), Vector2(304, 22), h.hp / h.max_hp(), Color("#e74c3c"))
	_text_c(Vector2(x + 170, y + 66), "%d / %d" % [ceili(h.hp), int(h.max_hp())], 16, Color.WHITE)
	_bar(Vector2(x + 18, y + 80), Vector2(304, 18), float(h.xp) / h.xp_need(), Color("#4aa3ff"))
	_text_c(Vector2(x + 170, y + 95), "EXP %d / %d" % [h.xp, h.xp_need()], 14, Color.WHITE)
	_text_c(Vector2(size.x / 2, 36), "Yeşil Çayır", 20, Color(1, 1, 1, 0.85))


func _controls() -> void:
	var base: Vector2 = game.joy_origin if game.joy_index >= 0 else Vector2(180, size.y - 170)
	draw_circle(base, 78, Color(1, 1, 1, 0.12))
	draw_arc(base, 78, 0, TAU, 48, Color(1, 1, 1, 0.4), 3, true)
	draw_circle(base + game.joy_vec * 78.0, 34, Color(1, 1, 1, 0.5))
	var ac: Vector2 = game.attack_center()
	var held: bool = game.atk_held
	draw_circle(ac, 80, Color(0.85, 0.25, 0.2, 0.95 if held else 0.75))
	draw_arc(ac, 80, 0, TAU, 48, Color(1, 0.9, 0.6, 0.9), 4, true)
	draw_line(ac + Vector2(-20, 14), ac + Vector2(22, -28), Color.WHITE, 9)
	draw_line(ac + Vector2(-28, 2), ac + Vector2(-8, 22), GOLD, 8)
	draw_line(ac + Vector2(-22, 16), ac + Vector2(-34, 28), Color("#6b4423"), 8)
	_text_c(ac + Vector2(0, 52), "Saldır", 20, Color.WHITE)


func _bar(pos: Vector2, sz: Vector2, frac: float, col: Color) -> void:
	draw_rect(Rect2(pos, sz), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(pos, Vector2(sz.x * clampf(frac, 0.0, 1.0), sz.y)), col)

func _text_l(pos: Vector2, text: String, fs: int, col: Color) -> void:
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, col.a * 0.8))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func _text_c(pos: Vector2, text: String, fs: int, col: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	_text_l(pos - Vector2(w / 2.0, 0), text, fs, col)
