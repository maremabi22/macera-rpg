extends RefCounted
class_name Fx
## Yetenek efektleri: parlayan kıvılcımlar, şok dalgaları, ışık sütunları, buz dikenleri.
## Hepsi kendi kendini siler. Renkler parlaklığı 1'in üstüne çıkarılarak "glow" (parlama) alır.

static var _dot_tex: Texture2D
static var _add_mat: StandardMaterial3D


## Yumuşak kenarlı yuvarlak nokta dokusu (bütün kıvılcımlar bunu kullanır).
static func dot_tex() -> Texture2D:
	if _dot_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.7))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		_dot_tex = t
	return _dot_tex


## Kıvılcımlar için ortak malzeme: ekrana bakan, ışık ekleyen (additive) nokta.
static func spark_mat() -> StandardMaterial3D:
	if _add_mat == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = dot_tex()
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_add_mat = m
	return _add_mat


## Işık ekleyen düz renk malzeme (halka, sütun, kubbe).
static func add_mat(col: Color, k := 1.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_color = Color(col.r * k, col.g * k, col.b * k, col.a)
	return m


static func _fade_ramp(col: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(col.r * 1.25, col.g * 1.25, col.b * 1.25, 0.9))
	g.add_point(0.4, Color(col, 0.55))
	g.set_color(1, Color(col.r, col.g, col.b, 0))
	return g


static func _shrink() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(0.6, 0.7))
	c.add_point(Vector2(1, 0))
	return c


## Kıvılcım patlaması. up: yukarı doğru hız, grav: yerçekimi, sz: nokta boyu.
static func sparks(root: Node, pos: Vector3, col: Color, n: int, spd := 5.0, sz := 0.28, life := 0.8, grav := -6.0, spread := 80.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(sz, sz)
	q.material = spark_mat()
	p.mesh = q
	p.amount = maxi(1, n)
	p.one_shot = true
	p.explosiveness = 0.92
	p.lifetime = life
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = spd * 0.5
	p.initial_velocity_max = spd
	p.gravity = Vector3(0, grav, 0)
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.scale_amount_curve = _shrink()
	p.color_ramp = _fade_ramp(col)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	root.get_tree().create_timer(life + 0.6).timeout.connect(p.queue_free)
	return p


## Hareket eden bir şeyin arkasında kalan iz (alev, buz, bıçak). Sahibi silinince iz de gider.
static func trail(owner: Node3D, col: Color, sz := 0.35, amount := 26, life := 0.4) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(sz, sz)
	q.material = spark_mat()
	p.mesh = q
	p.amount = amount
	p.lifetime = life
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_curve = _shrink()
	p.color_ramp = _fade_ramp(col)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	owner.add_child(p)
	return p


## Yerde genişleyen parlak şok dalgası + ince dış halka.
static func shockwave(root: Node, pos: Vector3, r: float, col: Color, dur := 0.45) -> void:
	for layer in 2:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.9 if layer == 0 else 0.97
		tm.outer_radius = 1.0
		tm.rings = 48
		tm.ring_segments = 6
		var mt := add_mat(Color(col, 0.55 if layer == 0 else 0.8), 1.2 if layer == 0 else 1.6)
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		mi.material_override = mt
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		mi.global_position = pos + Vector3(0, 0.25 + layer * 0.1, 0)
		mi.scale = Vector3(0.3, 0.25 if layer == 0 else 0.5, 0.3)
		var d := dur * (1.0 if layer == 0 else 1.25)
		var tw := mi.create_tween().set_parallel(true)
		tw.tween_property(mi, "scale", Vector3(r, 0.12 if layer == 0 else 0.25, r), d).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(mt, "albedo_color:a", 0.0, d).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(mi.queue_free)
	# yere yayılan parlak leke
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	cm.radial_segments = 32
	disc.mesh = cm
	var dm := add_mat(Color(col, 0.22), 1.0)
	disc.material_override = dm
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(disc)
	disc.global_position = pos + Vector3(0, 0.12, 0)
	disc.scale = Vector3(0.4, 1, 0.4)
	var tw2 := disc.create_tween().set_parallel(true)
	tw2.tween_property(disc, "scale", Vector3(r * 0.95, 1, r * 0.95), dur * 0.7).set_ease(Tween.EASE_OUT)
	tw2.tween_property(dm, "albedo_color:a", 0.0, dur * 1.1)
	tw2.chain().tween_callback(disc.queue_free)


## Kısa süre yanıp sönen ışık (çevreyi aydınlatır).
static var _lights := 0
const MAX_LIGHTS := 2   # telefonda her ışık her nesneyi bir kez daha çizdirir; aynı anda en fazla 2

static func flash(root: Node, pos: Vector3, col: Color, energy := 3.0, rng := 7.0, dur := 0.4) -> void:
	if _lights >= MAX_LIGHTS:
		return
	_lights += 1
	var l := OmniLight3D.new()
	l.tree_exited.connect(func(): _lights -= 1)
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = false
	root.add_child(l)
	l.global_position = pos + Vector3(0, 1.2, 0)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


## Gökten inen ışık sütunu (şifa, kutsal patlama).
static func pillar(root: Node, pos: Vector3, col: Color, r := 1.2, h := 9.0, dur := 0.8) -> void:
	for layer in 2:
		var cm := CylinderMesh.new()
		cm.top_radius = r * (0.55 if layer == 0 else 1.0)
		cm.bottom_radius = r * (0.55 if layer == 0 else 1.0)
		cm.height = h
		cm.radial_segments = 20
		cm.cap_top = false
		cm.cap_bottom = false
		var mt := add_mat(Color(col, 0.4 if layer == 0 else 0.16), 1.3)
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = mt
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		mi.global_position = pos + Vector3(0, h * 0.5, 0)
		mi.scale = Vector3(0.1, 1, 0.1)
		var tw := mi.create_tween()
		tw.tween_property(mi, "scale", Vector3(1, 1, 1), dur * 0.2).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(mi, "rotation:y", PI, dur)
		tw.tween_property(mi, "scale", Vector3(0.05, 1, 0.05), dur * 0.8).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(mt, "albedo_color:a", 0.0, dur * 0.8)
		tw.tween_callback(mi.queue_free)


## Yükselen kıvılcımlar (şifa, aura).
static func rise(root: Node, pos: Vector3, col: Color, n: int, r := 1.0, life := 1.2) -> void:
	var p := sparks(root, pos, col, n, 1.2, 0.22, life, 2.5, 25.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = r
	p.emission_ring_inner_radius = r * 0.3
	p.emission_ring_height = 0.2
	p.explosiveness = 0.4


## Yerden fırlayan buz dikenleri.
static func ice_spikes(root: Node, pos: Vector3, r: float, gh: Callable) -> void:
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.75, 0.93, 1.0, 0.85)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.emission_enabled = true
	mt.emission = Color("#7fd8ff")
	mt.emission_energy_multiplier = 0.9
	mt.metallic_specular = 1.0
	mt.roughness = 0.1
	var n := 14
	for k in n:
		var a := TAU * k / n + randf_range(-0.15, 0.15)
		var d := r * randf_range(0.45, 0.95)
		var x := pos.x + cos(a) * d
		var z := pos.z + sin(a) * d
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = randf_range(0.18, 0.32)
		cm.height = randf_range(0.9, 1.7)
		cm.radial_segments = 5
		cm.rings = 1
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = mt
		root.add_child(mi)
		var y: float = gh.call(x, z)
		mi.global_position = Vector3(x, y - cm.height * 0.5, z)
		mi.rotation = Vector3(randf_range(-0.35, 0.35), randf() * TAU, randf_range(-0.35, 0.35))
		var tw := mi.create_tween()
		tw.tween_interval(k * 0.012)
		tw.tween_property(mi, "global_position:y", y + cm.height * 0.35, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.9)
		tw.tween_property(mi, "global_position:y", y - cm.height * 0.6, 0.35).set_ease(Tween.EASE_IN)
		tw.tween_callback(mi.queue_free)


## Yerde parlayan çatlaklar (Yer Sarsıntısı, meteor çarpması).
static func cracks(root: Node, pos: Vector3, r: float, col: Color, gh: Callable, n := 9) -> void:
	for k in n:
		var a := TAU * k / n + randf_range(-0.25, 0.25)
		var len := r * randf_range(0.55, 1.0)
		var bm := BoxMesh.new()
		bm.size = Vector3(0.1, 0.04, len)
		var mt := add_mat(Color(col, 0.8), 1.3)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = mt
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		var mid := Vector3(pos.x + cos(a) * len * 0.5, 0, pos.z + sin(a) * len * 0.5)
		mid.y = gh.call(mid.x, mid.z) + 0.06
		mi.global_position = mid
		mi.rotation.y = -a + PI / 2.0
		mi.scale = Vector3(1, 1, 0.1)
		var tw := mi.create_tween()
		tw.tween_property(mi, "scale", Vector3(1, 1, 1), 0.12).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.5)
		tw.tween_property(mt, "albedo_color:a", 0.0, 0.7)
		tw.tween_callback(mi.queue_free)


## Kahramanın etrafında dönen parlak kılıç izi (Dönen Kılıç).
static func blade_arc(owner: Node3D, col: Color, r: float, dur: float) -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	tm.rings = 40
	tm.ring_segments = 4
	var mt := add_mat(Color(col, 0.45), 1.4)
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 1.0, 0)
	mi.scale = Vector3(r * 0.6, 0.25, r * 0.6)
	owner.add_child(mi)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(r, 0.12, r), dur).set_ease(Tween.EASE_OUT)
	tw.tween_property(mt, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


## Genişleyip sönen yarı saydam kubbe (Kutsal Kalkan, Buz Halkası).
static func dome(root: Node, pos: Vector3, col: Color, r: float, dur := 0.6) -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 24
	sm.rings = 12
	var mt := add_mat(Color(col, 0.12), 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.global_position = pos + Vector3(0, 0.6, 0)
	mi.scale = Vector3.ONE * 0.3
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(r, r * 0.8, r), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(mt, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


## Mor-siyah duman bulutu (Gölge Adımı, Gölge Pelerini). Duman koyulaştırır, ışık eklemez.
static func smoke(root: Node, pos: Vector3, col: Color, n := 22, r := 0.8) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = dot_tex()
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	q.material = m
	p.mesh = q
	p.amount = n
	p.one_shot = true
	p.explosiveness = 0.85
	p.lifetime = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = r
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, 1.2, 0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.5))
	sc.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = sc
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.75))
	g.set_color(1, Color(col.darkened(0.6), 0.0))
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	root.get_tree().create_timer(1.8).timeout.connect(p.queue_free)


## Kameraya bakan parlak kesik çizgisi (kılıç/hançer vuruşu).
static func slash(root: Node, pos: Vector3, col: Color, ln := 2.2, ang := 0.0, dur := 0.25) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(ln, ln * 0.09)
	var m := add_mat(Color(col, 0.95), 1.8)
	m.albedo_texture = dot_tex()
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	mi.global_position = pos
	var cam := root.get_viewport().get_camera_3d()
	if cam != null:
		mi.look_at(cam.global_position, Vector3.UP, true)
	mi.rotate_object_local(Vector3.BACK, ang)
	mi.scale = Vector3(0.2, 1, 1)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(1, 1, 1), dur * 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, dur * 0.65)
	tw.tween_callback(mi.queue_free)


## Parlak küre patlaması (nova).
static func nova(root: Node, pos: Vector3, col: Color, r: float, dur := 0.45) -> void:
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 20
	sm.rings = 10
	for layer in 2:
		var m := add_mat(Color(col if layer == 0 else col.lightened(0.25), 0.5 if layer == 0 else 0.6), 1.3)
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		mi.global_position = pos
		mi.scale = Vector3.ONE * 0.1
		var rr := r if layer == 0 else r * 0.45
		var tw := mi.create_tween().set_parallel(true)
		tw.tween_property(mi, "scale", Vector3.ONE * rr, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "albedo_color:a", 0.0, dur).set_ease(Tween.EASE_IN)
		tw.chain().tween_callback(mi.queue_free)


## Yetenek canavara değdiğinde çıkan vuruş efekti. k: canavarın boyu (büyük canavarda büyük efekt).
static func impact(root: Node, pos: Vector3, id: String, k := 1.0) -> void:
	var s := clampf(k, 0.8, 2.0)
	var a := randf_range(-0.6, 0.6)
	match id:
		"spin":
			slash(root, pos, Color("#8fdcff"), 2.4 * s, a)
			sparks(root, pos, Color("#9fe0ff"), 10, 6.0, 0.22, 0.4, -4.0, 90.0)
		"dash":
			slash(root, pos, Color("#e8f4ff"), 2.8 * s, 0.1 + a * 0.3)
			sparks(root, pos, Color("#cfe8ff"), 8, 5.0, 0.2, 0.35, -4.0, 90.0)
		"slam":
			nova(root, pos, Color("#ff9a3a"), 1.1 * s, 0.3)
			sparks(root, pos, Color("#ffb347"), 14, 7.0, 0.25, 0.6, -12.0, 50.0)
		"fire":
			nova(root, pos, Color("#ff6a1a"), 1.3 * s, 0.35)
			sparks(root, pos, Color("#ff9a2a"), 16, 5.0, 0.3, 0.6, 2.0, 120.0)
		"ice":
			nova(root, pos, Color("#9fe8ff"), 1.0 * s, 0.3)
			sparks(root, pos, Color("#e0faff"), 14, 6.0, 0.22, 0.6, -8.0, 100.0)
			slash(root, pos, Color("#bff0ff"), 1.6 * s, PI / 4.0, 0.3)
			slash(root, pos, Color("#bff0ff"), 1.6 * s, -PI / 4.0, 0.3)
		"meteor":
			nova(root, pos, Color("#ff7a2a"), 2.2 * s, 0.5)
			sparks(root, pos, Color("#ffb060"), 22, 8.0, 0.32, 0.7, -10.0, 100.0)
		"shadow":
			slash(root, pos, Color("#b48cff"), 2.6 * s, PI / 4.0 + a * 0.2, 0.3)
			slash(root, pos, Color("#b48cff"), 2.6 * s, -PI / 4.0 + a * 0.2, 0.3)
			smoke(root, pos, Color("#2a1a40"), 10, 0.4)
			sparks(root, pos, Color("#9a6cff"), 12, 5.0, 0.25, 0.5, -3.0, 120.0)
			nova(root, pos, Color("#4a2a80"), 0.9 * s, 0.3)   # Gölge Adımı: koyu mor dalga
		"knives":   # Bıçak Yelpazesi: gümüş çoklu küçük kesik + metal kıvılcımı
			for j in 3:
				slash(root, pos + Vector3(randf_range(-0.25, 0.25), randf_range(-0.2, 0.3), 0), Color("#e6ecf5"), 1.4 * s, a + j * 1.05, 0.28)
			sparks(root, pos, Color("#fff4c8"), 14, 7.0, 0.12, 0.25, -12.0, 140.0)
		"ambush":   # Gölge Pelerini pusu vuruşu (3 kat): kızıl çift kesik + kırmızı şok dalgası
			slash(root, pos, Color("#ff2a3a"), 3.0 * s, PI / 3.0 + a * 0.2, 0.35)
			slash(root, pos + Vector3(0, 0.15, 0), Color("#ff6a4a"), 3.0 * s, PI / 3.0 + 0.35 + a * 0.2, 0.35)
			nova(root, pos, Color("#d0102a"), 1.2 * s, 0.35)
			sparks(root, pos, Color("#ff4040"), 18, 7.0, 0.22, 0.45, -6.0, 150.0)
			smoke(root, pos, Color("#300810"), 10, 0.5)
		"pierce":
			slash(root, pos, Color("#7fe0ff"), 2.6 * s, a * 0.2, 0.25)
			sparks(root, pos, Color("#bff0ff"), 12, 6.0, 0.22, 0.4, -4.0, 60.0)
		"trap":
			sparks(root, pos, Color("#b8f08a"), 10, 5.0, 0.24, 0.5, -8.0, 80.0)
			slash(root, pos, Color("#d8f0c8"), 1.8 * s, PI / 2.0, 0.25)
		"rain":
			sparks(root, pos, Color("#c8f0a0"), 5, 3.0, 0.18, 0.3, -8.0, 80.0)
		"holy":
			nova(root, pos, Color("#ffe28a"), 1.3 * s, 0.4)
			sparks(root, pos, Color("#fff1b0"), 14, 4.0, 0.26, 0.7, 3.0, 60.0)
		_:
			sparks(root, pos, Color.WHITE, 8, 5.0, 0.22, 0.4, -6.0, 90.0)
