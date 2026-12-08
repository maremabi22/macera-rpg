extends Node
var g
func _ready():
	Online.logout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.8)
	g.name_edit.text = "Deneme"
	g._start_new()
	await _wait(3.0)
	await _shot("kale_oyun")
	g.playing = false
	g.cam.position = Vector3(30, 38, 52)
	g.cam.look_at(Vector3(0, 0, 0))
	await _wait(0.8)
	await _shot("kale_genel")
	g.cam.position = Vector3(-10, 6, 34)
	g.cam.look_at(Vector3(0, 3, 0))
	await _wait(0.5)
	await _shot("kale_kapi")
	g.playing = true
	g.hero.position = Vector3(sin(0.3), 0, cos(0.3)) * 17.0
	await _wait(1.5)
	await _shot("kale_duvar_onu")
	g.open_map()
	await _wait(0.5)
	await _shot("kale_harita")
	get_tree().quit()

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
