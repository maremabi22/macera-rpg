extends Node3D
## Kanat ve aura görünüş testi.
func _ready():
	var cam := Camera3D.new(); add_child(cam)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.9, 0.6, 0); l.shadow_enabled = true; add_child(l)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#4d6b3c"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.55; env.environment = e; add_child(env); l.light_energy = 0.7
	var ground := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(40, 40); ground.mesh = pm; var gm := StandardMaterial3D.new(); gm.albedo_color = Color("#d9c08a"); ground.material_override = gm; add_child(ground)
	var hs := []
	var cls := ["savasci", "buyucu", "suikastci", "destek"]
	var lv := [10, 15, 20, 30]
	for i in 4:
		var h := Hero.new(); h.setup("kiz" if i % 2 else "erkek", "", cls[i]); add_child(h)
		h.level = lv[i]
		h.set_wing(i + 1)
		h.position = Vector3(-5.4 + i * 3.6, 0, 0)
		hs.append(h)
	for v in 2:
		for h in hs: h.facing = 0.5 if v == 0 else PI + 0.15; h.rotation.y = h.facing
		if v == 0:
			cam.position = Vector3(0, 7, 10); cam.look_at(Vector3(0, 1.0, 0))
		else:
			cam.position = Vector3(0, 4, 8); cam.look_at(Vector3(0, 1.4, 0))
		await get_tree().create_timer(1.2).timeout
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/627132053287/scratchpad/w%d.png" % v)
	get_tree().quit()
