extends Node
# Otomatik test: yetenekleri dener ve ekran görüntüsü alır.
var g
func _ready():
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(1.2).timeout
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(0.5).timeout
	_shot("sv1")
	g.hero.level = 10
	g.hero.mana = g.hero.max_mana()
	g.hero.hp = g.hero.max_hp()
	# 6 canavarı etrafa topla
	var near = []
	for m in g.monsters:
		if m.level <= 2 and near.size() < 6: near.append(m)
	var c = near[0].home + Vector3(0, 0, 0)
	g.hero.position = g.resolve(c, 0.45)
	for i in near.size():
		var a = i * TAU / near.size()
		near[i].position = g.hero.position + Vector3(sin(a), 0, cos(a)) * 2.2
		near[i].home = near[i].position
	g.cam.position = g.hero.position + g.CAM_OFF
	await get_tree().create_timer(0.3).timeout
	g.use_skill(0)
	await get_tree().create_timer(0.2).timeout
	_shot("donen")
	await get_tree().create_timer(0.6).timeout
	g.use_skill(2)
	await get_tree().create_timer(0.5).timeout
	_shot("sarsinti")
	await get_tree().create_timer(0.4).timeout
	g.use_skill(1)
	await get_tree().create_timer(0.12).timeout
	_shot("atilma")
	await get_tree().create_timer(1.0).timeout
	_shot("bekleme")
	get_tree().quit()
func _shot(n):
	var img = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://test/%s.png" % n))
	print("SHOT ", n)
