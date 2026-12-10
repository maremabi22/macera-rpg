extends Node
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://donma.txt"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://donma_eski.txt"))
	var g = load("res://main.tscn").instantiate()
	add_child(g)
	await g.loaded
	g.start_game(true)
	for i in 70: await get_tree().process_frame
	g.toast("test: bilerek donduruluyor")
	g.kk.tick(13)
	OS.delay_msec(5500)   # donma taklidi
	for i in 5: await get_tree().process_frame
	print("RAPOR:\n", KaraKutu.last_report())
	g.hud.show_menu(true)
	for i in 3: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://test/13_donma_raporu.png")
	get_tree().quit()
