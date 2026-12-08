extends Node
# Game Master testi: görünüş, güçler, panel.
var g
func _ready():
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(0.8).timeout
	g.name_edit.text = "Yonetici"
	var cls: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "savasci"
	g._select_class(cls)
	g._start_new()
	await get_tree().create_timer(0.5).timeout
	# sahte GM girişi
	Online.user_id = "x"
	Online.refresh_token = "y"
	Online.username = "gamemaster1"
	Online.changed.emit()
	g.hero.position = Vector3(4, 0, 10)
	Ses.cam_dist = 0
	g.apply_settings()
	g.hero.facing = 0.0
	await get_tree().create_timer(4.5).timeout
	await _shot("gm_" + cls)
	# yakın vitrin görüntüsü
	g.playing = false
	g.cam.position = g.hero.position + Vector3(2.2, 2.6, 4.2)
	g.cam.look_at(g.hero.position + Vector3(0, 1.5, 0))
	g.hero.facing = 0.35
	await get_tree().create_timer(0.8).timeout
	await _shot("gm_yakin")
	g.cam.position = g.hero.position + Vector3(-2.6, 3.0, -4.6)
	g.cam.look_at(g.hero.position + Vector3(0, 1.7, 0))
	await get_tree().create_timer(0.8).timeout
	await _shot("gm_arka")
	g.playing = true
	g.apply_settings()
	g.hero.moving = true
	g.hero.fly = true
	await get_tree().create_timer(1.2).timeout
	await _shot("gm_ucus_" + cls)
	g.hero.moving = false
	if cls != "savasci":
		get_tree().quit()
		return
	# hasar
	var hp0: float = g.hero.hp
	g.damage_hero(50.0)
	print("ölümsüz: ", g.hero.hp == hp0)
	g.gm_summon("kralice")
	await get_tree().create_timer(0.6).timeout
	var b = g.monsters[-1]
	g._hit_monster(b, 1.0)
	print("tek vuruş kraliçe öldü: ", not b.is_alive())
	print("temizlenen: ", g.gm_clear())
	g.gm_level(5)
	print("seviye: ", g.hero.level, " eşya: ", g.gm_items())
	g.open_gm()
	g.gm_ui._toggle("gm_fast")
	g.gm_ui._mob_step(3)
	await get_tree().create_timer(0.4).timeout
	await _shot("gm_panel")
	g.close_gm()
	# GM'den çıkış
	Online.user_id = ""
	Online.changed.emit()
	await get_tree().create_timer(0.5).timeout
	print("çıkınca gm: ", g.hero.gm)
	await _shot("gm_cikis")
	get_tree().quit()

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
