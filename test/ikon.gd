extends Node
var g
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _w(0.8)
	g.name_edit.text = "K"
	g._select_class("suikastci")
	g._start_new()
	await _w(0.4)
	g.hero.level = 30
	g.set_path("okcu")
	var sl := ["silah", "kask", "zirh", "eldiven", "ayakkabi", "kolye", "yuzuk"]
	for r in 5:
		for j in 3:
			var it: Dictionary = Items.make(sl[(r * 3 + j) % sl.size()], 20, r)
			if j == 1:
				Items.set_plus(it, r * 2)
			g.hero.bag.append(it)
	g.open_bag()
	await _w(2.5)
	await _shot("ikon_koy")
	g.close_bag()
	g._travel("magara")
	await _w(2.0)
	g.open_bag()
	await _w(2.5)
	await _shot("ikon_magara")
	print("sınıf: ", Items.weapon_cls, " önbellek: ", ItemIcons.inst.cache.size())
	g.close_bag()
	g._travel("cayir")
	await _w(2.0)
	g.open_bag()
	await _w(2.5)
	await _shot("ikon_donus")
	print("sınıf: ", Items.weapon_cls)
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
func _shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
