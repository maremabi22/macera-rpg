extends Node
func _touch(pos: Vector2, pressed: bool):
	var e := InputEventScreenTouch.new()
	e.index = 0; e.position = pos; e.pressed = pressed
	Input.parse_input_event(e)
	await get_tree().process_frame
func _drag(pos: Vector2, rel: Vector2):
	var e := InputEventScreenDrag.new()
	e.index = 0; e.position = pos; e.relative = rel
	Input.parse_input_event(e)
	await get_tree().process_frame
func _ready():
	var g = load("res://main.tscn").instantiate()
	add_child(g)
	await g.loaded
	g.start_game(true)
	g.inv["tas"] = 30; g.inv["dal"] = 30; g.inv["lif"] = 30; g.inv["cakmak"] = 5
	g.hud.toggle_craft()
	for i in 5: await get_tree().process_frame
	var sc: ScrollContainer = g.hud.recipe_list.get_parent()
	var r := sc.get_global_rect()
	print("liste alanı ", r, " başta kaydırma ", sc.scroll_vertical)
	var inv_before: Dictionary = g.inv.duplicate()
	for start_x in [r.position.x + 200.0, r.end.x - 120.0]:  # satır metni ve "Üret" düğmesi üstünden
		var p := Vector2(start_x, r.end.y - 60)
		await _touch(p, true)
		for k in 15:
			p += Vector2(0, -25)
			await _drag(p, Vector2(0, -25))
		await _touch(p, false)
		for i in 3: await get_tree().process_frame
		print("x=%d sürüklemeden sonra kaydırma %d" % [start_x, sc.scroll_vertical])
	print("yanlışlıkla üretim: ", g.inv != inv_before, " alet ", g.tool)
	sc.scroll_vertical = 0
	for i in 3: await get_tree().process_frame
	var btn: Button = null
	for b in g.hud.recipe_list.find_children("*", "Button", true, false):
		if b.text == "Üret" and not b.disabled:
			btn = b
			break
	var c := btn.get_global_rect().get_center()
	await _touch(c, true)
	await _touch(c, false)
	for i in 3: await get_tree().process_frame
	print("dokununca üretildi: alet ", g.tool, " giysi ", g.cloth, " bina ", g.buildings.size())
	get_viewport().get_texture().get_image().save_png("res://test/16_kaydirma.png")
	get_tree().quit()
