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
	await _w(0.5)
	g.playing = false
	var p: Vector3 = g.hero.position + Vector3(2.5, 1.0, 0)
	g.cam.position = p + Vector3(0, 0.6, 4.0)
	g.cam.look_at(p)
	for id in ["shadow", "knives", "ambush"]:
		Fx.impact(g, p, id, 1.0)
		await _w(0.04)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://test/sfx_%s.png" % id)
		await _w(0.8)
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
