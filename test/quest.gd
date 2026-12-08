extends Node
# Otomatik test: muhtar, görev kabul, ilerleme, tamamlama, avcı ve hikayenin sonu.
var g
func _kill(kind: String, elite := false):
	for m in g.monsters:
		if m.is_alive() and m.kind == kind and (not elite or m.elite):
			if m.take_damage(999999, g.hero.position):
				g._monster_killed(m)
			return true
	# yoksa sahte yaratık
	var m := Monster.new()
	m.setup(kind, g.hero.level, elite)
	g.world.add_child(m)
	m.position = g.hero.position + Vector3(0, 0, -3)
	g.monsters.append(m)
	if m.take_damage(999999, g.hero.position):
		g._monster_killed(m)
func _ready():
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(1.0).timeout
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(0.8).timeout
	_shot("q_koy")
	g.hero.position = Vector3(4.5, 0, -6.0)
	g.cam.position = g.hero.position + g.CAM_OFF
	await get_tree().create_timer(0.4).timeout
	print("near=", g.near_npc(), " talk_btn=", g.talk_btn.visible)
	_shot("q_muhtar_yakin")
	g.open_talk()
	await get_tree().create_timer(0.3).timeout
	_shot("q_konusma")
	g._accept_story()
	g.hero.position = g.merchants[0]
	g.open_shop()
	g.close_shop()
	print("after tuccar story=", g.qs)
	# 2. görev + av görevi
	g.hero.position = Vector3(4.5, 0, -6.0)
	g.open_talk()
	g._accept_story()
	g.open_talk()
	g._accept_hunt()
	for i in 4:
		_kill("sumuk")
	g.hero.position = Vector3(10, 0, -20)
	g.cam.position = g.hero.position + g.CAM_OFF
	await get_tree().create_timer(0.5).timeout
	_shot("q_takip")
	for i in 4:
		_kill("sumuk")
	await get_tree().create_timer(0.4).timeout
	_shot("q_tamamlandi")
	print("after sumuk story=", g.qs["story"], " gold=", g.hero.gold, " lvl=", g.hero.level)
	# zinciri hızla bitir
	g.hero.level = 16
	var guard := 0
	while g.qs["story"] < Quests.STORY.size() and guard < 40:
		guard += 1
		var st: Dictionary = g.story_quest()
		g.qs["active"] = true
		g.qs["prog"] = 0
		match st["type"]:
			"kill", "collect", "boss":
				var n := 0
				while g.qs["story"] < Quests.STORY.size() and g.story_quest() == st and n < 60:
					n += 1
					if st["target"] == "elite":
						_kill("kurt", true)
					else:
						_kill(st["target"])
			"visit":
				g.quest_event("visit", null, st["target"])
			"talk":
				g.quest_event("talk", null, st["target"])
		print("  done: ", st["title"], " -> story=", g.qs["story"])
		if st["title"] == "Karanlık Orman":
			g._load_zone("orman")
			g.hero.position = Vector3(-104, 0, -3)
			g.cam.position = g.hero.position + g.CAM_OFF
			await get_tree().create_timer(0.6).timeout
			_shot("q_avci")
			g.open_map()
			await get_tree().create_timer(0.3).timeout
			_shot("q_harita")
			g.close_map()
	g._load_zone("cayir")
	g.hero.position = Vector3(4.5, 0, -6.0)
	g.open_talk()
	await get_tree().create_timer(0.3).timeout
	_shot("q_son")
	print("END story=", g.qs, " lvl=", g.hero.level, " gold=", g.hero.gold, " bag=", g.hero.bag.size())
	get_tree().quit()
func _shot(n):
	var img = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://test/%s.png" % n))
	print("SHOT ", n)
