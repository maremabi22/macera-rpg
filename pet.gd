extends Node3D
class_name Pet
## Evcil hayvan: kahramanı takip eder, sınıfına göre saldırır, eşya toplar ya da iyileştirir.

const DATA := {
	"kedi": {"name": "Kedi", "price": 250, "lvl": 1, "role": "Hızlı saldırır",
		"desc": "Yanından ayrılmaz, düşmanlara pençeleriyle hızlı hızlı saldırır.", "col": Color("#f0a04a")},
	"baykus": {"name": "Baykuş", "price": 400, "lvl": 1, "role": "Eşya toplar",
		"desc": "Uçarak yere düşen eşyaları senin için toplar. Arada gagasıyla da vurur.", "col": Color("#a07850")},
	"peri": {"name": "Peri", "price": 1000, "lvl": 5, "role": "İyileştirir",
		"desc": "Etrafında uçar ve birkaç saniyede bir canını doldurur.", "col": Color("#ff8ad8")},
	"ejderha": {"name": "Ejderha Yavrusu", "price": 2500, "lvl": 10, "role": "Ateş topu atar",
		"desc": "Uzaktan düşmanlara patlayan ateş topları tükürür.", "col": Color("#4fbf5a")},
}
const LIST := ["kedi", "baykus", "peri", "ejderha"]

var kind := "kedi"
var level := 1
var model: Node3D
var wings: Array = []
var label: Label3D
var t := 0.0
var atk_cd := 0.0
var heal_cd := 3.0
var target: Monster
var loot_target = null
var flying := false
var moving := false


static func xp_need(l: int) -> int:
	return int(15.0 * pow(l, 1.4))


func setup(k: String, lv: int) -> void:
	kind = k
	level = lv
	flying = k != "kedi"
	model = Node3D.new()
	add_child(model)
	match k:
		"kedi":
			_build_cat()
		"baykus":
			_build_owl()
		"peri":
			_build_fairy()
		_:
			_build_dragon()
	label = Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 30
	label.outline_size = 8
	label.pixel_size = 0.0075
	label.modulate = Color("#cfe8ff")
	label.position = Vector3(0, 2.15 if flying else 1.05, 0)
	add_child(label)
	update_label()
	if not flying:
		add_child(Hero.blob_shadow(0.3))


func update_label() -> void:
	label.text = "%s  Sv.%d" % [DATA[kind]["name"], level]


func damage() -> float:
	match kind:
		"kedi":
			return 3.0 + level * 1.6
		"baykus":
			return 2.0 + level * 0.8
		"ejderha":
			return 6.0 + level * 3.0
	return 0.0


## Her kare çağrılır: takip, saldırı, toplama, iyileştirme.
func tick(dt: float, game) -> void:
	t += dt
	atk_cd -= dt
	var hero: Hero = game.hero
	var home := hero.position + Vector3(-1.3, 0, -0.9).rotated(Vector3.UP, hero.facing)
	if position.distance_to(hero.position) > 25.0:
		position = home
	var goal := home
	var spd := hero.move_speed() * 1.35
	moving = false
	match kind:
		"peri":
			heal_cd -= dt
			if heal_cd <= 0.0 and hero.alive and hero.hp < hero.max_hp():
				heal_cd = 3.0
				game.pet_heal(hero.max_hp() * (0.06 + level * 0.003), position)
		"baykus":
			if loot_target == null or not game.loots.has(loot_target):
				loot_target = _find_loot(game)
			if loot_target != null:
				var nd: Node3D = loot_target["node"]
				goal = nd.position
				spd *= 1.3
				if Vector2(position.x - goal.x, position.z - goal.z).length() < 0.7:
					game.pick_loot(loot_target)
					loot_target = null
	if kind != "peri" and loot_target == null:
		_pick_target(game)
		if target != null:
			var reach := 8.0 if kind == "ejderha" else target.radius + 0.8
			var to_m := target.position - position
			to_m.y = 0.0
			if to_m.length() > reach:
				goal = target.position
			else:
				goal = position
				rotation.y = atan2(to_m.x, to_m.z)
				if atk_cd <= 0.0:
					_attack(game)
	# hareket
	var d := goal - position
	d.y = 0.0
	if d.length() > 0.25:
		var step := minf(d.length(), spd * dt)
		position += d.normalized() * step
		rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(1.0, dt * 10.0))
		moving = true
	position.y = game.gh(position)   # tepelerde zemine basar
	_animate(dt)


func _pick_target(game) -> void:
	if target != null and (not is_instance_valid(target) or not target.is_alive() or target.position.distance_to(game.hero.position) > 12.0):
		target = null
	if target != null:
		return
	var best: Monster = null
	var bd := 8.0
	for m in game.monsters:
		if not m.is_alive() or m.state != "chase":
			continue
		var dd := Vector2(m.position.x - game.hero.position.x, m.position.z - game.hero.position.z).length()
		if dd < bd:
			bd = dd
			best = m
	target = best


func _attack(game) -> void:
	match kind:
		"kedi":
			atk_cd = 0.8
			model.position.z = 0.35
			game.pet_hit(target, damage())
		"baykus":
			atk_cd = 1.2
			game.pet_hit(target, damage())
		"ejderha":
			atk_cd = 1.6
			var f := Vector3(sin(rotation.y), 0, cos(rotation.y))
			game.pet_fireball(position + Vector3(0, 1.0, 0) + f * 0.4, target, damage())


func _find_loot(game):
	var best = null
	var bd := 14.0
	if game.hero.bag.size() >= Hero.BAG_SIZE:
		return null
	for L in game.loots:
		var nd: Node3D = L["node"]
		var dd := nd.position.distance_to(game.hero.position)
		if dd < bd:
			bd = dd
			best = L
	return best


func _animate(dt: float) -> void:
	model.position.z = lerpf(model.position.z, 0.0, minf(1.0, dt * 8.0))
	if flying:
		model.position.y = 1.5 + sin(t * 3.0) * 0.15 if kind != "ejderha" else 1.1 + sin(t * 2.5) * 0.12
		var flap := sin(t * (14.0 if kind == "peri" else 9.0)) * 0.6
		for i in wings.size():
			wings[i].rotation.z = flap * (1.0 if i == 0 else -1.0)
	else:
		model.position.y = absf(sin(t * 14.0)) * 0.08 if moving else 0.0


# --- modeller ---
func _mat(c: Color, glow := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	if glow:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 1.2
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _part(mesh: Mesh, c: Color, pos: Vector3, parent: Node3D = null, glow := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c, glow)
	mi.position = pos
	(parent if parent != null else model).add_child(mi)
	return mi

func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 14
	s.rings = 7
	return s

func _box(sz: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = sz
	return b

func _cone(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 8
	return c

func _wing(parent: Node3D, side: float, size: Vector3, col: Color, pos: Vector3) -> void:
	var piv := Node3D.new()
	piv.position = pos
	parent.add_child(piv)
	_part(_box(size), col, Vector3(size.x / 2.0 * side, 0, 0), piv)
	wings.append(piv)


func _build_cat() -> void:
	var c := Color("#f0a04a")
	_part(_sph(0.22), c, Vector3(0, 0.3, 0)).scale = Vector3(0.9, 0.85, 1.4)
	_part(_sph(0.17), c, Vector3(0, 0.5, 0.3))
	for sx in [-1.0, 1.0]:
		_part(_cone(0.07, 0.14), c.darkened(0.1), Vector3(0.09 * sx, 0.67, 0.3))
		_part(_sph(0.03), Color("#1a1a1a"), Vector3(0.07 * sx, 0.54, 0.45))
		for sz in [-0.15, 0.15]:
			_part(_box(Vector3(0.07, 0.2, 0.07)), c.darkened(0.1), Vector3(0.11 * sx, 0.1, sz))
	_part(_sph(0.03), Color("#ff8aa0"), Vector3(0, 0.5, 0.47))
	var tail := _part(_box(Vector3(0.06, 0.06, 0.4)), c.darkened(0.15), Vector3(0, 0.45, -0.38))
	tail.rotation.x = -0.8


func _build_owl() -> void:
	var c := Color("#a07850")
	_part(_sph(0.22), c, Vector3(0, 0, 0)).scale = Vector3(1, 1.15, 0.95)
	_part(_sph(0.15), Color("#e8d5b0"), Vector3(0, -0.04, 0.12)).scale = Vector3(1, 1.1, 0.6)
	for sx in [-1.0, 1.0]:
		_part(_sph(0.075), Color.WHITE, Vector3(0.08 * sx, 0.1, 0.18))
		_part(_sph(0.04), Color("#1a1a1a"), Vector3(0.08 * sx, 0.1, 0.24))
		_part(_cone(0.04, 0.12), c.darkened(0.2), Vector3(0.12 * sx, 0.27, 0.02))
		_wing(model, sx, Vector3(0.3, 0.04, 0.2), c.darkened(0.15), Vector3(0.18 * sx, 0.02, -0.02))
	_part(_cone(0.03, 0.08), Color("#e8a91c"), Vector3(0, 0.03, 0.24)).rotation.x = PI / 2


func _build_fairy() -> void:
	var c := Color("#ff8ad8")
	_part(_sph(0.13), c, Vector3.ZERO, null, true)
	_part(_sph(0.08), Color("#ffe0f4"), Vector3(0, 0.17, 0), null, true)
	for sx in [-1.0, 1.0]:
		_wing(model, sx, Vector3(0.3, 0.02, 0.22), Color(0.8, 0.95, 1.0, 0.55), Vector3(0.05 * sx, 0.08, -0.06))
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = 1.0
	l.omni_range = 3.5
	model.add_child(l)


func _build_dragon() -> void:
	var c := Color("#4fbf5a")
	_part(_sph(0.24), c, Vector3(0, 0, 0)).scale = Vector3(0.9, 0.9, 1.3)
	_part(_sph(0.12), Color("#e8e0a0"), Vector3(0, -0.06, 0.12)).scale = Vector3(1, 1, 1.6)
	_part(_sph(0.17), c, Vector3(0, 0.2, 0.32))
	_part(_box(Vector3(0.18, 0.12, 0.2)), c, Vector3(0, 0.14, 0.48))
	for sx in [-1.0, 1.0]:
		_part(_sph(0.035), Color("#ffd23f"), Vector3(0.08 * sx, 0.27, 0.45))
		var horn := _part(_cone(0.04, 0.16), Color("#f4ead2"), Vector3(0.08 * sx, 0.38, 0.26))
		horn.rotation.x = -0.5
		_wing(model, sx, Vector3(0.45, 0.03, 0.3), Color("#c84a3a"), Vector3(0.18 * sx, 0.12, -0.05))
	var tail := _part(_cone(0.1, 0.5), c.darkened(0.15), Vector3(0, -0.02, -0.45))
	tail.rotation.x = -PI / 2 - 0.3
