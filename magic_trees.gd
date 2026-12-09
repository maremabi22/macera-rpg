extends RefCounted
class_name MagicTrees
## Masalsı ağaçlar: kodla oluşturulan modeller (gövde + pamuk gibi yaprak kümeleri + parlayan parçalar).
## Renkler köşelere yazılır; alfa kanalı "bu parça parlasın mı" bilgisidir (magic_tree.gdshader).
##   Çayır:  mt_mese (yeşil), mt_sakura (pembe çiçekli), mt_altin (altın yapraklı), mt_fener (parlayan meyveli), mt_spiral
##   Orman:  mt_ruh_mor, mt_ruh_mavi (ışıltılı yaprak + parlayan sarmaşık), mt_mantar (dev ışıklı mantar), mt_spiral_koyu

const SHADER := preload("res://magic_tree.gdshader")
static var _cache := {}
static var _noise: FastNoiseLite
static var G := 0.0          # şu an eklenen parçanın parlaması (0 = parlamaz)


static func mesh(kind: String) -> ArrayMesh:
	if not _cache.has(kind):
		_cache[kind] = _build(kind)
	return _cache[kind]


static func material(fade_list: Array, sway: float) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = SHADER
	sm.set_shader_parameter("sway", sway)
	sm.set_shader_parameter("hero_pos", Vector3(0, -100, 0))
	sm.set_shader_parameter("cam_pos", Vector3(0, -100, 1))
	fade_list.append(sm)
	return sm


## Gövdenin kalınlığı (engel yarıçapı için, metre).
static func trunk_r(kind: String) -> float:
	return 0.75 if kind == "mt_mantar" else 0.45


static func _build(kind: String) -> ArrayMesh:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.frequency = 0.9
		_noise.seed = 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind)
	match kind:
		"mt_mese":
			_round_tree(st, rng, Color("#2f6a2a"), Color("#9ad870"), Color("#5a3d2a"))
		"mt_sakura":
			_round_tree(st, rng, Color("#c0607e"), Color("#ffd0e2"), Color("#4a3030"))
		"mt_altin":
			_round_tree(st, rng, Color("#b8701c"), Color("#ffe08a"), Color("#4f3828"))
		"mt_fener":
			var top := _round_tree(st, rng, Color("#2a6a52"), Color("#8fe0b0"), Color("#4a3a2e"))
			for i in 7:
				var a := i * TAU / 7.0 + rng.randf() * 0.4
				var p: Vector3 = top + Vector3(sin(a) * rng.randf_range(1.3, 1.8), -rng.randf_range(0.9, 1.4), cos(a) * rng.randf_range(1.3, 1.8))
				_cyl(st, p + Vector3(0, 0.5, 0), p + Vector3(0, 0.12, 0), 0.02, 0.02, Color("#3a2a1e"), Color("#3a2a1e"))
				G = 1.0
				_blob(st, p, 0.16, Vector3(1, 1.2, 1), Color("#ffb040"), Color("#fff0a0"), 0.0)
				G = 0.0
		"mt_spiral":
			_spiral(st, rng, Color("#1f5a5a"), Color("#7fe0c8"), Color("#ffe9a0"))
		"mt_spiral_koyu":
			_spiral(st, rng, Color("#16243f"), Color("#4f74b8"), Color("#9fe8ff"))
		"mt_ruh_mor":
			_spirit_tree(st, rng, Color("#2a1f52"), Color("#7a62d8"), Color("#9fe8ff"), Color("#b98bff"))
		"mt_ruh_mavi":
			_spirit_tree(st, rng, Color("#12304a"), Color("#3fa0c8"), Color("#d0a0ff"), Color("#6fe8ff"))
		"mt_mantar":
			_mushroom_tree(st, rng)
		"mt_kar_cam":
			_snow_pine(st, rng)
		"mt_buz":
			_ice_tree(st, rng)
	return st.commit()


## Karlı Çam: koyu yeşil katlar, her katın üstünde kar örtüsü.
static func _snow_pine(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var bark := Color("#4a3426")
	_trunk(st, 1.4, 0.28, 0.05, bark.darkened(0.2), bark)
	var y := 1.0
	var dark := Color("#173a2c")
	var green := Color("#2f5e44")
	var snow := Color("#e8f2ff")
	for i in 5:
		var r := 2.0 - i * 0.34
		var h := r * 1.2
		var rot := i * 0.7 + rng.randf()
		_cone(st, Vector3(0, y, 0), r, h, dark, green, 10, rot)
		_cone(st, Vector3(0, y + h * 0.42, 0), r * 0.62, h * 0.6, snow.darkened(0.08), snow, 10, rot + 0.3)
		y += h * 0.55
	_cone(st, Vector3(0, y, 0), 0.35, 0.6, snow, Color.WHITE, 8, 0.0)


## Buz Ağacı: solgun gövde, dallarda parlayan buz kristalleri.
static func _ice_tree(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var bark := Color("#9aa8b8")
	var h := rng.randf_range(3.0, 3.6)
	var top := _trunk(st, h, 0.32, rng.randf_range(0.3, 0.6), bark.darkened(0.25), bark.lightened(0.1))
	var ice := Color("#7fe0ff")
	for i in 5:
		var a := i * TAU / 5.0 + rng.randf() * 0.5
		var from := Vector3(0.3, h * (0.5 + i * 0.08), 0)
		var to := from + Vector3(sin(a) * 1.3, 1.0, cos(a) * 1.3)
		_cyl(st, from, to, 0.09, 0.04, bark.darkened(0.1), bark)
		G = 0.55
		_cone(st, to - Vector3(0, 0.1, 0), 0.22, rng.randf_range(0.7, 1.1), ice.darkened(0.3), ice.lightened(0.4), 6, a)
		G = 0.0
	G = 0.7
	for i in 4:
		var a := i * TAU / 4.0
		_cone(st, top + Vector3(sin(a) * 0.3, -0.2, cos(a) * 0.3), 0.25, rng.randf_range(1.0, 1.6), ice.darkened(0.25), Color("#e8fcff"), 6, a)
	_cone(st, top, 0.3, 1.9, ice.darkened(0.2), Color.WHITE, 6, 0.0)
	G = 0.0


# ---------------- Ağaç biçimleri ----------------
## Kıvrık gövde + pamuk gibi yaprak kümeleri. Tepe noktasını döndürür.
static func _round_tree(st: SurfaceTool, rng: RandomNumberGenerator, dark: Color, light: Color, bark: Color) -> Vector3:
	var h := rng.randf_range(3.2, 3.8)
	var bend := rng.randf_range(0.3, 0.6)
	var top := _trunk(st, h, 0.4, bend, bark.darkened(0.25), bark)
	# dallar
	for i in 3:
		var a := i * TAU / 3.0 + rng.randf()
		var from := Vector3(bend * 0.6, h * 0.62, 0)
		_cyl(st, from, from + Vector3(sin(a) * 1.1, 0.9, cos(a) * 1.1), 0.1, 0.05, bark.darkened(0.15), bark)
	var c := top + Vector3(0, 0.8, 0)
	_blob(st, c, 1.9, Vector3(1.05, 0.85, 1.05), dark, light, 0.32)
	for i in 7:
		var a := i * TAU / 7.0 + rng.randf() * 0.5
		var d := rng.randf_range(1.4, 1.8)
		_blob(st, c + Vector3(sin(a) * d, rng.randf_range(-0.6, 0.3), cos(a) * d), rng.randf_range(1.05, 1.35), Vector3(1, 0.85, 1), dark, light, 0.3)
	_blob(st, c + Vector3(0.1, 1.25, -0.1), 1.25, Vector3(1, 0.85, 1), dark.lerp(light, 0.3), light.lightened(0.1), 0.25)
	return c


## Yukarı doğru dönerek incelen yaprak katları; tepesinde parlayan yıldız.
static func _spiral(st: SurfaceTool, rng: RandomNumberGenerator, dark: Color, light: Color, star: Color) -> void:
	var bark := Color("#3a2a22")
	_trunk(st, 1.6, 0.26, 0.1, bark.darkened(0.2), bark)
	var y := 1.2
	for i in 5:
		var r := 1.75 - i * 0.3
		var off := Vector3(sin(i * 1.9) * 0.2, 0, cos(i * 1.9) * 0.2)
		_cone(st, Vector3(0, y, 0) + off, r, r * 1.25, dark.lerp(light, i * 0.18), light.lerp(Color.WHITE, i * 0.05), 9, i * 0.6)
		y += r * 0.72
	G = 1.0
	_blob(st, Vector3(0, y + 0.25, 0), 0.22, Vector3.ONE, star, star.lightened(0.3), 0.0)
	G = 0.0


## Ruh Ağacı: kara, bükük gövde; koyu ışıltılı yapraklar, parlayan benekler ve sarkan ışık sarmaşıkları.
static func _spirit_tree(st: SurfaceTool, rng: RandomNumberGenerator, dark: Color, light: Color, speck: Color, vine: Color) -> void:
	var bark := Color("#2a2230")
	var h := rng.randf_range(3.6, 4.2)
	var top := _trunk(st, h, 0.4, rng.randf_range(0.6, 0.9), bark.darkened(0.3), bark.lightened(0.1))
	for i in 3:
		var a := i * TAU / 3.0 + 0.4
		var from := Vector3(0.4, h * 0.55, 0)
		_cyl(st, from, from + Vector3(sin(a) * 1.4, 1.1, cos(a) * 1.4), 0.12, 0.05, bark, bark.lightened(0.1))
	var c := top + Vector3(0, 0.8, 0)
	var blobs: Array = [[c, 1.7]]
	for i in 5:
		var a := i * TAU / 5.0 + rng.randf() * 0.6
		blobs.append([c + Vector3(sin(a) * 1.5, rng.randf_range(-0.6, 0.3), cos(a) * 1.5), rng.randf_range(0.9, 1.2)])
	blobs.append([c + Vector3(0, 1.1, 0), 1.05])
	for b in blobs:
		_blob(st, b[0], b[1], Vector3(1, 0.8, 1), dark, light, 0.35)
	# yaprak üstünde parlayan benekler
	for i in 16:
		var b: Array = blobs[rng.randi() % blobs.size()]
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1), rng.randf_range(-1, 1)).normalized()
		G = 0.7
		_blob(st, b[0] + d * Vector3(1, 0.8, 1) * float(b[1]) * 0.98, 0.09, Vector3.ONE, speck, speck.lightened(0.4), 0.0)
		G = 0.0
	# sarkan sarmaşıklar
	for i in 7:
		var a := i * TAU / 7.0 + rng.randf() * 0.5
		var p: Vector3 = c + Vector3(sin(a) * rng.randf_range(1.2, 2.0), -0.6, cos(a) * rng.randf_range(1.2, 2.0))
		var L := rng.randf_range(1.0, 1.9)
		G = 0.8
		_cyl(st, p, p - Vector3(0, L, 0), 0.035, 0.012, vine.darkened(0.3), vine)
		G = 1.0
		_blob(st, p - Vector3(0, L, 0), 0.07, Vector3.ONE, vine, vine.lightened(0.4), 0.0)
		G = 0.0


## Dev ışıklı mantar ağacı: kıvrık sap, geniş şapka, altı parlayan turkuaz, üstünde benekler.
static func _mushroom_tree(st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var stem := Color("#cfc6dc")
	var top := _trunk(st, 3.0, 0.42, 0.5, stem.darkened(0.25), stem)
	var c := top + Vector3(0, 0.35, 0)
	G = 0.45
	_blob(st, c - Vector3(0, 0.1, 0), 2.1, Vector3(1, 0.22, 1), Color("#2fd0c0"), Color("#9ffff0"), 0.05)
	G = 0.0
	_blob(st, c + Vector3(0, 0.25, 0), 2.3, Vector3(1, 0.45, 1), Color("#3a2468"), Color("#8a5ad8"), 0.12)
	for i in 10:
		var a := i * TAU / 10.0 + rng.randf()
		var r := rng.randf_range(0.6, 1.8)
		var y := sqrt(maxf(0.0, 1.0 - (r / 2.3) * (r / 2.3))) * 2.3 * 0.45
		G = 1.0
		_blob(st, c + Vector3(sin(a) * r, 0.25 + y - 0.03, cos(a) * r), rng.randf_range(0.12, 0.22), Vector3(1, 0.4, 1), Color("#bff8ff"), Color("#ffffff"), 0.0)
		G = 0.0
	# dipte küçük ışıklı mantarlar
	for i in 4:
		var a := i * TAU / 4.0 + rng.randf()
		var p := Vector3(sin(a) * 0.9, 0, cos(a) * 0.9)
		_cyl(st, p, p + Vector3(0, 0.3, 0), 0.05, 0.04, stem, stem)
		G = 0.8
		_blob(st, p + Vector3(0, 0.32, 0), 0.17, Vector3(1, 0.5, 1), Color("#2fd0c0"), Color("#9ffff0"), 0.0)
		G = 0.0


# ---------------- Parça yapıcılar ----------------
## Yukarı doğru incelen, hafif kıvrılan gövde. Tepe noktasını döndürür.
static func _trunk(st: SurfaceTool, h: float, r: float, bend: float, c0: Color, c1: Color) -> Vector3:
	var segs := 6
	var prev: Vector3 = Vector3.ZERO
	var top := Vector3.ZERO
	for i in segs:
		var t0 := float(i) / segs
		var t1 := float(i + 1) / segs
		var p0 := Vector3(bend * sin(t0 * PI * 0.8), h * t0, bend * 0.3 * sin(t0 * PI * 1.6))
		var p1 := Vector3(bend * sin(t1 * PI * 0.8), h * t1, bend * 0.3 * sin(t1 * PI * 1.6))
		# dipte kökler için kalın
		var r0 := r * (1.0 - t0 * 0.55) * (1.45 if i == 0 else 1.0)
		var r1 := r * (1.0 - t1 * 0.55)
		_cyl(st, p0, p1, r0, r1, c0.lerp(c1, t0), c0.lerp(c1, t1))
		top = p1
	return top


## İki nokta arasında kesik koni (yan yüzey). Renk alfası = parlama.
static func _cyl(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, ca: Color, cb: Color, n := 7) -> void:
	var up := (b - a).normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var fwd := side.cross(up)
	for i in n:
		var a0 := i * TAU / n
		var a1 := (i + 1) * TAU / n
		var d0 := side * cos(a0) + fwd * sin(a0)
		var d1 := side * cos(a1) + fwd * sin(a1)
		var v := [a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb]
		var cs := [ca, ca, cb, cb]
		var ns := [d0, d1, d1, d0]
		for k in [0, 2, 1, 0, 3, 2]:
			st.set_color(_c(cs[k]))
			st.set_normal(ns[k])
			st.add_vertex(v[k])


## Koni (çam katı): taban yarıçapı r, yükseklik h; hafif dalgalı kenar.
static func _cone(st: SurfaceTool, base: Vector3, r: float, h: float, c0: Color, c1: Color, n: int, rot: float) -> void:
	var tip := base + Vector3(0, h, 0)
	for i in n:
		var a0 := rot + i * TAU / n
		var a1 := rot + (i + 1) * TAU / n
		var w0 := 1.0 + 0.12 * sin(a0 * 3.0)
		var w1 := 1.0 + 0.12 * sin(a1 * 3.0)
		var p0 := base + Vector3(sin(a0), -0.15, cos(a0)) * r * w0
		var p1 := base + Vector3(sin(a1), -0.15, cos(a1)) * r * w1
		var nm := (p1 - p0).cross(tip - p0).normalized()
		if nm.y < 0:
			nm = -nm
		for v in [[p0, c0], [tip, c1], [p1, c0]]:
			st.set_color(_c(v[1]))
			st.set_normal((nm + (v[0] - base).normalized() * 0.3).normalized())
			st.add_vertex(v[0])
		# alt yüz (aşağıdan bakınca boş görünmesin)
		for v in [base, p1, p0]:
			st.set_color(_c(c0.darkened(0.3)))
			st.set_normal(Vector3.DOWN)
			st.add_vertex(v)


## Yumru yumru (gürültüyle bozulmuş) küre: yaprak kümesi. Renk aşağıdan yukarı koyudan açığa.
static func _blob(st: SurfaceTool, c: Vector3, r: float, scl: Vector3, dark: Color, light: Color, lump: float) -> void:
	var rings := 6
	var segs := 9
	var pts := []
	for y in rings + 1:
		var row := []
		var v := float(y) / rings
		var phi := v * PI
		for x in segs:
			var th := float(x) / segs * TAU
			var d := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var k := 1.0 + lump * _noise.get_noise_3dv(c * 0.7 + d * 1.6)
			row.append([c + d * r * k * scl, d, dark.lerp(light, clampf(0.5 + d.y * 0.5 + randf_range(-0.08, 0.08), 0.0, 1.0))])
		pts.append(row)
	for y in rings:
		for x in segs:
			var x1 := (x + 1) % segs
			var q := [pts[y][x], pts[y][x1], pts[y + 1][x1], pts[y + 1][x]]
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_color(_c(q[k][2]))
				st.set_normal(q[k][1])
				st.add_vertex(q[k][0])


## Rengin alfası parlama demek (G).
static func _c(c: Color) -> Color:
	return Color(c.r, c.g, c.b, G)
