extends RefCounted
# Yaratık modelleri: kıvrımlı, yumuşak şekillerle (Shape) çizilmiş dinozorlar ve ada hayvanları.
# Her tür bir kez üretilir ve önbellekte tutulur. Gövde tek ağ (mesh), bacaklar ayrı (yürüme animasyonu).
# build() -> {"legs": [...], "wings": [...], "top": yükseklik}

const WHITE := Color(0.96, 0.94, 0.88)
const IVORY := Color(0.93, 0.89, 0.78)
const DARK := Color(0.08, 0.07, 0.07)

static var _cache := {}

static func build(kind: String, model: Node3D) -> Dictionary:
	if not _cache.has(kind):
		_cache[kind] = _design(kind)
	var d: Dictionary = _cache[kind]
	var mi := MeshInstance3D.new()
	mi.mesh = d["body"]
	mi.material_override = Shape.vc_mat()
	model.add_child(mi)
	if d["glow"] != null:
		var gi := MeshInstance3D.new()
		gi.mesh = d["glow"]
		gi.material_override = Shape.vc_mat(true)
		model.add_child(gi)
	var legs := []
	for l in d["legs"]:
		var piv := Node3D.new()
		piv.position = l[0]
		model.add_child(piv)
		var lm := MeshInstance3D.new()
		lm.mesh = l[1]
		lm.material_override = Shape.vc_mat()
		piv.add_child(lm)
		legs.append(piv)
	var wings := []
	for w in d["wings"]:
		var piv := Node3D.new()
		piv.position = w[0]
		model.add_child(piv)
		var wm := MeshInstance3D.new()
		wm.mesh = w[1]
		wm.material_override = Shape.vc_mat()
		piv.add_child(wm)
		wings.append(piv)
	return {"legs": legs, "wings": wings, "top": d["top"]}

# ------------------------------------------------------------ bacak çeşitleri
# Hepsi kalça (pivot) noktasından aşağı, y = -h zemine kadar iner.

# İki ayaklı dinozor bacağı: kalın uyluk, ileri diz, geri bilek, üç parmak ve pençe
static func _leg_theropod(h: float, r: float, top: Color, bot: Color, claw := IVORY) -> ArrayMesh:
	var s := Shape.new()
	s.ellipsoid(Vector3(0, -h * 0.18, h * 0.04), Vector3(r * 1.35, h * 0.3, r * 1.7), top, top.lerp(bot, 0.35), Basis(Vector3.RIGHT, -0.35))
	s.tube([Vector3(0, -h * 0.05, 0), Vector3(0, -h * 0.42, h * 0.16), Vector3(0, -h * 0.82, -h * 0.1), Vector3(0, -h * 0.95, h * 0.02)],
		[r * 1.1, r * 0.75, r * 0.42, r * 0.4], top, bot, 9, 3)
	var f := Vector3(0, -h * 0.95, h * 0.02)
	for a in [-0.45, 0.0, 0.45]:
		var d := Vector3(sin(a), 0, cos(a))
		var tip := f + d * h * 0.24 + Vector3(0, -h * 0.04, 0)
		s.tube([f, f + d * h * 0.12 + Vector3(0, -h * 0.02, 0), tip], [r * 0.32, r * 0.26, r * 0.2], top.darkened(0.1), bot, 6, 2)
		s.cone(tip - d * r * 0.1, tip + d * r * 0.55 + Vector3(0, -r * 0.2, 0), r * 0.2, claw, 5)
	return s.commit()

# Kuş bacağı: ince, pullu, üç parmak
static func _leg_bird(h: float, r: float, c: Color) -> ArrayMesh:
	var s := Shape.new()
	s.tube([Vector3(0, 0, 0), Vector3(0, -h * 0.4, -h * 0.08), Vector3(0, -h * 0.92, h * 0.04)], [r * 1.6, r, r * 0.9], c, c.darkened(0.15), 7, 3)
	var f := Vector3(0, -h * 0.94, h * 0.04)
	for a in [-0.55, 0.0, 0.55, PI]:
		var d := Vector3(sin(a), 0, cos(a))
		var ln := h * (0.14 if a == PI else 0.3)
		s.tube([f, f + d * ln + Vector3(0, -h * 0.05, 0)], [r * 0.8, r * 0.5], c, c.darkened(0.15), 5, 1)
	return s.commit()

# Sütun bacak (mamut, brontozor, triceratops): kalın, dik, tırnaklı yuvarlak ayak
static func _leg_column(h: float, r: float, top: Color, bot: Color, nail := IVORY) -> ArrayMesh:
	var s := Shape.new()
	s.tube([Vector3(0, r * 0.4, 0), Vector3(0, -h * 0.35, h * 0.03), Vector3(0, -h * 0.7, -h * 0.01), Vector3(0, -h + r * 0.25, 0)],
		[Vector2(r * 1.35, r * 1.5), r * 1.08, r * 0.95, r * 1.12], top, bot, 12, 3)
	s.ellipsoid(Vector3(0, -h + r * 0.22, r * 0.05), Vector3(r * 1.18, r * 0.24, r * 1.22), bot.darkened(0.25), bot.darkened(0.35), Basis.IDENTITY, 12, 5)
	for a in [-0.7, -0.23, 0.23, 0.7]:
		s.ellipsoid(Vector3(sin(a) * r * 1.05, -h + r * 0.2, cos(a) * r * 1.05), Vector3(r * 0.22, r * 0.18, r * 0.16), nail, nail.darkened(0.2), Basis.IDENTITY, 6, 4)
	return s.commit()

# Memeli bacağı (kaplan, domuz): ön bacak dik, arka bacak geri bükük; pati
static func _leg_mammal(h: float, r: float, top: Color, bot: Color, front: bool, hoof := false) -> ArrayMesh:
	var s := Shape.new()
	var path: Array
	var rad: Array
	if front:
		path = [Vector3(0, r, 0), Vector3(0, -h * 0.42, -h * 0.06), Vector3(0, -h * 0.82, h * 0.02), Vector3(0, -h + r * 0.4, h * 0.05)]
		rad = [Vector2(r * 1.25, r * 1.6), r * 0.95, r * 0.6, r * 0.62]
	else:
		path = [Vector3(0, r, 0), Vector3(0, -h * 0.3, h * 0.14), Vector3(0, -h * 0.66, -h * 0.14), Vector3(0, -h + r * 0.4, h * 0.0)]
		rad = [Vector2(r * 1.4, r * 1.9), r * 1.0, r * 0.55, r * 0.6]
	s.tube(path, rad, top, bot, 10, 3)
	if hoof:
		s.ellipsoid(Vector3(0, -h + r * 0.35, h * 0.03), Vector3(r * 0.62, r * 0.38, r * 0.7), DARK.lightened(0.15), DARK, Basis.IDENTITY, 8, 4)
	else:
		s.ellipsoid(Vector3(0, -h + r * 0.38, h * 0.08), Vector3(r * 0.85, r * 0.42, r * 1.05), top, bot, Basis.IDENTITY, 10, 5)
	return s.commit()

# ------------------------------------------------------------ ortak iki ayaklı (teropod) gövde
# H: kalça yüksekliği. o: seçenekler (head, arms, tail, snout, colors, desen)
static func _theropod(s: Shape, gl: Shape, H: float, top: Color, bot: Color, o: Dictionary) -> float:
	var hs: float = o.get("head", 1.0)
	var sl: float = o.get("snout", 1.0)
	var pat: Dictionary = o.get("pat", {})
	var tl: float = o.get("tail", 1.0)
	var neck_up: float = o.get("neck", 1.0)
	# omurga: kuyruk ucundan boyuna
	var hip := Vector3(0, H * 1.1, -H * 0.1)
	var spine := [Vector3(0, H * 0.92, -H * 2.4 * tl), Vector3(0, H * 1.02, -H * 1.6 * tl), Vector3(0, H * 1.1, -H * 0.85 * tl),
		hip, Vector3(0, H * 1.12, H * 0.42), Vector3(0, H * (1.17 + 0.1 * neck_up), H * 0.78),
		Vector3(0, H * (1.3 + 0.25 * neck_up), H * 0.98)]
	var rad := [Vector2(H * 0.02, H * 0.03), Vector2(H * 0.1, H * 0.13), Vector2(H * 0.2, H * 0.26),
		Vector2(H * 0.34, H * 0.42), Vector2(H * 0.31, H * 0.4), Vector2(H * 0.2, H * 0.24), Vector2(H * 0.15, H * 0.17) * hs]
	s.tube(spine, rad, top, bot, 14, 4, pat)
	# kafa
	var hb: Vector3 = spine[6] + Vector3(0, H * 0.04 * hs, H * 0.06)
	var L := H * 0.62 * hs * sl
	var skull := [hb, hb + Vector3(0, H * 0.07 * hs, L * 0.3), hb + Vector3(0, H * 0.03 * hs, L * 0.68), hb + Vector3(0, -H * 0.03 * hs, L)]
	var hr := [Vector2(H * 0.17, H * 0.19) * hs, Vector2(H * 0.15 * hs, H * 0.17 * hs), Vector2(H * 0.11 * hs, H * 0.12 * hs) * (1.0 / sqrt(sl)), Vector2(H * 0.065 * hs, H * 0.065 * hs)]
	s.tube(skull, hr, top, bot.lerp(top, 0.3), 12, 3, pat)
	# alt çene
	var j0 := hb + Vector3(0, -H * 0.1 * hs, L * 0.05)
	s.tube([j0, j0 + Vector3(0, -H * 0.03 * hs, L * 0.55), j0 + Vector3(0, -H * 0.0, L * 0.92)],
		[Vector2(H * 0.13 * hs, H * 0.08 * hs), Vector2(H * 0.1 * hs, H * 0.06 * hs), Vector2(H * 0.045 * hs, H * 0.035 * hs)], bot.darkened(0.05), bot, 10, 2)
	# ağız çizgisi (koyu) ve dişler
	s.tube([hb + Vector3(0, -H * 0.075 * hs, L * 0.12), hb + Vector3(0, -H * 0.08 * hs, L * 0.6), hb + Vector3(0, -H * 0.07 * hs, L * 0.95)],
		[Vector2(H * 0.125 * hs, H * 0.02), Vector2(H * 0.1 * hs, H * 0.02), Vector2(H * 0.04 * hs, H * 0.015)], Color(0.35, 0.08, 0.08), Color(0.25, 0.05, 0.05), 8, 2, {}, false)
	var nt: int = o.get("teeth", 6)
	for i in nt:
		var t := float(i) / maxf(nt - 1, 1)
		var z := L * (0.2 + t * 0.7)
		var w := H * hs * lerpf(0.118, 0.05, t)
		for sx in [-1.0, 1.0]:
			var b := hb + Vector3(w * sx, -H * 0.06 * hs, z)
			s.cone(b, b + Vector3(0, -H * 0.06 * hs, H * 0.01), H * 0.018 * hs, WHITE, 4)
	# burun delikleri, kaş, göz
	for sx in [-1.0, 1.0]:
		s.ellipsoid(hb + Vector3(H * 0.04 * hs * sx, H * 0.03 * hs, L * 0.93), Vector3(H * 0.015, H * 0.012, H * 0.02) * hs, DARK, DARK)
		s.ellipsoid(hb + Vector3(H * 0.1 * hs * sx, H * 0.14 * hs, L * 0.3), Vector3(H * 0.07, H * 0.04, H * 0.12) * hs, top.darkened(0.15), top, Basis.IDENTITY, 8, 5)
	var eye_c: Color = o.get("eye", Color(0.95, 0.7, 0.1))
	s.eyes(hb + Vector3(H * 0.13 * hs, H * 0.09 * hs, L * 0.32), H * 0.05 * hs, eye_c, 0.8, gl if o.get("glow", false) else null)
	# kollar
	var asz: float = o.get("arms", 1.0)
	if asz > 0.0:
		for sx in [-1.0, 1.0]:
			var sh := Vector3(H * 0.24 * sx, H * 1.0, H * 0.5)
			var el := sh + Vector3(H * 0.05 * sx, -H * 0.22 * asz, H * 0.08 * asz)
			var wr := el + Vector3(-H * 0.02 * sx, -H * 0.06 * asz, H * 0.2 * asz)
			s.tube([sh, el, wr], [H * 0.08 * asz, H * 0.06 * asz, H * 0.04 * asz], top, bot, 7, 2)
			for k in 3:
				var cd := Vector3((k - 1) * 0.3 * sx, -0.5, 1.0).normalized()
				s.cone(wr, wr + cd * H * 0.1 * asz, H * 0.02 * asz, IVORY, 4, Vector3(0, -H * 0.02 * asz, 0))
	return hb.y + H * 0.25 * hs

# ------------------------------------------------------------ tasarımlar
static func _design(kind: String) -> Dictionary:
	var s := Shape.new()
	var gl := Shape.new()
	var legs := []
	var wings := []
	var top := 1.0
	match kind:
		"dodo":
			var c := Color(0.52, 0.55, 0.62)
			var b := Color(0.82, 0.8, 0.74)
			s.ellipsoid(Vector3(0, 0.6, -0.02), Vector3(0.36, 0.37, 0.44), c, b, Basis.IDENTITY, 14, 9, {"jit": 0.06})
			s.tube([Vector3(0, 0.78, 0.22), Vector3(0, 0.92, 0.3), Vector3(0, 1.0, 0.36)], [0.2, 0.14, 0.13], c, b, 10, 2)
			s.ellipsoid(Vector3(0, 1.04, 0.4), Vector3(0.14, 0.14, 0.16), c.lightened(0.05), b)
			s.tube([Vector3(0, 1.03, 0.5), Vector3(0, 1.01, 0.62), Vector3(0, 0.96, 0.72), Vector3(0, 0.9, 0.7)],
				[Vector2(0.075, 0.085), Vector2(0.065, 0.07), Vector2(0.04, 0.045), Vector2(0.015, 0.015)], Color(0.95, 0.78, 0.25), Color(0.85, 0.6, 0.15), 8, 3)
			s.ellipsoid(Vector3(0, 0.99, 0.66), Vector3(0.05, 0.03, 0.06), Color(0.55, 0.45, 0.2), Color(0.55, 0.45, 0.2))
			s.eyes(Vector3(0.1, 1.07, 0.45), 0.035, Color(0.95, 0.85, 0.2), 0.9)
			for sx in [-1.0, 1.0]:
				s.ellipsoid(Vector3(0.33 * sx, 0.64, 0.0), Vector3(0.06, 0.16, 0.24), c.darkened(0.1), c, Basis(Vector3.RIGHT, 0.3))
			for i in 5:
				var a := (i - 2) * 0.35
				var base := Vector3(sin(a) * 0.1, 0.72, -0.4)
				s.cone(base, base + Vector3(sin(a) * 0.12, 0.2, -0.12), 0.05, WHITE, 5, Vector3(0, 0.04, -0.02))
			for x in [-0.12, 0.12]:
				legs.append([Vector3(x, 0.32, 0.0), _leg_bird(0.32, 0.03, Color(0.95, 0.75, 0.2))])
			top = 1.2
		"tavsan":
			var c := Color(0.68, 0.55, 0.42)
			var b := Color(0.95, 0.92, 0.86)
			s.ellipsoid(Vector3(0, 0.25, 0.02), Vector3(0.16, 0.16, 0.24), c, b, Basis(Vector3.RIGHT, -0.2), 12, 8)
			s.ellipsoid(Vector3(0, 0.23, -0.12), Vector3(0.18, 0.18, 0.17), c, b)
			s.ellipsoid(Vector3(0, 0.37, 0.24), Vector3(0.11, 0.105, 0.13), c, b)
			s.ellipsoid(Vector3(0, 0.33, 0.35), Vector3(0.025, 0.02, 0.02), Color(0.95, 0.55, 0.6), Color(0.95, 0.55, 0.6))
			s.eyes(Vector3(0.07, 0.4, 0.3), 0.032, Color(0.2, 0.12, 0.08), 0.85)
			for sx in [-1.0, 1.0]:
				s.tube([Vector3(0.04 * sx, 0.44, 0.2), Vector3(0.06 * sx, 0.6, 0.15), Vector3(0.07 * sx, 0.72, 0.07)],
					[Vector2(0.035, 0.02), Vector2(0.045, 0.02), Vector2(0.015, 0.01)], c, Color(0.95, 0.7, 0.7), 8, 3)
			s.ellipsoid(Vector3(0, 0.28, -0.3), Vector3(0.06, 0.06, 0.06), WHITE, WHITE)
			for p in [Vector3(-0.07, 0.12, 0.17), Vector3(0.07, 0.12, 0.17)]:
				var m := Shape.new()
				m.tube([Vector3(0, 0, 0), Vector3(0, -0.1, 0.02)], [0.03, 0.025], c, b, 6, 1)
				legs.append([p, m.commit()])
			for p in [Vector3(-0.1, 0.1, -0.12), Vector3(0.1, 0.1, -0.12)]:
				var m := Shape.new()
				m.ellipsoid(Vector3(0, -0.07, 0.07), Vector3(0.045, 0.03, 0.12), c, b)
				legs.append([p, m.commit()])
			top = 0.75
		"yengec":
			var c := Color(0.85, 0.24, 0.12)
			var b := Color(0.98, 0.7, 0.45)
			s.ellipsoid(Vector3(0, 0.24, 0), Vector3(0.44, 0.16, 0.34), c, b, Basis.IDENTITY, 16, 8, {"spot": c.darkened(0.3), "amt": 0.25, "scale": 8.0})
			for sx in [-1.0, 1.0]:
				s.tube([Vector3(0.1 * sx, 0.3, 0.25), Vector3(0.12 * sx, 0.45, 0.28)], [0.025, 0.02], c, c, 6, 1)
				s.sphere(Vector3(0.12 * sx, 0.47, 0.28), 0.045, DARK)
				s.sphere(Vector3(0.13 * sx, 0.49, 0.31), 0.012, Color(1, 1, 1))
				# kıskaç kolu
				var a0 := Vector3(0.3 * sx, 0.22, 0.25)
				var a1 := Vector3(0.48 * sx, 0.28, 0.4)
				var a2 := Vector3(0.45 * sx, 0.28, 0.58)
				s.tube([a0, a1, a2], [0.06, 0.055, 0.06], c, b, 8, 2)
				s.ellipsoid(a2 + Vector3(0, 0, 0.1), Vector3(0.11, 0.08, 0.16), c, b)
				s.cone(a2 + Vector3(-0.02 * sx, 0.03, 0.2), a2 + Vector3(-0.05 * sx, 0.04, 0.38), 0.045, c.darkened(0.1), 6, Vector3(-0.02 * sx, 0, 0))
				s.cone(a2 + Vector3(0.02 * sx, -0.04, 0.2), a2 + Vector3(0.0, -0.05, 0.34), 0.035, b, 6)
				# yürüme bacakları
				for i in 3:
					var z := 0.12 - i * 0.16
					var l0 := Vector3(0.36 * sx, 0.2, z)
					s.tube([l0, Vector3(0.6 * sx, 0.32, z - 0.04), Vector3(0.75 * sx, 0.02, z - 0.08)], [0.04, 0.032, 0.012], c, b, 6, 2)
			top = 0.65
		"domuz":
			var c := Color(0.33, 0.24, 0.17)
			var b := Color(0.5, 0.38, 0.28)
			s.tube([Vector3(0, 0.56, -0.58), Vector3(0, 0.6, -0.3), Vector3(0, 0.66, 0.15), Vector3(0, 0.66, 0.45)],
				[Vector2(0.18, 0.2), Vector2(0.3, 0.32), Vector2(0.32, 0.36), Vector2(0.24, 0.3)], c, b, 14, 3, {"jit": 0.08})
			s.tube([Vector3(0, 0.66, 0.45), Vector3(0, 0.58, 0.72), Vector3(0, 0.48, 0.92)],
				[Vector2(0.22, 0.25), Vector2(0.15, 0.16), Vector2(0.085, 0.08)], c, b, 12, 3)
			s.ellipsoid(Vector3(0, 0.47, 0.94), Vector3(0.085, 0.075, 0.03), Color(0.75, 0.5, 0.45), Color(0.7, 0.45, 0.4))
			for sx in [-1.0, 1.0]:
				s.sphere(Vector3(0.03 * sx, 0.47, 0.965), 0.015, DARK)
				s.cone(Vector3(0.08 * sx, 0.45, 0.84), Vector3(0.12 * sx, 0.6, 0.9), 0.025, IVORY, 5, Vector3(0.02 * sx, 0, -0.03))
				s.cone(Vector3(0.1 * sx, 0.8, 0.55), Vector3(0.16 * sx, 0.96, 0.48), 0.06, c.darkened(0.2), 5)
			s.eyes(Vector3(0.11, 0.7, 0.72), 0.03, Color(0.25, 0.12, 0.05), 0.85)
			for i in 9:
				var z := -0.35 + i * 0.1
				var bp := Vector3(0, 0.92 - absf(z - 0.15) * 0.1, z)
				s.cone(bp, bp + Vector3(0, 0.14, -0.05), 0.045, Color(0.15, 0.1, 0.07), 4)
			s.tube([Vector3(0, 0.6, -0.62), Vector3(0, 0.5, -0.72), Vector3(0, 0.4, -0.7)], [0.025, 0.018, 0.01], c, c, 5, 2)
			legs.append([Vector3(-0.17, 0.38, 0.32), _leg_mammal(0.38, 0.08, c, b, true, true)])
			legs.append([Vector3(0.17, 0.38, -0.36), _leg_mammal(0.38, 0.09, c, b, false, true)])
			legs.append([Vector3(0.17, 0.38, 0.32), _leg_mammal(0.38, 0.08, c, b, true, true)])
			legs.append([Vector3(-0.17, 0.38, -0.36), _leg_mammal(0.38, 0.09, c, b, false, true)])
			top = 1.05
		"kompi":
			var c := Color(0.4, 0.62, 0.28)
			var b := Color(0.85, 0.85, 0.55)
			top = _theropod(s, gl, 0.42, c, b, {"pat": {"stripe": c.darkened(0.45), "freq": 22.0}, "eye": Color(1, 0.8, 0.1), "glow": true, "teeth": 4})
			for x in [-0.09, 0.09]:
				legs.append([Vector3(x, 0.44, -0.04), _leg_theropod(0.44, 0.06, c, b)])
		"raptor":
			var c := Color(0.68, 0.45, 0.25)
			var b := Color(0.92, 0.82, 0.62)
			top = _theropod(s, gl, 0.9, c, b, {"pat": {"stripe": Color(0.3, 0.17, 0.12), "freq": 9.0}, "eye": Color(1, 0.85, 0.1), "glow": true, "snout": 1.15, "teeth": 7, "arms": 1.4})
			# tüy tepesi ve kol tüyleri
			var feather := Color(0.2, 0.45, 0.8)
			for i in 6:
				var z := 0.55 - i * 0.22
				var bp := Vector3(0, 1.38 - absf(z) * 0.08, z)
				s.cone(bp, bp + Vector3(0, 0.2 - i * 0.02, -0.12), 0.04, feather.lerp(Color(0.85, 0.3, 0.2), i / 6.0), 4)
			for sx in [-1.0, 1.0]:
				s.membrane([Vector3(0.24 * sx, 0.92, 0.48), Vector3(0.3 * sx, 0.72, 0.62), Vector3(0.33 * sx, 0.68, 0.82), Vector3(0.3 * sx, 0.95, 0.6)], feather, feather.darkened(0.3))
			for x in [-0.2, 0.2]:
				legs.append([Vector3(x, 0.92, -0.06), _leg_theropod(0.92, 0.1, c, b)])
		"dilo":
			var c := Color(0.5, 0.62, 0.28)
			var b := Color(0.9, 0.88, 0.62)
			top = _theropod(s, gl, 0.82, c, b, {"pat": {"stripe": Color(0.2, 0.3, 0.12), "freq": 11.0}, "eye": Color(0.95, 0.5, 0.1), "teeth": 6, "neck": 1.3})
			var hb := Vector3(0, 0.82 * 1.55 + 0.82 * 0.04, 0.82 * 1.04)
			for sx in [-1.0, 1.0]:
				# çift kafa ibiği
				s.membrane([hb + Vector3(0.045 * sx, 0.1, 0.0), hb + Vector3(0.05 * sx, 0.32, 0.1), hb + Vector3(0.05 * sx, 0.3, 0.3), hb + Vector3(0.045 * sx, 0.1, 0.45)], Color(0.95, 0.25, 0.15), Color(0.75, 0.15, 0.1), 0.03)
				# boyun yakası: kafanın arkasında yelpaze gibi açılır
				var nc := hb + Vector3(0.1 * sx, -0.08, -0.12)
				var poly := [nc]
				for k in 8:
					var a := -1.4 + k * 0.42
					poly.append(nc + Vector3(sx * (0.05 + 0.42 * cos(a)), 0.42 * sin(a), -0.12 - 0.1 * cos(a)))
				s.membrane(poly, Color(1.0, 0.7, 0.2), Color(0.9, 0.2, 0.25), 0.02)
				for k in range(1, 9):
					s.tube([nc, poly[k]], [0.012, 0.006], Color(0.6, 0.15, 0.1), Color(0.6, 0.15, 0.1), 3, 1, {}, false)
			for x in [-0.18, 0.18]:
				legs.append([Vector3(x, 0.84, -0.06), _leg_theropod(0.84, 0.09, c, b)])
		"spino":
			var c := Color(0.38, 0.4, 0.3)
			var b := Color(0.75, 0.7, 0.55)
			var H := 2.0
			top = _theropod(s, gl, H, c, b, {"pat": {"stripe": Color(0.22, 0.25, 0.18), "freq": 4.0}, "eye": Color(1, 0.55, 0.1), "glow": true, "snout": 1.7, "head": 0.85, "teeth": 9, "arms": 1.6, "tail": 1.15})
			var sail := []
			for k in 11:
				var t := k / 10.0
				var z := lerpf(-1.9, 1.5, t)
				var y := H * 1.1 + 0.3 + sin(t * PI) * 2.0 + (0.3 if t > 0.5 else 0.0) * sin(t * PI)
				sail.append(Vector3(0, y, z))
			sail.append(Vector3(0, H * 1.25, 1.5))
			sail.append(Vector3(0, H * 1.35, -1.9))
			s.membrane(sail, Color(0.95, 0.45, 0.2), Color(0.6, 0.15, 0.15), 0.08)
			for k in 7:
				var z := lerpf(-1.5, 1.2, k / 6.0)
				var t := (z + 1.9) / 3.4
				s.tube([Vector3(0, H * 1.3, z), Vector3(0, H * 1.1 + 0.3 + sin(t * PI) * 2.0, z)], [0.06, 0.025], Color(0.55, 0.2, 0.15), Color(0.55, 0.2, 0.15), 5, 1, {}, false)
			for x in [-0.5, 0.5]:
				legs.append([Vector3(x, 2.02, -0.2), _leg_theropod(2.02, 0.24, c, b)])
		"trex":
			var c := Color(0.3, 0.35, 0.22)
			var b := Color(0.72, 0.66, 0.48)
			top = _theropod(s, gl, 2.3, c, b, {"pat": {"stripe": Color(0.15, 0.17, 0.1), "freq": 3.5, "spot": Color(0.4, 0.32, 0.2), "amt": 0.12, "scale": 2.0}, "eye": Color(1, 0.35, 0.08), "glow": true, "head": 1.55, "teeth": 9, "arms": 0.55, "neck": 0.8})
			for x in [-0.6, 0.6]:
				legs.append([Vector3(x, 2.32, -0.25), _leg_theropod(2.32, 0.3, c, b)])
		"parasaur":
			var c := Color(0.42, 0.58, 0.55)
			var b := Color(0.86, 0.84, 0.72)
			var H := 1.5
			s.tube([Vector3(0, H * 1.05, -H * 2.3), Vector3(0, H * 1.2, -H * 1.4), Vector3(0, H * 1.35, -H * 0.5), Vector3(0, H * 1.38, 0.0),
				Vector3(0, H * 1.25, H * 0.6), Vector3(0, H * 1.35, H * 1.0), Vector3(0, H * 1.75, H * 1.25)],
				[Vector2(0.03, 0.05), Vector2(0.2, 0.32), Vector2(0.55, 0.62), Vector2(0.62, 0.72), Vector2(0.48, 0.55), Vector2(0.24, 0.27), Vector2(0.2, 0.22)],
				c, b, 14, 4, {"stripe": Color(0.25, 0.35, 0.38), "freq": 5.0})
			var hb := Vector3(0, H * 1.78, H * 1.3)
			s.tube([hb, hb + Vector3(0, 0.05, 0.3), hb + Vector3(0, -0.05, 0.6), hb + Vector3(0, -0.12, 0.78)],
				[Vector2(0.2, 0.22), Vector2(0.17, 0.2), Vector2(0.13, 0.11), Vector2(0.15, 0.06)], c, b, 12, 3)
			s.ellipsoid(hb + Vector3(0, -0.13, 0.78), Vector3(0.15, 0.04, 0.1), Color(0.85, 0.75, 0.45), Color(0.75, 0.6, 0.35))
			s.tube([hb + Vector3(0, 0.15, 0.25), hb + Vector3(0, 0.45, -0.1), hb + Vector3(0, 0.6, -0.6), hb + Vector3(0, 0.55, -1.0)],
				[0.09, 0.1, 0.08, 0.04], Color(0.9, 0.4, 0.25), Color(0.8, 0.3, 0.2), 9, 3)
			s.eyes(hb + Vector3(0.14, 0.08, 0.25), 0.055, Color(0.35, 0.2, 0.08), 0.9)
			for sx in [-1.0, 1.0]:
				var sh := Vector3(0.3 * sx, H * 1.15, H * 0.6)
				s.tube([sh, sh + Vector3(0.05 * sx, -0.55, 0.15), sh + Vector3(0.03 * sx, -1.0, 0.1), sh + Vector3(0.03 * sx, -H * 1.15 + 0.06, 0.15)],
					[0.13, 0.09, 0.07, 0.08], c, b, 8, 2)
			for x in [-0.42, 0.42]:
				legs.append([Vector3(x, 1.6, -0.25), _leg_theropod(1.6, 0.2, c, b)])
			top = 3.5
		"trike":
			var c := Color(0.42, 0.48, 0.32)
			var b := Color(0.75, 0.72, 0.55)
			s.tube([Vector3(0, 1.15, -3.1), Vector3(0, 1.5, -2.2), Vector3(0, 1.85, -1.2), Vector3(0, 1.95, 0.0), Vector3(0, 1.8, 1.1), Vector3(0, 1.6, 1.7)],
				[Vector2(0.04, 0.05), Vector2(0.4, 0.42), Vector2(0.95, 0.85), Vector2(1.1, 0.98), Vector2(0.9, 0.85), Vector2(0.55, 0.55)],
				c, b, 16, 4, {"spot": c.darkened(0.25), "amt": 0.2, "scale": 2.5})
			# kafa ve gaga
			var hb := Vector3(0, 1.6, 1.8)
			s.tube([hb, hb + Vector3(0, -0.05, 0.5), hb + Vector3(0, -0.25, 0.95), hb + Vector3(0, -0.45, 1.15)],
				[Vector2(0.55, 0.55), Vector2(0.45, 0.48), Vector2(0.25, 0.3), Vector2(0.08, 0.1)], c, b, 14, 3)
			s.cone(hb + Vector3(0, -0.3, 1.05), hb + Vector3(0, -0.6, 1.3), 0.16, Color(0.3, 0.28, 0.22), 7, Vector3(0, -0.02, 0.08))
			# yaka (frill): halka şeklinde zar + kenarında boğumlar
			var fc := hb + Vector3(0, 0.25, -0.1)
			var poly := [fc]
			for k in 13:
				var a := -2.1 + k * 0.35
				poly.append(fc + Vector3(sin(a) * 1.25, cos(a) * 1.15 + 0.1, -0.55 - cos(a) * 0.25))
			s.membrane(poly, Color(0.9, 0.55, 0.3), Color(0.55, 0.3, 0.45), 0.12)
			for k in range(1, 14):
				var pp: Vector3 = poly[k]
				s.cone(pp, pp + (pp - fc).normalized() * 0.25, 0.09, IVORY, 5)
			# üç boynuz
			for sx in [-1.0, 1.0]:
				var hbase := hb + Vector3(0.28 * sx, 0.4, 0.3)
				s.cone(hbase, hbase + Vector3(0.12 * sx, 0.55, 1.25), 0.13, IVORY, 8, Vector3(0, 0.25, 0.0), IVORY)
			s.cone(hb + Vector3(0, -0.05, 0.85), hb + Vector3(0, 0.35, 1.15), 0.1, IVORY, 7)
			s.eyes(hb + Vector3(0.38, 0.22, 0.4), 0.07, Color(0.3, 0.15, 0.05), 0.85)
			legs.append([Vector3(-0.68, 1.2, 0.95), _leg_column(1.2, 0.26, c, b)])
			legs.append([Vector3(0.7, 1.35, -0.95), _leg_column(1.35, 0.32, c, b)])
			legs.append([Vector3(0.68, 1.2, 0.95), _leg_column(1.2, 0.26, c, b)])
			legs.append([Vector3(-0.7, 1.35, -0.95), _leg_column(1.35, 0.32, c, b)])
			top = 3.3
		"stego":
			var c := Color(0.52, 0.52, 0.33)
			var b := Color(0.8, 0.78, 0.6)
			s.tube([Vector3(0, 1.3, -4.0), Vector3(0, 1.75, -2.8), Vector3(0, 2.3, -1.2), Vector3(0, 2.4, 0.0), Vector3(0, 1.95, 1.4), Vector3(0, 1.45, 2.3), Vector3(0, 1.25, 2.75)],
				[Vector2(0.05, 0.06), Vector2(0.35, 0.4), Vector2(0.9, 0.95), Vector2(0.95, 1.0), Vector2(0.6, 0.65), Vector2(0.25, 0.27), Vector2(0.18, 0.18)],
				c, b, 16, 4, {"stripe": Color(0.35, 0.38, 0.2), "freq": 3.0})
			s.tube([Vector3(0, 1.25, 2.75), Vector3(0, 1.2, 3.05), Vector3(0, 1.05, 3.3)], [Vector2(0.18, 0.2), Vector2(0.14, 0.15), Vector2(0.07, 0.07)], c, b, 10, 2)
			s.eyes(Vector3(0.12, 1.3, 3.0), 0.045, Color(0.3, 0.15, 0.05), 0.9)
			# iki sıra kemik plaka
			for i in 9:
				var t := i / 8.0
				var z := lerpf(-2.6, 1.6, t)
				var hgt := 0.5 + sin(t * PI) * 0.75
				var yb := 2.25 + sin(clampf((z + 3.0) / 5.0, 0, 1) * PI) * 0.75 - 0.6
				for sx in [-1.0, 1.0]:
					var bx = 0.12 * sx
					var zz := z + (0.18 if sx > 0 else 0.0)
					s.membrane([Vector3(bx, yb, zz - hgt * 0.45), Vector3(bx + 0.06 * sx, yb + hgt, zz), Vector3(bx, yb, zz + hgt * 0.45), Vector3(bx, yb - 0.1, zz)],
						Color(0.85, 0.4, 0.25), Color(0.55, 0.5, 0.3), 0.08)
			for sx in [-1.0, 1.0]:
				for k in 2:
					var bp := Vector3(0.12 * sx, 1.55 - k * 0.1, -3.4 - k * 0.3)
					s.cone(bp, bp + Vector3(0.75 * sx, 0.35, -0.1), 0.08, IVORY, 6)
			legs.append([Vector3(-0.55, 1.05, 1.25), _leg_column(1.05, 0.22, c, b)])
			legs.append([Vector3(0.6, 1.5, -1.0), _leg_column(1.5, 0.3, c, b)])
			legs.append([Vector3(0.55, 1.05, 1.25), _leg_column(1.05, 0.22, c, b)])
			legs.append([Vector3(-0.6, 1.5, -1.0), _leg_column(1.5, 0.3, c, b)])
			top = 4.0
		"ankylo":
			var c := Color(0.5, 0.44, 0.33)
			var b := Color(0.72, 0.65, 0.5)
			s.tube([Vector3(0, 0.95, -3.0), Vector3(0, 1.05, -2.2), Vector3(0, 1.25, -1.2), Vector3(0, 1.35, 0.0), Vector3(0, 1.2, 1.2), Vector3(0, 1.05, 1.7)],
				[Vector2(0.12, 0.1), Vector2(0.3, 0.25), Vector2(1.15, 0.6), Vector2(1.3, 0.68), Vector2(1.0, 0.55), Vector2(0.5, 0.4)],
				c, b, 18, 4, {"spot": Color(0.35, 0.3, 0.22), "amt": 0.35, "scale": 5.0})
			for i in 30:
				var a := i * 2.399
				var rr := sqrt(float(i) / 30.0)
				var z := lerpf(-1.3, 1.2, rr * 0.5 + 0.5 * fposmod(a, 1.0))
				var x := cos(a) * rr * 0.95
				var y := 1.35 + 0.62 * sqrt(maxf(1.0 - (x / 1.3) * (x / 1.3), 0.05)) * (1.0 - absf(z) * 0.12)
				s.cone(Vector3(x, y - 0.06, z), Vector3(x * 1.05, y + 0.14, z), 0.09, Color(0.38, 0.33, 0.25), 5)
			for i in 5:
				for sx in [-1.0, 1.0]:
					var z := -1.4 + i * 0.6
					var bp := Vector3(1.15 * sx * (1.0 - absf(z) * 0.12), 1.2, z)
					s.cone(bp, bp + Vector3(0.45 * sx, 0.05, -0.1), 0.12, IVORY, 6)
			var hb := Vector3(0, 1.05, 1.75)
			s.ellipsoid(hb + Vector3(0, 0, 0.3), Vector3(0.48, 0.32, 0.45), c, b, Basis.IDENTITY, 14, 8, {"spot": Color(0.35, 0.3, 0.22), "amt": 0.3, "scale": 8.0})
			s.ellipsoid(hb + Vector3(0, -0.12, 0.7), Vector3(0.3, 0.16, 0.12), b.darkened(0.2), b)
			for sx in [-1.0, 1.0]:
				s.cone(hb + Vector3(0.38 * sx, 0.15, 0.05), hb + Vector3(0.62 * sx, 0.18, -0.15), 0.08, IVORY, 5)
			s.eyes(hb + Vector3(0.32, 0.12, 0.45), 0.05, Color(0.35, 0.18, 0.05), 0.85)
			s.ellipsoid(Vector3(0, 0.95, -3.15), Vector3(0.48, 0.28, 0.35), Color(0.42, 0.36, 0.27), Color(0.5, 0.42, 0.32), Basis.IDENTITY, 12, 7)
			for sx in [-1.0, 1.0]:
				s.ellipsoid(Vector3(0.38 * sx, 0.95, -3.1), Vector3(0.22, 0.2, 0.22), Color(0.42, 0.36, 0.27), Color(0.5, 0.42, 0.32))
			legs.append([Vector3(-0.8, 0.8, 1.0), _leg_column(0.8, 0.22, c, b)])
			legs.append([Vector3(0.85, 0.85, -0.9), _leg_column(0.85, 0.26, c, b)])
			legs.append([Vector3(0.8, 0.8, 1.0), _leg_column(0.8, 0.22, c, b)])
			legs.append([Vector3(-0.85, 0.85, -0.9), _leg_column(0.85, 0.26, c, b)])
			top = 2.2
		"mamut":
			var c := Color(0.42, 0.27, 0.15)
			var b := Color(0.3, 0.18, 0.1)
			var fur := {"stripe": Color(0.55, 0.38, 0.22), "freq": 30.0, "jit": 0.1}
			s.tube([Vector3(0, 2.3, -1.6), Vector3(0, 2.7, -0.9), Vector3(0, 3.1, 0.2), Vector3(0, 3.0, 1.0), Vector3(0, 2.9, 1.5)],
				[Vector2(0.6, 0.7), Vector2(1.15, 1.2), Vector2(1.25, 1.35), Vector2(1.0, 1.15), Vector2(0.75, 0.85)], c, b, 16, 4, fur)
			s.ellipsoid(Vector3(0, 3.35, 1.55), Vector3(0.7, 0.85, 0.75), c, b, Basis.IDENTITY, 14, 8, fur)
			s.ellipsoid(Vector3(0, 4.0, 1.35), Vector3(0.45, 0.4, 0.45), c.darkened(0.1), c)
			# hortum
			s.tube([Vector3(0, 3.1, 2.15), Vector3(0, 2.5, 2.5), Vector3(0, 1.6, 2.55), Vector3(0, 0.9, 2.35), Vector3(0, 0.7, 2.15)],
				[Vector2(0.3, 0.3), Vector2(0.22, 0.22), Vector2(0.16, 0.16), Vector2(0.12, 0.12), Vector2(0.11, 0.11)], c.darkened(0.1), b, 12, 3, {"stripe": c.darkened(0.35), "freq": 28.0})
			for sx in [-1.0, 1.0]:
				# kıvrık fildişi
				s.tube([Vector3(0.3 * sx, 2.75, 2.1), Vector3(0.45 * sx, 2.2, 2.8), Vector3(0.55 * sx, 2.1, 3.4), Vector3(0.4 * sx, 2.5, 3.75)],
					[0.14, 0.12, 0.08, 0.02], IVORY, IVORY.darkened(0.15), 9, 3)
				s.ellipsoid(Vector3(0.62 * sx, 3.3, 1.35), Vector3(0.12, 0.45, 0.38), c.darkened(0.15), b)
				# yan tüy saçakları
				for k in 10:
					var z := -1.3 + k * 0.3
					var bp := Vector3(1.0 * sx, 2.4, z)
					s.tube([bp, bp + Vector3(0.12 * sx, -0.45, -0.04), bp + Vector3(0.08 * sx, -0.7, -0.08)], [Vector2(0.18, 0.2), Vector2(0.14, 0.14), Vector2(0.02, 0.02)], c.darkened(0.25), b, 6, 2)
			s.eyes(Vector3(0.48, 3.35, 2.05), 0.06, Color(0.2, 0.1, 0.05), 0.85)
			s.tube([Vector3(0, 2.6, -1.9), Vector3(0, 2.1, -2.1), Vector3(0, 1.7, -2.05)], [0.08, 0.05, 0.1], b, b, 6, 2)
			legs.append([Vector3(-0.72, 1.75, 0.9), _leg_column(1.75, 0.34, c, b)])
			legs.append([Vector3(0.72, 1.75, -0.9), _leg_column(1.75, 0.36, c, b)])
			legs.append([Vector3(0.72, 1.75, 0.9), _leg_column(1.75, 0.34, c, b)])
			legs.append([Vector3(-0.72, 1.75, -0.9), _leg_column(1.75, 0.36, c, b)])
			top = 4.5
		"bronto":
			var c := Color(0.4, 0.5, 0.46)
			var b := Color(0.78, 0.78, 0.66)
			var pat := {"stripe": Color(0.28, 0.36, 0.34), "freq": 2.0, "spot": Color(0.32, 0.4, 0.38), "amt": 0.15, "scale": 2.0}
			s.tube([Vector3(0, 1.0, -9.0), Vector3(0, 2.0, -6.5), Vector3(0, 3.2, -3.8), Vector3(0, 3.9, -1.2), Vector3(0, 4.0, 0.6), Vector3(0, 3.8, 2.4),
				Vector3(0, 5.0, 3.8), Vector3(0, 6.9, 4.9), Vector3(0, 8.3, 5.5)],
				[Vector2(0.06, 0.08), Vector2(0.35, 0.4), Vector2(1.0, 1.05), Vector2(1.6, 1.55), Vector2(1.65, 1.6), Vector2(1.2, 1.25), Vector2(0.6, 0.65), Vector2(0.42, 0.45), Vector2(0.36, 0.38)],
				c, b, 18, 4, pat)
			var hb := Vector3(0, 8.4, 5.6)
			s.tube([hb, hb + Vector3(0, 0.15, 0.4), hb + Vector3(0, 0.05, 0.85), hb + Vector3(0, -0.1, 1.05)],
				[Vector2(0.36, 0.4), Vector2(0.38, 0.4), Vector2(0.28, 0.26), Vector2(0.16, 0.12)], c, b, 12, 3)
			s.tube([hb + Vector3(0, -0.18, 0.2), hb + Vector3(0, -0.2, 0.95)], [Vector2(0.25, 0.1), Vector2(0.14, 0.06)], b, b, 8, 1)
			s.eyes(hb + Vector3(0.27, 0.2, 0.45), 0.08, Color(0.3, 0.15, 0.05), 0.85)
			legs.append([Vector3(-0.95, 2.6, 1.6), _leg_column(2.6, 0.48, c, b)])
			legs.append([Vector3(0.95, 2.8, -1.4), _leg_column(2.8, 0.55, c, b)])
			legs.append([Vector3(0.95, 2.6, 1.6), _leg_column(2.6, 0.48, c, b)])
			legs.append([Vector3(-0.95, 2.8, -1.4), _leg_column(2.8, 0.55, c, b)])
			top = 9.0
		"kaplan":
			var c := Color(0.86, 0.56, 0.22)
			var b := Color(0.97, 0.92, 0.82)
			var pat := {"stripe": Color(0.18, 0.1, 0.06), "freq": 9.0}
			s.tube([Vector3(0, 1.1, -0.95), Vector3(0, 1.2, -0.5), Vector3(0, 1.18, 0.2), Vector3(0, 1.3, 0.75), Vector3(0, 1.45, 1.0)],
				[Vector2(0.3, 0.33), Vector2(0.37, 0.42), Vector2(0.38, 0.45), Vector2(0.36, 0.46), Vector2(0.25, 0.3)], c, b, 14, 4, pat)
			var hb := Vector3(0, 1.55, 1.15)
			s.ellipsoid(hb, Vector3(0.32, 0.3, 0.3), c, b, Basis.IDENTITY, 14, 8, pat)
			s.ellipsoid(hb + Vector3(0, -0.1, 0.26), Vector3(0.2, 0.15, 0.17), b, b.darkened(0.05))
			s.ellipsoid(hb + Vector3(0, -0.01, 0.42), Vector3(0.06, 0.045, 0.04), Color(0.3, 0.2, 0.2), Color(0.3, 0.2, 0.2))
			for sx in [-1.0, 1.0]:
				s.cone(hb + Vector3(0.2 * sx, 0.2, -0.05), hb + Vector3(0.26 * sx, 0.42, -0.08), 0.1, c.darkened(0.2), 6)
				s.cone(hb + Vector3(0.08 * sx, -0.14, 0.36), hb + Vector3(0.1 * sx, -0.62, 0.42), 0.045, WHITE, 6, Vector3(0, 0, 0.04))
			s.eyes(hb + Vector3(0.14, 0.08, 0.24), 0.05, Color(0.6, 0.95, 0.3), 0.6, gl)
			s.tube([Vector3(0, 1.15, -0.95), Vector3(0, 0.9, -1.4), Vector3(0, 0.7, -1.75), Vector3(0, 0.85, -2.05)], [0.1, 0.08, 0.07, 0.05], c, b, 8, 3, {"stripe": Color(0.18, 0.1, 0.06), "freq": 14.0})
			legs.append([Vector3(-0.26, 0.92, 0.65), _leg_mammal(0.92, 0.13, c, b, true)])
			legs.append([Vector3(0.26, 0.95, -0.6), _leg_mammal(0.95, 0.15, c, b, false)])
			legs.append([Vector3(0.26, 0.92, 0.65), _leg_mammal(0.92, 0.13, c, b, true)])
			legs.append([Vector3(-0.26, 0.95, -0.6), _leg_mammal(0.95, 0.15, c, b, false)])
			top = 2.1
		"ptera":
			var c := Color(0.65, 0.5, 0.4)
			var b := Color(0.92, 0.86, 0.76)
			s.tube([Vector3(0, 0.5, -0.5), Vector3(0, 0.52, -0.1), Vector3(0, 0.55, 0.25), Vector3(0, 0.68, 0.45)], [0.04, 0.2, 0.18, 0.09], c, b, 10, 3)
			var hb := Vector3(0, 0.72, 0.52)
			s.ellipsoid(hb, Vector3(0.1, 0.11, 0.14), c, b)
			s.tube([hb + Vector3(0, -0.01, 0.08), hb + Vector3(0, -0.04, 0.5), hb + Vector3(0, -0.08, 0.85)], [Vector2(0.06, 0.07), Vector2(0.04, 0.045), Vector2(0.005, 0.005)], Color(0.92, 0.75, 0.3), Color(0.8, 0.6, 0.2), 7, 2)
			s.tube([hb + Vector3(0, 0.05, -0.02), hb + Vector3(0, 0.15, -0.35), hb + Vector3(0, 0.22, -0.62)], [Vector2(0.025, 0.08), Vector2(0.02, 0.07), Vector2(0.01, 0.01)], Color(0.9, 0.3, 0.2), Color(0.75, 0.2, 0.15), 6, 2)
			s.eyes(hb + Vector3(0.07, 0.04, 0.05), 0.025, Color(0.2, 0.1, 0.05), 0.9)
			for sx in [-1.0, 1.0]:
				var w := Shape.new()
				var span := 1.9
				w.tube([Vector3(0, 0, 0.12), Vector3(span * 0.45 * sx, 0.06, 0.22), Vector3(span * sx, 0.0, -0.05)], [0.04, 0.03, 0.01], c, b, 6, 2)
				w.membrane([Vector3(0, 0, 0.12), Vector3(span * 0.45 * sx, 0.06, 0.22), Vector3(span * sx, 0.0, -0.05), Vector3(span * 0.55 * sx, 0, -0.35), Vector3(span * 0.2 * sx, 0, -0.42), Vector3(0, 0, -0.35)],
					b.lerp(c, 0.3), c.darkened(0.25), 0.02)
				wings.append([Vector3(0.12 * sx, 0.55, 0.05), w.commit()])
			for x in [-0.08, 0.08]:
				legs.append([Vector3(x, 0.42, -0.25), _leg_bird(0.4, 0.025, c.darkened(0.3))])
			top = 1.25
		"kuetzal":
			var c := Color(0.48, 0.55, 0.66)
			var b := Color(0.88, 0.88, 0.9)
			s.tube([Vector3(0, 1.55, -1.2), Vector3(0, 1.6, -0.4), Vector3(0, 1.7, 0.4), Vector3(0, 2.2, 1.0), Vector3(0, 2.8, 1.4), Vector3(0, 3.05, 1.65)],
				[0.06, 0.48, 0.45, 0.2, 0.15, 0.14], c, b, 12, 3, {"stripe": c.darkened(0.25), "freq": 8.0})
			var hb := Vector3(0, 3.1, 1.75)
			s.ellipsoid(hb, Vector3(0.18, 0.2, 0.26), c, b)
			s.tube([hb + Vector3(0, -0.02, 0.15), hb + Vector3(0, -0.08, 0.9), hb + Vector3(0, -0.2, 1.65)], [Vector2(0.12, 0.14), Vector2(0.07, 0.08), Vector2(0.005, 0.005)], Color(0.95, 0.88, 0.6), Color(0.85, 0.75, 0.45), 8, 2)
			s.tube([hb + Vector3(0, 0.1, -0.05), hb + Vector3(0, 0.4, -0.35), hb + Vector3(0, 0.55, -0.7)], [Vector2(0.04, 0.14), Vector2(0.03, 0.12), Vector2(0.01, 0.01)], Color(0.95, 0.45, 0.2), Color(0.85, 0.3, 0.15), 6, 2)
			s.eyes(hb + Vector3(0.13, 0.06, 0.08), 0.045, Color(0.2, 0.1, 0.05), 0.9)
			for sx in [-1.0, 1.0]:
				var w := Shape.new()
				var span := 4.6
				w.tube([Vector3(0, 0, 0.25), Vector3(span * 0.45 * sx, 0.15, 0.45), Vector3(span * sx, 0.0, -0.1)], [0.1, 0.07, 0.02], c, b, 7, 2)
				w.membrane([Vector3(0, 0, 0.25), Vector3(span * 0.45 * sx, 0.15, 0.45), Vector3(span * sx, 0.0, -0.1), Vector3(span * 0.6 * sx, 0, -0.75), Vector3(span * 0.25 * sx, 0, -0.9), Vector3(0, 0, -0.7)],
					b.lerp(c, 0.35), c.darkened(0.3), 0.04)
				wings.append([Vector3(0.35 * sx, 1.75, 0.2), w.commit()])
			for x in [-0.3, 0.3]:
				legs.append([Vector3(x, 1.2, -0.35), _leg_bird(1.2, 0.06, c.darkened(0.3))])
			top = 3.6
		"megalodon":
			var c := Color(0.42, 0.48, 0.56)
			var b := Color(0.93, 0.93, 0.92)
			s.tube([Vector3(0, 0.1, -3.2), Vector3(0, 0.05, -2.2), Vector3(0, 0.0, -0.6), Vector3(0, 0.0, 1.0), Vector3(0, -0.05, 2.3), Vector3(0, -0.15, 3.0)],
				[Vector2(0.12, 0.2), Vector2(0.4, 0.5), Vector2(0.95, 1.05), Vector2(0.95, 1.0), Vector2(0.6, 0.6), Vector2(0.15, 0.12)], c, b, 16, 4, {"jit": 0.04})
			s.tube([Vector3(0, -0.5, 1.7), Vector3(0, -0.45, 2.45)], [Vector2(0.45, 0.08), Vector2(0.15, 0.04)], Color(0.3, 0.05, 0.05), Color(0.3, 0.05, 0.05), 10, 1)
			for i in 9:
				var t := i / 8.0
				for sx in [-1.0, 1.0]:
					var bp := Vector3(lerpf(0.42, 0.15, t) * sx, -0.43, lerpf(1.75, 2.45, t))
					s.cone(bp, bp + Vector3(0, 0.1, 0.02), 0.03, WHITE, 4)
			s.membrane([Vector3(0, 0.85, -0.6), Vector3(0, 1.9, -1.0), Vector3(0, 0.95, 0.4)], c, c.darkened(0.2), 0.08)
			s.membrane([Vector3(0, 0.1, -3.0), Vector3(0, 1.7, -3.9), Vector3(0, 0.15, -3.25)], c, c.darkened(0.2), 0.08)
			s.membrane([Vector3(0, 0.0, -3.0), Vector3(0, -1.2, -3.6), Vector3(0, -0.05, -3.3)], c, c.darkened(0.2), 0.08)
			for sx in [-1.0, 1.0]:
				s.membrane([Vector3(0.8 * sx, -0.4, 1.0), Vector3(1.9 * sx, -0.95, 0.1), Vector3(0.8 * sx, -0.45, 0.4)], c, c.darkened(0.2), 0.06)
				for k in 4:
					s.tube([Vector3(0.85 * sx, -0.05, 1.3 - k * 0.18), Vector3(0.88 * sx, 0.3, 1.25 - k * 0.18)], [0.02, 0.02], c.darkened(0.35), c.darkened(0.35), 4, 1, {}, false)
			s.eyes(Vector3(0.48, 0.22, 2.2), 0.07, DARK, 0.95)
			top = 1.5
	return {"body": s.commit(), "glow": null if gl.empty() else gl.commit(), "legs": legs, "wings": wings, "top": top}
