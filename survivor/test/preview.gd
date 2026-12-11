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
	var o := s + Vector2(0, -14)
	var oy := ground_y(o.x, o.y)
	# karakter yakın çekim
	player.position = Vector3(o.x, oy, o.y)
	player.rotation.y = 0.5
	cam.position = Vector3(o.x + 1.3, oy + 1.7, o.y + 2.6)
	cam.look_at(Vector3(o.x, oy + 1.15, o.y))
	day_t = 0.15
	for i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://test/v_karakter.png")
	for cl in [2, 5]:
		player.set_cloth(cl)
		for i in 6:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("res://test/v_karakter%d.png" % cl)
	player.set_cloth(0)
	_place_animal("raptor", o + Vector2(-4, -4), 0.9)
	_place_animal("dodo", o + Vector2(1.5, -2), 2.4)
	_place_animal("trike", o + Vector2(5, -10), -0.7)
	_place_animal("kaplan", o + Vector2(-2, -7), 1.6)
	player.position.x += 50
	await _shot("v_yaratik1", Vector3(o.x + 3, oy + 3.5, o.y + 6), Vector3(o.x, oy + 1.0, o.y - 5), 0.14)
	_place_animal("trex", o + Vector2(-14, -22), 0.6)
	_place_animal("bronto", o + Vector2(12, -34), -0.5)
	_place_animal("stego", o + Vector2(-2, -26), 1.4)
	await _shot("v_yaratik2", Vector3(o.x + 6, oy + 7, o.y + 4), Vector3(o.x - 2, oy + 3, o.y - 26), 0.17)
	var f := terrain.FOREST
	await _shot("v_orman", Vector3(f.x - 45, ground_y(f.x - 45, f.y + 12) + 16, f.y + 12), Vector3(f.x - 20, ground_y(f.x - 20, f.y) + 3, f.y), 0.15)
	await _shot("p1_kumsal", Vector3(s.x + 10, ground_y(s.x, s.y) + 7, s.y + 14), Vector3(s.x - 2, ground_y(s.x, s.y) + 1, s.y - 10), 0.12)
	await _shot("p8_kanyon", Vector3(-55, 40, 40), Vector3(-98, 8, 42), 0.3)
	get_tree().quit()
