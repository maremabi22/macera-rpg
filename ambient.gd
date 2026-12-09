extends Node3D
class_name Ambient
## Ortam canlıları (zararsız): çayırda kelebekler, yerde gagalayan ve yaklaşınca kaçan kuşlar,
## gökten geçen kuş sürüsü; ormanda ateş böcekleri; zindanda toz zerreleri ve yarasalar.

var zone := "cayir"
var bugs: Array = []      # kelebekler: {"node", "wings", "vel", "target", "t"}
var birds: Array = []     # yerdeki kuşlar: {"node", "wings", "state", "t", "vel"}
var flock: Array = []     # uçan sürü: {"node", "wings", "off"}
var flock_pos := Vector3.ZERO
var flock_dir := Vector3.RIGHT
var flock_t := 0.0
var bats: Array = []      # yarasalar: {"node", "wings", "a", "r", "h", "spd"}
var motes: CPUParticles3D
var snow: CPUParticles3D   # Karlı Dağlar'da yağan kar
var _t := 0.0

const BUTTERFLY_COLS := [Color("#ffd23f"), Color("#ff8ad8"), Color("#8ad8ff"), Color("#ffffff"), Color("#ff9a3c"), Color("#c3a0ff")]


func setup(z: String, center: Vector3) -> void:
	zone = z
	if z == "cayir":
		for i in 16:
			bugs.append(_butterfly(BUTTERFLY_COLS[i % BUTTERFLY_COLS.size()], center))
		for i in 4:
			var spot := _ring_point(center, 12.0, 26.0)
			for k in 3:
				birds.append(_ground_bird(spot + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))))
		for i in 6:
			var b := _bird_node(Color("#3a3440"), 1.2)
			flock.append({"node": b[0], "wings": b[1], "off": Vector3(-absf(i - 2.5) * 1.3, randf_range(-0.3, 0.3), (i - 2.5) * 1.4)})
		_new_flock(center)
	elif z == "orman":
		motes = _motes(Color("#d8ff7a"), 70, 0.07, Vector3(17, 1.4, 17), 1.4)
	elif z == "dag":
		snow = _snowfall()
	else:
		motes = _motes(Color("#bfb6c8"), 45, 0.035, Vector3(12, 2.0, 12), 1.8)
		for i in 4:
			var b := _bird_node(Color("#1b1620"), 1.4, true)
			bats.append({"node": b[0], "wings": b[1], "a": randf() * TAU, "r": randf_range(5.0, 9.0), "h": randf_range(3.0, 4.2), "spd": randf_range(0.7, 1.1) * (1.0 if i % 2 == 0 else -1.0)})


func tick(dt: float, hero_pos: Vector3) -> void:
	_t += dt
	for b in bugs:
		_tick_bug(b, dt, hero_pos)
	for b in birds:
		_tick_bird(b, dt, hero_pos)
	if not flock.is_empty():
		_tick_flock(dt, hero_pos)
	for b in bats:
		b["a"] += dt * float(b["spd"]) / float(b["r"]) * 4.0
		var n: Node3D = b["node"]
		var a: float = b["a"]
		n.position = hero_pos + Vector3(sin(a) * b["r"], float(b["h"]) + sin(_t * 3.0 + a) * 0.4, cos(a) * b["r"])
		n.rotation.y = a + (PI / 2 if float(b["spd"]) > 0.0 else -PI / 2)
		_flap(b["wings"], _t * 16.0 + a, 0.9)
	if motes != null:
		motes.global_position = hero_pos + Vector3(0, 1.0, 0)
	if snow != null:
		snow.global_position = hero_pos + Vector3(0, 9.0, -2.0)


# ---------------- kelebekler ----------------
func _butterfly(col: Color, center: Vector3) -> Dictionary:
	var n := Node3D.new()
	add_child(n)
	var wings: Array = []
	for s in [-1.0, 1.0]:
		var piv := Node3D.new()
		n.add_child(piv)
		var q := QuadMesh.new()
		q.size = Vector2(0.26, 0.22)
		var w := MeshInstance3D.new()
		w.mesh = q
		w.material_override = _wing_mat(col)
		w.rotation.x = -PI / 2
		w.position = Vector3(0.13 * s, 0, 0)
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piv.add_child(w)
		wings.append([piv, s])
	var body := CapsuleMesh.new()
	body.radius = 0.025
	body.height = 0.16
	var bm := MeshInstance3D.new()
	bm.mesh = body
	bm.material_override = Hero.mat(Color("#2a2228"))
	bm.rotation.x = PI / 2
	n.add_child(bm)
	n.position = _ring_point(center, 3.0, 16.0) + Vector3(0, randf_range(0.6, 1.6), 0)
	return {"node": n, "wings": wings, "vel": Vector3.ZERO, "target": n.position, "t": 0.0, "ph": randf() * TAU}


func _tick_bug(b: Dictionary, dt: float, hero_pos: Vector3) -> void:
	var n: Node3D = b["node"]
	b["t"] -= dt
	if n.position.distance_to(hero_pos) > 24.0:
		n.position = _ring_point(hero_pos, 8.0, 16.0) + Vector3(0, 1.0, 0)
		b["target"] = n.position
	if b["t"] <= 0.0 or n.position.distance_to(b["target"]) < 0.4:
		b["t"] = randf_range(1.5, 4.0)
		b["target"] = n.position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		b["target"].y = randf_range(0.5, 1.8)
	var want: Vector3 = (b["target"] - n.position).normalized() * 1.6
	b["vel"] = (b["vel"] as Vector3).lerp(want, dt * 2.0)
	var v: Vector3 = b["vel"]
	n.position += v * dt + Vector3(0, sin(_t * 5.0 + b["ph"]) * 0.6 * dt, 0)
	if Vector2(v.x, v.z).length() > 0.05:
		n.rotation.y = atan2(v.x, v.z)
	_flap(b["wings"], _t * 18.0 + b["ph"], 1.1)


# ---------------- kuşlar ----------------
## Basit kuş (ya da yarasa): gövde, baş ve iki kanat. Döner: [düğüm, kanatlar]
func _bird_node(col: Color, scl: float, bat := false) -> Array:
	var n := Node3D.new()
	n.scale = Vector3.ONE * scl
	add_child(n)
	var body := SphereMesh.new()
	body.radius = 0.09
	body.height = 0.18
	body.radial_segments = 8
	body.rings = 4
	var bm := MeshInstance3D.new()
	bm.mesh = body
	bm.material_override = Hero.mat(col)
	bm.scale = Vector3(0.9, 0.85, 1.5)
	n.add_child(bm)
	var head := SphereMesh.new()
	head.radius = 0.06
	head.height = 0.12
	head.radial_segments = 8
	head.rings = 4
	var hm := MeshInstance3D.new()
	hm.mesh = head
	hm.material_override = Hero.mat(col.lightened(0.1))
	hm.position = Vector3(0, 0.05, 0.13)
	n.add_child(hm)
	if not bat:
		var beak := CylinderMesh.new()
		beak.top_radius = 0.0
		beak.bottom_radius = 0.02
		beak.height = 0.06
		var bk := MeshInstance3D.new()
		bk.mesh = beak
		bk.material_override = Hero.mat(Color("#f0a030"))
		bk.position = Vector3(0, 0.045, 0.2)
		bk.rotation.x = PI / 2
		n.add_child(bk)
	var wings: Array = []
	for s in [-1.0, 1.0]:
		var piv := Node3D.new()
		n.add_child(piv)
		var w := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.3, 0.16 if bat else 0.13, 0.01)
		pm.left_to_right = 0.0 if s < 0 else 1.0
		w.mesh = pm
		w.material_override = Hero.mat(col.darkened(0.15))
		w.rotation.x = -PI / 2
		w.position = Vector3(0.15 * s, 0.02, 0)
		piv.add_child(w)
		wings.append([piv, s])
	return [n, wings]


func _ground_bird(pos: Vector3) -> Dictionary:
	var cols := [Color("#7a5a3a"), Color("#5a6a8a"), Color("#8a8070"), Color("#b04030")]
	var b := _bird_node(cols.pick_random(), 1.3)
	var n: Node3D = b[0]
	n.position = pos
	n.rotation.y = randf() * TAU
	_fold(b[1])
	return {"node": n, "wings": b[1], "state": "peck", "t": randf() * 2.0, "vel": Vector3.ZERO}


func _tick_bird(b: Dictionary, dt: float, hero_pos: Vector3) -> void:
	var n: Node3D = b["node"]
	b["t"] -= dt
	if b["state"] == "peck":
		var d := Vector2(n.position.x - hero_pos.x, n.position.z - hero_pos.z)
		if d.length() < 5.0:
			# kahraman yaklaştı: kaç
			b["state"] = "fly"
			b["t"] = 5.0
			var away := Vector3(d.x, 0, d.y).normalized()
			away = away.rotated(Vector3.UP, randf_range(-0.6, 0.6))
			b["vel"] = away * randf_range(5.0, 7.0) + Vector3(0, 3.2, 0)
			n.rotation.y = atan2(away.x, away.z)
			return
		if d.length() > 40.0:
			n.position = _ring_point(hero_pos, 14.0, 24.0)
		# gagala: başı aşağı yukarı
		var peck := maxf(0.0, sin(_t * 7.0 + n.position.x)) if fmod(_t + n.position.z, 3.0) < 1.2 else 0.0
		n.rotation.x = peck * 0.5
		if b["t"] <= 0.0:
			b["t"] = randf_range(1.0, 3.0)
			n.rotation.y += randf_range(-1.2, 1.2)
			n.position += Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)) * 0.25
	else:
		n.rotation.x = -0.2
		b["vel"].y = maxf(float(b["vel"].y) - dt * 0.6, 0.8)
		n.position += (b["vel"] as Vector3) * dt
		_flap(b["wings"], _t * 22.0, 1.0)
		if b["t"] <= 0.0:
			# uzakta yere kon
			b["state"] = "peck"
			b["t"] = 1.0
			n.position = _ring_point(hero_pos, 16.0, 26.0)
			n.rotation.x = 0.0
			_fold(b["wings"])


func _new_flock(hero_pos: Vector3) -> void:
	flock_dir = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	var side := Vector3(-flock_dir.z, 0, flock_dir.x)
	flock_pos = hero_pos - flock_dir * 40.0 + side * randf_range(-8.0, 8.0) + Vector3(0, 5.5, 0)
	flock_t = randf_range(14.0, 24.0)


func _tick_flock(dt: float, hero_pos: Vector3) -> void:
	flock_t -= dt
	flock_pos += flock_dir * 7.0 * dt
	if flock_t <= 0.0 and flock_pos.distance_to(hero_pos) > 30.0:
		_new_flock(hero_pos)
	var rot := atan2(flock_dir.x, flock_dir.z)
	for i in flock.size():
		var f: Dictionary = flock[i]
		var n: Node3D = f["node"]
		n.position = flock_pos + (f["off"] as Vector3).rotated(Vector3.UP, rot) + Vector3(0, sin(_t * 1.5 + i) * 0.3, 0)
		n.rotation.y = rot
		_flap(f["wings"], _t * 12.0 + i * 0.7, 0.8)


# ---------------- yardımcılar ----------------
func _flap(wings: Array, ph: float, amp: float) -> void:
	for w in wings:
		(w[0] as Node3D).rotation.z = float(w[1]) * sin(ph) * amp


func _fold(wings: Array) -> void:
	for w in wings:
		(w[0] as Node3D).rotation.z = float(w[1]) * -0.9


func _ring_point(c: Vector3, r0: float, r1: float) -> Vector3:
	var a := randf() * TAU
	var r := randf_range(r0, r1)
	return Vector3(c.x + sin(a) * r, 0, c.z + cos(a) * r)


func _wing_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 0.25
	return m


## Havada süzülen parlak zerreler (ateş böceği / toz). Kahramanı takip eden bir alanda doğar.
func _motes(col: Color, amount: int, size: float, box: Vector3, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 4.0 * life
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = Vector3(0, 1, 0)
	p.spread = 180.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.35
	var sph := SphereMesh.new()
	sph.radius = size
	sph.height = size * 2.0
	sph.radial_segments = 6
	sph.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_fog = true
	sph.material = m
	p.mesh = sph
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	g.colors = PackedColorArray([Color(col, 0.0), Color(col, 1.0), Color(col, 0.3), Color(col, 1.0), Color(col, 0.0)])
	p.color_ramp = g
	add_child(p)
	return p


## Kar yağışı: kahramanın üstünde, yavaşça salınarak düşen kar taneleri.
func _snowfall() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 260
	p.lifetime = 4.5
	p.preprocess = 4.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(18, 0.5, 15)
	p.direction = Vector3(0.15, -1, 0)
	p.spread = 12.0
	p.gravity = Vector3(0, -0.6, 0)
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 2.4
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0.85)
	q.material = m
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p
