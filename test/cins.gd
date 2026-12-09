extends Node
var g
func _ready():
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _w(0.8)
	g._select_class("suikastci")
	g._select_gender("erkek")
	await _w(1.0)
	await _shot("cins_menu")
	g._select_gender("kiz")
	await _w(0.8)
	await _shot("cins_menu_kiz")
	g._select_gender("erkek")
	await _w(0.6)
	g.name_edit.text = "Er"
	g._start_new()
	await _w(0.8)
	g.hero.gear["kask"] = Items.make("kask", 1, 2)
	g.hero.apply_gear()
	print("erkek mi: ", g.hero.gender)
	g.playing = false
	g.cam.position = g.hero.position + Vector3(0, 1.8, 3.2)
	g.cam.look_at(g.hero.position + Vector3(0, 1.0, 0))
	await _w(0.5)
	await _shot("cins_oyun")
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
func _shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
