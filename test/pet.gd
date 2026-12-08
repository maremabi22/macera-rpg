extends Node
# Otomatik test: evcil hayvan alma, saldırı, eşya toplama, iyileştirme, ateş topu.
var g
func _ready():
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(1.0).timeout
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(0.5).timeout
	g.hero.level = 12
	g.hero.gold = 9999
	g.hero.position = g.merchants[0]
	g.open_shop()
	g.shop_ui._show_tab("pet")
	await get_tree().create_timer(0.4).timeout
	_shot("pet_dukkan")
	for k in Pet.LIST:
		g.shop_ui._buy_pet(k)
	g.shop_ui.refresh()
	await get_tree().create_timer(0.3).timeout
	_shot("pet_dukkan2")
	g.close_shop()
	g.hero.position = Vector3(8, 0, -22)
	g.cam.position = g.hero.position + g.CAM_OFF
	for k in Pet.LIST:
		g.set_pet(k)
		g.pet_node.position = g.hero.position + Vector3(-1.3, 0, 1)
		# yakına 2 yaratık, saldırgan
		var n := 0
		for m in g.monsters:
			if m.is_alive() and n < 2:
				m.position = g.hero.position + Vector3(-2 + n * 4.0, 0, -4)
				m.home = m.position
				m.state = "chase"
				m.atk = 0.0
				m.max_hp = 3000.0
				m.hp = 3000.0
				n += 1
		if k == "baykus":
			for i in 2:
				g._spawn_loot(g.hero.position + Vector3(5 - i * 9, 0, 3), Items.make("kask", 5, 2))
		if k == "peri":
			g.hero.hp = g.hero.max_hp() * 0.4
		var bag0: int = g.hero.bag.size()
		var hp0: float = g.hero.hp
		await get_tree().create_timer(2.5).timeout
		_shot("pet_" + k)
		await get_tree().create_timer(2.5).timeout
		var hps := []
		for m in g.monsters:
			if m.is_alive() and m.hp < m.max_hp:
				hps.append(int(m.max_hp - m.hp))
		print(k, " dmg_dealt=", hps, " bag ", bag0, "->", g.hero.bag.size(), " hp ", int(hp0), "->", int(g.hero.hp), " loots=", g.loots.size())
	print("pets=", g.hero.pets, " pet=", g.hero.pet, " gold=", g.hero.gold)
	get_tree().quit()
func _shot(n):
	var img = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://test/%s.png" % n))
	print("SHOT ", n)
