extends Node
var g
func _ready():
	Online.logout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.8)
	g._select_class("suikastci")
	g._start_new()
	await _wait(0.5)
	g.playing = false
	g.world.visible = false
	g.hero.visible = false
	var rots := [Vector3(0, 0, 0), Vector3(90, 0, 0), Vector3(-90, 0, 0), Vector3(0, 0, 90), Vector3(0, 90, 0)]
	for r in 5:
		var h := Hero.new()
		h.setup("erkek", "", "suikastci")
		h.path = "okcu"
		g.add_child(h)
		h.position = Vector3(r * 1.9 - 3.8, 0, 0)
		h.gear["silah"] = Items.make("silah", 30, 2)
		h.apply_gear()
		h.model.rotation.y = 0.9
		h.weapons[0].get_child(0).rotation_degrees = rots[r]
		h.weapons[0].get_child(0).scale = Vector3.ONE * 1.3
	g.cam.fov = 38
	g.cam.position = Vector3(0, 2.2, 8.5)
	g.cam.look_at(Vector3(0, 1.0, 0))
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/yayaci.png")
	get_tree().quit()

func _wait(t):
	await get_tree().create_timer(t).timeout
