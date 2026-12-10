extends Node3D
# Ada: Taştan Uzaya — ana oyun. Dünya, kurallar, hayatta kalma, üretim, çağlar, kayıt.

const D = preload("res://data.gd")
const Terrain = preload("res://terrain.gd")
const Player = preload("res://player.gd")
const Animal = preload("res://animal.gd")
const Builds = preload("res://builds.gd")
const Hud = preload("res://hud.gd")

const SAVE := "user://ada_kayit.cfg"
const DAY_LEN := 420.0
const CAM_OFF := Vector3(0, 10.5, 8.5)
const REACH := 2.0

var terrain: Terrain
var player: Player
var hud: Hud
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var water_mat: StandardMaterial3D

# oyuncu durumu
var inv := {}
var era := 0
var tool := 0
var cloth := 0
var boat := 0
var level := 1
var xp := 0
var hp := 100.0
var maxhp := 100.0
var stamina := 100.0
var maxst := 100.0
var food := 80.0
var water := 80.0
var day_t := 0.08
var play_time := 0.0
var launched := false

var resources: Array = []   # {kind, node, pos, hp, alive, timer}
var buildings: Array = []   # {id, pos, rot, node}
var animals: Array = []
var spawn_groups: Array = []
var spawn_timer := 0.0

var target := {}
var act_cd := 0.0
var on_boat := false
var riding = null
var player_dead := false
var dead_t := 0.0
var paused_world := true
var cam_zoom := 1.0
var start_pos := Vector2(0, 60)
var save_t := 0.0
var msg_cd := 0.0
var cold_msg_t := 0.0
var launching := false
var launch_t := 0.0
var rocket_node: Node3D
var pet_names := ["Pamuk", "Karabaş", "Boncuk", "Tarçın", "Fındık", "Zeytin", "Duman", "Paşa"]

func _ready():
	randomize()
	terrain = Terrain.new()
	_make_env()
	_make_world()
	player = Player.new()
	add_child(player)
	start_pos = _find_start()
	player.position = Vector3(start_pos.x, terrain.height(start_pos.x, start_pos.y), start_pos.y)
	cam = Camera3D.new()
	cam.fov = 50
	cam.far = 600
	add_child(cam)
	_update_cam(1.0)
	_place_resources()
	_make_spawn_groups()
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	hud.show_menu(FileAccess.file_exists(SAVE))

# ---------------------------------------------------------------- dünya
func _make_env():
	var we := WorldEnvironment.new()
	env = Environment.new()
	sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.15
	env.fog_enabled = true
	env.fog_density = 0.0025
	env.fog_light_color = Color(0.7, 0.8, 0.9)
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.6
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 60.0
	add_child(sun)

func _make_world():
	var mi := MeshInstance3D.new()
	mi.mesh = terrain.build_mesh()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	mi.material_override = m
	add_child(mi)
	var wm := PlaneMesh.new()
	wm.size = Vector2(1200, 1200)
	var wi := MeshInstance3D.new()
	wi.mesh = wm
	water_mat = StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.12, 0.5, 0.7, 0.72)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.08
	water_mat.metallic = 0.3
	wi.material_override = water_mat
	wi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wi)
	# derin deniz tabanı
	var fl := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(1200, 1200)
	fl.mesh = fm
	fl.position.y = -7.5
	fl.material_override = Player.mat(Color(0.05, 0.2, 0.32))
	add_child(fl)

func _find_start() -> Vector2:
	for z in range(90, 0, -1):
		if terrain.height(4.0, float(z)) > 0.6:
			return Vector2(4.0, float(z) - 3.0)
	return Vector2(0, 50)

func _rand_point(rng: RandomNumberGenerator, center: Vector2, rmin: float, rmax: float, hmin: float, hmax: float) -> Vector2:
	for i in 60:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf_range(rmin * rmin / (rmax * rmax), 1.0)) * rmax
		var p := center + Vector2(cos(a), sin(a)) * r
		var h: float = terrain.height(p.x, p.y)
		if h >= hmin and h <= hmax:
			var ok := true
			for res in resources:
				if res["pos"].distance_to(p) < 1.6:
					ok = false
					break
			if ok and p.distance_to(start_pos) > 3.0:
				return p
	return Vector2.INF

func _add_res(rng: RandomNumberGenerator, kind: String, count: int, center: Vector2, rmin: float, rmax: float, hmin := 0.4, hmax := 30.0):
	for i in count:
		var p := _rand_point(rng, center, rmin, rmax, hmin, hmax)
		if p == Vector2.INF:
			continue
		var n: Node3D = Builds.resource(kind, rng)
		n.position = Vector3(p.x, terrain.height(p.x, p.y), p.y)
		add_child(n)
		resources.append({"kind": kind, "node": n, "pos": p, "hp": D.RES[kind]["hp"], "alive": true, "timer": 0.0})

func _place_resources():
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var C := Vector2.ZERO
	# ana ada
	_add_res(rng, "cakil", 40, C, 0, 66, 0.4, 9)
	_add_res(rng, "dal", 40, C, 0, 66, 1.2, 9)
	_add_res(rng, "ot", 45, C, 0, 66, 1.2, 8)
	_add_res(rng, "cali", 24, C, 0, 64, 1.5, 7)
	_add_res(rng, "cakmak", 14, C, 0, 64, 2.5, 12)
	_add_res(rng, "kil", 12, terrain.LAKE, 9, 16, 0.2, 4)
	_add_res(rng, "agac", 50, Vector2(30, -30), 0, 30, 1.5, 10)
	_add_res(rng, "agac", 35, C, 0, 66, 1.8, 10)
	_add_res(rng, "palmiye", 30, C, 45, 74, 0.3, 1.4)
	_add_res(rng, "kum", 14, C, 45, 74, 0.2, 1.0)
	_add_res(rng, "kaya", 24, C, 0, 66, 2.0, 18)
	_add_res(rng, "demir", 12, terrain.MOUNT, 4, 20, 5, 30)
	_add_res(rng, "komur", 12, terrain.MOUNT, 4, 20, 4, 30)
	# küçük adalar
	var isl: Dictionary = terrain.island("bakir")
	_add_res(rng, "bakir", 10, isl["c"], 0, 16, 0.8)
	_add_res(rng, "kalay", 8, isl["c"], 0, 16, 0.8)
	_add_res(rng, "agac", 8, isl["c"], 0, 15, 1.5)
	_add_res(rng, "ot", 6, isl["c"], 0, 15, 1.0)
	_add_res(rng, "cali", 5, isl["c"], 0, 15, 1.0)
	isl = terrain.island("palmiye")
	_add_res(rng, "palmiye", 12, isl["c"], 0, 11, 0.3)
	_add_res(rng, "cali", 6, isl["c"], 0, 10, 0.6)
	_add_res(rng, "kum", 5, isl["c"], 0, 11, 0.2)
	isl = terrain.island("petrol")
	_add_res(rng, "petrol", 10, isl["c"], 0, 15, 0.5)
	_add_res(rng, "kum", 8, isl["c"], 0, 16, 0.2)
	_add_res(rng, "palmiye", 6, isl["c"], 8, 17, 0.3, 1.5)
	isl = terrain.island("kristal")
	_add_res(rng, "kuvars", 12, isl["c"], 0, 13, 0.6)
	_add_res(rng, "kaya", 5, isl["c"], 0, 13, 0.6)
	_add_res(rng, "ot", 4, isl["c"], 0, 13, 0.6)
	isl = terrain.island("titanyum")
	_add_res(rng, "titanyum", 12, isl["c"], 0, 14, 0.6)
	_add_res(rng, "kaya", 6, isl["c"], 0, 14, 0.6)
	_add_res(rng, "demir", 4, isl["c"], 0, 14, 0.6)
	isl = terrain.island("volkan")
	_add_res(rng, "uranyum", 8, isl["c"], 5, 18, 0.6)
	_add_res(rng, "komur", 8, isl["c"], 5, 19, 0.6)
	_add_res(rng, "kaya", 6, isl["c"], 5, 19, 0.6)

func _make_spawn_groups():
	var mk := func(kind: String, n: int, c: Vector2, r: float, hmin: float, hmax: float):
		spawn_groups.append({"kind": kind, "n": n, "c": c, "r": r, "hmin": hmin, "hmax": hmax})
	mk.call("tavsan", 8, Vector2(5, 20), 45.0, 1.2, 9.0)
	mk.call("dodo", 6, Vector2(0, 10), 50.0, 1.2, 9.0)
	mk.call("domuz", 5, Vector2(20, -20), 45.0, 1.2, 10.0)
	mk.call("yengec", 6, Vector2.ZERO, 72.0, 0.2, 1.0)
	mk.call("otcul", 2, Vector2(35, 30), 22.0, 1.2, 9.0)
	mk.call("yirtici", 3, terrain.MOUNT, 18.0, 3.0, 30.0)
	for id in ["bakir", "palmiye"]:
		var isl: Dictionary = terrain.island(id)
		mk.call("yengec", 3, isl["c"], isl["r"], 0.2, 1.2)
	mk.call("domuz", 2, terrain.island("bakir")["c"], 14.0, 1.0, 30.0)
	mk.call("dodo", 2, terrain.island("palmiye")["c"], 9.0, 0.5, 30.0)
	mk.call("yirtici", 2, terrain.island("petrol")["c"], 14.0, 0.5, 30.0)
	mk.call("yirtici", 2, terrain.island("kristal")["c"], 12.0, 0.5, 30.0)
	mk.call("otcul", 1, terrain.island("kristal")["c"], 10.0, 0.5, 30.0)
	mk.call("yirtici", 3, terrain.island("titanyum")["c"], 14.0, 0.5, 30.0)
	mk.call("dev", 1, terrain.island("volkan")["c"], 14.0, 1.0, 30.0)
	mk.call("yirtici", 2, terrain.island("volkan")["c"], 18.0, 0.5, 30.0)
	for gi in spawn_groups.size():
		for i in spawn_groups[gi]["n"]:
			_spawn(gi, true)

func _spawn(gi: int, initial := false):
	var sg: Dictionary = spawn_groups[gi]
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 30:
		var a := rng.randf() * TAU
		var p: Vector2 = sg["c"] + Vector2(cos(a), sin(a)) * sqrt(rng.randf()) * sg["r"]
		var h: float = terrain.height(p.x, p.y)
		if h < sg["hmin"] or h > sg["hmax"]:
			continue
		if p.distance_to(player_flat()) < (12.0 if initial else 30.0):
			continue
		if sg["kind"] in ["yirtici", "dev"] and p.distance_to(start_pos) < 30.0:
			continue
		var an := Animal.new()
		add_child(an)
		an.setup(self, sg["kind"], p)
		an.set_meta("group", gi)
		animals.append(an)
		return

# ---------------------------------------------------------------- yardımcılar
func player_flat() -> Vector2:
	return Vector2(player.position.x, player.position.z)

func toast(t: String, c := Color.WHITE):
	if hud:
		hud.toast(t, c)

func add_item(id: String, n: int):
	inv[id] = inv.get(id, 0) + n

func xp_need() -> int:
	return 40 + level * 25

func gain_xp(n: int):
	xp += n
	while xp >= xp_need() and level < 60:
		xp -= xp_need()
		level += 1
		maxhp += 8
		maxst += 6
		hp = maxhp
		toast("Seviye atladın! Seviye %d (can ve enerji arttı)" % level, Color(0.8, 0.6, 1.0))

func near_building(id: String, dist := 7.0) -> bool:
	for b in buildings:
		if b["id"] == id and b["pos"].distance_to(player_flat()) < dist + Builds.building_radius(id):
			return true
	return false

func has_building(id: String) -> bool:
	for b in buildings:
		if b["id"] == id:
			return true
	return false

func is_night() -> bool:
	return sin(day_t * TAU) < -0.02

func clock_text() -> String:
	var hours := fmod(day_t * 24.0 + 6.0, 24.0)
	var part := "Gece" if is_night() else "Gündüz"
	return "%s  %02d:%02d" % [part, int(hours), int(fmod(hours, 1.0) * 60.0)]

# ---------------------------------------------------------------- başlat / kayıt
func start_game(fresh: bool):
	if fresh or not load_game():
		_new_game()
	hud.menu_panel.visible = false
	paused_world = false
	_update_cam(1.0)
	if fresh:
		hud.show_banner("TAŞ ÇAĞI")
		toast("Issız bir adaya çıplak düştün. Önce çakıl, dal ve ot topla!", Color(1, 0.95, 0.6))

func _new_game():
	inv = {}
	era = 0
	tool = 0
	cloth = 0
	boat = 0
	level = 1
	xp = 0
	maxhp = 100.0
	maxst = 100.0
	hp = 100.0
	stamina = 100.0
	food = 80.0
	water = 80.0
	day_t = 0.08
	play_time = 0.0
	launched = false
	for b in buildings:
		b["node"].queue_free()
	buildings.clear()
	for a in animals:
		if a.tamed:
			a.queue_free()
	animals = animals.filter(func(a): return not a.tamed)
	riding = null
	on_boat = false
	player.position = Vector3(start_pos.x, terrain.height(start_pos.x, start_pos.y), start_pos.y)
	_apply_looks()
	save_game()

func _apply_looks():
	player.set_cloth(cloth)
	player.set_tool(tool)
	player.set_boat(boat)
	player.show_boat(on_boat)

func save_game():
	if paused_world and not launched:
		return
	var cf := ConfigFile.new()
	cf.set_value("o", "inv", inv)
	cf.set_value("o", "era", era)
	cf.set_value("o", "tool", tool)
	cf.set_value("o", "cloth", cloth)
	cf.set_value("o", "boat", boat)
	cf.set_value("o", "level", level)
	cf.set_value("o", "xp", xp)
	cf.set_value("o", "hp", hp)
	cf.set_value("o", "maxhp", maxhp)
	cf.set_value("o", "maxst", maxst)
	cf.set_value("o", "food", food)
	cf.set_value("o", "water", water)
	cf.set_value("o", "day", day_t)
	cf.set_value("o", "time", play_time)
	cf.set_value("o", "launched", launched)
	var pp := player_flat()
	if on_boat or riding != null:
		pp = _safe_land_near(pp)
	cf.set_value("o", "pos", pp)
	var bl := []
	for b in buildings:
		bl.append({"id": b["id"], "pos": b["pos"], "rot": b["rot"]})
	cf.set_value("o", "buildings", bl)
	var pets := []
	for a in animals:
		if a.tamed:
			pets.append({"kind": a.kind, "name": a.pet_name, "pos": a.flat_pos(), "hp": a.hp})
	cf.set_value("o", "pets", pets)
	cf.save(SAVE)

func _safe_land_near(p: Vector2) -> Vector2:
	if terrain.height(p.x, p.y) > 0.2:
		return p
	var isl: Dictionary = terrain.island_at(p.x, p.y)
	if isl.is_empty():
		return start_pos
	var c: Vector2 = isl["c"]
	var dir := (p - c).normalized()
	for i in 60:
		var q: Vector2 = c + dir * (isl["r"] - i * 0.5)
		if terrain.height(q.x, q.y) > 0.5:
			return q
	return c

func load_game() -> bool:
	var cf := ConfigFile.new()
	if cf.load(SAVE) != OK:
		return false
	_new_game()
	inv = cf.get_value("o", "inv", {})
	era = cf.get_value("o", "era", 0)
	tool = cf.get_value("o", "tool", 0)
	cloth = cf.get_value("o", "cloth", 0)
	boat = cf.get_value("o", "boat", 0)
	level = cf.get_value("o", "level", 1)
	xp = cf.get_value("o", "xp", 0)
	hp = cf.get_value("o", "hp", 100.0)
	maxhp = cf.get_value("o", "maxhp", 100.0)
	maxst = cf.get_value("o", "maxst", 100.0)
	food = cf.get_value("o", "food", 80.0)
	water = cf.get_value("o", "water", 80.0)
	day_t = cf.get_value("o", "day", 0.08)
	play_time = cf.get_value("o", "time", 0.0)
	launched = cf.get_value("o", "launched", false)
	var p: Vector2 = cf.get_value("o", "pos", start_pos)
	player.position = Vector3(p.x, terrain.height(p.x, p.y), p.y)
	for b in cf.get_value("o", "buildings", []):
		_place_building(b["id"], b["pos"], b["rot"])
	for pt in cf.get_value("o", "pets", []):
		var an := Animal.new()
		add_child(an)
		an.setup(self, pt["kind"], pt["pos"])
		an.tamed = true
		an.state = "takip"
		an.pet_name = pt["name"]
		an.hp = pt["hp"]
		animals.append(an)
	_apply_looks()
	return true

# ---------------------------------------------------------------- her kare
func _process(delta):
	if launching:
		_process_launch(delta)
		_update_env()
		hud.refresh(delta)
		return
	if paused_world:
		_update_env()
		return
	play_time += delta
	day_t = fmod(day_t + delta / DAY_LEN, 1.0)
	act_cd = maxf(act_cd - delta, 0.0)
	msg_cd = maxf(msg_cd - delta, 0.0)
	if player_dead:
		dead_t -= delta
		if dead_t <= 0.0:
			_respawn()
	else:
		_move(delta)
		_survival(delta)
		_find_target()
		var want_act: bool = hud.act_held or Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE)
		if want_act and act_cd <= 0.0 and not hud.craft_panel.visible:
			_act()
	_respawn_resources(delta)
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		spawn_timer = 15.0
		_respawn_animals()
	_update_cam(delta)
	_update_env()
	_anim_buildings(delta)
	hud.refresh(delta)
	save_t += delta
	if save_t > 30.0:
		save_t = 0.0
		save_game()

func _unhandled_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if paused_world:
			return
		match e.keycode:
			KEY_C, KEY_TAB, KEY_I:
				hud.toggle_craft()
			KEY_F:
				eat_best()
			KEY_M:
				hud.toggle_map()
			KEY_R:
				dismount()
			KEY_ESCAPE:
				hud.craft_panel.visible = false
				hud.map_big.visible = false
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_zoom = clampf(cam_zoom - 0.1, 0.5, 2.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_zoom = clampf(cam_zoom + 0.1, 0.5, 2.0)

func _move(delta):
	var dir := Vector2.ZERO
	if not hud.craft_panel.visible:
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): dir.y -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): dir.y += 1
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): dir.x -= 1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): dir.x += 1
		dir += hud.joy_vec
	if dir.length() > 1.0:
		dir = dir.normalized()
	var want_run: bool = (hud.run_on or Input.is_key_pressed(KEY_SHIFT)) and dir.length() > 0.1
	var running := want_run and stamina > 3.0 and not on_boat
	var speed: float = 5.0
	if riding != null:
		speed = float(riding.info["speed"]) * 1.25
	elif on_boat:
		speed = 9.0 if boat == 1 else 17.0
	if running:
		speed *= 1.6
		stamina = maxf(stamina - delta * 14.0, 0.0)
	var p := player_flat()
	var moving := dir.length() > 0.05
	player.moving = moving
	player.running = running
	if not moving:
		_place_y(delta)
		return
	var np: Vector2 = p + dir * speed * delta
	var h: float = terrain.height(np.x, np.y)
	if absf(np.x) > terrain.HALF - 5.0 or absf(np.y) > terrain.HALF - 5.0:
		return
	if not on_boat and h < -0.6:
		if riding != null:
			_msg("Binek yüzemez. Önce in (R).")
			return
		if boat > 0:
			on_boat = true
			player.show_boat(true)
		else:
			if terrain.is_fresh_water(np.x, np.y):
				_msg("Göl derin. Kenardan su içebilirsin.")
			else:
				_msg("Deniz çok derin! Küçük adalara gitmek için Sal yap (Üret menüsü).")
			return
	elif on_boat and h > -0.25:
		on_boat = false
		player.show_boat(false)
	if not on_boat:
		np = _collide(np)
	player.position.x = np.x
	player.position.z = np.y
	player.rotation.y = lerp_angle(player.rotation.y, atan2(dir.x, dir.y), minf(delta * 12.0, 1.0))
	_place_y(delta)

func _place_y(delta):
	var h: float = terrain.height(player.position.x, player.position.z)
	var y := maxf(h, -0.9)
	if on_boat:
		y = 0.15 + sin(play_time * 2.0) * 0.06
	player.position.y = lerpf(player.position.y, y, minf(delta * 15.0, 1.0))
	if riding != null:
		player.ride_h = _saddle_h(riding)

func _saddle_h(a) -> float:
	match a.kind:
		"domuz": return 0.6
		"otcul": return 2.9
		"yirtici": return 1.2
		"dev": return 4.0
	return 0.8

func _collide(np: Vector2) -> Vector2:
	var pr := 0.35
	for r in resources:
		if not r["alive"]:
			continue
		var rr: float = Builds.resource_radius(r["kind"])
		if rr <= 0.0:
			continue
		var d: Vector2 = np - r["pos"]
		if d.length() < rr + pr and d.length() > 0.001:
			np = r["pos"] + d.normalized() * (rr + pr)
	for b in buildings:
		var br: float = Builds.building_radius(b["id"])
		if br <= 0.0:
			continue
		var d: Vector2 = np - b["pos"]
		if d.length() < br + pr and d.length() > 0.001:
			np = b["pos"] + d.normalized() * (br + pr)
	return np

func _msg(t: String):
	if msg_cd <= 0.0:
		msg_cd = 2.5
		toast(t, Color(1, 0.8, 0.6))

func _survival(delta):
	var mult := 1.0 if not hud.run_on else 1.3
	food = maxf(food - delta * 0.22 * mult, 0.0)
	water = maxf(water - delta * 0.3 * mult, 0.0)
	var running: bool = player.running
	if not running:
		stamina = minf(stamina + delta * (12.0 if food > 0.0 else 4.0), maxst)
	if food <= 0.0 or water <= 0.0:
		hp -= delta * 1.2
		if cold_msg_t <= 0.0:
			cold_msg_t = 12.0
			toast("Açsın ya da susuzsun! Canın azalıyor." , Color(1, 0.5, 0.4))
	# soğuk
	var cold := 0.0
	if is_night() and not near_building("ates", 6.0) and not near_building("kulube", 3.0) and not on_boat:
		match cloth:
			0: cold = 0.35
			1: cold = 0.12
	if cold > 0.0:
		hp -= delta * cold
		if cold_msg_t <= 0.0:
			cold_msg_t = 15.0
			toast("Üşüyorsun! Giysi yap ya da ateşin yanına git.", Color(0.6, 0.8, 1.0))
	cold_msg_t -= delta
	if food > 40.0 and water > 40.0 and cold == 0.0:
		hp = minf(hp + delta * 0.6, maxhp)
	if hp <= 0.0:
		_die()

func damage_player(dmg: float, who: String):
	if player_dead or launching:
		return
	if riding != null:
		riding.take_hit(dmg, false)
		if riding.hp <= 0.0:
			var r = riding
			dismount()
			_kill_animal(r)
		return
	var armor: float = [0.0, 0.1, 0.25, 0.4, 0.55][cloth]
	hp -= dmg * (1.0 - armor)
	player.attack()  # sarsılma
	for a in animals:
		if a.tamed and a.state == "takip" and a.enemy == null:
			for b in animals:
				if not b.tamed and b.state == "saldir" and b.flat_pos().distance_to(player_flat()) < 5.0:
					a.enemy = b
					break
	if hp <= 0.0:
		_die(who)

func _die(who := ""):
	if player_dead:
		return
	player_dead = true
	dead_t = 4.0
	hp = 0.0
	if riding != null:
		dismount()
	hud.dead_label.visible = true
	player.rotation.z = PI * 0.5

func _respawn():
	player_dead = false
	hud.dead_label.visible = false
	player.rotation.z = 0.0
	hp = maxhp * 0.6
	food = maxf(food, 50.0)
	water = maxf(water, 50.0)
	stamina = maxst
	on_boat = false
	player.show_boat(false)
	var p := start_pos
	for b in buildings:
		if b["id"] == "kulube":
			p = b["pos"] + Vector2(0, 3.5)
	player.position = Vector3(p.x, terrain.height(p.x, p.y), p.y)
	for a in animals:
		if a.state == "saldir":
			a.state = "gez"
		if a.tamed:
			a.position = player.position + Vector3(2, 0, 1)
	save_game()

# ---------------------------------------------------------------- hedef ve eylem
func _find_target():
	var p := player_flat()
	target = {}
	var best := 999.0
	# 1) yaratıklar
	for a in animals:
		if a.hp <= 0.0 or a == riding:
			continue
		var d: float = a.flat_pos().distance_to(p) - a.radius()
		if d > REACH + 0.6:
			continue
		var t := {}
		if a.tamed:
			if a.can_ride() and riding == null:
				t = {"type": "bin", "a": a, "verb": "Bin", "label": a.pet_name + " (evcil " + a.info["name"] + ") — binmek için dokun"}
			else:
				continue
		elif a.state == "bayil" and a.info.has("eats"):
			var food_id: String = a.info["eats"]
			var have: int = inv.get(food_id, 0)
			t = {"type": "besle", "a": a, "verb": "Besle" if have > 0 else "Vur",
				"label": "%s bayıldı — Beslendi %d/%d · %s gerekiyor (sende %d)" % [a.info["name"], a.fed, a.info["tame"], D.item_name(food_id), have]}
			if have <= 0:
				t["type"] = "saldir"
		else:
			var lab: String = a.info["name"] + "  %d/%d" % [int(a.hp), int(a.maxhp)]
			if a.info.has("tame"):
				lab += "  (bayıltıp evcilleştirebilirsin)"
			t = {"type": "saldir", "a": a, "verb": "Vur", "label": lab}
		if d - 1.0 < best:
			best = d - 1.0
			target = t
	# 2) kaynaklar
	for r in resources:
		if not r["alive"]:
			continue
		var d: float = r["pos"].distance_to(p) - Builds.resource_radius(r["kind"])
		if d > REACH or d >= best:
			continue
		var info: Dictionary = D.RES[r["kind"]]
		var verb := "Topla"
		if r["kind"] in ["agac", "palmiye"]:
			verb = "Kes"
		elif info["tier"] >= 1 and r["kind"] != "kum":
			verb = "Kaz"
		var lab: String = info["name"]
		var locked: bool = tool < int(info["tier"])
		if locked:
			lab += " — " + D.TOOLS[info["tier"]] + " gerekli!"
			verb = "Kilitli"
		best = d
		target = {"type": "kaynak", "r": r, "verb": verb, "label": lab, "locked": locked}
	if not target.is_empty():
		return
	# 3) binalar
	for b in buildings:
		var d: float = b["pos"].distance_to(p) - Builds.building_radius(b["id"])
		if d > REACH + 1.0:
			continue
		match b["id"]:
			"kulube":
				if is_night():
					target = {"type": "uyu", "verb": "Uyu", "label": "Kulübe — sabaha kadar uyu"}
					return
			"ates":
				if inv.get("et", 0) > 0:
					target = {"type": "pisir", "verb": "Pişir", "label": "Kamp Ateşi — çiğ eti pişir (%d)" % inv["et"]}
					return
			"roket":
				target = {"type": "firlat", "verb": "Fırlat!", "label": "Roket hazır — uzaya fırla!"}
				return
	# 4) su
	var fwd := Vector2(sin(player.rotation.y), cos(player.rotation.y))
	for k in [0.0, 1.2, 2.2]:
		var q: Vector2 = p + fwd * k
		if terrain.height(q.x, q.y) < 0.0 and not on_boat:
			if terrain.is_fresh_water(q.x, q.y):
				if water >= 95.0 and inv.get("testi", 0) > 0:
					target = {"type": "doldur", "verb": "Doldur", "label": "Tatlı su — testiyi doldur"}
				else:
					target = {"type": "su", "verb": "Su İç", "label": "Tatlı su gölü"}
			else:
				target = {"type": "tuzlu", "verb": "Su İç", "label": "Deniz suyu (tuzlu!)"}
			return

func _act():
	var t := target
	var hit_cd := maxf(0.5 - tool * 0.035, 0.28)
	if t.is_empty():
		act_cd = hit_cd
		player.attack()
		return
	match t["type"]:
		"saldir":
			act_cd = hit_cd + 0.1
			if stamina < 2.0:
				_msg("Çok yorgunsun! Biraz dinlen.")
				return
			stamina -= 3.0
			_face(t["a"].flat_pos())
			player.attack()
			var dmg := 4.0 + tool * 5.0 + level * 0.3
			if riding != null:
				dmg = float(riding.info["dmg"]) * 1.5 + tool * 2.0
				riding._lunge()
			animal_hit(t["a"], dmg, true)
		"besle":
			act_cd = 0.6
			var a = t["a"]
			var food_id: String = a.info["eats"]
			inv[food_id] -= 1
			if a.feed():
				toast("%s evcilleşti! Adı: %s. Seni takip edecek%s." % [a.info["name"], a.pet_name, " — üstüne binebilirsin" if a.can_ride() else ""], Color(0.5, 1.0, 0.6))
				gain_xp(int(a.info["xp"]))
				save_game()
			else:
				toast("Besledin (%d/%d)" % [a.fed, a.info["tame"]], Color(0.7, 1.0, 0.7))
		"bin":
			act_cd = 0.6
			_mount(t["a"])
		"kaynak":
			act_cd = hit_cd
			var r: Dictionary = t["r"]
			_face(r["pos"])
			player.attack()
			if t["locked"]:
				_msg("Bunun için " + D.TOOLS[D.RES[r["kind"]]["tier"]] + " gerekli. Üret menüsüne bak.")
				return
			if stamina < 1.0:
				_msg("Çok yorgunsun! Biraz dinlen.")
				return
			stamina -= 1.5
			_hit_resource(r)
		"uyu":
			act_cd = 1.0
			day_t = 0.02
			hp = maxhp
			toast("Güzel bir uyku çektin. Günaydın!", Color(1, 0.95, 0.6))
			save_game()
		"pisir":
			act_cd = 0.5
			inv["et"] -= 1
			add_item("pismis", 1)
			toast("+1 Pişmiş Et", Color(0.9, 0.7, 0.4))
		"su":
			act_cd = 0.6
			water = minf(water + 25.0, 100.0)
			toast("Su içtin. Ferahladın.", Color(0.6, 0.8, 1.0))
		"doldur":
			act_cd = 0.5
			inv["testi"] -= 1
			add_item("su", 1)
			toast("Testiyi doldurdun (+1 Su Testisi)", Color(0.6, 0.8, 1.0))
		"tuzlu":
			act_cd = 1.0
			_msg("Deniz suyu tuzlu, içilmez! Göl ana adanın doğusunda.")
		"firlat":
			act_cd = 1.0
			if cloth < 4:
				_msg("Uzay Giysisi giymeden uzaya çıkamazsın!")
				return
			_launch()

func _face(p: Vector2):
	var d := p - player_flat()
	if d.length() > 0.01:
		player.rotation.y = atan2(d.x, d.y)

func _hit_resource(r: Dictionary):
	var info: Dictionary = D.RES[r["kind"]]
	var dmg := 1 + int(maxi(tool - int(info["tier"]), 0) / 2)
	r["hp"] -= dmg
	var n: Node3D = r["node"]
	var tw := n.create_tween()
	var s := n.scale
	tw.tween_property(n, "scale", s * 1.12, 0.06)
	tw.tween_property(n, "scale", s, 0.1)
	_spark(n.position + Vector3(0, 0.6, 0), Color(0.9, 0.8, 0.6))
	if r["hp"] > 0:
		return
	var got := []
	for k in info["drops"]:
		var rng: Array = info["drops"][k]
		var c := randi_range(rng[0], rng[1])
		if c > 0:
			add_item(k, c)
			got.append("+%d %s" % [c, D.item_name(k)])
	if got.size() > 0:
		toast("  ".join(got), Color(0.8, 1.0, 0.7))
	gain_xp(2 + int(info["tier"]) * 2)
	r["alive"] = false
	r["timer"] = info["respawn"]
	n.visible = false
	hud.refresh_craft()

func animal_hit(a, dmg: float, from_player: bool):
	if a.hp <= 0.0:
		return
	var was_knocked: bool = a.state == "bayil"
	a.take_hit(dmg, from_player)
	_spark(a.position + Vector3(0, 0.8, 0), Color(1, 0.3, 0.3))
	if from_player:
		for p in animals:
			if p.tamed and p.state == "takip" and p != a:
				p.enemy = a
	if a.hp <= 0.0 or (was_knocked and from_player and a.hp < a.maxhp * 0.05):
		_kill_animal(a, from_player)

func _kill_animal(a, by_player := true):
	if not is_instance_valid(a):
		return
	a.hp = 0.0
	if not a.tamed and by_player:
		var got := []
		for k in a.info["drops"]:
			var rng: Array = a.info["drops"][k]
			var c := randi_range(rng[0], rng[1])
			if c > 0:
				add_item(k, c)
				got.append("+%d %s" % [c, D.item_name(k)])
		toast(a.info["name"] + " avlandı!  " + "  ".join(got), Color(1, 0.85, 0.6))
		gain_xp(int(a.info["xp"]))
	elif a.tamed:
		toast(a.pet_name + " öldü...", Color(1, 0.5, 0.5))
	animals.erase(a)
	var tw: Tween = a.create_tween()
	tw.tween_property(a, "scale", Vector3(1, 0.05, 1), 0.3)
	tw.tween_callback(a.queue_free)
	hud.refresh_craft()

func _spark(pos: Vector3, c: Color):
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 8
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 4.0
	var m := BoxMesh.new()
	m.size = Vector3(0.1, 0.1, 0.1)
	p.mesh = m
	p.material_override = Player.mat(c)
	p.position = pos
	add_child(p)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)

func _mount(a):
	riding = a
	a.state = "binek"
	player.riding = true
	on_boat = false
	player.show_boat(false)
	toast(a.pet_name + " sırtındasın! İnmek için 'İn' (R).", Color(0.9, 0.7, 1.0))

func dismount():
	if riding == null:
		return
	var a = riding
	riding = null
	a.state = "takip"
	player.riding = false
	var side: Vector3 = Vector3(cos(player.rotation.y), 0, -sin(player.rotation.y)) * (a.radius() + 0.8)
	player.position += side

func eat_best():
	if paused_world or player_dead:
		return
	# önce en çok ihtiyaç olana bak
	var order := ["pismis", "su", "hindistan", "cilek", "et"]
	if water < food:
		order = ["su", "hindistan", "cilek", "pismis", "et"]
	for id in order:
		if inv.get(id, 0) <= 0:
			continue
		var it: Dictionary = D.ITEMS[id]
		if it.get("food", 0) > 0 and food > 97.0 and it.get("water", 0) == 0:
			continue
		if it.get("water", 0) > 0 and water > 97.0 and it.get("food", 0) == 0:
			continue
		inv[id] -= 1
		food = minf(food + it.get("food", 0), 100.0)
		water = minf(water + it.get("water", 0), 100.0)
		hp = clampf(hp + it.get("hp", 0), 1.0, maxhp)
		if it.has("returns"):
			add_item(it["returns"], 1)
		var t: String = it["name"] + " yedin."
		if id == "et":
			t = "Çiğ et yedin... midene dokundu. Ateşte pişirmek daha iyi!"
		toast(t, Color(1, 0.9, 0.7))
		hud.refresh_craft()
		return
	_msg("Yiyecek ya da içecek yok! Çilek topla, hayvan avla, göl suyu iç.")

# ---------------------------------------------------------------- üretim
func recipe_owned(r: Dictionary) -> bool:
	match r["kind"]:
		"tool": return tool >= r["level"]
		"cloth": return cloth >= r["level"]
		"boat": return boat >= r["level"]
		"build":
			if r["id"] == "roket":
				return has_building("roket")
	return false

func can_craft(r: Dictionary) -> bool:
	if recipe_owned(r) or r["era"] > era:
		return false
	for k in r["needs"]:
		if inv.get(k, 0) < r["needs"][k]:
			return false
	if r.has("station") and not near_building(r["station"]):
		return false
	return true

func craft(r: Dictionary):
	if not can_craft(r):
		return
	var pos := Vector2.ZERO
	if r["kind"] == "build":
		if r["id"] == "roket":
			for b in buildings:
				if b["id"] == "rampa" and b["pos"].distance_to(player_flat()) < 12.0:
					pos = b["pos"]
		else:
			var fwd := Vector2(sin(player.rotation.y), cos(player.rotation.y))
			pos = player_flat() + fwd * (2.2 + Builds.building_radius(r["id"]))
			if terrain.height(pos.x, pos.y) < 0.3 or on_boat:
				toast("Burası inşaat için uygun değil. Karada, açık bir yere bak.", Color(1, 0.6, 0.5))
				return
			var my_r: float = Builds.building_radius(r["id"])
			for b in buildings:
				if b["pos"].distance_to(pos) < my_r + Builds.building_radius(b["id"]) + 0.3:
					toast("Önü dolu! Başka bir yöne dön ya da biraz uzaklaş.", Color(1, 0.6, 0.5))
					return
	for k in r["needs"]:
		inv[k] -= r["needs"][k]
	gain_xp(5 + r["era"] * 3)
	match r["kind"]:
		"tool":
			tool = r["level"]
			player.set_tool(tool)
			toast("Yeni alet: " + D.TOOLS[tool], Color(0.7, 0.9, 1.0))
		"cloth":
			cloth = r["level"]
			player.set_cloth(cloth)
			toast("Yeni giysi: " + D.CLOTHES[cloth], Color(0.7, 0.9, 1.0))
		"boat":
			boat = r["level"]
			player.set_boat(boat)
			toast(D.BOATS[boat] + " hazır! Denize doğru yürü.", Color(0.7, 0.9, 1.0))
		"item":
			for k in r["gives"]:
				add_item(k, r["gives"][k])
			toast("Üretildi: " + D.recipe_name(r), Color(0.7, 0.9, 1.0))
		"build":
			var rot := player.rotation.y + PI
			_place_building(r["id"], pos, rot)
			toast("İnşa edildi: " + D.recipe_name(r), Color(0.7, 0.9, 1.0))
			if D.ERAS[era]["goal"] == r["id"] and era < D.ERAS.size() - 1:
				era += 1
				hud.show_banner(D.ERAS[era]["name"].to_upper())
				toast("Yeni çağ! Yeni tarifler açıldı.", Color(1, 0.9, 0.5))
	save_game()

func _place_building(id: String, pos: Vector2, rot: float):
	var n: Node3D = Builds.building(id)
	var h: float = terrain.height(pos.x, pos.y)
	if id == "roket":
		h += 0.85
	n.position = Vector3(pos.x, h, pos.y)
	n.rotation.y = rot
	add_child(n)
	buildings.append({"id": id, "pos": pos, "rot": rot, "node": n})
	if id == "roket":
		rocket_node = n

func _anim_buildings(delta):
	var t := Time.get_ticks_msec() * 0.001
	for b in buildings:
		var n: Node3D = b["node"]
		match b["id"]:
			"ates":
				var fl := n.get_node_or_null("alev")
				if fl:
					fl.scale = Vector3(1, 0.85 + sin(t * 13.0) * 0.12 + sin(t * 7.0) * 0.06, 1)
				var l := n.get_node_or_null("isik")
				if l:
					l.light_energy = 1.4 + sin(t * 11.0) * 0.25
			"jenerator":
				var pv := n.get_node_or_null("pervane")
				if pv:
					pv.rotation.z += delta * 3.0
			"lamba":
				var l := n.get_node_or_null("isik")
				if l:
					l.visible = is_night()

# ---------------------------------------------------------------- yeniden doğma
func _respawn_resources(delta):
	var p := player_flat()
	for r in resources:
		if r["alive"]:
			continue
		r["timer"] -= delta
		if r["timer"] <= 0.0 and r["pos"].distance_to(p) > 6.0:
			r["alive"] = true
			r["hp"] = D.RES[r["kind"]]["hp"]
			r["node"].visible = true

func _respawn_animals():
	var counts := {}
	for a in animals:
		if a.tamed or not a.has_meta("group"):
			continue
		var gi: int = a.get_meta("group")
		counts[gi] = counts.get(gi, 0) + 1
		# çok uzaklaşan yaratık evine döner
		if a.flat_pos().distance_to(a.home) > 60.0 and a.state != "saldir":
			a.state = "gez"
			a.target_pos = a.home
	for gi in spawn_groups.size():
		if counts.get(gi, 0) < spawn_groups[gi]["n"]:
			_spawn(gi)

# ---------------------------------------------------------------- kamera ve ışık
func _update_cam(delta):
	var off := CAM_OFF * cam_zoom
	if riding != null and riding.kind in ["otcul", "dev"]:
		off *= 1.4
	var want := player.position + off
	cam.position = cam.position.lerp(want, minf(delta * 6.0, 1.0))
	cam.look_at(cam.position - off + Vector3(0, 1.0, 0), Vector3.UP)

func _update_env():
	var a := day_t * TAU
	var e := sin(a)
	var dayk := clampf(e * 3.0 + 0.3, 0.0, 1.0)
	if e > -0.05:
		sun.rotation = Vector3(-maxf(a, 0.15) if a < PI * 0.5 else -minf(a, PI - 0.15), 0.5, 0)
		sun.light_color = Color(1.0, 0.85, 0.7).lerp(Color(1, 0.98, 0.92), clampf(e * 2.0, 0.0, 1.0))
		sun.light_energy = lerpf(0.25, 1.0, dayk)
	else:
		sun.rotation = Vector3(-(a - PI) if a - PI > 0.3 and a - PI < PI - 0.3 else -1.0, -0.4, 0)
		sun.light_color = Color(0.55, 0.65, 1.0)
		sun.light_energy = 0.3
	var top := Color(0.06, 0.08, 0.2).lerp(Color(0.25, 0.5, 0.9), dayk)
	var hor := Color(0.1, 0.12, 0.25).lerp(Color(0.7, 0.82, 0.95), dayk)
	if absf(e) < 0.25:
		hor = hor.lerp(Color(1.0, 0.55, 0.3), (0.25 - absf(e)) * 2.5)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = hor
	sky_mat.ground_horizon_color = hor
	sky_mat.ground_bottom_color = top.darkened(0.5)
	env.ambient_light_color = Color(0.2, 0.26, 0.5).lerp(Color(0.44, 0.51, 0.65), dayk)
	env.ambient_light_energy = lerpf(0.45, 0.6, dayk)
	env.fog_light_color = hor
	water_mat.albedo_color = Color(0.03, 0.12, 0.22, 0.8).lerp(Color(0.12, 0.5, 0.7, 0.72), dayk)

# ---------------------------------------------------------------- hedef yazıları
func goal_text() -> String:
	var goal_id: String = D.ERAS[era]["goal"]
	var r := D.recipe(goal_id)
	if launched:
		return "[center][b]Uzaya ulaştın![/b] Adada istediğin gibi yaşamaya devam edebilirsin.[/center]"
	if goal_id == "roket" and has_building("roket"):
		return "[center][b]SON:[/b] Uzay Giysisini giy, rokete git ve [color=#ffd060]Fırlat![/color][/center]"
	var t := "[center][b]Çağ Hedefi:[/b] [color=#ffd060]%s[/color] kur   " % D.recipe_name(r)
	for k in r["needs"]:
		var have: int = inv.get(k, 0)
		var need: int = r["needs"][k]
		t += "[color=%s]%s %d/%d[/color]  " % ["#9f9" if have >= need else "#ddd", D.item_name(k), mini(have, need), need]
	if r.has("station"):
		t += "[color=#fb6](%s yanında)[/color]" % D.building_name(r["station"])
	return t + "[/center]"

func tip_text() -> String:
	if launched:
		return ""
	if tool < 1:
		return "İpucu: Çakıl (taş), kuru dal ve uzun ot topla → Üret menüsünden Taş Balta yap."
	if cloth < 1:
		return "İpucu: 8 lif topla ve Yaprak Giysi yap. Çıplakken geceleri üşürsün!"
	if not has_building("ates"):
		return "İpucu: Kamp Ateşi kur. Çakmaktaşı kayalık yerlerde. Ateş ısıtır ve eti pişirir."
	match era:
		0:
			if inv.get("kil", 0) < 8:
				return "İpucu: Kil, ana adanın doğusundaki gölün kıyısında. Göl suyu da içilebilir."
			return "İpucu: Ergitme Ocağı için taş, kil ve odun biriktir. Sal yaparsan küçük adalara gidebilirsin."
		1:
			if boat < 1:
				return "İpucu: Bakır ve kalay kuzeydeki Bakır Adası'nda. Önce Sal yap!"
			if tool < 2:
				return "İpucu: Ocağın yanında Tunç Külçe dök, sonra Tunç Kazma yap. Hayvanlardan deri topla."
			return "İpucu: Tunç Kazma ile dağdaki demir ve kömürü kazabilirsin. Dağda yırtıcılar var, dikkat!"
		2:
			return "İpucu: Ocakta demir ve cam yap (kum kumsallarda). Demirhanede Demir Kazma dövebilirsin."
		3:
			if tool < 4:
				return "İpucu: Fabrikada çelik yap, Demirhanede Çelik Matkap dök. Petrol doğudaki Petrol Adası'nda."
			return "İpucu: Motorlu Tekne ile adalar arası çok hızlı gidersin. Jeneratör için petrol gerek."
		4:
			return "İpucu: Kuvars güneydoğudaki Kristal Adası'nda. Silikonu jeneratör yanında yaparsın. Titanyum batıda."
		5:
			return "İpucu: Laboratuvarda devre kartı yap. Lazer Kesici ile güneybatıdaki Volkan Adası'nda uranyum kazılır — Dev Kertenkele'ye dikkat!"
		6:
			return "İpucu: Laboratuvarda roket yakıtı yap, sonra Fırlatma Rampasının yanında Roketi kur."
	return ""

# ---------------------------------------------------------------- fırlatma
func _launch():
	if rocket_node == null:
		return
	launching = true
	launch_t = 0.0
	if riding != null:
		dismount()
	player.visible = false
	hud.set_controls(false)
	hud.toast("3... 2... 1... ATEŞLE!", Color(1, 0.7, 0.3))
	var fire := CPUParticles3D.new()
	fire.name = "ates"
	fire.amount = 60
	fire.lifetime = 1.2
	fire.direction = Vector3.DOWN
	fire.spread = 18.0
	fire.initial_velocity_min = 8.0
	fire.initial_velocity_max = 14.0
	fire.gravity = Vector3.ZERO
	fire.scale_amount_min = 0.6
	fire.scale_amount_max = 1.6
	var sm := SphereMesh.new()
	sm.radius = 0.4
	sm.height = 0.8
	sm.radial_segments = 6
	sm.rings = 3
	fire.mesh = sm
	fire.material_override = Player.mat(Color(1.0, 0.55, 0.15), 3.0)
	var body: Node3D = rocket_node.get_node("govde")
	body.add_child(fire)
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.6, 0.2)
	l.omni_range = 25.0
	l.light_energy = 3.0
	body.add_child(l)

func _process_launch(delta):
	launch_t += delta
	var body: Node3D = rocket_node.get_node("govde")
	if launch_t > 1.5:
		var v := (launch_t - 1.5) * 9.0
		body.position.y += v * delta
		body.rotation.y += delta * 0.5
	var focus := body.global_position + Vector3(0, 6, 0)
	var off := Vector3(0, 6, 28)
	cam.position = cam.position.lerp(focus + off, minf(delta * 3.0, 1.0))
	cam.look_at(focus, Vector3.UP)
	if launch_t > 9.0 and not hud.end_panel.visible:
		launched = true
		var mins := int(play_time / 60.0)
		hud.show_end("Çıplak ve elleri boş başladın; taştan tunça, demirden çeliğe,\nelektrikten bilgisayara ve sonunda uzaya ulaştın.\n\nSüre: %d saat %d dakika   ·   Seviye %d\nEvcil dostların: %d" % [mins / 60, mins % 60, level, animals.filter(func(a): return a.tamed).size()])
		save_game()

func return_from_space():
	launching = false
	player.visible = true
	hud.set_controls(true)
	var body: Node3D = rocket_node.get_node("govde")
	for c in body.get_children():
		if c is CPUParticles3D or c is OmniLight3D:
			c.queue_free()
	body.position = Vector3.ZERO
	body.rotation = Vector3.ZERO
	paused_world = false
