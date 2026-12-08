extends Node3D
func _ready():
	var cam := Camera3D.new(); add_child(cam)
	cam.position = Vector3(0, 5.5, 9); cam.look_at(Vector3(0, 0.6, 0)); cam.fov = 50
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-55, -35, 0); l.shadow_enabled = true; add_child(l)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#8fb6d8"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#8fa6c8"); e.ambient_light_energy = 0.55; env.environment = e; add_child(env)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); g.mesh = pm; g.material_override = Hero.mat(Color("#4f9535")); add_child(g)
	var kinds := ["sumuk", "tavsan", "mantar", "kaplumbaga", "kurt", "orumcek", "zmantar", "kral_sumuk", "kralice"]
	for i in kinds.size():
		var m := Monster.new(); m.setup(kinds[i], 5, false); add_child(m)
		m.position = Vector3(-8.0 + (i % 5) * 4.0, 0, -1.5 + (i / 5) * 3.5)
		m.rotation.y = 0.5
		m.set_process(false); m.set_physics_process(false)
	await get_tree().create_timer(0.6).timeout
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://test/mobs.png"))
	get_tree().quit()
