extends Node
# Her sınıfın 5 kalitedeki silahı: yan yana 5 kahraman.
var g
func _ready():
	Online.logout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.8)
	g.name_edit.text = "Deneme"
	g._start_new()
	await _wait(1.5)
	g.playing = false
	g.hero.visible = false
	for k in g.preview:
		g.preview[k].visible = false
	g.world.visible = false
	var base := Vector3(0, 0, 0)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	fl.mesh = pm
	fl.material_override = Hero.mat(Color("#55804a"))
	g.add_child(fl)
	for cls in Classes.LIST:
		var hs := []
		for r in 5:
			var h := Hero.new()
			h.setup("erkek", "", cls)
			g.add_child(h)
			h.position = base + Vector3(r * 1.9 - 3.8, 0, 0)
			h.gear["silah"] = Items.make("silah", 20, r)
			h.apply_gear()
			h.model.rotation.y = 0.35
			hs.append(h)
		g.cam.fov = 38
		g.cam.position = base + Vector3(0, 2.2, 8.5)
		g.cam.look_at(base + Vector3(0, 1.0, 0))
		await _wait(0.6)
		await _shot("silah_" + cls)
		for h in hs:
			h.queue_free()
		await _wait(0.1)
	get_tree().quit()

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
