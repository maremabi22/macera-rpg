extends Node3D
class_name Hero
## Oyuncunun karakteri: görünüş, istatistikler ve hareket animasyonları.

const BAG_SIZE := 20

var gender := "erkek"
var cls := "savasci"          # sınıf: savasci, buyucu, suikastci, destek
var points := {}              # oyuncunun dağıttığı stat puanları
var gold := 0
var potions := {"can": 2, "mana": 1, "parsomen": 0}  # iksir ve parşömen sayıları
var pets := {}      # sahip olunan evcil hayvanlar: {tür: {"lvl": 1, "xp": 0}}
var pet := ""       # yanındaki evcil hayvan
var swing_time := 0.35        # saldırı animasyonu süresi (saniye)
var stealth_t := 0.0          # Gölge Pelerini (görünmezlik)
var shield_t := 0.0           # Kutsal Kalkan
var cast_t := 0.0             # büyü yapma animasyonu
const CAST_TIME := 0.4
var ghost := false
var bubble: MeshInstance3D
var hero_name := "Kahraman"
var level := 1
var xp := 0
var hp := 100.0
var facing := 0.0
var moving := false
var attack_t := 0.0
var hurt_t := 0.0
var regen_wait := 0.0
var alive := true
var hop := 0.0
var mana := 50.0
# yetenek animasyon süreleri
var spin_t := 0.0
var dash_t := 0.0
var slam_t := 0.0
const SPIN_TIME := 0.5
const SLAM_TIME := 0.45

var walk_t := 0.0
var model: Node3D
var leg_l: Node3D
var leg_r: Node3D
var arm_l: Node3D
var arm_r: Node3D
var mats: Array[StandardMaterial3D] = []
var flashing := false

# eşyalar
var bag: Array = []
var gear: Dictionary = {}
var blade_mats: Array = []
var boot_mats: Array = []
var hand_mats: Array = []
var helmet: Node3D
var helmet_mats: Array = []
var armor: Node3D
var armor_mats: Array = []
var gem: MeshInstance3D
var glow: Array = []  # [materyal, parlaklık]


static func mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func gear_sum(stat: String) -> float:
	var t := 0.0
	for k in gear:
		t += float(gear[k]["stats"].get(stat, 0))
	return t

func cdata() -> Dictionary:
	return Classes.get_data(cls)

## Bir statın toplam değeri: sınıf başlangıcı + seviyeyle gelen + dağıtılan puan.
func attr(a: String) -> int:
	var d := cdata()
	return int(d["base"].get(a, 0) + float(d["grow"].get(a, 0)) * (level - 1)) + int(points.get(a, 0))

func spent_points() -> int:
	var t := 0
	for a in points:
		t += int(points[a])
	return t

func free_points() -> int:
	return maxi(0, (level - 1) * Classes.POINTS_PER_LEVEL - spent_points())

func add_point(a: String) -> bool:
	if free_points() <= 0:
		return false
	points[a] = int(points.get(a, 0)) + 1
	return true

func max_hp() -> float:
	return 50.0 + level * 14.0 + attr("day") * 6.0 + gear_sum("hp")

func atk() -> float:
	return 3.0 + level * 1.5 + attr(str(cdata()["main"])) * 0.8 + gear_sum("atk")

func defense() -> float:
	return 1.0 + level * 1.0 + attr("day") * 0.4 + attr("guc") * 0.2 + gear_sum("def")

func max_mana() -> float:
	return 30.0 + level * 4.0 + attr("zeka") * 4.0

## Yaratıklar seni görebiliyor mu? (Gölge Pelerini açıkken göremez)
func targetable() -> bool:
	return alive and stealth_t <= 0.0

## Bir yetenek ya da atılma sürüyorsa true.
func busy() -> bool:
	return spin_t > 0.0 or dash_t > 0.0 or slam_t > 0.0

func crit_chance() -> float:
	return minf(0.75, 0.05 + attr("cev") * 0.006 + gear_sum("crit") / 100.0)

func move_speed() -> float:
	return 5.5 * (1.0 + gear_sum("spd") / 100.0 + attr("cev") * 0.003)


## Çantadaki eşyayı giyer; o bölmede eşya varsa çantaya geri koyar.
func equip(i: int) -> void:
	var it: Dictionary = bag[i]
	var old = gear.get(it["slot"])
	gear[it["slot"]] = it
	bag.remove_at(i)
	if old != null:
		bag.insert(i, old)
	_after_gear_change()

## Giyilen eşyayı çantaya koyar. Çanta doluysa false döner.
func unequip(slot: String) -> bool:
	if bag.size() >= BAG_SIZE:
		return false
	bag.append(gear[slot])
	gear.erase(slot)
	_after_gear_change()
	return true

func _after_gear_change() -> void:
	hp = minf(hp, max_hp())
	apply_gear()

func xp_need() -> int:
	return int(20.0 * pow(level, 1.5))


func setup(g: String, nm: String, c := "savasci") -> void:
	gender = g
	hero_name = nm
	cls = c if Classes.DATA.has(c) else "savasci"
	swing_time = float(cdata()["swing"])
	model = Node3D.new()
	add_child(model)
	var girl := g == "kiz"
	var skin := Color("#f2c79b")
	var tunic := Color("#c2417a") if girl else Color("#2f78c4")
	var pants := Color("#efe2d0") if girl else Color("#3b3f5c")
	var hair := Color("#d9822b") if girl else Color("#4a2e1a")
	var boots := Color("#5a3a22")
	match cls:
		"buyucu":
			tunic = Color("#6a3fc0") if girl else Color("#4b3aa8")
			pants = Color("#2e2550")
		"suikastci":
			tunic = Color("#2f3440")
			pants = Color("#1d2028")
			boots = Color("#24262c")
		"destek":
			tunic = Color("#f0e8d2")
			pants = Color("#c9b98f") if not girl else Color("#f7f1e0")

	# bacaklar
	leg_l = _pivot(model, Vector3(0.14, 0.85, 0))
	leg_r = _pivot(model, Vector3(-0.14, 0.85, 0))
	for lg in [leg_l, leg_r]:
		_cap(lg, 0.11, 0.75, pants, Vector3(0, -0.38, 0))
		boot_mats.append(_box(lg, Vector3(0.2, 0.14, 0.3), boots, Vector3(0, -0.78, 0.04)).material_override)
	# gövde ve kemer
	_box(model, Vector3(0.5, 0.6, 0.3), tunic, Vector3(0, 1.17, 0))
	_box(model, Vector3(0.52, 0.08, 0.32), Color("#6b4423"), Vector3(0, 0.92, 0))
	if girl or cls == "buyucu":
		var sk := CylinderMesh.new()
		sk.top_radius = 0.27
		sk.bottom_radius = 0.42
		sk.height = 0.42
		_mesh(model, sk, tunic, Vector3(0, 0.72, 0))
	# kafa, saç, gözler
	_sph(model, 0.24, skin, Vector3(0, 1.72, 0))
	_sph(model, 0.255, hair, Vector3(0, 1.8, -0.03), Vector3(1, 0.75, 1))
	if girl:
		_box(model, Vector3(0.44, 0.52, 0.12), hair, Vector3(0, 1.55, -0.17))
		_sph(model, 0.07, Color("#ff7aa8"), Vector3(0.18, 1.9, 0.05))
	for s in [-1.0, 1.0]:
		_sph(model, 0.04, Color("#1a1a1a"), Vector3(0.09 * s, 1.73, 0.21))
	_class_parts()
	# kollar
	arm_l = _pivot(model, Vector3(0.33, 1.42, 0))
	arm_r = _pivot(model, Vector3(-0.33, 1.42, 0))
	for ar in [arm_l, arm_r]:
		_cap(ar, 0.085, 0.55, tunic, Vector3(0, -0.25, 0))
		hand_mats.append(_sph(ar, 0.09, skin, Vector3(0, -0.55, 0)).material_override)
	_weapon()
	# kask, zırh ve kolye taşı (eşya giyilince görünür)
	helmet = _pivot(model, Vector3.ZERO)
	helmet_mats.append(_sph(helmet, 0.28, Color.GRAY, Vector3(0, 1.8, -0.01), Vector3(1, 0.72, 1.06)).material_override)
	var rim := CylinderMesh.new()
	rim.top_radius = 0.3
	rim.bottom_radius = 0.31
	rim.height = 0.06
	helmet_mats.append(_mesh(helmet, rim, Color.GRAY, Vector3(0, 1.76, -0.01)).material_override)
	helmet.visible = false
	armor = _pivot(model, Vector3.ZERO)
	armor_mats.append(_box(armor, Vector3(0.56, 0.46, 0.36), Color.GRAY, Vector3(0, 1.24, 0)).material_override)
	for s in [-1.0, 1.0]:
		armor_mats.append(_sph(armor, 0.14, Color.GRAY, Vector3(0.3 * s, 1.44, 0)).material_override)
	armor.visible = false
	gem = _sph(model, 0.065, Color.WHITE, Vector3(0, 1.4, 0.2))
	gem.visible = false
	# Kutsal Kalkan baloncuğu
	var bs := SphereMesh.new()
	bs.radius = 1.0
	bs.height = 2.0
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(1.0, 0.85, 0.35, 0.22)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bubble = MeshInstance3D.new()
	bubble.mesh = bs
	bubble.material_override = bm
	bubble.position.y = 1.0
	bubble.scale = Vector3(0.9, 1.1, 0.9)
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.visible = false
	add_child(bubble)
	# yerdeki yuvarlak gölge
	add_child(blob_shadow(0.45))


## Sınıfa özel şapka, maske, taç.
var class_hat: Node3D

func _class_parts() -> void:
	class_hat = _pivot(model, Vector3.ZERO)
	match cls:
		"buyucu":
			var brim := CylinderMesh.new()
			brim.top_radius = 0.42
			brim.bottom_radius = 0.42
			brim.height = 0.04
			_mesh(class_hat, brim, Color("#33246e"), Vector3(0, 1.9, 0))
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.24
			cone.height = 0.55
			_mesh(class_hat, cone, Color("#3f2a85"), Vector3(0, 2.17, -0.03)).rotation.x = -0.18
			_mesh(class_hat, _ring_mesh(0.25, 0.03), Color("#e2b33c"), Vector3(0, 1.95, 0))
		"suikastci":
			# yüz maskesi ve başlık bandı
			_box(model, Vector3(0.42, 0.13, 0.2), Color("#7a1f2b"), Vector3(0, 1.63, 0.12))
			_mesh(class_hat, _ring_mesh(0.26, 0.04), Color("#7a1f2b"), Vector3(0, 1.85, -0.02))
			_box(model, Vector3(0.08, 0.6, 0.34), Color("#5a3a22"), Vector3(0.0, 1.2, 0)).rotation.z = 0.7
		"destek":
			# altın taç ve kemer
			_mesh(class_hat, _ring_mesh(0.25, 0.035), Color("#f2c440"), Vector3(0, 1.88, 0))
			_sph(class_hat, 0.05, Color("#6ad7ff"), Vector3(0, 1.9, 0.25))
			_box(model, Vector3(0.53, 0.09, 0.33), Color("#e2b33c"), Vector3(0, 0.93, 0))


func _ring_mesh(r: float, t: float) -> TorusMesh:
	var tm := TorusMesh.new()
	tm.inner_radius = r - t
	tm.outer_radius = r + t
	tm.rings = 24
	tm.ring_segments = 6
	return tm


## Sınıfın silahı: kılıç, asa, iki hançer ya da değnek.
func _weapon() -> void:
	var sw := _pivot(arm_r, Vector3(0, -0.56, 0.02))
	match cls:
		"buyucu", "destek":
			var stick := CylinderMesh.new()
			stick.top_radius = 0.035
			stick.bottom_radius = 0.04
			stick.height = 1.5
			_mesh(sw, stick, Color("#6b4423") if cls == "buyucu" else Color("#e8dcc0"), Vector3(0, 0.3, 0.05))
			if cls == "destek":
				_mesh(sw, _ring_mesh(0.14, 0.025), Color("#e2b33c"), Vector3(0, 1.12, 0.05)).rotation.x = PI / 2
			blade_mats.append(_sph(sw, 0.13 if cls == "buyucu" else 0.1, Color("#7fd0ff") if cls == "buyucu" else Color("#ffe28a"), Vector3(0, 1.12, 0.05)).material_override)
		"suikastci":
			for arm in [arm_r, arm_l]:
				var p: Node3D = sw if arm == arm_r else _pivot(arm_l, Vector3(0, -0.56, 0.02))
				_box(p, Vector3(0.05, 0.05, 0.16), Color("#3a2a1a"), Vector3.ZERO)
				_box(p, Vector3(0.16, 0.04, 0.04), Color("#8d949c"), Vector3(0, 0, 0.09))
				blade_mats.append(_box(p, Vector3(0.06, 0.02, 0.42), Color("#c9d3de"), Vector3(0, 0, 0.32)).material_override)
		_:
			_box(sw, Vector3(0.05, 0.05, 0.22), Color("#5a3a22"), Vector3.ZERO)
			_box(sw, Vector3(0.26, 0.05, 0.06), Color("#e2b33c"), Vector3(0, 0, 0.12))
			blade_mats.append(_box(sw, Vector3(0.07, 0.025, 0.85), Color("#dfe6ee"), Vector3(0, 0, 0.56)).material_override)


func _weapon_default() -> Color:
	match cls:
		"buyucu":
			return Color("#7fd0ff")
		"destek":
			return Color("#ffe28a")
		"suikastci":
			return Color("#c9d3de")
	return Color("#dfe6ee")


## Görünmezken yarı saydam olur.
func set_ghost(on: bool) -> void:
	if on == ghost:
		return
	ghost = on
	for m in mats:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if on else BaseMaterial3D.TRANSPARENCY_DISABLED
		m.albedo_color.a = 0.28 if on else 1.0


static func blob_shadow(r: float) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.01
	cm.radial_segments = 20
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, 0.28)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = sm
	mi.position.y = 0.03
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _process(dt: float) -> void:
	if model == null:
		return
	rotation.y = lerp_angle(rotation.y, facing, minf(1.0, dt * 14.0))
	attack_t = maxf(0.0, attack_t - dt)
	hurt_t = maxf(0.0, hurt_t - dt)
	_flash(hurt_t > 0.0)
	if not alive:
		model.rotation.x = lerpf(model.rotation.x, -PI / 2.0, minf(1.0, dt * 6.0))
		model.position.y = lerpf(model.position.y, 0.25, minf(1.0, dt * 6.0))
		return
	model.rotation.x = lerpf(model.rotation.x, 0.0, minf(1.0, dt * 8.0))
	var sw := 0.0
	if moving:
		walk_t += dt * 11.0
		sw = sin(walk_t) * 0.7
	else:
		walk_t = 0.0
	var k := minf(1.0, dt * 15.0)
	leg_l.rotation.x = lerpf(leg_l.rotation.x, sw, k)
	leg_r.rotation.x = lerpf(leg_r.rotation.x, -sw, k)
	arm_l.rotation.x = lerpf(arm_l.rotation.x, -sw * 0.8, k)
	if attack_t > 0.0:
		var p := 1.0 - attack_t / swing_time
		arm_r.rotation.x = lerpf(-2.8, -0.3, ease(p, 0.4))
		if cls == "suikastci":
			arm_l.rotation.x = lerpf(-0.3, -2.6, ease(p, 0.4))
	else:
		arm_r.rotation.x = lerpf(arm_r.rotation.x, sw * 0.8, k)
	stealth_t = maxf(0.0, stealth_t - dt)
	set_ghost(stealth_t > 0.0)
	shield_t = maxf(0.0, shield_t - dt)
	bubble.visible = shield_t > 0.0
	if bubble.visible:
		bubble.rotation.y += dt
	cast_t = maxf(0.0, cast_t - dt)
	if cast_t > 0.0:
		var cp := 1.0 - cast_t / CAST_TIME
		arm_r.rotation.x = -2.6 + cp * 0.6
		arm_l.rotation.x = -2.6 + cp * 0.6
	hop = maxf(0.0, hop - dt)
	var y := absf(sin(walk_t)) * 0.06
	if hop > 0.0:
		y += sin(hop / 0.5 * PI) * 0.45
	model.position.y = y
	# yetenek animasyonları
	spin_t = maxf(0.0, spin_t - dt)
	dash_t = maxf(0.0, dash_t - dt)
	slam_t = maxf(0.0, slam_t - dt)
	if spin_t > 0.0:
		model.rotation.y = (1.0 - spin_t / SPIN_TIME) * TAU * 2.0
		arm_r.rotation.x = -1.5
	else:
		model.rotation.y = 0.0
	if dash_t > 0.0:
		model.rotation.x = 0.45
		leg_l.rotation.x = -0.8
		leg_r.rotation.x = 0.8
	if slam_t > 0.0:
		var p := 1.0 - slam_t / SLAM_TIME
		model.position.y = sin(p * PI) * 0.9
		arm_r.rotation.x = lerpf(-3.0, -0.2, p)
		arm_l.rotation.x = lerpf(-3.0, -0.2, p)


func revive() -> void:
	alive = true
	stealth_t = 0.0
	shield_t = 0.0
	hp = max_hp()
	mana = max_mana()
	model.rotation.x = 0.0
	model.position.y = 0.0


func _flash(on: bool) -> void:
	if on == flashing:
		return
	flashing = on
	for m in mats:
		m.emission_enabled = on
		m.emission = Color(1, 0.25, 0.2)
		m.emission_energy_multiplier = 0.8
	if not on:
		_apply_glow()


func _gear_col(slot: String, default: Color) -> Color:
	if not gear.has(slot) or int(gear[slot]["rarity"]) == 0:
		return default
	return Items.rarity_color(int(gear[slot]["rarity"]))

func _paint(list: Array, slot: String, default: Color) -> void:
	var c := _gear_col(slot, default)
	var r := int(gear[slot]["rarity"]) if gear.has(slot) else 0
	for m in list:
		m.albedo_color = c
		if r >= 3:
			glow.append([m, 0.7 if r == 4 else 0.3])

## Giyilen eşyaları karakterin üstünde gösterir.
func apply_gear() -> void:
	if model == null:
		return
	glow.clear()
	_paint(blade_mats, "silah", _weapon_default())
	_paint(helmet_mats, "kask", Color("#9aa3ad"))
	_paint(armor_mats, "zirh", Color("#8d949c"))
	_paint(hand_mats, "eldiven", Color("#f2c79b"))
	_paint(boot_mats, "ayakkabi", Color("#5a3a22"))
	_paint([gem.material_override], "kolye", Color("#e8e8e8"))
	helmet.visible = gear.has("kask")
	class_hat.visible = not gear.has("kask")
	armor.visible = gear.has("zirh")
	gem.visible = gear.has("kolye")
	_apply_glow()

func _apply_glow() -> void:
	for m in mats:
		m.emission_enabled = false
	for g in glow:
		var m: StandardMaterial3D = g[0]
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = g[1]


# --- parça yapıcılar ---
func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	return n

func _mesh(parent: Node3D, mesh: Mesh, col: Color, pos: Vector3, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := mat(col)
	mats.append(m)
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	parent.add_child(mi)
	return mi

func _box(parent: Node3D, size: Vector3, col: Color, pos: Vector3) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(parent, b, col, pos)

func _cap(parent: Node3D, r: float, h: float, col: Color, pos: Vector3) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 12
	c.rings = 4
	return _mesh(parent, c, col, pos)

func _sph(parent: Node3D, r: float, col: Color, pos: Vector3, scl := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return _mesh(parent, s, col, pos, scl)
