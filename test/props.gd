extends Node3D
func _ready():
	var cam := Camera3D.new(); add_child(cam)
	cam.position = Vector3(0, 14, 26); cam.look_at(Vector3(0, 2, 0)); cam.fov = 55
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-55, -35, 0); l.shadow_enabled = true; add_child(l)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#8fb6d8"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.55; env.environment = e; add_child(env)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(80, 80); g.mesh = pm; g.material_override = Hero.mat(Color("#5aa33f")); add_child(g)
	var args := OS.get_cmdline_user_args()
	var items: Array = Array(args[0].split(",")) if args.size() > 0 else ["building_home_A_blue:4.5", "building_home_B_blue:4.5", "building_tavern_blue:4.5", "building_windmill_blue:4.5", "building_well_blue:3.5", "arch:1.2", "tree_single_A:4", "trees_A_medium:4"]
	var x := -float(items.size() - 1) * 3.2
	for it in items:
		var p: PackedStringArray = it.split(":")
		Decor.place(self, p[0], Vector3(x, 0, 0), 0.0, float(p[1]))
		var h := Hero.new(); h.setup("erkek", "", "savasci"); add_child(h); h.position = Vector3(x + 1.8, 0, 2.5)
		x += 6.4
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://test/") + (args[1] if args.size() > 1 else "props") + ".png")
	get_tree().quit()
