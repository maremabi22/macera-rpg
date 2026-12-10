extends RefCounted
# Yaratık modelleri: basit şekillerden dinozorlar ve ada hayvanları.
# build() -> {"legs": [...], "wings": [...], "top": yükseklik}

const P = preload("res://player.gd")

static func _leg(model: Node3D, legs: Array, pos: Vector3, h: float, r: float, c: Color, foot := true):
	var piv := Node3D.new()
	piv.position = pos
	model.add_child(piv)
	P._cyl(piv, r, h, Vector3(0, -h * 0.5, 0), c, r * 0.8)
	if foot:
		P._box(piv, Vector3(r * 2.4, r * 0.8, r * 3.0), Vector3(0, -h + r * 0.4, r * 0.8), c.darkened(0.15))
	legs.append(piv)

static func _quad_legs(model: Node3D, legs: Array, hw: float, hl: float, h: float, r: float, c: Color):
	for p in [Vector2(-hw, hl), Vector2(hw, -hl), Vector2(hw, hl), Vector2(-hw, -hl)]:
		_leg(model, legs, Vector3(p.x, h, p.y), h, r, c)

static func _eyes(model: Node3D, y: float, z: float, x: float, s: float, c := Color(0.05, 0.05, 0.05), glow := 0.0):
	P._box(model, Vector3(s, s, s * 0.5), Vector3(x, y, z), c, glow)
	P._box(model, Vector3(s, s, s * 0.5), Vector3(-x, y, z), c, glow)

static func _tail(model: Node3D, pos: Vector3, len: float, r: float, c: Color, tilt := -78.0) -> MeshInstance3D:
	var t := P._cyl(model, r * 0.2, len, pos, c, r)
	t.rotation_degrees.x = tilt
	return t

static func build(kind: String, model: Node3D) -> Dictionary:
	var legs := []
	var wings := []
	var top := 1.0
	match kind:
		"dodo":
			var c := Color(0.55, 0.55, 0.62)
			P._sphere(model, 0.35, Vector3(0, 0.6, 0), c).scale = Vector3(1, 1, 1.15)
			P._sphere(model, 0.18, Vector3(0, 0.98, 0.22), c.lightened(0.1))
			P._box(model, Vector3(0.12, 0.12, 0.28), Vector3(0, 0.95, 0.45), Color(0.95, 0.8, 0.2))
			P._sphere(model, 0.12, Vector3(0, 0.62, -0.38), Color(0.9, 0.9, 0.9))
			_eyes(model, 1.03, 0.36, 0.09, 0.05)
			for x in [-0.12, 0.12]:
				_leg(model, legs, Vector3(x, 0.3, 0), 0.3, 0.04, Color(0.95, 0.75, 0.2))
			top = 1.2
		"tavsan":
			var c := Color(0.75, 0.62, 0.48)
			P._sphere(model, 0.22, Vector3(0, 0.22, 0), c).scale = Vector3(1, 0.9, 1.3)
			P._sphere(model, 0.13, Vector3(0, 0.38, 0.22), c)
			P._box(model, Vector3(0.05, 0.22, 0.04), Vector3(-0.05, 0.56, 0.2), c)
			P._box(model, Vector3(0.05, 0.22, 0.04), Vector3(0.05, 0.56, 0.2), c)
			P._sphere(model, 0.07, Vector3(0, 0.26, -0.28), Color(0.95, 0.95, 0.95))
			top = 0.7
		"yengec":
			var c := Color(0.85, 0.25, 0.15)
			P._sphere(model, 0.32, Vector3(0, 0.2, 0), c).scale = Vector3(1.3, 0.5, 1)
			P._sphere(model, 0.12, Vector3(-0.42, 0.2, 0.3), c)
			P._sphere(model, 0.12, Vector3(0.42, 0.2, 0.3), c)
			P._box(model, Vector3(0.04, 0.14, 0.04), Vector3(-0.1, 0.36, 0.2), Color(0.1, 0.1, 0.1))
			P._box(model, Vector3(0.04, 0.14, 0.04), Vector3(0.1, 0.36, 0.2), Color(0.1, 0.1, 0.1))
			for i in 3:
				for x in [-0.4, 0.4]:
					var l := P._box(model, Vector3(0.35, 0.04, 0.04), Vector3(x, 0.12, -0.15 + i * 0.15), c.darkened(0.2))
					l.rotation.z = -0.5 if x < 0 else 0.5
			top = 0.6
		"domuz":
			var c := Color(0.4, 0.28, 0.2)
			P._box(model, Vector3(0.55, 0.5, 1.0), Vector3(0, 0.55, 0), c)
			P._box(model, Vector3(0.4, 0.38, 0.35), Vector3(0, 0.6, 0.6), c.darkened(0.1))
			P._box(model, Vector3(0.2, 0.16, 0.12), Vector3(0, 0.52, 0.82), Color(0.8, 0.55, 0.5))
			P._box(model, Vector3(0.04, 0.14, 0.04), Vector3(-0.13, 0.45, 0.82), Color(0.95, 0.92, 0.85))
			P._box(model, Vector3(0.04, 0.14, 0.04), Vector3(0.13, 0.45, 0.82), Color(0.95, 0.92, 0.85))
			P._box(model, Vector3(0.1, 0.25, 0.7), Vector3(0, 0.85, 0), Color(0.2, 0.15, 0.1))
			_eyes(model, 0.7, 0.78, 0.12, 0.05)
			_quad_legs(model, legs, 0.2, 0.32, 0.36, 0.08, c)
			top = 0.95
		"kompi":
			var c := Color(0.45, 0.65, 0.3)
			P._box(model, Vector3(0.22, 0.24, 0.5), Vector3(0, 0.45, 0), c).rotation_degrees.x = -10
			P._box(model, Vector3(0.16, 0.16, 0.26), Vector3(0, 0.62, 0.32), c)
			_tail(model, Vector3(0, 0.45, -0.5), 0.6, 0.08, c)
			_eyes(model, 0.66, 0.44, 0.06, 0.04, Color(1, 0.8, 0.1), 1.5)
			for x in [-0.07, 0.07]:
				_leg(model, legs, Vector3(x, 0.35, 0), 0.35, 0.03, c.darkened(0.2))
			top = 0.8
		"raptor":
			var c := Color(0.7, 0.45, 0.25)
			var body := P._box(model, Vector3(0.45, 0.5, 1.1), Vector3(0, 1.1, 0), c)
			body.rotation_degrees.x = -12
			_tail(model, Vector3(0, 1.05, -1.1), 1.4, 0.2, c, -80)
			P._box(model, Vector3(0.32, 0.32, 0.6), Vector3(0, 1.45, 0.75), c)
			P._box(model, Vector3(0.28, 0.1, 0.42), Vector3(0, 1.26, 0.85), c.darkened(0.3))
			P._box(model, Vector3(0.47, 0.08, 0.6), Vector3(0, 1.36, 0.05), Color(0.25, 0.15, 0.25))
			for i in 4:
				P._box(model, Vector3(0.05, 0.22, 0.12), Vector3(0, 1.45, -0.3 + i * 0.18), Color(0.3, 0.6, 0.85))
			_eyes(model, 1.52, 1.05, 0.12, 0.05, Color(1, 0.9, 0.1), 2.0)
			P._box(model, Vector3(0.06, 0.3, 0.06), Vector3(0.2, 1.0, 0.5), c).rotation_degrees.x = 40
			P._box(model, Vector3(0.06, 0.3, 0.06), Vector3(-0.2, 1.0, 0.5), c).rotation_degrees.x = 40
			for x in [-0.2, 0.2]:
				_leg(model, legs, Vector3(x, 0.85, 0), 0.85, 0.09, c.darkened(0.2))
			top = 1.9
		"dilo":
			var c := Color(0.55, 0.65, 0.3)
			var body := P._box(model, Vector3(0.42, 0.45, 1.0), Vector3(0, 1.0, 0), c)
			body.rotation_degrees.x = -10
			_tail(model, Vector3(0, 0.95, -1.0), 1.2, 0.18, c, -80)
			P._box(model, Vector3(0.28, 0.3, 0.5), Vector3(0, 1.35, 0.68), c)
			for x in [-0.25, 0.25]:
				var fr := P._cyl(model, 0.38, 0.03, Vector3(x, 1.4, 0.55), Color(0.95, 0.55, 0.15), 0.38)
				fr.rotation_degrees = Vector3(0, 0, 90)
			P._box(model, Vector3(0.04, 0.25, 0.4), Vector3(0.06, 1.62, 0.65), Color(0.9, 0.2, 0.2))
			P._box(model, Vector3(0.04, 0.25, 0.4), Vector3(-0.06, 1.62, 0.65), Color(0.9, 0.2, 0.2))
			_eyes(model, 1.42, 0.92, 0.1, 0.05)
			for x in [-0.18, 0.18]:
				_leg(model, legs, Vector3(x, 0.78, 0), 0.78, 0.08, c.darkened(0.2))
			top = 1.9
		"kaplan":
			var c := Color(0.85, 0.55, 0.2)
			P._box(model, Vector3(0.75, 0.75, 1.7), Vector3(0, 1.15, 0), c)
			for i in 5:
				P._box(model, Vector3(0.78, 0.1, 0.12), Vector3(0, 1.3, -0.6 + i * 0.3), Color(0.25, 0.15, 0.08))
			P._box(model, Vector3(0.6, 0.55, 0.6), Vector3(0, 1.4, 1.05), c)
			P._box(model, Vector3(0.4, 0.25, 0.3), Vector3(0, 1.25, 1.4), c.lightened(0.2))
			P._box(model, Vector3(0.06, 0.4, 0.06), Vector3(0.14, 1.0, 1.45), Color(0.97, 0.95, 0.88))
			P._box(model, Vector3(0.06, 0.4, 0.06), Vector3(-0.14, 1.0, 1.45), Color(0.97, 0.95, 0.88))
			P._box(model, Vector3(0.14, 0.18, 0.08), Vector3(0.22, 1.75, 0.95), c)
			P._box(model, Vector3(0.14, 0.18, 0.08), Vector3(-0.22, 1.75, 0.95), c)
			_eyes(model, 1.52, 1.36, 0.16, 0.07, Color(0.6, 1.0, 0.3), 1.0)
			_tail(model, Vector3(0, 1.2, -1.2), 1.0, 0.08, c, -55)
			_quad_legs(model, legs, 0.28, 0.6, 0.8, 0.13, c)
			top = 2.0
		"parasaur":
			var c := Color(0.45, 0.6, 0.55)
			P._sphere(model, 0.9, Vector3(0, 2.1, 0), c).scale = Vector3(0.8, 0.85, 1.5)
			_tail(model, Vector3(0, 2.0, -1.9), 2.6, 0.45, c, -80)
			var neck := P._cyl(model, 0.22, 1.2, Vector3(0, 2.7, 1.2), c, 0.35)
			neck.rotation_degrees.x = 40
			P._box(model, Vector3(0.38, 0.38, 0.7), Vector3(0, 3.2, 1.65), c)
			var crest := P._cyl(model, 0.06, 1.5, Vector3(0, 3.6, 1.15), Color(0.85, 0.35, 0.25), 0.12)
			crest.rotation_degrees.x = -55
			P._box(model, Vector3(0.82, 0.08, 1.6), Vector3(0, 2.6, 0), Color(0.3, 0.4, 0.45))
			_eyes(model, 3.3, 1.9, 0.17, 0.07)
			for x in [-0.4, 0.4]:
				_leg(model, legs, Vector3(x, 1.5, -0.1), 1.5, 0.2, c.darkened(0.15))
			P._box(model, Vector3(0.1, 0.7, 0.1), Vector3(0.35, 1.7, 1.0), c).rotation_degrees.x = 30
			P._box(model, Vector3(0.1, 0.7, 0.1), Vector3(-0.35, 1.7, 1.0), c).rotation_degrees.x = 30
			top = 3.9
		"trike":
			var c := Color(0.45, 0.5, 0.35)
			P._sphere(model, 1.1, Vector3(0, 1.7, -0.2), c).scale = Vector3(1.0, 0.85, 1.5)
			P._box(model, Vector3(0.9, 0.8, 1.0), Vector3(0, 1.6, 1.6), c)
			var fr := P._cyl(model, 1.1, 0.12, Vector3(0, 2.1, 1.15), Color(0.8, 0.45, 0.25), 1.1)
			fr.rotation_degrees.x = 70
			for i in 7:
				var a := -1.4 + i * 0.47
				P._sphere(model, 0.1, Vector3(sin(a) * 1.08, 2.1 + cos(a) * 1.08 * 0.94, 1.15 - cos(a) * 0.35), Color(0.95, 0.9, 0.75))
			for x in [-0.28, 0.28]:
				var h := P._cyl(model, 0.0, 1.1, Vector3(x, 2.2, 2.2), Color(0.95, 0.92, 0.8), 0.1)
				h.rotation_degrees.x = 65
			var nh := P._cyl(model, 0.0, 0.5, Vector3(0, 1.75, 2.2), Color(0.95, 0.92, 0.8), 0.09)
			nh.rotation_degrees.x = 40
			P._box(model, Vector3(0.5, 0.35, 0.4), Vector3(0, 1.3, 2.15), c.darkened(0.2))
			_eyes(model, 1.85, 2.11, 0.35, 0.08)
			_tail(model, Vector3(0, 1.5, -1.9), 1.6, 0.35, c, -70)
			_quad_legs(model, legs, 0.65, 0.8, 1.1, 0.25, c.darkened(0.1))
			top = 3.3
		"stego":
			var c := Color(0.55, 0.55, 0.35)
			P._sphere(model, 1.1, Vector3(0, 2.0, 0), c).scale = Vector3(0.9, 0.95, 1.6)
			var neck := P._cyl(model, 0.35, 1.2, Vector3(0, 1.6, 1.8), c, 0.5)
			neck.rotation_degrees.x = 70
			P._box(model, Vector3(0.4, 0.4, 0.6), Vector3(0, 1.35, 2.5), c)
			_eyes(model, 1.45, 2.65, 0.16, 0.06)
			for i in 7:
				var z := -1.3 + i * 0.42
				var hgt := 0.6 + sin(i / 6.0 * PI) * 0.5
				for x in [-0.12, 0.12]:
					var pl := P._box(model, Vector3(0.06, hgt, hgt * 0.8), Vector3(x, 3.0 + hgt * 0.3 - absf(z) * 0.18, z), Color(0.75, 0.35, 0.25))
					pl.rotation_degrees.z = 10 if x > 0 else -10
			_tail(model, Vector3(0, 1.7, -2.4), 2.0, 0.35, c, -75)
			for x in [-0.25, 0.25]:
				var sp := P._cyl(model, 0.0, 0.8, Vector3(x * 2.0, 1.55, -3.2), Color(0.9, 0.88, 0.75), 0.07)
				sp.rotation_degrees.z = -70 if x < 0 else 70
			_quad_legs(model, legs, 0.6, 0.9, 1.2, 0.26, c.darkened(0.1))
			top = 4.0
		"ankylo":
			var c := Color(0.5, 0.45, 0.35)
			P._sphere(model, 1.1, Vector3(0, 1.2, 0), c).scale = Vector3(1.15, 0.6, 1.5)
			for i in 14:
				var a := i * 2.4
				var rr := 0.3 + (i % 3) * 0.3
				P._sphere(model, 0.18, Vector3(cos(a) * rr * 1.3, 1.75 - rr * 0.2, sin(a) * rr * 1.6), Color(0.35, 0.3, 0.25))
			for i in 4:
				for x in [-1.25, 1.25]:
					var sp := P._cyl(model, 0.0, 0.4, Vector3(x, 1.2, -0.9 + i * 0.6), Color(0.85, 0.8, 0.7), 0.1)
					sp.rotation_degrees.z = 90 if x < 0 else -90
			P._box(model, Vector3(0.7, 0.5, 0.6), Vector3(0, 1.1, 1.75), c)
			_eyes(model, 1.25, 2.06, 0.25, 0.07)
			_tail(model, Vector3(0, 1.1, -2.2), 1.6, 0.25, c, -85)
			P._sphere(model, 0.45, Vector3(0, 1.05, -3.0), Color(0.4, 0.35, 0.28)).scale = Vector3(1.3, 0.7, 1)
			_quad_legs(model, legs, 0.75, 0.85, 0.75, 0.24, c.darkened(0.1))
			top = 2.2
		"mamut":
			var c := Color(0.45, 0.3, 0.18)
			P._sphere(model, 1.3, Vector3(0, 2.5, 0), c).scale = Vector3(1.0, 1.0, 1.3)
			P._sphere(model, 0.85, Vector3(0, 3.0, 1.35), c)
			P._sphere(model, 0.5, Vector3(0, 3.7, 1.1), c.darkened(0.1))
			var tr := P._cyl(model, 0.12, 1.8, Vector3(0, 1.9, 2.05), c, 0.25)
			tr.rotation_degrees.x = 10
			for x in [-0.4, 0.4]:
				var t1 := P._cyl(model, 0.06, 1.5, Vector3(x, 2.3, 2.3), Color(0.96, 0.93, 0.85), 0.12)
				t1.rotation_degrees = Vector3(60, 0, 25 if x > 0 else -25)
				var ear := P._box(model, Vector3(0.1, 0.7, 0.6), Vector3(x * 2.0, 3.0, 1.15), c.darkened(0.15))
				ear.rotation_degrees.y = 30 if x > 0 else -30
			_eyes(model, 3.2, 2.15, 0.4, 0.08)
			P._box(model, Vector3(1.8, 0.3, 2.2), Vector3(0, 1.6, 0), c.darkened(0.2))
			_quad_legs(model, legs, 0.7, 0.85, 1.5, 0.32, c.darkened(0.15))
			top = 4.3
		"bronto":
			var c := Color(0.4, 0.5, 0.45)
			P._sphere(model, 1.6, Vector3(0, 3.6, 0), c).scale = Vector3(1.0, 0.85, 1.6)
			var neck := P._cyl(model, 0.3, 5.5, Vector3(0, 6.0, 3.3), c, 0.65)
			neck.rotation_degrees.x = 38
			P._box(model, Vector3(0.6, 0.55, 1.0), Vector3(0, 8.2, 5.1), c)
			_eyes(model, 8.35, 5.4, 0.3, 0.1)
			var tail := _tail(model, Vector3(0, 3.3, -4.2), 5.5, 0.7, c, -80)
			tail.rotation_degrees.y = 0
			for i in 8:
				P._box(model, Vector3(0.1, 0.25, 0.4), Vector3(0, 4.95 - absf(i - 3.5) * 0.08, -1.6 + i * 0.45), Color(0.3, 0.38, 0.35))
			_quad_legs(model, legs, 0.9, 1.4, 2.4, 0.5, c.darkened(0.15))
			top = 9.0
		"spino":
			var c := Color(0.4, 0.42, 0.3)
			var body := P._sphere(model, 1.2, Vector3(0, 2.9, 0), c)
			body.scale = Vector3(0.8, 0.85, 1.7)
			body.rotation_degrees.x = -10
			var sail := P._cyl(model, 1.7, 0.1, Vector3(0, 3.9, -0.1), Color(0.8, 0.35, 0.25), 1.7)
			sail.rotation_degrees = Vector3(0, 0, 90)
			sail.scale = Vector3(1, 1, 1.2)
			_tail(model, Vector3(0, 2.6, -2.8), 3.5, 0.6, c, -80)
			P._box(model, Vector3(0.55, 0.5, 1.7), Vector3(0, 3.7, 2.4), c)
			P._box(model, Vector3(0.45, 0.2, 1.4), Vector3(0, 3.35, 2.5), c.darkened(0.25))
			_eyes(model, 3.95, 2.0, 0.24, 0.08, Color(1, 0.6, 0.1), 1.5)
			for x in [-0.4, 0.4]:
				P._box(model, Vector3(0.12, 0.9, 0.12), Vector3(x, 2.5, 1.4), c).rotation_degrees.x = 35
				_leg(model, legs, Vector3(x * 1.2, 2.0, -0.2), 2.0, 0.28, c.darkened(0.15))
			top = 5.0
		"trex":
			var c := Color(0.32, 0.38, 0.25)
			var body := P._sphere(model, 1.3, Vector3(0, 3.2, 0), c)
			body.scale = Vector3(0.9, 0.95, 1.5)
			body.rotation_degrees.x = -15
			_tail(model, Vector3(0, 2.8, -3.0), 4.0, 0.7, c, -72)
			P._box(model, Vector3(1.1, 1.0, 1.7), Vector3(0, 4.5, 2.2), c)
			P._box(model, Vector3(1.0, 0.35, 1.5), Vector3(0, 3.85, 2.3), c.darkened(0.25))
			for i in 5:
				P._box(model, Vector3(0.08, 0.18, 0.08), Vector3(-0.4 + i * 0.2, 4.0, 2.95), Color(0.95, 0.95, 0.85))
			_eyes(model, 4.8, 3.05, 0.4, 0.1, Color(1, 0.3, 0.1), 3.0)
			P._box(model, Vector3(0.12, 0.5, 0.12), Vector3(0.5, 3.0, 1.4), c)
			P._box(model, Vector3(0.12, 0.5, 0.12), Vector3(-0.5, 3.0, 1.4), c)
			for x in [-0.6, 0.6]:
				_leg(model, legs, Vector3(x, 2.2, 0), 2.2, 0.35, c.darkened(0.15))
			top = 5.4
		"ptera":
			var c := Color(0.65, 0.5, 0.4)
			P._sphere(model, 0.3, Vector3(0, 0.5, 0), c).scale = Vector3(0.8, 0.8, 1.6)
			P._box(model, Vector3(0.18, 0.2, 0.3), Vector3(0, 0.65, 0.55), c)
			P._cyl(model, 0.0, 0.9, Vector3(0, 0.6, 1.1), Color(0.9, 0.75, 0.3), 0.07).rotation_degrees.x = 90
			P._cyl(model, 0.0, 0.7, Vector3(0, 0.75, 0.2), Color(0.85, 0.3, 0.2), 0.08).rotation_degrees.x = -70
			_eyes(model, 0.72, 0.68, 0.09, 0.04)
			for s in [-1.0, 1.0]:
				var piv := Node3D.new()
				piv.position = Vector3(0.15 * s, 0.55, 0.05)
				model.add_child(piv)
				var w := P._box(piv, Vector3(1.8, 0.04, 0.6), Vector3(0.9 * s, 0, 0), c.lightened(0.1))
				w.rotation.y = 0.15 * s
				wings.append(piv)
			for x in [-0.1, 0.1]:
				_leg(model, legs, Vector3(x, 0.35, -0.2), 0.35, 0.03, c.darkened(0.3), false)
			top = 1.2
		"kuetzal":
			var c := Color(0.5, 0.55, 0.65)
			P._sphere(model, 0.7, Vector3(0, 1.6, 0), c).scale = Vector3(0.8, 0.8, 1.5)
			var neck := P._cyl(model, 0.12, 1.6, Vector3(0, 2.3, 1.0), c, 0.2)
			neck.rotation_degrees.x = 45
			P._box(model, Vector3(0.3, 0.3, 0.5), Vector3(0, 2.9, 1.6), c)
			P._cyl(model, 0.0, 1.6, Vector3(0, 2.85, 2.6), Color(0.9, 0.85, 0.6), 0.12).rotation_degrees.x = 90
			P._cyl(model, 0.0, 0.9, Vector3(0, 3.2, 1.25), Color(0.95, 0.45, 0.2), 0.12).rotation_degrees.x = -60
			_eyes(model, 3.0, 1.85, 0.15, 0.06)
			for s in [-1.0, 1.0]:
				var piv := Node3D.new()
				piv.position = Vector3(0.4 * s, 1.75, 0.2)
				model.add_child(piv)
				P._box(piv, Vector3(4.5, 0.06, 1.4), Vector3(2.25 * s, 0, 0), c.lightened(0.15))
				wings.append(piv)
			for x in [-0.3, 0.3]:
				_leg(model, legs, Vector3(x, 1.1, -0.2), 1.1, 0.08, c.darkened(0.3), false)
			top = 3.5
		"megalodon":
			var c := Color(0.45, 0.5, 0.58)
			P._sphere(model, 1.0, Vector3(0, 0, 0), c).scale = Vector3(0.9, 0.85, 2.6)
			P._sphere(model, 0.75, Vector3(0, -0.2, 0.3), Color(0.9, 0.9, 0.9)).scale = Vector3(0.95, 0.7, 2.6)
			var fin := P._box(model, Vector3(0.1, 1.2, 1.0), Vector3(0, 1.0, -0.2), c)
			fin.rotation_degrees.x = -25
			var tf := P._box(model, Vector3(0.1, 1.8, 0.8), Vector3(0, 0.2, -2.8), c)
			tf.rotation_degrees.x = 20
			for x in [-0.9, 0.9]:
				var pf := P._box(model, Vector3(1.2, 0.08, 0.6), Vector3(x, -0.4, 0.8), c)
				pf.rotation_degrees.z = -20 if x < 0 else 20
			P._box(model, Vector3(0.9, 0.12, 0.5), Vector3(0, -0.35, 2.3), Color(0.25, 0.05, 0.05))
			_eyes(model, 0.2, 2.2, 0.55, 0.1)
			top = 1.5
	return {"legs": legs, "wings": wings, "top": top}
