extends Node
func _ready():
	var cf := ConfigFile.new()
	cf.set_value("a", "kalite", 0)
	cf.set_value("a", "baris", true)
	cf.save("user://ada_ayarlar.cfg")
	var g = load("res://main.tscn").instantiate()
	add_child(g)
	if not g.is_loaded:
		await g.loaded
	g.start_game(true)
	await get_tree().create_timer(1.0).timeout
	for spot in [g.start_pos, g.terrain.FOREST, Vector2(0, 0)]:
		g.player.position = Vector3(spot.x, g.ground_y(spot.x, spot.y), spot.y)
		for i in 40:
			await get_tree().process_frame
		print("NOKTA ", spot, " çizim: ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " nesne: ", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), " üçgen: ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " vram MB: ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))
	get_tree().quit()
