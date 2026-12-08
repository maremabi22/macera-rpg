extends Node
# Ayarlar, kamera, görev oku ve dükkân kaydırma testi.
var g
func _ready():
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(0.8).timeout
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(0.5).timeout
	g.hero.hp = 99999.0
	# 1) hikaye görevi: tüccarla konuş
	g._accept_story()
	await get_tree().create_timer(0.5).timeout
	print("hedef talk: ", g.quest_targets())
	_shot("ok_tuccar")
	# 2) sümük öldür + av görevi + uzaktaki hedef
	g.qs["story"] = 1
	g.qs["active"] = true
	g.qs["prog"] = 0
	g.qs["rep"] = {"title": "Av", "type": "kill", "target": "kaplumbaga", "count": 5, "goal": "Kaplumbağa öldür", "reward": {}}
	await get_tree().create_timer(0.4).timeout
	print("hedef sümük+av: ", g.quest_targets())
	_shot("ok_sumuk")
	# 3) ormandayken çayırdaki görev: kapıyı göstermeli
	g._load_zone("orman")
	g.hero.position = Vector3(-100, 0, 3)
	g.cam.position = g.hero.position + g.CAM_OFF
	await get_tree().create_timer(0.5).timeout
	print("ormanda hedef: ", g.quest_targets(), " kapı: ", g.gates[0]["pos"])
	_shot("ok_kapi")
	g._load_zone("cayir")
	g.hero.position = Vector3(0, 0, 6)
	# 4) ayarlar
	g.open_sound()
	await get_tree().create_timer(0.4).timeout
	_shot("ayarlar")
	g.sound_ui._step("kamera", 2)
	g.sound_ui._step("aci", 1)
	await get_tree().create_timer(0.3).timeout
	_shot("ayarlar_uzak")
	g.close_sound()
	g.hero.position = Vector3(5, 0, 25)
	await get_tree().create_timer(0.8).timeout
	print("CAM_OFF ", g.CAM_OFF)
	_shot("kamera_uzak")
	g.sound_ui._step("kamera", -4)
	g.sound_ui._step("aci", -2)
	g.sound_ui._step("kalite", 1)
	await get_tree().create_timer(0.5).timeout
	print("kalite=", Ses.quality, " gölge=", g.sun.shadow_enabled, " CAM_OFF ", g.CAM_OFF)
	_shot("kamera_yakin_dusuk")
	g.sound_ui._step("kamera", 2)
	g.sound_ui._step("aci", 1)
	g.sound_ui._step("kalite", 1)
	Ses.save_settings()
	# 5) dükkân kaydırma
	g.hero.position = Vector3(-5.0, 0, -2.5)
	g.hero.gold = 99999
	await get_tree().create_timer(0.3).timeout
	g.open_shop()
	await get_tree().create_timer(0.4).timeout
	var sh = g.shop_ui
	var r: Rect2 = sh.scroll.get_global_rect()
	print("liste yüksekliği=", sh.buy_list.size.y, " pencere=", sh.scroll.size.y)
	var start: Vector2 = r.position + Vector2(r.size.x - 90, r.size.y * 0.7)  # satın al düğmesinin üstünden başla
	var gold0: int = g.hero.gold
	_touch(start, true)
	for i in 12:
		_drag(start + Vector2(0, -(i + 1) * 25), Vector2(0, -25))
		await get_tree().process_frame
	_touch(start + Vector2(0, -300), false)
	await get_tree().create_timer(0.3).timeout
	print("kaydırma=", sh.scroll.scroll_vertical, " altın değişti mi=", g.hero.gold != gold0)
	_shot("dukkan_kaydir")
	get_tree().quit()

func _touch(p: Vector2, down: bool):
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = down
	Input.parse_input_event(e)

func _drag(p: Vector2, rel: Vector2):
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = p
	e.relative = rel
	Input.parse_input_event(e)

func _shot(n):
	var img = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://test/%s.png" % n))
	print("SHOT ", n)
