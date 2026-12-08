extends RefCounted
class_name MapDraw
## Haritayı çizer. Mini harita ve büyük harita aynı kodu kullanır.
## c: ekrandaki merkez, scale: 1 metre kaç piksel, origin: merkezdeki dünya noktası (x, z)

const GATE_COL := Color("#b07cff")


static func draw(ci: CanvasItem, game, c: Vector2, scale: float, origin: Vector2, mini: bool) -> void:
	var z: Dictionary = game.ZONES[game.zone]
	var hero: Hero = game.hero
	var to_s := func(w: Vector2) -> Vector2: return c + (w - origin) * scale
	var center: Vector2 = to_s.call(Vector2.ZERO)
	var wr: float = game.WORLD_R * scale
	if game.zone == "ada":
		# deniz, kumsal ve ada
		ci.draw_rect(Rect2(c - Vector2(2000, 2000), Vector2(4000, 4000)), Color("#2f6f9f"))
		ci.draw_circle(center, (Island.R + 3.0) * scale, Color("#e6d29a"))
		ci.draw_circle(center, Island.R * scale, Color(z["ground"]).darkened(0.05))
		ci.draw_line(to_s.call(Vector2(0, Island.R - 2.0)), to_s.call(Vector2(0, 41.5)), Color("#9a6a3a"), maxf(3.0, 2.0 * scale))
		for id in Island.PLOT_ORDER:
			if game.island.unlocked(id):
				var pp: Vector2 = to_s.call(Island.PLOTS[id]["pos"])
				var hs := maxf(5.0, (6.0 if Island.PLOTS[id]["kind"] == "field" else 4.5) * scale)
				var col := Color("#7a5230") if Island.PLOTS[id]["kind"] == "field" else Color("#c2563f")
				if not game.island.built(id):
					col = Color(1.0, 0.85, 0.3, 0.55)
				ci.draw_rect(Rect2(pp - Vector2(hs, hs) / 2.0, Vector2(hs, hs)), col)
				if not mini:
					_label(ci, pp + Vector2(0, -hs / 2.0 - 8), Island.PLOTS[id]["name"], 16, Color("#e8f5d0"))
	elif game.walk.is_empty():
		# zemin ve sınırdaki orman
		ci.draw_circle(center, wr + 20.0 * scale, Color(z["patch"]).darkened(0.45))
		ci.draw_circle(center, wr, Color(z["ground"]).darkened(0.1))
	if game.zone != "ada" and not game.walk.is_empty():
		# zindan: odalar ve koridorlar
		var fl := Color(z["dirt"]).lightened(0.15)
		for w in game.walk:
			if w[0] == "c":
				ci.draw_circle(to_s.call(w[1]), float(w[2]) * scale, fl)
			else:
				var a: Vector2 = to_s.call(w[1])
				var b: Vector2 = to_s.call(w[2])
				ci.draw_line(a, b, fl, float(w[3]) * 2.0 * scale)
				ci.draw_circle(a, float(w[3]) * scale, fl)
				ci.draw_circle(b, float(w[3]) * scale, fl)
	# yollar ve meydan
	var dirt := Color(z["dirt"]).lightened(0.1)
	for pts in game.roads:
		var sp := PackedVector2Array()
		for q in pts:
			sp.append(to_s.call(q))
		ci.draw_polyline(sp, dirt, maxf(2.0, 3.2 * scale))
	# kale surları ve kuleler
	if game.castle_on:
		var S: float = game.CASTLE_S
		var cs := PackedVector2Array()
		for i in 5:
			var a: float = game.CASTLE_ROT + PI / 4 + i * PI / 2
			cs.append(to_s.call(Vector2(sin(a), cos(a)) * S * sqrt(2.0)))
		ci.draw_polyline(cs, Color("#8d8a94"), maxf(2.0, 2.4 * scale))
		for i in 4:
			ci.draw_circle(cs[i], maxf(3.0, 2.6 * scale), Color("#5f7fb8"))
	if game.walk.is_empty():
		ci.draw_circle(center, (11.0 if game.zone == "cayir" else 8.0) * scale, dirt)
	# canavar avlanma alanları (çember yok, büyük haritada sadece adı)
	for cp in game.camps:
		var cs: Vector2 = to_s.call(cp["c"])
		if not mini:
			_label(ci, cs, "%s Sv.%d-%d" % [cp["name"], cp["lv"][0], cp["lv"][1]], 14, Color("#ffd9a0"))
	# evler
	for h in game.map_houses:
		var hp: Vector2 = to_s.call(h)
		var hs := maxf(4.0, 3.6 * scale)
		ci.draw_rect(Rect2(hp - Vector2(hs, hs) / 2.0, Vector2(hs, hs)), Color("#c2563f"))
	# tüccarlar (altın para)
	for mp in game.merchants:
		var sp: Vector2 = to_s.call(Vector2(mp.x, mp.z))
		var cr := 6.0 if mini else 8.0
		ci.draw_circle(sp, cr + 1.5, Color.BLACK)
		ci.draw_circle(sp, cr, Color("#ffd23f"))
		ci.draw_circle(sp, cr * 0.5, Color("#e8a91c"))
		if not mini:
			_label(ci, sp + Vector2(0, -cr - 8), "Tüccar", 18, Color("#ffd23f"))
	# görev verenler ("!" yeni görev)
	for n in game.npcs:
		var np: Vector3 = n["pos"]
		var sp: Vector2 = to_s.call(Vector2(np.x, np.z))
		var mk: String = game.npc_mark(n["id"])
		var cr := 6.0 if mini else 8.0
		ci.draw_circle(sp, cr + 1.5, Color.BLACK)
		ci.draw_circle(sp, cr, Color("#5b8cff"))
		if mk == "!" or mk == "?!":
			_label(ci, sp + Vector2(0, 7), "!", 20 if mini else 24, Color("#ffd23f"))
		if not mini:
			_label(ci, sp + Vector2(0, -cr - 8), Quests.NPC_NAMES[n["id"]], 18, Color("#cfe0ff"))
	# geçit kapıları
	for g in game.gates:
		var gp: Vector2 = to_s.call(Vector2(g["pos"].x, g["pos"].z))
		var gr := maxf(6.0, 2.4 * scale)
		ci.draw_circle(gp, gr, GATE_COL)
		ci.draw_arc(gp, gr + 2.0, 0, TAU, 24, Color.WHITE, 2.0, true)
		if not mini:
			var tz: Dictionary = game.ZONES[g["to"]]
			_label(ci, gp + Vector2(0, -gr - 10), "Kapı: %s" % tz["name"], 18, Color("#e6d6ff"))
	# yerdeki eşyalar
	for L in game.loots:
		var nd: Node3D = L["node"]
		var lp: Vector2 = to_s.call(Vector2(nd.position.x, nd.position.z))
		ci.draw_circle(lp, 3.5 if mini else 4.5, Items.rarity_color(int(L["item"]["rarity"])))
	# yaratıklar
	for m in game.monsters:
		if not m.is_alive():
			continue
		var mp: Vector2 = to_s.call(Vector2(m.position.x, m.position.z))
		var col := Color("#f2f2f2")
		if m.is_boss:
			ci.draw_circle(mp, 7.0 if mini else 9.0, Color("#ff9a2e"))
			ci.draw_arc(mp, (7.0 if mini else 9.0) + 1.5, 0, TAU, 20, Color.BLACK, 2.0, true)
			continue
		if m.elite:
			col = Color("#ffd23f")
		elif m.level >= hero.level + 3:
			col = Color("#ff5a5a")
		ci.draw_circle(mp, (4.5 if m.elite else 3.0) * (1.0 if mini else 1.2), col)
	# görev hedefleri: haritada küçük zıplayan ok; harita dışındaysa kenarda yönü gösteren ok
	var bob := sin(Time.get_ticks_msec() / 180.0) * 3.0
	for qt in game.quest_targets():
		var tp: Vector2 = to_s.call(qt[0])
		var col: Color = qt[1]
		var ak := 14.0 if mini else 18.0
		var box := Rect2(Vector2(14, 14), c * 2.0 - Vector2(28, 46))
		if mini and not box.has_point(tp):
			var dir := (tp - c).normalized()
			# merkezden çıkan ışının kutunun kenarına değdiği yer
			var tx := INF if absf(dir.x) < 0.001 else (box.size.x / 2.0) / absf(dir.x)
			var ty := INF if absf(dir.y) < 0.001 else (box.size.y / 2.0) / absf(dir.y)
			var edge := c + dir * minf(tx, ty)
			_arrow(ci, edge + dir * bob * 0.6, dir, ak * 1.2, col)
		else:
			ci.draw_circle(tp, ak * 0.32, Color(col, 0.45))
			ci.draw_arc(tp, ak * 0.45, 0, TAU, 20, col, 2.5, true)
			_arrow(ci, tp + Vector2(0, -ak * 0.7 + bob), Vector2.DOWN, ak * 1.2, col)
	# kahraman (bakış yönünü gösteren ok)
	var p: Vector2 = to_s.call(Vector2(hero.position.x, hero.position.z))
	var f := Vector2(sin(hero.facing), cos(hero.facing))
	var side := Vector2(-f.y, f.x)
	var k := 9.0 if mini else 12.0
	var pts := PackedVector2Array([p + f * k, p - f * k * 0.6 + side * k * 0.7, p - f * k * 0.3, p - f * k * 0.6 - side * k * 0.7])
	ci.draw_colored_polygon(pts, Color("#ffd23f"))
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.1, 0.1, 0.1), 2.0, true)


## Ucu tip noktasında, dir yönüne bakan küçük ok.
static func _arrow(ci: CanvasItem, tip: Vector2, dir: Vector2, k: float, col: Color) -> void:
	var side := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array([tip, tip - dir * k + side * k * 0.6, tip - dir * k * 0.55, tip - dir * k - side * k * 0.6])
	ci.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.05, 0.05, 0.05, 0.9), 3.0, true)
	ci.draw_colored_polygon(pts, col)


static func _label(ci: CanvasItem, pos: Vector2, text: String, fs: int, col: Color) -> void:
	var font := ThemeDB.fallback_font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := pos - Vector2(w / 2.0, 0)
	ci.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.8))
	ci.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
