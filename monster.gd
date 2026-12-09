extends Node3D
class_name Monster
## Yaratıklar (Kadim Uyanış): Lav Balçığı, Kristal Tilki, Kök Golemi, Rün Kaplumbağası,
## Gölge Kurdu, İskelet Savaşçı, İskelet Büyücü; boss'lar Magma Titanı ve Kemik Kraliçe.
## (İç adları eski kalır: sumuk, tavsan… görevler ve kayıtlar bozulmasın diye.)

const NAMES := {"sumuk": "Lav Balçığı", "tavsan": "Kristal Tilki", "mantar": "Kök Golemi", "kaplumbaga": "Rün Kaplumbağası",
	"kurt": "Gölge Kurdu", "orumcek": "İskelet Savaşçı", "zmantar": "İskelet Büyücü",
	"kral_sumuk": "Magma Titanı", "kralice": "Kemik Kraliçe",
	"buzkurt": "Buz Kurdu", "trol": "Kar Trolü", "buzruh": "Buz Ruhu", "yeti": "Yeti", "buzdevi": "Buz Devi"}
const HEIGHTS := {"sumuk": 0.9, "tavsan": 1.0, "mantar": 1.5, "kaplumbaga": 1.2, "kurt": 1.2, "orumcek": 1.75, "zmantar": 1.75,
	"kral_sumuk": 1.4, "kralice": 1.85,
	"buzkurt": 1.25, "trol": 2.0, "buzruh": 1.9, "yeti": 2.3, "buzdevi": 2.4}
const BOSSES := {"kral_sumuk": ["sumuk", 3.0, 300], "kralice": ["orumcek", 1.9, 1500], "buzdevi": ["buzkurt", 2.4, 4000]}
const LAVA := [Color("#ff6a1a"), Color("#ff3355"), Color("#ffb020")]

var kind := "sumuk"
var level := 1
var elite := false
var max_hp := 30.0
var hp := 30.0
var atk := 5.0
var xp_val := 5
var aggressive := false
var speed := 2.5
var radius := 0.5
var size_k := 1.0
var display_name := ""

var home := Vector3.ZERO
var camp_c := Vector3.ZERO   # bağlı olduğu avlanma alanının merkezi
var camp_r := 0.0            # alanın yarıçapı (0 = alan yok)
var state := "idle"  # idle, chase, return, dead
var target := Vector3.ZERO
var wait := 0.0
var atk_cd := 0.0
var respawn := 0.0
var anim_t := 0.0
var flash := 0.0
var lunge := 0.0
var stun_t := 0.0
# boss ve zindan
var is_boss := false
var no_respawn := false
var special_cd := 3.0
var stage := 0
var jump_t := 0.0
var jump_from := Vector3.ZERO
var jump_to := Vector3.ZERO
const JUMP_TIME := 1.1
var flashing := false
var model: Node3D
var mats: Array[StandardMaterial3D] = []


func is_alive() -> bool:
	return state != "dead"

func top_h() -> float:
	return float(HEIGHTS[kind]) * size_k


func setup(k: String, lv: int, el: bool) -> void:
	kind = k
	level = lv
	elite = el
	size_k = 1.5 if el else 1.0
	var L := float(lv)
	match k:
		"sumuk":
			max_hp = 20.0 + L * 12.0
			atk = 3.0 + L * 2.0
			speed = 2.2
			radius = 0.5
		"tavsan":
			max_hp = 16.0 + L * 10.0
			atk = 4.0 + L * 2.2
			speed = 3.8
			radius = 0.4
		"mantar":
			max_hp = 30.0 + L * 14.0
			atk = 5.0 + L * 2.5
			speed = 2.4
			radius = 0.5
			aggressive = true
		"kurt":
			max_hp = 40.0 + L * 14.0
			atk = 6.0 + L * 2.6
			speed = 3.4
			radius = 0.55
			aggressive = true
		"orumcek":
			max_hp = 30.0 + L * 11.0
			atk = 7.0 + L * 2.8
			speed = 2.9
			radius = 0.6
			aggressive = true
		"zmantar":
			max_hp = 45.0 + L * 15.0
			atk = 6.0 + L * 2.6
			speed = 2.2
			radius = 0.5
			aggressive = true
		"kral_sumuk":
			max_hp = 900.0 + L * 60.0
			atk = 12.0 + L * 2.5
			speed = 2.4
			radius = 0.5
			aggressive = true
		"kralice":
			max_hp = 2600.0 + L * 80.0
			atk = 18.0 + L * 3.0
			speed = 2.6
			radius = 0.6
			aggressive = true
		"buzkurt":
			max_hp = 42.0 + L * 15.0
			atk = 7.0 + L * 2.7
			speed = 3.6
			radius = 0.55
			aggressive = true
		"trol":
			max_hp = 70.0 + L * 20.0
			atk = 9.0 + L * 3.0
			speed = 2.3
			radius = 0.75
			aggressive = true
		"buzruh":
			max_hp = 38.0 + L * 13.0
			atk = 8.0 + L * 3.1
			speed = 2.7
			radius = 0.55
			aggressive = true
		"yeti":
			max_hp = 80.0 + L * 22.0
			atk = 10.0 + L * 3.2
			speed = 2.8
			radius = 0.8
			aggressive = true
		"buzdevi":
			max_hp = 5200.0 + L * 120.0
			atk = 24.0 + L * 3.4
			speed = 2.5
			radius = 0.7
			aggressive = true
		_:
			max_hp = 50.0 + L * 18.0
			atk = 6.0 + L * 3.0
			speed = 1.6
			radius = 0.7
			aggressive = true
	if BOSSES.has(k):
		is_boss = true
		no_respawn = true
		size_k = float(BOSSES[k][1])
	xp_val = int(6.0 + L * 4.0 * (1.3 if aggressive else 1.0))
	if is_boss:
		xp_val = int(BOSSES[k][2])
	# denge: canavarlar daha dayanıklı (seviye arttıkça can çarpanı büyür), boss biraz daha zor
	if is_boss:
		max_hp *= 1.35
		atk *= 1.1
	else:
		max_hp *= 1.8 + L * 0.05
		atk *= 1.15
	if el:
		max_hp *= 3.0
		atk *= 1.5
		xp_val *= 4
	# denge: canavar EXP'si %35 azaltıldı (seviye atlamak daha yavaş)
	xp_val = maxi(1, int(round(xp_val * 0.65)))
	radius *= size_k
	hp = max_hp
	display_name = ("Elit " if el else "") + str(NAMES[k])
	wait = randf() * 3.0
	_build()


func _build() -> void:
	model = Node3D.new()
	model.scale = Vector3.ONE * size_k
	add_child(model)
	match kind:
		"sumuk":
			_lava_slime(LAVA[level % 3])
		"kral_sumuk":
			_magma_titan()
		"tavsan":
			_crystal_fox()
		"mantar":
			_root_golem()
		"kurt":
			_shadow_wolf()
		"orumcek":
			_skeleton("Skeleton_Warrior", ["Skeleton_Blade", "Skeleton_Shield_Small_A"], Color("#5fd0ff"))
		"zmantar":
			_skeleton("Skeleton_Mage", ["Skeleton_Staff", ""], Color("#c77dff"))
		"kralice":
			_skeleton("Skeleton_Mage", ["Skeleton_Staff", ""], Color("#c77dff"))
			_queen_crown()
		"buzkurt":
			_ice_wolf()
		"trol":
			_snow_troll()
		"buzruh":
			_ice_spirit()
		"yeti":
			_yeti(false)
		"buzdevi":
			_yeti(true)
		_:
			_rune_turtle()
	if elite:
		for m in mats:
			m.emission_enabled = true
			m.emission = Color("#ffcc33")
			m.emission_energy_multiplier = 0.35
	var sh := Hero.blob_shadow(radius + 0.1)
	add_child(sh)


func tick(dt: float, hero: Hero, game) -> void:
	position.y = game.gh(position)   # tepelerde zemine basar
	anim_t += dt
	flash = maxf(0.0, flash - dt)
	lunge = maxf(0.0, lunge - dt)
	_update_flash()
	act_t = maxf(0.0, act_t - dt)
	if state == "dead":
		respawn -= dt
		if ap != null:
			# iskelet önce yere yığılır, sonra kaybolur
			_skel_anim(false)
			if respawn < 8.5:
				model.scale = model.scale.lerp(Vector3.ZERO, minf(1.0, dt * 6.0))
		else:
			model.scale = model.scale.lerp(Vector3.ZERO, minf(1.0, dt * 8.0))
		if respawn <= 0.0:
			_respawn()
		return
	if jump_t > 0.0:
		jump_t -= dt
		var p := clampf(1.0 - jump_t / (JUMP_TIME if jump_from != jump_to else JUMP_TIME * 0.8), 0.0, 1.0)
		position = jump_from.lerp(jump_to, p)
		model.position.y = sin(p * PI) * 3.0
		if jump_t <= 0.0:
			model.position.y = 0.0
			game.shake = 0.4
		return
	if is_boss and state == "chase" and hero.targetable():
		special_cd -= dt
		if special_cd <= 0.0:
			special_cd = randf_range(5.0, 7.0)
			_boss_special(hero, game)
			if jump_t > 0.0:
				return
		if stage == 0 and hp < max_hp * 0.5 or stage == 1 and hp < max_hp * 0.25:
			stage += 1
			var minion: String = BOSSES[kind][0]
			for i in 3:
				var a := i * TAU / 3.0 + randf()
				game.summon(minion, maxi(1, level - 3), position + Vector3(sin(a), 0, cos(a)) * (radius + 1.5))
	if stun_t > 0.0:
		stun_t -= dt
		model.rotation.z = sin(anim_t * 18.0) * 0.12
		return
	model.rotation.z = 0.0
	atk_cd -= dt
	var moving := false
	var to_h := hero.position - position
	to_h.y = 0.0
	var dh := to_h.length()
	if state == "chase":
		if not hero.alive or position.distance_to(home) > (28.0 if is_boss else 20.0) \
				or (camp_r > 0.0 and position.distance_to(camp_c) > camp_r + 3.0):
			state = "return"
		elif hero.stealth_t > 0.0:
			# görünmez kahramanı kaybetti: olduğu yerde dolaşır
			state = "idle"
			target = position
			wait = randf_range(1.0, 2.0)
		elif dh > radius + 1.1:
			moving = _move_to(hero.position, speed * 1.25, dt, game)
		else:
			_face(to_h)
			if atk_cd <= 0.0:
				atk_cd = 1.4
				lunge = 0.25
				_skel_action("Spellcast_Shoot" if kind != "orumcek" else "1H_Melee_Attack_Chop", 0.7)
				game.monster_hits(self)
	elif state == "return":
		hp = minf(max_hp, hp + max_hp * 0.5 * dt)
		moving = _move_to(home, speed * 1.6, dt, game)
		if position.distance_to(home) < 1.0:
			state = "idle"
	else:
		if aggressive and hero.targetable() and dh < (13.0 if is_boss else 6.5) \
				and (camp_r <= 0.0 or hero.position.distance_to(camp_c) < camp_r + 2.0):
			state = "chase"
		wait -= dt
		if wait <= 0.0:
			target = home + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
			if camp_r > 0.0 and target.distance_to(camp_c) > camp_r - 0.8:
				target = camp_c + (target - camp_c).limit_length(camp_r - 0.8)
			wait = randf_range(2.0, 5.0)
		if position.distance_to(target) > 0.3:
			moving = _move_to(target, speed * 0.45, dt, game)
	_animate(moving)


func _boss_special(hero: Hero, game) -> void:
	if kind == "buzdevi" and randf() < 0.5:
		# buz dikenleri: kahramanın çevresinde beş buz çemberi
		for i in 5:
			var off := Vector3.ZERO if i == 0 else Vector3(sin(i * 1.26), 0, cos(i * 1.26)) * 3.2
			game.telegraph(hero.position + off, 2.2, 1.2, atk * 1.2, Color(0.45, 0.85, 1.0))
		return
	if kind == "kral_sumuk" or kind == "buzdevi":
		var col := Color(1.0, 0.2, 0.15) if kind == "kral_sumuk" else Color(0.5, 0.8, 1.0)
		if position.distance_to(hero.position) < radius + 3.0:
			# yakındaysa olduğu yerde zıplayıp yere çarpar
			jump_from = position
			jump_to = position
			jump_t = JUMP_TIME * 0.8
			game.telegraph(position, radius + 3.2, JUMP_TIME * 0.8, atk * 1.4, col)
			return
		# uzaktaysa kahramanın üstüne zıplar
		jump_from = position
		jump_to = game.resolve(Vector3(hero.position.x, 0, hero.position.z), radius)
		jump_t = JUMP_TIME
		game.telegraph(jump_to, 3.8, JUMP_TIME, atk * 1.6, col)
	else:
		# lanet çemberleri (asasını kaldırıp büyü yapar)
		_skel_action("Spellcast_Summon", 1.0)
		for i in 3:
			var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			game.telegraph(hero.position + off, 2.6, 1.3, atk * 1.3, Color(0.75, 0.4, 1.0))


func _move_to(t: Vector3, spd: float, dt: float, game) -> bool:
	var d := t - position
	d.y = 0.0
	var l := d.length()
	if l < 0.05:
		return false
	var np: Vector3 = game.resolve(position + d / l * minf(l, spd * dt), radius)
	var hpos: Vector3 = game.hero.position
	var hv := np - hpos
	hv.y = 0.0
	var minr := radius + 0.45
	if hv.length() < minr and hv.length() > 0.001:
		np = hpos + hv.normalized() * minr
		np.y = 0.0
	position = np
	_face(d)
	return true


func _face(d: Vector3) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), 0.2)


func _animate(moving: bool) -> void:
	if ap != null:
		_skel_anim(moving)
		model.position.z = sin(lunge / 0.25 * PI) * 0.15 if lunge > 0.0 else 0.0
		return
	var y := 0.0
	match kind:
		"sumuk":
			y = absf(sin(anim_t * (8.0 if moving else 3.0))) * (0.3 if moving else 0.08)
		"tavsan":
			# zıplamaz: çapraz bacaklarla tırıs yürür, gövde hafifçe iner kalkar
			var spd := 13.0 if state == "chase" else 9.0
			for L in legs:
				var target_rot: float = sin(anim_t * spd + float(L[1])) * 0.65 if moving else 0.0
				(L[0] as Node3D).rotation.x = lerpf((L[0] as Node3D).rotation.x, target_rot, 0.5)
			y = absf(sin(anim_t * spd)) * 0.035 if moving else 0.0
		"mantar", "zmantar":
			model.rotation.z = sin(anim_t * 8.0) * 0.15 if moving else 0.0
		"kurt":
			y = absf(sin(anim_t * 11.0)) * 0.12 if moving else sin(anim_t * 2.0) * 0.01
		"orumcek":
			y = absf(sin(anim_t * 18.0)) * 0.05 if moving else 0.0
		"buzkurt":
			y = absf(sin(anim_t * 11.0)) * 0.12 if moving else sin(anim_t * 2.0) * 0.01
		"trol", "yeti", "buzdevi":
			y = absf(sin(anim_t * 6.0)) * 0.1 if moving else sin(anim_t * 1.5) * 0.02
			model.rotation.z = sin(anim_t * 6.0) * 0.06 if moving else 0.0
		"buzruh":
			y = 0.35 + sin(anim_t * 2.2) * 0.15   # havada süzülür
			model.rotation.y += 0.02
		_:
			y = sin(anim_t * 2.0) * 0.02
	model.position.y = y * size_k
	model.position.z = sin(lunge / 0.25 * PI) * 0.4 if lunge > 0.0 else 0.0


func take_damage(d: float, from: Vector3) -> bool:
	hp -= d
	flash = 0.12
	if state != "dead":
		state = "chase"
		if act_t <= 0.0 and hp > d:
			_skel_action("Hit_A", 0.3)
	var kb := position - from
	kb.y = 0.0
	if kb.length() > 0.01:
		position += kb.normalized() * 0.3
	if hp <= 0.0:
		hp = 0.0
		stun_t = 0.0
		state = "dead"
		respawn = 1e9 if no_respawn else 10.0
		jump_t = 0.0
		return true
	return false


func _respawn() -> void:
	hp = max_hp
	position = home
	state = "idle"
	model.scale = Vector3.ONE * size_k
	if ap != null:
		_skel_action("Spawn_Ground_Skeletons", 1.2)


func _update_flash() -> void:
	var on := flash > 0.0
	if on == flashing:
		return
	flashing = on
	for m in mats:
		if on:
			m.emission_enabled = true
			m.emission = Color.WHITE
			m.emission_energy_multiplier = 1.0
		elif elite:
			m.emission = Color("#ffcc33")
			m.emission_energy_multiplier = 0.35
		else:
			m.emission_enabled = false


# --- parça yapıcılar ---
func _mesh(mesh: Mesh, col: Color, pos: Vector3, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := Hero.mat(col)
	mats.append(m)
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	(build_parent if build_parent != null else model).add_child(mi)
	return mi

func _crown(pos: Vector3, r: float) -> void:
	var gold := Color("#ffc83a")
	var ring := CylinderMesh.new()
	ring.top_radius = r
	ring.bottom_radius = r
	ring.height = r * 0.5
	_mesh(ring, gold, pos)
	for i in 5:
		var a := i * TAU / 5.0
		var sp := CylinderMesh.new()
		sp.top_radius = 0.0
		sp.bottom_radius = r * 0.3
		sp.height = r * 0.8
		_mesh(sp, gold, pos + Vector3(sin(a) * r * 0.85, r * 0.6, cos(a) * r * 0.85))
	_sph(r * 0.22, Color("#ff3b6b"), pos + Vector3(0, 0.0, r * 1.0))


func _boxm(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _sph(r: float, col: Color, pos: Vector3, scl := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 16
	s.rings = 8
	return _mesh(s, col, pos, scl)

func _eyes(x: float, y: float, z: float, r: float) -> void:
	for s: float in [-1.0, 1.0]:
		_sph(r, Color.WHITE, Vector3(x * s, y, z))
		_sph(r * 0.55, Color("#151515"), Vector3(x * s, y, z + r * 0.7))
		# gözdeki parıltı
		_sph(r * 0.2, Color.WHITE, Vector3(x * s - r * 0.15, y + r * 0.22, z + r * 1.05))


func _mouth(pos: Vector3, w: float, col: Color) -> void:
	_sph(w, col, pos, Vector3(1.0, 0.45, 0.5))


## İki nokta arasında kapsül (bacak parçası).
func _limb(a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = a.distance_to(b) + r * 2.0
	c.radial_segments = 6
	c.rings = 2
	var mi := _mesh(c, col, (a + b) / 2.0)
	var d := (b - a).normalized()
	mi.basis = Basis(Quaternion(Vector3.UP, d))


# ================= Kadim Uyanış yaratıkları =================
## Parlayan parça: mats listesine girmez (vurulunca beyaz yanıp sönme ve elit altını bunu bozmaz).
func _glow(mesh: Mesh, col: Color, pos: Vector3, scl := Vector3.ONE, e := 1.6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = e * 0.5   # fazlası rengi beyaza çevirir
	m.roughness = 0.4
	mi.material_override = m
	mi.position = pos
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.add_child(mi)
	return mi

func _gsph(r: float, col: Color, pos: Vector3, scl := Vector3.ONE, e := 1.6) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	return _glow(s, col, pos, scl, e)

func _cone(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.0
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 6
	c.rings = 1
	return c

## Parçayı bir yöne çevirir (yerel ölçeği koruyarak).
func _point(mi: MeshInstance3D, dir: Vector3, scl := Vector3.ONE) -> void:
	mi.basis = Basis(Quaternion(Vector3.UP, dir.normalized())) * Basis.from_scale(scl)

## Küre yüzeyine eşit dağılmış yönler.
static func _dirs(n: int) -> Array:
	var out: Array = []
	for i in n:
		var y := 1.0 - (i + 0.5) / n * 2.0
		var r := sqrt(1.0 - y * y)
		var a := i * 2.39996
		out.append(Vector3(cos(a) * r, y, sin(a) * r))
	return out


## Lav Balçığı: içi kaynayan lav, üstü çatlak kaya kabuk.
func _lava_slime(lava: Color) -> void:
	var c := Vector3(0, 0.38, 0)
	var e := Vector3(0.5, 0.39, 0.5)
	_gsph(0.47, lava, c, Vector3(1, 0.77, 1), 1.8)
	for d: Vector3 in _dirs(22):
		if d.y < -0.55:
			continue
		var rock := Color("#2e2420").lerp(Color("#4a3a30"), randf())
		var pl := _sph(0.2, rock, c + d * e * 0.98)
		_point(pl, d, Vector3(1, 0.32, 1))
	# gözler ve ağız (parlayan yarıklar)
	for s: float in [-1.0, 1.0]:
		_gsph(0.07, Color("#fff27a"), Vector3(0.15 * s, 0.52, 0.45), Vector3(1.3, 0.75, 0.5), 2.4).rotation.z = 0.35 * s
	_gsph(0.1, lava.lightened(0.2), Vector3(0, 0.36, 0.48), Vector3(1.3, 0.35, 0.4), 2.0)
	# yerde lav damlaları ve üstte kıvılcımlar
	for p in [Vector3(0.42, 0.04, 0.2), Vector3(-0.36, 0.04, 0.28), Vector3(0.1, 0.04, -0.46)]:
		_gsph(0.1, lava, p, Vector3(1, 0.4, 1), 1.4)
	for i in 3:
		_gsph(0.035, Color("#ffd27a"), Vector3(randf_range(-0.25, 0.25), randf_range(0.82, 1.0), randf_range(-0.25, 0.25)), Vector3.ONE, 2.5)


## Magma Titanı: kaya bedenli, lav damarlı dev.
func _magma_titan() -> void:
	var lava := Color("#ff5a14")
	var rock := Color("#2b2320")
	# bacaklar
	for s: float in [-1.0, 1.0]:
		_gsph(0.1, lava, Vector3(0.2 * s, 0.34, 0), Vector3.ONE, 1.6)
		_sph(0.16, rock, Vector3(0.21 * s, 0.16, 0.02), Vector3(1, 1.1, 1.15))
	# gövde: lav çekirdek + kaya plakalar
	var c := Vector3(0, 0.72, 0)
	_gsph(0.36, lava, c, Vector3(1.15, 1, 0.9), 1.8)
	for d: Vector3 in _dirs(20):
		var pl := _sph(0.16, rock.lerp(Color("#463830"), randf()), c + d * Vector3(0.41, 0.36, 0.32))
		_point(pl, d, Vector3(1, 0.35, 1))
	# kafa ve boynuzlar
	_sph(0.17, rock, Vector3(0, 1.1, 0.12), Vector3(1.1, 0.95, 1))
	for s: float in [-1.0, 1.0]:
		_gsph(0.032, Color("#ffb020"), Vector3(0.065 * s, 1.13, 0.28), Vector3(1.4, 0.6, 0.5), 2.6).rotation.z = 0.3 * s
		var horn := _mesh(_cone(0.05, 0.28), Color("#1a1412"), Vector3(0.13 * s, 1.27, 0.08))
		horn.rotation = Vector3(-0.3, 0, -0.6 * s)
	_gsph(0.06, lava.lightened(0.2), Vector3(0, 1.03, 0.25), Vector3(1.4, 0.4, 0.5), 2.0)
	# omuzlar, kollar ve yumruklar (eklemler parlar)
	for s: float in [-1.0, 1.0]:
		_sph(0.19, rock, Vector3(0.5 * s, 0.96, 0), Vector3(1, 0.85, 1))
		_gsph(0.08, lava, Vector3(0.56 * s, 0.76, 0.02), Vector3.ONE, 1.8)
		_sph(0.15, rock, Vector3(0.6 * s, 0.56, 0.04), Vector3(0.9, 1.4, 0.9))
		_gsph(0.07, lava, Vector3(0.6 * s, 0.37, 0.05), Vector3.ONE, 1.8)
		_sph(0.17, rock.lightened(0.05), Vector3(0.61 * s, 0.22, 0.07))
	# sırtta alev dikenleri
	for i in 5:
		var a := (i - 2) * 0.35
		var fl := _glow(_cone(0.06, 0.32), Color("#ff9a2e"), Vector3(sin(a) * 0.32, 1.0 + cos(a) * 0.08, -0.26), Vector3.ONE, 2.0)
		fl.rotation = Vector3(-0.6, 0, -a)


## Kristal Tilki: karlı kürk, sırtında ve kuyruğunda buz kristalleri.
func _crystal_fox() -> void:
	var fur := Color("#e6eef7")
	var dark := Color("#9fb3cc")
	var ice := Color("#7fe8ff")
	_sph(0.3, fur, Vector3(0, 0.42, 0), Vector3(0.8, 0.78, 1.4))
	_sph(0.2, fur, Vector3(0, 0.66, 0.42))
	_sph(0.1, fur, Vector3(0, 0.6, 0.6), Vector3(0.8, 0.7, 1.5))
	_sph(0.03, Color("#151a22"), Vector3(0, 0.63, 0.75))
	for s: float in [-1.0, 1.0]:
		var ear := _mesh(_cone(0.08, 0.26), fur, Vector3(0.11 * s, 0.88, 0.4))
		ear.rotation.z = -0.3 * s
		var inner := _glow(_cone(0.045, 0.17), ice, Vector3(0.11 * s, 0.86, 0.43), Vector3.ONE, 1.0)
		inner.rotation.z = -0.3 * s
		_gsph(0.035, ice, Vector3(0.085 * s, 0.7, 0.57), Vector3(1.2, 0.8, 0.6), 2.4)
		for z in [-0.24, 0.24]:
			# bacak kalçadan döner (yürüme animasyonu için)
			var hip := Node3D.new()
			hip.position = Vector3(0.14 * s, 0.34, z)
			model.add_child(hip)
			legs.append([hip, 0.0 if (s > 0) == (z > 0) else PI])
			build_parent = hip
			var lg := CapsuleMesh.new()
			lg.radius = 0.055
			lg.height = 0.36
			_mesh(lg, dark if z < 0 else fur, Vector3(0, -0.16, 0))
			_sph(0.06, dark, Vector3(0, -0.31, 0.03), Vector3(1, 0.6, 1.3))
			build_parent = null
	# kabarık kuyruk ve ucunda kristal
	var tail := _sph(0.17, fur, Vector3(0, 0.66, -0.52), Vector3(1, 1, 2.4))
	tail.rotation.x = -0.75
	_glow(_cone(0.1, 0.3), ice, Vector3(0, 0.98, -0.78), Vector3.ONE, 1.6).rotation.x = -0.6
	# sırttaki kristaller
	for k in [[0.0, 0.7, 0.15, 0.26, 0.0], [0.07, 0.68, -0.05, 0.2, -0.4], [-0.07, 0.68, -0.05, 0.2, 0.4], [0.0, 0.67, -0.25, 0.3, 0.0]]:
		var cr := _glow(_cone(0.06, k[3]), ice, Vector3(k[0], k[1] + k[3] * 0.4, k[2]), Vector3.ONE, 1.4)
		cr.rotation = Vector3(-0.25, 0, k[4])


## Kök Golemi: yosunlu kütükten beden, yeşil parlayan rünler.
func _root_golem() -> void:
	var bark := Color("#5b3f28")
	var dark := Color("#3e2a1a")
	var moss := Color("#5d8a34")
	var rune := Color("#8dff6a")
	for s: float in [-1.0, 1.0]:
		var lg := CylinderMesh.new()
		lg.top_radius = 0.1
		lg.bottom_radius = 0.14
		lg.height = 0.32
		_mesh(lg, dark, Vector3(0.15 * s, 0.16, 0))
	_sph(0.36, bark, Vector3(0, 0.62, 0), Vector3(1, 1.15, 0.85))
	_sph(0.2, bark, Vector3(0, 1.02, 0.05), Vector3(1, 0.9, 0.9))
	_sph(0.21, moss, Vector3(0, 1.12, 0.02), Vector3(1.05, 0.45, 1))
	for s: float in [-1.0, 1.0]:
		_sph(0.15, moss, Vector3(0.3 * s, 0.9, 0), Vector3(1, 0.55, 1))
		_gsph(0.04, rune, Vector3(0.08 * s, 1.03, 0.21), Vector3(1.4, 0.8, 0.5), 2.4)
		var arm := CapsuleMesh.new()
		arm.radius = 0.09
		arm.height = 0.58
		_mesh(arm, bark, Vector3(0.42 * s, 0.52, 0.02)).rotation.z = 0.22 * s
		_sph(0.11, dark, Vector3(0.49 * s, 0.24, 0.04))
		# dal boynuzlar ve yapraklar
		var tip := Vector3(0.3 * s, 1.44, -0.06)
		_limb(Vector3(0.1 * s, 1.14, 0), tip, 0.03, dark)
		_sph(0.06, moss.lightened(0.15), tip + Vector3(0, 0.04, 0))
		_limb(tip - Vector3(0.08 * s, 0.1, 0), tip + Vector3(0.06 * s, -0.02, 0.08), 0.02, dark)
	# göğüste baklava biçimli rün ve iki yanında noktalar
	_glow(_boxm(Vector3(0.13, 0.13, 0.03)), rune, Vector3(0, 0.68, 0.305), Vector3.ONE, 2.0).rotation.z = PI / 4
	for s: float in [-1.0, 1.0]:
		_gsph(0.025, rune, Vector3(0.14 * s, 0.68, 0.29), Vector3.ONE, 2.0)
	for i in 3:
		_gsph(0.03, rune, Vector3(randf_range(-0.3, 0.3), randf_range(1.2, 1.4), randf_range(-0.2, 0.2)), Vector3.ONE, 2.2)


## Rün Kaplumbağası: taş kabuğunda mavi parlayan rünler ve kristaller.
func _rune_turtle() -> void:
	var shell := Color("#4a4f5c")
	var skin := Color("#6a7380")
	var rune := Color("#59d0ff")
	_sph(0.6, shell, Vector3(0, 0.45, 0), Vector3(1, 0.65, 1.15))
	for p in [Vector3(0, 0.82, 0), Vector3(0.3, 0.7, 0.3), Vector3(-0.3, 0.7, 0.3), Vector3(0.3, 0.7, -0.3), Vector3(-0.3, 0.7, -0.3), Vector3(0, 0.66, 0.5), Vector3(0, 0.66, -0.5)]:
		_sph(0.2, shell.darkened(0.2), p, Vector3(1, 0.35, 1))
		_glow(_boxm(Vector3(0.14, 0.02, 0.03)), rune, p + Vector3(0, 0.07, 0), Vector3.ONE, 1.8).rotation.y = randf() * PI
	for k in [[0.0, 0.9, 0.0, 0.34], [0.14, 0.86, -0.12, 0.24], [-0.15, 0.86, 0.1, 0.22]]:
		_glow(_cone(0.07, k[3]), rune, Vector3(k[0], k[1] + k[3] * 0.45, k[2]), Vector3.ONE, 1.5).rotation = Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
	var rim := CylinderMesh.new()
	rim.top_radius = 0.6
	rim.bottom_radius = 0.62
	rim.height = 0.08
	_mesh(rim, Color("#2e323c"), Vector3(0, 0.26, 0), Vector3(1, 1, 1.15))
	_glow(_boxm(Vector3(1.0, 0.02, 0.02)), rune, Vector3(0, 0.3, 0.68), Vector3.ONE, 1.2)
	_sph(0.22, skin, Vector3(0, 0.4, 0.75))
	for x in [-0.4, 0.4]:
		for z in [-0.4, 0.4]:
			_sph(0.16, skin, Vector3(x, 0.14, z))
	for s: float in [-1.0, 1.0]:
		_gsph(0.045, rune, Vector3(0.09 * s, 0.47, 0.93), Vector3(1.3, 0.8, 0.6), 2.4)


## Gölge Kurdu: kara kürk, mor alevden yele.
func _shadow_wolf() -> void:
	var fur := Color("#24202e")
	var light := Color("#3b3550")
	var flame := Color("#b46bff")
	_sph(0.36, fur, Vector3(0, 0.62, 0), Vector3(0.85, 0.8, 1.6))
	_sph(0.3, light, Vector3(0, 0.55, 0.18), Vector3(0.75, 0.7, 1.2))
	_sph(0.3, fur, Vector3(0, 0.78, 0.38), Vector3(1.05, 1.0, 0.8))
	_sph(0.25, fur, Vector3(0, 0.88, 0.58))
	_mesh(_boxm(Vector3(0.16, 0.14, 0.28)), light, Vector3(0, 0.79, 0.84))
	_sph(0.045, Color("#0c0a10"), Vector3(0, 0.83, 0.99))
	for s: float in [-1.0, 1.0]:
		var ear := _mesh(_cone(0.08, 0.22), fur, Vector3(0.13 * s, 1.12, 0.52))
		ear.rotation.z = -0.25 * s
		_gsph(0.045, Color("#e2b8ff"), Vector3(0.1 * s, 0.94, 0.79), Vector3(1.3, 0.8, 0.6), 2.8)
		var fang := _mesh(_cone(0.018, 0.07), Color.WHITE, Vector3(0.05 * s, 0.7, 0.94))
		fang.rotation.x = PI
		for z in [-0.35, 0.35]:
			var lg := CapsuleMesh.new()
			lg.radius = 0.075
			lg.height = 0.52
			_mesh(lg, fur, Vector3(0.17 * s, 0.25, z))
			_sph(0.08, Color("#141018"), Vector3(0.17 * s, 0.03, z + 0.04), Vector3(1, 0.6, 1.3))
	# boyundan kuyruğa uzanan alev yele
	for i in 9:
		var t := float(i) / 8.0
		var p := Vector3(0, 1.0 - t * 0.12, 0.5 - t * 0.9)
		var h := 0.34 - absf(t - 0.25) * 0.2
		var fl := _glow(_cone(0.07, h), flame, p + Vector3(0, h * 0.35, 0), Vector3.ONE, 1.6 + 0.6 * (i % 2))
		fl.rotation.x = -0.5
	var tail := _sph(0.1, fur, Vector3(0, 0.74, -0.66), Vector3(1, 1, 3.6))
	tail.rotation.x = -0.5
	_glow(_cone(0.09, 0.3), flame, Vector3(0, 0.95, -1.0), Vector3.ONE, 2.0).rotation.x = -1.0


# ================= Karlı Dağlar yaratıkları =================
## Buz Kurdu: kar beyazı kürk, sırtında buz kristallerinden yele.
func _ice_wolf() -> void:
	var fur := Color("#e4ecf6")
	var light := Color("#b9c9dc")
	var ice := Color("#7fe0ff")
	_sph(0.36, fur, Vector3(0, 0.62, 0), Vector3(0.85, 0.8, 1.6))
	_sph(0.3, light, Vector3(0, 0.55, 0.18), Vector3(0.75, 0.7, 1.2))
	_sph(0.32, fur, Vector3(0, 0.8, 0.38), Vector3(1.1, 1.0, 0.85))
	_sph(0.25, fur, Vector3(0, 0.9, 0.6))
	_mesh(_boxm(Vector3(0.16, 0.14, 0.28)), light, Vector3(0, 0.81, 0.86))
	_sph(0.045, Color("#1a2230"), Vector3(0, 0.85, 1.01))
	for s: float in [-1.0, 1.0]:
		var ear := _mesh(_cone(0.08, 0.22), fur, Vector3(0.13 * s, 1.14, 0.54))
		ear.rotation.z = -0.25 * s
		_gsph(0.045, ice, Vector3(0.1 * s, 0.96, 0.81), Vector3(1.3, 0.8, 0.6), 2.8)
		var fang := _mesh(_cone(0.018, 0.07), Color.WHITE, Vector3(0.05 * s, 0.72, 0.96))
		fang.rotation.x = PI
		for z in [-0.35, 0.35]:
			var lg := CapsuleMesh.new()
			lg.radius = 0.075
			lg.height = 0.52
			_mesh(lg, fur, Vector3(0.17 * s, 0.25, z))
			_sph(0.08, Color("#8aa0b8"), Vector3(0.17 * s, 0.03, z + 0.04), Vector3(1, 0.6, 1.3))
	for i in 8:   # buz kristali yele
		var t := float(i) / 7.0
		var p := Vector3(0, 1.02 - t * 0.12, 0.5 - t * 0.9)
		var h := 0.36 - absf(t - 0.25) * 0.22
		var cr := _glow(_cone(0.06, h), ice, p + Vector3(0, h * 0.35, 0), Vector3.ONE, 1.4)
		cr.rotation = Vector3(-0.45, 0, (0.25 if i % 2 else -0.25))
	var tail := _sph(0.11, fur, Vector3(0, 0.74, -0.66), Vector3(1, 1, 3.4))
	tail.rotation.x = -0.5
	_glow(_cone(0.08, 0.3), ice, Vector3(0, 0.95, -1.0), Vector3.ONE, 1.6).rotation.x = -1.0


## Kar Trolü: kambur, iri; mavi-gri deri, beyaz kürk omuzluk, dişler ve buz sopası.
func _snow_troll() -> void:
	var skin := Color("#7f97a8")
	var dark := Color("#5a6e7e")
	var fur := Color("#eef3f8")
	_sph(0.55, skin, Vector3(0, 1.05, 0), Vector3(1.05, 1.0, 0.85))          # gövde
	_sph(0.45, skin.lightened(0.08), Vector3(0, 0.85, 0.15), Vector3(0.9, 0.8, 0.7))   # göbek
	_sph(0.58, fur, Vector3(0, 1.4, -0.05), Vector3(1.25, 0.55, 1.0))         # kürk omuzluk
	_sph(0.27, skin, Vector3(0, 1.62, 0.32), Vector3(1, 0.9, 1))               # baş
	_sph(0.16, dark, Vector3(0, 1.55, 0.55), Vector3(1.2, 0.7, 0.9))           # burun-ağız
	for s: float in [-1.0, 1.0]:
		_gsph(0.045, Color("#ffd36a"), Vector3(0.11 * s, 1.7, 0.53), Vector3(1.3, 0.8, 0.6), 2.2)
		var tusk := _mesh(_cone(0.04, 0.16), Color("#f4ecd8"), Vector3(0.1 * s, 1.56, 0.66))
		tusk.rotation.x = -0.4
		var ear := _mesh(_cone(0.07, 0.2), skin, Vector3(0.26 * s, 1.7, 0.3))
		ear.rotation.z = -1.2 * s
		# kalın kollar (yere kadar sarkar)
		_limb(Vector3(0.62 * s, 1.35, 0.05), Vector3(0.72 * s, 0.7, 0.2), 0.15, skin)
		_limb(Vector3(0.72 * s, 0.7, 0.2), Vector3(0.7 * s, 0.25, 0.3), 0.14, skin)
		_sph(0.17, dark, Vector3(0.7 * s, 0.2, 0.32))
		# kısa bacaklar
		_limb(Vector3(0.28 * s, 0.6, 0), Vector3(0.3 * s, 0.12, 0.05), 0.15, dark)
		_sph(0.17, dark, Vector3(0.3 * s, 0.08, 0.12), Vector3(1, 0.6, 1.3))
	# sağ elde buz sopası
	_limb(Vector3(0.72, 0.25, 0.35), Vector3(0.75, 1.0, 0.75), 0.06, Color("#5a4030"))
	for i in 4:
		var cr := _glow(_cone(0.08, 0.32), Color("#8fe6ff"), Vector3(0.75 + randf_range(-0.08, 0.08), 1.0 + i * 0.06, 0.78), Vector3.ONE, 1.2)
		cr.rotation = Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))


## Buz Ruhu: havada süzülen kristal küme, içinde parlayan çekirdek.
func _ice_spirit() -> void:
	var ice := Color("#9ae8ff")
	var deep := Color("#3a7fd0")
	_gsph(0.26, Color("#e8fbff"), Vector3(0, 1.2, 0), Vector3.ONE, 2.6)      # çekirdek
	_gsph(0.4, deep, Vector3(0, 1.2, 0), Vector3.ONE, 0.6).transparency = 0.55
	for d in _dirs(14):
		var dir: Vector3 = d
		var cr := _glow(_cone(0.09, 0.55 + randf() * 0.3), ice, Vector3(0, 1.2, 0) + dir * 0.42, Vector3.ONE, 1.2)
		_point(cr, dir)
	for s: float in [-1.0, 1.0]:   # yörüngede dönen parçalar
		_glow(_cone(0.07, 0.3), ice, Vector3(0.75 * s, 1.0, 0.2), Vector3.ONE, 1.6).rotation.z = 0.6 * s
	for s: float in [-1.0, 1.0]:
		_gsph(0.05, Color.WHITE, Vector3(0.09 * s, 1.26, 0.24), Vector3(1.2, 0.7, 0.5), 3.0)
	# altında uçuşan kar kuyruğu
	for i in 4:
		_gsph(0.12 - i * 0.025, ice.lightened(0.3), Vector3(0, 0.75 - i * 0.18, -0.05 * i), Vector3.ONE, 1.0)


## Yeti (ve Buz Devi): kaba beyaz kürk, mavi yüz, boynuzlar. Dev olanın buz zırhı ve tacı var.
func _yeti(giant: bool) -> void:
	var fur := Color("#f2f5fa") if not giant else Color("#d8e6f4")
	var shade := Color("#c4d0de")
	var face := Color("#6f8fb8") if not giant else Color("#4a6fa8")
	var ice := Color("#86e4ff")
	_sph(0.6, fur, Vector3(0, 1.15, 0), Vector3(1.1, 1.15, 0.9))               # gövde
	_sph(0.42, shade, Vector3(0, 1.0, 0.25), Vector3(1, 1.1, 0.6))
	_sph(0.34, fur, Vector3(0, 1.85, 0.12))                                   # baş
	_sph(0.22, face, Vector3(0, 1.8, 0.36), Vector3(1.1, 1.0, 0.6))           # yüz
	_mouth(Vector3(0, 1.7, 0.47), 0.1, Color("#1c2230"))
	for s: float in [-1.0, 1.0]:
		_gsph(0.045, Color("#bff4ff") if not giant else Color("#ff4f6a"), Vector3(0.09 * s, 1.87, 0.47), Vector3(1.3, 0.8, 0.6), 2.6)
		var horn := _mesh(_cone(0.07, 0.35), Color("#e8dcc0"), Vector3(0.28 * s, 2.1, 0.05))
		horn.rotation.z = -0.7 * s
		# kollar
		_limb(Vector3(0.62 * s, 1.55, 0.05), Vector3(0.82 * s, 0.95, 0.15), 0.17, fur)
		_limb(Vector3(0.82 * s, 0.95, 0.15), Vector3(0.8 * s, 0.45, 0.3), 0.16, fur)
		_sph(0.19, face.darkened(0.2), Vector3(0.8 * s, 0.38, 0.32))
		# bacaklar
		_limb(Vector3(0.3 * s, 0.65, 0), Vector3(0.32 * s, 0.12, 0.05), 0.19, fur)
		_sph(0.2, face.darkened(0.3), Vector3(0.32 * s, 0.08, 0.14), Vector3(1, 0.55, 1.4))
		# kürk püskülleri
		for i in 3:
			_sph(0.13, shade, Vector3(0.55 * s, 1.0 - i * 0.18, -0.25), Vector3(0.8, 1.2, 0.8))
	if giant:
		# buz omuzluklar, göğüs kristali, buz tacı ve dikenler
		for s: float in [-1.0, 1.0]:
			_glow(_sph_mesh(0.28), ice, Vector3(0.6 * s, 1.62, 0), Vector3(1.1, 0.7, 1.1), 1.0)
			for k in 3:
				var sp := _glow(_cone(0.08, 0.4 - k * 0.07), ice, Vector3(0.6 * s + 0.1 * s * k, 1.85, -0.1 + k * 0.12), Vector3.ONE, 1.4)
				sp.rotation.z = -0.5 * s
		_glow(_boxm(Vector3(0.22, 0.22, 0.08)), ice, Vector3(0, 1.25, 0.55), Vector3.ONE, 2.0).rotation.z = PI / 4
		for i in 6:
			var a := i * TAU / 6.0
			var c := _glow(_cone(0.06, 0.3 + (0.15 if i % 2 == 0 else 0.0)), ice, Vector3(sin(a) * 0.26, 2.22, 0.12 + cos(a) * 0.26), Vector3.ONE, 1.8)
			c.rotation = Vector3(cos(a) * 0.25, 0, -sin(a) * 0.25)
		for i in 5:   # sırtta buz kristalleri
			var cr := _glow(_cone(0.1, 0.5 + randf() * 0.3), ice, Vector3(randf_range(-0.35, 0.35), 1.5 + randf() * 0.3, -0.45), Vector3.ONE, 1.3)
			cr.rotation = Vector3(-0.7, 0, randf_range(-0.5, 0.5))


func _sph_mesh(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 12
	s.rings = 6
	return s


# ---------------- İskeletler (animasyonlu KayKit modelleri) ----------------
const SKEL_SCALE := 0.78
var build_parent: Node3D      # parçalar geçici olarak buraya eklenir (ör. kafa kemiği)
var legs: Array = []          # [kalça düğümü, adım evresi] (tilki yürür)
var rig: Node3D
var ap: AnimationPlayer
var cur_anim := ""
var act_t := 0.0             # saldırı/vurulma animasyonu bitene kadar

func _skeleton(file: String, items: Array, eye_col: Color) -> void:
	rig = load("res://models/skeletons/%s.glb" % file).instantiate()
	rig.scale = Vector3.ONE * SKEL_SCALE
	model.add_child(rig)
	var sk: Skeleton3D = rig.find_child("Skeleton3D", true, false)
	for i in 2:
		if items[i] == "":
			continue
		var att := BoneAttachment3D.new()
		att.bone_name = "handslot.r" if i == 0 else "handslot.l"
		sk.add_child(att)
		att.add_child(load("res://models/skeletons/%s.gltf" % items[i]).instantiate())
	_skel_mats(rig, eye_col)
	ap = rig.find_child("AnimationPlayer", true, false)
	_play("Idle")
	if file == "Skeleton_Mage":
		# asanın ucunda büyü ışığı
		var hand := BoneAttachment3D.new()
		hand.bone_name = "handslot.r"
		sk.add_child(hand)
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.12
		sm.height = 0.24
		orb.mesh = sm
		var om := StandardMaterial3D.new()
		om.albedo_color = eye_col
		om.emission_enabled = true
		om.emission = eye_col
		om.emission_energy_multiplier = 1.2
		orb.material_override = om
		orb.position = Vector3(0, 1.05, 0)
		hand.add_child(orb)


## İskeletin malzemelerini kopyalar (vurulunca yanıp sönsün diye); gözler renkli parlar.
func _skel_mats(n: Node, eye_col: Color) -> void:
	if n is MeshInstance3D and n.mesh != null:
		for i in n.mesh.get_surface_count():
			var m0 = n.get_surface_override_material(i)
			if m0 == null:
				m0 = n.mesh.surface_get_material(i)
			if not (m0 is StandardMaterial3D):
				continue
			var m: StandardMaterial3D = m0.duplicate()
			if str(n.name).ends_with("_Eyes"):
				m.albedo_texture = null
				m.albedo_color = eye_col
				m.emission_enabled = true
				m.emission = eye_col
				m.emission_energy_multiplier = 1.5
			else:
				mats.append(m)
			n.set_surface_override_material(i, m)
	for c in n.get_children():
		_skel_mats(c, eye_col)


func _play(a: String, blend := 0.2, spd := 1.0) -> void:
	if ap == null or cur_anim == a:
		return
	cur_anim = a
	ap.play(a, blend, spd)


## İskelet animasyonu: dolaşma, koşma, saldırı, ölüm.
func _skel_anim(moving: bool) -> void:
	if state == "dead":
		_play("Death_C_Skeletons", 0.1)
		return
	if act_t > 0.0:
		return
	if moving:
		_play("Running_B" if state == "chase" else "Walking_D_Skeletons", 0.2, 1.1 if state == "chase" else 0.9)
	else:
		_play("Idle_Combat" if state == "chase" else "Idle")


func _skel_action(a: String, dur: float) -> void:
	if ap == null:
		return
	cur_anim = ""
	_play(a, 0.08, ap.get_animation(a).length / dur)
	act_t = dur


## Kemik Kraliçe: şapka yerine kafasına bağlı altın taç ve mor ruh dikenleri.
func _queen_crown() -> void:
	var sk: Skeleton3D = rig.find_child("Skeleton3D", true, false)
	var hat := rig.find_child("Skeleton_Mage_Hat", true, false)
	if hat != null:
		hat.queue_free()
	var att := BoneAttachment3D.new()
	att.bone_name = "head"
	sk.add_child(att)
	build_parent = att
	_crown(Vector3(0, 0.98, 0.02), 0.36)
	build_parent = null
	for i in 7:
		var a := (i - 3) * 0.42
		var sp := MeshInstance3D.new()
		sp.mesh = _cone(0.07, 0.55 - absf(i - 3) * 0.08)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("#c77dff")
		m.emission_enabled = true
		m.emission = Color("#c77dff")
		m.emission_energy_multiplier = 0.8
		sp.material_override = m
		sp.position = Vector3(sin(a) * 0.5, 0.75 + cos(a) * 0.35, -0.35)
		sp.rotation = Vector3(-0.5, 0, -a * 0.9)
		att.add_child(sp)
