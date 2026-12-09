extends Node
# Artı basma testi: köydeki küre ve Rün Ustası, artı basma ekranı, yüzdeler.
var g
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.8)
	g.name_edit.text = "Ada"
	g._start_new()
	await _wait(0.6)
	# küre görünümü
	g.hero.position = Vector3(5.0, 0, 3.0)
	g.hero.rotation.y = 0.0
	await _wait(0.6)
	g.cam.position = g.hero.position + g.CAM_OFF
	g.cam.rotation = Vector3(-atan2(g.CAM_OFF.y, g.CAM_OFF.z), 0, 0)
	await _wait(0.4)
	print("istasyon: ", g.near_station())
	await _shot("kure_dunya")
	g.hero.position = Vector3(3.9, 0, 6.6)
	await _wait(0.3)
	print("istasyon2: ", g.near_station())
	# istatistik: 10000 deneme
	var cnt := {}
	for p in 10:
		cnt[p] = 0
	for i in 2000:
		cnt[Items.roll(20, false)["plus"]] += 1
	print("düşen artılar (2000): ", cnt)
	g.hero.bag.clear()
	var it := Items.make("silah", 30, 4)
	g.hero.bag.append(it)
	g.hero.bag.append(Items.roll(20, false))
	g.hero.bag.append(Items.roll_shop(5))
	g.hero.gold = 50000
	g.hero.position = Vector3(5.6, 0, 4.3)
	await _wait(0.2)
	print("önce: ", g.near_station(), " pos=", g.hero.position, " ui_open=", g.ui_open, " playing=", g.playing, " dead=", g.dead)
	g._station_pressed()
	await _wait(0.4)
	g.upgrade_ui._show_tab("buy")
	await _wait(0.2)
	g.upgrade_ui._buy(4, 5)
	g.hero.gold += 10000
	g.upgrade_ui._buy(-1, 5)
	await _wait(0.2)
	await _shot("kure_kagit")
	g.upgrade_ui._show_tab("up")
	g.upgrade_ui._on_slot(g.upgrade_ui.slots[0])
	await _wait(0.2)
	await _shot("kure_sec")
	for i in 5:
		var before = it.get("plus", 0)
		g.upgrade_ui._upgrade()
		await _wait(0.6)
		if i == 0:
			await _shot("kure_anim")
		await _wait(1.6)
		print("deneme ", i, ": +", before, " -> ", it.get("plus", 0), " çanta=", g.hero.bag.size(), " ", g.upgrade_ui.msg_lbl.text, " stats=", it["stats"])
	g.upgrade_ui.luck_chk.button_pressed = true
	g.hero.potions["kagit_4"] = 20
	g.upgrade_ui._fill_up()
	await _wait(0.2)
	await _shot("kure_sonuc")
	print("şans taşı: ", g.hero.potions.get("sans_tasi"), " şans=", g.upgrade_ui.chance(5, true))
	g.upgrade_ui._upgrade()
	await _wait(2.2)
	print("taşlı deneme: ", g.upgrade_ui.msg_lbl.text, " taş=", g.hero.potions.get("sans_tasi"))
	# yanma testi: +8 eşya, %10
	var it2 := Items.make("kask", 10, 4)
	Items.set_plus(it2, 8)
	g.hero.bag.append(it2)
	g.upgrade_ui.luck_chk.button_pressed = false
	for i in 4:
		if not g.hero.bag.has(it2):
			break
		g.upgrade_ui.sel = g.hero.bag.find(it2)
		g.upgrade_ui._upgrade()
		await _wait(2.1)
		print("+8 deneme: ", g.upgrade_ui.msg_lbl.text, " çanta=", g.hero.bag.size())
	await _shot("kure_yandi")
	# kayıt/yükleme artıyı korur mu
	print("clean: ", Online.clean_item(g.hero.bag[0]))
	get_tree().quit()

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
