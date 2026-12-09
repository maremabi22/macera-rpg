extends Node
var g
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://donma.txt"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _w(0.8)
	g.name_edit.text = "D"
	g._select_class("suikastci")
	g._start_new()
	await _w(0.4)
	g.hero.level = 6
	g.set_path("okcu")
	g._travel("magara")
	await _w(1.5)
	g.hero.mana = 99
	g.use_skill(1)
	await _w(0.3)
	print("donma taklidi...")
	OS.delay_msec(6000)   # ana iş parçacığını kilitle
	await _w(0.3)
	print("dosya var mı: ", FileAccess.file_exists("user://donma.txt"))
	print(KaraKutu.last_report())
	g.queue_free()
	await _w(0.3)
	var g2 = load("res://main.tscn").instantiate()
	add_child(g2)
	await _w(1.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/donma_menu.png")
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
