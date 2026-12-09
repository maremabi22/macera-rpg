extends Node
var g
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _w(0.8)
	g.name_edit.text = "Y"
	g._select_class("suikastci")
	g._start_new()
	await _w(0.4)
	g.hero.level = 20
	g.set_path("okcu")
	g.hero.gear["silah"] = Items.make("silah", 20, 2)
	g.hero.apply_gear()
	g.playing = false
	g.hero.facing = 0.0
	var i := 0
	for off in [Vector3(-1.6, 1.0, 1.2), Vector3(-0.2, 1.0, 1.8), Vector3(-1.8, 1.0, -0.6)]:
		g.cam.position = g.hero.position + off
		g.cam.look_at(g.hero.position + Vector3(-0.45, 0.6, 0.1))
		await _w(0.4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://test/yay_%d.png" % i)
		i += 1
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
