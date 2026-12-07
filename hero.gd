extends Node3D
class_name Hero
## Oyuncunun karakteri: görünüş, istatistikler ve hareket animasyonları.

const SWING := 0.35  # kılıç sallama süresi (saniye)

var gender := "erkek"
var hero_name := "Kahraman"
var level := 1
var xp := 0
var hp := 100.0
var facing := 0.0
var moving := false
var attack_t := 0.0
var hurt_t := 0.0
var regen_wait := 0.0
var alive := true
var hop := 0.0

var walk_t := 0.0
var model: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var mats: Array[StandardMaterial3D] = []
var flashing := false


static func mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func max_hp() -> float:
	return 80.0 + level * 20.0

func atk() -> float:
	return 8.0 + level * 3.0

func defense() -> float:
	return 2.0 + level * 1.5

func xp_need() -> int:
	return int(20.0 * pow(level, 1.5))


func setup(g: String, nm: String) -> void:
	gender = g
	hero_name = nm
	model = Node3D.new()
	add_child(model)
	var girl := g == "kiz"
	var skin := Color("#f2c79b")
	var tunic := Color("#c2417a") if girl else Color("#2f78c4")
	var pants := Color("#efe2d0") if girl else Color("#3b3f5c")
	var hair := Color("#d9822b") if girl else Color("#4a2e1a")
	var boots := Color("#5a3a22")

	# bacaklar
	leg_l = _pivot(model, Vector3(0.14, 0.85, 0))
	leg_r = _pivot(model, Vector3(-0.14, 0.85, 0))
	for lg in [leg_l, leg_r]:
		_cap(lg, 0.11, 0.75, pants, Vector3(0, -0.38, 0))
		_box(lg, Vector3(0.2, 0.14, 0.3), boots, Vector3(0, -0.78, 0.04))
	# gövde ve kemer
	_box(model, Vector3(0.5, 0.6, 0.3), tunic, Vector3(0, 1.17, 0))
	_box(model, Vector3(0.52, 0.08, 0.32), Color("#6b4423"), Vector3(0, 0.92, 0))
	if girl:
		var sk := CylinderMesh.new()
		sk.top_radius = 0.27
		sk.bottom_radius = 0.42
		sk.height = 0.42
		_mesh(model, sk, tunic, Vector3(0, 0.72, 0))
	# kafa, saç, gözler
	_sph(model, 0.24, skin, Vector3(0, 1.72, 0))
	_sph(model, 0.255, hair, Vector3(0, 1.8, -0.03), Vector3(1, 0.75, 1))
	if girl:
		_box(model, Vector3(0.44, 0.52, 0.12), hair, Vector3(0, 1.55, -0.17))
		_sph(model, 0.07, Color("#ff7aa8"), Vector3(0.18, 1.9, 0.05))
	for s in [-1.0, 1.0]:
		_sph(model, 0.04, Color("#1a1a1a"), Vector3(0.09 * s, 1.73, 0.21))
	# kollar
	arm_l = _pivot(model, Vector3(0.33, 1.42, 0))
	arm_r = _pivot(model, Vector3(-0.33, 1.42, 0))
	for ar in [arm_l, arm_r]:
		_cap(ar, 0.085, 0.55, tunic, Vector3(0, -0.25, 0))
		_sph(ar, 0.09, skin, Vector3(0, -0.55, 0))
	# kılıç (sağ elde)
	var sw := _pivot(arm_r, Vector3(0, -0.56, 0.02))
	_box(sw, Vector3(0.05, 0.05, 0.22), Color("#5a3a22"), Vector3.ZERO)
	_box(sw, Vector3(0.26, 0.05, 0.06), Color("#e2b33c"), Vector3(0, 0, 0.12))
	_box(sw, Vector3(0.07, 0.025, 0.85), Color("#dfe6ee"), Vector3(0, 0, 0.56))
	# yerdeki yuvarlak gölge
	add_child(blob_shadow(0.45))


static func blob_shadow(r: float) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.01
	cm.radial_segments = 20
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, 0.28)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = sm
	mi.position.y = 0.03
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _process(dt: float) -> void:
	if model == null:
		return
	rotation.y = lerp_angle(rotation.y, facing, minf(1.0, dt * 14.0))
	attack_t = maxf(0.0, attack_t - dt)
	hurt_t = maxf(0.0, hurt_t - dt)
	_flash(hurt_t > 0.0)
	if not alive:
		model.rotation.x = lerpf(model.rotation.x, -PI / 2.0, minf(1.0, dt * 6.0))
		model.position.y = lerpf(model.position.y, 0.25, minf(1.0, dt * 6.0))
		return
	model.rotation.x = lerpf(model.rotation.x, 0.0, minf(1.0, dt * 8.0))
	var sw := 0.0
	if moving:
		walk_t += dt * 11.0
		sw = sin(walk_t) * 0.7
	else:
		walk_t = 0.0
	var k := minf(1.0, dt * 15.0)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, sw, k)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -sw, k)
	arm_l.rotation.x = lerpf(arm_l.rotation.x, -sw * 0.8, k)
	if attack_t > 0.0:
		var p := 1.0 - attack_t / SWING
		arm_r.rotation.x = lerpf(-2.8, -0.3, ease(p, 0.4))
	else:
		arm_r.rotation.x = lerpf(arm_r.rotation.x, sw * 0.8, k)
	hop = maxf(0.0, hop - dt)
	var y := absf(sin(walk_t)) * 0.06
	if hop > 0.0:
		y += sin(hop / 0.5 * PI) * 0.45
	model.position.y = y


func revive() -> void:
	alive = true
	hp = max_hp()
	model.rotation.x = 0.0
	model.position.y = 0.0


func _flash(on: bool) -> void:
	if on == flashing:
		return
	flashing = on
	for m in mats:
		m.emission_enabled = on
		m.emission = Color(1, 0.25, 0.2)
		m.emission_energy_multiplier = 0.8


# --- parça yapıcılar ---
func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func _mesh(parent: Node3D, mesh: Mesh, col: Color, pos: Vector3, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := mat(col)
	mats.append(m)
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi

func _box(parent: Node3D, size: Vector3, col: Color, pos: Vector3) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, b, col, pos)

func _cap(parent: Node3D, r: float, h: float, col: Color, pos: Vector3) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 4
	return _mesh(parent, c, col, pos)

func _sph(parent: Node3D, r: float, col: Color, pos: Vector3, scl := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return _mesh(parent, s, col, pos, scl)
