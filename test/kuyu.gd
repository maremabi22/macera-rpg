extends Node
var g
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _w(0.8)
	g.name_edit.text = "K"
	g._select_class("buyucu")
	g._start_new()
	await _w(0.5)
	Online.user_id = "x"
	Online.refresh_token = "y"
	Online.username = "gamemaster1"
	Online.changed.emit()
	await _w(0.5)
	print("başladı")
	for look in [true, false]:
		g.set_gm_look(look)
		await _w(0.3)
		for a in 4:
			var ang := a * TAU / 12.0
			g.hero.position = Vector3(4, 0, -3) + Vector3(cos(ang), 0, sin(ang)) * 4.0
			g.joy_vec = -Vector2(cos(ang), sin(ang))
			var t0 := Time.get_ticks_msec()
			var worst := 0
			var last := t0
			for f in 20:
				await get_tree().process_frame
				var now := Time.get_ticks_msec()
				worst = maxi(worst, now - last)
				last = now
			g.joy_vec = Vector2.ZERO
			print("look=", look, " yön ", a, " son konum ", g.hero.position, " en uzun kare ms=", worst)
	g.hero.fly = true
	g.hero.position = Vector3(4, 0, -3)
	await _w(0.5)
	g.hero.fly = false
	await _w(0.5)
	print("uçuş sonrası: ", g.hero.position)
	await _shot("kuyu")
	print("BİTTİ")
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
func _shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
