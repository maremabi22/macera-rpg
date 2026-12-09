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
	g._travel("magara")
	await _w(1.5)
	print("giriş poz=", g.hero.position, " yön=", g.hero.facing, " ui_open=", g.ui_open)
	for gt in g.gates:
		print("kapı ", gt["to"], " ", gt["pos"])
	g.hero.mana = g.hero.max_mana()
	g.skill_cd[1] = 0.0
	g.use_skill(1)
	var t0 := Time.get_ticks_msec()
	for f in 150:
		await get_tree().process_frame
		if f % 10 == 0 or f < 12:
			print(f, " poz=", g.hero.position, " dash=", snapped(g.dash_t, 0.01), " cd=", snapped(g.skill_cd[1], 0.01), " mana=", snapped(g.hero.mana, 0.1), " ui=", g.ui_open, " zone=", g.zone, " ms=", Time.get_ticks_msec() - t0)
	print("BİTTİ")
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
