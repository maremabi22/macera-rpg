extends RefCounted
class_name Bow
## Okçu yayı, ok kılıfı ve ok: hepsi koddan çizilir.
## Kalite arttıkça yay süslenir; Destansı ve Efsanevi yaylar parlar. Eşyanın seviyesi yükseldikçe parlama artar.

# kalite: [gövde rengi, sap rengi, süs rengi, parlama gücü]
const LOOK := [
	[Color("#8a5a2b"), Color("#5a3a1e"), Color("#b8bcc4"), 0.0],
	[Color("#6b3f22"), Color("#3f2a18"), Color("#4cc26b"), 0.0],
	[Color("#4a3426"), Color("#2a2030"), Color("#5aa8ff"), 0.9],
	[Color("#2e2340"), Color("#1c1428"), Color("#b06bff"), 1.5],
	[Color("#5a4428"), Color("#3a2a1a"), Color("#ff2a5f"), 2.0],   # Efsanevi: Kartal Kanadı (bronz gövde, neon pembe zar kanatlar)
]


static func _mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


## a'dan b'ye uzanan silindir.
static func _seg(parent: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, m: Material) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r1
	cm.bottom_radius = r0
	cm.height = a.distance_to(b)
	cm.radial_segments = 8
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = m
	parent.add_child(mi)
	var mid := (a + b) * 0.5
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length() < 0.01:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	mi.transform = Transform3D(Basis(side, up, side.cross(up)), mid)
	return mi


static func _ball(parent: Node3D, p: Vector3, r: float, m: Material) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 10
	sm.rings = 6
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = m
	mi.position = p
	parent.add_child(mi)
	return mi


## Yayın eğrisi: t = -1 (alt uç) .. 1 (üst uç). Yay Y ekseni boyunca durur, karnı -Z'ye bakar.
static func _curve(t: float, L: float) -> Vector3:
	var z := -0.2 * L * (1.0 - t * t)
	var at := absf(t)
	if at > 0.8:   # uçlar geriye kıvrılır (recurve)
		z += 0.35 * L * pow((at - 0.8) / 0.2, 2.0) * 0.25
	return Vector3(0, t * L * 0.5, z)


## Yay modeli. r: kalite (0-4), lvl: eşya seviyesi (parlama için).
static func build(r: int, lvl := 1) -> Node3D:
	r = clampi(r, 0, 4)
	var lk: Array = LOOK[r]
	var glow: float = float(lk[3]) * (0.6 + clampf(lvl / 60.0, 0.0, 1.0))
	var root := Node3D.new()
	var L := 1.45
	if r == 4:
		glow = minf(glow, 1.3)   # fazla parlarsa renk beyaza kaçar
	var body := _mat(lk[0])
	var trim := _mat(lk[2], glow)
	var n := 14
	for i in n:
		var t0 := -1.0 + 2.0 * i / n
		var t1 := -1.0 + 2.0 * (i + 1) / n
		var th := 0.05 - 0.025 * absf((t0 + t1) * 0.5)
		_seg(root, _curve(t0, L), _curve(t1, L), th, th, body)
	# sap (tutma yeri) ve sargı
	_seg(root, Vector3(0, -0.13, -0.2 * L), Vector3(0, 0.13, -0.2 * L), 0.058, 0.058, _mat(lk[1]))
	if r >= 1:
		for y in [-0.15, 0.15]:
			_seg(root, Vector3(0, y - 0.02, -0.2 * L), Vector3(0, y + 0.02, -0.2 * L), 0.064, 0.064, trim)
	# uçlar: kalite arttıkça süs
	var tips := [_curve(-1.0, L), _curve(1.0, L)]
	for tp in tips:
		if r >= 2:
			_ball(root, tp, 0.045, trim)
		if r >= 3:
			var sgn := signf(tp.y)
			var blade := _seg(root, tp, tp + Vector3(0, 0.16 * sgn, 0.1), 0.03, 0.0, trim)
			blade.scale = Vector3(1, 1, 0.5)
	# taş / mücevher (Efsanevide yerine kartal başı gelir)
	if r >= 2 and r < 4:
		_ball(root, Vector3(0, 0.0, -0.2 * L - 0.06), 0.045 + 0.01 * r, trim)
	# Destansı: gövde boyunca parlayan rün noktaları
	if r >= 3:
		for t in [-0.6, -0.35, 0.35, 0.6]:
			_ball(root, _curve(t, L) + Vector3(0, 0, -0.035), 0.018, trim)
	# Efsanevi (Kartal Kanadı): kollar açılmış kartal kanadı gibi tüylü, ortada kartal başı
	if r == 4:
		_eagle(root, L, glow)
	# kiriş (ip)
	var sm := _mat(Color("#f4efe0") if r < 3 else lk[2], glow * 0.6 if r >= 3 else 0.0)
	_seg(root, tips[0], tips[1], 0.008, 0.008, sm)
	if glow > 0.0:
		var lt := OmniLight3D.new()
		lt.light_color = lk[2]
		lt.light_energy = 0.35 * glow
		lt.omni_range = 1.6
		lt.position = Vector3(0, 0, -0.3)
		root.add_child(lt)
	# tutma yeri (sap) başlangıç noktasında olsun: el yayı tahtasından tutar, ipten değil
	for c in root.get_children():
		(c as Node3D).position.z += 0.2 * L
	return root


## Efsanevi yay: kolların dış tarafında yarasa/ejder kanadı gibi zar kanatlar.
## Kanat zarı neon pembe (biraz kırmızıya kaçan), çerçeve ve kaburgalar koyu bronz, sapta parlayan göz taşı.
static func _eagle(root: Node3D, L: float, glow: float) -> void:
	var bronze := _mat(Color("#6e5634"))
	bronze.metallic = 0.6
	bronze.roughness = 0.4
	var hot := Color("#e0103f")     # neon pembe, kırmızıya kaçan
	var deep := Color("#4a0418")
	var zm := StandardMaterial3D.new()
	zm.vertex_color_use_as_albedo = true
	zm.cull_mode = BaseMaterial3D.CULL_DISABLED
	zm.emission_enabled = true
	zm.emission = Color("#ff1f5a")
	zm.emission_energy_multiplier = 0.25 + glow * 0.3
	zm.roughness = 0.5
	for sgn in [-1.0, 1.0]:
		# büyük kanat: kol boyunca, dışa (-Z) ve uca doğru açılır; kenarı dişli
		_wing(root, L, sgn, 0.12, 0.98, 0.5, 4, zm, bronze, hot, deep)
		# sapın yanında küçük kanat
		_wing(root, L, sgn, 0.04, 0.34, 0.22, 2, zm, bronze, hot, deep)
	# sapta parlayan göz taşı
	var hz := -0.2 * L - 0.07
	var eye := _ball(root, Vector3(0, 0, hz), 0.05, _mat(Color("#ff1f5a"), 1.2 + glow))
	eye.scale = Vector3(0.7, 1.3, 0.7)
	var fr := _seg(root, Vector3(0, -0.09, hz + 0.02), Vector3(0, 0.09, hz + 0.02), 0.03, 0.03, bronze)
	fr.scale = Vector3(1.6, 1, 0.6)
	for sy in [-1.0, 1.0]:   # gözün üstünde/altında bronz diken
		_seg(root, Vector3(0, sy * 0.08, hz), Vector3(0, sy * 0.2, hz - 0.08), 0.022, 0.0, bronze)


## Tek kanat zarı. t0..t1: kolun hangi kısmında, w: genişlik, n: diş sayısı.
static func _wing(root: Node3D, L: float, sgn: float, t0: float, t1: float, w: float, n: int,
		zm: Material, bronze: Material, hot: Color, deep: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := n * 2
	var inner: Array[Vector3] = []
	var outer: Array[Vector3] = []
	for k in steps + 1:
		var u := float(k) / steps
		var t := sgn * lerpf(t0, t1, u)
		var p := _curve(t, L) + Vector3(0, 0, -0.03)
		var prof := sin(u * PI) * (0.55 + 0.45 * u)        # uca doğru genişler, uçta kapanır
		var spike := 1.0 if k % 2 == 1 else 0.5             # dişli kenar
		var o := p + Vector3(0, sgn * (0.06 + 0.2 * u) * (1.0 if k % 2 == 1 else 0.6), -w * prof * spike)
		inner.append(p)
		outer.append(o)
	for k in steps:
		var a: Vector3 = inner[k]
		var b: Vector3 = inner[k + 1]
		var c: Vector3 = outer[k + 1]
		var d: Vector3 = outer[k]
		for tri in [[a, b, c], [a, c, d]]:
			for v in tri:
				var vv: Vector3 = v
				st.set_color(deep if (vv == a or vv == b) else hot)
				st.add_vertex(vv)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = zm
	root.add_child(mi)
	# bronz kaburgalar (dişlere giden kemikler) ve kenar çerçevesi
	for k in range(1, steps + 1, 2):
		_seg(root, inner[k], outer[k], 0.014, 0.006, bronze)
	for k in steps:
		_seg(root, outer[k], outer[k + 1], 0.009, 0.009, bronze)


## Sırttaki ok kılıfı.
static func quiver(r: int) -> Node3D:
	var lk: Array = LOOK[clampi(r, 0, 4)]
	var root := Node3D.new()
	_seg(root, Vector3(0, -0.35, 0), Vector3(0, 0.35, 0), 0.13, 0.15, _mat(Color("#6b4423")))
	_seg(root, Vector3(0, 0.3, 0), Vector3(0, 0.36, 0), 0.16, 0.16, _mat(lk[2], float(lk[3]) * 0.5))
	for k in 5:
		var x := -0.07 + (k % 3) * 0.07
		var z := -0.04 + (k / 3) * 0.08
		_seg(root, Vector3(x, 0.3, z), Vector3(x, 0.6, z), 0.012, 0.012, _mat(Color("#c9a66b")))
		var fe := _seg(root, Vector3(x, 0.52, z), Vector3(x, 0.66, z), 0.035, 0.0, _mat(Color("#f4f4f4") if k % 2 == 0 else lk[2]))
		fe.scale = Vector3(1, 1, 0.3)
	return root


## Uçan ok: ucu -Z yönüne bakar (look_at ile hedefe çevrilir).
static func arrow(col: Color, k := 1.0) -> Node3D:
	var root := Node3D.new()
	var L := 0.9 * k
	_seg(root, Vector3(0, 0, L * 0.5), Vector3(0, 0, -L * 0.5), 0.02 * k, 0.02 * k, _mat(Color("#c9a66b")))
	_seg(root, Vector3(0, 0, -L * 0.5), Vector3(0, 0, -L * 0.5 - 0.16 * k), 0.05 * k, 0.0, _mat(col, 1.2))
	var fm := _mat(col.lerp(Color.WHITE, 0.4), 0.6)
	for sz in [Vector3(0.13 * k, 0.006, 0.2 * k), Vector3(0.006, 0.13 * k, 0.2 * k)]:
		var bm := BoxMesh.new()
		bm.size = sz
		var fe := MeshInstance3D.new()
		fe.mesh = bm
		fe.material_override = fm
		fe.position = Vector3(0, 0, L * 0.5 - 0.12 * k)
		root.add_child(fe)
	return root
