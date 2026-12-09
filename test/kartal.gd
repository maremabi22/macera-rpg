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
	g.hero.level = 60
	g.set_path("okcu")
	g.hero.gear["silah"] = Items.make("silah", 60, 4)
	print("ad: ", g.hero.gear["silah"]["name"])
	g.hero.apply_gear()
	g.playing = false
	g.hero.facing = 0.0
	# vitrin: yay tek başına, iki açıdan
	var b := Bow.build(4, 60)
	g.world.add_child(b)
	b.position = g.hero.position + Vector3(3.0, 1.6, 0)
	b.rotation = Vector3(0, PI / 2 + 0.5, 0)
	b.scale = Vector3.ONE * 1.4
	g.cam.position = b.position + Vector3(0, 0.1, 2.6)
	g.cam.look_at(b.position)
	await _w(0.5)
	await _shot("kartal_0")
	b.rotation = Vector3(0, PI / 2 - 0.4, 0)
	g.cam.position = b.position + Vector3(-1.2, 0.2, 2.2)
	g.cam.look_at(b.position)
	await _w(0.3)
	await _shot("kartal_1")
	b.queue_free()
	g.cam.position = g.hero.position + Vector3(-1.0, 1.5, 2.6)
	g.cam.look_at(g.hero.position + Vector3(-0.2, 0.9, 0))
	await _w(0.4)
	await _shot("kartal_2")
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
func _shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
