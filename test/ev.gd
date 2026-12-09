extends Node
var g
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _w(0.8)
	g.name_edit.text = "K"
	g._select_class("savasci")
	g._start_new()
	await _w(0.4)
	g.island.st["built"] = ["tarla1", "ev"]
	g.island.st["chests"] = 3
	g.hero.bag.append(Items.make("silah", 10, 3))
	g.hero.bag.append(Items.make("kask", 10, 4))
	g._travel("ada")
	await _w(1.5)
	var hp: Vector3 = g.island.chest_nodes[0].get_parent().position
	print("ev: ", hp)
	# dışarıdan
	g.hero.position = hp + Vector3(3, 0, 10.5)
	await _w(3.5)
	await _shot("ev_dis")
	# kapıdan içeri yürü
	for i in 60:
		g.hero.position = g.resolve(g.hero.position + Vector3(0, 0, -0.1), 0.45)
		await get_tree().process_frame
	print("içeride z: ", g.hero.position.z - hp.z)
	await _w(0.5)
	await _shot("ev_ic")
	g.hero.position = g.resolve(hp + Vector3(-0.6, 0, -1.8), 0.45)
	await _w(0.3)
	print("düğme: ", g.act_btn.visible, " ", g.act_btn.text)
	g.open_stash()
	await _w(0.3)
	g.stash_ui._to_stash(g.stash_ui.bag_slots[0])
	g.stash_ui._to_stash(g.stash_ui.bag_slots[0])
	await _w(0.3)
	print("sandık: ", g.island.st["stash"].size(), " çanta: ", g.hero.bag.size())
	await _shot("ev_sandik")
	g.close_stash()
	# duvardan geçilmiyor mu?
	var p0: Vector3 = g.hero.position
	for i in 80:
		g.hero.position = g.resolve(g.hero.position + Vector3(0.15, 0, 0), 0.45)
	print("sağa yürüdü, x farkı: ", g.hero.position.x - hp.x)
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
func _shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
