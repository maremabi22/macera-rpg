extends RefCounted
# Adaların şekli: yükseklik hesaplama, arazi modeli ve harita resmi.

const HALF := 190.0   # dünyanın yarı genişliği
const STEP := 2.0     # arazi ızgarasının aralığı

const MOUNT := Vector2(-24, -26)  # ana adadaki dağ
const LAKE := Vector2(20, 16)     # ana adadaki tatlı su gölü
const LAKE_R := 9.0

var noise := FastNoiseLite.new()
var islands := [
	{"id": "ana", "name": "Ana Ada", "c": Vector2(0, 0), "r": 76.0, "kind": "ana"},
	{"id": "bakir", "name": "Bakır Adası", "c": Vector2(15, -152), "r": 21.0, "kind": "yesil"},
	{"id": "palmiye", "name": "Palmiye Adası", "c": Vector2(112, -112), "r": 13.0, "kind": "yesil"},
	{"id": "petrol", "name": "Petrol Adası", "c": Vector2(156, -20), "r": 20.0, "kind": "kurak"},
	{"id": "kristal", "name": "Kristal Adası", "c": Vector2(100, 120), "r": 17.0, "kind": "kristal"},
	{"id": "titanyum", "name": "Titanyum Adası", "c": Vector2(-156, 36), "r": 19.0, "kind": "kaya"},
	{"id": "volkan", "name": "Volkan Adası", "c": Vector2(-100, -124), "r": 24.0, "kind": "volkan"},
]

func _init():
	noise.seed = 4242
	noise.frequency = 0.03
	noise.fractal_octaves = 3

func _isl_height(isl: Dictionary, x: float, z: float) -> float:
	var c: Vector2 = isl["c"]
	var r: float = isl["r"]
	var d := Vector2(x, z).distance_to(c)
	if d > r * 1.7:
		return -8.0
	var n := noise.get_noise_2d(x, z)
	var rr := r * (1.0 + 0.2 * n)
	var t := 1.0 - d / rr
	var h := -8.0 + 8.0 * smoothstep(-0.4, 0.06, t) + 3.0 * smoothstep(0.0, 0.6, t)
	h += n * 2.2 * smoothstep(0.15, 0.5, t)
	match isl["kind"]:
		"ana":
			var dm := Vector2(x, z).distance_to(MOUNT)
			h += 22.0 * exp(-dm * dm / (2.0 * 15.0 * 15.0))
			var dl := Vector2(x, z).distance_to(LAKE)
			h -= 6.5 * exp(-dl * dl / (2.0 * 7.0 * 7.0))
		"volkan":
			h += 15.0 * pow(maxf(t, 0.0), 1.4)
			h -= 7.0 * exp(-d * d / (2.0 * 3.5 * 3.5))
		"kaya":
			h += 5.0 * smoothstep(0.2, 0.9, t) + absf(n) * 3.0 * smoothstep(0.2, 0.6, t)
		"kristal":
			h += 2.0 * smoothstep(0.3, 1.0, t)
	return h

func height(x: float, z: float) -> float:
	var best := -8.0
	for isl in islands:
		var h := _isl_height(isl, x, z)
		if h > best:
			best = h
	return best

func island_at(x: float, z: float) -> Dictionary:
	var p := Vector2(x, z)
	for isl in islands:
		if p.distance_to(isl["c"]) < isl["r"] * 1.35:
			return isl
	return {}

func island(id: String) -> Dictionary:
	for isl in islands:
		if isl["id"] == id:
			return isl
	return {}

func is_fresh_water(x: float, z: float) -> bool:
	return Vector2(x, z).distance_to(LAKE) < LAKE_R + 2.5

func ground_color(x: float, z: float, h: float) -> Color:
	var isl := island_at(x, z)
	var kind: String = isl.get("kind", "ana")
	var sand := Color(0.86, 0.76, 0.5)
	var grass := Color(0.24, 0.5, 0.16)
	var rock := Color(0.42, 0.4, 0.37)
	match kind:
		"kurak":
			grass = Color(0.62, 0.52, 0.3)
		"kristal":
			grass = Color(0.55, 0.6, 0.7)
		"kaya":
			grass = Color(0.48, 0.5, 0.48)
		"volkan":
			sand = Color(0.25, 0.22, 0.22)
			grass = Color(0.3, 0.25, 0.22)
			rock = Color(0.2, 0.17, 0.16)
	var n := noise.get_noise_2d(x * 3.0, z * 3.0) * 0.06
	var c: Color
	if h < -0.5:
		c = sand.darkened(0.25)
	elif h < 1.0:
		c = sand
	elif h < 1.8:
		c = sand.lerp(grass, (h - 1.0) / 0.8)
	elif h < 9.0:
		c = grass
		if kind == "ana" and Vector2(x, z).distance_to(Vector2(30, -30)) < 28:
			c = c.darkened(0.15)  # sık orman
	elif h < 13.0:
		c = grass.lerp(rock, (h - 9.0) / 4.0)
	elif h < 22.0:
		c = rock
	else:
		c = rock.lerp(Color(0.92, 0.93, 0.96), clampf((h - 22.0) / 2.0, 0.0, 1.0))
	if kind == "volkan" and Vector2(x, z).distance_to(isl["c"]) < 5.0:
		c = Color(0.9, 0.3, 0.05)
	return Color(c.r + n, c.g + n, c.b + n)

func build_mesh() -> ArrayMesh:
	var cells := int(HALF * 2.0 / STEP)
	var hs := PackedFloat32Array()
	hs.resize((cells + 1) * (cells + 1))
	for j in cells + 1:
		for i in cells + 1:
			hs[j * (cells + 1) + i] = height(-HALF + i * STEP, -HALF + j * STEP)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in cells:
		for i in cells:
			var a := hs[j * (cells + 1) + i]
			var b := hs[j * (cells + 1) + i + 1]
			var c := hs[(j + 1) * (cells + 1) + i]
			var d := hs[(j + 1) * (cells + 1) + i + 1]
			if a < -6.0 and b < -6.0 and c < -6.0 and d < -6.0:
				continue
			var x0 := -HALF + i * STEP
			var z0 := -HALF + j * STEP
			var pa := Vector3(x0, a, z0)
			var pb := Vector3(x0 + STEP, b, z0)
			var pc := Vector3(x0, c, z0 + STEP)
			var pd := Vector3(x0 + STEP, d, z0 + STEP)
			for v in [pa, pb, pc, pb, pd, pc]:
				st.set_color(ground_color(v.x, v.z, v.y))
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func map_image(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for j in size:
		for i in size:
			var x := -HALF + (i + 0.5) * HALF * 2.0 / size
			var z := -HALF + (j + 0.5) * HALF * 2.0 / size
			var h := height(x, z)
			var c: Color
			if h < 0.0:
				c = Color(0.12, 0.35, 0.55).lerp(Color(0.25, 0.6, 0.75), clampf((h + 8.0) / 8.0, 0.0, 1.0))
			else:
				c = ground_color(x, z, h)
			img.set_pixel(i, j, c)
	return img
