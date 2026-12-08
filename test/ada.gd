extends Node
# Ada testi: kayıkçı, toplama, inşa, ekim, hasat, satış.
var g
func _ready():
	Online.logout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.8)
	g.name_edit.text = "Ciftci"
	g._start_new()
	await _wait(0.5)
	# köydeki iskele
	g.hero.position = Vector3(g.dock_pos.x, 0, g.dock_pos.y)
	g.cam.position = g.hero.position + g.CAM_OFF
	await _wait(4.5)
	print("yakın npc: ", g.near_npc(), " çizgiler: ", g.quest_lines())
	await _shot("ada_iskele")
	g.open_talk()
	await _wait(0.3)
	await _shot("ada_kayikci")
	g.island._sail("ada")
	await _wait(2.0)
	print("bölge: ", g.zone, " konum: ", g.hero.position)
	await _wait(3.0)
	await _shot("ada_varis")
	# Ustabaşı
	g.hero.position = Vector3(3.6, 0, 29.0)
	await _wait(0.2)
	print("yakın: ", g.near_npc())
	g.open_talk()
	await _wait(0.3)
	await _shot("ada_ustabasi")
	g.island._accept()
	# ağaç kes
	var r = g.island.nearest_resource(Vector3(0, 0, 0), 999.0)
	for rr in g.island.resources:
		if rr["kind"] == "odun":
			r = rr
			break
	g.hero.position = Vector3(r["pos"].x, 0, r["pos"].y + 1.6)
	g.cam.position = g.hero.position + g.CAM_OFF
	for i in 20:
		if int(g.island.st["res"]["odun"]) >= 5:
			break
		var nr = g.island.nearest_resource(g.hero.position, 3.0)
		if nr.is_empty():
			for rr in g.island.resources:
				if rr["kind"] == "odun" and float(rr["regrow"]) <= 0.0:
					g.hero.position = Vector3(rr["pos"].x, 0, rr["pos"].y + 1.6)
					break
		g.try_attack()
		await _wait(0.6)
	print("kaynak: ", g.island.st["res"], " görev: ", g.island.st["q"], " açık: ", g.island.st["unlocked"], " altın: ", g.hero.gold)
	await _shot("ada_odun")
	# tarla 1
	g.hero.position = Vector3(-13, 0, 6.5)
	await _wait(0.3)
	print("eylem: ", g.island.action(g.hero.position))
	g.island.do_action(g.hero.position)
	await _wait(0.3)
	await _shot("ada_insa")
	g.island.build("tarla1")
	await _wait(0.3)
	g.island.do_action(g.hero.position)
	await _wait(0.3)
	await _shot("ada_ekim")
	g.island.plant("tarla1", "patates")
	await _wait(1.0)
	await _shot("ada_buyuyor")
	g.island.st["fields"]["tarla1"]["t"] = Island.now() - 500.0
	await _wait(1.0)
	await _shot("ada_hazir")
	print("eylem: ", g.island.action(g.hero.position))
	g.island.harvest("tarla1")
	print("depo: ", g.island.st["store"], " görev: ", g.island.st["q"])
	g.island.open_market()
	await _wait(0.3)
	await _shot("ada_pazar")
	g.island.sell("patates", 3)
	print("çizgiler: ", g.quest_lines())
	print("satış sonrası altın: ", g.hero.gold, " görev: ", g.island.st["q"], " açık: ", g.island.st["unlocked"])
	g.island.close()
	# her şeyi kur (görüntü için)
	g.hero.gold = 99999
	g.island.st["res"] = {"odun": 999, "tas": 999}
	for id in Island.PLOT_ORDER:
		if not (id in g.island.st["unlocked"]):
			g.island.st["unlocked"].append(id)
	g.island.st["crops"] = Island.CROP_LIST.duplicate()
	for id in Island.PLOT_ORDER:
		if not g.island.built(id):
			g.island.build(id)
	var cs := ["patates", "misir", "kabak", "cilek"]
	var i := 0
	for id in ["tarla1", "tarla2", "tarla3", "tarla4"]:
		g.island.plant(id, cs[i])
		g.island.st["fields"][id]["t"] = Island.now() - (9999.0 if i % 2 == 0 else 200.0)
		i += 1
	await _wait(1.0)
	g.playing = false
	g.cam.position = Vector3(0, 52, 46)
	g.cam.look_at(Vector3(0, 0, 2))
	await _wait(1.0)
	await _shot("ada_hepsi")
	g.cam.position = Vector3(-4, 9, 16)
	g.cam.look_at(Vector3(-10, 0, 4))
	await _wait(0.5)
	await _shot("ada_tarla_yakin")
	g.playing = true
	g._save()
	var cf := ConfigFile.new()
	cf.load("user://kayit.cfg")
	print("kayıtta ada: ", (cf.get_value("k", "island", {}) as Dictionary).keys(), " zone=", cf.get_value("k", "zone"))
	get_tree().quit()

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
