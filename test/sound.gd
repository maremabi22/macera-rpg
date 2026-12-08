extends Node
# Ses testi: menü müziği, saldırı/vuruş/ölüm sesleri, seviye, bölge müzikleri, ayarlar.
var g
func _ready():
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(1.0).timeout
	print("menü müziği=", Ses._mus_key, " çalıyor=", Ses._mus.playing, " akış=", Ses._mus.stream)
	g.open_sound()
	await get_tree().create_timer(0.4).timeout
	_shot("ses_menu_ayar")
	g.sound_ui._change("muzik", -0.2)
	g.sound_ui._toggle("efekt")
	print("ayar müzik=", Ses.music_vol, " efekt=", Ses.sfx_vol, " efekt bus sessiz=", AudioServer.is_bus_mute(AudioServer.get_bus_index("Efekt")))
	g.sound_ui._toggle("efekt")
	g.close_sound()
	g._select_class("savasci")
	g._select_gender("erkek")
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(1.0).timeout
	print("çayır müziği=", Ses._mus_key, " ortam=", Ses._amb_key)
	g.hero.level = 10
	var m = g.monsters[0]
	m.position = g.hero.position + Vector3(0, 0, 1.5)
	m.home = m.position
	g.hero.facing = 0.0
	Ses.history.clear()
	for k in 6:
		g.atk_cd = 0.0
		g.try_attack()
		await get_tree().create_timer(0.7).timeout
	g.hero.moving = true
	await get_tree().create_timer(0.8).timeout
	g.hero.moving = false
	g.use_skill(0)
	g.add_xp(g.hero.xp_need())
	g.hero.potions["can"] = 3
	g.hero.hp = 10
	g.use_potion(0)
	g.damage_hero(1.0)
	print("çalınan sesler: ", Ses.history)
	_shot("ses_oyun")
	g._travel("orman")
	await get_tree().create_timer(2.0).timeout
	print("orman müziği=", Ses._mus_key, " ortam=", Ses._amb_key, " ortam çalıyor=", Ses._amb.playing)
	g.hero.level = 16
	g._travel("yuva")
	await get_tree().create_timer(2.0).timeout
	print("zindan müziği=", Ses._mus_key, " ortam=", Ses._amb_key)
	g.hero.position = g.boss.position + Vector3(0, 0, 8)
	await get_tree().create_timer(1.5).timeout
	print("boss yakın müziği=", Ses._mus_key, " son sesler=", Ses.history.slice(-3))
	g.open_sound()
	await get_tree().create_timer(0.4).timeout
	_shot("ses_ayar")
	get_tree().quit()
func _shot(n: String):
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
