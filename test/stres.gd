extends Node
# Mağarada yoğun savaş: her sınıf, skill'ler art arda; takılan kareleri ölçer.
var g
func _ready():
	var cls: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "buyucu"
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _w(0.8)
	g.name_edit.text = "S"
	g._select_class("suikastci" if cls == "okcu" else cls)
	g._start_new()
	await _w(0.4)
	g.hero.level = 30
	if cls == "okcu":
		g.set_path("okcu")
	g.hero.gm_god = true
	g._load_zone("magara")
	await _w(1.0)
	print(cls, " mağara yüklendi, canavar: ", g.monsters.size())
	var worst := 0
	var last := Time.get_ticks_msec()
	for f in 300:
		if f % 120 == 0:
			for i in 8:
				g.gm_summon("orumcek", i)
		g.hero.mana = g.hero.max_mana()
		for i in 3:
			g.skill_cd[i] = 0.0
			g.use_skill(i)
		g.atk_cd = 0.0
		g.try_attack()
		g.joy_vec = Vector2(sin(f * 0.05), cos(f * 0.05)) * 0.6
		await get_tree().process_frame
		var now := Time.get_ticks_msec()
		worst = maxi(worst, now - last)
		last = now
		if f % 50 == 0:
			print("kare ", f, " canavar=", g.monsters.size(), " düğüm=", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " çizim=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " nesne=", Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), " ışık=", get_tree().root.find_children("*", "OmniLight3D", true, false).size(), " en uzun=", worst)
	print("BİTTİ ", cls, " en uzun kare ms=", worst)
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
