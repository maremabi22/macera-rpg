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
	[Color("#f4efe4"), Color("#7a4a22"), Color("#ffc94a"), 2.0],   # Efsanevi: Kartal Kanadı (beyaz-altın)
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
		glow = minf(glow, 1.3)   # beyaz yay fazla parlarsa bembeyaz görünür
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


## Kartal kanatları ve başı: her kolda dışa açılan tüy sırası, sapın önünde altın gözlü kartal başı.
static func _eagle(root: Node3D, L: float, glow: float) -> void:
	var white := _mat(Color("#fbf8f0"))
	var cream := _mat(Color("#e9dcc0"))
	var gold := _mat(Color("#ffc94a"), glow * 0.6)
	for sgn in [-1.0, 1.0]:
		var n := 8
		for k in n:
			var t: float = sgn * (0.2 + 0.1 * k)
			var p := _curve(t, L)
			var ln := 0.3 - 0.022 * k
			var dir := Vector3(0, sgn * (0.55 + 0.12 * k), -1.0).normalized()
			var m: StandardMaterial3D = white if k % 2 == 0 else cream
			var f := _seg(root, p, p + dir * ln, 0.075, 0.03, m)
			f.scale = Vector3(0.35, 1, 1.0)   # yassı, yaya dik değil yan yana dizilen tüy
			var tip := _seg(root, p + dir * ln * 0.8, p + dir * ln * 1.05, 0.032, 0.0, gold)
			tip.scale = Vector3(0.35, 1, 1.0)
	# kartal başı
	var hz := -0.2 * L - 0.1
	var head := _ball(root, Vector3(0, 0.04, hz), 0.085, white)
	head.scale = Vector3(0.9, 1.0, 1.15)
	var beak := _seg(root, Vector3(0, 0.03, hz - 0.07), Vector3(0, -0.02, hz - 0.17), 0.035, 0.0, _mat(Color("#e8a21a")))
	beak.scale = Vector3(0.8, 1, 1)
	for sx in [-1.0, 1.0]:   # parlayan altın gözler
		_ball(root, Vector3(sx * 0.055, 0.07, hz - 0.04), 0.022, _mat(Color("#ffb020"), glow * 1.4))
	# boyun tüyleri sapın üstüne iner
	for k in 3:
		var nk := _seg(root, Vector3(0, 0.0 - k * 0.05, hz + 0.02), Vector3(0, -0.08 - k * 0.05, hz + 0.06), 0.04, 0.01, cream if k % 2 else white)
		nk.scale = Vector3(1.6, 1, 0.5)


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
