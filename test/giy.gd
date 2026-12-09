extends Node
var g
func _ready():
	var cls: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "okcu"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _w(0.8)
	g.name_edit.text = "G"
	g._select_class("suikastci" if cls == "okcu" else cls)
	g._start_new()
	await _w(0.4)
	g.hero.level = 20
	if cls == "okcu":
		g.set_path("okcu")
	g.playing = false
	g.cam.position = g.hero.position + Vector3(0, 1.6, 3.4)
	g.cam.look_at(g.hero.position + Vector3(0, 1.0, 0))
	g.hero.facing = 0.0
	await _w(0.6)
	await _shot("giy_once")
	for s in ["silah", "kask", "zirh", "eldiven", "ayakkabi", "kolye"]:
		g.hero.gear[s] = Items.make(s, 20, 3)
	g.hero.apply_gear()
	await _w(0.6)
	await _shot("giy_sonra")
	g.cam.position = g.hero.position + Vector3(1.2, 1.4, 1.6)
	g.cam.look_at(g.hero.position + Vector3(0, 0.8, 0))
	await _w(0.3)
	await _shot("giy_yakin")
	g.cam.position = g.hero.position + Vector3(0, 1.6, 3.4)
	g.cam.look_at(g.hero.position + Vector3(0, 1.0, 0))
	g.playing = true
	g.open_bag()
	await _w(1.0)
	await _shot("giy_canta")
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
func _shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
