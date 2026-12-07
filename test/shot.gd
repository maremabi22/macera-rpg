extends Node
# Otomatik test: menüyü ve oyunu çalıştırıp ekran görüntüsü alır.
var g
func _ready():
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(1.5).timeout
	g._select_gender("kiz")
	await get_tree().create_timer(0.8).timeout
	_shot("menu")
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(0.5).timeout
	# yere farklı nadirlikte eşyalar koy
	for r in 5:
		g._spawn_loot(Vector3(-3 + r * 1.6, 0, 3.5), Items.make(Items.SLOTS[r], 3, r))
	await get_tree().create_timer(1.0).timeout
	_shot("ganimet")
	# eşyaları topla
	for r in 5:
		g.hero.position = Vector3(-3 + r * 1.6, 0, 3.5)
		await get_tree().create_timer(0.15).timeout
	for i in 6:
		g.hero.bag.append(Items.roll(randi_range(1, 9), i % 2 == 0))
	_shot("topla")
	g.hero.equip(2)
	g.hero.equip(1)
	g.open_bag()
	await get_tree().create_timer(1.0).timeout
	_shot("canta")
	g.bag_ui._on_tap(g.bag_ui.bag_slots[0])
	await get_tree().create_timer(0.5).timeout
	_shot("detay")
	g.bag_ui.detail.hide()
	g.close_bag()
	await get_tree().create_timer(0.8).timeout
	_shot("giyili")
	get_tree().quit()
func _shot(n):
	var img = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://test/%s.png" % n))
	print("SHOT ", n)
