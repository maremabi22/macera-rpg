class_name Decor
## Dünyayı süsleyen hazır 3D modeller (KayKit, CC0) ve parlayan efektler için yardımcılar.

const DIR := "res://models/world/"
const FADE_TEX := preload("res://fade_tex.gdshader")
const GROUND := preload("res://ground.gdshader")
const PORTAL := preload("res://portal.gdshader")
const RUNES := preload("res://runes.gdshader")

static var _parts := {}


static func path(n: String) -> String:
	return DIR + (n if n.contains(".") else n + ".gltf")


## Bir modeli tek parça olarak sahneye koyar (sallanmayan, tek tük nesneler için).
static func place(parent: Node3D, n: String, pos: Vector3, rot := 0.0, scl := 1.0, shadows := true) -> Node3D:
	var s: Node3D = load(path(n)).instantiate()
	s.position = pos
	s.rotation.y = rot
	s.scale = Vector3.ONE * scl
	if not shadows:
		_no_shadow(s)
	parent.add_child(s)
	return s


static func _no_shadow(n: Node) -> void:
	if n is GeometryInstance3D:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_no_shadow(c)


## Modelin içindeki örgüler (mesh) ve yerleri: [[mesh, transform, doku], ...]
static func parts(n: String) -> Array:
	if _parts.has(n):
		return _parts[n]
	var out: Array = []
	var s: Node3D = load(path(n)).instantiate()
	_collect(s, Transform3D(), out, true)
	s.free()
	_parts[n] = out
	return out


static func _collect(nd: Node, xf: Transform3D, out: Array, root: bool) -> void:
	var t := xf
	if nd is Node3D and not root:
		t = xf * (nd as Node3D).transform
	if nd is MeshInstance3D:
		var mesh: Mesh = nd.mesh
		var tex: Texture2D = null
		var mat = mesh.surface_get_material(0)
		if mat is StandardMaterial3D:
			tex = mat.albedo_texture
		out.append([mesh, t, tex])
	for c in nd.get_children():
		_collect(c, t, out, false)


## Aynı modelden çok sayıda kopyayı tek seferde çizer (MultiMesh: çoklu örgü, telefonda hızlı).
## fade_list verilirse kahramanı kapatan kısımlar şeffaflaşır. sway: rüzgârda sallanma.
static func multi(parent: Node3D, n: String, xf: Array, cols: Array = [], fade_list = null, sway := 0.0, tint := Color.WHITE, shadows := true) -> void:
	if xf.is_empty():
		return
	for part in parts(n):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = cols.size() > 0
		mm.mesh = part[0]
		mm.instance_count = xf.size()
		var pt: Transform3D = part[1]
		for i in xf.size():
			mm.set_instance_transform(i, xf[i] * pt)
			if mm.use_colors:
				mm.set_instance_color(i, cols[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if fade_list != null or sway > 0.0 or cols.size() > 0 or tint != Color.WHITE:
			var sm := ShaderMaterial.new()
			sm.shader = FADE_TEX
			sm.set_shader_parameter("tex", part[2])
			sm.set_shader_parameter("tint", tint)
			sm.set_shader_parameter("use_instance_color", cols.size() > 0)
			sm.set_shader_parameter("sway", sway)
			sm.set_shader_parameter("fade", fade_list != null)
			sm.set_shader_parameter("hero_pos", Vector3(0, -100, 0))
			sm.set_shader_parameter("cam_pos", Vector3(0, -100, 1))
			if fade_list != null:
				fade_list.append(sm)
			mmi.material_override = sm
		if not shadows:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mmi)


static func xform(pos: Vector3, rot: float, scl: float, sy := 1.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(0, rot, 0)).scaled(Vector3(scl, scl * sy, scl)), pos)


## Zemin malzemesi. z: bölge ayarları, segs: [[a, b, genişlik]], circles: [[merkez, yarıçap]]
static func ground_mat(z: Dictionary, segs: Array, circles: Array, plaza_r := 0.0, plaza_style := 0, floor_style := 0) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = GROUND
	sm.set_shader_parameter("grass_a", Color(z["ground"]))
	sm.set_shader_parameter("grass_b", Color(z["patch"]))
	sm.set_shader_parameter("speck", Color(z.get("speck", "#e8f07a")))
	sm.set_shader_parameter("dirt", Color(z["dirt"]))
	sm.set_shader_parameter("plaza", Color(z.get("plaza", z["dirt"])))
	sm.set_shader_parameter("plaza_r", plaza_r)
	sm.set_shader_parameter("plaza_style", plaza_style)
	sm.set_shader_parameter("floor_style", floor_style)
	var sv: Array = []
	var sw: Array = []
	for s in segs.slice(0, 10):
		var a: Vector2 = s[0]
		var b: Vector2 = s[1]
		sv.append(Vector4(a.x, a.y, b.x, b.y))
		sw.append(float(s[2]))
	while sv.size() < 10:
		sv.append(Vector4.ZERO)
		sw.append(0.0)
	var cv: Array = []
	for c in circles.slice(0, 8):
		var p: Vector2 = c[0]
		cv.append(Vector4(p.x, p.y, float(c[1]), 0))
	while cv.size() < 8:
		cv.append(Vector4.ZERO)
	sm.set_shader_parameter("segs", PackedVector4Array(sv))
	sm.set_shader_parameter("seg_w", PackedFloat32Array(sw))
	sm.set_shader_parameter("seg_n", mini(segs.size(), 10))
	sm.set_shader_parameter("circles", PackedVector4Array(cv))
	sm.set_shader_parameter("circle_n", mini(circles.size(), 8))
	return sm


## Dönen girdap yüzeyi (dikey). arch: üstü yuvarlak kemer biçimi.
static func vortex(w: float, h: float, a: Color, b: Color, arch := true, speed := 1.0) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var sm := ShaderMaterial.new()
	sm.shader = PORTAL
	sm.set_shader_parameter("col_a", a)
	sm.set_shader_parameter("col_b", b)
	sm.set_shader_parameter("arch", 1.0 if arch else 0.0)
	sm.set_shader_parameter("speed", speed)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Yerde parlayan rün (büyü harfi) dairesi.
static func rune_circle(r: float, col: Color, power := 1.0, speed := 0.4) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = Vector2(r * 2.0, r * 2.0)
	var sm := ShaderMaterial.new()
	sm.shader = RUNES
	sm.set_shader_parameter("col", col)
	sm.set_shader_parameter("power", power)
	sm.set_shader_parameter("speed", speed)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Kapının içine doğru çekilen / yükselen parıltılar.
static func sparkles(col: Color, box: Vector3, amount := 40, up := 1.2, size := 0.08) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 2.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = Vector3(0, 1, 0)
	p.spread = 25.0
	p.gravity = Vector3(0, up, 0)
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var sph := SphereMesh.new()
	sph.radius = size
	sph.height = size * 2.0
	sph.radial_segments = 6
	sph.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sph.material = m
	p.mesh = sph
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	p.color_ramp = g
	return p


## Alev: yukarı doğru yükselen turuncu parçacıklar.
static func fire(scl := 1.0, col := Color("#ff8a2a")) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 18
	p.lifetime = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12 * scl
	p.direction = Vector3(0, 1, 0)
	p.spread = 12.0
	p.gravity = Vector3(0, 1.5 * scl, 0)
	p.initial_velocity_min = 0.4 * scl
	p.initial_velocity_max = 0.9 * scl
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	var sph := SphereMesh.new()
	sph.radius = 0.13 * scl
	sph.height = 0.3 * scl
	sph.radial_segments = 6
	sph.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sph.material = m
	p.mesh = sph
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color("#fff2a0"), col, Color(col.darkened(0.5), 0.0)])
	p.color_ramp = g
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = c
	return p
