extends Node
class_name ItemIcons
## Eşya simgeleri: eşyanın gerçek 3D modelini (karakterin elindeki silah, başındaki kask, sırtındaki pelerin…)
## küçük bir görüntüye çizer ve saklar. Renkleri nadirliğe göre değişir (karakterin üstündeki gibi).

signal updated               # yeni bir simge hazır olunca (kutucuklar yeniden çizilir)

static var inst: ItemIcons
const SIZE := 160

var cache := {}              # anahtar → ImageTexture
var queue: Array = []        # çizilmeyi bekleyen [anahtar, eşya]
var vp: SubViewport
var holder: Node3D
var busy := false
static var _glb := {}


func _ready() -> void:
	inst = self
	vp = SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.9)
	env.ambient_light_energy = 0.9
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -35, 0)
	sun.light_energy = 1.25
	vp.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_energy = 0.5
	vp.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 0, 4.2)
	vp.add_child(cam)
	holder = Node3D.new()
	vp.add_child(holder)


static func key_of(it: Dictionary) -> String:
	var s := str(it["slot"])
	var k := "%s_%d" % [s, int(it["rarity"])]
	if s in ["silah", "kask", "zirh"]:
		k += "_" + Items.weapon_cls
	return k


## Eşyanın simgesi (henüz hazır değilse null döner ve çizim sıraya girer).
static func tex(it: Dictionary) -> Texture2D:
	if inst == null:
		return null
	var k := key_of(it)
	if inst.cache.has(k):
		return inst.cache[k]
	for q in inst.queue:
		if q[0] == k:
			return null
	inst.queue.append([k, it.duplicate()])
	return null


func _process(_dt: float) -> void:
	if busy or queue.is_empty():
		return
	busy = true
	var q: Array = queue.pop_front()
	_render(q[0], q[1])


func _render(k: String, it: Dictionary) -> void:
	for c in holder.get_children():
		c.free()
	var model := _build(it)
	holder.add_child(model)
	_fit(model)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img != null and not img.is_empty():
		cache[k] = ImageTexture.create_from_image(img)
	busy = false
	updated.emit()


# ---------------- Modeller ----------------
static func _scene(path: String) -> Node3D:
	if not _glb.has(path):
		_glb[path] = load(path)
	return (_glb[path] as PackedScene).instantiate()


## Bir karakter modelinden kemiğe bağlı parçayı (kask, pelerin, şapka) kopyalar.
static func _part(char_name: String, part: String) -> Node3D:
	var r := _scene("res://models/chars/%s.glb" % char_name)
	var n := r.find_child(part, true, false)
	var out := Node3D.new()
	if n != null:
		for ch in n.get_children():
			if ch is MeshInstance3D:
				var mi := MeshInstance3D.new()
				mi.mesh = ch.mesh
				for i in ch.mesh.get_surface_count():
					var m = ch.get_surface_override_material(i)
					if m == null:
						m = ch.mesh.surface_get_material(i)
					mi.set_surface_override_material(i, m)
				out.add_child(mi)
		if n is MeshInstance3D:
			var mi2 := MeshInstance3D.new()
			mi2.mesh = n.mesh
			out.add_child(mi2)
	r.free()
	return out


func _build(it: Dictionary) -> Node3D:
	var slot := str(it["slot"])
	var r := int(it["rarity"])
	var cls := Items.weapon_cls
	var root := Node3D.new()
	var m: Node3D
	match slot:
		"silah":
			if cls == "okcu":
				var bw := Bow.build(r, 30)
				bw.rotation.y = PI / 2    # yayın kavsi yandan görünsün
				m = Node3D.new()
				m.add_child(bw)
				m.rotation.z = -PI / 4    # çapraz dursun
			else:
				var shape: Array = Hero.WEAPON_SHAPES.get(cls, Hero.WEAPON_SHAPES["savasci"])[clampi(r, 0, 4)]
				m = _scene("res://models/items/%s.gltf" % shape[0])
				m.rotation = Vector3(0, 0.5, -PI / 4)
		"kask":
			match cls:
				"buyucu":
					m = _part("Mage", "Mage_Hat")
				"suikastci", "okcu":
					m = _part("Rogue_Hooded", "Rogue_Head_Hooded")
				_:
					m = _part("Knight", "Knight_Helmet")
			m.rotation = Vector3(0.15, 0.6, 0)
		"zirh":
			var cape: String = {"buyucu": "Mage_Cape", "suikastci": "Rogue_Cape", "okcu": "Rogue_Cape", "destek": "Mage_Cape"}.get(cls, "Knight_Cape")
			var who: String = {"buyucu": "Mage", "suikastci": "Rogue", "okcu": "Rogue", "destek": "Mage"}.get(cls, "Knight")
			m = _part(who, cape)
			m.rotation = Vector3(0.1, PI - 0.5, 0)
		"eldiven":
			m = _glove(r)
		"ayakkabi":
			m = _boot(r)
		"kolye":
			m = _necklace(r)
		_:
			m = _ring(r)
	root.add_child(m)
	if slot in ["silah", "kask", "zirh"] and not (slot == "silah" and cls == "okcu"):
		_tint(m, r, 0.3 if slot != "zirh" else 0.7)
	return root


## Karakterin üstündeki gibi nadirlik rengine boyar; destansı/efsanevi parlar.
static func _tint(n: Node, r: int, amount: float) -> void:
	if n is MeshInstance3D:
		for i in n.mesh.get_surface_count():
			var m0 = n.get_surface_override_material(i)
			if m0 == null:
				m0 = n.mesh.surface_get_material(i)
			if not (m0 is StandardMaterial3D):
				continue
			var m: StandardMaterial3D = m0.duplicate()
			var c := Items.rarity_color(r)
			m.albedo_color = Color(1.0, 0.86, 0.38) if r == 4 else Color.WHITE.lerp(c, amount if r > 0 else 0.0)
			if r >= 3:
				m.emission_enabled = true
				m.emission = c
				m.emission_energy_multiplier = 0.15 if r == 3 else 0.3
			n.set_surface_override_material(i, m)
	for ch in n.get_children():
		_tint(ch, r, amount)


## Modeli görüntünün ortasına alır ve sığdırır.
func _fit(model: Node3D) -> void:
	var box := AABB()
	var first := true
	for v in _visuals(model):
		var b: AABB = (model.global_transform.affine_inverse() * v.global_transform) * v.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first:
		return
	var big := maxf(box.size.x, maxf(box.size.y, box.size.z))
	var k := 2.0 / maxf(0.001, big)
	model.scale = Vector3.ONE * k
	model.position = -box.get_center() * k


func _visuals(n: Node, out: Array = []) -> Array:
	if n is GeometryInstance3D:   # ışıklar sayılmaz (yayın ışığı simgeyi küçültüyordu)
		out.append(n)
	for c in n.get_children():
		_visuals(c, out)
	return out


# ---------------- Kodla yapılan eşyalar ----------------
static func _mat(c: Color, metal := 0.0, rough := 0.6, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

static func _mesh(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi

static func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b

## Nadirliğe göre ana renk (sıradan deri / demir, efsanevi altın)
static func _main_col(r: int, base: Color) -> Color:
	if r == 4:
		return Color(1.0, 0.8, 0.3)
	return base.lerp(Items.rarity_color(r), 0.0 if r == 0 else 0.55)

static func _glow(r: int) -> float:
	return 0.0 if r < 3 else (0.15 if r == 3 else 0.3)


static func _boot(r: int) -> Node3D:
	var g := Node3D.new()
	var leather := _mat(_main_col(r, Color("#7a4a26")), 0.0, 0.7, _glow(r))
	var trim := _mat(Color(0.95, 0.85, 0.5) if r >= 3 else Color("#3a2414"), 0.6 if r >= 3 else 0.0, 0.4)
	_mesh(_box(Vector3(0.5, 1.0, 0.55)), leather, Vector3(0, 0.5, 0), g)            # konç
	_mesh(_box(Vector3(0.52, 0.38, 1.05)), leather, Vector3(0, 0.19, 0.25), g)      # ayak
	_mesh(_box(Vector3(0.56, 0.1, 1.1)), trim, Vector3(0, 0.02, 0.25), g)           # taban
	_mesh(_box(Vector3(0.58, 0.14, 0.62)), trim, Vector3(0, 0.98, 0), g)            # ağız şeridi
	var cap := SphereMesh.new()
	cap.radius = 0.28
	cap.height = 0.4
	_mesh(cap, leather, Vector3(0, 0.25, 0.72), g, Vector3.ZERO, Vector3(0.95, 0.85, 0.7))
	g.rotation = Vector3(0.15, -0.7, 0)
	return g


static func _glove(r: int) -> Node3D:
	var g := Node3D.new()
	var leather := _mat(_main_col(r, Color("#8a5a32")), 0.0, 0.7, _glow(r))
	var plate := _mat(Color(0.95, 0.85, 0.5) if r >= 3 else Color("#9aa0aa"), 0.7, 0.35)
	_mesh(_box(Vector3(0.75, 0.7, 0.28)), leather, Vector3(0, 0, 0), g)              # avuç
	for i in 4:
		_mesh(_box(Vector3(0.15, 0.48, 0.2)), leather, Vector3(-0.27 + i * 0.18, 0.56, 0), g, Vector3(0, 0, 0.05 * (i - 1.5)))
	_mesh(_box(Vector3(0.17, 0.38, 0.2)), leather, Vector3(0.48, 0.12, 0.02), g, Vector3(0, 0, -0.7))   # başparmak
	_mesh(_box(Vector3(0.88, 0.42, 0.36)), plate, Vector3(0, -0.52, 0), g)            # bilek
	_mesh(_box(Vector3(0.7, 0.18, 0.06)), plate, Vector3(0, 0.15, 0.17), g)           # zırh şeridi
	g.rotation = Vector3(0.1, 0.4, -0.15)
	return g


static func _necklace(r: int) -> Node3D:
	var g := Node3D.new()
	var chain := _mat(Color(1.0, 0.82, 0.35) if r >= 2 else Color("#b8bcc4"), 0.85, 0.25)
	var t := TorusMesh.new()
	t.inner_radius = 0.72
	t.outer_radius = 0.8
	t.rings = 48
	_mesh(t, chain, Vector3(0, 0.25, 0), g, Vector3(PI / 2 - 0.35, 0, 0), Vector3(1, 1, 1.25))
	var gem := SphereMesh.new()
	gem.radius = 0.24
	gem.height = 0.4
	var gc := Items.rarity_color(r) if r > 0 else Color("#7fd0ff")
	_mesh(gem, _mat(gc, 0.3, 0.1, 0.25 + _glow(r)), Vector3(0, -0.72, 0.15), g, Vector3.ZERO, Vector3(1, 1.25, 0.7))
	var setting := TorusMesh.new()
	setting.inner_radius = 0.22
	setting.outer_radius = 0.28
	_mesh(setting, chain, Vector3(0, -0.72, 0.12), g, Vector3(PI / 2, 0, 0), Vector3(1, 1.25, 1))
	return g


static func _ring(r: int) -> Node3D:
	var g := Node3D.new()
	var band := _mat(Color(1.0, 0.82, 0.35) if r >= 2 else Color("#c9ccd4"), 0.9, 0.22)
	var t := TorusMesh.new()
	t.inner_radius = 0.55
	t.outer_radius = 0.72
	t.rings = 48
	_mesh(t, band, Vector3.ZERO, g, Vector3(PI / 2, 0, 0))
	var gem := PrismMesh.new()
	gem.size = Vector3(0.42, 0.36, 0.42)
	var gc := Items.rarity_color(r) if r > 0 else Color("#e8f4ff")
	_mesh(gem, _mat(gc, 0.3, 0.1, 0.25 + _glow(r)), Vector3(0, 0.8, 0), g, Vector3(PI, PI / 4, 0))
	_mesh(_box(Vector3(0.3, 0.12, 0.3)), band, Vector3(0, 0.68, 0), g)
	g.rotation = Vector3(0.45, 0.5, 0.1)
	return g
