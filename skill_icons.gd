extends RefCounted
class_name SkillIcons
## Yetenek simgeleri (skill butonu ve skill sayfası ortak kullanır).

## Parlayan nokta (simgelerde ışık efekti).
static func glow_dot(ci: CanvasItem, p: Vector2, rad: float, col: Color) -> void:
	for k in 4:
		ci.draw_circle(p, rad * (2.2 - k * 0.4), Color(col, 0.08 + k * 0.06))
	ci.draw_circle(p, rad, col.lightened(0.4))


static func poly(ci: CanvasItem, pts: Array, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array(pts), col)


static func blade(ci: CanvasItem, c: Vector2, a: float, ln: float, w: float, col: Color) -> void:
	var d := Vector2(cos(a), sin(a))
	var nn := Vector2(-d.y, d.x)
	poly(ci, [c - nn * w, c + d * ln * 0.82 - nn * w, c + d * ln, c + d * ln * 0.82 + nn * w, c + nn * w], col)
	ci.draw_line(c + d * 2.0, c + d * ln * 0.85, Color(1, 1, 1, 0.8), 1.5, true)


static func icon(ci: CanvasItem, id: String, c: Vector2, col: Color) -> void:
	match id:
		"spin":  # kılıç ve etrafında dönen iz
			ci.draw_arc(c, 24, -PI * 0.1, PI * 1.25, 28, Color("#6fd0ff"), 4, true)
			ci.draw_arc(c, 19, PI * 0.9, PI * 2.2, 24, Color(1, 1, 1, 0.6), 2.5, true)
			blade(ci, c + Vector2(-10, 12), -PI * 0.3, 32, 4.0, Color("#e6f4ff"))
			ci.draw_line(c + Vector2(-16, 4), c + Vector2(-2, 18), Color("#ffd35a"), 5)
			ci.draw_line(c + Vector2(-10, 12), c + Vector2(-17, 20), Color("#7a4a26"), 5)
			glow_dot(ci, c + Vector2(cos(-PI * 0.1), sin(-PI * 0.1)) * 24, 3.5, Color("#bfeaff"))
		"dash":  # rüzgar çizgileri ve ileri ok
			for k in 3:
				var y := -12.0 + k * 12.0
				ci.draw_line(c + Vector2(-26 + k * 3, y), c + Vector2(-4, y), Color(0.75, 0.88, 1.0, 0.5 + k * 0.15), 3, true)
			poly(ci, [c + Vector2(-6, -18), c + Vector2(22, 0), c + Vector2(-6, 18), c + Vector2(2, 0)], Color("#e8f4ff"))
			poly(ci, [c + Vector2(2, 0), c + Vector2(22, 0), c + Vector2(-6, 18)], Color("#9fd8ff"))
		"slam":  # yere inen çekiç ve çatlaklar
			ci.draw_line(c + Vector2(0, -26), c + Vector2(0, 0), Color("#7a4a26"), 6)
			ci.draw_rect(Rect2(c + Vector2(-15, -4), Vector2(30, 14)), Color("#c9ced6"))
			ci.draw_rect(Rect2(c + Vector2(-15, -4), Vector2(30, 4)), Color("#eef1f5"))
			for k in 5:
				var a := PI * (0.1 + k * 0.2)
				ci.draw_line(c + Vector2(0, 18), c + Vector2(0, 18) + Vector2(cos(a) * 24, -sin(a) * 6 + 6), Color("#ff9a3a"), 3, true)
			ci.draw_line(c + Vector2(-26, 20), c + Vector2(26, 20), Color("#8a6a4a"), 3)
			glow_dot(ci, c + Vector2(0, 18), 4, Color("#ffb347"))
		"fire":  # katmanlı alev topu
			poly(ci, [c + Vector2(-16, 6), c + Vector2(-10, -12), c + Vector2(-4, -4), c + Vector2(2, -26), c + Vector2(8, -8), c + Vector2(14, -16), c + Vector2(16, 6)], Color("#ff4a1a"))
			ci.draw_circle(c + Vector2(0, 7), 16, Color("#ff4a1a"))
			poly(ci, [c + Vector2(-10, 6), c + Vector2(-2, -16), c + Vector2(4, -4), c + Vector2(10, 6)], Color("#ff9a2a"))
			ci.draw_circle(c + Vector2(0, 9), 10, Color("#ff9a2a"))
			glow_dot(ci, c + Vector2(0, 10), 5.5, Color("#fff0a0"))
		"ice":  # kristal kar tanesi
			for k in 6:
				var a := k * TAU / 6.0 - PI / 2.0
				var d := Vector2(cos(a), sin(a))
				var nn := Vector2(-d.y, d.x)
				ci.draw_line(c, c + d * 24, Color("#bff0ff"), 4, true)
				ci.draw_line(c + d * 14, c + d * 14 + (d - nn) * 6, Color("#e8fbff"), 2.5, true)
				ci.draw_line(c + d * 14, c + d * 14 + (d + nn) * 6, Color("#e8fbff"), 2.5, true)
			poly(ci, [c + Vector2(0, -8), c + Vector2(7, 0), c + Vector2(0, 8), c + Vector2(-7, 0)], Color("#7fe0ff"))
			glow_dot(ci, c, 3.5, Color.WHITE)
		"meteor":  # alev kuyruklu düşen taşlar
			for k in 3:
				var off: Vector2 = [Vector2(8, 10), Vector2(-12, -2), Vector2(14, -14)][k]
				var p := c + off
				var rr: float = [10.0, 6.0, 5.0][k]
				poly(ci, [p + Vector2(rr * 0.6, -rr * 0.8), p + Vector2(-rr * 2.6, -rr * 2.6), p + Vector2(-rr * 0.8, rr * 0.6)], Color(1.0, 0.55, 0.15, 0.75))
				ci.draw_circle(p, rr, Color("#6a3a2a"))
				ci.draw_circle(p + Vector2(rr * 0.2, rr * 0.2), rr * 0.6, Color("#ff7a2a"))
				glow_dot(ci, p + Vector2(rr * 0.25, rr * 0.25), rr * 0.25, Color("#ffe08a"))
		"shadow":  # gölge silüeti ve ok
			for k in 3:
				ci.draw_circle(c + Vector2(-16 + k * 5, 0), 12 - k, Color(0.45, 0.3, 0.8, 0.25 + k * 0.2))
			ci.draw_circle(c + Vector2(-4, -10), 6, Color("#d8c8ff"))
			poly(ci, [c + Vector2(-11, -3), c + Vector2(3, -3), c + Vector2(6, 18), c + Vector2(-14, 18)], Color("#d8c8ff"))
			ci.draw_polyline(PackedVector2Array([c + Vector2(10, -12), c + Vector2(24, 0), c + Vector2(10, 12)]), Color("#b48cff"), 5, true)
		"knives":  # yelpaze bıçaklar
			for k in 5:
				var a := -PI / 2.0 + (k - 2) * 0.38
				blade(ci, c + Vector2(0, 16), a, 34, 3.5, Color("#e6ecf5") if k % 2 == 0 else Color("#b8c4d6"))
			ci.draw_circle(c + Vector2(0, 16), 5, Color("#7a4a26"))
		"stealth":  # hilal ve pelerin gözleri
			ci.draw_circle(c, 21, Color("#b48cff"))
			ci.draw_circle(c + Vector2(9, -6), 19, Color(0.1, 0.06, 0.2))
			ci.draw_circle(c + Vector2(8, 4), 3, Color("#e8dcff"))
			ci.draw_circle(c + Vector2(17, 2), 3, Color("#e8dcff"))
			for k in 3:
				var so: Vector2 = [Vector2(-20, -18), Vector2(18, -22), Vector2(-24, 14)][k]
				glow_dot(ci, c + so, 2.0, Color("#d8c8ff"))
		"heal":  # parlayan artı ve yaprak
			glow_dot(ci, c, 10, Color("#5dff8a"))
			ci.draw_rect(Rect2(c - Vector2(7, 22), Vector2(14, 44)), Color("#5dff8a"))
			ci.draw_rect(Rect2(c - Vector2(22, 7), Vector2(44, 14)), Color("#5dff8a"))
			ci.draw_rect(Rect2(c - Vector2(3, 18), Vector2(6, 36)), Color("#d8ffe0"))
			ci.draw_rect(Rect2(c - Vector2(18, 3), Vector2(36, 6)), Color("#d8ffe0"))
		"shield":  # altın kalkan, ortada ışık
			var sh := [c + Vector2(-19, -20), c + Vector2(19, -20), c + Vector2(17, 4), c + Vector2(0, 24), c + Vector2(-17, 4)]
			poly(ci, sh, Color("#b8862a"))
			poly(ci, [c + Vector2(-14, -15), c + Vector2(14, -15), c + Vector2(12, 3), c + Vector2(0, 18), c + Vector2(-12, 3)], Color("#ffd35a"))
			poly(ci, [c + Vector2(-14, -15), c + Vector2(0, -15), c + Vector2(0, 18), c + Vector2(-12, 3)], Color("#ffe9a0"))
			ci.draw_line(c + Vector2(0, -10), c + Vector2(0, 10), Color("#fff8e0"), 3)
			ci.draw_line(c + Vector2(-7, -3), c + Vector2(7, -3), Color("#fff8e0"), 3)
		"holy":  # ışın patlaması
			for k in 12:
				var a := k * TAU / 12.0
				var ln := 25.0 if k % 2 == 0 else 17.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 10, c + Vector2(cos(a), sin(a)) * ln, Color("#ffe28a"), 4.0 if k % 2 == 0 else 2.5, true)
			glow_dot(ci, c, 9, Color("#fff4c0"))
		"pierce":  # delen ok ve hız çizgileri
			for k in 3:
				ci.draw_line(c + Vector2(-26, -8 + k * 8), c + Vector2(-12, -8 + k * 8), Color(0.6, 0.9, 1.0, 0.45), 2.5, true)
			ci.draw_line(c + Vector2(-20, 0), c + Vector2(18, 0), Color("#e6d2a8"), 4, true)
			poly(ci, [c + Vector2(14, -8), c + Vector2(28, 0), c + Vector2(14, 8)], Color("#7fe0ff"))
			poly(ci, [c + Vector2(-20, 0), c + Vector2(-28, -8), c + Vector2(-16, 0), c + Vector2(-28, 8)], Color("#f4f4f4"))
			for x in [-4.0, 6.0]:
				ci.draw_circle(c + Vector2(x, 0), 5, Color(0.5, 0.85, 1.0, 0.5))
			glow_dot(ci, c + Vector2(28, 0), 3, Color("#bff0ff"))
		"leap":  # geri ok ve yerde tuzak
			ci.draw_arc(c + Vector2(4, 4), 16, PI * 1.05, PI * 1.95, 16, Color("#d8f0c8"), 4, true)
			poly(ci, [c + Vector2(-16, 0), c + Vector2(-8, 10), c + Vector2(-20, 12)], Color("#d8f0c8"))
			ci.draw_line(c + Vector2(-8, 18), c + Vector2(20, 18), Color("#8a8f98"), 5)
			for k in 4:
				poly(ci, [c + Vector2(-6 + k * 8, 16), c + Vector2(-2 + k * 8, 8), c + Vector2(2 + k * 8, 16)], Color("#c9ced6"))
			glow_dot(ci, c + Vector2(6, 17), 3.5, Color("#9fe07f"))
		"rain":  # gökten düşen oklar
			for k in 5:
				var p := c + Vector2(-20 + k * 10, -18 + (k % 2) * 8)
				ci.draw_line(p, p + Vector2(4, 22), Color("#e6d2a8"), 3, true)
				poly(ci, [p + Vector2(1, 20), p + Vector2(9, 20), p + Vector2(5, 28)], Color("#9fe07f"))
			ci.draw_line(c + Vector2(-24, 24), c + Vector2(24, 24), Color(0.6, 0.9, 0.5, 0.6), 3)


