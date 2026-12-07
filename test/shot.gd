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
	await get_tree().create_timer(1.0).timeout
	_shot("koy")
	# en yakın canavara yürü ve saldır
	var m = null
	var bd = 1e9
	for x in g.monsters:
		var d = x.position.length()
		if d < bd: bd = d; m = x
	g.hero.position = m.position + Vector3(0, 0, 2.5)
	g.cam.position = g.hero.position + g.CAM_OFF
	for i in 12:
		g.try_attack()
		await get_tree().create_timer(0.3).timeout
	g.hero.xp = g.hero.xp_need() - 1
	g._monster_killed(g.monsters[1])
	await get_tree().create_timer(0.5).timeout
	_shot("savas")
	g._die()
	await get_tree().create_timer(1.0).timeout
	_shot("olum")
	get_tree().quit()
func _shot(n):
	var img = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://test/%s.png" % n))
	print("SHOT ", n)
