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
	await _shot("hava_koy")
	await _wide("agac_cayir", Vector3(30, 0, 50))
	for z in ["orman", "magara"]:
		g.hero.level = 20
		g._travel(z)
		await _wait(4.0)
		await _shot("hava_" + z)
		if z == "orman":
			await _wide("agac_orman", Vector3(-60, 0, 30))
	get_tree().quit()

func _wide(n: String, p: Vector3) -> void:
	g.hero.position = p
	g.cam.position = p + g.CAM_OFF
	await _wait(1.5)
	g.playing = false
	g.cam.position = p + Vector3(0, 5 + g.gh(p), 26)
	g.cam.look_at(p + Vector3(0, 1 + g.gh(p), 0))
	await _wait(0.5)
	await _shot(n)
	g.playing = true

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
