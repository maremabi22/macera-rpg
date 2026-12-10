extends RefCounted
# Binaların ve kaynakların görünüşleri (basit şekillerden).

const P = preload("res://player.gd")

static func building(id: String) -> Node3D:
	var n := Node3D.new()
	n.name = id
	match id:
		"ates":
			for i in 8:
				var a := i * TAU / 8.0
				P._sphere(n, 0.18, Vector3(cos(a) * 0.6, 0.1, sin(a) * 0.6), Color(0.5, 0.5, 0.5))
			for i in 3:
				var lg := P._cyl(n, 0.07, 0.9, Vector3(0, 0.2, 0), Color(0.45, 0.3, 0.15))
				lg.rotation_degrees = Vector3(70, i * 60, 0)
			var fl := P._cyl(n, 0.0, 0.7, Vector3(0, 0.5, 0), Color(1.0, 0.55, 0.1), 0.3, 3.0)
			fl.name = "alev"
			P._cyl(n, 0.0, 0.45, Vector3(0, 0.45, 0), Color(1.0, 0.9, 0.3), 0.18, 4.0)
			var l := OmniLight3D.new()
			l.name = "isik"
			l.light_color = Color(1.0, 0.6, 0.25)
			l.omni_range = 9.0
			l.light_energy = 1.6
			l.position.y = 1.0
			n.add_child(l)
		"kulube":
			var w := Color(0.55, 0.38, 0.2)
			P._box(n, Vector3(3.2, 2.0, 3.0), Vector3(0, 1.0, 0), w)
			var roof := PrismMesh.new()
			roof.size = Vector3(3.8, 1.4, 3.4)
			P._mi(n, roof, Vector3(0, 2.7, 0), Color(0.75, 0.65, 0.3))
			P._box(n, Vector3(0.9, 1.5, 0.1), Vector3(0, 0.75, 1.51), Color(0.3, 0.2, 0.1))
		"ocak":
			var s := Color(0.55, 0.5, 0.45)
			P._cyl(n, 1.0, 1.6, Vector3(0, 0.8, 0), s, 1.3)
			P._sphere(n, 1.0, Vector3(0, 1.6, 0), s).scale = Vector3(1, 0.6, 1)
			P._cyl(n, 0.3, 1.2, Vector3(0, 2.4, 0), s.darkened(0.2))
			P._box(n, Vector3(0.7, 0.6, 0.3), Vector3(0, 0.5, 1.05), Color(1.0, 0.45, 0.1), 3.0)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.5, 0.2)
			l.omni_range = 5.0
			l.position = Vector3(0, 0.8, 1.6)
			n.add_child(l)
		"duvar":
			for i in 5:
				P._cyl(n, 0.16, 2.0, Vector3(-1.2 + i * 0.6, 1.0, 0), Color(0.5, 0.35, 0.18))
				P._cyl(n, 0.0, 0.3, Vector3(-1.2 + i * 0.6, 2.15, 0), Color(0.5, 0.35, 0.18), 0.16)
			P._box(n, Vector3(2.8, 0.15, 0.1), Vector3(0, 1.4, 0.15), Color(0.4, 0.28, 0.14))
		"demirhane":
			P._box(n, Vector3(4.0, 2.6, 3.4), Vector3(0, 1.3, 0), Color(0.45, 0.42, 0.4))
			var roof := PrismMesh.new()
			roof.size = Vector3(4.4, 1.2, 3.8)
			P._mi(n, roof, Vector3(0, 3.2, 0), Color(0.35, 0.2, 0.15))
			P._box(n, Vector3(0.7, 2.5, 0.7), Vector3(1.3, 4.0, -0.8), Color(0.35, 0.33, 0.32))
			P._box(n, Vector3(0.9, 0.35, 0.45), Vector3(-1.0, 0.8, 2.3), Color(0.25, 0.25, 0.28))
			P._box(n, Vector3(0.4, 0.6, 0.35), Vector3(-1.0, 0.3, 2.3), Color(0.25, 0.25, 0.28))
			P._box(n, Vector3(1.2, 1.5, 0.1), Vector3(0.6, 0.75, 1.71), Color(1.0, 0.5, 0.15), 1.5)
		"fabrika":
			P._box(n, Vector3(7.0, 4.0, 5.0), Vector3(0, 2.0, 0), Color(0.6, 0.3, 0.22))
			P._box(n, Vector3(7.2, 0.4, 5.2), Vector3(0, 4.1, 0), Color(0.3, 0.3, 0.32))
			for x in [-2.2, 0.0, 2.2]:
				P._box(n, Vector3(1.2, 1.0, 0.1), Vector3(x, 2.4, 2.51), Color(1.0, 0.85, 0.5), 1.2)
			for x in [-2.0, 1.5]:
				P._cyl(n, 0.45, 5.0, Vector3(x, 6.5, -1.2), Color(0.45, 0.25, 0.2), 0.6)
				var smoke := CPUParticles3D.new()
				smoke.position = Vector3(x, 9.1, -1.2)
				smoke.amount = 12
				smoke.lifetime = 3.0
				smoke.direction = Vector3(0.3, 1, 0)
				smoke.spread = 15.0
				smoke.initial_velocity_min = 1.0
				smoke.initial_velocity_max = 2.0
				smoke.gravity = Vector3.ZERO
				smoke.scale_amount_min = 0.8
				smoke.scale_amount_max = 1.8
				var sm := SphereMesh.new()
				sm.radius = 0.5
				sm.height = 1.0
				sm.radial_segments = 6
				sm.rings = 3
				smoke.mesh = sm
				smoke.material_override = P.mat(Color(0.6, 0.6, 0.6, 0.55))
				n.add_child(smoke)
		"jenerator":
			P._box(n, Vector3(3.0, 1.8, 2.0), Vector3(0, 0.9, 0), Color(0.3, 0.45, 0.3))
			P._cyl(n, 0.7, 2.6, Vector3(0, 1.0, 0), Color(0.6, 0.62, 0.66)).rotation_degrees.z = 90
			P._box(n, Vector3(0.5, 0.5, 0.05), Vector3(0.8, 1.2, 1.03), Color(1.0, 0.9, 0.2), 2.5)
			P._cyl(n, 0.12, 6.0, Vector3(-2.2, 3.0, 0), Color(0.75, 0.75, 0.78))
			var rot := Node3D.new()
			rot.name = "pervane"
			rot.position = Vector3(-2.2, 6.0, 0.25)
			n.add_child(rot)
			for i in 3:
				var bl := P._box(rot, Vector3(0.25, 2.4, 0.06), Vector3(0, 1.2, 0), Color(0.95, 0.95, 0.95))
				var piv := Node3D.new()
				rot.add_child(piv)
				bl.reparent(piv, false)
				piv.rotation.z = i * TAU / 3.0
		"lamba":
			P._cyl(n, 0.08, 4.0, Vector3(0, 2.0, 0), Color(0.3, 0.3, 0.32))
			P._box(n, Vector3(0.9, 0.1, 0.1), Vector3(0.4, 4.0, 0), Color(0.3, 0.3, 0.32))
			P._sphere(n, 0.2, Vector3(0.8, 3.85, 0), Color(1.0, 0.95, 0.7), 4.0)
			var l := OmniLight3D.new()
			l.name = "isik"
			l.light_color = Color(1.0, 0.95, 0.75)
			l.omni_range = 14.0
			l.light_energy = 1.4
			l.position = Vector3(0.8, 3.6, 0)
			n.add_child(l)
		"laboratuvar":
			P._box(n, Vector3(6.0, 3.0, 5.0), Vector3(0, 1.5, 0), Color(0.92, 0.94, 0.96))
			P._sphere(n, 2.0, Vector3(0, 3.0, 0), Color(0.6, 0.85, 1.0, 0.45)).scale = Vector3(1, 0.8, 1)
			P._box(n, Vector3(1.4, 2.0, 0.1), Vector3(0, 1.0, 2.51), Color(0.4, 0.75, 0.95), 0.6)
			P._cyl(n, 0.05, 2.0, Vector3(2.4, 4.0, -1.8), Color(0.6, 0.6, 0.6))
			P._sphere(n, 0.5, Vector3(2.4, 5.0, -1.8), Color(0.85, 0.85, 0.9)).scale = Vector3(1, 0.3, 1)
		"rampa":
			P._cyl(n, 5.0, 0.8, Vector3(0, 0.4, 0), Color(0.55, 0.55, 0.58))
			P._cyl(n, 3.0, 0.1, Vector3(0, 0.85, 0), Color(0.95, 0.8, 0.1))
			for i in 4:
				var y := 2.0 + i * 3.2
				P._box(n, Vector3(0.3, 3.2, 0.3), Vector3(3.6, y, -0.6), Color(0.85, 0.2, 0.15))
				P._box(n, Vector3(0.3, 3.2, 0.3), Vector3(3.6, y, 0.6), Color(0.85, 0.2, 0.15))
				P._box(n, Vector3(0.3, 0.2, 1.5), Vector3(3.6, y + 1.5, 0), Color(0.85, 0.2, 0.15))
			P._box(n, Vector3(2.4, 0.25, 0.25), Vector3(2.4, 11.0, 0), Color(0.85, 0.2, 0.15))
		"roket":
			var r := Node3D.new()
			r.name = "govde"
			n.add_child(r)
			P._cyl(r, 1.0, 9.0, Vector3(0, 5.4, 0), Color(0.95, 0.95, 0.97))
			P._cyl(r, 0.0, 3.0, Vector3(0, 11.4, 0), Color(0.85, 0.15, 0.15), 1.0)
			P._cyl(r, 1.02, 0.6, Vector3(0, 7.5, 0), Color(0.15, 0.3, 0.7))
			P._sphere(r, 0.35, Vector3(0, 8.6, 0.85), Color(0.5, 0.8, 1.0), 0.8)
			for i in 4:
				var piv := Node3D.new()
				piv.rotation.y = i * TAU / 4.0
				r.add_child(piv)
				P._box(piv, Vector3(0.1, 2.2, 1.4), Vector3(0, 1.8, 1.3), Color(0.85, 0.15, 0.15))
			P._cyl(r, 0.7, 0.8, Vector3(0, 0.6, 0), Color(0.3, 0.3, 0.32), 0.9)
	return n

static func resource(kind: String, rng: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	var s := rng.randf_range(0.85, 1.2)
	match kind:
		"cakil":
			for i in 3:
				P._sphere(n, 0.12 + rng.randf() * 0.08, Vector3(rng.randf_range(-0.3, 0.3), 0.05, rng.randf_range(-0.3, 0.3)), Color(0.6, 0.6, 0.58)).scale.y = 0.6
		"dal":
			for i in 3:
				var d := P._cyl(n, 0.035, 0.9, Vector3(0, 0.06, 0), Color(0.5, 0.36, 0.2))
				d.rotation = Vector3(PI * 0.5, rng.randf() * PI, 0)
		"ot":
			for i in 6:
				var b := P._cyl(n, 0.0, 0.8, Vector3(rng.randf_range(-0.25, 0.25), 0.4, rng.randf_range(-0.25, 0.25)), Color(0.45, 0.72, 0.25), 0.05)
				b.rotation.z = rng.randf_range(-0.3, 0.3)
		"cali":
			P._sphere(n, 0.5, Vector3(0, 0.4, 0), Color(0.2, 0.5, 0.2)).scale = Vector3(1, 0.8, 1)
			for i in 6:
				var a := rng.randf() * TAU
				P._sphere(n, 0.07, Vector3(cos(a) * 0.45, 0.35 + rng.randf() * 0.3, sin(a) * 0.45), Color(0.9, 0.1, 0.15))
		"kil":
			P._cyl(n, 0.9, 0.12, Vector3(0, 0.04, 0), Color(0.7, 0.42, 0.28), 1.0)
			P._sphere(n, 0.3, Vector3(0.2, 0.1, 0.1), Color(0.72, 0.45, 0.3)).scale.y = 0.5
		"cakmak":
			P._box(n, Vector3(0.4, 0.3, 0.35), Vector3(0, 0.15, 0), Color(0.25, 0.25, 0.3)).rotation = Vector3(0.3, 0.5, 0.2)
			P._box(n, Vector3(0.25, 0.2, 0.25), Vector3(0.3, 0.1, 0.1), Color(0.3, 0.3, 0.35)).rotation = Vector3(0.1, 0.9, 0.4)
		"agac":
			var h := rng.randf_range(3.0, 4.5)
			P._cyl(n, 0.22, h, Vector3(0, h * 0.5, 0), Color(0.42, 0.28, 0.15), 0.3)
			var lc := Color(0.2, 0.5, 0.18).lerp(Color(0.3, 0.6, 0.2), rng.randf())
			P._sphere(n, 1.5, Vector3(0, h + 0.5, 0), lc)
			P._sphere(n, 1.1, Vector3(0.6, h + 1.3, 0.2), lc.lightened(0.08))
			P._sphere(n, 1.0, Vector3(-0.6, h + 1.0, -0.3), lc.darkened(0.08))
		"palmiye":
			var t := Node3D.new()
			t.rotation.z = rng.randf_range(-0.25, 0.25)
			n.add_child(t)
			P._cyl(t, 0.15, 4.5, Vector3(0, 2.25, 0), Color(0.6, 0.48, 0.3), 0.22)
			for i in 6:
				var piv := Node3D.new()
				piv.position.y = 4.5
				piv.rotation = Vector3(0, i * TAU / 6.0, 0)
				t.add_child(piv)
				var lf := P._box(piv, Vector3(0.5, 0.06, 2.2), Vector3(0, -0.3, 1.0), Color(0.25, 0.6, 0.2))
				lf.rotation.x = 0.35
			for i in 3:
				P._sphere(t, 0.17, Vector3(cos(i * 2.1) * 0.25, 4.2, sin(i * 2.1) * 0.25), Color(0.45, 0.3, 0.15))
		"kaya":
			P._sphere(n, 1.0, Vector3(0, 0.4, 0), Color(0.5, 0.5, 0.5)).scale = Vector3(1.2, 0.8, 1.0)
			P._sphere(n, 0.6, Vector3(0.7, 0.3, 0.3), Color(0.55, 0.55, 0.53))
		"kum":
			P._sphere(n, 0.8, Vector3(0, 0.0, 0), Color(0.95, 0.88, 0.6)).scale = Vector3(1, 0.5, 1)
		"bakir", "kalay", "demir", "komur", "titanyum":
			var base := Color(0.45, 0.43, 0.42)
			var ore: Color
			match kind:
				"bakir": ore = Color(0.9, 0.5, 0.25)
				"kalay": ore = Color(0.85, 0.88, 0.92)
				"demir": ore = Color(0.65, 0.35, 0.28)
				"komur": ore = Color(0.08, 0.08, 0.08)
				_: ore = Color(0.75, 0.82, 0.95)
			if kind == "titanyum":
				base = Color(0.35, 0.37, 0.42)
			P._sphere(n, 1.0, Vector3(0, 0.5, 0), base).scale = Vector3(1.1, 0.9, 1.0)
			for i in 6:
				var a := rng.randf() * TAU
				var y := rng.randf_range(0.3, 1.1)
				var glow := 0.6 if kind == "titanyum" else 0.0
				P._box(n, Vector3(0.3, 0.25, 0.3), Vector3(cos(a) * 0.9, y, sin(a) * 0.9), ore, glow).rotation = Vector3(a, a, 0)
		"petrol":
			P._cyl(n, 1.2, 0.06, Vector3(0, 0.03, 0), Color(0.05, 0.04, 0.06), 1.4)
			for i in 3:
				P._sphere(n, 0.15, Vector3(rng.randf_range(-0.6, 0.6), 0.06, rng.randf_range(-0.6, 0.6)), Color(0.1, 0.08, 0.12)).scale.y = 0.4
			P._box(n, Vector3(0.15, 1.6, 0.15), Vector3(1.4, 0.8, 0), Color(0.2, 0.2, 0.2))
		"kuvars":
			for i in 5:
				var c := P._cyl(n, 0.0, rng.randf_range(0.8, 1.6), Vector3(0, 0.5, 0), Color(0.85, 0.75, 1.0, 0.8), 0.22, 0.8)
				c.rotation = Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5))
				c.position = Vector3(rng.randf_range(-0.3, 0.3), 0.5, rng.randf_range(-0.3, 0.3))
		"uranyum":
			P._sphere(n, 0.8, Vector3(0, 0.3, 0), Color(0.2, 0.18, 0.18)).scale.y = 0.7
			for i in 4:
				var c := P._cyl(n, 0.0, 1.2, Vector3(0, 0.8, 0), Color(0.4, 1.0, 0.3), 0.2, 3.0)
				c.rotation = Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
			var l := OmniLight3D.new()
			l.light_color = Color(0.4, 1.0, 0.3)
			l.omni_range = 4.0
			l.position.y = 1.0
			n.add_child(l)
	n.scale = Vector3.ONE * s
	n.rotation.y = rng.randf() * TAU
	return n

static func building_radius(id: String) -> float:
	match id:
		"ates": return 0.8
		"kulube": return 2.2
		"ocak": return 1.2
		"duvar": return 1.3
		"demirhane": return 2.5
		"fabrika": return 4.0
		"jenerator": return 1.8
		"lamba": return 0.3
		"laboratuvar": return 3.5
		"rampa": return 4.5
		"roket": return 1.2
	return 1.0

static func resource_radius(kind: String) -> float:
	match kind:
		"agac": return 0.5
		"palmiye": return 0.3
		"kaya", "bakir", "kalay", "demir", "komur", "titanyum": return 1.0
		"uranyum": return 0.8
	return 0.0
