extends Node
# Otomatik test: tüccar, dükkân (al/sat), altın, iksirler, parşömen.
var g
func _ready():
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(1.0).timeout
	g._select_class("savasci")
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(0.6).timeout
	_shot("koy_tuccar")
	print("merchants ", g.merchants)
	g.hero.level = 6
	g.hero.gold = 500
	for i in 6:
		g.hero.bag.append(Items.make(Items.SLOTS.pick_random(), 5, [0, 0, 1, 0, 2, 3][i]))
	g.hero.position = g.merchants[0]
	g.cam.position = g.hero.position + g.CAM_OFF
	await get_tree().create_timer(0.6).timeout
	print("shop_btn ", g.shop_btn.visible)
	_shot("tuccar_yakin")
	g.open_shop()
	await get_tree().create_timer(0.4).timeout
	_shot("dukkan_al")
	g.shop_ui._buy_potion("can")
	g.shop_ui._buy_item(0)
	await get_tree().create_timer(0.3).timeout
	print("after buy gold=", g.hero.gold, " pots=", g.hero.potions, " bag=", g.hero.bag.size())
	g.shop_ui._show_tab("sell")
	g.shop_ui.sel = 4
	g.shop_ui.refresh()
	await get_tree().create_timer(0.4).timeout
	_shot("dukkan_sat")
	g.shop_ui._sell_common()
	print("after sell gold=", g.hero.gold, " bag=", g.hero.bag.size())
	g.close_shop()
	# yaratık öldür: altın
	var m = g.monsters[0]
	m.position = g.hero.position + Vector3(0, 0, -3)
	g.hero.hp = 40
	await get_tree().create_timer(0.2).timeout
	if m.take_damage(99999, g.hero.position):
		g._monster_killed(m)
	g.use_potion(0)
	await get_tree().create_timer(0.3).timeout
	_shot("altin_iksir")
	print("after kill gold=", g.hero.gold, " hp=", g.hero.hp, " pots=", g.hero.potions)
	g.open_map()
	await get_tree().create_timer(0.3).timeout
	_shot("harita_tuccar")
	g.close_map()
	# ormana git, parşömenle dön
	g._load_zone("orman")
	g.hero.position = Vector3(-60, 0, 10)
	g.hero.potions["parsomen"] = 1
	g.use_potion(2)
	await get_tree().create_timer(1.5).timeout
	print("after recall zone=", g.zone, " pos=", g.hero.position, " pots=", g.hero.potions)
	g.hero.position = g.merchants[0] + Vector3(0, 0, 0)
	g._load_zone("orman")
	g.hero.position = g.merchants[0]
	g.cam.position = g.hero.position + g.CAM_OFF
	await get_tree().create_timer(0.6).timeout
	_shot("orman_tuccar")
	get_tree().quit()
func _shot(n):
	var img = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://test/%s.png" % n))
	print("SHOT ", n)
