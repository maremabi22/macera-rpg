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
	await _wait(2.0)
	g.playing = false
	for n in g.npcs:
		await _look(n["id"], n["pos"], 0.0)
	await _look("tuccar", g.merchants[0], 0.0)
	# yakın oyuncuya dönme
	g.playing = true
	var mp: Vector3 = g.npcs[0]["pos"]
	g.hero.position = mp + Vector3(3.0, 0, 0)
	g.cam.position = g.hero.position + g.CAM_OFF
	g.set_process(true)
	await _wait(1.5)
	await _shot("npc_donme")
	get_tree().quit()

func _look(id: String, p: Vector3, _r: float) -> void:
	var rot := 0.0
	for nm in g.npc_models:
		if nm.global_position.distance_to(p) < 1.8:
			rot = nm.get_parent().global_rotation.y
	var f := Vector3(sin(rot), 0, cos(rot))
	g.cam.position = p + f * 4.0 + Vector3(0, 2.0, 0)
	g.cam.look_at(p + Vector3(0, 1.3, 0))
	await _wait(0.5)
	await _shot("npc_" + id)

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
