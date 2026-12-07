extends Node
# Otomatik test: haritalar, mini harita ve teleport kapısı.
var g
func _ready():
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(1.2).timeout
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(0.6).timeout
	_shot("koy")
	# kapının önüne git
	var gp: Vector3 = g.gates[0]["pos"]
	g.hero.position = gp - gp.normalized() * 6.0
	g.hero.facing = atan2(gp.x, gp.z)
	g.cam.position = g.hero.position + g.CAM_OFF
	await get_tree().create_timer(0.6).timeout
	_shot("kapi")
	g.hero.position = gp - gp.normalized() * 1.0
	await get_tree().create_timer(0.4).timeout
	_shot("onay")
	g._confirm_gate(true)
	await get_tree().create_timer(1.6).timeout
	_shot("orman")
	g.open_map()
	await get_tree().create_timer(0.4).timeout
	_shot("harita")
	g.close_map()
	# yeni yaratıklara yakından bak
	var shown = {}
	var idx = 0
	for m in g.monsters:
		if not shown.has(m.kind):
			shown[m.kind] = true
			m.position = g.hero.position + Vector3(-3 + idx * 3.0, 0, -3)
			m.home = m.position
			m.state = "idle"
			m.aggressive = false
			idx += 1
	await get_tree().create_timer(0.5).timeout
	_shot("yaratik")
	get_tree().quit()
func _shot(n):
	var img = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://test/%s.png" % n))
	print("SHOT ", n)
