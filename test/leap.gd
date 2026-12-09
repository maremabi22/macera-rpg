extends Node
var g
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _w(0.8)
	g.name_edit.text = "O"
	g._select_class("suikastci")
	g._start_new()
	await _w(0.4)
	g.hero.level = 6
	g.set_path("okcu")
	g._load_zone("magara")
	await _w(1.0)
	for n in 3:
		g.hero.mana = g.hero.max_mana()
		g.skill_cd[1] = 0.0
		print("sıçrama öncesi poz=", g.hero.position)
		g.use_skill(1)
		for f in 40:
			await get_tree().process_frame
		print("sonra poz=", g.hero.position, " dash_t=", g.dash_t, " cd=", g.skill_cd[1], " ui_open=", g.ui_open, " leap=", g.leap)
	print("BİTTİ")
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
