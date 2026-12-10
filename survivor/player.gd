extends Node3D
# Oyuncu karakteri: basit parçalardan yapılmış insan. Giysisi, aleti ve teknesi değişir.

const SKIN := Color(0.94, 0.76, 0.6)

var root: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var hand: Node3D
var parts := {}       # isim -> MeshInstance3D
var extras: Node3D    # giysiye bağlı süsler
var tool_node: Node3D
var boat_node: Node3D

var walk_t := 0.0
var moving := false
var running := false
var swing := 0.0
var cloth := -1
var tool_tier := -1
var boat_kind := -1
var riding := false
var ride_h := 0.0

func _ready():
	root = Node3D.new()
	add_child(root)
	var hips := Node3D.new()
	hips.position.y = 0.85
	root.add_child(hips)
	leg_l = _pivot(hips, Vector3(-0.13, 0, 0))
	leg_r = _pivot(hips, Vector3(0.13, 0, 0))
	parts["leg_l"] = _cyl(leg_l, 0.085, 0.8, Vector3(0, -0.4, 0), SKIN)
	parts["leg_r"] = _cyl(leg_r, 0.085, 0.8, Vector3(0, -0.4, 0), SKIN)
	parts["foot_l"] = _box(leg_l, Vector3(0.15, 0.08, 0.26), Vector3(0, -0.8, 0.05), SKIN.darkened(0.1))
	parts["foot_r"] = _box(leg_r, Vector3(0.15, 0.08, 0.26), Vector3(0, -0.8, 0.05), SKIN.darkened(0.1))
	parts["torso"] = _box(root, Vector3(0.46, 0.62, 0.26), Vector3(0, 1.17, 0), SKIN)
	parts["head"] = _sphere(root, 0.22, Vector3(0, 1.7, 0), SKIN)
	parts["hair"] = _box(root, Vector3(0.42, 0.14, 0.42), Vector3(0, 1.86, -0.03), Color(0.25, 0.15, 0.08))
	parts["hair2"] = _box(root, Vector3(0.42, 0.3, 0.1), Vector3(0, 1.74, -0.2), Color(0.25, 0.15, 0.08))
	_box(root, Vector3(0.06, 0.06, 0.04), Vector3(-0.08, 1.74, 0.2), Color(0.1, 0.1, 0.1))
	_box(root, Vector3(0.06, 0.06, 0.04), Vector3(0.08, 1.74, 0.2), Color(0.1, 0.1, 0.1))
	arm_l = _pivot(root, Vector3(-0.3, 1.43, 0))
	arm_r = _pivot(root, Vector3(0.3, 1.43, 0))
	parts["arm_l"] = _cyl(arm_l, 0.07, 0.62, Vector3(0, -0.31, 0), SKIN)
	parts["arm_r"] = _cyl(arm_r, 0.07, 0.62, Vector3(0, -0.31, 0), SKIN)
	hand = Node3D.new()
	hand.position = Vector3(0, -0.62, 0.05)
	arm_r.add_child(hand)
	extras = Node3D.new()
	root.add_child(extras)
	boat_node = Node3D.new()
	add_child(boat_node)
	set_cloth(0)
	set_tool(0)

func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

static func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

static func _mi(parent: Node3D, mesh: Mesh, pos: Vector3, c: Color, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = mat(c, glow)
	parent.add_child(mi)
	return mi

static func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color, glow := 0.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _mi(parent, m, pos, c, glow)

static func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, c: Color, r2 := -1.0, glow := 0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r if r2 < 0.0 else r2
	m.height = h
	m.radial_segments = 10
	m.rings = 1
	return _mi(parent, m, pos, c, glow)

static func _sphere(parent: Node3D, r: float, pos: Vector3, c: Color, glow := 0.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 12
	m.rings = 6
	return _mi(parent, m, pos, c, glow)

func _paint(name: String, c: Color):
	var mi: MeshInstance3D = parts[name]
	(mi.material_override as StandardMaterial3D).albedo_color = c

func set_cloth(level: int):
	if level == cloth:
		return
	cloth = level
	for ch in extras.get_children():
		ch.queue_free()
	var top := SKIN
	var legs := SKIN
	var arms := SKIN
	var feet := SKIN.darkened(0.1)
	match level:
		1:  # yaprak
			var skirt := _cyl(extras, 0.2, 0.32, Vector3(0, 0.84, 0), Color(0.3, 0.6, 0.2), 0.32)
			skirt.name = "etek"
			_box(extras, Vector3(0.48, 0.12, 0.28), Vector3(0, 1.3, 0), Color(0.35, 0.65, 0.22))
		2:  # deri
			top = Color(0.55, 0.38, 0.22)
			legs = Color(0.45, 0.3, 0.18)
			feet = Color(0.3, 0.2, 0.12)
			_box(extras, Vector3(0.5, 0.08, 0.3), Vector3(0, 0.92, 0), Color(0.3, 0.2, 0.1))
		3:  # iş tulumu
			top = Color(0.2, 0.35, 0.65)
			legs = Color(0.2, 0.35, 0.65)
			arms = Color(0.2, 0.35, 0.65)
			feet = Color(0.15, 0.12, 0.1)
			_box(extras, Vector3(0.3, 0.2, 0.03), Vector3(0, 1.25, 0.14), Color(0.9, 0.7, 0.1))
		4:  # uzay giysisi
			top = Color(0.95, 0.95, 0.97)
			legs = top
			arms = top
			feet = Color(0.5, 0.5, 0.55)
			var helm := _sphere(extras, 0.3, Vector3(0, 1.72, 0), Color(0.6, 0.85, 1.0, 0.35))
			helm.name = "kask"
			_box(extras, Vector3(0.4, 0.5, 0.2), Vector3(0, 1.2, -0.22), Color(0.85, 0.85, 0.9))
			_box(extras, Vector3(0.2, 0.08, 0.03), Vector3(0.08, 1.33, 0.14), Color(1.0, 0.3, 0.2), 1.5)
	_paint("torso", top)
	_paint("leg_l", legs)
	_paint("leg_r", legs)
	_paint("arm_l", arms)
	_paint("arm_r", arms)
	_paint("foot_l", feet)
	_paint("foot_r", feet)

func set_tool(tier: int):
	if tier == tool_tier:
		return
	tool_tier = tier
	if tool_node:
		tool_node.queue_free()
	tool_node = Node3D.new()
	tool_node.rotation_degrees.x = 90
	hand.add_child(tool_node)
	var wood := Color(0.5, 0.33, 0.18)
	match tier:
		1:
			_cyl(tool_node, 0.03, 0.6, Vector3(0, 0.15, 0), wood)
			_box(tool_node, Vector3(0.22, 0.14, 0.08), Vector3(0.06, 0.42, 0), Color(0.55, 0.55, 0.55))
		2, 3:
			var c := Color(0.85, 0.6, 0.25) if tier == 2 else Color(0.6, 0.62, 0.66)
			_cyl(tool_node, 0.03, 0.7, Vector3(0, 0.2, 0), wood)
			var head := _box(tool_node, Vector3(0.5, 0.07, 0.07), Vector3(0, 0.52, 0), c)
			head.rotation_degrees.z = 8
		4, 5:
			var body := Color(0.78, 0.82, 0.88) if tier == 4 else Color(1.0, 0.8, 0.1)
			_box(tool_node, Vector3(0.12, 0.22, 0.12), Vector3(0, 0.05, 0), body)
			_box(tool_node, Vector3(0.14, 0.14, 0.32), Vector3(0, 0.2, 0.08), body.darkened(0.2))
			_cyl(tool_node, 0.025, 0.3, Vector3(0, 0.2, 0.36), Color(0.7, 0.7, 0.75)).rotation_degrees.x = 90
		6:
			_box(tool_node, Vector3(0.12, 0.2, 0.12), Vector3(0, 0.05, 0), Color(0.2, 0.2, 0.25))
			_cyl(tool_node, 0.06, 0.4, Vector3(0, 0.2, 0.15), Color(0.85, 0.88, 0.95)).rotation_degrees.x = 90
			_sphere(tool_node, 0.05, Vector3(0, 0.2, 0.37), Color(0.2, 0.8, 1.0), 4.0)

func set_boat(kind: int):
	# kind: 0 yok, 1 sal, 2 motorlu tekne
	if kind == boat_kind:
		return
	boat_kind = kind
	for ch in boat_node.get_children():
		ch.queue_free()
	if kind == 1:
		for i in 5:
			var lg := _cyl(boat_node, 0.16, 2.4, Vector3(-0.64 + i * 0.32, -0.05, 0), Color(0.55, 0.38, 0.2))
			lg.rotation_degrees.x = 90
		_box(boat_node, Vector3(1.6, 0.05, 0.12), Vector3(0, 0.12, 0.8), Color(0.7, 0.6, 0.3))
		_box(boat_node, Vector3(1.6, 0.05, 0.12), Vector3(0, 0.12, -0.8), Color(0.7, 0.6, 0.3))
	elif kind == 2:
		_box(boat_node, Vector3(1.6, 0.5, 3.4), Vector3(0, 0.0, 0), Color(0.9, 0.9, 0.92))
		_box(boat_node, Vector3(1.7, 0.12, 3.5), Vector3(0, -0.2, 0), Color(0.8, 0.15, 0.15))
		var bow := _cyl(boat_node, 0.0, 1.0, Vector3(0, 0.0, 2.1), Color(0.9, 0.9, 0.92), 0.8)
		bow.rotation_degrees.x = 90
		_box(boat_node, Vector3(0.4, 0.6, 0.4), Vector3(0, 0.3, -1.7), Color(0.2, 0.2, 0.22))
		_box(boat_node, Vector3(1.2, 0.5, 0.06), Vector3(0, 0.5, 0.6), Color(0.6, 0.85, 1.0, 0.5))

func show_boat(on: bool):
	boat_node.visible = on

func attack():
	swing = 1.0

func _process(delta):
	if moving:
		walk_t += delta * (14.0 if running else 10.0)
	else:
		walk_t = lerpf(walk_t, round(walk_t / PI) * PI, delta * 8.0)
	var s := sin(walk_t) * (0.75 if running else 0.55)
	if riding:
		leg_l.rotation.x = -1.2
		leg_r.rotation.x = -1.2
		leg_l.rotation.z = -0.5
		leg_r.rotation.z = 0.5
	else:
		leg_l.rotation = Vector3(s, 0, 0)
		leg_r.rotation = Vector3(-s, 0, 0)
	arm_l.rotation.x = -s * 0.8
	if swing > 0.0:
		swing = maxf(swing - delta * 3.2, 0.0)
		var k := sin(swing * PI)
		arm_r.rotation.x = -2.4 * k
	else:
		arm_r.rotation.x = s * 0.8
	if riding:
		root.position.y = ride_h
	else:
		root.position.y = absf(sin(walk_t)) * 0.06 if moving else 0.0
	if boat_node.visible:
		boat_node.rotation.z = sin(Time.get_ticks_msec() * 0.002) * 0.05
