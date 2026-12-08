extends Node3D
func _ready():
	var cam := Camera3D.new(); add_child(cam)
	cam.position = Vector3(0, 5, 8); cam.look_at(Vector3(0, 1.0, 0)); cam.fov = 40
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.9, 0.6, 0); add_child(l)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#4d6b3c"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.55; env.environment = e; add_child(env)
	var hs := []
	var i := 0
	for c in Classes.LIST:
		var h := Hero.new(); h.setup("erkek", "", c); add_child(h)
		h.position = Vector3(-4.5 + i * 3.0, 0, 0); h.facing = 0.6; hs.append(h); i += 1
	await get_tree().create_timer(0.5).timeout
	for h in hs: h.attack_t = h.swing_time
	for k in 3:
		await get_tree().create_timer(0.08).timeout
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/627132053287/scratchpad/a%d.png" % k)
	hs[0].spin_t = Hero.SPIN_TIME; hs[1].cast_t = Hero.CAST_TIME; hs[2].dash_t = 0.25; hs[3].alive = false
	await get_tree().create_timer(0.15).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/627132053287/a3.png".replace("/a3", "/claude-0/s/627132053287/scratchpad/a3").replace("/tmp/claude-0/s/627132053287/claude-0", "/tmp/claude-0"))
	await get_tree().create_timer(1.0).timeout
	hs[0].moving = true
	await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/627132053287/scratchpad/a4.png")
	get_tree().quit()
