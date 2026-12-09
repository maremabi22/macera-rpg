extends Node
var g
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(0.5).timeout
	g._start_new()
	await get_tree().create_timer(1.0).timeout
	var h = g.hero
	h.bag.append(Items.make("silah", 30, 4))
	h.bag.append(Items.make("kask", 1, 1))
	h.equip(0)
	print("Sv.1 + Sv.30 kılıç giyildi mi: ", h.gear.has("silah") and int(h.gear["silah"]["lvl"]) == 30)
	h.equip(1)
	print("Sv.1 kask giyildi mi: ", h.gear.has("kask"))
	g.open_bag() if g.has_method("open_bag") else null
	await get_tree().create_timer(0.8).timeout
	var bag = g.bag_ui if "bag_ui" in g else null
	if bag:
		bag._show_detail(h.bag[0], null, false)
		print("buton: ", bag.d_equip.text, " kapalı: ", bag.d_equip.disabled)
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("res://test/sart.png")
	print("BİTTİ")
	get_tree().quit()
