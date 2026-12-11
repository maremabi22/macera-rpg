extends RefCounted
# Adaların şekli: yükseklik, bölgeler (biyomlar), arazi parçaları, harita ve derinlik resmi.
#
# ANA ADA BÖLGELERİ
#   güney: başlangıç kumsalı · orta: çayır, göl, nehir · doğu: orman
#   kuzey: karlı sıradağlar · kuzeydoğu: volkan · batı: kanyon
#   güneybatı: çöl (petrol) · doğu-güneydoğu: kristal vadisi

const HALF := 300.0   # dünyanın yarı genişliği
const STEP := 1.5     # arazi ızgarasının aralığı
const CHUNK := 45.0   # arazi parçası boyu
const GRID := 2.0     # önbellek ızgarası

const MAIN_R := 150.0
const RIDGE := [Vector2(-115, -35), Vector2(-80, -70), Vector2(-40, -98), Vector2(0, -112)]
const VOLCANO := Vector2(92, -78)
const VOLCANO_R := 40.0
const LAKE := Vector2(25, 35)
const LAKE_R := 13.0
const RIVER := [Vector2(-42, -60), Vector2(-32, -42), Vector2(-20, -26), Vector2(-6, -8), Vector2(6, 8), Vector2(14, 20), Vector2(20, 28)]
const CANYON := Vector2(-98, 42)
const CANYON_R := 40.0
const DESERT := Vector2(-55, 102)
const DESERT_R := 38.0
const CRYSTAL := Vector2(108, 42)
const CRYSTAL_R := 30.0
const FOREST := Vector2(55, -18)
const FOREST_R := 42.0

var noise := FastNoiseLite.new()
var detail := FastNoiseLite.new()
var ridge := FastNoiseLite.new()
var cache := PackedFloat32Array()
var cache_w := 0

var islands := [
	{"id": "ana", "name": "Ana Ada", "c": Vector2(0, 0), "r": MAIN_R, "kind": "ana"},
	{"id": "bakir", "name": "Bakır Adası", "c": Vector2(20, -255), "r": 26.0, "kind": "yesil"},
	{"id": "palmiye", "name": "Palmiye Adası", "c": Vector2(190, -178), "r": 16.0, "kind": "tropik"},
	{"id": "petrol", "name": "Petrol Adası", "c": Vector2(258, 22), "r": 24.0, "kind": "kurak"},
	{"id": "kristal", "name": "Kristal Adası", "c": Vector2(180, 190), "r": 22.0, "kind": "kristal"},
	{"id": "titanyum", "name": "Titanyum Adası", "c": Vector2(-258, 40), "r": 24.0, "kind": "kaya"},
	{"id": "volkan", "name": "Volkan Adası", "c": Vector2(-185, -188), "r": 28.0, "kind": "volkan"},
]

# haritada yazacak bölge adları
var regions := [
	{"name": "Başlangıç Kumsalı", "c": Vector2(5, 128)},
	{"name": "Büyük Çayır", "c": Vector2(-10, 40)},
	{"name": "Berrak Göl", "c": LAKE + Vector2(0, -18)},
	{"name": "Sık Orman", "c": FOREST},
	{"name": "Karlı Sıradağlar", "c": Vector2(-58, -86)},
	{"name": "Ateş Dağı", "c": VOLCANO},
	{"name": "Kızıl Kanyon", "c": CANYON},
	{"name": "Kavruk Çöl", "c": DESERT},
	{"name": "Kristal Vadisi", "c": CRYSTAL},
]

func _init():
	noise.seed = 4242
	noise.frequency = 0.022
	noise.fractal_octaves = 4
	detail.seed = 99
	detail.frequency = 0.25
	detail.fractal_octaves = 2
	ridge.seed = 7
	ridge.frequency = 0.045
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridge.fractal_octaves = 4

static func poly_dist(pts: Array, p: Vector2) -> Vector2:
	# x: çizgiye uzaklık, y: çizgi boyunca ilerleme (0..1)
	var best := 1e9
	var along := 0.0
	var total := 0.0
	for i in pts.size() - 1:
		total += pts[i].distance_to(pts[i + 1])
	var acc := 0.0
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var d := p.distance_to(a + ab * t)
		if d < best:
			best = d
			along = (acc + ab.length() * t) / total
		acc += ab.length()
	return Vector2(best, along)

func river_dist(p: Vector2) -> Vector2:
	if p.x < -60 or p.x > 35 or p.y < -75 or p.y > 45:
		return Vector2(999, 0)
	return poly_dist(RIVER, p)

func _main_height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := p.length()
	if d > MAIN_R * 1.6:
		return -8.0
	var n := noise.get_noise_2d(x, z)
	var t := 1.0 - d / (MAIN_R * (1.0 + 0.14 * n))
	var h := -8.0 + 8.0 * smoothstep(-0.25, 0.035, t) + 3.5 * smoothstep(0.0, 0.35, t)
	h += n * 3.0 * smoothstep(0.08, 0.35, t)
	h += detail.get_noise_2d(x, z) * 0.25 * smoothstep(0.0, 0.1, t)
	if t < -0.3:
		return h
	# kuzey kıyısında yalıyarlar
	var north := smoothstep(0.2, 0.8, -z / maxf(d, 1.0))
	h += 7.0 * north * smoothstep(0.015, 0.06, t)
	# sıradağlar
	if p.y < 10 and p.x < 40:
		var dr := poly_dist(RIDGE, p).x
		if dr < 70.0:
			var rd := ridge.get_noise_2d(x, z) * 0.5 + 0.5
			h += 30.0 * exp(-dr * dr / (2.0 * 20.0 * 20.0)) * (0.55 + rd * 0.65)
	# volkan
	var dv := p.distance_to(VOLCANO)
	if dv < VOLCANO_R * 1.2:
		var vt := maxf(1.0 - dv / VOLCANO_R, 0.0)
		h += 26.0 * pow(vt, 1.5) + ridge.get_noise_2d(x * 2.0, z * 2.0) * 1.2 * vt
		h -= 9.0 * exp(-dv * dv / (2.0 * 4.5 * 4.5))
		var a := atan2(z - VOLCANO.y, x - VOLCANO.x)
		var ch := absf(sin(a * 3.0 + 0.6))
		h -= 1.0 * smoothstep(0.1, 0.0, ch) * smoothstep(0.1, 0.5, vt)
	# kanyon: basamaklı kızıl kayalar
	var dc := p.distance_to(CANYON)
	if dc < CANYON_R * 1.3:
		var ct := smoothstep(1.2, 0.6, dc / CANYON_R)
		var base := 12.0 * ct + absf(n) * 5.0 * ct
		var terr = floor(base / 3.0) * 3.0
		var cut := smoothstep(0.04, 0.0, absf(noise.get_noise_2d(x * 1.6 + 50, z * 1.6)) - 0.02)  # yarıklar
		h += lerpf(base, terr, 0.8) * (1.0 - cut * 0.85)
	# çöl: yassı tepeler
	var dd := p.distance_to(DESERT)
	if dd < DESERT_R * 1.3:
		var dt := smoothstep(1.2, 0.5, dd / DESERT_R)
		h += 4.0 * dt * smoothstep(0.3, 0.45, noise.get_noise_2d(x * 1.3, z * 1.3) + 0.25)
	# kristal vadisi: hafif çukur
	var dk := p.distance_to(CRYSTAL)
	if dk < CRYSTAL_R:
		h -= 1.5 * smoothstep(1.0, 0.4, dk / CRYSTAL_R)
	# göl
	var dl := p.distance_to(LAKE)
	if dl < 40.0:
		h -= 7.5 * exp(-dl * dl / (2.0 * 9.5 * 9.5))
	# nehir yatağı
	var rv := river_dist(p)
	if rv.x < 6.0 and rv.y > 0.02:
		h -= 2.0 * exp(-rv.x * rv.x / (2.0 * 1.6 * 1.6)) * smoothstep(0.0, 0.06, rv.y)
	return h

func _isl_height(isl: Dictionary, x: float, z: float) -> float:
	var c: Vector2 = isl["c"]
	var r: float = isl["r"]
	var p := Vector2(x, z)
	var d := p.distance_to(c)
	var kind: String = isl["kind"]
	var reach := 2.2 if kind == "tropik" else 1.7
	if d > r * reach:
		return -8.0
	var n := noise.get_noise_2d(x, z)
	var t := 1.0 - d / (r * (1.0 + 0.2 * n))
	var h := -8.0 + 8.0 * smoothstep(-0.4, 0.06, t) + 3.0 * smoothstep(0.0, 0.6, t)
	h += n * 2.2 * smoothstep(0.15, 0.5, t)
	h += detail.get_noise_2d(x, z) * 0.25 * smoothstep(0.0, 0.2, t)
	match kind:
		"volkan":
			h += 16.0 * pow(maxf(t, 0.0), 1.4)
			h -= 7.0 * exp(-d * d / (2.0 * 3.5 * 3.5))
			var a := atan2(z - c.y, x - c.x)
			h -= 0.9 * smoothstep(0.12, 0.0, absf(sin(a * 3.0 + 0.6))) * smoothstep(0.15, 0.6, t)
		"kaya":
			var base := 6.0 * smoothstep(0.2, 0.9, t) + absf(n) * 3.0 * smoothstep(0.2, 0.6, t)
			h += lerpf(base, floor(base / 2.2) * 2.2, 0.75) + smoothstep(0.05, 0.12, t) * 3.0
		"kristal":
			h += 2.0 * smoothstep(0.3, 1.0, t)
		"tropik":
			var lag := smoothstep(-1.2, -0.25, t)
			h = maxf(h, lerpf(-8.0, -0.9, lag) + detail.get_noise_2d(x * 0.5, z * 0.5) * 0.35)
		"kurak":
			h += 2.5 * smoothstep(0.35, 0.5, t + n * 0.15)
	return h

func height_raw(x: float, z: float) -> float:
	var best := _main_height(x, z)
	for i in range(1, islands.size()):
		var isl: Dictionary = islands[i]
		var c: Vector2 = isl["c"]
		if absf(x - c.x) > isl["r"] * 2.3 or absf(z - c.y) > isl["r"] * 2.3:
			continue
		best = maxf(best, _isl_height(isl, x, z))
	return best

func build_cache():
	cache_w = int(HALF * 2.0 / GRID) + 1
	cache.resize(cache_w * cache_w)
	for j in cache_w:
		for i in cache_w:
			cache[j * cache_w + i] = height_raw(-HALF + i * GRID, -HALF + j * GRID)

func height(x: float, z: float) -> float:
	# önbellekten çift doğrusal okuma (hızlı)
	if cache_w == 0:
		return height_raw(x, z)
	var fx := clampf((x + HALF) / GRID, 0.0, cache_w - 1.001)
	var fz := clampf((z + HALF) / GRID, 0.0, cache_w - 1.001)
	var i := int(fx)
	var j := int(fz)
	var tx := fx - i
	var tz := fz - j
	var a := cache[j * cache_w + i]
	var b := cache[j * cache_w + i + 1]
	var c := cache[(j + 1) * cache_w + i]
	var d := cache[(j + 1) * cache_w + i + 1]
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), tz)

func island_at(x: float, z: float) -> Dictionary:
	var p := Vector2(x, z)
	for i in range(1, islands.size()):
		var isl: Dictionary = islands[i]
		if p.distance_to(isl["c"]) < isl["r"] * 1.5:
			return isl
	if p.length() < MAIN_R * 1.5:
		return islands[0]
	return {}

func island(id: String) -> Dictionary:
	for isl in islands:
		if isl["id"] == id:
			return isl
	return {}

func biome(x: float, z: float) -> String:
	var isl := island_at(x, z)
	if isl.is_empty():
		return "deniz"
	if isl["id"] != "ana":
		return isl["kind"]
	var p := Vector2(x, z)
	if p.distance_to(VOLCANO) < VOLCANO_R:
		return "volkan"
	if p.distance_to(CANYON) < CANYON_R:
		return "kanyon"
	if p.distance_to(DESERT) < DESERT_R:
		return "col"
	if p.distance_to(CRYSTAL) < CRYSTAL_R:
		return "kristal"
	if p.y < 10 and p.x < 40 and poly_dist(RIDGE, p).x < 34.0:
		return "dag"
	if p.distance_to(FOREST) < FOREST_R:
		return "orman"
	return "cayir"

func region_name(x: float, z: float) -> String:
	var isl := island_at(x, z)
	if isl.is_empty():
		return "Açık Deniz"
	if isl["id"] != "ana":
		return isl["name"]
	var best := "Ana Ada"
	var bd := 1e9
	for r in regions:
		var d := Vector2(x, z).distance_to(r["c"])
		if d < bd:
			bd = d
			best = r["name"]
	return best

func is_fresh_water(x: float, z: float) -> bool:
	if Vector2(x, z).distance_to(LAKE) < LAKE_R + 3.0:
		return true
	return river_dist(Vector2(x, z)).x < 2.6

# renk ve parlama (a = lav parlaması)
func ground_color(x: float, z: float, h: float) -> Color:
	var b := biome(x, z)
	var sand := Color(0.86, 0.76, 0.5)
	var grass := Color(0.24, 0.5, 0.16)
	var rock := Color(0.42, 0.4, 0.37)
	match b:
		"col", "kurak":
			grass = Color(0.72, 0.56, 0.34)
			sand = Color(0.84, 0.68, 0.42)
			rock = Color(0.62, 0.45, 0.3)
		"kristal":
			grass = Color(0.32, 0.45, 0.5)
			rock = Color(0.4, 0.44, 0.56)
		"kanyon", "kaya":
			grass = Color(0.62, 0.38, 0.24)
			rock = Color(0.68, 0.36, 0.22)
		"tropik":
			sand = Color(0.96, 0.92, 0.78)
			grass = Color(0.3, 0.6, 0.2)
		"yesil":
			grass = Color(0.28, 0.55, 0.18)
			rock = Color(0.55, 0.38, 0.25)
		"orman":
			grass = Color(0.17, 0.4, 0.13)
		"volkan":
			sand = Color(0.2, 0.18, 0.18)
			grass = Color(0.24, 0.2, 0.18)
			rock = Color(0.15, 0.13, 0.12)
	var n := noise.get_noise_2d(x * 3.0, z * 3.0) * 0.06
	var c: Color
	if h < -0.5:
		c = sand.darkened(0.25)
	elif h < 1.0:
		c = sand
	elif h < 1.8:
		c = sand.lerp(grass, (h - 1.0) / 0.8)
	elif h < 12.0:
		c = grass
		if b == "cayir":
			c = c.lerp(Color(0.48, 0.58, 0.22), clampf(noise.get_noise_2d(x * 0.7, z * 0.7) * 1.5, 0.0, 0.5))
	elif h < 18.0:
		c = grass.lerp(rock, (h - 12.0) / 6.0)
	elif h < 26.0:
		c = rock
	else:
		c = rock.lerp(Color(0.93, 0.94, 0.97), clampf((h - 26.0) / 3.0, 0.0, 1.0))
	if (b == "kanyon" or b == "kaya") and h > 2.0:
		var band := fposmod(h, 3.0) / 3.0
		c = rock.lerp(Color(0.85, 0.6, 0.4), band * 0.55)
	var glow := 0.0
	if b == "volkan":
		var cc: Vector2 = VOLCANO
		var vr := VOLCANO_R
		var isl := island_at(x, z)
		if isl["id"] == "volkan":
			cc = isl["c"]
			vr = isl["r"]
		var d := Vector2(x, z).distance_to(cc)
		var a := atan2(z - cc.y, x - cc.x)
		var ch := absf(sin(a * 3.0 + 0.6))
		var lava := 0.0
		if d < 5.5:
			lava = 1.0
		elif h > 1.5:
			lava = smoothstep(0.07, 0.0, ch) * smoothstep(0.85, 0.3, d / vr)
		if lava > 0.0:
			c = c.lerp(Color(1.0, 0.35, 0.05), lava)
			glow = lava
	var rv := river_dist(Vector2(x, z))
	if rv.x < 3.0 and rv.y > 0.02 and h > 0.0:
		c = c.lerp(Color(0.45, 0.42, 0.36), smoothstep(3.0, 1.4, rv.x))
	return Color(clampf(c.r + n, 0, 1), clampf(c.g + n, 0, 1), clampf(c.b + n, 0, 1), glow)

func _chunk_has_land(cx: float, cz: float) -> bool:
	var s := CHUNK / 5.0
	for j in 6:
		for i in 6:
			if height(cx + i * s, cz + j * s) > -6.0:
				return true
	return false

func build_chunks() -> Array:
	var out := []
	var n := int(ceil(HALF * 2.0 / CHUNK))
	for cj in n:
		for ci in n:
			var x0 := -HALF + ci * CHUNK
			var z0 := -HALF + cj * CHUNK
			if not _chunk_has_land(x0, z0):
				continue
			var m := _build_chunk(x0, z0)
			if m:
				out.append(m)
	return out

func _build_chunk(x0: float, z0: float) -> ArrayMesh:
	var cells := int(CHUNK / STEP)
	var w := cells + 1
	var hs := PackedFloat32Array()
	hs.resize((w + 2) * (w + 2))
	var W := w + 2
	for j in W:
		for i in W:
			hs[j * W + i] = height(x0 + (i - 1) * STEP, z0 + (j - 1) * STEP)
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var norms := PackedVector3Array()
	verts.resize(w * w)
	cols.resize(w * w)
	norms.resize(w * w)
	for j in w:
		for i in w:
			var x := x0 + i * STEP
			var z := z0 + j * STEP
			var k := (j + 1) * W + i + 1
			var h := hs[k]
			verts[j * w + i] = Vector3(x, h, z)
			cols[j * w + i] = ground_color(x, z, h) if h > -6.5 else Color(0.2, 0.3, 0.35, 0)
			norms[j * w + i] = Vector3(hs[k - 1] - hs[k + 1], 2.0 * STEP, hs[k - W] - hs[k + W]).normalized()
	var idx := PackedInt32Array()
	for j in cells:
		for i in cells:
			var a := j * w + i
			var b := a + 1
			var c := a + w
			var d := c + 1
			if verts[a].y < -6.0 and verts[b].y < -6.0 and verts[c].y < -6.0 and verts[d].y < -6.0:
				continue
			idx.append_array([a, b, c, b, d, c])
	if idx.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return mesh

func depth_image(size: int) -> Image:
	# L8: (yükseklik + 8) / 16 — suyun derinlik rengi ve köpüğü için
	var img := Image.create(size, size, false, Image.FORMAT_L8)
	for j in size:
		for i in size:
			var x := -HALF + (i + 0.5) * HALF * 2.0 / size
			var z := -HALF + (j + 0.5) * HALF * 2.0 / size
			var h := clampf(height(x, z), -8.0, 8.0)
			img.set_pixel(i, j, Color((h + 8.0) / 16.0, 0, 0))
	return img

func map_image(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for j in size:
		for i in size:
			var x := -HALF + (i + 0.5) * HALF * 2.0 / size
			var z := -HALF + (j + 0.5) * HALF * 2.0 / size
			var h := height(x, z)
			var c: Color
			var river := river_dist(Vector2(x, z)).x < 1.6 and h > -1.0
			if h < 0.0 or river:
				c = Color(0.1, 0.3, 0.5).lerp(Color(0.25, 0.62, 0.75), clampf((h + 8.0) / 8.0, 0.0, 1.0))
				if river:
					c = Color(0.3, 0.6, 0.85)
			else:
				c = ground_color(x, z, h)
				if c.a > 0.3:
					c = Color(1.0, 0.4, 0.1)
				c.a = 1.0
				# tepe gölgesi
				var hx := height(x + 2.0, z + 2.0)
				c = c.darkened(clampf((hx - h) * 0.08, -0.2, 0.3))
			img.set_pixel(i, j, c)
	return img

func river_points() -> Array:
	var pts := []
	var total := 0.0
	for i in RIVER.size() - 1:
		total += RIVER[i].distance_to(RIVER[i + 1])
	var steps := int(total / 1.0)
	for s in steps + 1:
		var want := total * s / steps
		var acc := 0.0
		for i in RIVER.size() - 1:
			var seg: float = RIVER[i].distance_to(RIVER[i + 1])
			if acc + seg >= want or i == RIVER.size() - 2:
				var t := clampf((want - acc) / seg, 0.0, 1.0)
				var p: Vector2 = RIVER[i].lerp(RIVER[i + 1], t)
				pts.append(Vector3(p.x, height(p.x, p.y), p.y))
				break
			acc += seg
	var lo := 999.0
	for i in pts.size():
		var y: float = pts[i].y + 0.5
		lo = minf(lo, y)
		pts[i].y = maxf(lo, 0.05)
	return pts

func is_lava(x: float, z: float) -> bool:
	var h := height(x, z)
	if h < 1.0 or not biome(x, z) in ["volkan"]:
		return false
	return ground_color(x, z, h).a > 0.6
