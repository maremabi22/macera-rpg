extends Node
# Otomatik test: sınıf seçimi, her sınıfın saldırısı ve yetenekleri, stat ekranı.
# Kullanım: godot res://test/shot.tscn -- <sinif>
var g
func _ready():
	var args := OS.get_cmdline_user_args()
	var cls: String = args[0] if args.size() > 0 else "buyucu"
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(1.0).timeout
	g._select_class(cls)
	g._select_gender("kiz" if cls in ["buyucu", "destek"] else "erkek")
	await get_tree().create_timer(0.6).timeout
	_shot("menu_" + cls)
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(0.5).timeout
	g.hero.level = 10
	g.hero.hp = g.hero.max_hp()
	g.hero.mana = g.hero.max_mana()
	g.update_bag_btn()
	# 4 yaratığı önüne getir
	var n := 0
	for m in g.monsters:
		if n >= 4:
			break
		m.position = g.hero.position + Vector3(-3 + n * 2.0, 0, -5 - (n % 2) * 1.5)
		m.home = m.position
		m.state = "idle"
		m.aggressive = false
		m.max_hp = 9999.0
		m.hp = 9999.0
		n += 1
	g.cam.position = g.hero.position + g.CAM_OFF
	await get_tree().create_timer(0.4).timeout
	g.try_attack()
	await get_tree().create_timer(0.3).timeout
	_shot(cls + "_saldiri")
	await get_tree().create_timer(0.6).timeout
	for i in 3:
		g.hero.mana = g.hero.max_mana()
		g.hero.attack_t = 0.0
		g.use_skill(i)
		await get_tree().create_timer([0.25, 0.15, 0.7][i]).timeout
		_shot("%s_yetenek%d" % [cls, i + 1])
		await get_tree().create_timer(1.2).timeout
		g.hero.stealth_t = minf(g.hero.stealth_t, 5.0)
	g.open_bag()
	await get_tree().create_timer(0.3).timeout
	g.bag_ui._add_point(g.hero.cdata()["main"])
	await get_tree().create_timer(0.4).timeout
	_shot(cls + "_statlar")
	print("STAT ", cls, " hp=", g.hero.max_hp(), " atk=", g.hero.atk(), " def=", g.hero.defense(), " mana=", g.hero.max_mana(), " crit=", g.hero.crit_chance(), " free=", g.hero.free_points())
	get_tree().quit()
func _shot(n):
	var img = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://test/%s.png" % n))
	print("SHOT ", n)
