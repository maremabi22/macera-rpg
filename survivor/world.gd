extends Node3D
# Dünyanın görünüşü: arazi parçaları, okyanus, nehir ve şelale, çimen ve çiçekler, süs bitkileri,
# mercanlar, bulutlar, martılar, volkan dumanı ve korları, ateş böcekleri, kristaller,
# batık gemi, antik taş çember, gökyüzü.

const P = preload("res://player.gd")

var g
var terrain
var quality := 2          # 0 düşük, 1 orta, 2 yüksek
var terrain_mat: ShaderMaterial
var water_mat: ShaderMaterial
var river_mat: ShaderMaterial
var sky_mat: ShaderMaterial
var water: MeshInstance3D
var clouds: Array = []
var flocks: Array = []
var fireflies: CPUParticles3D
var noise_tex: NoiseTexture2D
var wave_tex: NoiseTexture2D
var rng := RandomNumberGenerator.new()
var mms: Array = []       # tüm çimen/çiçek/süs çoklu çizimleri (otomatik hafifletme için)

func setup(game, q: int):
	g = game
	terrain = g.terrain
	quality = q
	rng.seed = 2024
	_make_textures()
	_make_terrain()
	_make_water()
	_make_river()
	_make_grass()
	_make_decor()
	_make_clouds()
	_make_birds()
	_make_volcano_fx(terrain.VOLCANO, 26.0)
	var vi: Dictionary = terrain.island("volkan")
	_make_volcano_fx(vi["c"], 16.0)
	_make_crystals()
	_make_shipwreck()
	_make_ruins()
	_make_fireflies()

# ---------------------------------------------------------------- dokular
func _make_textures():
	var fn := FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	noise_tex = NoiseTexture2D.new()
	noise_tex.width = 256
	noise_tex.height = 256
	noise_tex.seamless = true
	noise_tex.noise = fn
	noise_tex.generate_mipmaps = true
	var wn := FastNoiseLite.new()
	wn.frequency = 0.02
	wn.fractal_octaves = 3
	wave_tex = NoiseTexture2D.new()
	wave_tex.width = 256
	wave_tex.height = 256
	wave_tex.seamless = true
	wave_tex.as_normal_map = true
	wave_tex.bump_strength = 6.0
	wave_tex.noise = wn
	wave_tex.generate_mipmaps = true

# ---------------------------------------------------------------- arazi
func _make_terrain():
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://shaders/terrain.gdshader")
	terrain_mat.set_shader_parameter("noise_tex", noise_tex)
	for m in terrain.build_chunks():
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = terrain_mat
		add_child(mi)
	# derin deniz tabanı
	var fl := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(2000, 2000)
	fl.mesh = fm
	fl.position.y = -7.8
	fl.material_override = P.mat(Color(0.04, 0.16, 0.26))
	add_child(fl)

# ---------------------------------------------------------------- okyanus
func _make_water():
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/water.gdshader")
	var dimg: Image = terrain.depth_image(384)
	water_mat.set_shader_parameter("depth_map", ImageTexture.create_from_image(dimg))
	water_mat.set_shader_parameter("wave_n", wave_tex)
	water_mat.set_shader_parameter("foam_n", noise_tex)
	water_mat.set_shader_parameter("half_size", terrain.HALF)
	var pm := PlaneMesh.new()
	pm.size = Vector2(520, 520)
	var sub := 150 if quality >= 1 else 70
	pm.subdivide_width = sub
	pm.subdivide_depth = sub
	water = MeshInstance3D.new()
	water.mesh = pm
	water.material_override = water_mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	# uzak deniz (dalgasız, ucuz)
	var far := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(2400, 2400)
	far.mesh = fm
	far.position.y = -0.05
	far.material_override = water_mat
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)

# ---------------------------------------------------------------- nehir ve şelale
func _make_river():
	river_mat = ShaderMaterial.new()
	river_mat.shader = load("res://shaders/river.gdshader")
	river_mat.set_shader_parameter("foam_n", noise_tex)
	river_mat.set_shader_parameter("wave_n", wave_tex)
	var pts: Array = terrain.river_points()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_v := 0.0
	var prev_s := 0.0
	var mist_at := Vector3.ZERO
	var max_drop := 0.0
	for i in pts.size():
		var p: Vector3 = pts[i]
		var dir: Vector3
		if i < pts.size() - 1:
			dir = pts[i + 1] - p
		else:
			dir = p - pts[i - 1]
		var drop := -dir.y / maxf(Vector2(dir.x, dir.z).length(), 0.01)
		var steep := clampf(drop * 2.0, 0.0, 1.0)
		if drop > max_drop:
			max_drop = drop
			mist_at = p
		var side := Vector3(-dir.z, 0, dir.x).normalized()
		var wdt := 1.6 + 0.6 * float(i) / pts.size()
		var l := p - side * wdt
		var r := p + side * wdt
		if i > 0:
			along += pts[i - 1].distance_to(p)
			var v := along
			for q in [[prev_l, 0.0, prev_v, prev_s], [prev_r, 1.0, prev_v, prev_s], [l, 0.0, v, steep],
					[prev_r, 1.0, prev_v, prev_s], [r, 1.0, v, steep], [l, 0.0, v, steep]]:
				st.set_color(Color(q[3], 0, 0))
				st.set_uv(Vector2(q[1], q[2]))
				st.set_normal(Vector3.UP)
				st.add_vertex(q[0])
		prev_l = l
		prev_r = r
		prev_v = along
		prev_s = steep
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = river_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	if max_drop > 0.3:
		var mist := _particles(mist_at + Vector3(0, 0.3, 0), 30, 2.5, Color(1, 1, 1, 0.35), 0.6, 1.4, Vector3(0, 1, 0), 40.0, 0.5, 1.5)
		mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		mist.emission_sphere_radius = 1.5
	# göl ağzında ve nehir boyunca birkaç kaya
	for i in range(0, pts.size(), 6):
		var p: Vector3 = pts[i]
		var s := P._sphere(self, rng.randf_range(0.3, 0.6), p + Vector3(rng.randf_range(-2.4, 2.4), -0.15, rng.randf_range(-2.4, 2.4)), Color(0.45, 0.45, 0.42))
		s.scale.y = 0.6

func _particles(pos: Vector3, amount: int, life: float, c: Color, smin: float, smax: float, dir: Vector3, spread: float, vmin: float, vmax: float, glow := 0.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vmin
	p.initial_velocity_max = vmax
	p.gravity = Vector3.ZERO
	p.scale_amount_min = smin
	p.scale_amount_max = smax
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	p.mesh = sm
	var m := P.mat(c, glow)
	if glow > 0.0:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material_override = m
	add_child(p)
	return p

# ---------------------------------------------------------------- çimen ve çiçek
func _tuft_mesh(blades: int, h: float, w: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in blades:
		var a := b * PI / blades + 0.3
		var off := Vector3(cos(a * 3.1), 0, sin(a * 2.3)) * 0.12
		var right := Vector3(cos(a), 0, sin(a)) * w
		var bend := Vector3(-sin(a), 0, cos(a)) * 0.15
		var p0 := off - right
		var p1 := off + right
		var p2 := off + right * 0.5 + Vector3(0, h * 0.55, 0) + bend * 0.4
		var p3 := off - right * 0.5 + Vector3(0, h * 0.55, 0) + bend * 0.4
		var p4 := off + Vector3(0, h, 0) + bend
		for v in [p0, p1, p2, p0, p2, p3, p3, p2, p4]:
			st.set_color(Color.WHITE)
			st.add_vertex(v)
	return st.commit()

func _flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green := Color(0.25, 0.5, 0.18)
	for v in [Vector3(-0.02, 0, 0), Vector3(0.02, 0, 0), Vector3(0, 0.45, 0)]:
		st.set_color(green)
		st.add_vertex(v)
	var c := Vector3(0, 0.45, 0)
	for i in 5:
		var a := i * TAU / 5.0
		var a2 := a + TAU / 10.0
		for v in [c, c + Vector3(cos(a), 0.05, sin(a)) * 0.12, c + Vector3(cos(a2), 0.02, sin(a2)) * 0.07]:
			st.set_color(Color.WHITE)
			st.add_vertex(v)
	return st.commit()

func _multimesh(mesh: Mesh, xforms: Array, colors: Array, mat: Material, vis_end: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = vis_end
	mmi.visibility_range_end_margin = 10.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	add_child(mmi)
	mms.append(mmi)
	return mmi

# Telefon zorlanırsa: 1 = süsler daha yakında kaybolur, 2 = çimen ve süsler tamamen kapanır
func lighten(level: int):
	for m in mms:
		if not is_instance_valid(m):
			continue
		if level >= 2:
			m.visible = false
		else:
			m.visibility_range_end *= 0.55

func _slope(x: float, z: float) -> float:
	var h1: float = terrain.height(x + 1.0, z)
	var h2: float = terrain.height(x - 1.0, z)
	var h3: float = terrain.height(x, z + 1.0)
	var h4: float = terrain.height(x, z - 1.0)
	return Vector2(h1 - h2, h3 - h4).length() * 0.5

func _make_grass():
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/grass.gdshader")
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/plant.gdshader")
	var tuft := _tuft_mesh(5, 1.0, 0.07)
	var flower := _flower_mesh()
	var dens = [0.35, 0.9, 1.8][quality]
	var cs := 30.0
	var n := int(terrain.HALF * 2.0 / cs)
	var flower_cols := [Color(1, 0.85, 0.2), Color(1, 0.4, 0.6), Color(0.95, 0.95, 1.0), Color(0.6, 0.5, 1.0), Color(1, 0.5, 0.2)]
	for cj in n:
		for ci in n:
			var x0 = -terrain.HALF + ci * cs
			var z0 = -terrain.HALF + cj * cs
			if terrain.height(x0 + cs * 0.5, z0 + cs * 0.5) < -3.0 and terrain.height(x0, z0) < -3.0 and terrain.height(x0 + cs, z0 + cs) < -3.0:
				continue
			var xf := []
			var cl := []
			var fxf := []
			var fcl := []
			var count := int(cs * cs * dens)
			for k in count:
				var x = x0 + rng.randf() * cs
				var z = z0 + rng.randf() * cs
				var h: float = terrain.height(x, z)
				if h < 1.3 or h > 20.0:
					continue
				var b: String = terrain.biome(x, z)
				if b in ["volkan", "col", "kurak", "kanyon", "kaya", "deniz"]:
					continue
				if terrain.river_dist(Vector2(x, z)).x < 2.2:
					continue
				if _slope(x, z) > 0.55:
					continue
				var base: Color = terrain.ground_color(x, z, h)
				var s := rng.randf_range(0.35, 0.75)
				if b == "orman":
					s *= 1.3
				var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s)), Vector3(x, h - 0.05, z))
				if rng.randf() < 0.05 and b == "cayir":
					fxf.append(t)
					fcl.append(flower_cols[rng.randi() % flower_cols.size()])
				else:
					xf.append(t)
					var c := base.lerp(Color(0.35, 0.62, 0.2), 0.3)
					c = c.lightened(rng.randf_range(-0.08, 0.12))
					c.a = 1.0
					cl.append(c)
			if xf.size() > 0:
				_multimesh(tuft, xf, cl, gm, 70.0 if quality == 2 else 50.0)
			if fxf.size() > 0:
				_multimesh(flower, fxf, fcl, fm, 60.0)

# ---------------------------------------------------------------- süsler
func _rock_mesh() -> Mesh:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 0.7
	m.radial_segments = 7
	m.rings = 4
	return m

func _fern_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a := i * TAU / 7.0
		var d := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-d.z, 0, d.x) * 0.12
		var tip := d * 0.9 + Vector3(0, 0.35, 0)
		var mid := d * 0.45 + Vector3(0, 0.45, 0)
		for v in [Vector3.ZERO, mid + side, tip, Vector3.ZERO, tip, mid - side]:
			st.set_color(Color.WHITE)
			st.add_vertex(v)
	return st.commit()

func _coral_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var a := i * TAU / 5.0
		var base := Vector3(cos(a), 0, sin(a)) * 0.15
		var tip := Vector3(cos(a) * 0.4, 0.7 + (i % 2) * 0.3, sin(a) * 0.4)
		var s := Vector3(-sin(a), 0, cos(a)) * 0.07
		for v in [base - s, base + s, tip, base + s, tip + s * 0.5, tip]:
			st.set_color(Color.WHITE)
			st.add_vertex(v)
	return st.commit()

func _cactus(pos: Vector3):
	var n := Node3D.new()
	n.position = pos
	add_child(n)
	var c := Color(0.3, 0.55, 0.3)
	var h := rng.randf_range(1.5, 2.8)
	P._cyl(n, 0.22, h, Vector3(0, h * 0.5, 0), c)
	P._sphere(n, 0.22, Vector3(0, h, 0), c)
	for s in [-1.0, 1.0]:
		if rng.randf() < 0.7:
			var y := rng.randf_range(0.6, h * 0.7)
			P._cyl(n, 0.13, 0.5, Vector3(s * 0.4, y, 0), c).rotation.z = PI * 0.5
			P._cyl(n, 0.13, 0.7, Vector3(s * 0.62, y + 0.35, 0), c)
	n.rotation.y = rng.randf() * TAU
	for mi in n.get_children():
		(mi as GeometryInstance3D).visibility_range_end = 140.0

func _make_decor():
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/plant.gdshader")
	var rock_mat := StandardMaterial3D.new()
	rock_mat.vertex_color_use_as_albedo = true
	rock_mat.roughness = 0.9
	var rocks_x := []
	var rocks_c := []
	var fern_x := []
	var fern_c := []
	var coral_x := []
	var coral_c := []
	var mult = [0.4, 0.7, 1.0][quality]
	# küçük taşlar ve eğrelti otları
	for i in int(9000 * mult):
		var x := rng.randf_range(-terrain.HALF, terrain.HALF)
		var z := rng.randf_range(-terrain.HALF, terrain.HALF)
		var h: float = terrain.height(x, z)
		if h < -3.5 or h > 32.0:
			continue
		var b: String = terrain.biome(x, z)
		if h < -0.4:
			# sığ suda mercan ve yosun
			if b in ["tropik", "cayir", "orman", "kristal", "yesil"] and rng.randf() < 0.85:
				var s := rng.randf_range(0.5, 1.3)
				coral_x.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, h, z)))
				coral_c.append([Color(1, 0.4, 0.5), Color(1, 0.6, 0.2), Color(0.6, 0.3, 0.9), Color(0.2, 0.8, 0.6), Color(1, 0.9, 0.4)][rng.randi() % 5])
			continue
		if b == "orman" and h > 1.5 and rng.randf() < 0.75:
			var s := rng.randf_range(0.7, 1.6)
			fern_x.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, h, z)))
			fern_c.append(Color(0.2, 0.45, 0.15).lightened(rng.randf() * 0.15))
		elif rng.randf() < 0.5:
			var s := rng.randf_range(0.15, 0.6)
			if b in ["dag", "kanyon", "kaya", "volkan"]:
				s *= 1.8
			rocks_x.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())).scaled(Vector3(s, s * 0.7, s)), Vector3(x, h - s * 0.15, z)))
			var rc: Color = terrain.ground_color(x, z, maxf(h, 20.0))
			rc.a = 1.0
			rocks_c.append(rc.lerp(Color(0.5, 0.48, 0.45), 0.5).lightened(rng.randf_range(-0.1, 0.1)))
	_multimesh(_rock_mesh(), rocks_x, rocks_c, rock_mat, 90.0)
	_multimesh(_fern_mesh(), fern_x, fern_c, pm, 70.0)
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/plant.gdshader")
	cm.set_shader_parameter("wind", 1.0)
	cm.set_shader_parameter("glow", 0.15)
	_multimesh(_coral_mesh(), coral_x, coral_c, cm, 80.0)
	# çölde kaktüsler ve kemikler
	for i in 40:
		var a := rng.randf() * TAU
		var p: Vector2 = terrain.DESERT + Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * terrain.DESERT_R
		var h: float = terrain.height(p.x, p.y)
		if h > 1.0:
			_cactus(Vector3(p.x, h, p.y))
	for i in 6:
		var a := rng.randf() * TAU
		var p: Vector2 = terrain.DESERT + Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * terrain.DESERT_R * 0.8
		_skeleton(Vector3(p.x, terrain.height(p.x, p.y), p.y))

func _skeleton(pos: Vector3):
	# dev bir dinozor iskeleti
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = rng.randf() * TAU
	add_child(n)
	var bone := Color(0.92, 0.88, 0.78)
	P._cyl(n, 0.15, 6.0, Vector3(0, 0.6, 0), bone).rotation.x = PI * 0.5
	for i in 7:
		var rib := P._cyl(n, 0.05, 2.2, Vector3(0, 1.0, -2.0 + i * 0.6), bone)
		rib.rotation.z = PI * 0.5
		rib.scale = Vector3(1, 1.0 - absf(i - 3) * 0.1, 1)
		var arc := TorusMesh.new()
		arc.inner_radius = 0.9 - absf(i - 3) * 0.08
		arc.outer_radius = arc.inner_radius + 0.1
		P._mi(n, arc, Vector3(0, 0.9, -2.0 + i * 0.6), bone).rotation.x = PI * 0.5
	P._box(n, Vector3(0.8, 0.6, 1.2), Vector3(0, 0.4, 3.4), bone).rotation.x = 0.3

# ---------------------------------------------------------------- bulutlar ve martılar
func _make_clouds():
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(1, 1, 1, 0.92)
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cm.roughness = 1.0
	cm.emission_enabled = true
	cm.emission = Color(0.35, 0.38, 0.45)
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 10
	sm.rings = 6
	var count = [8, 16, 24][quality]
	for i in count:
		var c := Node3D.new()
		c.position = Vector3(rng.randf_range(-terrain.HALF, terrain.HALF), rng.randf_range(55, 75), rng.randf_range(-terrain.HALF, terrain.HALF))
		var size := rng.randf_range(4.0, 9.0)
		for k in rng.randi_range(4, 7):
			var mi := MeshInstance3D.new()
			mi.mesh = sm
			mi.material_override = cm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var s := size * rng.randf_range(0.6, 1.1)
			mi.scale = Vector3(s * 1.3, s * 0.6, s)
			mi.position = Vector3(rng.randf_range(-1.5, 1.5) * size, rng.randf_range(-0.2, 0.4) * size, rng.randf_range(-0.8, 0.8) * size)
			c.add_child(mi)
		add_child(c)
		clouds.append(c)

func _make_birds():
	var centers := [Vector2(0, 120), Vector2(30, 40), Vector2(190, -178), Vector2(-60, -90)]
	for c in centers:
		var flock := {"c": c, "r": rng.randf_range(15, 30), "h": rng.randf_range(14, 22), "a": rng.randf() * TAU, "sp": rng.randf_range(0.15, 0.3), "birds": []}
		for i in 5:
			var b := Node3D.new()
			var wl := Node3D.new()
			var wr := Node3D.new()
			b.add_child(wl)
			b.add_child(wr)
			P._box(wl, Vector3(0.7, 0.04, 0.22), Vector3(-0.35, 0, 0), Color(0.95, 0.95, 0.95))
			P._box(wr, Vector3(0.7, 0.04, 0.22), Vector3(0.35, 0, 0), Color(0.95, 0.95, 0.95))
			P._box(b, Vector3(0.14, 0.12, 0.45), Vector3.ZERO, Color(0.9, 0.9, 0.9))
			P._box(b, Vector3(0.06, 0.04, 0.12), Vector3(0, 0, 0.27), Color(1, 0.7, 0.2))
			add_child(b)
			flock["birds"].append({"n": b, "wl": wl, "wr": wr, "off": Vector3(rng.randf_range(-3, 3), rng.randf_range(-1, 1), rng.randf_range(-3, 3)), "ph": rng.randf() * TAU})
		flocks.append(flock)

# ---------------------------------------------------------------- volkan, kristal, ateş böcekleri
func _make_volcano_fx(c: Vector2, top: float):
	var pos := Vector3(c.x, top, c.y)
	var smoke := _particles(pos, 26, 9.0, Color(0.35, 0.33, 0.32, 0.6), 3.0, 7.0, Vector3(0.2, 1, 0.1), 12.0, 2.0, 3.5)
	smoke.scale_amount_curve = _grow_curve()
	var embers := _particles(pos, 40, 2.5, Color(1.0, 0.5, 0.1), 0.15, 0.35, Vector3.UP, 30.0, 6.0, 12.0, 4.0)
	embers.gravity = Vector3(0, -6, 0)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.4, 0.1)
	l.light_energy = 3.0
	l.omni_range = 30.0
	l.position = pos + Vector3(0, 2, 0)
	add_child(l)

func _grow_curve() -> Curve:
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.3))
	cv.add_point(Vector2(1, 1.0))
	return cv

func _make_crystals():
	var spots := [[terrain.CRYSTAL, terrain.CRYSTAL_R], [terrain.island("kristal")["c"], 14.0]]
	for sp in spots:
		var c: Vector2 = sp[0]
		for i in 14:
			var a := rng.randf() * TAU
			var p = c + Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * sp[1] * 0.85
			var h: float = terrain.height(p.x, p.y)
			if h < 0.5:
				continue
			var n := Node3D.new()
			n.position = Vector3(p.x, h - 0.3, p.y)
			add_child(n)
			var col = [Color(0.55, 0.75, 1.0, 0.85), Color(0.8, 0.55, 1.0, 0.85), Color(0.5, 1.0, 0.9, 0.85)][i % 3]
			for k in rng.randi_range(3, 6):
				var hh := rng.randf_range(2.0, 6.5)
				var cr := P._cyl(n, 0.0, hh, Vector3(0, hh * 0.45, 0), col, rng.randf_range(0.35, 0.7), 1.2)
				cr.rotation = Vector3(rng.randf_range(-0.45, 0.45), rng.randf() * TAU, rng.randf_range(-0.45, 0.45))
				cr.position += Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
				cr.visibility_range_end = 160.0
		var l := OmniLight3D.new()
		l.light_color = Color(0.6, 0.6, 1.0)
		l.light_energy = 2.0
		l.omni_range = sp[1]
		l.position = Vector3(c.x, terrain.height(c.x, c.y) + 5.0, c.y)
		add_child(l)

func _make_fireflies():
	var c: Vector2 = terrain.LAKE
	fireflies = _particles(Vector3(c.x, 1.5, c.y), 60, 5.0, Color(0.85, 1.0, 0.4), 0.05, 0.1, Vector3.UP, 180.0, 0.1, 0.4, 5.0)
	fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fireflies.emission_box_extents = Vector3(20, 1.2, 20)
	fireflies.emitting = false

# ---------------------------------------------------------------- batık gemi ve antik çember
func _make_shipwreck():
	var p: Vector2 = g.start_pos + Vector2(-14, 4)
	var n := Node3D.new()
	n.position = Vector3(p.x, terrain.height(p.x, p.y) - 0.4, p.y)
	n.rotation = Vector3(0.1, 0.7, 0.25)
	add_child(n)
	var wood := Color(0.42, 0.28, 0.16)
	for i in 6:
		var y := i * 0.35
		var w := 2.0 - absf(i - 2.5) * 0.15
		var plank := P._box(n, Vector3(0.12, 0.3, 7.0 - i * 0.2), Vector3(-w * 0.5, y, 0), wood.darkened(i * 0.03))
		plank.rotation.z = -0.25
		if i < 4:
			var plank2 := P._box(n, Vector3(0.12, 0.3, 6.0 - i * 0.4), Vector3(w * 0.5, y, -0.4), wood.darkened(i * 0.03))
			plank2.rotation.z = 0.25
	P._box(n, Vector3(2.2, 0.2, 6.6), Vector3(0, -0.1, 0), wood.darkened(0.2))
	P._cyl(n, 0.6, 0.2, Vector3(0, 0.1, 3.4), wood).rotation.x = PI * 0.5
	var mast := P._cyl(n, 0.12, 5.0, Vector3(0.6, 2.0, 0.5), wood.darkened(0.1))
	mast.rotation.z = 0.9
	var sail := P._box(n, Vector3(2.4, 0.03, 1.8), Vector3(2.4, 0.4, 0.8), Color(0.85, 0.8, 0.68))
	sail.rotation = Vector3(0.2, 0.3, 0.1)
	for i in 3:
		var cp := p + Vector2(rng.randf_range(3, 7), rng.randf_range(-4, 4))
		var crate := P._box(self, Vector3(0.7, 0.7, 0.7), Vector3(cp.x, terrain.height(cp.x, cp.y) + 0.25, cp.y), Color(0.6, 0.45, 0.25))
		crate.rotation = Vector3(0.1, rng.randf() * TAU, 0.05)
	var barrel := P._cyl(self, 0.35, 0.8, Vector3(p.x + 5, terrain.height(p.x + 5, p.y - 3) + 0.3, p.y - 3), Color(0.5, 0.33, 0.18))
	barrel.rotation.z = PI * 0.5

func _make_ruins():
	var c := Vector2(-35, 62)
	var base_h: float = terrain.height(c.x, c.y)
	var stone := Color(0.6, 0.6, 0.58)
	for i in 10:
		var a := i * TAU / 10.0
		var p := c + Vector2(cos(a), sin(a)) * 9.0
		var h: float = terrain.height(p.x, p.y)
		if i % 4 == 3:
			continue  # yıkılmış
		var tall := rng.randf_range(3.0, 4.5)
		var pil := P._box(self, Vector3(1.0, tall, 0.7), Vector3(p.x, h + tall * 0.5 - 0.3, p.y), stone.darkened(rng.randf() * 0.15))
		pil.rotation.y = -a
		pil.rotation.z = rng.randf_range(-0.06, 0.06)
		if i % 2 == 0 and i < 8:
			var a2 := (i + 1) * TAU / 10.0
			var p2 := c + Vector2(cos(a2), sin(a2)) * 9.0
			var mid := (p + p2) * 0.5
			var lintel := P._box(self, Vector3(1.0, 0.6, 5.4), Vector3(mid.x, h + tall, mid.y), stone)
			lintel.rotation.y = -a - TAU / 20.0 + PI * 0.5
	var alt := P._box(self, Vector3(2.0, 1.0, 1.2), Vector3(c.x, base_h + 0.3, c.y), stone.darkened(0.1))
	alt.rotation.y = 0.4
	P._box(self, Vector3(0.6, 0.04, 0.4), Vector3(c.x, base_h + 0.83, c.y), Color(0.4, 0.9, 1.0), 2.5).rotation.y = 0.4
	for i in 4:
		var p := c + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6))
		var piece := P._box(self, Vector3(1.0, 0.7, 1.4), Vector3(p.x, terrain.height(p.x, p.y) + 0.2, p.y), stone.darkened(0.1))
		piece.rotation = Vector3(rng.randf(), rng.randf() * TAU, rng.randf() * 0.5)

# ---------------------------------------------------------------- her kare
func update(delta: float, cam_pos: Vector3, dayk: float, night: float, top: Color, hor: Color):
	var snap := 8.0
	water.position = Vector3(round(cam_pos.x / snap) * snap, 0, round(cam_pos.z / snap) * snap)
	water_mat.set_shader_parameter("night", night)
	river_mat.set_shader_parameter("night", night)
	terrain_mat.set_shader_parameter("lava_glow", lerpf(1.0, 1.6, night))
	for c in clouds:
		c.position.x += delta * 2.0
		if c.position.x > terrain.HALF + 60:
			c.position.x = -terrain.HALF - 60
	var t := Time.get_ticks_msec() * 0.001
	for f in flocks:
		f["a"] += delta * f["sp"]
		var a: float = f["a"]
		var c: Vector2 = f["c"]
		var center := Vector3(c.x + cos(a) * f["r"], f["h"], c.y + sin(a) * f["r"])
		var dir := Vector3(-sin(a), 0, cos(a))
		for b in f["birds"]:
			var n: Node3D = b["n"]
			n.position = center + b["off"] + Vector3(0, sin(t + b["ph"]) * 0.5, 0)
			n.look_at(n.position + dir, Vector3.UP)
			var flap := sin(t * 9.0 + b["ph"]) * 0.5
			b["wl"].rotation.z = flap
			b["wr"].rotation.z = -flap
	fireflies.emitting = night > 0.5
