extends Node
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ada_ayarlar.cfg"))
	var g = load("res://main.tscn").instantiate()
	add_child(g)
	await g.loaded
	g.start_game(true)
	print("barış varsayılan: ", g.peace)
	g.hud.open_gm()
	for c in ["/yardim", "/ver lif 50", "/ver Kil 5", "/seviye 10", "/cagir raptor 2 15", "/tp orman", "/nerede", "/hiz 3", "/olumsuz", "/evcil", "/tp bakir", "/fps", "/donma", "/baris"]:
		g.hud.gm.run(c)
	print("lif ", g.inv.get("lif", 0), " kil ", g.inv.get("kil", 0), " seviye ", g.level, " hız ", g.gm_speed, " ölümsüz ", g.god, " barış ", g.peace, " dost ", g.pets().size())
	print("konum ", g.terrain.region_name(g.player.position.x, g.player.position.z))
	g.hud.gm.run("/baris")
	g.hud.gm.run("/tp kumsal")
	for i in 10: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://test/14_gm.png")
	g.hud.gm.close()
	g.cam_zoom = 1.3
	for i in 10: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("res://test/15_lif.png")
	get_tree().quit()
