extends Node
# Çevre testi: köy, çayır, kapılar, orman, mezarlık, zindan görüntüleri.
# Kullanım: godot res://test/world.tscn -- [bölüm]
var g
const OUT := "res://test/"
func _ready():
	var args := OS.get_cmdline_user_args()
	var part: String = args[0] if args.size() > 0 else "all"
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(0.8).timeout
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(0.5).timeout
	g.hero.level = 30
	g.hero.hp = 99999.0
	if part in ["all", "cayir"]:
		await _at(Vector3(0, 0, 7), "cevre_koy")
		await _at(Vector3(sin(0.3 + PI * 0.75), 0, cos(0.3 + PI * 0.75)) * 22.0, "cevre_degirmen")
		await _at(Vector3(sin(0.3 + PI), 0, cos(0.3 + PI)) * 108.5, "cevre_kapi_orman")
		await _at(Vector3(sin(0.3 + PI / 2), 0, cos(0.3 + PI / 2)) * 54.5, "cevre_kapi_magara")
		await _at(Vector3(sin(1.6), 0, cos(1.6)) * 80.0, "cevre_cayir")
		await _at(Vector3(sin(2.5), 0, cos(2.5)) * 116.0, "cevre_sinir")
		_high(Vector3(0, 0, 0), 60.0, "cevre_kus")
		await get_tree().create_timer(0.6).timeout
		_shot("cevre_kus")
	if part == "mill":
		var m := Vector3(sin(0.3 + PI * 0.75), 0, cos(0.3 + PI * 0.75)) * 32.0
		await _at(m + Vector3(0, 0, 4.5), "mill0")
		await get_tree().create_timer(0.5).timeout
		_shot("mill1")
	if part == "critter":
		await _at(Vector3(sin(1.6), 0, cos(1.6)) * 60.0, "kritter0")
		var a: Ambient = g.ambient
		for b in a.bugs.slice(0, 5):
			b["node"].position = g.hero.position + Vector3(randf_range(-3, 3), 1.2, randf_range(-2, 3))
		for i in 3:
			a.birds[i]["node"].position = g.hero.position + Vector3(-2.5 + i * 0.7, 0, 3.5)
		a.flock_pos = g.hero.position + Vector3(-4, 4.5, 2)
		a.flock_dir = Vector3.RIGHT
		await get_tree().create_timer(0.15).timeout
		_shot("kritter1")
		g._load_zone("orman")
		await _at(Vector3(sin(0.5), 0, cos(0.5)) * 60.0, "kritter_orman")
		await get_tree().create_timer(2.0).timeout
		_shot("kritter_orman")
		g._load_zone("yuva")
		await _at(Vector3(0, 0, -30), "kritter_zindan")
		await get_tree().create_timer(1.5).timeout
		_shot("kritter_zindan")
	if part in ["all", "orman"]:
		g._load_zone("orman")
		await _at(Vector3(-100, 0, 3), "cevre_kamp")
		await _at(Vector3(sin(1.1), 0, cos(1.1)) * 28.0, "cevre_mezarlik")
		await _at(Vector3(0, 0, 5), "cevre_halka")
		await _at(Vector3(sin(PI * 0.75), 0, cos(PI * 0.75)) * 55.0, "cevre_kapi_yuva")
		await _at(Vector3(sin(0.5), 0, cos(0.5)) * 60.0, "cevre_orman")
		await _at(Vector3(-105, 0, 0), "cevre_kapi_cayir")
	if part in ["all", "zindan"]:
		g._load_zone("magara")
		await _at(Vector3(0, 0, 0), "cevre_zindan_giris")
		await _at(Vector3(0, 0, -30), "cevre_zindan_oda")
		await _at(Vector3(18, 0, -90), "cevre_zindan_boss")
		g._load_zone("yuva")
		await _at(Vector3(18, 0, -90), "cevre_yuva_boss")
	get_tree().quit()

func _at(p: Vector3, n: String) -> void:
	for m in g.monsters:
		if m.position.distance_to(p) < 14.0:
			m.state = "idle"
			m.aggressive = false
	g.hero.position = g.resolve(p, 0.45)
	g.hero.facing = atan2(-p.x, -p.z)
	g.cam.position = g.hero.position + g.CAM_OFF
	await get_tree().create_timer(0.7).timeout
	_shot(n)

func _high(p: Vector3, h: float, n: String) -> void:
	g.hero.position = p
	g.set_process(false)
	g.cam.position = p + Vector3(0, h, h * 0.9)
	g.cam.look_at(p)
	g.set_process(true) if false else null

func _shot(n):
	var img = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + n + ".png"))
	print("SHOT ", n)
