extends Node
var g
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _w(0.8)
	g.name_edit.text = "K"
	g._select_class("savasci")
	g._start_new()
	await _w(0.4)
	g.hero.level = 26
	g._travel("dag")
	await _w(2.5)
	print("canavar: ", g.monsters.size(), " kamp: ", g.camps.size(), " kapı: ", g.gates.size())
	g.hero.position = g.resolve(Vector3(2, 0, 6), 0.45)
	g.hero.facing = PI
	await _w(3.5)
	await _shot("dag_kamp")
	# donmuş göl tarafı
	g.playing = true
	var lake := Vector2(sin(PI * 1.45), cos(PI * 1.45)) * 34.0
	g.hero.facing = PI * 1.45
	g.hero.position = g.resolve(Vector3(lake.x, 0, lake.y), 0.45)
	await _w(1.5)
	await _shot("dag_gol")
	g._travel("buzmagara")
	await _w(2.5)
	print("zindan canavar: ", g.monsters.size(), " boss: ", g.boss != null)
	# yaratık vitrini (zindan odasında, karışık zemin yok)
	g.playing = false
	for m in g.monsters:
		if not m.is_boss:
			m.visible = false
	var base: Vector3 = g.zone_spawn() + Vector3(0, 0, -2)
	var kinds := ["buzkurt", "trol", "buzruh", "yeti"]
	var ms: Array = []
	for i in kinds.size():
		var m := Monster.new()
		m.setup(kinds[i], 25, false)
		m.position = base + Vector3((i - 1.5) * 2.6, 0, 0)
		m.home = m.position
		g.world.add_child(m)
		ms.append(m)
	g.cam.position = base + Vector3(0, 2.6, 7.5)
	g.cam.look_at(base + Vector3(0, 1.1, 0))
	await _w(0.8)
	await _shot("dag_yaratik")
	for m in ms:
		m.queue_free()
	g.playing = true
	if g.boss != null:
		g.hero.position = g.resolve(g.boss.position + Vector3(0, 0, 7), 0.45)
		await _w(1.5)
		await _shot("dag_boss")
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
func _shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
