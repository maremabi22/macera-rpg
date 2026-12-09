extends Node
var g
func _ready():
	Online.logout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.8)
	g._select_class("suikastci")
	g.name_edit.text = "Okcu"
	g._start_new()
	await _wait(0.5)
	g.hero.level = 14
	g.update_bag_btn()
	g.open_skills()
	await _wait(0.4)
	await _shot("ok_sayfa_golge")
	g.skill_ui._set_path("okcu")
	g.skill_ui._add("pierce", true)
	g.skill_ui._add("pierce", true)
	g.skill_ui._add("rain", true)
	await _wait(0.3)
	await _shot("ok_sayfa_okcu")
	g.close_skills()
	# yay yakın çekim (kaliteler)
	g.playing = false
	g.world.visible = false
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	fl.mesh = pm
	fl.material_override = Hero.mat(Color("#55804a"))
	g.add_child(fl)
	g.hero.visible = false
	var hs := []
	for r in 5:
		var h := Hero.new()
		h.setup("erkek", "", "suikastci")
		h.path = "okcu"
		g.add_child(h)
		h.position = Vector3(r * 1.9 - 3.8, 0, 0)
		h.gear["silah"] = Items.make("silah", 30, r)
		h.apply_gear()
		h.model.rotation.y = 0.6
		hs.append(h)
	g.cam.fov = 38
	g.cam.position = Vector3(0, 2.2, 8.5)
	g.cam.look_at(Vector3(0, 1.0, 0))
	await _wait(0.6)
	await _shot("ok_yaylar")
	for h in hs:
		h.queue_free()
	fl.queue_free()
	g.world.visible = true
	g.hero.visible = true
	g.playing = true
	# savaş: yakına canavarlar koy
	g.hero.position = Vector3(-2.0, 0, 9.0)
	g.cam.fov = 45
	g.cam.position = g.hero.position + g.CAM_OFF
	g.cam.rotation = Vector3(-atan2(g.CAM_OFF.y, g.CAM_OFF.z), 0, 0)
	await _wait(0.5)
	var ms := []
	for m in g.monsters:
		if m.is_alive() and ms.size() < 4:
			ms.append(m)
	for k in ms.size():
		ms[k].position = g.hero.position + Vector3(3.0 + k * 1.4, 0, -0.5 + k * 0.4)
		ms[k].home = ms[k].position
		ms[k].camp_c = ms[k].position
		ms[k].camp_r = 30.0
		ms[k].max_hp = 99999.0
		ms[k].hp = 99999.0
		ms[k].stun_t = 30.0
	g.hero.mana = 999.0
	g.hero.facing = PI / 2
	g._do_attack() if g.has_method("_do_attack") else null
	for i in 3:
		g.skill_cd = [0.0, 0.0, 0.0]
		g.hero.mana = 999.0
		g.hero.attack_t = 0.0
		g.use_skill(i)
		await _wait([0.12, 0.15, 0.9][i])
		await _shot("ok_skill_%d" % i)
		await _wait(1.0)
	print("puan boş=", g.hero.skill_points_free(), " pierce=", g.hero.skill_rank("pierce"))
	get_tree().quit()

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
