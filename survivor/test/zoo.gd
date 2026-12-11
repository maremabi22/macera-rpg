extends Node3D
const C = preload("res://creatures.gd")
var groups := [["dodo", "tavsan", "yengec", "domuz", "kompi"], ["raptor", "dilo", "kaplan", "parasaur"], ["trike", "stego", "ankylo", "mamut"], ["trex", "spino", "bronto"], ["ptera", "kuetzal", "megalodon"]]
func _ready():
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-45, 35, 0)
	l.shadow_enabled = true
	add_child(l)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.7, 0.85)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.6, 0.7)
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var gnd := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	gnd.mesh = pm
	gnd.material_override = preload("res://player.gd").smat(Color(0.4, 0.55, 0.3))
	add_child(gnd)
	var cam := Camera3D.new()
	add_child(cam)
	for gi in groups.size():
		var holder := Node3D.new()
		add_child(holder)
		var x := 0.0
		var maxh := 0.0
		var g: Array = groups[gi]
		for k in g:
			var m := Node3D.new()
			holder.add_child(m)
			var r := C.build(k, m)
			var w: float = r["top"] * 0.9 + 1.0
			x += w * 0.5
			m.position = Vector3(x, 1.5 if k in ["ptera", "kuetzal", "megalodon"] else 0.0, 0)
			m.rotation.y = 0.9
			x += w * 0.5
			maxh = maxf(maxh, r["top"])
		var cx := x * 0.5
		cam.position = Vector3(cx, maxh * 0.7 + 1.0, maxf(x * 0.75, maxh * 1.6) + 1.5)
		cam.look_at(Vector3(cx, maxh * 0.35, 0))
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://test/zoo%d.png" % gi)
		holder.queue_free()
		await get_tree().process_frame
	get_tree().quit()
