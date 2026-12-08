extends Node
var g
func _ready():
	Online.logout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.8)
	var cls: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "savasci"
	g._select_class(cls)
	g.name_edit.text = "Deneme"
	g._start_new()
	await _wait(0.5)
	g.hero.level = 20
	g.hero.mana = 9999.0
	var cp = g.camps[0]
	g.hero.position = Vector3(cp["c"].x, 0, cp["c"].y + 5.0)
	g.cam.position = g.hero.position + g.CAM_OFF
	await _wait(2.0)
	for i in 3:
		g.skill_cd = [0.0, 0.0, 0.0]
		g.hero.mana = 9999.0
		g.hero.attack_t = 0.0
		var mm = null
		for m in g.monsters:
			if m.is_alive():
				mm = m
				break
		mm.max_hp = 999999.0
		mm.hp = 999999.0
		mm.position = g.hero.position + Vector3(2.6, 0, 0)
		mm.stun_t = 5.0
		g.hero.facing = PI / 2.0
		g.use_skill(i)
		var delays := {"meteor": 0.68, "fire": 0.22, "slam": 0.62, "dash": 0.08, "knives": 0.16, "spin": 0.05, "ice": 0.06, "holy": 0.06, "shadow": 0.06}
		var sid := str(g.skills()[i]["id"])
		await _wait(float(delays.get(sid, 0.15)))
		await _shot("fx_%s_%s" % [cls, sid])
		await _wait(1.2)
	# cooldown görünümü: bir hazır, biri dolarken, biri az kaldı
	g.skill_cd = [0.0, float(g.skills()[1]["cd"]) * 0.6, 1.4]
	await _wait(0.1)
	await _shot("fx_bar_" + cls)
	get_tree().quit()

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
