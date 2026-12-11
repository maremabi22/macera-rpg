class_name Shape
extends RefCounted
# Yumuşak, organik şekil üretici.
# Borular (kıvrımlı gövde, boyun, kuyruk, bacak), elipsoitler, koniler ve zar (kanat)
# hepsi TEK bir ağda (mesh) birleşir: telefon için az çizim komutu, göz için yumuşak görünüm.
# Renkler köşe rengi (vertex color) olarak saklanır: sırt rengi, karın rengi, desen.

var v := PackedVector3Array()
var nr := PackedVector3Array()
var col := PackedColorArray()
var idx := PackedInt32Array()
var xf := Transform3D.IDENTITY   # sonraki parçalara uygulanacak dönüşüm

static var _mats := {}

# Köşe rengini kullanan ortak materyal. unshaded: ışıktan etkilenmez (parlayan göz vb.)
static func vc_mat(unshaded := false, rough := 0.82) -> StandardMaterial3D:
	var key := "%s_%d" % [unshaded, int(rough * 100.0)]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = rough
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats[key] = m
	return _mats[key]

func empty() -> bool:
	return v.is_empty()

func commit() -> ArrayMesh:
	var am := ArrayMesh.new()
	if v.is_empty():
		return am
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am

func _add(p: Vector3, n: Vector3, c: Color) -> int:
	v.append(xf * p)
	nr.append((xf.basis * n).normalized())
	col.append(c)
	return v.size() - 1

func _tri(a: int, b: int, c: int):
	# Godot ön yüzü saat yönünde sayar
	idx.append(a)
	idx.append(c)
	idx.append(b)

static func _hash(p: Vector3) -> float:
	return fposmod(sin(p.x * 12.9898 + p.y * 78.233 + p.z * 37.719) * 43758.5453, 1.0)

# desen: {"stripe": Color, "freq": float, "spot": Color, "amt": float}
static func shade(top: Color, bot: Color, ny: float, along: float, p: Vector3, pat: Dictionary) -> Color:
	var c := bot.lerp(top, smoothstep(-0.35, 0.35, ny))
	if pat.has("stripe") and ny > -0.2:
		var s := sin(along * float(pat.get("freq", 8.0)) + p.x * 0.6)
		if s > 0.45:
			c = c.lerp(pat["stripe"], clampf((s - 0.45) * 4.0, 0.0, 1.0) * clampf(ny + 0.2, 0.0, 1.0))
	if pat.has("spot"):
		var h := _hash((p * float(pat.get("scale", 4.0))).floor())
		if h > 1.0 - float(pat.get("amt", 0.18)) and ny > -0.3:
			c = c.lerp(pat["spot"], 0.85)
	# hafif doğal ton oynaması
	var j := (_hash(p * 7.0) - 0.5) * float(pat.get("jit", 0.05))
	return Color(clampf(c.r + j, 0, 1), clampf(c.g + j, 0, 1), clampf(c.b + j * 0.8, 0, 1))

static func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)

static func _r2(r) -> Vector2:
	return r if r is Vector2 else Vector2(r, r)

# Kıvrımlı boru: path noktalarından geçer, radii her noktadaki yarıçap (float ya da Vector2(en, boy)).
func tube(path: Array, radii: Array, top: Color, bot: Color = Color(-1, 0, 0), seg := 10, sub := 3, pat := {}, caps := true):
	if bot.r < 0.0:
		bot = top
	var n := path.size()
	var pts: Array = []
	var rs: Array = []
	for i in n - 1:
		var p0: Vector3 = path[maxi(i - 1, 0)]
		var p1: Vector3 = path[i]
		var p2: Vector3 = path[i + 1]
		var p3: Vector3 = path[mini(i + 2, n - 1)]
		var r1 := _r2(radii[i])
		var r2 := _r2(radii[i + 1])
		for k in sub:
			var t := float(k) / sub
			pts.append(_catmull(p0, p1, p2, p3, t))
			rs.append(r1.lerp(r2, t))
	pts.append(path[n - 1])
	rs.append(_r2(radii[n - 1]))
	var m := pts.size()
	var total := 0.0
	var along := [0.0]
	for i in range(1, m):
		total += (pts[i] - pts[i - 1]).length()
		along.append(total)
	var base := v.size()
	var T := Vector3.FORWARD
	for i in m:
		var a: Vector3 = pts[maxi(i - 1, 0)]
		var b: Vector3 = pts[mini(i + 1, m - 1)]
		T = (b - a).normalized()
		var up := Vector3.UP
		if absf(T.dot(up)) > 0.97:
			up = Vector3.BACK
		var U := (up - T * T.dot(up)).normalized()
		var S := U.cross(T).normalized()
		var r: Vector2 = rs[i]
		for k in seg + 1:
			var ang := TAU * float(k) / seg
			var cs := cos(ang)
			var sn := sin(ang)
			var p: Vector3 = pts[i] + S * cs * r.x + U * sn * r.y
			var nn := (S * cs / maxf(r.x, 0.001) + U * sn / maxf(r.y, 0.001)).normalized()
			_add(p, nn, shade(top, bot, nn.y, along[i], p, pat))
	for i in m - 1:
		for k in seg:
			var a := base + i * (seg + 1) + k
			var b := a + seg + 1
			_tri(a, a + 1, b)
			_tri(a + 1, b + 1, b)
	if caps:
		_cap(pts[0], (pts[0] - pts[1]).normalized(), rs[0], base, seg, top, bot, pat, true)
		_cap(pts[m - 1], (pts[m - 1] - pts[m - 2]).normalized(), rs[m - 1], base + (m - 1) * (seg + 1), seg, top, bot, pat, false)

func _cap(center: Vector3, out: Vector3, r: Vector2, ring: int, seg: int, top: Color, bot: Color, pat: Dictionary, start: bool):
	if r.x < 0.004:
		return
	var tip := center + out * minf(r.x, r.y) * 0.7
	var c := _add(tip, out, shade(top, bot, out.y, 0.0, tip, pat))
	for k in seg:
		if start:
			_tri(c, ring + k + 1, ring + k)
		else:
			_tri(c, ring + k, ring + k + 1)

# Elipsoit: merkez, yarıçaplar, isteğe bağlı döndürme (Basis)
func ellipsoid(center: Vector3, r: Vector3, top: Color, bot: Color = Color(-1, 0, 0), rot := Basis.IDENTITY, seg := 12, rings := 8, pat := {}):
	if bot.r < 0.0:
		bot = top
	var base := v.size()
	for j in rings + 1:
		var phi := PI * float(j) / rings
		for k in seg + 1:
			var th := TAU * float(k) / seg
			var u := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var p := center + rot * Vector3(u.x * r.x, u.y * r.y, u.z * r.z)
			var nn := (rot * Vector3(u.x / maxf(r.x, 0.001), u.y / maxf(r.y, 0.001), u.z / maxf(r.z, 0.001))).normalized()
			_add(p, nn, shade(top, bot, nn.y, (p.z + p.x) * 0.5, p, pat))
	for j in rings:
		for k in seg:
			var a := base + j * (seg + 1) + k
			var b := a + seg + 1
			_tri(a, a + 1, b)
			_tri(a + 1, b + 1, b)

func sphere(center: Vector3, r: float, c: Color, seg := 8, rings := 6):
	ellipsoid(center, Vector3(r, r, r), c, c, Basis.IDENTITY, seg, rings)

# Koni (boynuz, diş, pençe, diken). bend: uca doğru kıvrım
func cone(base: Vector3, tip: Vector3, r: float, c: Color, seg := 7, bend := Vector3.ZERO, c_tip: Color = Color(-1, 0, 0)):
	if c_tip.r < 0.0:
		c_tip = c
	if bend == Vector3.ZERO:
		tube([base, tip], [r, 0.0], c, c, seg, 1, {}, true)
		return
	var mid := (base + tip) * 0.5 + bend
	var path := [base, mid, tip]
	var rr := [r, r * 0.55, 0.0]
	tube(path, rr, c, c, seg, 3, {}, true)

# İnce zar (kanat, yelken, yüzgeç): poly noktaları bir düzlemde, iki yüzlü
func membrane(poly: Array, c_in: Color, c_out: Color, thick := 0.02):
	var n := poly.size()
	var cen := Vector3.ZERO
	for p in poly:
		cen += p
	cen /= n
	var nrm: Vector3 = (poly[1] - poly[0]).cross(poly[2] - poly[0]).normalized()
	if nrm.y < 0.0:
		nrm = -nrm
	for side in [1.0, -1.0]:
		var off: Vector3 = nrm * thick * 0.5 * side
		var c0 := _add(cen + off, nrm * side, c_in)
		var first := v.size()
		for p in poly:
			var d: float = (p - cen).length()
			_add(p + off, nrm * side, c_in.lerp(c_out, clampf(d * 0.6, 0.0, 1.0)))
		for k in n:
			var a := first + k
			var b := first + (k + 1) % n
			if side > 0.0:
				_tri(c0, b, a)
			else:
				_tri(c0, a, b)

# Göz: beyaz + renkli iris + siyah gözbebeği + parlama noktası. dir: bakış yönü
func eye(pos: Vector3, r: float, iris: Color, dir: Vector3, glow_into: Shape = null):
	dir = dir.normalized()
	ellipsoid(pos, Vector3(r, r, r), Color(0.95, 0.93, 0.88), Color(0.85, 0.82, 0.78), Basis.IDENTITY, 8, 6)
	var target: Shape = glow_into if glow_into != null else self
	target.xf = xf
	target.ellipsoid(pos + dir * r * 0.62, Vector3(r * 0.62, r * 0.62, r * 0.62), iris, iris.darkened(0.2), Basis.IDENTITY, 8, 6)
	ellipsoid(pos + dir * r * 0.9, Vector3(r * 0.34, r * 0.38, r * 0.34), Color(0.03, 0.03, 0.03), Color(0.03, 0.03, 0.03), Basis.IDENTITY, 6, 4)
	var hl := pos + dir * r * 0.98 + Vector3(0, r * 0.25, 0) + dir.cross(Vector3.UP).normalized() * r * 0.15
	ellipsoid(hl, Vector3(r * 0.12, r * 0.12, r * 0.12), Color(1, 1, 1), Color(1, 1, 1), Basis.IDENTITY, 5, 3)

# İki gözü simetrik ekler (x: yan uzaklık)
func eyes(pos: Vector3, r: float, iris: Color, side_look := 0.75, glow_into: Shape = null):
	for s in [-1.0, 1.0]:
		var p := Vector3(pos.x * s, pos.y, pos.z)
		eye(p, r, iris, Vector3(s * side_look, 0.05, 1.0 - side_look * 0.5), glow_into)

func box(center: Vector3, size: Vector3, c: Color, rot := Basis.IDENTITY):
	var h := size * 0.5
	var faces := [
		[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD],
		[Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT],
		[Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]
	for f in faces:
		var n: Vector3 = f[0]
		var a: Vector3 = f[1]
		var b: Vector3 = f[2]
		var cc := c.darkened(0.12) if n.y < 0.0 else c
		var i0 := v.size()
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p: Vector3 = n * h * n.abs() + a * q.y * (h * a.abs()).length() + b * q.x * (h * b.abs()).length()
			_add(center + rot * p, rot * n, cc)
		_tri(i0, i0 + 2, i0 + 1)
		_tri(i0, i0 + 3, i0 + 2)

static func _noise(u: Vector3, sd: float) -> float:
	return sin(u.x * 3.1 + sd) * sin(u.y * 2.7 + sd * 1.3) * sin(u.z * 3.7 + sd * 0.7) \
		+ 0.5 * sin(u.x * 6.3 + u.z * 5.1 + sd * 2.1) * sin(u.y * 5.7 + sd)

# Pürüzlü top: kaya, yaprak kümesi, çalı. rough: pürüz miktarı, sd: tohum
func blob(center: Vector3, r: Vector3, top: Color, bot: Color, rough := 0.25, sd := 0.0, seg := 10, rings := 7, pat := {}):
	var base := v.size()
	for j in rings + 1:
		var phi := PI * float(j) / rings
		for k in seg + 1:
			var th := TAU * float(k % seg) / seg
			var u := Vector3(sin(phi) * cos(th), cos(phi), sin(phi) * sin(th))
			var d := 1.0 + rough * _noise(u, sd)
			var p := center + Vector3(u.x * r.x, u.y * r.y, u.z * r.z) * d
			var nn := (Vector3(u.x / r.x, u.y / r.y, u.z / r.z) + (u * _noise(u * 1.7, sd + 3.0)) * rough * 2.0).normalized()
			_add(p, nn, shade(top, bot, u.y, p.x + p.z, p, pat))
	for j in rings:
		for k in seg:
			var a := base + j * (seg + 1) + k
			var b := a + seg + 1
			_tri(a, a + 1, b)
			_tri(a + 1, b + 1, b)
