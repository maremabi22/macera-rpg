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
		"tas_duvar":
			P._box(n, Vector3(3.0, 2.4, 0.7), Vector3(0, 1.2, 0), Color(0.55, 0.53, 0.5))
			for i in 4:
				P._box(n, Vector3(0.5, 0.4, 0.75), Vector3(-1.2 + i * 0.8, 2.6, 0), Color(0.5, 0.48, 0.46))
		"taret":
			P._cyl(n, 0.9, 0.6, Vector3(0, 0.3, 0), Color(0.35, 0.35, 0.38), 1.1)
			P._cyl(n, 0.25, 1.4, Vector3(0, 1.2, 0), Color(0.4, 0.4, 0.42))
			var head := Node3D.new()
			head.name = "kafa"
			head.position.y = 2.0
			n.add_child(head)
			P._box(head, Vector3(0.9, 0.6, 1.0), Vector3.ZERO, Color(0.45, 0.5, 0.4))
			P._cyl(head, 0.08, 1.4, Vector3(0.15, 0.05, 0.9), Color(0.2, 0.2, 0.2)).rotation.x = PI * 0.5
			P._cyl(head, 0.08, 1.4, Vector3(-0.15, 0.05, 0.9), Color(0.2, 0.2, 0.2)).rotation.x = PI * 0.5
		"lazer_taret":
			P._cyl(n, 0.8, 0.5, Vector3(0, 0.25, 0), Color(0.85, 0.87, 0.92), 1.0)
			P._cyl(n, 0.15, 2.2, Vector3(0, 1.4, 0), Color(0.3, 0.32, 0.4))
			var head := Node3D.new()
			head.name = "kafa"
			head.position.y = 2.7
			n.add_child(head)
			P._sphere(head, 0.55, Vector3.ZERO, Color(0.9, 0.92, 0.96))
			P._cyl(head, 0.1, 1.2, Vector3(0, 0, 0.7), Color(0.25, 0.25, 0.3)).rotation.x = PI * 0.5
			P._sphere(head, 0.12, Vector3(0, 0, 1.3), Color(1.0, 0.2, 0.3), 5.0)
		"reaktor":
			P._cyl(n, 3.2, 1.0, Vector3(0, 0.5, 0), Color(0.75, 0.77, 0.8))
			P._cyl(n, 2.0, 5.0, Vector3(0, 3.0, 0), Color(0.9, 0.92, 0.95), 2.4)
			var core := P._sphere(n, 1.3, Vector3(0, 6.2, 0), Color(0.45, 0.85, 1.0), 4.0)
			core.name = "cekirdek"
			for i in 3:
				var ring := TorusMesh.new()
				ring.inner_radius = 1.7
				ring.outer_radius = 1.9
				var r := P._mi(n, ring, Vector3(0, 6.2, 0), Color(0.75, 0.8, 0.9), 0.5)
				r.rotation = Vector3(i * 1.0, i * 0.7, 0)
				r.name = "halka%d" % i
			for i in 4:
				var a := i * TAU / 4.0
				P._box(n, Vector3(0.5, 4.0, 0.5), Vector3(cos(a) * 2.7, 2.5, sin(a) * 2.7), Color(0.35, 0.4, 0.5))
			var l := OmniLight3D.new()
			l.light_color = Color(0.45, 0.85, 1.0)
			l.omni_range = 18.0
			l.light_energy = 2.0
			l.position.y = 6.2
			n.add_child(l)
		"kalkan":
			P._cyl(n, 0.8, 1.2, Vector3(0, 0.6, 0), Color(0.6, 0.62, 0.7))
			P._sphere(n, 0.4, Vector3(0, 1.5, 0), Color(0.4, 0.8, 1.0), 4.0)
			var dome := P._sphere(n, 14.0, Vector3.ZERO, Color(0.4, 0.75, 1.0, 0.12), 0.6)
			dome.name = "kubbe"
			dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			dome.material_override = dome.material_override.duplicate()
			(dome.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
			(dome.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"isinlanma":
			var ring := TorusMesh.new()
			ring.inner_radius = 1.6
			ring.outer_radius = 2.0
			var r := P._mi(n, ring, Vector3(0, 2.1, 0), Color(0.3, 0.3, 0.38))
			r.rotation.x = PI * 0.5
			var portal := P._cyl(n, 1.6, 0.05, Vector3(0, 2.1, 0), Color(0.6, 0.35, 1.0, 0.7), 1.6, 3.0)
			portal.rotation.x = PI * 0.5
			portal.name = "kapi"
			P._box(n, Vector3(4.4, 0.3, 1.2), Vector3(0, 0.15, 0), Color(0.45, 0.45, 0.5))
		"hasat":
			P._box(n, Vector3(1.4, 1.0, 1.4), Vector3(0, 0.8, 0), Color(0.95, 0.75, 0.2))
			P._sphere(n, 0.5, Vector3(0, 1.6, 0), Color(0.3, 0.3, 0.35))
			P._sphere(n, 0.15, Vector3(0, 1.7, 0.42), Color(0.3, 1.0, 0.5), 4.0)
			for x in [-0.75, 0.75]:
				P._cyl(n, 0.35, 0.3, Vector3(x, 0.35, 0), Color(0.15, 0.15, 0.15)).rotation.z = PI * 0.5
			var arm := P._box(n, Vector3(0.15, 0.15, 1.2), Vector3(0.5, 1.2, 0.8), Color(0.6, 0.6, 0.65))
			arm.name = "kol"
	return n

static func resource(kind: String, rng: RandomNumberGenerator) -> Node3D:
	var s := rng.randf_range(0.85, 1.2)
	if Nature.has(kind):
		var nn := Nature.make(kind, rng)
		nn.scale = Vector3.ONE * s
		nn.rotation.y = rng.randf() * TAU
		return nn
	var n := Node3D.new()
	match kind:
		"cakil":
			for i in 3:
				P._sphere(n, 0.12 + rng.randf() * 0.08, Vector3(rng.randf_range(-0.3, 0.3), 0.05, rng.randf_range(-0.3, 0.3)), Color(0.6, 0.6, 0.58)).scale.y = 0.6
		"dal":
			for i in 3:
				var d := P._cyl(n, 0.035, 0.9, Vector3(0, 0.06, 0), Color(0.5, 0.36, 0.2))
				d.rotation = Vector3(PI * 0.5, rng.randf() * PI, 0)
		"ot":
			# sarımsı uzun sazlar: yeşil çimenden kolayca ayrılsın
			# uzun, parlak sarı sazlar ve beyaz püsküller: gündüz de uzaktan seçilsin
			for i in 9:
				var b := P._cyl(n, 0.0, 2.1, Vector3(rng.randf_range(-0.35, 0.35), 1.05, rng.randf_range(-0.35, 0.35)), Color(1.0, 0.82, 0.22), 0.07, 0.35)
				b.rotation.z = rng.randf_range(-0.3, 0.3)
				b.rotation.x = rng.randf_range(-0.2, 0.2)
			for i in 4:
				P._sphere(n, 0.13, Vector3(rng.randf_range(-0.3, 0.3), 2.05, rng.randf_range(-0.3, 0.3)), Color(1.0, 0.97, 0.85), 0.5).scale = Vector3(0.7, 1.8, 0.7)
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
			var h := rng.randf_range(3.2, 5.0)
			var trunk := Color(0.4, 0.27, 0.15)
			P._cyl(n, 0.2, h, Vector3(0, h * 0.5, 0), trunk, 0.32)
			for k in 2:
				var br := P._cyl(n, 0.07, 1.4, Vector3((k * 2 - 1) * 0.45, h * 0.7, 0), trunk, 0.1)
				br.rotation.z = (k * 2 - 1) * -0.8
			var lc := Color(0.18, 0.46, 0.15).lerp(Color(0.32, 0.58, 0.18), rng.randf())
			if rng.randf() < 0.12:
				lc = Color(0.75, 0.45, 0.15)  # sonbahar ağacı
			for k in 6:
				var a := k * TAU / 6.0 + rng.randf() * 0.5
				var r := rng.randf_range(0.9, 1.4)
				var off := Vector3(cos(a) * 0.9, rng.randf_range(-0.3, 0.6), sin(a) * 0.9) if k > 0 else Vector3(0, 0.8, 0)
				P._sphere(n, r, Vector3(0, h + 0.4, 0) + off, lc.lightened(rng.randf_range(-0.1, 0.12)))
		"cam_agaci":
			var h := rng.randf_range(5.0, 7.5)
			P._cyl(n, 0.16, h, Vector3(0, h * 0.5, 0), Color(0.35, 0.22, 0.13), 0.26)
			var pc := Color(0.12, 0.32, 0.2).lerp(Color(0.18, 0.4, 0.25), rng.randf())
			for k in 4:
				var y := h * 0.35 + k * h * 0.17
				var r := 1.8 - k * 0.38
				P._cyl(n, 0.0, h * 0.32, Vector3(0, y + h * 0.12, 0), pc.lightened(k * 0.04), r)
			if rng.randf() < 0.5:
				P._cyl(n, 0.0, 0.5, Vector3(0, h * 0.95, 0), Color(0.95, 0.95, 1.0), 0.45)  # karlı uç
		"kuru_agac":
			var h := rng.randf_range(2.5, 4.0)
			var c := Color(0.45, 0.38, 0.3)
			P._cyl(n, 0.12, h, Vector3(0, h * 0.5, 0), c, 0.22)
			for k in 4:
				var br := P._cyl(n, 0.05, 1.3, Vector3(0, h * (0.5 + k * 0.12), 0), c, 0.07)
				br.rotation = Vector3(0, k * 1.7, 0.9)
				br.position += Vector3(cos(k * 1.7) * 0.4, 0, -sin(k * 1.7) * 0.4)
		"palmiye":
			var t := Node3D.new()
			var lean := rng.randf_range(-0.35, 0.35)
			n.add_child(t)
			var trunk := Color(0.6, 0.48, 0.3)
			var pos := Vector3.ZERO
			for k in 6:
				var seg := P._cyl(t, 0.13 - k * 0.008, 0.85, pos + Vector3(0, 0.42, 0), trunk.darkened((k % 2) * 0.08), 0.15 - k * 0.008)
				seg.rotation.z = lean * (0.3 + k * 0.15)
				pos += Vector3(-sin(seg.rotation.z) * 0.8, cos(seg.rotation.z) * 0.8, 0)
			for i in 8:
				var piv := Node3D.new()
				piv.position = pos
				piv.rotation = Vector3(0, i * TAU / 8.0 + rng.randf() * 0.3, 0)
				t.add_child(piv)
				var lf := P._box(piv, Vector3(0.55, 0.05, 1.3), Vector3(0, 0.1, 0.6), Color(0.25, 0.58, 0.2))
				lf.rotation.x = -0.25
				var lf2 := P._box(piv, Vector3(0.4, 0.05, 1.2), Vector3(0, -0.35, 1.7), Color(0.22, 0.52, 0.18))
				lf2.rotation.x = 0.5
			for i in 3:
				P._sphere(t, 0.17, pos + Vector3(cos(i * 2.1) * 0.25, -0.3, sin(i * 2.1) * 0.25), Color(0.45, 0.3, 0.15))
		"uyku_cali":
			P._sphere(n, 0.45, Vector3(0, 0.35, 0), Color(0.22, 0.38, 0.25)).scale = Vector3(1, 0.8, 1)
			for i in 7:
				var a := rng.randf() * TAU
				P._sphere(n, 0.07, Vector3(cos(a) * 0.4, 0.3 + rng.randf() * 0.3, sin(a) * 0.4), Color(0.55, 0.25, 0.8), 0.4)
		"kaya":
			P._sphere(n, 1.0, Vector3(0, 0.4, 0), Color(0.5, 0.5, 0.5)).scale = Vector3(1.2, 0.8, 1.0)
			P._sphere(n, 0.6, Vector3(0.7, 0.3, 0.3), Color(0.55, 0.55, 0.53))
		"kum":
			P._sphere(n, 0.8, Vector3(0, 0.0, 0), Color(0.95, 0.88, 0.6)).scale = Vector3(1, 0.5, 1)
		"bakir", "kalay", "demir", "komur", "titanyum", "altin":
			var base := Color(0.45, 0.43, 0.42)
			var ore: Color
			match kind:
				"bakir": ore = Color(0.9, 0.5, 0.25)
				"kalay": ore = Color(0.85, 0.88, 0.92)
				"demir": ore = Color(0.65, 0.35, 0.28)
				"komur": ore = Color(0.08, 0.08, 0.08)
				"altin": ore = Color(1.0, 0.82, 0.25)
				_: ore = Color(0.75, 0.82, 0.95)
			if kind == "titanyum":
				base = Color(0.35, 0.37, 0.42)
			P._sphere(n, 1.0, Vector3(0, 0.5, 0), base).scale = Vector3(1.1, 0.9, 1.0)
			for i in 6:
				var a := rng.randf() * TAU
				var y := rng.randf_range(0.3, 1.1)
				var glow := 0.6 if kind == "titanyum" else (0.5 if kind == "altin" else 0.0)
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
		"tas_duvar": return 1.4
		"taret": return 0.9
		"lazer_taret": return 0.8
		"reaktor": return 3.2
		"kalkan": return 0.8
		"isinlanma": return 0.0
		"hasat": return 0.8
	return 1.0

static func resource_radius(kind: String) -> float:
	match kind:
		"agac", "cam_agaci": return 0.5
		"palmiye", "kuru_agac": return 0.3
		"kaya", "bakir", "kalay", "demir", "komur", "titanyum", "altin": return 1.0
		"uranyum": return 0.8
	return 0.0
