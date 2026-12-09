extends RefCounted
class_name IconModels
## Çantadaki eşya simgeleri için ayrıntılı 3D modeller (koddan çizilir).
## Her nadirlik kendi renk takımını kullanır; nadirlik arttıkça süs, taş ve parlama eklenir.

# nadirlik → [ana metal/kumaş, ikinci renk (kumaş/deri), süs (kenar), taş, parlama]
const PAL := [
	[Color("#8c9199"), Color("#6b4a2b"), Color("#5c534a"), Color("#a9bccd"), 0.0],   # Sıradan: demir, deri
	[Color("#aeb8c2"), Color("#3f8a4f"), Color("#d2d7dc"), Color("#4cd06b"), 0.0],   # Sağlam: çelik, yeşil
	[Color("#7aa6e6"), Color("#2c5cb4"), Color("#eef3fa"), Color("#5ab0ff"), 0.35],  # Nadir: mavi çelik, gümüş
	[Color("#7b55b5"), Color("#4f2a94"), Color("#f0c862"), Color("#c977ff"), 0.6],   # Destansı: mor, altın
	[Color("#f2cf6e"), Color("#b3162e"), Color("#fff3c8"), Color("#ff2f55"), 1.0],   # Efsanevi: altın, kızıl
]


static func _m(c: Color, metal := 0.0, rough := 0.55, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal * 0.45      # ortamda yansıyacak gökyüzü yok: tam metal kararır
	m.roughness = maxf(rough, 0.32)
	m.metallic_specular = 0.7
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


static func _add(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


static func _sph(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 24
	s.rings = 12
	return s


static func _half(r: float) -> SphereMesh:
	var s := _sph(r)
	s.is_hemisphere = true
	s.height = r
	return s


static func _cyl(top: float, bot: float, h: float, seg := 24) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bot
	c.height = h
	c.radial_segments = seg
	return c


static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


static func _tor(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 32
	t.ring_segments = 12
	return t


## Kesme taş: iki piramit üst üste (elmas gibi).
static func _gem(parent: Node3D, pos: Vector3, sz: float, col: Color, glow: float, rot := Vector3.ZERO) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation = rot
	parent.add_child(g)
	var mat := _m(col, 0.2, 0.08, 0.35 + glow)
	var top := _cyl(0.0, sz, sz * 0.7, 8)
	_add(top, mat, Vector3(0, sz * 0.35, 0), g)
	var bot := _cyl(sz, 0.0, sz * 1.1, 8)
	_add(bot, mat, Vector3(0, -sz * 0.55, 0), g)
	_add(_sph(sz * 0.18), _m(Color.WHITE, 0.0, 0.0, 1.5), Vector3(-sz * 0.3, sz * 0.4, sz * 0.4), g)   # ışıltı


## Küçük parlak noktalar (destansı ve efsanevide büyülü ışıltı).
static func _sparks(parent: Node3D, col: Color, n: int, rad: float) -> void:
	for k in n:
		var a := TAU * k / n + 0.4
		var p := Vector3(cos(a) * rad, sin(a * 1.7) * rad * 0.6, sin(a) * rad * 0.4 + 0.3)
		_add(_sph(0.045 + 0.02 * (k % 2)), _m(col.lerp(Color.WHITE, 0.5), 0.0, 0.0, 2.0), p, parent)


# ---------------- Kask ----------------
static func helmet(cls: String, r: int) -> Node3D:
	match cls:
		"buyucu", "destek":
			return _wizard_hat(r, cls == "destek")
		"suikastci", "okcu":
			return _hood(r)
		_:
			return _knight_helm(r)


static func _knight_helm(r: int) -> Node3D:
	var p: Array = PAL[r]
	var g := Node3D.new()
	var metal := _m(p[0], 0.85, 0.3)
	var trim := _m(p[2], 0.9, 0.25, float(p[4]) * 0.3)
	var dark := _m(Color("#14161c"), 0.2, 0.8)
	_add(_sph(0.55), metal, Vector3(0, 0.1, 0), g, Vector3.ZERO, Vector3(1, 1.05, 1.05))           # kubbe
	_add(_cyl(0.56, 0.6, 0.35), metal, Vector3(0, -0.28, 0), g)                                    # boyun koruması
	_add(_tor(0.53, 0.6), trim, Vector3(0, -0.12, 0), g)                                            # alın bandı
	_add(_tor(0.5, 0.58), trim, Vector3(0, 0.12, 0), g, Vector3(0, 0, PI / 2), Vector3(1, 1.05, 1.12))   # tepe sırtı
	_add(_box(Vector3(0.62, 0.08, 0.2)), dark, Vector3(0, 0.0, 0.5), g)                             # göz yarığı
	_add(_box(Vector3(0.08, 0.36, 0.14)), trim, Vector3(0, -0.2, 0.56), g)                          # burun koruması
	for i in 3:   # nefes delikleri
		_add(_box(Vector3(0.04, 0.12, 0.1)), dark, Vector3(-0.18 + i * 0.18, -0.32, 0.5), g)
	if r >= 2:   # yanak plakaları
		for sx in [-1.0, 1.0]:
			_add(_box(Vector3(0.1, 0.42, 0.36)), metal, Vector3(sx * 0.5, -0.25, 0.28), g, Vector3(0, sx * 0.4, 0))
			_add(_sph(0.05), trim, Vector3(sx * 0.55, -0.1, 0.3), g)
	if r >= 3:   # tüy sorguç
		var cloth := _m(p[1], 0.0, 0.7)
		for k in 6:
			_add(_sph(0.13 - k * 0.012), cloth, Vector3(0, 0.72 + k * 0.05, -0.08 - k * 0.13), g, Vector3.ZERO, Vector3(0.7, 1, 1.3))
		_gem(g, Vector3(0, 0.22, 0.6), 0.1, p[3], float(p[4]), Vector3(PI / 2, 0, 0))
	if r >= 4:   # altın kanatlar
		for sx in [-1.0, 1.0]:
			for k in 4:
				var f := _add(_cyl(0.0, 0.07, 0.5 - k * 0.06, 6), _m(p[2], 0.9, 0.2, 0.5), Vector3(sx * (0.6 + k * 0.05), 0.2 + k * 0.12, -0.1 - k * 0.04), g,
					Vector3(0, 0, -sx * (0.9 - k * 0.15)), Vector3(1, 1, 0.4))
				f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.rotation = Vector3(0.12, 0.55, 0)
	return g


static func _wizard_hat(r: int, holy: bool) -> Node3D:
	var p: Array = PAL[r]
	var g := Node3D.new()
	var cloth := _m(p[1] if not holy else p[1].lerp(Color.WHITE, 0.35), 0.0, 0.75)
	var trim := _m(p[2], 0.8, 0.3, float(p[4]) * 0.3)
	_add(_cyl(0.95, 0.98, 0.08, 32), cloth, Vector3(0, -0.4, 0), g, Vector3(0.08, 0, 0))            # siper
	_add(_tor(0.9, 0.98), trim, Vector3(0, -0.4, 0), g, Vector3(0.08, 0, 0))
	_add(_cyl(0.32, 0.55, 0.55), cloth, Vector3(0, -0.1, 0), g)                                     # gövde
	_add(_cyl(0.12, 0.32, 0.5), cloth, Vector3(0.05, 0.4, -0.03), g, Vector3(-0.1, 0, -0.15))       # orta
	_add(_cyl(0.0, 0.12, 0.45), cloth, Vector3(0.18, 0.78, -0.12), g, Vector3(-0.4, 0, -0.7))       # bükük uç
	_add(_tor(0.5, 0.57), trim, Vector3(0, -0.28, 0), g, Vector3.ZERO, Vector3(1, 1.6, 1))          # kuşak
	_add(_cyl(0.52, 0.55, 0.12), _m(p[0], 0.6, 0.4), Vector3(0, -0.28, 0), g)
	if r >= 1:
		_add(_sph(0.06), trim, Vector3(0.36, 0.98, -0.28), g)                                          # uç püskülü
	if r >= 2:
		_gem(g, Vector3(0, -0.26, 0.56), 0.11, p[3], float(p[4]), Vector3(PI / 2, 0, 0))
	if r >= 3:
		_sparks(g, p[3], 6, 0.9)
	if r >= 4:   # hilal ay
		var moon := _add(_tor(0.14, 0.2), _m(p[2], 0.9, 0.2, 1.0), Vector3(-0.22, 0.32, 0.3), g, Vector3(PI / 2, 0, 0.6))
		moon.scale = Vector3(1, 1, 1)
	g.rotation = Vector3(0.2, 0.4, 0)
	return g


static func _hood(r: int) -> Node3D:
	var p: Array = PAL[r]
	var g := Node3D.new()
	var cloth := _m(p[1].darkened(0.25), 0.0, 0.8)
	var trim := _m(p[2], 0.7, 0.3, float(p[4]) * 0.3)
	_add(_sph(0.6), cloth, Vector3(0, 0.05, 0), g, Vector3.ZERO, Vector3(1, 1.15, 1.05))            # başlık
	_add(_cyl(0.0, 0.28, 0.55), cloth, Vector3(0, 0.35, -0.55), g, Vector3(-1.1, 0, 0))             # arka sivri uç
	_add(_sph(0.44), _m(Color("#07080b"), 0.0, 1.0), Vector3(0, -0.02, 0.32), g, Vector3.ZERO, Vector3(0.9, 1.05, 0.8))   # gölgeli yüz
	_add(_tor(0.43, 0.5), trim, Vector3(0, 0.0, 0.46), g, Vector3(PI / 2, 0, 0), Vector3(0.92, 1, 1.12))  # yüz kenarı
	_add(_box(Vector3(0.85, 0.32, 0.4)), cloth, Vector3(0, -0.45, 0.25), g, Vector3(-0.2, 0, 0))    # yüz maskesi
	_add(_cyl(0.62, 0.8, 0.35), cloth, Vector3(0, -0.6, -0.05), g)                                  # omuz yakası
	# gözler: gölgede parlar
	var eye := _m(p[3] if r >= 2 else Color("#ffe9b0"), 0.0, 0.0, 1.2 + float(p[4]))
	for sx in [-1.0, 1.0]:
		_add(_sph(0.055), eye, Vector3(sx * 0.15, 0.04, 0.55), g, Vector3.ZERO, Vector3(1.4, 0.7, 0.5))
	if r >= 2:
		_add(_tor(0.62, 0.68), trim, Vector3(0, -0.45, -0.05), g)
	if r >= 3:
		_gem(g, Vector3(0, -0.5, 0.55), 0.1, p[3], float(p[4]), Vector3(PI / 2, 0, 0))
	if r >= 4:
		_sparks(g, p[3], 5, 0.85)
	g.rotation = Vector3(0.1, 0.55, 0)
	return g


# ---------------- Zırh ----------------
static func armor(cls: String, r: int) -> Node3D:
	match cls:
		"buyucu", "destek":
			return _robe(r, cls == "destek")
		"suikastci", "okcu":
			return _vest(r)
		_:
			return _plate(r)


static func _plate(r: int) -> Node3D:
	var p: Array = PAL[r]
	var g := Node3D.new()
	var metal := _m(p[0], 0.85, 0.3)
	var trim := _m(p[2], 0.9, 0.25, float(p[4]) * 0.3)
	var leather := _m(Color("#4a3220"), 0.0, 0.8)
	_add(_cyl(0.6, 0.48, 1.05), metal, Vector3(0, 0, 0), g, Vector3.ZERO, Vector3(1, 1, 0.62))     # göğüs
	_add(_box(Vector3(0.09, 1.0, 0.12)), trim, Vector3(0, 0.02, 0.33), g, Vector3(0.12, 0, 0))     # orta sırt çizgisi
	for k in 3:   # karın plakaları
		_add(_cyl(0.47 - k * 0.02, 0.45 - k * 0.02, 0.14), metal, Vector3(0, -0.55 - k * 0.13, 0), g, Vector3.ZERO, Vector3(1, 1, 0.64))
		_add(_tor(0.44 - k * 0.02, 0.47 - k * 0.02), trim, Vector3(0, -0.49 - k * 0.13, 0), g, Vector3.ZERO, Vector3(1, 1, 0.66))
	_add(_tor(0.4, 0.48), leather, Vector3(0, -0.92, 0), g, Vector3.ZERO, Vector3(1, 1.6, 0.66))  # kemer
	_add(_box(Vector3(0.2, 0.16, 0.08)), trim, Vector3(0, -0.92, 0.31), g)                          # toka
	_add(_tor(0.24, 0.32), trim, Vector3(0, 0.55, 0), g, Vector3.ZERO, Vector3(1, 1, 0.8))          # yaka
	for sx in [-1.0, 1.0]:   # omuzluklar
		_add(_half(0.36), metal, Vector3(sx * 0.66, 0.42, 0), g, Vector3(0, 0, -sx * 0.5))
		_add(_tor(0.3, 0.36), trim, Vector3(sx * 0.62, 0.36, 0), g, Vector3(0, 0, -sx * 0.5))
		if r >= 1:
			_add(_half(0.28), metal, Vector3(sx * 0.74, 0.28, 0), g, Vector3(0, 0, -sx * 0.8))
		if r >= 4:   # altın dikenler
			for k in 3:
				_add(_cyl(0.0, 0.06, 0.32, 6), _m(p[2], 0.9, 0.2, 0.6), Vector3(sx * (0.62 + k * 0.08), 0.68 - k * 0.04, -0.15 + k * 0.15), g, Vector3(0, 0, -sx * 0.5))
	if r >= 2:   # göğüs süsü
		for sx in [-1.0, 1.0]:
			_add(_box(Vector3(0.36, 0.06, 0.06)), trim, Vector3(sx * 0.22, 0.18, 0.34), g, Vector3(0, 0, sx * 0.5))
	if r >= 3:
		_gem(g, Vector3(0, 0.15, 0.4), 0.13, p[3], float(p[4]), Vector3(PI / 2, 0, 0))
		var cape := _m(p[1], 0.0, 0.8)   # arkadaki pelerin
		_add(_box(Vector3(1.1, 1.5, 0.06)), cape, Vector3(0, -0.25, -0.36), g, Vector3(-0.08, 0, 0))
	g.rotation = Vector3(0.1, 0.45, 0)
	return g


static func _robe(r: int, holy: bool) -> Node3D:
	var p: Array = PAL[r]
	var g := Node3D.new()
	var cloth := _m(p[1] if not holy else p[1].lerp(Color.WHITE, 0.4), 0.0, 0.75)
	var inner := _m(p[0].darkened(0.2), 0.0, 0.7)
	var trim := _m(p[2], 0.8, 0.3, float(p[4]) * 0.3)
	_add(_cyl(0.42, 0.78, 1.6, 28), cloth, Vector3(0, -0.2, 0), g, Vector3.ZERO, Vector3(1, 1, 0.7))   # cübbe
	_add(_box(Vector3(0.22, 1.5, 0.05)), inner, Vector3(0, -0.25, 0.42), g, Vector3(0.14, 0, 0))     # ön açıklık
	for sx in [-1.0, 1.0]:
		_add(_box(Vector3(0.06, 1.5, 0.06)), trim, Vector3(sx * 0.13, -0.25, 0.44), g, Vector3(0.14, 0, 0))
	_add(_tor(0.68, 0.79), trim, Vector3(0, -0.98, 0), g, Vector3.ZERO, Vector3(1, 1, 0.72))         # etek kenarı
	_add(_tor(0.4, 0.5), trim, Vector3(0, -0.15, 0), g, Vector3.ZERO, Vector3(1, 1.5, 0.75))         # kuşak
	_add(_cyl(0.5, 0.32, 0.35), cloth, Vector3(0, 0.62, -0.05), g, Vector3.ZERO, Vector3(1, 1, 0.8)) # yüksek yaka
	_add(_tor(0.44, 0.52), trim, Vector3(0, 0.78, -0.05), g, Vector3.ZERO, Vector3(1, 1, 0.8))
	for sx in [-1.0, 1.0]:   # kollar
		_add(_cyl(0.2, 0.34, 0.9), cloth, Vector3(sx * 0.62, 0.0, 0), g, Vector3(0, 0, sx * 0.35))
		_add(_tor(0.3, 0.36), trim, Vector3(sx * 0.77, -0.4, 0), g, Vector3(0, 0, sx * 0.35))
	if r >= 2:   # rün işaretleri
		for k in 3:
			_add(_box(Vector3(0.1, 0.1, 0.02)), _m(p[3], 0.0, 0.2, 0.6 + float(p[4])), Vector3(-0.3 + k * 0.3, -0.7, 0.5), g, Vector3(0, 0, PI / 4))
	if r >= 3:
		_gem(g, Vector3(0, 0.45, 0.38), 0.12, p[3], float(p[4]), Vector3(PI / 2, 0, 0))
	if r >= 4:
		for sx in [-1.0, 1.0]:   # omuz pelerini
			_add(_half(0.32), _m(p[0], 0.85, 0.25), Vector3(sx * 0.5, 0.48, 0), g, Vector3(0, 0, -sx * 0.6))
		_sparks(g, p[3], 6, 1.0)
	g.rotation = Vector3(0.1, 0.45, 0)
	return g


static func _vest(r: int) -> Node3D:
	var p: Array = PAL[r]
	var g := Node3D.new()
	var leather := _m(p[1].darkened(0.35), 0.0, 0.7)
	var dark := _m(Color("#2a2420"), 0.0, 0.8)
	var trim := _m(p[2], 0.8, 0.3, float(p[4]) * 0.3)
	_add(_cyl(0.55, 0.47, 1.2), leather, Vector3(0, 0, 0), g, Vector3.ZERO, Vector3(1, 1, 0.62))    # yelek
	for sx in [-1.0, 1.0]:   # çapraz kayışlar
		_add(_box(Vector3(0.1, 1.35, 0.05)), dark, Vector3(0, 0.0, 0.33), g, Vector3(0.05, 0, sx * 0.62))
		_add(_box(Vector3(0.11, 0.11, 0.06)), trim, Vector3(sx * 0.18, 0.2, 0.36), g)               # tokalar
	_add(_tor(0.45, 0.5), dark, Vector3(0, -0.55, 0), g, Vector3.ZERO, Vector3(1, 1.5, 0.64))        # kemer
	for k in 3:   # kemerdeki keseler
		_add(_box(Vector3(0.16, 0.2, 0.1)), leather, Vector3(-0.3 + k * 0.3, -0.62, 0.32), g)
	_add(_cyl(0.42, 0.62, 0.38), _m(p[1].darkened(0.1), 0.0, 0.8), Vector3(0, 0.62, -0.05), g, Vector3.ZERO, Vector3(1, 1, 0.8))   # kapüşon yakası
	# sol omuzluk
	_add(_half(0.3), _m(p[0], 0.7, 0.35), Vector3(-0.6, 0.42, 0), g, Vector3(0, 0, 0.55))
	if r >= 1:
		_add(_tor(0.26, 0.31), trim, Vector3(-0.57, 0.37, 0), g, Vector3(0, 0, 0.55))
	if r >= 2:   # sırtta bıçaklar / oklar
		for k in 3:
			_add(_cyl(0.02, 0.02, 1.1), _m(Color("#c9a66b")), Vector3(0.25 + k * 0.1, 0.55, -0.35), g, Vector3(0.2, 0, -0.5))
			_add(_cyl(0.0, 0.06, 0.18, 4), _m(p[3], 0.0, 0.3, 0.3 + float(p[4])), Vector3(0.55 + k * 0.1, 1.0, -0.45), g, Vector3(0.2, 0, -0.5))
	if r >= 3:
		_gem(g, Vector3(0, 0.05, 0.38), 0.11, p[3], float(p[4]), Vector3(PI / 2, 0, 0))
	if r >= 4:
		_sparks(g, p[3], 5, 0.95)
	g.rotation = Vector3(0.1, 0.5, 0)
	return g


# ---------------- Eldiven ----------------
static func glove(r: int) -> Node3D:
	var p: Array = PAL[r]
	var g := Node3D.new()
	var leather := _m(PAL[r][1].darkened(0.3) if r < 4 else Color("#5a1a22"), 0.0, 0.7)
	var metal := _m(p[0], 0.85, 0.3)
	var trim := _m(p[2], 0.9, 0.25, float(p[4]) * 0.3)
	_add(_cyl(0.42, 0.34, 0.6), metal, Vector3(0, -0.6, 0), g, Vector3.ZERO, Vector3(1, 1, 0.75))   # bilek manşeti
	_add(_tor(0.37, 0.44), trim, Vector3(0, -0.32, 0), g, Vector3.ZERO, Vector3(1, 1, 0.78))
	_add(_tor(0.4, 0.46), trim, Vector3(0, -0.88, 0), g, Vector3.ZERO, Vector3(1, 1, 0.78))
	_add(_box(Vector3(0.66, 0.58, 0.3)), leather, Vector3(0, 0.0, 0), g)                             # avuç
	_add(_box(Vector3(0.62, 0.42, 0.08)), metal, Vector3(0, 0.02, 0.17), g)                          # el üstü plakası
	for i in 4:   # parmaklar: iki boğum
		var x := -0.24 + i * 0.16
		var ln := 0.24 if i in [1, 2] else 0.2
		_add(_cyl(0.06, 0.065, ln), leather, Vector3(x, 0.42, 0.0), g)
		_add(_cyl(0.05, 0.06, ln * 0.85), metal, Vector3(x, 0.42 + ln, 0.02), g, Vector3(0.15, 0, 0))
		_add(_sph(0.07), trim, Vector3(x, 0.3, 0.12), g)                                             # boğum perçini
		if r >= 4:   # pençe
			_add(_cyl(0.0, 0.04, 0.16, 6), _m(p[2], 0.9, 0.2, 0.6), Vector3(x, 0.42 + ln * 1.9, 0.06), g, Vector3(0.3, 0, 0))
	_add(_cyl(0.065, 0.07, 0.3), leather, Vector3(0.4, 0.08, 0.04), g, Vector3(0, 0, -0.8))          # başparmak
	if r >= 2:
		for sx in [-1.0, 1.0]:
			_add(_cyl(0.0, 0.06, 0.18, 6), trim, Vector3(sx * 0.2, -0.6, 0.3), g, Vector3(PI / 2, 0, 0))   # manşet çivisi
	if r >= 3:
		_gem(g, Vector3(0, 0.02, 0.24), 0.12, p[3], float(p[4]), Vector3(PI / 2, 0, 0))
	g.rotation = Vector3(0.15, 0.45, -0.2)
	return g


# ---------------- Çizme ----------------
static func boot(r: int) -> Node3D:
	var p: Array = PAL[r]
	var g := Node3D.new()
	var leather := _m(Color("#6b4423").lerp(p[1], 0.35 if r > 0 else 0.0), 0.0, 0.65)
	var metal := _m(p[0], 0.85, 0.3)
	var trim := _m(p[2], 0.9, 0.25, float(p[4]) * 0.3)
	var sole := _m(Color("#2a1e16"), 0.0, 0.9)
	_add(_cyl(0.3, 0.27, 0.95), leather, Vector3(0, 0.55, 0), g)                                     # konç
	_add(_cyl(0.4, 0.31, 0.25), leather, Vector3(0, 1.1, 0), g)                                      # kıvrık ağız
	_add(_tor(0.36, 0.42), trim, Vector3(0, 1.22, 0), g)
	_add(_box(Vector3(0.52, 0.34, 0.75)), leather, Vector3(0, 0.12, 0.22), g)                        # ayak
	_add(_sph(0.27), leather, Vector3(0, 0.12, 0.6), g, Vector3.ZERO, Vector3(0.98, 0.65, 0.9))     # burun
	_add(_box(Vector3(0.56, 0.1, 1.08)), sole, Vector3(0, -0.07, 0.3), g)                            # taban
	_add(_box(Vector3(0.5, 0.18, 0.2)), sole, Vector3(0, 0.0, -0.08), g)                             # topuk
	for k in 3:   # bağcık kayışları
		_add(_tor(0.27, 0.31), _m(Color("#2a2420")), Vector3(0, 0.35 + k * 0.22, 0), g, Vector3.ZERO, Vector3(1, 0.6, 1))
		_add(_box(Vector3(0.09, 0.07, 0.05)), trim, Vector3(0, 0.35 + k * 0.22, 0.29), g)
	if r >= 2:   # dizlik / kaval plakası
		_add(_box(Vector3(0.36, 0.6, 0.08)), metal, Vector3(0, 0.72, 0.29), g, Vector3(-0.05, 0, 0))
		_add(_sph(0.08), trim, Vector3(0, 0.98, 0.33), g)
	if r >= 3:
		_gem(g, Vector3(0, 0.7, 0.36), 0.09, p[3], float(p[4]), Vector3(PI / 2, 0, 0))
	if r >= 4:   # topukta küçük kanatlar
		for sx in [-1.0, 1.0]:
			for k in 3:
				_add(_cyl(0.0, 0.07, 0.42 - k * 0.08, 6), _m(Color("#fff6e0"), 0.3, 0.3, 0.6), Vector3(sx * 0.32, 0.5 + k * 0.1, -0.2 - k * 0.06), g,
					Vector3(-0.9 + k * 0.2, 0, -sx * 0.4), Vector3(1, 1, 0.4))
	g.rotation = Vector3(0.12, -0.75, 0)
	return g


# ---------------- Kolye ----------------
static func necklace(r: int) -> Node3D:
	var p: Array = PAL[r]
	var g := Node3D.new()
	var chain := _m(Color("#ffd36a") if r >= 2 else Color("#c4c8d0"), 0.9, 0.2)
	var n := 18
	for k in n:   # zincir halkaları
		var a := PI * 0.12 + (PI * 1.76) * k / (n - 1)
		var pos := Vector3(sin(a) * 0.72, cos(a) * 0.82 + 0.1, 0)
		_add(_tor(0.05, 0.095), chain, pos, g, Vector3(0, PI / 2 * (k % 2), -a))
	var pc := Vector3(0, -0.85, 0.05)
	_add(_tor(0.2, 0.27), chain, pc, g, Vector3(PI / 2, 0, 0))                                        # taş yuvası
	if r >= 3:   # yan yapraklar
		for sx in [-1.0, 1.0]:
			_add(_cyl(0.0, 0.1, 0.36, 6), chain, pc + Vector3(sx * 0.3, 0.05, 0), g, Vector3(0, 0, sx * 1.9), Vector3(1, 1, 0.4))
	_gem(g, pc, 0.2 if r >= 2 else 0.15, p[3], float(p[4]), Vector3(PI / 2, 0, 0))
	_add(_cyl(0.0, 0.06, 0.12, 6), chain, pc + Vector3(0, -0.3, 0), g, Vector3(PI, 0, 0))             # alt sivri
	if r >= 4:   # kanatlı madalyon
		for sx in [-1.0, 1.0]:
			for k in 3:
				_add(_cyl(0.0, 0.06, 0.34 - k * 0.07, 6), _m(Color("#fff3c8"), 0.8, 0.2, 0.7), pc + Vector3(sx * (0.32 + k * 0.08), 0.12 + k * 0.08, 0), g,
					Vector3(0, 0, -sx * (1.0 + k * 0.25)), Vector3(1, 1, 0.35))
		_sparks(g, p[3], 5, 0.8)
	g.rotation = Vector3(0.25, 0.2, 0)
	return g


# ---------------- Yüzük ----------------
static func ring(r: int) -> Node3D:
	var p: Array = PAL[r]
	var g := Node3D.new()
	var band := _m(Color("#ffd36a") if r >= 2 else Color("#cfd3da"), 0.95, 0.18)
	_add(_tor(0.5, 0.68), band, Vector3.ZERO, g, Vector3(PI / 2, 0, 0))
	_add(_tor(0.62, 0.66), _m(p[2], 0.9, 0.2, float(p[4]) * 0.3), Vector3(0, 0, 0.07), g, Vector3(PI / 2, 0, 0))   # iç çizgi
	var top := Vector3(0, 0.74, 0)
	_add(_cyl(0.2, 0.14, 0.14), band, top + Vector3(0, -0.04, 0), g)                                # taş yatağı
	for k in 4:   # tırnaklar
		var a := TAU * k / 4 + PI / 4
		_add(_cyl(0.02, 0.03, 0.2, 6), band, top + Vector3(cos(a) * 0.18, 0.1, sin(a) * 0.18), g, Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4))
	_gem(g, top + Vector3(0, 0.12, 0), 0.2 if r >= 2 else 0.15, p[3], float(p[4]))
	if r >= 3:   # yan taşlar
		for sx in [-1.0, 1.0]:
			_gem(g, Vector3(sx * 0.35, 0.6, 0), 0.08, p[3].lerp(Color.WHITE, 0.3), float(p[4]), Vector3(0, 0, -sx * 0.5))
	if r >= 4:
		_sparks(g, p[3], 5, 0.85)
	g.rotation = Vector3(0.45, 0.5, 0.1)
	return g
