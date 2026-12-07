extends Node3D
## Ana oyun: dünyayı kurar, girdileri okur, savaşı ve seviye sistemini yönetir.

const SAVE_PATH := "user://kayit.cfg"
const WORLD_R := 120.0
const CAM_OFF := Vector3(0, 8.5, 9.0)
const GOLD := Color("#ffd23f")
const PATH_ANGLES := [0.3, 0.3 + PI / 2, 0.3 + PI, 0.3 + PI * 1.5]

var hero: Hero
var preview := {}
var sel_gender := "erkek"
var monsters: Array[Monster] = []
var grid := {}
var cam: Camera3D
var overlay: Overlay
var playing := false
var dead := false
var saved := {}
var fade_mats: Array[ShaderMaterial] = []
var loots: Array = []
var bag_ui: BagUI
var bag_btn: Button
var ui_open := false
var full_msg_t := 0.0

# yetenekler (kız ve erkek için aynı)
const SKILLS := [
	{"name": "Dönen Kılıç", "lvl": 3, "mana": 20.0, "cd": 5.0},
	{"name": "Atılma", "lvl": 6, "mana": 15.0, "cd": 6.0},
	{"name": "Yer Sarsıntısı", "lvl": 10, "mana": 35.0, "cd": 12.0},
]
var skill_cd := [0.0, 0.0, 0.0]
var dash_t := 0.0
var dash_dir := Vector3.FORWARD
var dash_hit: Array = []
var slam_t := 0.0
var shake := 0.0
const FADE_SHADER := preload("res://fade.gdshader")

# girdi
var joy_index := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO
var atk_touch := -1
var atk_held := false
var atk_cd := 0.0
var pending_hit := -1.0
var save_t := 0.0

# arayüz
var menu: Control
var name_edit: LineEdit
var btn_m: Button
var btn_f: Button
var btn_cont: Button
var death_ui: Control


func _ready() -> void:
	randomize()
	_build_env()
	_build_world()
	_spawn_monsters()
	cam = Camera3D.new()
	cam.fov = 45.0
	cam.far = 260.0
	add_child(cam)
	cam.position = Vector3(1.6, 1.9, 7.4)
	cam.look_at(Vector3(1.6, 1.0, 2.0))
	var ui := CanvasLayer.new()
	add_child(ui)
	overlay = Overlay.new()
	overlay.game = self
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(overlay)
	_load()
	for g in ["erkek", "kiz"]:
		var h := Hero.new()
		h.setup(g, "")
		add_child(h)
		h.position = Vector3(-1.2 if g == "erkek" else 1.2, 0, 2)
		preview[g] = h
	_build_menu(ui)
	_build_death(ui)
	bag_btn = _btn("Çanta", Color("#8a5a2b"))
	bag_btn.anchor_left = 1.0
	bag_btn.anchor_right = 1.0
	bag_btn.offset_left = -220
	bag_btn.offset_right = -36
	bag_btn.offset_top = 18
	bag_btn.offset_bottom = 82
	bag_btn.pressed.connect(open_bag)
	ui.add_child(bag_btn)
	bag_btn.hide()
	bag_ui = BagUI.new()
	bag_ui.game = self
	ui.add_child(bag_ui)
	bag_ui.hide()
	ui.move_child(death_ui, -1)
	_select_gender(str(saved.get("gender", "erkek")))


# ---------------- Ortam ve dünya ----------------
func _build_env() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color("#4f9be0")
	psm.sky_horizon_color = Color("#cfe8f5")
	psm.ground_bottom_color = Color("#4d7a3a")
	psm.ground_horizon_color = Color("#cfe8f5")
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8fa6c8")
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_energy = 0.85
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _inst(mesh: Mesh, col: Color, pos: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Hero.mat(col)
	mi.position = pos
	(parent if parent else self).add_child(mi)
	return mi

func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _disc(r: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.04
	c.radial_segments = 40
	return c


func _build_world() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(340, 340)
	var ground := _inst(pm, Color("#5aa33f"), Vector3.ZERO)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 45:
		var a := randf() * TAU
		var p := Vector3(sin(a), 0, cos(a)) * randf_range(20, 130)
		var d := _inst(_disc(randf_range(4, 10)), Color("#4e9437"), p + Vector3(0, 0.005, 0))
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_inst(_disc(11.0), Color("#b8935a"), Vector3(0, 0.02, 0))
	for a in PATH_ANGLES:
		var mi := _inst(_box(Vector3(3.2, 0.04, 42)), Color("#b08a55"), Vector3(sin(a), 0, cos(a)) * 31.0 + Vector3(0, 0.015, 0))
		mi.rotation.y = a
	# köy evleri ve kuyu
	for i in 4:
		var a := 0.3 + PI / 4 + i * PI / 2
		_house(Vector3(sin(a), 0, cos(a)) * 14.5, a + PI)
	var well := CylinderMesh.new()
	well.top_radius = 1.0
	well.bottom_radius = 1.1
	well.height = 0.9
	_inst(well, Color("#9a9a9a"), Vector3(4, 0.45, -3))
	_inst(_disc(0.85), Color("#3f8fd8"), Vector3(4, 0.92, -3))
	_add_obstacle(Vector2(4, -3), 1.1)
	# yön tabelası
	var na: float = PATH_ANGLES[2]
	var sp := Vector3(sin(na), 0, cos(na)) * 106.0 + Vector3(2.6, 0, 0)
	var post := CylinderMesh.new()
	post.top_radius = 0.1
	post.bottom_radius = 0.12
	post.height = 2.2
	_inst(post, Color("#6b4423"), sp + Vector3(0, 1.1, 0))
	_inst(_box(Vector3(1.6, 0.6, 0.1)), Color("#a77b4a"), sp + Vector3(0, 2.0, 0))
	var lbl := Label3D.new()
	lbl.text = "Karanlık Orman\nSv. 10+  ·  yakında"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 72
	lbl.outline_size = 18
	lbl.pixel_size = 0.012
	lbl.position = sp + Vector3(0, 3.4, 0)
	add_child(lbl)
	_build_nature()


func _house(pos: Vector3, rot: float) -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = rot
	add_child(h)
	_inst(_box(Vector3(4, 2.6, 3.6)), Color("#f3e3c3"), Vector3(0, 1.3, 0), h)
	var roof := PrismMesh.new()
	roof.size = Vector3(4.6, 1.6, 4.1)
	_inst(roof, Color("#b5523b"), Vector3(0, 3.4, 0), h)
	_inst(_box(Vector3(0.9, 1.6, 0.1)), Color("#7a4a2a"), Vector3(0, 0.8, 1.81), h)
	for s in [-1.0, 1.0]:
		_inst(_box(Vector3(0.7, 0.6, 0.1)), Color("#9fd3f2"), Vector3(1.2 * s, 1.6, 1.81), h)
	_add_obstacle(Vector2(pos.x, pos.z), 2.6)


func _near_path(p: Vector2, w: float) -> bool:
	if p.length() < 18.0:
		return true
	for a in PATH_ANGLES:
		var d := Vector2(sin(a), cos(a))
		var along := p.dot(d)
		if along > 8.0 and along < 54.0 and absf(p.cross(d)) < w:
			return true
	return false


func _build_nature() -> void:
	var trunk_x: Array = []
	var crown_x: Array = []
	var crown_c: Array = []
	var pine_x: Array = []
	var pine_c: Array = []
	var greens := [Color("#3f9a3a"), Color("#4fae44"), Color("#2f8a3a"), Color("#5bb84a")]
	var n := 0
	while n < 120:
		var a := randf() * TAU
		var p := Vector2(sin(a), cos(a)) * randf_range(20, 116)
		if _near_path(p, 3.5):
			continue
		var s := randf_range(0.8, 1.3)
		trunk_x.append(Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(p.x, 0.9 * s, p.y)))
		crown_x.append(Transform3D(Basis.from_scale(Vector3(s, s * 1.1, s)), Vector3(p.x, 2.7 * s, p.y)))
		crown_c.append(greens.pick_random())
		_add_obstacle(p, 0.6 * s)
		n += 1
	for i in 300:
		var a := float(i) / 300.0 * TAU + randf() * 0.02
		var r := randf_range(123, 145)
		var p := Vector2(sin(a), cos(a)) * r
		var s := randf_range(1.0, 1.6)
		trunk_x.append(Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(p.x, 0.9 * s, p.y)))
		pine_x.append(Transform3D(Basis.from_scale(Vector3(s, s, s)), Vector3(p.x, 3.0 * s, p.y)))
		pine_c.append(Color("#24663a").lerp(Color("#2f7a40"), randf()))
	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.18
	trunk.bottom_radius = 0.28
	trunk.height = 1.8
	trunk.radial_segments = 8
	_multi(trunk, Color("#7a4f2a"), trunk_x, [], true, true)
	var crown := SphereMesh.new()
	crown.radius = 1.4
	crown.height = 2.6
	crown.radial_segments = 10
	crown.rings = 6
	_multi(crown, Color.WHITE, crown_x, crown_c, true, true)
	var pine := CylinderMesh.new()
	pine.top_radius = 0.0
	pine.bottom_radius = 1.6
	pine.height = 3.8
	pine.radial_segments = 8
	_multi(pine, Color.WHITE, pine_x, pine_c)
	# kayalar
	var rock_x: Array = []
	for i in 60:
		var a := randf() * TAU
		var p := Vector2(sin(a), cos(a)) * randf_range(20, 115)
		if _near_path(p, 3.0):
			continue
		var s := randf_range(0.5, 1.2)
		rock_x.append(Transform3D(Basis.from_euler(Vector3(0, randf() * TAU, 0)).scaled(Vector3(s * 1.2, s * 0.7, s)), Vector3(p.x, 0.2 * s, p.y)))
		_add_obstacle(p, 0.8 * s)
	var rock := SphereMesh.new()
	rock.radius = 0.8
	rock.height = 1.4
	rock.radial_segments = 7
	rock.rings = 4
	_multi(rock, Color("#9b9d98"), rock_x, [])
	# çiçekler ve çimen
	var fl_x: Array = []
	var fl_c: Array = []
	var fcols := [Color("#ff5d5d"), Color("#ffe14d"), Color.WHITE, Color("#c77dff"), Color("#ff9ad5")]
	for i in 900:
		var a := randf() * TAU
		var p := Vector2(sin(a), cos(a)) * randf_range(12, 120)
		fl_x.append(Transform3D(Basis(), Vector3(p.x, 0.12, p.y)))
		fl_c.append(fcols.pick_random())
	var fl := SphereMesh.new()
	fl.radius = 0.12
	fl.height = 0.2
	fl.radial_segments = 6
	fl.rings = 3
	_multi(fl, Color.WHITE, fl_x, fl_c, false)
	var gr_x: Array = []
	for i in 1800:
		var a := randf() * TAU
		var p := Vector2(sin(a), cos(a)) * randf_range(11, 122)
		gr_x.append(Transform3D(Basis.from_euler(Vector3(0, randf() * TAU, 0)), Vector3(p.x, 0.22, p.y)))
	var gr := PrismMesh.new()
	gr.size = Vector3(0.35, 0.45, 0.06)
	_multi(gr, Color("#3f8a30"), gr_x, [], false)


func _multi(mesh: PrimitiveMesh, col: Color, xf: Array, cols: Array, shadows := true, fade := false) -> void:
	if fade:
		var sm := ShaderMaterial.new()
		sm.shader = FADE_SHADER
		sm.set_shader_parameter("base_color", col)
		sm.set_shader_parameter("use_instance_color", cols.size() > 0)
		sm.set_shader_parameter("hero_pos", Vector3(0, -100, 0))
		sm.set_shader_parameter("cam_pos", Vector3(0, -100, 1))
		fade_mats.append(sm)
		mesh.material = sm
	else:
		var m := Hero.mat(col)
		if cols.size() > 0:
			m.vertex_color_use_as_albedo = true
		mesh.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = cols.size() > 0
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		if mm.use_colors:
			mm.set_instance_color(i, cols[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _add_obstacle(c: Vector2, r: float) -> void:
	var key := Vector2i(floori(c.x / 6.0), floori(c.y / 6.0))
	if not grid.has(key):
		grid[key] = []
	grid[key].append([c, r])


## Bir noktayı dünya sınırına ve engellere (ağaç, ev, kaya) göre düzeltir.
func resolve(p: Vector3, r: float) -> Vector3:
	var q := Vector2(p.x, p.z)
	if q.length() > WORLD_R:
		q = q.normalized() * WORLD_R
	var cx := floori(q.x / 6.0)
	var cy := floori(q.y / 6.0)
	for gx in range(cx - 1, cx + 2):
		for gy in range(cy - 1, cy + 2):
			var cell = grid.get(Vector2i(gx, gy))
			if cell == null:
				continue
			for o in cell:
				var c: Vector2 = o[0]
				var rr: float = o[1] + r
				var d := q - c
				if d.length_squared() < rr * rr:
					var l := d.length()
					q = c + (d / l * rr if l > 0.001 else Vector2(rr, 0))
	return Vector3(q.x, p.y, q.y)


func _spawn_monsters() -> void:
	var n := 0
	while n < 70:
		var a := randf() * TAU
		var r := randf_range(24, 112)
		var p := Vector3(sin(a), 0, cos(a)) * r
		var lv := clampi(1 + int((r - 22.0) / 10.0), 1, 10)
		var kinds: Array
		if lv <= 3:
			kinds = ["sumuk", "sumuk", "tavsan"]
		elif lv <= 6:
			kinds = ["tavsan", "mantar", "sumuk"]
		else:
			kinds = ["mantar", "kaplumbaga"]
		var m := Monster.new()
		m.setup(kinds.pick_random(), lv, randf() < 0.07)
		m.home = resolve(p, m.radius)
		m.position = m.home
		m.target = m.home
		add_child(m)
		monsters.append(m)
		n += 1


# ---------------- Oyun döngüsü ----------------
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	if not playing or ui_open:
		return
	_player_update(dt)
	_update_loot(dt)
	for m in monsters:
		m.tick(dt, hero, self)
	cam.position = cam.position.lerp(hero.position + CAM_OFF, minf(1.0, dt * 6.0))
	if shake > 0.0:
		shake -= dt
		cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.6
	for fm in fade_mats:
		fm.set_shader_parameter("hero_pos", hero.position)
		fm.set_shader_parameter("cam_pos", cam.position)
	save_t += dt
	if save_t > 10.0:
		save_t = 0.0
		_save()


func _player_update(dt: float) -> void:
	if dead:
		return
	var mv := joy_vec
	var kx := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var ky := float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if kx != 0.0 or ky != 0.0:
		mv = Vector2(kx, ky).normalized()
	for i in 3:
		skill_cd[i] = maxf(0.0, skill_cd[i] - dt)
	hero.mana = minf(hero.max_mana(), hero.mana + hero.max_mana() * 0.06 * dt)
	if dash_t > 0.0:
		_dash_update(dt)
		return
	if slam_t > 0.0:
		slam_t -= dt
		hero.moving = false
		if slam_t <= 0.0:
			_slam_impact()
		return
	hero.moving = mv.length() > 0.15
	if hero.moving:
		var v := Vector3(mv.x, 0, mv.y) * hero.move_speed() * minf(1.0, mv.length())
		if hero.attack_t > 0.0:
			v *= 0.4
		hero.position = resolve(hero.position + v * dt, 0.45)
		if hero.attack_t <= 0.0:
			hero.facing = atan2(mv.x, mv.y)
	atk_cd -= dt
	if (atk_held or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_J)) and atk_cd <= 0.0:
		try_attack()
	if pending_hit > 0.0:
		pending_hit -= dt
		if pending_hit <= 0.0:
			_do_hit()
	hero.regen_wait -= dt
	if hero.regen_wait <= 0.0 and hero.hp < hero.max_hp():
		hero.hp = minf(hero.max_hp(), hero.hp + hero.max_hp() * 0.03 * dt)


func attack_center() -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	return Vector2(vs.x - 150, vs.y - 150)


func try_attack() -> void:
	if dead or hero.attack_t > 0.0 or hero.busy():
		return
	var best: Monster = null
	var bd := 4.0
	for m in monsters:
		if not m.is_alive():
			continue
		var d := Vector2(m.position.x - hero.position.x, m.position.z - hero.position.z).length()
		if d < bd:
			bd = d
			best = m
	if best != null:
		var dv := best.position - hero.position
		hero.facing = atan2(dv.x, dv.z)
	hero.attack_t = Hero.SWING
	atk_cd = 0.55
	pending_hit = 0.16


func _do_hit() -> void:
	var fwd := Vector3(sin(hero.facing), 0, cos(hero.facing))
	for m in monsters:
		if not m.is_alive():
			continue
		var dv := m.position - hero.position
		dv.y = 0.0
		var d := dv.length()
		if d > 2.2 + m.radius:
			continue
		if d > 0.6 and fwd.dot(dv / d) < 0.25:
			continue
		_hit_monster(m, 1.0)


## Bir yaratığa kahramanın gücüyle vurur. mult: hasar çarpanı.
func _hit_monster(m: Monster, mult: float) -> void:
	var dmg := hero.atk() * mult * randf_range(0.85, 1.15)
	var crit := randf() < hero.crit_chance()
	if crit:
		dmg *= 1.8
	overlay.pop_text(m.position + Vector3(0, m.top_h(), 0), str(int(dmg)) + ("!" if crit else ""), GOLD if crit else Color.WHITE, crit)
	if m.take_damage(dmg, hero.position):
		_monster_killed(m)


# ---------------- Yetenekler ----------------
func skill_center(i: int) -> Vector2:
	var a: float = [PI, PI * 1.25, PI * 1.5][i]
	return attack_center() + Vector2(cos(a), sin(a)) * 150.0


func use_skill(i: int) -> void:
	if dead or ui_open or not playing:
		return
	var sk: Dictionary = SKILLS[i]
	if hero.level < int(sk["lvl"]):
		overlay.notify("%s, Sv. %d'de açılır" % [sk["name"], sk["lvl"]], Color(1, 1, 1, 0.8))
		return
	if skill_cd[i] > 0.0 or hero.busy() or hero.attack_t > 0.0:
		return
	if hero.mana < float(sk["mana"]):
		overlay.notify("Mana yetersiz!", Color("#5b8cff"))
		return
	hero.mana -= float(sk["mana"])
	skill_cd[i] = float(sk["cd"])
	match i:
		0:
			hero.spin_t = Hero.SPIN_TIME
			_ring(hero.position, 3.4, Color("#9fe0ff"), 0.4)
			_area_damage(hero.position, 3.4, 1.4, 0.0)
		1:
			var mv := joy_vec
			if mv.length() > 0.2:
				dash_dir = Vector3(mv.x, 0, mv.y).normalized()
			else:
				dash_dir = Vector3(sin(hero.facing), 0, cos(hero.facing))
			hero.facing = atan2(dash_dir.x, dash_dir.z)
			dash_t = 0.25
			hero.dash_t = 0.25
			dash_hit.clear()
		2:
			slam_t = Hero.SLAM_TIME
			hero.slam_t = Hero.SLAM_TIME


func _area_damage(center: Vector3, r: float, mult: float, stun: float) -> void:
	for m in monsters:
		if not m.is_alive():
			continue
		var d := Vector2(m.position.x - center.x, m.position.z - center.z).length()
		if d > r + m.radius:
			continue
		if stun > 0.0:
			m.stun_t = stun
		_hit_monster(m, mult)


func _dash_update(dt: float) -> void:
	dash_t -= dt
	hero.moving = false
	hero.position = resolve(hero.position + dash_dir * 28.0 * dt, 0.45)
	_burst(hero.position + Vector3(0, 0.6, 0), Color("#cfe8ff"), 3)
	for m in monsters:
		if not m.is_alive() or dash_hit.has(m):
			continue
		var d := Vector2(m.position.x - hero.position.x, m.position.z - hero.position.z).length()
		if d < 1.4 + m.radius:
			dash_hit.append(m)
			_hit_monster(m, 1.2)


func _slam_impact() -> void:
	_ring(hero.position, 5.0, Color("#ffb347"), 0.5)
	_burst(hero.position + Vector3(0, 0.2, 0), Color("#a0784a"), 36)
	shake = 0.35
	_area_damage(hero.position, 5.0, 1.8, 2.0)


func _ring(pos: Vector3, r: float, col: Color, dur: float) -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.85
	tm.outer_radius = 1.0
	tm.rings = 40
	tm.ring_segments = 6
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(col, 0.85)
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = tm
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos + Vector3(0, 0.3, 0)
	mi.scale = Vector3(0.3, 1.0, 0.3)
	add_child(mi)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(r, 1.0, r), dur)
	tw.tween_property(mt, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(mi.queue_free)


func _monster_killed(m: Monster) -> void:
	var gain := m.xp_val
	var diff := hero.level - m.level
	if diff >= 5:
		gain = maxi(1, int(gain * 0.2))
	elif diff >= 3:
		gain = int(gain * 0.6)
	overlay.pop_text(m.position + Vector3(0, m.top_h() + 0.6, 0), "+%d EXP" % gain, Color("#7cc4ff"), false)
	_burst(m.position + Vector3(0, 0.5, 0), GOLD if m.elite else Color("#e8f5c8"), 18)
	_roll_drops(m)
	hero.xp += gain
	var up := false
	while hero.xp >= hero.xp_need():
		hero.xp -= hero.xp_need()
		hero.level += 1
		up = true
	if up:
		hero.hp = hero.max_hp()
		hero.mana = hero.max_mana()
		overlay.level_up(hero.level)
		for sk in SKILLS:
			if int(sk["lvl"]) == hero.level:
				overlay.notify("Yeni yetenek açıldı: %s" % sk["name"], GOLD)
		_burst(hero.position + Vector3(0, 1, 0), GOLD, 50)
		_save()


# ---------------- Eşya düşürme ve toplama ----------------
func _roll_drops(m: Monster) -> void:
	var n := 0
	if m.elite:
		n = 2 if randf() < 0.5 else 1
	elif randf() < 0.28:
		n = 1
	for i in n:
		var p := m.position + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
		_spawn_loot(resolve(p, 0.3), Items.roll(m.level, m.elite))


func _spawn_loot(pos: Vector3, it: Dictionary) -> void:
	var col := Items.rarity_color(int(it["rarity"]))
	var nd := Node3D.new()
	nd.position = pos
	add_child(nd)
	var sack := SphereMesh.new()
	sack.radius = 0.26
	sack.height = 0.46
	var sm := _inst(sack, Color("#9a6a3a"), Vector3(0, 0.3, 0), nd)
	var tie := SphereMesh.new()
	tie.radius = 0.1
	tie.height = 0.2
	var tm := _inst(tie, col, Vector3(0, 0.26, 0), sm)
	tm.material_override.emission_enabled = true
	tm.material_override.emission = col
	var beam := CylinderMesh.new()
	beam.top_radius = 0.05
	beam.bottom_radius = 0.12
	beam.height = 3.0 + int(it["rarity"]) * 0.8
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(col, 0.45)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bi := MeshInstance3D.new()
	bi.mesh = beam
	bi.material_override = bm
	bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bi.position.y = beam.height / 2.0
	nd.add_child(bi)
	loots.append({"node": nd, "sack": sm, "item": it, "t": randf() * 3.0})


func _update_loot(dt: float) -> void:
	full_msg_t -= dt
	for i in range(loots.size() - 1, -1, -1):
		var L: Dictionary = loots[i]
		L["t"] += dt
		var nd: Node3D = L["node"]
		var sk: Node3D = L["sack"]
		sk.position.y = 0.3 + sin(float(L["t"]) * 3.0) * 0.08
		sk.rotation.y += dt
		if float(L["t"]) > 120.0:
			nd.queue_free()
			loots.remove_at(i)
			continue
		var dv := nd.position - hero.position
		dv.y = 0.0
		if dead or dv.length() > 1.3:
			continue
		if hero.bag.size() >= Hero.BAG_SIZE:
			if full_msg_t <= 0.0:
				overlay.notify("Çanta dolu! Bir eşya giy ya da at.", Color("#ff6b6b"))
				full_msg_t = 3.0
			continue
		hero.bag.append(L["item"])
		_announce_item(L["item"], nd.position)
		nd.queue_free()
		loots.remove_at(i)
		update_bag_btn()


func _announce_item(it: Dictionary, pos: Vector3) -> void:
	var r := int(it["rarity"])
	var col := Items.rarity_color(r)
	overlay.notify("%s  ·  %s" % [Items.RARITY_NAMES[r], it["name"]], col)
	if r >= 3:
		_burst(pos + Vector3(0, 0.6, 0), col, 30 if r == 4 else 18)
	if r == 4:
		overlay.banner("EFSANEVİ EŞYA!", it["name"], col)


func update_bag_btn() -> void:
	if hero != null:
		bag_btn.text = "Çanta %d/%d" % [hero.bag.size(), Hero.BAG_SIZE]


func open_bag() -> void:
	if dead or not playing:
		return
	ui_open = true
	joy_index = -1
	joy_vec = Vector2.ZERO
	atk_held = false
	atk_touch = -1
	hero.moving = false
	bag_btn.hide()
	bag_ui.open()


func close_bag() -> void:
	ui_open = false
	bag_ui.hide()
	bag_btn.show()
	_save()


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode >= KEY_1 and ev.keycode <= KEY_3:
		use_skill(ev.keycode - KEY_1)
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_B or ev.keycode == KEY_I):
		if ui_open:
			close_bag()
		else:
			open_bag()


func monster_hits(m: Monster) -> void:
	if dead or dash_t > 0.0:
		return
	var dmg := maxf(1.0, m.atk - hero.defense() * 0.5) * randf_range(0.85, 1.15)
	hero.hp -= dmg
	hero.regen_wait = 4.0
	hero.hurt_t = 0.15
	overlay.pop_text(hero.position + Vector3(0, 2.1, 0), str(int(dmg)), Color("#ff5a5a"), false)
	if hero.hp <= 0.0:
		_die()


func _die() -> void:
	dead = true
	dash_t = 0.0
	slam_t = 0.0
	hero.hp = 0.0
	hero.alive = false
	hero.moving = false
	joy_index = -1
	joy_vec = Vector2.ZERO
	atk_held = false
	death_ui.show()


func _revive() -> void:
	hero.xp = int(hero.xp * 0.9)
	hero.position = Vector3.ZERO
	hero.revive()
	dead = false
	death_ui.hide()
	cam.position = hero.position + CAM_OFF
	_save()


func _burst(pos: Vector3, col: Color, n: int) -> void:
	var p := CPUParticles3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	sm.radial_segments = 6
	sm.rings = 3
	var mt := StandardMaterial3D.new()
	mt.albedo_color = col
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mt
	p.mesh = sm
	p.amount = n
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.9
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -9, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	add_child(p)
	p.position = pos
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)


# ---------------- Dokunma ve klavye ----------------
func _input(ev: InputEvent) -> void:
	if not playing or dead or ui_open:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			for i in 3:
				if ev.position.distance_to(skill_center(i)) < 54.0:
					use_skill(i)
					return
			if ev.position.distance_to(attack_center()) < 95.0:
				atk_touch = ev.index
				atk_held = true
				try_attack()
			elif ev.position.x < get_viewport().get_visible_rect().size.x * 0.5 and joy_index == -1:
				joy_index = ev.index
				joy_origin = ev.position
				joy_vec = Vector2.ZERO
		else:
			if ev.index == joy_index:
				joy_index = -1
				joy_vec = Vector2.ZERO
			if ev.index == atk_touch:
				atk_touch = -1
				atk_held = false
	elif ev is InputEventScreenDrag and ev.index == joy_index:
		var d: Vector2 = ev.position - joy_origin
		joy_vec = d.limit_length(78.0) / 78.0


# ---------------- Menü ----------------
func _style(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(10)
	return sb

func _lbl(t: String, fs: int, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _btn(t: String, col := GOLD) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 62)
	b.add_theme_font_size_override("font_size", 24)
	_paint_btn(b, col)
	return b

func _paint_btn(b: Button, col: Color) -> void:
	b.add_theme_stylebox_override("normal", _style(col))
	b.add_theme_stylebox_override("hover", _style(col.lightened(0.12)))
	b.add_theme_stylebox_override("pressed", _style(col.darkened(0.15)))
	var fc := Color("#1b1400") if col.get_luminance() > 0.5 else Color.WHITE
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fc)


func _build_menu(ui: CanvasLayer) -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(menu)
	var panel := PanelContainer.new()
	var sb := _style(Color(0.07, 0.09, 0.14, 0.88))
	sb.set_corner_radius_all(22)
	sb.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -470
	panel.offset_right = -40
	panel.offset_top = -190
	panel.offset_bottom = 190
	menu.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)
	vb.add_child(_lbl("Karakterini seç", 38, GOLD))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	btn_m = _btn("Erkek")
	btn_f = _btn("Kız")
	for b in [btn_m, btn_f]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(b)
	btn_m.pressed.connect(_select_gender.bind("erkek"))
	btn_f.pressed.connect(_select_gender.bind("kiz"))
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Kahramanının adı"
	name_edit.max_length = 14
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.custom_minimum_size = Vector2(0, 58)
	name_edit.add_theme_font_size_override("font_size", 24)
	name_edit.add_theme_stylebox_override("normal", _style(Color("#1c2333")))
	name_edit.add_theme_stylebox_override("focus", _style(Color("#263049")))
	vb.add_child(name_edit)
	var start := _btn("Maceraya başla", Color("#4cc26b"))
	start.pressed.connect(_start_new)
	vb.add_child(start)
	btn_cont = _btn("Devam et", Color("#3a8ee6"))
	btn_cont.pressed.connect(_continue)
	vb.add_child(btn_cont)
	if str(saved.get("name", "")) != "":
		btn_cont.text = "Devam et: %s (Sv. %d)" % [saved["name"], int(saved["level"])]
	else:
		btn_cont.hide()
	vb.add_child(_lbl("Sol taraf: yürü  ·  Sağdaki tuş: saldır", 16, Color(1, 1, 1, 0.7)))


func _build_death(ui: CanvasLayer) -> void:
	death_ui = Control.new()
	death_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(death_ui)
	var dim := ColorRect.new()
	dim.color = Color(0.25, 0.02, 0.02, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_ui.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_ui.add_child(cc)
	var panel := PanelContainer.new()
	var sb := _style(Color(0.07, 0.09, 0.14, 0.92))
	sb.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(420, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)
	vb.add_child(_lbl("Bayıldın!", 48, Color("#ff6b6b")))
	vb.add_child(_lbl("Köyde uyanacaksın ama EXP'nin biraz azalacak.", 20))
	var b := _btn("Köyde uyan")
	b.pressed.connect(_revive)
	vb.add_child(b)
	death_ui.hide()


func _select_gender(g: String) -> void:
	sel_gender = g
	_paint_btn(btn_m, GOLD if g == "erkek" else Color("#3a4152"))
	_paint_btn(btn_f, GOLD if g == "kiz" else Color("#3a4152"))
	if preview.has(g):
		preview[g].hop = 0.5


func _start_new() -> void:
	var nm := name_edit.text.strip_edges()
	if nm == "":
		nm = "Kahraman"
	_begin(sel_gender, nm, 1, 0, [], {"silah": Items.make("silah", 1, 0)})


func _continue() -> void:
	_begin(str(saved.get("gender", "erkek")), str(saved["name"]), int(saved["level"]), int(saved["xp"]),
		saved.get("bag", []), saved.get("gear", {}))


func _begin(g: String, nm: String, lv: int, x: int, bag: Array, gear: Dictionary) -> void:
	for k in preview:
		if k != g:
			preview[k].queue_free()
	hero = preview[g]
	preview.clear()
	hero.hero_name = nm
	hero.level = lv
	hero.xp = x
	hero.bag = bag
	hero.gear = gear
	hero.apply_gear()
	hero.hp = hero.max_hp()
	hero.mana = hero.max_mana()
	hero.position = Vector3.ZERO
	hero.facing = 0.0
	menu.hide()
	name_edit.release_focus()
	DisplayServer.virtual_keyboard_hide()
	cam.position = hero.position + CAM_OFF
	cam.rotation = Vector3(-atan2(CAM_OFF.y, CAM_OFF.z), 0, 0)
	playing = true
	bag_btn.show()
	update_bag_btn()
	overlay.show_region("Yeşil Çayır", "Seviye 1–10 bölgesi")
	_save()


# ---------------- Kayıt ----------------
func _load() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) == OK:
		saved = {
			"name": cf.get_value("k", "name", ""),
			"gender": cf.get_value("k", "gender", "erkek"),
			"level": cf.get_value("k", "level", 1),
			"xp": cf.get_value("k", "xp", 0),
			"bag": cf.get_value("k", "bag", []),
			"gear": cf.get_value("k", "gear", {}),
		}


func _save() -> void:
	if hero == null or not playing:
		return
	var cf := ConfigFile.new()
	cf.set_value("k", "name", hero.hero_name)
	cf.set_value("k", "gender", hero.gender)
	cf.set_value("k", "level", hero.level)
	cf.set_value("k", "xp", hero.xp)
	cf.set_value("k", "bag", hero.bag)
	cf.set_value("k", "gear", hero.gear)
	cf.save(SAVE_PATH)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save()
