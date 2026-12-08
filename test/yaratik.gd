extends Node
var g
func _ready():
	Online.logout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.8)
	g.name_edit.text = "Deneme"
	g._start_new()
	await _wait(0.5)
	# boş bir yere git, yaratıkları diz
	var cc: Vector2 = g.camps[3]["c"]
	var C := Vector3(cc.x, 0, cc.y)
	for m in g.monsters:
		m.position = Vector3(500, 0, 500)
		m.home = m.position
		m.no_respawn = true
		m.state = "dead"
		m.respawn = 1e9
	var base := C + Vector3(0, 0, 1)
	var rows := [["sumuk", "tavsan", "mantar", "kaplumbaga"], ["kurt", "orumcek", "zmantar"]]
	var made := []
	for r in rows.size():
		for i in rows[r].size():
			var p: Vector3 = base + Vector3((i - (rows[r].size() - 1) / 2.0) * 2.4, 0, -r * 2.6)
			var m: Monster = g._add_dungeon_mob(rows[r][i], 5, p, i % 3 == 2 and r == 1 and false)
			m.rotation.y = 0.0
			m.aggressive = false
			m.home = p
			made.append(m)
	g.hero.position = C + Vector3(0, 0, 14)
	g.hero.rotation.y = PI
	g.CAM_OFF = Vector3(0, 5.0, 8.5)
	g.cam.position = C + Vector3(0, 0, 0) + g.CAM_OFF
	await _wait(2.0)
	g.cam.position = C + g.CAM_OFF
	g.cam.look_at(C + Vector3(0, 0.6, -0.5))
	g.hero.visible = false
	await _shot("yaratik_hepsi")
	# bosslar
	for m in made:
		m.position = Vector3(500, 0, 500)
	var b1: Monster = g._add_dungeon_mob("kral_sumuk", 8, C + Vector3(-3, 0, -2), false)
	var b2: Monster = g._add_dungeon_mob("kralice", 18, C + Vector3(3.5, 0, -2), false)
	for b in [b1, b2]:
		b.rotation.y = 0.0
		b.aggressive = false
		b.home = b.position
	g.boss = null
	g.cam.position = C + Vector3(0, 4.5, 8)
	g.cam.look_at(C + Vector3(0, 2.2, -2))
	await _wait(1.5)
	g.cam.position = C + Vector3(0, 4.5, 8)
	g.cam.look_at(C + Vector3(0, 2.2, -2))
	await _shot("yaratik_boss")
	get_tree().quit()

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
