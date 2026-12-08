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
	g.cam.position = Vector3(16, 24, 26)
	g.cam.look_at(Vector3(0, 0, 0))
	await _wait(0.6)
	await _shot("tz_genel")
	for v in [["tz_muhtar", Vector3(4.5, 0, -8.0), -0.5], ["tz_usta", Vector3(7.5, 0, 2.0), -1.9], ["tz_pazar", Vector3(-6.5, 0, 4.5), atan2(6.5, -4.5)], ["tz_tuccar", Vector3(-5.0, 0, -4.5), 0.5]]:
		var p: Vector3 = v[1]
		var f := Vector3(sin(v[2]), 0, cos(v[2]))
		g.cam.position = p + f * 5.0 + Vector3(0, 3.0, 0) + f.cross(Vector3.UP) * 1.5
		g.cam.look_at(p + Vector3(0, 1.0, 0) + f * 0.8)
		await _wait(0.4)
		await _shot(v[0])
	g.playing = true
	g.hero.position = Vector3(-6.5, 0, 4.5) + Vector3(sin(atan2(6.5, -4.5)), 0, cos(atan2(6.5, -4.5))) * 2.0
	g.cam.position = g.hero.position + g.CAM_OFF
	await _wait(1.0)
	await _shot("tz_pazar_btn")
	g.open_market()
	await _wait(1.0)
	await _shot("tz_pazar_ui")
	g.market_ui._show_tab("sell")
	await _wait(0.3)
	await _shot("tz_pazar_sat")
	g.close_market()
	g.open_shop()
	await _wait(1.5)
	await _shot("tz_tuccar_ui")
	get_tree().quit()

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
