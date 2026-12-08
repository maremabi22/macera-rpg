extends Node
var g
func _ready():
	Online.logout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.8)
	var cls: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "savasci"
	g._select_class(cls)
	g.name_edit.text = "Deneme"
	g._start_new()
	await _wait(0.5)
	for lv in [1, 10, 30, 58, 59, 71, 72, 99]:
		print("SV ", lv, " gereken EXP ", Hero.xp_for(lv), "  aynı sv canavar %: ", 100.0 * (6.0 + lv * 4.0) / Hero.xp_for(lv))
	print("kamp sayısı ", g.camps.size(), " canavar ", g.monsters.size())
	for m in g.monsters.slice(0, 6):
		print(m.display_name, " sv", m.level, " hp ", m.max_hp)
	g.hero.level = 12
	var slots := ["silah", "kask", "zirh", "eldiven", "ayakkabi", "kolye", "yuzuk"]
	for s in slots:
		g.hero.gear[s] = Items.make(s, 10, 4 if s == "silah" else 2)
	g.hero.bag.clear()
	for r in 5:
		for s in slots:
			if g.hero.bag.size() < Hero.BAG_SIZE:
				g.hero.bag.append(Items.make(s, 5 + r, r))
	g.hero.apply_gear()
	g.open_bag()
	await _wait(4.0)
	await _shot("ikon_canta_" + cls)
	g.close_bag()
	await _wait(0.3)
	g.open_shop()
	await _wait(3.0)
	await _shot("ikon_tuccar_" + cls)
	g.close_shop()
	await _wait(0.3)
	if cls == "savasci":
		var cp = g.camps[2]
		g.hero.position = Vector3(cp["c"].x, 0, cp["c"].y + 9.0)
		g.cam.position = g.hero.position + g.CAM_OFF
		await _wait(3.0)
		await _shot("kamp")
		g.open_map()
		await _wait(0.5)
		await _shot("kamp_harita")
	get_tree().quit()

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
