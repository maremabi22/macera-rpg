extends Node
# Otomatik test: mağara girişi, zindan, boss savaşı ve harita.
var g
func _ready():
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(1.2).timeout
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(0.6).timeout
	g.hero.level = 8
	g.hero.hp = g.hero.max_hp()
	# mağara girişinin önüne git
	var gp: Vector3 = g.gates[1]["pos"]
	g.hero.position = gp - gp.normalized() * 6.0
	g.hero.facing = atan2(gp.x, gp.z)
	g.cam.position = g.hero.position + g.CAM_OFF
	await get_tree().create_timer(0.6).timeout
	_shot("magara_giris")
	g.hero.position = gp - gp.normalized() * 0.5
	await get_tree().create_timer(2.0).timeout
	_shot("zindan")
	print("ZONE ", g.zone, " monsters ", g.monsters.size(), " boss ", g.boss)
	# ilk yaratık odası
	g.hero.position = Vector3(0, 0, -27)
	g.cam.position = g.hero.position + g.CAM_OFF
	await get_tree().create_timer(1.2).timeout
	_shot("zindan_oda")
	# boss odası
	g.hero.level = 20
	g.hero.hp = g.hero.max_hp()
	g.hero.position = Vector3(18, 0, -94)
	g.cam.position = g.hero.position + g.CAM_OFF
	await get_tree().create_timer(1.4).timeout
	g.hero.hp = g.hero.max_hp()
	_shot("boss")
	var shot_t = false
	for i in 24:
		await get_tree().create_timer(0.4).timeout
		g.hero.hp = g.hero.max_hp()
		print("boss d=", g.boss.position.distance_to(g.hero.position), " st=", g.boss.state, " tel=", g.telegraphs.size(), " jump=", g.boss.jump_t)
		if g.telegraphs.size() > 0 and not shot_t:
			shot_t = true
			await get_tree().create_timer(0.3).timeout
			_shot("boss_saldiri")
	var b = g.boss
	b.take_damage(b.max_hp * 0.55, g.hero.position)
	await get_tree().create_timer(1.6).timeout
	g.hero.hp = g.hero.max_hp()
	_shot("boss_yari")
	g.open_map()
	await get_tree().create_timer(0.4).timeout
	_shot("zindan_harita")
	g.close_map()
	if b.take_damage(b.max_hp * 2.0, g.hero.position):
		g._monster_killed(b)
	await get_tree().create_timer(1.0).timeout
	_shot("boss_yenildi")
	# örümcek yuvası
	g._load_zone("yuva")
	g.hero.position = Vector3(18, 0, -94)
	g.cam.position = g.hero.position + g.CAM_OFF
	for i in 24:
		await get_tree().create_timer(0.4).timeout
		g.hero.hp = g.hero.max_hp()
		if g.telegraphs.size() > 0:
			await get_tree().create_timer(0.4).timeout
			break
	_shot("kralice")
	get_tree().quit()
func _shot(n):
	var img = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://test/%s.png" % n))
	print("SHOT ", n)
