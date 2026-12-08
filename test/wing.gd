extends Node
# Kanat görevi testi: Kanat Ustası, görev adımları, ödeme ve kanat ödülü.
var g
func _ready():
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(1.0).timeout
	g._select_class("destek")
	g._select_gender("kiz")
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(0.5).timeout
	g.hero.level = 9
	g._update_npc_marks()
	print("mark lvl9=", g.wing_mark())
	g.hero.position = Vector3(5.6, 0, 2.6)
	g.hero.facing = PI / 2
	await get_tree().create_timer(0.3).timeout
	g.open_talk()
	await get_tree().create_timer(0.5).timeout
	_shot("w_usta_kilitli")
	g.close_talk()
	g.hero.level = 10
	g._update_npc_marks()
	print("mark lvl10=", g.wing_mark())
	g.open_talk()
	await get_tree().create_timer(0.5).timeout
	_shot("w_usta_teklif")
	g._wing_accept()
	print("active=", g.qs["wactive"], " step=", g.wing_step())
	# yaratık öldürmeyi taklit et
	var kurt = null
	for m in g.monsters:
		kurt = m
		break
	var kills := 0
	while g.qs["wstep"] == 0 and kills < 500:
		kurt.kind = "kurt"
		g._wing_event(kurt)
		kills += 1
	print("yele için öldürülen kurt: ", kills, " step=", g.qs["wstep"])
	kurt.elite = true
	for i in 3:
		g._wing_event(kurt)
	print("step after elites=", g.qs["wstep"], " ", g.wing_step())
	g.hero.gold = 1000
	g.open_talk()
	await get_tree().create_timer(0.4).timeout
	_shot("w_usta_odeme_yok")
	g.close_talk()
	g.hero.gold = 3000
	print("mark pay=", g.wing_mark())
	g.open_talk()
	await get_tree().create_timer(0.3).timeout
	g._wing_pay()
	print("wing=", g.qs["wing"], " hero.wing=", g.hero.wing, " gold=", g.hero.gold, " spd=", g.hero.move_speed())
	await get_tree().create_timer(0.6).timeout
	_shot("w_kanat_alindi")
	g.close_talk()
	g._save()
	# kayıttan geri yükleme
	g._load()
	print("saved wing=", g.saved["quests"].get("wing"))
	# bütün aşamalar oyunda
	for st in [2, 3, 4]:
		g.qs["wing"] = st
		g.hero.set_wing(st)
		g.hero.level = [0, 0, 15, 20, 30][st]
		g.hero.facing = PI + 0.3
		await get_tree().create_timer(0.8).timeout
		_shot("w_oyun_%d" % st)
	g.open_bag()
	await get_tree().create_timer(0.6).timeout
	_shot("w_canta")
	get_tree().quit()
func _shot(n: String):
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
