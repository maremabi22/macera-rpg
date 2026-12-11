extends Node3D
func _ready():
	var s := Shape.new()
	s.tube([Vector3(-2, 0, 0), Vector3(-1, 0.5, 0.5), Vector3(0, 0, 1)], [0.3, 0.5, 0.1], Color(0.3, 0.5, 0.2), Color(0.9, 0.85, 0.6), 12, 4, {"stripe": Color(0.1, 0.1, 0.1), "freq": 10.0})
	s.ellipsoid(Vector3(1.5, 0, 0), Vector3(0.6, 0.4, 0.8), Color(0.7, 0.3, 0.2), Color(0.95, 0.9, 0.8))
	s.cone(Vector3(3, -0.3, 0), Vector3(3, 1, 0.3), 0.25, Color(0.9, 0.9, 0.8), 8, Vector3(0, 0, 0.3))
	s.eyes(Vector3(0.3, 0.3, 1.0), 0.15, Color(0.9, 0.6, 0.1))
	s.box(Vector3(-3, 0, 0), Vector3(0.5, 0.8, 0.5), Color(0.5, 0.5, 0.9))
	s.membrane([Vector3(0, 1, 0), Vector3(1, 1.2, -0.5), Vector3(2, 1, -1), Vector3(0, 1, -1)], Color(0.8, 0.5, 0.4), Color(0.5, 0.3, 0.2))
	var mi := MeshInstance3D.new()
	mi.mesh = s.commit()
	mi.material_override = Shape.vc_mat()
	add_child(mi)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.5, 6)
	add_child(cam)
	cam.look_at(Vector3(0, 0, 0))
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-50, 30, 0)
	add_child(l)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.6, 0.7)
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(env)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/shape.png")
	get_tree().quit()
