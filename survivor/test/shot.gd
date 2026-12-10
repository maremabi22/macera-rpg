extends Node
# Otomatik test: oyunu başlatır, toplar, üretir, çağ atlar, evcilleştirir, roketi fırlatır, ekran görüntüsü alır.
# Çalıştırma: godot --path . res://test/shot.tscn
var g

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ada_kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.5)
	await _shot("01_menu")
	g.start_game(true)
	await _wait(2.0)
	await _shot("02_baslangic")
	# yakındaki kaynaklardan topla
	var got := 0
	for r in g.resources:
		if r["kind"] in ["cakil", "dal", "ot"] and r["pos"].distance_to(g.player_flat()) < 40.0 and got < 9:
			g.player.position = Vector3(r["pos"].x + 1.0, 0, r["pos"].y)
			await _wait(0.1)
			g._find_target()
			while r["alive"]:
				g._act()
				await _wait(0.05)
			got += 1
	print("çanta: ", g.inv)
	g.inv["tas"] = 10; g.inv["dal"] = 10; g.inv["lif"] = 20; g.inv["cakmak"] = 2
	g.craft(g.D.recipe("tas_balta"))
	g.craft(g.D.recipe("yaprak_giysi"))
	g.craft(g.D.recipe("ates"))
	print("alet ", g.tool, " giysi ", g.cloth, " binalar ", g.buildings.size())
	g.hud.toggle_craft()
	await _wait(0.4)
	await _shot("03_uretim")
	g.hud.toggle_craft()
	# gece
	g.day_t = 0.62
	await _wait(1.0)
	await _shot("04_gece_ates")
	g.day_t = 0.2
	# sal ile denize
	g.inv["odun"] = 30; g.inv["kil"] = 20; g.inv["tas"] = 40
	g.craft(g.D.recipe("sal"))
	g.craft(g.D.recipe("kulube"))
	var b = g.terrain.island("bakir")
	g.player.position = Vector3(b["c"].x, 0, b["c"].y + 40)
	g.hud.joy_vec = Vector2(0, -1)
	await _wait(1.5)
	g.hud.joy_vec = Vector2.ZERO
	print("teknede: ", g.on_boat, " konum ", g.player.position)
	await _shot("05_sal")
	g.player.position = Vector3(b["c"].x, 0, b["c"].y + 5)
	g.on_boat = false
	g.player.show_boat(false)
	await _wait(1.0)
	await _shot("06_bakir_adasi")
	# çağları hızlıca geç
	g.player.position = Vector3(g.start_pos.x + 6, 0, g.start_pos.y - 8)
	await _wait(0.5)
	for k in g.D.ITEMS:
		g.inv[k] = 99
	var order = ["ocak", "tunc_kazma", "deri_giysi", "demirhane", "demir_kazma", "fabrika", "celik_matkap", "motorlu_tekne", "is_tulumu", "jenerator", "elektrikli_matkap", "laboratuvar", "lazer", "uzay_giysisi"]
	var base: Vector3 = g.player.position
	var i := 0
	for id in order:
		var r: Dictionary = g.D.recipe(id)
		if r["kind"] == "build":
			var ang := i * 1.3
			g.player.position = base + Vector3(sin(ang), 0, cos(ang)) * 3.0
			g.player.rotation.y = ang
			i += 1
		g.craft(r)
		await _wait(0.1)
	print("çağ: ", g.era, " alet ", g.tool, " giysi ", g.cloth, " bina ", g.buildings.size())
	g.cam_zoom = 1.8
	await _wait(1.0)
	await _shot("07_us")
	# evcilleştirme
	var yir = null
	for a in g.animals:
		if a.kind == "yirtici":
			yir = a
			break
	g.player.position = yir.position + Vector3(1.5, 0, 0)
	g.cam_zoom = 1.0
	await _wait(0.3)
	g.animal_hit(yir, yir.hp * 0.75, true)
	print("yırtıcı durumu: ", yir.state)
	while not yir.tamed:
		yir.feed()
	g._mount(yir)
	g.hud.joy_vec = Vector2(1, 0)
	await _wait(1.0)
	g.hud.joy_vec = Vector2.ZERO
	await _shot("08_binek")
	g.dismount()
	# dev kertenkele
	for a in g.animals:
		if a.kind == "dev":
			g.player.position = a.position + Vector3(6, 0, 6)
			a.state = "gez"
	g.cam_zoom = 1.5
	await _wait(1.0)
	await _shot("09_volkan")
	# rampa ve roket
	g.cam_zoom = 1.6
	g.player.position = Vector3(g.start_pos.x - 14, 0, g.start_pos.y - 12)
	g.player.rotation.y = PI
	await _wait(0.3)
	g.craft(g.D.recipe("rampa"))
	g.craft(g.D.recipe("roket"))
	print("çağ: ", g.era, " roket: ", g.has_building("roket"))
	await _wait(1.0)
	await _shot("10_roket")
	g._launch()
	await _wait(4.0)
	await _shot("11_firlatma")
	await _wait(6.5)
	await _shot("12_son")
	g.save_game()
	print("kayıt var: ", FileAccess.file_exists("user://ada_kayit.cfg"))
	get_tree().quit()

func _wait(t: float):
	await get_tree().create_timer(t).timeout

func _shot(name: String):
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://test/" + name + ".png")
	print("görüntü: ", name)
