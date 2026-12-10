extends "res://main.gd"
# Arayüzsüz önizleme: dünyayı kurar ve birkaç açıdan ekran görüntüsü alır.

var shots := []

func _ready():
	quality = 2
	_make_env()
	terrain = Terrain.new()
	terrain.build_cache()
	start_pos = _find_start()
	world = World.new()
	add_child(world)
	world.setup(self, quality)
	player = Player.new()
	add_child(player)
	player.position = Vector3(start_pos.x, ground_y(start_pos.x, start_pos.y), start_pos.y)
	cam = Camera3D.new()
	cam.fov = 50
	cam.far = 900
	add_child(cam)
	_place_resources()
	_make_npcs()
	_make_spawn_groups()
	for a in animals:
		a.set_process(false)
	is_loaded = true
	paused_world = true
	_run()

func _process(delta):
	if not is_loaded:
		return
	_update_env(delta)

func _shot(name: String, pos: Vector3, look: Vector3, t: float):
	day_t = t
	cam.position = pos
	cam.look_at(look, Vector3.UP)
	player.position = Vector3(look.x, ground_y(look.x, look.z), look.z)
	for i in 12:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://test/" + name + ".png")
	print("kaydedildi ", name)

func _place_animal(kind: String, p: Vector2, rot: float):
	var a = _add_animal(kind, p, 10)
	a.set_process(false)
	a.rotation.y = rot
	a.position.y = ground_y(p.x, p.y)

func _run():
	await get_tree().process_frame
	var s := start_pos
	_place_animal("trike", s + Vector2(-6, -10), 0.8)
	_place_animal("dodo", s + Vector2(3, -4), 2.0)
	_place_animal("dodo", s + Vector2(4.5, -3), 1.0)
	_place_animal("parasaur", s + Vector2(-12, -20), 0.3)
	_place_animal("bronto", s + Vector2(10, -30), -0.6)
	await _shot("p1_kumsal", Vector3(s.x + 10, ground_y(s.x, s.y) + 7, s.y + 14), Vector3(s.x - 2, ground_y(s.x, s.y) + 1, s.y - 10), 0.12)
	await _shot("p2_hava", Vector3(0, 330, 330), Vector3(0, 0, 0), 0.2)
	await _shot("p3_volkan", Vector3(40, 55, -10), Vector3(92, 15, -78), 0.18)
	var f := terrain.FOREST
	_place_animal("raptor", f + Vector2(-30, 0), 1.2)
	_place_animal("stego", f + Vector2(-35, 6), 2.0)
	await _shot("p4_orman", Vector3(f.x - 52, 20, f.y + 14), Vector3(f.x - 30, 6, f.y), 0.15)
	await _shot("p5_gunbatimi", Vector3(-30, 35, 165), Vector3(-90, 5, 60), 0.47)
	await _shot("p6_gece_gol", Vector3(25, 22, 75), Vector3(25, 0, 35), 0.72)
	var k: Vector2 = terrain.island("kristal")["c"]
	await _shot("p7_kristal_ada", Vector3(k.x - 40, 30, k.y - 40), Vector3(k.x, 2, k.y), 0.22)
	await _shot("p8_kanyon", Vector3(-55, 40, 40), Vector3(-98, 8, 42), 0.3)
	get_tree().quit()
