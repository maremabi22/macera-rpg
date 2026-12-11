extends Node
# Otomatik test: oyunu başlatır, toplar, üretir, takas yapar, evcilleştirir, biner, uçar,
# çağları geçer, kaydedip yükler ve ekran görüntüleri alır.
# Çalıştırma: godot --path . res://test/shot.tscn
var g
var fails := []

func check(ok: bool, what: String):
	print(("TAMAM  " if ok else "HATA   ") + what)
	if not ok:
		fails.append(what)

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ada_kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	if not g.is_loaded:
		await g.loaded
	await _wait(0.5)
	await _shot("01_menu")
	g.peace = false
	g.start_game(true)
	await _wait(2.0)
	await _shot("02_baslangic")

	# 1) elle toplama
	var got := 0
	for r in g.resources:
		if r["kind"] in ["cakil", "dal", "ot"] and r["alive"] and r["pos"].distance_to(g.player_flat()) < 60.0 and got < 9:
			g.player.position = Vector3(r["pos"].x + 0.9, 0, r["pos"].y)
			await _wait(0.05)
			g._find_target()
			var n := 0
			while r["alive"] and n < 20:
				g._find_target()
				g._act()
				n += 1
				await _wait(0.02)
			got += 1
	check(g.inv.get("tas", 0) + g.inv.get("dal", 0) + g.inv.get("lif", 0) > 0, "elle toplama: %s" % str(g.inv))

	# 2) kilitli kaynak
	var ore = null
	for r in g.resources:
		if r["kind"] == "demir" and r["alive"]:
			ore = r
			break
	g.player.position = Vector3(ore["pos"].x + 1.3, 0, ore["pos"].y)
	g._find_target()
	check(g.target.get("locked", false), "demir taş baltayla kilitli (hedef: %s)" % g.target.get("label", "yok"))

	# 3) ilk üretim
	g.player.position = Vector3(g.start_pos.x, 0, g.start_pos.y)
	g.inv["tas"] = 30; g.inv["dal"] = 30; g.inv["lif"] = 40; g.inv["cakmak"] = 5; g.inv["odun"] = 20
	for id in ["tas_balta", "yaprak_giysi", "sopa", "sapan", "ates"]:
		g.craft(g.D.recipe(id))
	check(g.tool == 1 and g.cloth == 1 and g.weapons.has("sopa") and g.has_building("ates"), "taş çağı üretimi")
	g.hud.toggle_craft()
	await _wait(0.4)
	await _shot("03_uretim")
	g.hud.toggle_craft()

	# 4) takas
	var npc = g.npcs[0]
	g.player.position = Vector3(npc["pos"].x + 1.5, 0, npc["pos"].y)
	await _wait(0.3)
	g._find_target()
	check(g.target.get("type", "") == "npc", "NPC hedefleniyor")
	g.inv["lif"] = 20
	g._act()
	var d0: int = g.inv.get("deri", 0)
	g.trade(npc["data"]["offers"][0])
	check(g.inv.get("deri", 0) > d0, "takas çalışıyor")
	await _wait(0.4)
	await _shot("04_takas")
	g.hud.close_panels()

	# 5) uysal evcilleştirme: dodo elden beslenir
	var dodo = _find_animal("dodo")
	g.weapon = "el"
	g.inv["ot_yemi"] = 10
	_stand_by(dodo)
	await _wait(0.2)
	var k := 0
	while not dodo.tamed and k < 10:
		g._find_target()
		if g.target.get("type", "") == "besle":
			g._act()
		dodo.eat_cd = 0.0
		g.act_cd = 0.0
		k += 1
	dodo.set_process(true)
	check(dodo.tamed, "dodo elden beslenerek evcilleşti (%d yem)" % k)

	# 6) bayıltma ile evcilleştirme: triceratops
	var trike = _find_animal("trike")
	g.weapon = "sopa"
	g.inv["ot_yemi"] = 30
	g.level = 30
	_stand_by(trike)
	k = 0
	while trike.state != "bayil" and k < 400 and trike.hp > 0:
		g.animal_hit(trike, 1.0, 25.0, null)
		k += 1
	check(trike.state == "bayil", "triceratops bayıldı (%d vuruş)" % k)
	await _wait(0.2)
	g._find_target()
	await _shot("05_baygin")
	k = 0
	while not trike.tamed and k < 40:
		trike.eat_cd = 0.0
		g._find_target()
		if g.target.get("type", "") in ["besle", "uyut"]:
			g._act()
		k += 1
	check(trike.tamed, "triceratops evcilleşti (%d yem) hedef: %s, durum %s, puan %.0f/%.0f" % [k, g.target.get("label", "yok"), trike.state, trike.tame_pts, trike.tame_need])

	# 7) binme
	_stand_by(trike)
	trike.set_process(true)
	await _wait(0.3)
	check(g.hud.pet_box.visible and g.hud.pet_ride_b.visible, "sol dost düğmeleri göründü (Bin)")
	g._find_target()
	check(g.target.get("type", "") != "komut" and g.target.get("type", "") != "bin", "saldırı tuşu dost komutu vermiyor")
	g.hud.pet_ride_b.pressed.emit()
	check(g.riding == trike, "triceratopsa sol düğmeyle binildi")
	g.hud.joy_vec = Vector2(0, -1)
	await _wait(1.0)
	g.hud.joy_vec = Vector2.ZERO
	await _shot("06_binek")
	g.dismount()
	check(g.riding == null, "binekten inildi")

	# 7b) çoklu dokunma: 1. parmak joystick'te yürürken 2. parmakla Ye
	g.inv["cilek"] = 5
	g.food = 40.0
	var vsz: Vector2 = g.get_viewport().get_visible_rect().size
	var t0 := InputEventScreenTouch.new()
	t0.index = 0
	t0.pressed = true
	t0.position = Vector2(150, vsz.y - 150)
	Input.parse_input_event(t0)
	await get_tree().process_frame
	var t1 := InputEventScreenTouch.new()
	t1.index = 1
	t1.pressed = true
	t1.position = g.hud.eat_btn.get_global_rect().get_center()
	Input.parse_input_event(t1)
	await get_tree().process_frame
	var t1u := t1.duplicate()
	t1u.pressed = false
	Input.parse_input_event(t1u)
	await get_tree().process_frame
	check(g.hud.joy_index == 0 and g.inv["cilek"] == 4, "yürürken ikinci parmakla yemek yendi (çilek %d)" % g.inv["cilek"])
	var t2 := InputEventScreenTouch.new()
	t2.index = 1
	t2.pressed = true
	t2.position = g.hud.act_btn.get_global_rect().get_center()
	Input.parse_input_event(t2)
	await get_tree().process_frame
	check(g.hud.act_held, "yürürken ikinci parmakla saldırı tuşu basılı")
	var t2u := t2.duplicate()
	t2u.pressed = false
	Input.parse_input_event(t2u)
	var t0u := t0.duplicate()
	t0u.pressed = false
	Input.parse_input_event(t0u)
	await get_tree().process_frame
	check(not g.hud.act_held and g.hud.joy_index == -1, "parmaklar bırakıldı")

	# 8) çağları geç: her tarifi üret
	g.player.position = Vector3(-20, 0, 60)
	for it in g.D.ITEMS:
		g.inv[it] = 999
	var base: Vector3 = g.player.position
	var i := 0
	for pass_i in g.D.ERAS.size() + 1:
		for r in g.D.RECIPES:
			var era: int = r["era"]
			if era > g.era:
				continue
			if g.recipe_owned(r) or (r["kind"] == "build" and g.has_building(r["id"])):
				continue
			if r["kind"] == "build":
				if r["id"] in ["kulube", "duvar", "tas_duvar"] and r["id"] != "kulube":
					continue
				var ang := i * 0.9
				var rad := 5.0 + i * 0.9
				g.player.position = base + Vector3(sin(ang), 0, cos(ang)) * rad
				g.player.rotation.y = ang
				i += 1
			var ok: bool = g.can_craft(r)
			if not ok and r.has("station"):
				# istasyonun yanına git
				for b in g.buildings:
					if b["id"] == r["station"]:
						g.player.position = Vector3(b["pos"].x + 4, 0, b["pos"].y + 4)
				ok = g.can_craft(r)
			if r["kind"] != "build" or g.D.ERAS[g.era]["goal"] == r["id"] or ok:
				g.craft(r)
				if not g.recipe_owned(r) and r["kind"] != "item" and r["kind"] != "build":
					print("üretilemedi: ", r["id"])
				if g.D.ERAS[mini(era, 6)]["goal"] == r["id"]:
					print("çağ hedefi ", r["id"], " -> çağ ", g.era)
			await _wait(0.02)
	check(g.era == g.D.ERAS.size() - 1, "son çağa ulaşıldı (çağ %d)" % g.era)
	check(g.jetpak and g.weapons.has("plazma_tufek") and g.cloth == 5, "jet paketi, plazma tüfeği, enerji zırhı")
	check(g.tool == g.D.TOOLS.size() - 1, "en iyi alet: " + g.D.TOOLS[g.tool])
	g.player.position = base + Vector3(0, 0, 12)
	g.cam_zoom = 2.0
	await _wait(1.5)
	await _shot("07_us")

	# 9) silah ve mermi
	var rap = _find_animal("raptor")
	g.weapon = "lazer_tufek"
	g.player.position = Vector3(rap.position.x + 12, 0, rap.position.z)
	g._find_target()
	check(g.target.get("type", "") == "ates", "menzilli hedef bulundu")
	var tg = g.target["a"]
	var hp0: float = tg.hp
	g.inv["pil"] = 50
	g.act_cd = 0.0
	g._act()
	for w in 30:
		await get_tree().process_frame
	check(not is_instance_valid(tg) or tg.hp < hp0, "lazer tüfeği vurdu (%s, mermi %d)" % [tg.kind if is_instance_valid(tg) else "?", g.projectiles.size()])

	# 10) jet paketi ile uçuş ve adaya geçiş
	g.cam_zoom = 1.0
	g.player.position = base
	g.toggle_fly()
	check(g.flying, "jet paketiyle havalandı")
	var isl = g.terrain.island("kristal")
	g.player.position = Vector3(isl["c"].x - 30, 8, isl["c"].y - 30)
	g.hud.joy_vec = Vector2(0.7, 0.7)
	await _wait(1.0)
	g.hud.joy_vec = Vector2.ZERO
	await _shot("08_ucus")
	g.player.position = Vector3(isl["c"].x, 8, isl["c"].y)
	g.toggle_fly()
	check(not g.flying, "adaya inildi")

	# 11) gece baskını ve taretler
	g.player.position = base
	g.day_t = 0.55
	g.was_night = false
	await _wait(0.5)
	var raiders := 0
	for a in g.animals:
		if a.raid:
			raiders += 1
	check(raiders > 0, "gece baskını başladı (%d yaratık)" % raiders)
	g.day_t = 0.62
	await _wait(3.0)
	await _shot("09_gece_baskin")

	# 12) paneller
	g.day_t = 0.2
	g.seen["trike"] = true
	g.hud.toggle_pets()
	await _wait(0.4)
	await _shot("10_dostlar")
	g.hud.pets_tab = "ansiklopedi"
	g.hud.refresh_pets()
	await _wait(0.4)
	await _shot("11_ansiklopedi")
	g.hud.close_panels()
	g.hud.toggle_map()
	await _wait(0.4)
	await _shot("12_harita")
	g.hud.close_panels()

	# 13) kayıt / yükleme
	var pets_before: int = g.pets().size()
	var b_before := 0
	for b in g.buildings:
		if not b.get("npc", false):
			b_before += 1
	g.save_game()
	var ok: bool = g.load_game()
	var b_after := 0
	for b in g.buildings:
		if not b.get("npc", false):
			b_after += 1
	check(ok and g.pets().size() == pets_before and b_after == b_before and g.era == g.D.ERAS.size() - 1,
		"kayıt/yükleme (dost %d/%d, bina %d/%d)" % [g.pets().size(), pets_before, b_after, b_before])

	# 14) gerçek zamanlı oynanış birkaç saniye
	g.player.position = Vector3(g.start_pos.x, 0, g.start_pos.y)
	g.hud.joy_vec = Vector2(0.3, -1)
	g.hud.run_on = true
	await _wait(3.0)
	g.hud.joy_vec = Vector2.ZERO
	print("FPS: ", Engine.get_frames_per_second())
	print("---- SONUÇ: %d hata ----" % fails.size())
	for f in fails:
		print("  ", f)
	get_tree().quit()

func _find_animal(kind: String):
	var best = null
	var bd := 1e9
	for a in g.animals:
		if a.kind == kind and not a.tamed and a.hp > 0:
			var d: float = a.flat_pos().distance_to(g.player_flat())
			if d < bd:
				bd = d
				best = a
	return best

func _stand_by(a):
	var p: Vector2 = a.flat_pos() + Vector2(a.radius() + 0.9, 0)
	g.player.position = Vector3(p.x, g.ground_y(p.x, p.y), p.y)
	a.set_process(false)

func _wait(t: float):
	await get_tree().create_timer(t).timeout

func _shot(name: String):
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://test/" + name + ".png")
	print("kaydedildi ", name)
