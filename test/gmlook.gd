extends Node
var g
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gm.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.8)
	g.name_edit.text = "Ozel"
	g._select_class("buyucu")
	g._start_new()
	await _wait(0.5)
	Online.user_id = "x"
	Online.refresh_token = "y"
	Online.username = "gamemaster1"
	Online.changed.emit()
	await _wait(1.0)
	g.update_gm()
	print("açık: gm=", g.hero.gm, " cls=", g.hero.cls)
	g.open_gm()
	await _wait(0.3)
	g.gm_ui.look_btn.pressed.emit()
	await _wait(0.5)
	await _shot("gmlook_panel")
	print("kapalı: gm=", g.hero.gm, " cls=", g.hero.cls, " panel=", g.gm_ui.visible)
	g.close_gm()
	await _wait(0.5)
	print("gm butonu görünür: ", g.gm_btn.visible)
	await _shot("gmlook_oyun")
	get_tree().quit()

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
