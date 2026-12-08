extends Node3D
class_name Monster
## Yaratıklar: Sümük, Yabani Tavşan, Mantar Adam, Taş Kaplumbağa.

const NAMES := {"sumuk": "Sümük", "tavsan": "Yabani Tavşan", "mantar": "Mantar Adam", "kaplumbaga": "Taş Kaplumbağa",
	"kurt": "Gri Kurt", "orumcek": "Dev Örümcek", "zmantar": "Zehirli Mantar",
	"kral_sumuk": "Sümük Kral", "kralice": "Örümcek Kraliçe"}
const HEIGHTS := {"sumuk": 0.9, "tavsan": 1.0, "mantar": 1.4, "kaplumbaga": 1.1, "kurt": 1.15, "orumcek": 0.95, "zmantar": 1.4,
	"kral_sumuk": 1.05, "kralice": 1.0}

var kind := "sumuk"
var level := 1
var elite := false
var max_hp := 30.0
var hp := 30.0
var atk := 5.0
var xp_val := 5
var aggressive := false
var speed := 2.5
var radius := 0.5
var size_k := 1.0
var display_name := ""

var home := Vector3.ZERO
var camp_c := Vector3.ZERO   # bağlı olduğu avlanma alanının merkezi
var camp_r := 0.0            # alanın yarıçapı (0 = alan yok)
var state := "idle"  # idle, chase, return, dead
var target := Vector3.ZERO
var wait := 0.0
var atk_cd := 0.0
var respawn := 0.0
var anim_t := 0.0
var flash := 0.0
var lunge := 0.0
var stun_t := 0.0
# boss ve zindan
var is_boss := false
var no_respawn := false
var special_cd := 3.0
var stage := 0
var jump_t := 0.0
var jump_from := Vector3.ZERO
var jump_to := Vector3.ZERO
const JUMP_TIME := 1.1
var flashing := false
var model: Node3D
var mats: Array[StandardMaterial3D] = []


func is_alive() -> bool:
	return state != "dead"

func top_h() -> float:
	return float(HEIGHTS[kind]) * size_k


func setup(k: String, lv: int, el: bool) -> void:
	kind = k
	level = lv
	elite = el
	size_k = 1.5 if el else 1.0
	var L := float(lv)
	match k:
		"sumuk":
			max_hp = 20.0 + L * 12.0
			atk = 3.0 + L * 2.0
			speed = 2.2
			radius = 0.5
		"tavsan":
			max_hp = 16.0 + L * 10.0
			atk = 4.0 + L * 2.2
			speed = 3.8
			radius = 0.4
		"mantar":
			max_hp = 30.0 + L * 14.0
			atk = 5.0 + L * 2.5
			speed = 2.4
			radius = 0.5
			aggressive = true
		"kurt":
			max_hp = 40.0 + L * 14.0
			atk = 6.0 + L * 2.6
			speed = 3.4
			radius = 0.55
			aggressive = true
		"orumcek":
			max_hp = 30.0 + L * 11.0
			atk = 7.0 + L * 2.8
			speed = 2.9
			radius = 0.6
			aggressive = true
		"zmantar":
			max_hp = 45.0 + L * 15.0
			atk = 6.0 + L * 2.6
			speed = 2.2
			radius = 0.5
			aggressive = true
		"kral_sumuk":
			max_hp = 900.0 + L * 60.0
			atk = 12.0 + L * 2.5
			speed = 2.4
			radius = 0.5
			aggressive = true
		"kralice":
			max_hp = 2600.0 + L * 80.0
			atk = 18.0 + L * 3.0
			speed = 2.6
			radius = 0.6
			aggressive = true
		_:
			max_hp = 50.0 + L * 18.0
			atk = 6.0 + L * 3.0
			speed = 1.6
			radius = 0.7
			aggressive = true
	if k == "kral_sumuk" or k == "kralice":
		is_boss = true
		no_respawn = true
		size_k = 3.0 if k == "kral_sumuk" else 2.4
	xp_val = int(6.0 + L * 4.0 * (1.3 if aggressive else 1.0))
	if is_boss:
		xp_val = 300 if k == "kral_sumuk" else 1500
	# denge: canavarlar daha dayanıklı (seviye arttıkça can çarpanı büyür), boss biraz daha zor
	if is_boss:
		max_hp *= 1.35
		atk *= 1.1
	else:
		max_hp *= 1.8 + L * 0.05
		atk *= 1.15
	if el:
		max_hp *= 3.0
		atk *= 1.5
		xp_val *= 4
	radius *= size_k
	hp = max_hp
	display_name = ("Elit " if el else "") + str(NAMES[k])
	wait = randf() * 3.0
	_build()


func _build() -> void:
	model = Node3D.new()
	model.scale = Vector3.ONE * size_k
	add_child(model)
	match kind:
		"sumuk", "kral_sumuk":
			var c: Color = [Color("#6fd36f"), Color("#5ab4f0"), Color("#f07ab4")][level % 3]
			if kind == "kral_sumuk":
				c = Color("#58c95a")
			var body := _sph(0.5, c, Vector3(0, 0.38, 0), Vector3(1, 0.78, 1))
			(body.material_override as StandardMaterial3D).roughness = 0.25
			(body.material_override as StandardMaterial3D).metallic_specular = 0.9
			# içte daha koyu çekirdek ve dipte damlalar
			_sph(0.3, c.darkened(0.25), Vector3(0.05, 0.3, -0.05), Vector3(1, 0.8, 1))
			for p in [Vector3(0.38, 0.06, 0.2), Vector3(-0.32, 0.05, 0.28), Vector3(0.1, 0.05, -0.42), Vector3(-0.3, 0.05, -0.25)]:
				_sph(0.1, c, p, Vector3(1, 0.6, 1))
			# parlama lekesi
			_sph(0.1, Color.WHITE, Vector3(-0.18, 0.62, 0.22), Vector3(1.3, 0.6, 0.8))
			_eyes(0.15, 0.5, 0.4, 0.09)
			_mouth(Vector3(0, 0.34, 0.46), 0.09, c.darkened(0.6))
			for s: float in [-1.0, 1.0]:
				_sph(0.05, Color("#ff8aa8"), Vector3(0.27 * s, 0.4, 0.38), Vector3(1.3, 0.7, 0.5))
			if kind == "kral_sumuk":
				_crown(Vector3(0, 0.72, 0), 0.2)
		"tavsan":
			var fur := Color("#c8a27a")
			var belly := Color("#f1e2cc")
			_sph(0.32, fur, Vector3(0, 0.35, 0), Vector3(1, 0.9, 1.2))
			_sph(0.22, belly, Vector3(0, 0.33, 0.18), Vector3(1, 1, 0.8))
			_sph(0.22, fur, Vector3(0, 0.62, 0.3))
			for s: float in [-1.0, 1.0]:
				var e := CapsuleMesh.new()
				e.radius = 0.06
				e.height = 0.42
				var ear := _mesh(e, fur, Vector3(0.09 * s, 0.92, 0.22))
				ear.rotation.z = -0.15 * s
				var ei := CapsuleMesh.new()
				ei.radius = 0.035
				ei.height = 0.3
				var inner := _mesh(ei, Color("#f4a6b4"), Vector3(0.09 * s, 0.93, 0.25))
				inner.rotation.z = -0.15 * s
				_sph(0.06, belly, Vector3(0.1 * s, 0.08, 0.3), Vector3(0.8, 0.6, 1.3))
				_sph(0.09, fur, Vector3(0.2 * s, 0.12, -0.15), Vector3(0.8, 0.7, 1.5))
				_sph(0.045, Color("#ffb6c6"), Vector3(0.12 * s, 0.57, 0.46), Vector3(1.2, 0.7, 0.5))
			_sph(0.035, Color("#e86a8a"), Vector3(0, 0.62, 0.52))
			_sph(0.1, Color.WHITE, Vector3(0, 0.42, -0.38))
			_eyes(0.1, 0.66, 0.47, 0.045)
		"mantar", "zmantar":
			var poison := kind == "zmantar"
			var cap := Color("#7d3bb0") if poison else Color("#d63a3a")
			var st := CylinderMesh.new()
			st.top_radius = 0.22
			st.bottom_radius = 0.28
			st.height = 0.7
			_mesh(st, Color("#f1e3c6"), Vector3(0, 0.38, 0))
			_sph(0.5, cap, Vector3(0, 0.85, 0), Vector3(1, 0.6, 1))
			# şapkanın altı (solungaçlar)
			var gill := CylinderMesh.new()
			gill.top_radius = 0.46
			gill.bottom_radius = 0.3
			gill.height = 0.08
			_mesh(gill, Color("#e8d2b0") if not poison else Color("#b9a0c8"), Vector3(0, 0.66, 0))
			for p in [Vector3(0.2, 1.06, 0.2), Vector3(-0.25, 1.02, 0.1), Vector3(0.05, 1.1, -0.2), Vector3(-0.1, 0.98, 0.38), Vector3(0.35, 0.95, -0.15), Vector3(0.38, 0.9, 0.22), Vector3(-0.38, 0.92, -0.2)]:
				_sph(0.08, Color("#b6ff5c") if poison else Color.WHITE, p, Vector3(1, 0.6, 1))
			_eyes(0.09, 0.52, 0.24, 0.055)
			_mouth(Vector3(0, 0.4, 0.27), 0.06, Color("#6a3a2a"))
			for s: float in [-1.0, 1.0]:
				_sph(0.11, Color("#8a6a4a"), Vector3(0.14 * s, 0.06, 0.05))
				var arm := CapsuleMesh.new()
				arm.radius = 0.05
				arm.height = 0.3
				var am := _mesh(arm, Color("#f1e3c6"), Vector3(0.3 * s, 0.4, 0.04))
				am.rotation.z = 0.7 * s
			if poison:
				for i in 3:
					var gl := _sph(0.05, Color("#b6ff5c"), Vector3(randf_range(-0.4, 0.4), randf_range(1.15, 1.4), randf_range(-0.4, 0.4)))
					(gl.material_override as StandardMaterial3D).emission_enabled = true
					(gl.material_override as StandardMaterial3D).emission = Color("#b6ff5c")
		"kurt":
			var fur := Color("#7d8590")
			var light := Color("#c9ced6")
			_sph(0.36, fur, Vector3(0, 0.62, 0), Vector3(0.85, 0.8, 1.6))
			_sph(0.3, light, Vector3(0, 0.55, 0.18), Vector3(0.75, 0.7, 1.2))
			# boyun yelesi
			_sph(0.3, fur.darkened(0.2), Vector3(0, 0.78, 0.38), Vector3(1.05, 1.0, 0.8))
			_sph(0.25, fur, Vector3(0, 0.88, 0.58))
			_mesh(_boxm(Vector3(0.16, 0.14, 0.28)), light, Vector3(0, 0.79, 0.84))
			_sph(0.045, Color("#151515"), Vector3(0, 0.83, 0.99))
			for s: float in [-1.0, 1.0]:
				var ear := _sph(0.08, fur.darkened(0.2), Vector3(0.13 * s, 1.1, 0.52), Vector3(0.7, 1.6, 0.5))
				ear.rotation.z = -0.25 * s
				var eye := _sph(0.042, Color("#ffd23f"), Vector3(0.1 * s, 0.94, 0.79))
				(eye.material_override as StandardMaterial3D).emission_enabled = true
				(eye.material_override as StandardMaterial3D).emission = Color("#ffb020")
				_sph(0.018, Color("#151515"), Vector3(0.1 * s, 0.94, 0.825))
				var fang := CylinderMesh.new()
				fang.top_radius = 0.0
				fang.bottom_radius = 0.018
				fang.height = 0.06
				var fm := _mesh(fang, Color.WHITE, Vector3(0.05 * s, 0.7, 0.94))
				fm.rotation.x = PI
				for z in [-0.35, 0.35]:
					var lg := CapsuleMesh.new()
					lg.radius = 0.075
					lg.height = 0.52
					_mesh(lg, fur.darkened(0.1), Vector3(0.17 * s, 0.25, z))
					_sph(0.08, fur.darkened(0.3), Vector3(0.17 * s, 0.03, z + 0.04), Vector3(1, 0.6, 1.3))
			var tail := _sph(0.1, fur, Vector3(0, 0.74, -0.66), Vector3(1, 1, 3.6))
			tail.rotation.x = -0.5
			_sph(0.07, light, Vector3(0, 0.6, -0.95))
		"orumcek", "kralice":
			var body := Color("#4a2a5e") if kind == "kralice" else Color("#2a2230")
			if kind == "kralice":
				_sph(0.48, body.lightened(0.1), Vector3(0, 0.6, -0.55), Vector3(1, 0.85, 1.1))
				_crown(Vector3(0, 0.68, 0.35), 0.15)
			_sph(0.4, body, Vector3(0, 0.5, -0.2), Vector3(1, 0.8, 1.2))
			_sph(0.25, body, Vector3(0, 0.45, 0.35))
			# sırttaki kırmızı kum saati deseni
			_sph(0.12, Color("#c03030"), Vector3(0, 0.79, -0.15), Vector3(1, 0.4, 1.2))
			_sph(0.09, Color("#c03030"), Vector3(0, 0.76, -0.42), Vector3(1, 0.4, 1))
			for s: float in [-1.0, 1.0]:
				for k in 4:
					var yaw := (float(k) - 1.5) * 0.4 * s
					var dir := Vector3(s * cos(yaw), 0, sin(yaw) * s)
					var hip := Vector3(0.18 * s, 0.48, 0.25 - k * 0.15)
					var knee := hip + dir * 0.42 + Vector3(0, 0.3, 0)
					var foot := hip + dir * 0.8 + Vector3(0, -0.46, 0)
					_limb(hip, knee, 0.045, body.lightened(0.05))
					_limb(knee, foot, 0.035, body)
				_sph(0.045, Color("#ff3b3b"), Vector3(0.08 * s, 0.52, 0.57))
				_sph(0.03, Color("#ff3b3b"), Vector3(0.16 * s, 0.56, 0.52))
				var fang := CylinderMesh.new()
				fang.top_radius = 0.0
				fang.bottom_radius = 0.03
				fang.height = 0.14
				var fm := _mesh(fang, Color("#e8e0d0"), Vector3(0.06 * s, 0.33, 0.55))
				fm.rotation.x = PI * 0.85
		_:
			var shell := Color("#8a8f8a")
			_sph(0.6, shell, Vector3(0, 0.45, 0), Vector3(1, 0.65, 1.15))
			# kabuk plakaları ve yosun
			for p in [Vector3(0, 0.82, 0), Vector3(0.3, 0.7, 0.3), Vector3(-0.3, 0.7, 0.3), Vector3(0.3, 0.7, -0.3), Vector3(-0.3, 0.7, -0.3), Vector3(0, 0.66, 0.5), Vector3(0, 0.66, -0.5)]:
				_sph(0.2, shell.darkened(0.15), p, Vector3(1, 0.35, 1))
			_sph(0.16, Color("#5f8a3a"), Vector3(0.15, 0.86, -0.1), Vector3(1.4, 0.4, 1))
			var rim := CylinderMesh.new()
			rim.top_radius = 0.6
			rim.bottom_radius = 0.62
			rim.height = 0.08
			_mesh(rim, Color("#c9b78a"), Vector3(0, 0.26, 0), Vector3(1, 1, 1.15))
			_sph(0.22, Color("#6f8f5a"), Vector3(0, 0.4, 0.75))
			for x in [-0.4, 0.4]:
				for z in [-0.4, 0.4]:
					_sph(0.16, Color("#6f8f5a"), Vector3(x, 0.14, z))
			_eyes(0.09, 0.47, 0.92, 0.045)
			_mouth(Vector3(0, 0.34, 0.95), 0.05, Color("#2a3a20"))
	if elite:
		for m in mats:
			m.emission_enabled = true
			m.emission = Color("#ffcc33")
			m.emission_energy_multiplier = 0.35
	var sh := Hero.blob_shadow(radius + 0.1)
	add_child(sh)


func tick(dt: float, hero: Hero, game) -> void:
	anim_t += dt
	flash = maxf(0.0, flash - dt)
	lunge = maxf(0.0, lunge - dt)
	_update_flash()
	if state == "dead":
		respawn -= dt
		model.scale = model.scale.lerp(Vector3.ZERO, minf(1.0, dt * 8.0))
		if respawn <= 0.0:
			_respawn()
		return
	if jump_t > 0.0:
		jump_t -= dt
		var p := clampf(1.0 - jump_t / (JUMP_TIME if jump_from != jump_to else JUMP_TIME * 0.8), 0.0, 1.0)
		position = jump_from.lerp(jump_to, p)
		model.position.y = sin(p * PI) * 3.0
		if jump_t <= 0.0:
			model.position.y = 0.0
			game.shake = 0.4
		return
	if is_boss and state == "chase" and hero.targetable():
		special_cd -= dt
		if special_cd <= 0.0:
			special_cd = randf_range(5.0, 7.0)
			_boss_special(hero, game)
			if jump_t > 0.0:
				return
		if stage == 0 and hp < max_hp * 0.5 or stage == 1 and hp < max_hp * 0.25:
			stage += 1
			var minion := "sumuk" if kind == "kral_sumuk" else "orumcek"
			for i in 3:
				var a := i * TAU / 3.0 + randf()
				game.summon(minion, maxi(1, level - 3), position + Vector3(sin(a), 0, cos(a)) * (radius + 1.5))
	if stun_t > 0.0:
		stun_t -= dt
		model.rotation.z = sin(anim_t * 18.0) * 0.12
		return
	model.rotation.z = 0.0
	atk_cd -= dt
	var moving := false
	var to_h := hero.position - position
	to_h.y = 0.0
	var dh := to_h.length()
	if state == "chase":
		if not hero.alive or position.distance_to(home) > (28.0 if is_boss else 20.0) \
				or (camp_r > 0.0 and position.distance_to(camp_c) > camp_r + 3.0):
			state = "return"
		elif hero.stealth_t > 0.0:
			# görünmez kahramanı kaybetti: olduğu yerde dolaşır
			state = "idle"
			target = position
			wait = randf_range(1.0, 2.0)
		elif dh > radius + 1.1:
			moving = _move_to(hero.position, speed * 1.25, dt, game)
		else:
			_face(to_h)
			if atk_cd <= 0.0:
				atk_cd = 1.4
				lunge = 0.25
				game.monster_hits(self)
	elif state == "return":
		hp = minf(max_hp, hp + max_hp * 0.5 * dt)
		moving = _move_to(home, speed * 1.6, dt, game)
		if position.distance_to(home) < 1.0:
			state = "idle"
	else:
		if aggressive and hero.targetable() and dh < (13.0 if is_boss else 6.5) \
				and (camp_r <= 0.0 or hero.position.distance_to(camp_c) < camp_r + 2.0):
			state = "chase"
		wait -= dt
		if wait <= 0.0:
			target = home + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
			if camp_r > 0.0 and target.distance_to(camp_c) > camp_r - 0.8:
				target = camp_c + (target - camp_c).limit_length(camp_r - 0.8)
			wait = randf_range(2.0, 5.0)
		if position.distance_to(target) > 0.3:
			moving = _move_to(target, speed * 0.45, dt, game)
	_animate(moving)


func _boss_special(hero: Hero, game) -> void:
	if kind == "kral_sumuk":
		if position.distance_to(hero.position) < radius + 3.0:
			# yakındaysa olduğu yerde zıplayıp yere çarpar
			jump_from = position
			jump_to = position
			jump_t = JUMP_TIME * 0.8
			game.telegraph(position, radius + 3.2, JUMP_TIME * 0.8, atk * 1.4, Color(1.0, 0.2, 0.15))
			return
		# uzaktaysa kahramanın üstüne zıplar
		jump_from = position
		jump_to = game.resolve(Vector3(hero.position.x, 0, hero.position.z), radius)
		jump_t = JUMP_TIME
		game.telegraph(jump_to, 3.8, JUMP_TIME, atk * 1.6, Color(1.0, 0.2, 0.15))
	else:
		# zehir havuzları
		for i in 3:
			var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			game.telegraph(hero.position + off, 2.6, 1.3, atk * 1.3, Color(0.4, 1.0, 0.2))


func _move_to(t: Vector3, spd: float, dt: float, game) -> bool:
	var d := t - position
	d.y = 0.0
	var l := d.length()
	if l < 0.05:
		return false
	var np: Vector3 = game.resolve(position + d / l * minf(l, spd * dt), radius)
	var hpos: Vector3 = game.hero.position
	var hv := np - hpos
	hv.y = 0.0
	var minr := radius + 0.45
	if hv.length() < minr and hv.length() > 0.001:
		np = hpos + hv.normalized() * minr
		np.y = 0.0
	position = np
	_face(d)
	return true


func _face(d: Vector3) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 0.2)


func _animate(moving: bool) -> void:
	var y := 0.0
	match kind:
		"sumuk":
			y = absf(sin(anim_t * (8.0 if moving else 3.0))) * (0.3 if moving else 0.08)
		"tavsan":
			y = absf(sin(anim_t * 10.0)) * 0.3 if moving else 0.0
		"mantar", "zmantar":
			model.rotation.z = sin(anim_t * 8.0) * 0.15 if moving else 0.0
		"kurt":
			y = absf(sin(anim_t * 11.0)) * 0.12 if moving else sin(anim_t * 2.0) * 0.01
		"orumcek":
			y = absf(sin(anim_t * 18.0)) * 0.05 if moving else 0.0
		_:
			y = sin(anim_t * 2.0) * 0.02
	model.position.y = y * size_k
	model.position.z = sin(lunge / 0.25 * PI) * 0.4 if lunge > 0.0 else 0.0


func take_damage(d: float, from: Vector3) -> bool:
	hp -= d
	flash = 0.12
	if state != "dead":
		state = "chase"
	var kb := position - from
	kb.y = 0.0
	if kb.length() > 0.01:
		position += kb.normalized() * 0.3
	if hp <= 0.0:
		hp = 0.0
		stun_t = 0.0
		state = "dead"
		respawn = 1e9 if no_respawn else 10.0
		jump_t = 0.0
		return true
	return false


func _respawn() -> void:
	hp = max_hp
	position = home
	state = "idle"
	model.scale = Vector3.ONE * size_k


func _update_flash() -> void:
	var on := flash > 0.0
	if on == flashing:
		return
	flashing = on
	for m in mats:
		if on:
			m.emission_enabled = true
			m.emission = Color.WHITE
			m.emission_energy_multiplier = 1.0
		elif elite:
			m.emission = Color("#ffcc33")
			m.emission_energy_multiplier = 0.35
		else:
			m.emission_enabled = false


# --- parça yapıcılar ---
func _mesh(mesh: Mesh, col: Color, pos: Vector3, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := Hero.mat(col)
	mats.append(m)
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	model.add_child(mi)
	return mi

func _crown(pos: Vector3, r: float) -> void:
	var gold := Color("#ffc83a")
	var ring := CylinderMesh.new()
	ring.top_radius = r
	ring.bottom_radius = r
	ring.height = r * 0.5
	_mesh(ring, gold, pos)
	for i in 5:
		var a := i * TAU / 5.0
		var sp := CylinderMesh.new()
		sp.top_radius = 0.0
		sp.bottom_radius = r * 0.3
		sp.height = r * 0.8
		_mesh(sp, gold, pos + Vector3(sin(a) * r * 0.85, r * 0.6, cos(a) * r * 0.85))
	_sph(r * 0.22, Color("#ff3b6b"), pos + Vector3(0, 0.0, r * 1.0))


func _boxm(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _sph(r: float, col: Color, pos: Vector3, scl := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return _mesh(s, col, pos, scl)

func _eyes(x: float, y: float, z: float, r: float) -> void:
	for s: float in [-1.0, 1.0]:
		_sph(r, Color.WHITE, Vector3(x * s, y, z))
		_sph(r * 0.55, Color("#151515"), Vector3(x * s, y, z + r * 0.7))
		# gözdeki parıltı
		_sph(r * 0.2, Color.WHITE, Vector3(x * s - r * 0.15, y + r * 0.22, z + r * 1.05))


func _mouth(pos: Vector3, w: float, col: Color) -> void:
	_sph(w, col, pos, Vector3(1.0, 0.45, 0.5))


## İki nokta arasında kapsül (bacak parçası).
func _limb(a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = a.distance_to(b) + r * 2.0
	c.radial_segments = 6
	c.rings = 2
	var mi := _mesh(c, col, (a + b) / 2.0)
	var d := (b - a).normalized()
	mi.basis = Basis(Quaternion(Vector3.UP, d))
