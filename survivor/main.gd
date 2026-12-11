extends Node3D
# Ada: Taştan Uzaya — ana oyun.
# Dünya kurulumu, hareket (yürüme, tekne, binek, uçma), toplama, silahlar, evcilleştirme,
# NPC takası, üretim, çağlar, gece baskınları, taretler, stat puanları ve kayıt.

const D = preload("res://data.gd")
const Terrain = preload("res://terrain.gd")
const Player = preload("res://player.gd")
const Animal = preload("res://animal.gd")
const Builds = preload("res://builds.gd")
const Hud = preload("res://hud.gd")
const World = preload("res://world.gd")

const SAVE := "user://ada_kayit.cfg"
const SETTINGS := "user://ada_ayarlar.cfg"
const DAY_LEN := 480.0
const CAM_OFF := Vector3(0, 10.5, 8.5)
const REACH := 2.0
const CELL := 12.0

signal loaded

var aim_lock = null
var terrain: Terrain
var world: World
var player: Player
var hud: Hud
var cam: Camera3D
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var quality := 2
var is_loaded := false

# oyuncu durumu
var inv := {}
var era := 0
var tool := 0
var cloth := 0
var boat := 0
var weapons: Array = ["el"]
var weapon := "el"
var jetpak := false
var level := 1
var xp := 0
var stat_pts := 0
var stats := {"can": 0, "enerji": 0, "guc": 0, "hiz": 0, "dayanik": 0}
var hp := 100.0
var maxhp := 100.0
var stamina := 100.0
var maxst := 100.0
var food := 85.0
var water := 85.0
var day_t := 0.08
var play_time := 0.0
var seen := {}
var tamed_kinds := {}
var raid_count := 0

var resources: Array = []   # {kind, node, pos, hp, alive, timer}
var res_grid := {}
var buildings: Array = []   # {id, pos, rot, node, cd}
var animals: Array = []
var npcs: Array = []        # {data, node, pos}
var spawn_groups: Array = []
var spawn_timer := 0.0
var projectiles: Array = []

var target := {}
var act_cd := 0.0
var on_boat := false
var riding = null
var flying := false
var player_dead := false
var dead_t := 0.0
var paused_world := true
var cam_zoom := 1.0
var start_pos := Vector2(0, 130)
var save_t := 0.0
var msg_cd := 0.0
var warn_t := 0.0
var was_night := false
var harvest_t := 0.0
var res_t := 0.0
var peace := true     # barış modu: yaratıklar saldırmaz (test için, GM: /baris)
var god := false      # ölümsüzlük (GM: /olumsuz)
var gm_speed := 1.0   # yürüme hızı çarpanı (GM: /hiz)
var gm_fly := false   # jet paketi olmadan uçma (GM: /ucus)
var gm_run := false   # sürekli koşma, enerji bitmez (GM: /kos)
var kk: KaraKutu   # donma kaydedici
var fps_low_t := 0
var lighten_level := 0
var region := ""
var pet_names := ["Pamuk", "Karabaş", "Boncuk", "Tarçın", "Fındık", "Zeytin", "Duman", "Paşa", "Şimşek", "Kartopu",
	"Bulut", "Gölge", "Kömür", "Fıstık", "Çakıl", "Rüzgâr", "Yıldız", "Lokum", "Kaya", "Dalga"]

func _ready():
	randomize()
	kk = KaraKutu.new()
	add_child(kk)
	_load_settings()
	_make_env()
	var loading := CanvasLayer.new()
	var lb := Label.new()
	lb.text = "Ada oluşturuluyor..."
	lb.add_theme_font_size_override("font_size", 34)
	lb.set_anchors_preset(Control.PRESET_CENTER)
	lb.position = Vector2(-160, -20)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.08, 0.12)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	loading.add_child(bg)
	loading.add_child(lb)
	add_child(loading)
	await get_tree().process_frame
	await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	var step := func(t: String):
		lb.text = t
		await get_tree().process_frame
		await get_tree().process_frame
	await step.call("Ada şekilleniyor... (1/5)")
	terrain = Terrain.new()
	terrain.build_cache()
	print("arazi önbelleği: ", Time.get_ticks_msec() - t0, " ms")
	start_pos = _find_start()
	await step.call("Deniz, çimen ve bulutlar... (2/5)")
	world = World.new()
	add_child(world)
	world.setup(self, quality)
	print("dünya: ", Time.get_ticks_msec() - t0, " ms")
	player = Player.new()
	add_child(player)
	player.position = Vector3(start_pos.x, ground_y(start_pos.x, start_pos.y), start_pos.y)
	cam = Camera3D.new()
	cam.fov = 50
	cam.far = 900
	add_child(cam)
	_update_cam(1.0)
	await step.call("Ağaçlar ve cevherler... (3/5)")
	_place_resources()
	print("kaynaklar: ", Time.get_ticks_msec() - t0, " ms")
	await step.call("Yaratıklar uyanıyor... (4/5)")
	_make_npcs()
	_make_spawn_groups()
	print("yaratıklar: ", Time.get_ticks_msec() - t0, " ms, ", animals.size(), " yaratık, ", resources.size(), " kaynak")
	await step.call("Hazırlanıyor... (5/5)")
	hud = Hud.new()
	add_child(hud)
	hud.setup(self)
	hud.show_menu(FileAccess.file_exists(SAVE))
	loading.queue_free()
	is_loaded = true
	loaded.emit()

func _load_settings():
	var cf := ConfigFile.new()
	if cf.load(SETTINGS) == OK:
		quality = cf.get_value("a", "kalite", 2)
		peace = cf.get_value("a", "baris", true)
	elif OS.has_feature("mobile"):
		quality = 0

func save_settings():
	var cf := ConfigFile.new()
	cf.set_value("a", "kalite", quality)
	cf.set_value("a", "baris", peace)
	cf.save(SETTINGS)

func set_quality(q: int):
	var cf := ConfigFile.new()
	cf.set_value("a", "kalite", q)
	cf.set_value("a", "baris", peace)
	cf.save(SETTINGS)
	get_tree().reload_current_scene()

# ---------------------------------------------------------------- ortam
func _make_env():
	var we := WorldEnvironment.new()
	env = Environment.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.15
	if quality == 0:
		env.glow_enabled = false
		env.adjustment_enabled = false
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	if OS.has_feature("mobile"):
		Engine.max_fps = 30 if quality == 0 else 45
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = quality >= 1
	sun.shadow_opacity = 0.6
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)

func _find_start() -> Vector2:
	for z in range(200, 0, -1):
		if terrain.height(4.0, float(z)) > 0.6:
			return Vector2(4.0, float(z) - 4.0)
	return Vector2(0, 120)

func ground_y(x: float, z: float) -> float:
	return maxf(terrain.height(x, z), -0.9)

# ---------------------------------------------------------------- kaynaklar
func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.y / CELL))

func res_near(p: Vector2, r: float) -> Array:
	var out := []
	var c0 := _cell(p - Vector2(r, r))
	var c1 := _cell(p + Vector2(r, r))
	for cy in range(c0.y, c1.y + 1):
		for cx in range(c0.x, c1.x + 1):
			var key := Vector2i(cx, cy)
			if res_grid.has(key):
				for i in res_grid[key]:
					out.append(resources[i])
	return out

func _rand_point(rng: RandomNumberGenerator, center: Vector2, rmin: float, rmax: float, hmin: float, hmax: float, biomes: Array) -> Vector2:
	for i in 40:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf_range(rmin * rmin / (rmax * rmax), 1.0)) * rmax
		var p := center + Vector2(cos(a), sin(a)) * r
		var h: float = terrain.height(p.x, p.y)
		if h < hmin or h > hmax:
			continue
		if biomes.size() > 0 and not terrain.biome(p.x, p.y) in biomes:
			continue
		if terrain.river_dist(p).x < 2.6:
			continue
		var ok := true
		for res in res_near(p, 2.0):
			if res["pos"].distance_to(p) < 1.8:
				ok = false
				break
		if ok and p.distance_to(start_pos) > 3.0:
			return p
	return Vector2.INF

func _add_res(rng: RandomNumberGenerator, kind: String, count: int, center: Vector2, rmin: float, rmax: float, hmin := 0.4, hmax := 40.0, biomes := []):
	for i in count:
		var p := _rand_point(rng, center, rmin, rmax, hmin, hmax, biomes)
		if p == Vector2.INF:
			continue
		var n: Node3D = Builds.resource(kind, rng)
		n.position = Vector3(p.x, terrain.height(p.x, p.y), p.y)
		add_child(n)
		var big := kind in ["agac", "cam_agaci", "palmiye", "kuru_agac", "kaya"]
		_set_vis(n, ([70.0, 110.0, 170.0] if big else [35.0, 55.0, 75.0])[quality])
		var idx := resources.size()
		resources.append({"kind": kind, "node": n, "pos": p, "hp": D.RES[kind]["hp"], "alive": true, "timer": 0.0})
		var key := _cell(p)
		if not res_grid.has(key):
			res_grid[key] = []
		res_grid[key].append(idx)

func _set_vis(n: Node, dist: float):
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).visibility_range_end = dist
	for c in n.get_children():
		_set_vis(c, dist)

func _place_resources():
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var C := Vector2.ZERO
	var R: float = terrain.MAIN_R
	var easy := ["cayir", "orman"]
	# başlangıç kumsalı ve kıyılar
	_add_res(rng, "palmiye", 90, C, R * 0.6, R * 1.15, 0.3, 1.6)
	_add_res(rng, "kum", 40, C, R * 0.6, R * 1.15, 0.2, 1.1)
	_add_res(rng, "cakil", 40, C, R * 0.6, R * 1.15, 0.2, 1.6)
	_add_res(rng, "dal", 12, start_pos, 0, 25, 0.3, 4)
	_add_res(rng, "cakil", 10, start_pos, 0, 25, 0.3, 4)
	_add_res(rng, "ot", 25, start_pos, 0, 35, 0.4, 5)
	# çayır
	_add_res(rng, "cakil", 120, C, 0, R, 1.2, 14, easy)
	_add_res(rng, "dal", 130, C, 0, R, 1.2, 14, easy)
	_add_res(rng, "ot", 280, C, 0, R, 1.0, 14, easy)
	_add_res(rng, "cali", 90, C, 0, R, 1.5, 12, easy)
	_add_res(rng, "uyku_cali", 45, C, 0, R, 1.5, 12, easy)
	_add_res(rng, "agac", 110, C, 0, R, 1.6, 14, ["cayir"])
	_add_res(rng, "kaya", 70, C, 0, R, 1.5, 20, easy)
	_add_res(rng, "cakmak", 50, C, 0, R, 1.5, 20, easy)
	_add_res(rng, "kil", 30, terrain.LAKE, 13, 22, 0.2, 4)
	# orman
	_add_res(rng, "agac", 220, terrain.FOREST, 0, terrain.FOREST_R, 1.2, 18, ["orman"])
	_add_res(rng, "uyku_cali", 30, terrain.FOREST, 0, terrain.FOREST_R, 1.2, 18, ["orman"])
	_add_res(rng, "bakir", 26, terrain.FOREST, 0, terrain.FOREST_R + 10, 1.5, 22, ["orman", "cayir"])
	_add_res(rng, "kalay", 22, terrain.FOREST, 0, terrain.FOREST_R + 10, 1.5, 22, ["orman", "cayir"])
	# sıradağlar
	var mc := Vector2(-58, -86)
	_add_res(rng, "cam_agaci", 130, mc, 0, 70, 6, 27, ["dag"])
	_add_res(rng, "kaya", 60, mc, 0, 70, 6, 40, ["dag"])
	_add_res(rng, "demir", 50, mc, 0, 70, 9, 40, ["dag"])
	_add_res(rng, "komur", 50, mc, 0, 70, 7, 40, ["dag"])
	_add_res(rng, "altin", 28, mc, 0, 70, 15, 40, ["dag"])
	_add_res(rng, "bakir", 14, mc, 0, 70, 4, 20, ["dag"])
	# volkan
	_add_res(rng, "uranyum", 22, terrain.VOLCANO, 6, 26, 4, 40, ["volkan"])
	_add_res(rng, "komur", 20, terrain.VOLCANO, 8, 38, 1, 40, ["volkan"])
	_add_res(rng, "altin", 10, terrain.VOLCANO, 8, 35, 2, 40, ["volkan"])
	_add_res(rng, "kaya", 15, terrain.VOLCANO, 8, 38, 1, 40, ["volkan"])
	# kanyon
	_add_res(rng, "titanyum", 26, terrain.CANYON, 0, terrain.CANYON_R, 1, 40, ["kanyon"])
	_add_res(rng, "kaya", 30, terrain.CANYON, 0, terrain.CANYON_R, 1, 40, ["kanyon"])
	_add_res(rng, "demir", 14, terrain.CANYON, 0, terrain.CANYON_R, 1, 40, ["kanyon"])
	_add_res(rng, "bakir", 12, terrain.CANYON, 0, terrain.CANYON_R, 1, 40, ["kanyon"])
	# çöl
	_add_res(rng, "petrol", 24, terrain.DESERT, 0, terrain.DESERT_R, 0.8, 30, ["col"])
	_add_res(rng, "kum", 30, terrain.DESERT, 0, terrain.DESERT_R, 0.8, 30, ["col"])
	_add_res(rng, "kuru_agac", 25, terrain.DESERT, 0, terrain.DESERT_R, 0.8, 30, ["col"])
	_add_res(rng, "kaya", 15, terrain.DESERT, 0, terrain.DESERT_R, 0.8, 30, ["col"])
	# kristal vadisi
	_add_res(rng, "kuvars", 30, terrain.CRYSTAL, 0, terrain.CRYSTAL_R, 0.5, 30, ["kristal"])
	_add_res(rng, "kaya", 12, terrain.CRYSTAL, 0, terrain.CRYSTAL_R, 0.5, 30, ["kristal"])
	_add_res(rng, "ot", 15, terrain.CRYSTAL, 0, terrain.CRYSTAL_R, 0.5, 30, ["kristal"])
	# küçük adalar: zengin yataklar
	var isl: Dictionary = terrain.island("bakir")
	_add_res(rng, "bakir", 22, isl["c"], 0, isl["r"] * 0.8, 0.8)
	_add_res(rng, "kalay", 18, isl["c"], 0, isl["r"] * 0.8, 0.8)
	_add_res(rng, "agac", 18, isl["c"], 0, isl["r"] * 0.8, 1.5)
	_add_res(rng, "cali", 10, isl["c"], 0, isl["r"] * 0.8, 1.0)
	isl = terrain.island("palmiye")
	_add_res(rng, "palmiye", 22, isl["c"], 0, isl["r"] * 0.9, 0.3)
	_add_res(rng, "cali", 12, isl["c"], 0, isl["r"] * 0.8, 0.6)
	_add_res(rng, "uyku_cali", 8, isl["c"], 0, isl["r"] * 0.8, 0.6)
	isl = terrain.island("petrol")
	_add_res(rng, "petrol", 22, isl["c"], 0, isl["r"] * 0.8, 0.5)
	_add_res(rng, "kum", 10, isl["c"], 0, isl["r"] * 0.8, 0.2)
	_add_res(rng, "kuru_agac", 8, isl["c"], 0, isl["r"] * 0.8, 0.5)
	isl = terrain.island("kristal")
	_add_res(rng, "kuvars", 24, isl["c"], 0, isl["r"] * 0.8, 0.6)
	_add_res(rng, "altin", 8, isl["c"], 0, isl["r"] * 0.8, 0.6)
	isl = terrain.island("titanyum")
	_add_res(rng, "titanyum", 26, isl["c"], 0, isl["r"] * 0.8, 0.6)
	_add_res(rng, "demir", 10, isl["c"], 0, isl["r"] * 0.8, 0.6)
	isl = terrain.island("volkan")
	_add_res(rng, "uranyum", 20, isl["c"], 5, isl["r"] * 0.8, 0.6)
	_add_res(rng, "komur", 14, isl["c"], 5, isl["r"] * 0.8, 0.6)

# ---------------------------------------------------------------- NPC'ler
func _make_npcs():
	for t in D.TRADERS:
		var p: Vector2 = t["pos"]
		var n := Player.new()
		add_child(n)
		n.position = Vector3(p.x, ground_y(p.x, p.y), p.y)
		var look: Array = t["look"]
		n._paint("torso", look[0])
		n._paint("leg_l", look[1].darkened(0.3))
		n._paint("leg_r", look[1].darkened(0.3))
		n._paint("arm_l", look[0])
		n._paint("arm_r", look[0])
		Player._cyl(n.root, 0.35, 0.08, Vector3(0, 1.88, 0), look[1])
		Player._cyl(n.root, 0.2, 0.25, Vector3(0, 2.0, 0), look[1])
		var lb := Label3D.new()
		lb.text = t["name"] + "\n[Takas]"
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.font_size = 34
		lb.pixel_size = 0.001
		lb.fixed_size = true
		lb.visibility_range_end = 90.0
		lb.outline_size = 10
		lb.modulate = Color(1, 0.9, 0.5)
		lb.position.y = 2.6
		lb.no_depth_test = true
		n.add_child(lb)
		# küçük kamp: ateş ve çadır
		var tent := Builds.building("kulube")
		tent.scale = Vector3(0.7, 0.7, 0.7)
		tent.position = n.position + Vector3(3.5, 0, -2.5)
		tent.rotation.y = 0.6
		add_child(tent)
		var fire := Builds.building("ates")
		fire.position = n.position + Vector3(-1.8, 0, 1.6)
		add_child(fire)
		buildings.append({"id": "ates", "pos": Vector2(fire.position.x, fire.position.z), "rot": 0.0, "node": fire, "npc": true, "cd": 0.0})
		npcs.append({"data": t, "node": n, "pos": p})

# ---------------------------------------------------------------- yaratıklar
func _make_spawn_groups():
	var mk := func(kind: String, n: int, c: Vector2, r: float, lv: Array, hmin: float, hmax: float, alpha_chance: float):
		spawn_groups.append({"kind": kind, "n": n, "c": c, "r": r, "lv": lv, "hmin": hmin, "hmax": hmax, "alpha": alpha_chance})
	var V := terrain
	# başlangıç kumsalı (kolay)
	mk.call("dodo", 8, Vector2(0, 110), 40.0, [1, 5], 0.6, 8.0, 0.0)
	mk.call("yengec", 8, Vector2(0, 0), 150.0, [1, 8], 0.2, 1.1, 0.0)
	mk.call("tavsan", 8, Vector2(0, 90), 50.0, [1, 5], 1.0, 10.0, 0.0)
	# çayır
	mk.call("dodo", 6, Vector2(-10, 40), 50.0, [1, 8], 1.2, 12.0, 0.0)
	mk.call("parasaur", 7, Vector2(-15, 45), 55.0, [3, 14], 1.2, 12.0, 0.03)
	mk.call("trike", 5, Vector2(10, 60), 50.0, [5, 16], 1.2, 12.0, 0.03)
	mk.call("domuz", 6, Vector2(-30, 30), 50.0, [2, 10], 1.2, 12.0, 0.0)
	mk.call("kompi", 8, Vector2(-50, 20), 30.0, [2, 8], 1.2, 12.0, 0.0)
	mk.call("bronto", 3, Vector2(60, 72), 28.0, [15, 30], 1.2, 12.0, 0.04)
	mk.call("parasaur", 4, V.LAKE, 25.0, [3, 12], 0.8, 10.0, 0.0)
	# orman
	mk.call("raptor", 6, V.FOREST, 35.0, [6, 16], 1.2, 20.0, 0.05)
	mk.call("stego", 4, V.FOREST + Vector2(10, 15), 30.0, [8, 18], 1.2, 20.0, 0.04)
	mk.call("dilo", 4, V.FOREST, 38.0, [5, 12], 1.2, 20.0, 0.0)
	mk.call("domuz", 4, V.FOREST, 35.0, [3, 10], 1.2, 20.0, 0.0)
	# dağlar
	mk.call("mamut", 4, Vector2(-60, -80), 40.0, [10, 24], 6.0, 32.0, 0.05)
	mk.call("kaplan", 3, Vector2(-80, -60), 35.0, [12, 26], 6.0, 32.0, 0.06)
	mk.call("ankylo", 4, Vector2(-40, -95), 35.0, [10, 22], 5.0, 32.0, 0.04)
	mk.call("ptera", 5, Vector2(-50, -100), 50.0, [8, 20], 4.0, 40.0, 0.0)
	# volkan
	mk.call("trex", 2, V.VOLCANO, 32.0, [25, 40], 1.0, 40.0, 0.15)
	mk.call("raptor", 3, V.VOLCANO + Vector2(-20, 20), 20.0, [15, 28], 1.0, 40.0, 0.05)
	# kıyıdaki spinozor
	mk.call("spino", 2, Vector2(135, -10), 22.0, [20, 35], 0.3, 12.0, 0.08)
	mk.call("spino", 1, Vector2(-120, -100), 20.0, [20, 35], 0.3, 12.0, 0.08)
	# kanyon ve çöl
	mk.call("kuetzal", 2, V.CANYON, 35.0, [18, 32], 1.0, 40.0, 0.0)
	mk.call("raptor", 4, V.CANYON, 30.0, [10, 22], 1.0, 40.0, 0.05)
	mk.call("dilo", 4, V.DESERT, 30.0, [6, 16], 0.5, 30.0, 0.0)
	mk.call("kompi", 6, V.DESERT, 30.0, [4, 12], 0.5, 30.0, 0.0)
	mk.call("kaplan", 2, V.DESERT, 25.0, [12, 24], 0.5, 30.0, 0.05)
	# kristal vadisi
	mk.call("ankylo", 3, V.CRYSTAL, 25.0, [12, 26], 0.5, 30.0, 0.04)
	mk.call("ptera", 3, V.CRYSTAL, 30.0, [8, 18], 0.5, 30.0, 0.0)
	# deniz: megalodonlar
	for i in 8:
		var a := i * TAU / 8.0 + 0.3
		mk.call("megalodon", 1, Vector2(cos(a), sin(a)) * 205.0, 18.0, [10, 35], -8.0, -2.0, 0.08)
	# küçük adalar
	var I := func(id): return terrain.island(id)["c"]
	mk.call("stego", 3, I.call("bakir"), 18.0, [15, 28], 1.0, 30.0, 0.1)
	mk.call("raptor", 3, I.call("bakir"), 18.0, [15, 28], 1.0, 30.0, 0.3)
	mk.call("dodo", 4, I.call("palmiye"), 10.0, [5, 15], 0.3, 30.0, 0.0)
	mk.call("ptera", 3, I.call("palmiye"), 12.0, [10, 22], 0.3, 30.0, 0.0)
	mk.call("kaplan", 3, I.call("petrol"), 16.0, [20, 32], 0.5, 30.0, 0.3)
	mk.call("kuetzal", 2, I.call("kristal"), 15.0, [20, 35], 0.5, 30.0, 0.1)
	mk.call("bronto", 1, I.call("kristal"), 12.0, [25, 40], 0.5, 30.0, 0.2)
	mk.call("raptor", 5, I.call("titanyum"), 16.0, [22, 35], 0.5, 30.0, 0.3)
	mk.call("trex", 1, I.call("volkan"), 18.0, [35, 50], 1.0, 40.0, 0.6)
	mk.call("spino", 1, I.call("volkan"), 20.0, [30, 45], 0.3, 40.0, 0.3)
	for gi in spawn_groups.size():
		var sg: Dictionary = spawn_groups[gi]
		var k := 0
		while k < sg["n"]:
			k += _spawn(gi, true)

func _spawn(gi: int, initial := false) -> int:
	var sg: Dictionary = spawn_groups[gi]
	var kind: String = sg["kind"]
	var info: Dictionary = D.ANIMALS[kind]
	for i in 30:
		var a := randf() * TAU
		var p: Vector2 = sg["c"] + Vector2(cos(a), sin(a)) * sqrt(randf()) * sg["r"]
		var h: float = terrain.height(p.x, p.y)
		if h < sg["hmin"] or h > sg["hmax"]:
			continue
		if p.distance_to(player_flat()) < (15.0 if initial else 40.0):
			continue
		if info["mood"] == "vahsi" and p.distance_to(start_pos) < 45.0:
			continue
		if in_shield(p):
			continue
		var count := 1
		if info.has("pack"):
			count = randi_range(info["pack"][0], info["pack"][1])
		var lv: Array = sg["lv"]
		for c in count:
			var q := p + Vector2(randf_range(-3, 3), randf_range(-3, 3))
			var alpha = randf() < sg["alpha"] and c == 0
			_add_animal(kind, q, randi_range(lv[0], lv[1]), alpha, gi)
		return count
	return 1

func _add_animal(kind: String, p: Vector2, lvl: int, alpha := false, gi := -1):
	var an := Animal.new()
	add_child(an)
	an.setup(self, kind, p, lvl, alpha)
	if gi >= 0:
		an.set_meta("group", gi)
	_set_vis(an.model, [55.0, 85.0, 110.0][quality] + float(an.info["size"]) * [10.0, 15.0, 20.0][quality])
	animals.append(an)
	return an

# ---------------------------------------------------------------- yardımcılar
func player_flat() -> Vector2:
	return Vector2(player.position.x, player.position.z)

func player_flying() -> bool:
	return flying or (riding != null and riding.is_flyer())

func player_in_water() -> bool:
	if player_flying():
		return false
	if on_boat or (riding != null and riding.is_sea()):
		return true
	return terrain.height(player.position.x, player.position.z) < -0.4

func in_shield(p: Vector2) -> bool:
	for b in buildings:
		if b["id"] == "kalkan" and b["pos"].distance_to(p) < 14.0:
			return true
	return false

func toast(t: String, c := Color.WHITE):
	if kk:
		kk.note(t)
	if hud:
		hud.toast(t, c)

func add_item(id: String, n: int):
	inv[id] = inv.get(id, 0) + n

func xp_need() -> int:
	return 40 + level * 25

func recompute_stats():
	var r := hp / maxhp if maxhp > 0 else 1.0
	maxhp = 100.0 + 8.0 * (level - 1) + 10.0 * stats["can"]
	maxst = 100.0 + 6.0 * (level - 1) + 10.0 * stats["enerji"]
	hp = clampf(maxhp * r, 1.0, maxhp)

func dmg_mult() -> float:
	return 1.0 + 0.06 * stats["guc"]

func gain_xp(n: int):
	xp += n
	while xp >= xp_need() and level < 150:
		xp -= xp_need()
		level += 1
		stat_pts += 1
		recompute_stats()
		hp = maxhp
		toast("Seviye atladın! Seviye %d — 1 stat puanı kazandın (Çanta > Statlar)" % level, Color(0.8, 0.6, 1.0))

func add_stat(id: String):
	if stat_pts <= 0:
		return
	stat_pts -= 1
	stats[id] += 1
	recompute_stats()
	hud.refresh_craft()

func near_building(id: String, dist := 7.0) -> bool:
	for b in buildings:
		if b["id"] == id and not b.get("npc", false) and b["pos"].distance_to(player_flat()) < dist + Builds.building_radius(id):
			return true
	if id == "ates":
		for b in buildings:
			if b["id"] == "ates" and b["pos"].distance_to(player_flat()) < dist + 1.0:
				return true
	return false

func has_building(id: String) -> bool:
	for b in buildings:
		if b["id"] == id and not b.get("npc", false):
			return true
	return false

func is_night() -> bool:
	return sin(day_t * TAU) < -0.02

func clock_text() -> String:
	var hours := fmod(day_t * 24.0 + 6.0, 24.0)
	var part := "Gece" if is_night() else "Gündüz"
	return "%s  %02d:%02d" % [part, int(hours), int(fmod(hours, 1.0) * 60.0)]

func base_center() -> Vector2:
	var s := Vector2.ZERO
	var n := 0
	for b in buildings:
		if not b.get("npc", false):
			s += b["pos"]
			n += 1
	return s / n if n > 0 else player_flat()

# ---------------------------------------------------------------- başlat / kayıt
func start_game(fresh: bool):
	if fresh or not load_game():
		_new_game()
	hud.menu_panel.visible = false
	paused_world = false
	was_night = is_night()
	_update_cam(1.0)
	if fresh:
		hud.show_banner("TAŞ ÇAĞI")
		toast("Gemin battı, kıyıya çıplak vurdun. Önce çakıl, dal ve ot topla!", Color(1, 0.95, 0.6))

func _new_game():
	inv = {}
	era = 0
	tool = 0
	cloth = 0
	boat = 0
	weapons = ["el"]
	weapon = "el"
	jetpak = false
	level = 1
	xp = 0
	stat_pts = 0
	stats = {"can": 0, "enerji": 0, "guc": 0, "hiz": 0, "dayanik": 0}
	maxhp = 100.0
	hp = 100.0
	recompute_stats()
	stamina = maxst
	food = 85.0
	water = 85.0
	day_t = 0.08
	play_time = 0.0
	seen = {}
	tamed_kinds = {}
	raid_count = 0
	var keep := []
	for b in buildings:
		if b.get("npc", false):
			keep.append(b)
		else:
			b["node"].queue_free()
	buildings = keep
	for a in animals:
		if a.tamed:
			a.queue_free()
	animals = animals.filter(func(a): return not a.tamed)
	riding = null
	on_boat = false
	flying = false
	player.riding = false
	player.flying = false
	player.position = Vector3(start_pos.x, ground_y(start_pos.x, start_pos.y), start_pos.y)
	_apply_looks()
	save_game()

func _apply_looks():
	player.set_cloth(cloth)
	player.set_tool(tool)
	player.set_weapon(weapon)
	player.set_boat(boat)
	player.show_boat(on_boat)
	player.set_jetpack(jetpak)

func save_game():
	if paused_world:
		return
	var cf := ConfigFile.new()
	for k in ["inv", "era", "tool", "cloth", "boat", "weapons", "weapon", "jetpak", "level", "xp", "stat_pts", "stats",
			"hp", "food", "water", "day_t", "play_time", "seen", "tamed_kinds", "raid_count"]:
		cf.set_value("o", k, get(k))
	var pp := player_flat()
	if on_boat or riding != null or flying:
		pp = _safe_land_near(pp)
	cf.set_value("o", "pos", pp)
	var bl := []
	for b in buildings:
		if not b.get("npc", false):
			bl.append({"id": b["id"], "pos": b["pos"], "rot": b["rot"]})
	cf.set_value("o", "buildings", bl)
	var pets := []
	for a in animals:
		if a.tamed:
			pets.append({"kind": a.kind, "name": a.pet_name, "pos": a.flat_pos(), "hp": a.hp, "lvl": a.lvl,
				"mode": a.mode, "guard": a.guard_pos, "xp": a.pet_xp})
	cf.set_value("o", "pets", pets)
	cf.save(SAVE)

func _safe_land_near(p: Vector2) -> Vector2:
	if terrain.height(p.x, p.y) > 0.3:
		return p
	for r in range(2, 120, 2):
		for k in 16:
			var a := k * TAU / 16.0
			var q := p + Vector2(cos(a), sin(a)) * r
			if terrain.height(q.x, q.y) > 0.5:
				return q
	return start_pos

func load_game() -> bool:
	var cf := ConfigFile.new()
	if cf.load(SAVE) != OK:
		return false
	_new_game()
	for k in ["inv", "era", "tool", "cloth", "boat", "weapons", "weapon", "jetpak", "level", "xp", "stat_pts", "stats",
			"hp", "food", "water", "day_t", "play_time", "seen", "tamed_kinds", "raid_count"]:
		if cf.has_section_key("o", k):
			set(k, cf.get_value("o", k))
	if not cf.has_section_key("o", "day_t"):
		day_t = cf.get_value("o", "day", 0.08)
	era = mini(era, D.ERAS.size() - 1)
	cloth = mini(cloth, D.CLOTHES.size() - 1)
	if not weapons.has(weapon):
		weapon = "el"
	var keep_hp := hp
	recompute_stats()
	hp = clampf(keep_hp, 1.0, maxhp)
	var p: Vector2 = cf.get_value("o", "pos", start_pos)
	if terrain.height(p.x, p.y) < 0.2:
		p = start_pos
	player.position = Vector3(p.x, ground_y(p.x, p.y), p.y)
	for b in cf.get_value("o", "buildings", []):
		if D.recipe(b["id"]).is_empty():
			continue
		_place_building(b["id"], b["pos"], b["rot"])
	var old := {"otcul": "bronto", "yirtici": "raptor", "dev": "trex"}
	for pt in cf.get_value("o", "pets", []):
		var kind: String = old.get(pt["kind"], pt["kind"])
		if not D.ANIMALS.has(kind):
			continue
		var an = _add_animal(kind, pt["pos"], pt.get("lvl", 5))
		an.tamed = true
		an.state = "takip"
		an.pet_name = pt["name"]
		an.mode = pt.get("mode", "takip")
		an.guard_pos = pt.get("guard", pt["pos"])
		an.pet_xp = pt.get("xp", 0)
		an.recompute(true)
		an.hp = minf(pt["hp"], an.maxhp)
	_apply_looks()
	return true

# ---------------------------------------------------------------- her kare
func _process(delta):
	if kk == null:
		return
	if not is_loaded:
		kk.tick(21)
		return
	if paused_world:
		kk.tick(22)
		_update_env(delta)
		return
	kk.tick(0)
	if Engine.get_process_frames() % 60 == 0:
		_kk_info()
	play_time += delta
	day_t = fmod(day_t + delta / DAY_LEN, 1.0)
	act_cd = maxf(act_cd - delta, 0.0)
	msg_cd = maxf(msg_cd - delta, 0.0)
	if player_dead:
		dead_t -= delta
		if dead_t <= 0.0:
			_respawn()
	else:
		kk.tick(1)
		_move(delta)
		kk.tick(2)
		_survival(delta)
		kk.tick(3)
		_find_target()
		var want_act: bool = hud.act_held or Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE)
		if want_act and act_cd <= 0.0 and not hud.any_panel_open():
			kk.tick(4)
			_act()
	kk.tick(5)
	_projectiles(delta)
	kk.tick(6)
	_turrets(delta)
	kk.tick(7)
	_harvesters(delta)
	kk.tick(8)
	_night_raids()
	if Engine.get_process_frames() % 60 == 0:
		kk.tick(9)
		_auto_lighten()
	res_t += delta
	if res_t > 1.0:
		kk.tick(10)
		_respawn_resources(res_t)
		res_t = 0.0
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		kk.tick(11)
		spawn_timer = 12.0
		_respawn_animals()
		_discover()
	kk.tick(12)
	_update_cam(delta)
	kk.tick(13)
	_update_env(delta)
	kk.tick(14)
	_anim_buildings(delta)
	kk.tick(15)
	hud.refresh(delta)
	save_t += delta
	if save_t > 30.0:
		kk.tick(16)
		save_t = 0.0
		save_game()
	kk.tick(17)

func _kk_info():
	var p := player_flat()
	var active := 0
	for a in animals:
		if a.model.visible:
			active += 1
	kk.info = "%d FPS · %s (x %d, z %d) · %s · yaratık %d (görünen %d) · bina %d · mermi %d · kalite %d · hafifletme %d · çağ %d%s%s" % [
		Engine.get_frames_per_second(), terrain.region_name(p.x, p.y), int(p.x), int(p.y), clock_text(),
		animals.size(), active, buildings.size(), projectiles.size(), quality, lighten_level, era,
		" · binekte" if riding != null else "", " · uçuyor" if flying else ""]
	kk.info += "\nEkran kartı: %d çizim komutu · %d nesne · %dk üçgen · en uzun kare %d ms · bellek %d MB · video bellek %d MB" % [
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000), kk.worst_frame,
		int(OS.get_static_memory_usage() / 1048576), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576)]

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
			KEY_Q:
				cycle_weapon()
			KEY_P:
				hud.toggle_pets()
			KEY_J:
				toggle_fly()
			KEY_ESCAPE:
				hud.close_panels()
				hud.gm.close()
			KEY_SLASH, KEY_F1:
				hud.open_gm()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_zoom = clampf(cam_zoom - 0.1, 0.5, 2.5)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_zoom = clampf(cam_zoom + 0.1, 0.5, 2.5)

# ---------------------------------------------------------------- hareket
func _move(delta):
	var dir := Vector2.ZERO
	if not hud.any_panel_open():
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): dir.y -= 1
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): dir.y += 1
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): dir.x -= 1
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): dir.x += 1
		dir += hud.joy_vec
	if dir.length() > 1.0:
		dir = dir.normalized()
	var want_run: bool = (hud.run_on or gm_run or Input.is_key_pressed(KEY_SHIFT)) and dir.length() > 0.1
	var running := want_run and (stamina > 3.0 or gm_run) and not on_boat and not flying
	var speed: float = 5.0 * (1.0 + 0.02 * stats["hiz"]) * gm_speed
	if riding != null:
		speed = float(riding.info.get("ride_speed", float(riding.info["speed"]) * 1.25))
	elif flying:
		speed = 14.0
	elif on_boat:
		speed = 9.0 if boat == 1 else 17.0
	if running:
		speed *= 1.6
		if not gm_run:
			stamina = maxf(stamina - delta * 14.0, 0.0)
	var p := player_flat()
	var moving := dir.length() > 0.05
	player.moving = moving
	player.running = running
	player.show_flames(flying)
	if not moving:
		_place_y(delta)
		return
	var np: Vector2 = p + dir * speed * delta
	var h: float = terrain.height(np.x, np.y)
	if absf(np.x) > terrain.HALF - 8.0 or absf(np.y) > terrain.HALF - 8.0:
		_msg("Dünyanın sonu: ufukta yalnızca okyanus var.")
		return
	if player_flying():
		pass
	elif riding != null and riding.is_sea():
		if h > -1.0:
			_msg("Megalodon karaya çıkamaz. İnmek için R / İn.")
			return
	elif riding != null:
		if h < -0.6:
			_msg("Binek yüzemez. Önce in (R).")
			return
	elif not on_boat and h < -0.6:
		if boat > 0:
			on_boat = true
			player.show_boat(true)
		else:
			if terrain.is_fresh_water(np.x, np.y):
				_msg("Göl derin. Kenardan su içebilirsin.")
			else:
				_msg("Deniz çok derin! Sal yap ya da uçan / yüzen bir yaratık evcilleştir.")
			return
	elif on_boat and h > -0.25:
		on_boat = false
		player.show_boat(false)
	if not on_boat and not player_flying():
		np = _collide(np)
	player.position.x = np.x
	player.position.z = np.y
	player.rotation.y = lerp_angle(player.rotation.y, atan2(dir.x, dir.y), minf(delta * 12.0, 1.0))
	_place_y(delta)

func _place_y(delta):
	var h: float = terrain.height(player.position.x, player.position.z)
	var y := maxf(h, -0.9)
	if player_flying():
		y = maxf(h, 0.0) + (8.0 if riding != null else 6.0)
	elif riding != null and riding.is_sea():
		y = -0.6
	elif on_boat:
		y = 0.15 + sin(play_time * 2.0) * 0.06
	player.position.y = lerpf(player.position.y, y, minf(delta * (4.0 if player_flying() else 15.0), 1.0))
	if riding != null:
		player.ride_h = float(riding.info.get("saddle", 1.0)) * (1.25 if riding.alpha else 1.0)

func _collide(np: Vector2) -> Vector2:
	var pr = 0.35 + (riding.radius() * 0.6 if riding != null else 0.0)
	for r in res_near(np, 3.0):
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

func toggle_fly():
	if (not jetpak and not gm_fly) or riding != null:
		return
	if flying:
		var h: float = terrain.height(player.position.x, player.position.z)
		if h < -0.6:
			if boat > 0:
				on_boat = true
				player.show_boat(true)
			else:
				_msg("Denizin üstünde inemezsin! Karaya uç.")
				return
		flying = false
	else:
		flying = true
		on_boat = false
		player.show_boat(false)
	player.flying = flying

# ---------------------------------------------------------------- hayatta kalma
func _survival(delta):
	var meta := maxf(1.0 - 0.03 * stats["dayanik"], 0.4)
	var mult: float = (1.3 if hud.run_on else 1.0) * meta
	food = maxf(food - delta * 0.08 * mult, 0.0)
	water = maxf(water - delta * 0.11 * mult, 0.0)
	if not player.running:
		stamina = minf(stamina + delta * (12.0 if food > 0.0 else 4.0), maxst)
	warn_t -= delta
	if food <= 0.0 or water <= 0.0:
		hp -= delta * 0.4
		if warn_t <= 0.0:
			warn_t = 12.0
			toast("Açsın ya da susuzsun! Canın azalıyor.", Color(1, 0.5, 0.4))
	var cold := 0.0
	if is_night() and not near_building("ates", 6.0) and not near_building("kulube", 3.0) and not on_boat and cloth < 2:
		cold = 0.12 if cloth == 0 else 0.04
		if terrain.height(player.position.x, player.position.z) > 22.0:
			cold *= 2.0
	elif terrain.height(player.position.x, player.position.z) > 24.0 and cloth < 2:
		cold = 0.08  # karlı zirve
	if cold > 0.0:
		hp -= delta * cold
		if warn_t <= 0.0:
			warn_t = 15.0
			toast("Üşüyorsun! Giysi yap ya da ateşin yanına git.", Color(0.6, 0.8, 1.0))
	if terrain.is_lava(player.position.x, player.position.z) and not player_flying():
		hp -= delta * 25.0
		_msg("Lav! Hemen uzaklaş!")
	if food > 25.0 and water > 25.0 and cold == 0.0:
		hp = minf(hp + delta * (1.0 if food > 60.0 and water > 60.0 else 0.6), maxhp)
	if in_shield(player_flat()):
		hp = minf(hp + delta * 3.0, maxhp)
	if hp <= 0.0:
		_die()

func damage_player(dmg: float, who: String, attacker = null):
	if player_dead or god:
		return
	if riding != null:
		animal_hit(riding, dmg, 0.0, attacker)
		if riding != null and riding.hp <= 0.0:
			dismount()
		return
	hp -= dmg * (1.0 - D.ARMOR[cloth])
	player.attack()
	if attacker != null:
		for a in animals:
			if a.tamed and a.state == "takip" and a.enemy == null:
				a.enemy = attacker
	if hp <= 0.0:
		_die()

func _die():
	if player_dead:
		return
	player_dead = true
	dead_t = 4.0
	hp = 0.0
	if riding != null:
		dismount()
	flying = false
	player.flying = false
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
		if b["id"] == "kulube" and not b.get("npc", false):
			p = b["pos"] + Vector2(0, 3.5)
	player.position = Vector3(p.x, ground_y(p.x, p.y), p.y)
	for a in animals:
		if a.state == "saldir" and a.prey == null:
			a.state = "gez"
		if a.tamed and a.mode == "takip":
			a.position = player.position + Vector3(2, 0, 1)
	save_game()

# ---------------------------------------------------------------- hedef seçimi
func weapon_info() -> Dictionary:
	return D.WEAPONS[weapon]

func _ranged() -> bool:
	return weapon_info().has("range")

func _find_target():
	var p := player_flat()
	target = {}
	var fwd := Vector2(sin(player.rotation.y), cos(player.rotation.y))
	# 0) NPC
	for n in npcs:
		if n["pos"].distance_to(p) < 3.2:
			target = {"type": "npc", "npc": n, "verb": "Takas", "label": n["data"]["name"] + " — takas yap"}
			return
	# 1) yaratıklar
	var best := 999.0
	var reach_extra = 0.6 + (riding.radius() if riding != null else 0.0)
	for a in animals:
		if a.hp <= 0.0 or a == riding:
			continue
		var d: float = a.flat_pos().distance_to(p) - a.radius()
		if d > REACH + reach_extra:
			continue
		var t := _animal_action(a)
		if t.is_empty():
			continue
		if d < best:
			best = d
			target = t
	if not target.is_empty() and target["type"] != "saldir":
		return
	# 2) uzak hedef (menzilli silah)
	if _ranged() and target.is_empty():
		var rng: float = weapon_info()["range"]
		var bscore := 1e9
		# kilitli hedef: yürürken hedef sürekli değişmesin
		if is_instance_valid(aim_lock) and aim_lock.hp > 0.0 and not aim_lock.tamed and aim_lock.state != "bayil" \
				and aim_lock.flat_pos().distance_to(p) < rng * 1.15:
			target = _animal_action(aim_lock)
			if not target.is_empty():
				target["type"] = "ates"
				target["verb"] = "Ateş"
				return
		aim_lock = null
		for a in animals:
			if a.tamed or a.hp <= 0.0 or a.state == "bayil":
				continue
			var v: Vector2 = a.flat_pos() - p
			var d := v.length()
			if d > rng:
				continue
			var facing := v.normalized().dot(fwd)
			var score := d - facing * 6.0
			if a.state == "saldir":
				score -= 8.0
			if score < bscore:
				bscore = score
				target = _animal_action(a)
				target["type"] = "ates"
				target["verb"] = "Ateş"
				aim_lock = a
	if not target.is_empty():
		return
	# 3) kaynaklar
	best = 999.0
	for r in res_near(p, REACH + 4.0):
		if not r["alive"]:
			continue
		var d: float = r["pos"].distance_to(p) - Builds.resource_radius(r["kind"])
		if d > REACH + reach_extra or d >= best:
			continue
		var info: Dictionary = D.RES[r["kind"]]
		var verb := "Topla"
		if r["kind"] in ["agac", "palmiye", "cam_agaci", "kuru_agac"]:
			verb = "Kes"
		elif info["tier"] >= 1 and r["kind"] != "kum":
			verb = "Kaz"
		var lab: String = info["name"]
		var mount_ok: bool = riding != null and riding.info.get("gather", {}).has(r["kind"])
		var locked: bool = tool < int(info["tier"]) and not mount_ok
		if locked:
			lab += " — " + D.TOOLS[info["tier"]] + " gerekli!"
			verb = "Kilitli"
		elif mount_ok:
			lab += " — binek toplayıcı x%d" % riding.info["gather"][r["kind"]]
		best = d
		target = {"type": "kaynak", "r": r, "verb": verb, "label": lab, "locked": locked}
	if not target.is_empty():
		return
	# 4) binalar
	for b in buildings:
		var d: float = b["pos"].distance_to(p) - Builds.building_radius(b["id"])
		if d > REACH + 1.5:
			continue
		match b["id"]:
			"kulube":
				if is_night() and not b.get("npc", false):
					target = {"type": "uyu", "verb": "Uyu", "label": "Kulübe — sabaha kadar uyu"}
					return
			"ates":
				if inv.get("et", 0) > 0:
					target = {"type": "pisir", "verb": "Pişir", "label": "Kamp Ateşi — çiğ eti pişir (%d)" % inv["et"]}
					return
			"isinlanma":
				target = {"type": "isinlan", "b": b, "verb": "Işınlan", "label": "Işınlanma Kapısı — sonraki kapıya git"}
				return
	# 5) su
	for k in [0.0, 1.2, 2.2]:
		var q: Vector2 = p + fwd * k
		if terrain.height(q.x, q.y) < 0.0 and not on_boat and not player_flying():
			if terrain.is_fresh_water(q.x, q.y):
				if water >= 95.0 and inv.get("testi", 0) > 0:
					target = {"type": "doldur", "verb": "Doldur", "label": "Tatlı su — testiyi doldur"}
				else:
					target = {"type": "su", "verb": "Su İç", "label": "Tatlı su"}
			else:
				target = {"type": "tuzlu", "verb": "Su İç", "label": "Deniz suyu (tuzlu!)"}
			return
	if terrain.is_fresh_water(p.x, p.y) and terrain.height(p.x, p.y) < 0.6 and not player_flying():
		target = {"type": "su", "verb": "Su İç", "label": "Tatlı su"}

func best_food_for(a) -> String:
	for f in D.foods_for(a.kind):
		if inv.get(f, 0) > 0:
			return f
	return ""

func _animal_action(a) -> Dictionary:
	var name: String = "%s Sv.%d" % [a.info["name"], a.lvl]
	if a.alpha:
		name = "ALFA " + name
	if a.tamed:
		# dost komutları sol taraftaki küçük düğmelerde (saldırı tuşu karışmasın)
		return {}
	var food := best_food_for(a)
	if a.state == "bayil" and a.can_tame():
		var pct := int(a.tame_pts / a.tame_need * 100.0)
		var tp := int(a.torpor / a.maxtorpor * 100.0)
		if tp < 45 and inv.get("uyku", 0) > 0:
			return {"type": "uyut", "a": a, "verb": "Uyut", "label": "%s — uyanmak üzere! Uyku meyvesi ver (bayılma %%%d)" % [name, tp]}
		if food != "" and a.eat_cd <= 0.0:
			return {"type": "besle", "a": a, "food": food, "verb": "Besle",
				"label": "%s — evcilleşme %%%d · bayılma %%%d · yem: %s (%d)" % [name, pct, tp, D.item_name(food), inv[food]]}
		var lab := "%s — evcilleşme %%%d · bayılma %%%d" % [name, pct, tp]
		if food == "":
			lab += " · yemi yok! (%s)" % D.item_name(D.foods_for(a.kind)[0])
		else:
			lab += " · sindiriyor..."
		return {"type": "bekle", "a": a, "verb": "...", "label": lab}
	if a.is_passive() and food != "" and weapon == "el" and a.state != "saldir":
		var pct := int(a.tame_pts / a.tame_need * 100.0)
		return {"type": "besle", "a": a, "food": food, "verb": "Besle", "label": "%s — elden besle: evcilleşme %%%d" % [name, pct]}
	var lab2 := "%s  %d/%d" % [name, int(a.hp), int(a.maxhp)]
	if a.can_tame():
		if a.is_passive():
			lab2 += "  (Alet/Yumruk seçiliyken yemle elden beslenir)"
		else:
			lab2 += "  (bayılt ve evcilleştir: sopa, sapan, narkotik ok)"
	return {"type": "saldir", "a": a, "verb": "Vur", "label": lab2}

# ---------------------------------------------------------------- eylemler
func _act():
	var t := target
	var hit_cd := maxf(0.5 - tool * 0.035, 0.28)
	if t.is_empty():
		act_cd = hit_cd
		player.attack()
		return
	match t["type"]:
		"npc":
			act_cd = 0.6
			hud.open_trade(t["npc"])
		"saldir":
			act_cd = hit_cd + 0.1
			if stamina < 2.0:
				_msg("Çok yorgunsun! Biraz dinlen.")
				return
			if _ranged():
				_fire(t["a"])
				return
			stamina -= 3.0
			_face(t["a"].flat_pos())
			player.attack()
			var w := weapon_info()
			var dmg: float = (4.0 + tool * 5.0 if weapon == "el" else float(w["dmg"])) + level * 0.3
			var torp: float = (5.0 if tool == 0 else 0.0) if weapon == "el" else float(w["torpor"]) + level * 0.2
			if riding != null:
				dmg = riding.dmg * 1.4
				torp = 0.0
				riding._lunge()
			animal_hit(t["a"], dmg * dmg_mult(), torp, null)
		"ates":
			act_cd = 0.55 if weapon in ["sapan", "yay", "yay_narko"] else 0.4
			_fire(t["a"])
		"besle":
			act_cd = 0.5
			var a = t["a"]
			var f: String = t["food"]
			inv[f] -= 1
			if a.feed(f):
				_tamed(a)
			else:
				toast("%s yedi: evcilleşme %%%d" % [D.item_name(f), int(a.tame_pts / a.tame_need * 100.0)], Color(0.7, 1.0, 0.7))
		"uyut":
			act_cd = 0.5
			inv["uyku"] -= 1
			t["a"].feed("uyku")
			toast("Uyku meyvesi verdin: daha uzun uyuyacak", Color(0.8, 0.6, 1.0))
		"bekle":
			act_cd = 0.3
		"bin":
			act_cd = 0.6
			_mount(t["a"])
		"komut":
			act_cd = 0.6
			pet_toggle(t["a"])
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
			if riding != null:
				riding._lunge()
			_hit_resource(r)
		"uyu":
			act_cd = 1.0
			day_t = 0.02
			hp = maxhp
			toast("Güzel bir uyku çektin. Günaydın!", Color(1, 0.95, 0.6))
			save_game()
		"pisir":
			act_cd = 0.4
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
			_msg("Deniz suyu tuzlu, içilmez! Tatlı su: Berrak Göl ve nehir.")
		"isinlan":
			act_cd = 1.5
			_teleport(t["b"])

func _tamed(a):
	tamed_kinds[a.kind] = tamed_kinds.get(a.kind, 0) + 1
	var extra := " Üstüne binebilirsin!" if a.can_ride() else ""
	if a.is_flyer():
		extra = " Uçan binek: denizleri aşabilirsin!"
	elif a.is_sea():
		extra = " Yüzen binek: denizde hızla gidersin!"
	toast("%s evcilleşti! Adı: %s (Sv.%d).%s" % [a.info["name"], a.pet_name, a.lvl, extra], Color(0.5, 1.0, 0.6))
	hud.show_banner("EVCİLLEŞTİ: " + a.info["name"].to_upper())
	gain_xp(a.xp_value())
	save_game()

func _face(p: Vector2):
	var d := p - player_flat()
	if d.length() > 0.01:
		player.rotation.y = atan2(d.x, d.y)

func cycle_weapon():
	var owned := []
	for w in D.WEAPON_ORDER:
		if weapons.has(w):
			owned.append(w)
		elif w == "yay_narko" and weapons.has("yay"):
			owned.append(w)
	var i := owned.find(weapon)
	weapon = owned[(i + 1) % owned.size()]
	player.set_weapon(weapon)
	var w := weapon_info()
	var t: String = w["name"]
	if w.has("ammo"):
		t += " — cephane: %s (%d)" % [D.item_name(w["ammo"]), inv.get(w["ammo"], 0)]
	toast(t, Color(0.8, 0.9, 1.0))

func _hit_resource(r: Dictionary):
	var info: Dictionary = D.RES[r["kind"]]
	var mult = 1
	var dmg := 1 + int(maxi(tool - int(info["tier"]), 0) / 2)
	if riding != null and riding.info.get("gather", {}).has(r["kind"]):
		mult = riding.info["gather"][r["kind"]]
		dmg = maxi(dmg, 3)
	r["hp"] -= dmg
	var n: Node3D = r["node"]
	var tw = n.create_tween()
	var s := n.scale
	tw.tween_property(n, "scale", s * 1.12, 0.06)
	tw.tween_property(n, "scale", s, 0.1)
	_spark(n.position + Vector3(0, 0.6, 0), Color(0.9, 0.8, 0.6))
	if r["hp"] > 0:
		return
	_harvest(r, mult, true)

func _harvest(r: Dictionary, mult: int, show: bool):
	var info: Dictionary = D.RES[r["kind"]]
	var got := []
	for k in info["drops"]:
		var rng: Array = info["drops"][k]
		var c := randi_range(rng[0], rng[1]) * mult
		if c > 0:
			add_item(k, c)
			got.append("+%d %s" % [c, D.item_name(k)])
	if show and got.size() > 0:
		toast("  ".join(got), Color(0.8, 1.0, 0.7))
	gain_xp(2 + int(info["tier"]) * 2)
	r["alive"] = false
	r["timer"] = info["respawn"]
	r["node"].visible = false
	hud.refresh_craft()

# ---------------------------------------------------------------- silahlar ve mermiler
func _fire(a):
	var w := weapon_info()
	var ammo: String = w["ammo"]
	var use: int = w.get("ammo_use", 1)
	if inv.get(ammo, 0) < use:
		_msg("Cephane yok: %s! Üret menüsünden yap." % D.item_name(ammo))
		act_cd = 0.8
		return
	inv[ammo] -= use
	_face(a.flat_pos())
	player.attack()
	var from := player.global_position + Vector3(0, 1.4, 0)
	var spd := 35.0
	var col := Color(0.6, 0.6, 0.6)
	var size := 0.12
	match weapon:
		"sapan": spd = 30.0
		"yay": col = Color(0.7, 0.55, 0.35)
		"yay_narko": col = Color(0.6, 0.3, 0.9)
		"tufek":
			spd = 90.0
			col = Color(1.0, 0.85, 0.4)
			size = 0.08
		"dart_tufek":
			spd = 60.0
			col = Color(0.6, 0.3, 1.0)
		"lazer_tufek":
			spd = 120.0
			col = Color(0.3, 0.9, 1.0)
		"plazma_tufek":
			spd = 55.0
			col = Color(0.8, 0.4, 1.0)
			size = 0.45
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	sm.radial_segments = 6
	sm.rings = 3
	mi.mesh = sm
	var m := Player.smat(col, 3.0 if weapon in ["lazer_tufek", "plazma_tufek", "tufek", "dart_tufek", "yay_narko"] else 0.0)
	mi.material_override = m
	mi.position = from
	if weapon in ["yay", "yay_narko", "dart_tufek", "lazer_tufek"]:
		mi.scale = Vector3(0.6, 0.6, 4.0)
	add_child(mi)
	var dmg := float(w["dmg"]) * dmg_mult() + level * 0.3
	projectiles.append({"node": mi, "target": a, "speed": spd, "dmg": dmg, "torp": float(w["torpor"]) + level * 0.2})

func _projectiles(delta):
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		var n: MeshInstance3D = pr["node"]
		var a = pr["target"]
		if not is_instance_valid(a) or a.hp <= 0.0:
			n.queue_free()
			projectiles.remove_at(i)
			continue
		var tp: Vector3 = a.global_position + Vector3(0, a.top * 0.5, 0)
		var d := tp - n.global_position
		var step: float = pr["speed"] * delta
		if d.length() <= step + a.radius() * 0.5:
			animal_hit(a, pr["dmg"], pr["torp"], null)
			n.queue_free()
			projectiles.remove_at(i)
			continue
		n.look_at(tp, Vector3.UP) if d.length() > 0.1 and absf(d.normalized().y) < 0.99 else null
		n.global_position += d.normalized() * step

func spit_fx(from: Vector3, to: Vector3):
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.15
	sm.height = 0.3
	mi.mesh = sm
	mi.material_override = Player.mat(Color(0.5, 0.9, 0.2), 1.5)
	mi.position = from
	add_child(mi)
	var tw = mi.create_tween()
	tw.tween_property(mi, "position", to, 0.35)
	tw.tween_callback(mi.queue_free)

func _beam(from: Vector3, to: Vector3, c: Color):
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	var len := from.distance_to(to)
	cm.top_radius = 0.06
	cm.bottom_radius = 0.06
	cm.height = len
	cm.radial_segments = 6
	mi.mesh = cm
	var m := Player.mat(c, 4.0)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	add_child(mi)
	mi.global_position = (from + to) * 0.5
	mi.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.RIGHT)
	mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	var tw = mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(0.1, 1, 0.1), 0.15)
	tw.tween_callback(mi.queue_free)

# ---------------------------------------------------------------- yaratık vuruşları
func animal_hit(a, dmg: float, torp: float, attacker):
	if not is_instance_valid(a) or a.hp <= 0.0:
		return
	var was_knocked: bool = a.state == "bayil"
	a.take_hit(dmg, torp, attacker)
	_spark(a.position + Vector3(0, a.top * 0.5, 0), Color(1, 0.3, 0.3) if torp <= 0.0 else Color(0.7, 0.4, 1.0))
	if attacker == null:
		for p in animals:
			if p.tamed and p.state == "takip" and p != a and not was_knocked and a.state != "bayil":
				p.enemy = a
	if a.hp <= 0.0:
		_kill_animal(a, attacker)

func _kill_animal(a, attacker = null):
	if not is_instance_valid(a):
		return
	a.hp = 0.0
	if a == riding:
		dismount()
	if not a.tamed:
		var by_us: bool = attacker == null or (attacker is String) or (is_instance_valid(attacker) and attacker.tamed)
		if by_us:
			var got := []
			var mult = (1.0 + a.lvl * 0.02) * (3.0 if a.alpha else 1.0)
			for k in a.info["drops"]:
				var rng: Array = a.info["drops"][k]
				var c := int(randi_range(rng[0], rng[1]) * mult)
				if c > 0:
					add_item(k, c)
					got.append("+%d %s" % [c, D.item_name(k)])
			if a.alpha:
				var t := randi_range(1, 2)
				add_item("alfa_dis", t)
				got.append("+%d Alfa Dişi" % t)
				hud.show_banner("ALFA YENİLDİ!")
			toast(a.info["name"] + " avlandı!  " + "  ".join(got), Color(1, 0.85, 0.6))
			gain_xp(a.xp_value())
			if attacker != null and not (attacker is String) and is_instance_valid(attacker):
				attacker.gain_pet_xp(a.xp_value())
	else:
		toast(a.pet_name + " öldü...", Color(1, 0.5, 0.5))
	animals.erase(a)
	var tw = a.create_tween()
	tw.tween_property(a, "scale", Vector3(1, 0.05, 1), 0.4)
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

# ---------------------------------------------------------------- binek ve evcil komutları
func _mount(a):
	riding = a
	a.state = "binek"
	player.riding = true
	on_boat = false
	player.show_boat(false)
	var msg = a.pet_name + " sırtındasın! İnmek için 'İn' (R)."
	if a.is_flyer():
		msg = a.pet_name + " ile uçuyorsun! Denizleri aşabilirsin."
	toast(msg, Color(0.9, 0.7, 1.0))

func dismount():
	if riding == null:
		return
	var a = riding
	var p := player_flat()
	var h: float = terrain.height(p.x, p.y)
	if a.hp > 0.0 and h < -0.6:
		if boat > 0:
			on_boat = true
			player.show_boat(true)
		else:
			_msg("Burada inersen boğulursun! Karaya yaklaş.")
			return
	riding = null
	a.state = "takip"
	a.mode = "takip"
	player.riding = false
	player.ride_h = 0.0
	var side = Vector3(cos(player.rotation.y), 0, -sin(player.rotation.y)) * (a.radius() + 0.8)
	player.position += side

# sol düğmeler için: en yakın dost
func nearest_pet(maxd := 7.0):
	var p := player_flat()
	var best = null
	var bd := maxd
	for a in animals:
		if not a.tamed or a.hp <= 0.0 or a == riding:
			continue
		var d: float = a.flat_pos().distance_to(p) - a.radius()
		if d < bd:
			bd = d
			best = a
	return best

func pet_ride(a):
	if a == null or riding != null or flying or not a.can_ride():
		return
	_mount(a)

func pet_toggle(a):
	if a.mode == "takip":
		a.mode = "bekle"
		a.guard_pos = a.flat_pos()
		toast(a.pet_name + " burada bekleyip etrafı koruyacak.", Color(0.7, 1.0, 0.7))
	else:
		a.mode = "takip"
		toast(a.pet_name + " seni takip ediyor.", Color(0.7, 1.0, 0.7))

func pets_all(mode: String):
	for a in animals:
		if a.tamed and a.state != "binek":
			a.mode = mode
			a.guard_pos = a.flat_pos()

func pet_release(a):
	if a == riding:
		dismount()
	a.tamed = false
	a.state = "gez"
	a.home = a.flat_pos()
	a._update_label()
	toast(a.pet_name + " özgür bırakıldı.", Color(0.9, 0.9, 0.9))

func pets() -> Array:
	return animals.filter(func(a): return a.tamed)

# ---------------------------------------------------------------- takas
func can_trade(o: Dictionary) -> bool:
	for k in o["give"]:
		if inv.get(k, 0) < o["give"][k]:
			return false
	return true

func trade(o: Dictionary):
	if not can_trade(o):
		return
	for k in o["give"]:
		inv[k] -= o["give"][k]
	var got := []
	for k in o["get"]:
		add_item(k, o["get"][k])
		got.append("+%d %s" % [o["get"][k], D.item_name(k)])
	toast("Takas: " + "  ".join(got), Color(1, 0.9, 0.5))
	save_game()

# ---------------------------------------------------------------- yeme
func eat_best():
	if paused_world or player_dead:
		return
	var order := ["sifa", "pismis", "su", "hindistan", "cilek", "et"]
	if hp > maxhp * 0.6:
		order.erase("sifa")
	if water < food:
		order = ["su", "hindistan", "cilek", "pismis", "et"]
		if hp < maxhp * 0.6:
			order.push_front("sifa")
	for id in order:
		if inv.get(id, 0) <= 0:
			continue
		var it: Dictionary = D.ITEMS[id]
		var hurt: bool = hp < maxhp - 1.0 and it.get("hp", 0) > 0
		if it.get("food", 0) > 0 and food > 97.0 and it.get("water", 0) == 0 and not hurt:
			continue
		if it.get("water", 0) > 0 and water > 97.0 and it.get("food", 0) == 0 and not hurt:
			continue
		inv[id] -= 1
		food = minf(food + it.get("food", 0), 100.0)
		water = minf(water + it.get("water", 0), 100.0)
		hp = clampf(hp + it.get("hp", 0), 1.0, maxhp)
		if it.has("returns"):
			add_item(it["returns"], 1)
		var t: String = it["name"] + " kullandın."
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
		"weapon": return weapons.has(r["id"])
		"gadget": return jetpak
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
		var fwd := Vector2(sin(player.rotation.y), cos(player.rotation.y))
		pos = player_flat() + fwd * (2.2 + Builds.building_radius(r["id"]))
		if terrain.height(pos.x, pos.y) < 0.3 or on_boat or player_flying():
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
			toast("Yeni alet: %s — artık %s kırabilirsin!" % [D.TOOLS[tool], D.TOOL_GUIDE[tool].to_lower()], Color(0.7, 0.9, 1.0))
		"cloth":
			cloth = r["level"]
			player.set_cloth(cloth)
			toast("Yeni giysi: " + D.CLOTHES[cloth], Color(0.7, 0.9, 1.0))
		"boat":
			boat = r["level"]
			player.set_boat(boat)
			toast(D.BOATS[boat] + " hazır! Denize doğru yürü.", Color(0.7, 0.9, 1.0))
		"weapon":
			weapons.append(r["id"])
			weapon = r["id"]
			player.set_weapon(weapon)
			toast("Yeni silah: %s (Silah düğmesi / Q ile değiştir)" % D.WEAPONS[r["id"]]["name"], Color(0.7, 0.9, 1.0))
		"gadget":
			jetpak = true
			player.set_jetpack(true)
			toast("Jet Paketi hazır! 'Uç' düğmesi (J) ile havalan.", Color(0.7, 0.9, 1.0))
		"item":
			for k in r["gives"]:
				add_item(k, r["gives"][k])
			toast("Üretildi: %s x%d" % [D.recipe_name(r), r["gives"].values()[0]], Color(0.7, 0.9, 1.0))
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
	n.position = Vector3(pos.x, terrain.height(pos.x, pos.y), pos.y)
	n.rotation.y = rot
	add_child(n)
	buildings.append({"id": id, "pos": pos, "rot": rot, "node": n, "cd": 0.0})

func _anim_buildings(delta):
	var t := Time.get_ticks_msec() * 0.001
	var p := player_flat()
	for b in buildings:
		if b["pos"].distance_to(p) > 90.0:
			continue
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
			"reaktor":
				for i in 3:
					var r := n.get_node_or_null("halka%d" % i)
					if r:
						r.rotate_y(delta * (0.8 + i * 0.4))
						r.rotate_x(delta * 0.3)
			"isinlanma":
				var k := n.get_node_or_null("kapi")
				if k:
					k.rotation.y += delta * 2.0
			"hasat":
				var arm := n.get_node_or_null("kol")
				if arm:
					arm.rotation.y = sin(t * 2.0) * 0.8

# ---------------------------------------------------------------- savunma, hasat robotu, ışınlanma
func _turrets(delta):
	for b in buildings:
		if not b["id"] in ["taret", "lazer_taret"]:
			continue
		b["cd"] = b.get("cd", 0.0) - delta
		if b["cd"] > 0.0:
			continue
		var laser: bool = b["id"] == "lazer_taret"
		var rng := 32.0 if laser else 20.0
		var best = null
		var bd := rng
		for a in animals:
			if a.tamed or a.hp <= 0.0 or a.state == "bayil":
				continue
			if not (a.state in ["saldir", "baskin"] or a.info["mood"] == "vahsi"):
				continue
			var d: float = a.flat_pos().distance_to(b["pos"])
			if d < bd:
				bd = d
				best = a
		if best == null:
			b["cd"] = 0.5
			continue
		b["cd"] = 1.2 if laser else 0.45
		var n: Node3D = b["node"]
		var head := n.get_node_or_null("kafa")
		var from: Vector3 = n.global_position + Vector3(0, 2.7 if laser else 2.0, 0)
		var to: Vector3 = best.global_position + Vector3(0, best.top * 0.5, 0)
		if head:
			head.look_at(Vector3(to.x, head.global_position.y, to.z), Vector3.UP)
			head.rotate_y(PI)
		_beam(from, to, Color(1.0, 0.2, 0.3) if laser else Color(1.0, 0.85, 0.4))
		animal_hit(best, 90.0 if laser else 18.0, 0.0, "taret")

func _harvesters(delta):
	harvest_t -= delta
	if harvest_t > 0.0:
		return
	harvest_t = 4.0
	for b in buildings:
		if b["id"] != "hasat":
			continue
		var cands := []
		for r in res_near(b["pos"], 25.0):
			if r["alive"] and r["pos"].distance_to(b["pos"]) < 25.0:
				cands.append(r)
		if cands.is_empty():
			continue
		var r: Dictionary = cands[randi() % cands.size()]
		_spark(r["node"].position + Vector3(0, 0.6, 0), Color(0.4, 1.0, 0.5))
		_harvest(r, 1, false)

func _teleport(from_b: Dictionary):
	var gates := buildings.filter(func(b): return b["id"] == "isinlanma")
	if gates.size() < 2:
		_msg("İkinci bir Işınlanma Kapısı kur, sonra aralarında ışınlan!")
		return
	var i := gates.find(from_b)
	var to: Dictionary = gates[(i + 1) % gates.size()]
	var p: Vector2 = to["pos"] + Vector2(sin(to["rot"]), cos(to["rot"])) * 3.0
	player.position = Vector3(p.x, ground_y(p.x, p.y), p.y)
	on_boat = false
	player.show_boat(false)
	for a in animals:
		if a.tamed and a.mode == "takip":
			a.position = player.position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	_update_cam(1.0)
	toast("Işınlandın!", Color(0.8, 0.6, 1.0))

func _night_raids():
	var night := is_night()
	if night and not was_night:
		if era >= 1 and not peace and buildings.filter(func(b): return not b.get("npc", false)).size() >= 3:
			_start_raid()
	elif not night and was_night:
		for a in animals:
			if a.raid:
				a.raid = false
				a.state = "gez"
				a.home = a.flat_pos()
	was_night = night

func _start_raid():
	raid_count += 1
	var c := base_center()
	var kinds = [["kompi", "kompi", "kompi", "kompi"], ["raptor", "raptor", "kompi", "kompi"], ["raptor", "raptor", "raptor", "dilo"],
		["kaplan", "raptor", "raptor", "dilo", "dilo"], ["kaplan", "kaplan", "raptor", "raptor", "raptor"],
		["spino", "raptor", "raptor", "kaplan"], ["trex", "kaplan", "kaplan", "raptor", "raptor"]][mini(era, 6)]
	for tries in 30:
		var a := randf() * TAU
		var p := c + Vector2(cos(a), sin(a)) * 45.0
		if terrain.height(p.x, p.y) < 1.0 or in_shield(p):
			continue
		for k in kinds:
			var an = _add_animal(k, p + Vector2(randf_range(-4, 4), randf_range(-4, 4)), 5 + era * 5 + randi() % 6)
			an.raid = true
			an.state = "baskin"
			an.target_pos = c
		toast("GECE BASKINI! Bir yaratık sürüsü üssüne geliyor!", Color(1, 0.4, 0.3))
		hud.show_banner("BASKIN!")
		return

# ---------------------------------------------------------------- otomatik hafifletme
func _auto_lighten():
	if lighten_level >= 3 or play_time < 8.0:
		return
	if Engine.get_frames_per_second() < 20:
		fps_low_t += 1
	else:
		fps_low_t = 0
	if fps_low_t < 3:
		return
	fps_low_t = 0
	lighten_level += 1
	match lighten_level:
		1:
			world.lighten(1)
		2:
			world.lighten(2)
		3:
			for r in resources:
				_scale_vis(r["node"], 0.6)
			sun.shadow_enabled = false
	toast("Telefon zorlanıyor: görüntü otomatik hafifletildi (%d/3)" % lighten_level, Color(0.8, 0.8, 0.8))

func _scale_vis(n: Node, k: float):
	if n is GeometryInstance3D and (n as GeometryInstance3D).visibility_range_end > 0.0:
		(n as GeometryInstance3D).visibility_range_end *= k
	for c in n.get_children():
		_scale_vis(c, k)

# ---------------------------------------------------------------- yeniden doğma ve keşif
func _respawn_resources(delta):
	var p := player_flat()
	for r in resources:
		if r["alive"]:
			continue
		r["timer"] -= delta
		if r["timer"] <= 0.0 and r["pos"].distance_to(p) > 8.0:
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
		if a.flat_pos().distance_to(a.home) > 70.0 and a.state != "saldir":
			a.state = "gez"
			a.target_pos = a.home
	for gi in spawn_groups.size():
		if counts.get(gi, 0) < spawn_groups[gi]["n"]:
			_spawn(gi)

func _discover():
	var p := player_flat()
	for a in animals:
		if not seen.has(a.kind) and a.flat_pos().distance_to(p) < 25.0:
			seen[a.kind] = true
			toast("Yeni tür keşfettin: " + a.info["name"] + " (Dostlar > Ansiklopedi)", Color(0.6, 0.9, 1.0))

# ---------------------------------------------------------------- kamera ve ışık
func _update_cam(delta):
	var off := CAM_OFF * cam_zoom
	if riding != null:
		off *= 1.0 + float(riding.info["size"]) * 0.15
	if player_flying():
		off *= 1.5
	var want := player.position + off
	cam.position = cam.position.lerp(want, minf(delta * 6.0, 1.0))
	cam.look_at(cam.position - off + Vector3(0, 1.0, 0), Vector3.UP)

func _update_env(delta := 0.0):
	var a := day_t * TAU
	var e := sin(a)
	var dayk := clampf(e * 3.0 + 0.3, 0.0, 1.0)
	var night := 1.0 - dayk
	if e > -0.05:
		sun.rotation = Vector3(-maxf(a, 0.15) if a < PI * 0.5 else -minf(a, PI - 0.15), 0.5, 0)
		sun.light_color = Color(1.0, 0.8, 0.6).lerp(Color(1, 0.97, 0.9), clampf(e * 2.0, 0.0, 1.0))
		sun.light_energy = lerpf(0.25, 1.0, dayk)
	else:
		sun.rotation = Vector3(-(a - PI) if a - PI > 0.3 and a - PI < PI - 0.3 else -1.0, -0.4, 0)
		sun.light_color = Color(0.65, 0.75, 1.0)
		sun.light_energy = 0.6
	var top := Color(0.03, 0.04, 0.12).lerp(Color(0.22, 0.45, 0.85), dayk)
	var hor := Color(0.08, 0.1, 0.2).lerp(Color(0.68, 0.8, 0.95), dayk)
	if absf(e) < 0.28:
		hor = hor.lerp(Color(1.0, 0.5, 0.25), (0.28 - absf(e)) * 2.8)
	sky_mat.set_shader_parameter("top_col", top)
	sky_mat.set_shader_parameter("hor_col", hor)
	sky_mat.set_shader_parameter("ground_col", top.darkened(0.4))
	sky_mat.set_shader_parameter("night", night)
	env.ambient_light_color = Color(0.42, 0.5, 0.8).lerp(Color(0.44, 0.51, 0.65), dayk)
	env.ambient_light_energy = lerpf(1.05, 0.6, dayk)
	if cam:
		env.fog_density = 0.0022 / maxf(1.0, cam.position.y / 25.0)
	env.fog_light_color = hor
	if world and cam:
		world.update(delta, cam.position, dayk, night, top, hor)

# ---------------------------------------------------------------- hedef yazıları
func goal_text() -> String:
	var goal_id: String = D.ERAS[era]["goal"]
	if goal_id == "":
		var tk := tamed_kinds.size()
		var total := 0
		for k in D.ANIMALS:
			if D.ANIMALS[k].has("tame"):
				total += 1
		return "[center][b]Sonsuz Macera:[/b] Evcilleştirilen türler [color=#9f9]%d/%d[/color] · Alfa avla · Üssünü büyüt · Işınlanma ağı kur[/center]" % [tk, total]
	var r := D.recipe(goal_id)
	var t := "[center][b]Çağ Hedefi:[/b] [color=#ffd060]%s[/color] kur   " % D.recipe_name(r)
	for k in r["needs"]:
		var have: int = inv.get(k, 0)
		var need: int = r["needs"][k]
		t += "[color=%s]%s %d/%d[/color]  " % ["#9f9" if have >= need else "#ddd", D.item_name(k), mini(have, need), need]
	return t + "[/center]"

func tip_text() -> String:
	if tool < 1:
		return "İpucu: Çakıl (taş), kuru dal ve sarı uzun otları (lif) topla → Üret menüsünden Taş Balta yap. Çilek çalısı ve palmiye de lif verir."
	if cloth < 1:
		return "İpucu: 8 lif topla (sarı uzun otlar, çilek çalısı) ve Yaprak Giysi yap. Çıplakken geceleri üşürsün!"
	if not has_building("ates"):
		return "İpucu: Kamp Ateşi kur. Çakmaktaşı kayalık yerlerde. Ateş ısıtır ve eti pişirir."
	if not weapons.has("sopa") and era == 0:
		return "İpucu: Sopa yap: yaratıkları bayıltıp evcilleştirmenin ilk adımı. Dodo'yu ise elden Otçul Yemi ile besleyebilirsin."
	if pets().is_empty():
		return "İpucu: Bir yaratığı bayılt (mor bar dolunca), sonra yanına gidip sevdiği yemle besle. Yem tarifleri Kamp Ateşi'nde."
	match era:
		0:
			if inv.get("kil", 0) < 8:
				return "İpucu: Kil, adanın ortasındaki Berrak Göl'ün kıyısında. Göl ve nehir suyu içilebilir."
			return "İpucu: Ergitme Ocağı için taş, kil ve odun biriktir. Tüccarlarla takas da yapabilirsin."
		1:
			if tool < 2:
				return "İpucu: Bakır ve kalay doğudaki Sık Orman'da. Ocağın yanında Tunç Külçe dök, sonra Tunç Kazma yap."
			return "İpucu: Tunç Kazma ile kuzeydeki Karlı Sıradağlar'da demir ve kömür kazabilirsin. Kaplanlara dikkat!"
		2:
			return "İpucu: Ocakta demir, cam ve altın yap. Altın dağların yükseklerinde: Demir Kazma gerekir."
		3:
			if tool < 4:
				return "İpucu: Fabrikada çelik yap, Demirhanede Çelik Matkap dök. Petrol güneybatıdaki Kavruk Çöl'de."
			return "İpucu: Makineli Taret üssünü gece baskınlarına karşı korur."
		4:
			return "İpucu: Kuvars doğudaki Kristal Vadisi'nde. Titanyum batıdaki Kızıl Kanyon'da (Elektrikli Matkap)."
		5:
			return "İpucu: Uranyum kuzeydoğudaki Ateş Dağı'nda (Lazer Kesici). T-Rex'lere dikkat!"
		6:
			return "İpucu: Alfa yaratıkları av: dişleri en güçlü teknolojilerin anahtarı. Jet Paketi ile adalara uç!"
	return ""
