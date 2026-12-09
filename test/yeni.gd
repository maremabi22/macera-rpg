extends Node
var g
func _ready():
	for p in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg" + p))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _w(0.8)
	g.name_edit.text = "Eski"
	g._start_new()
	await _w(0.4)
	g.hero.level = 17
	g._save()
	g.hero.level = 18
	g._save()
	print("dosyalar: ", FileAccess.file_exists("user://kayit.cfg"), " ", FileAccess.file_exists("user://kayit.cfg.bak"), " ", FileAccess.file_exists("user://kayit.cfg.tmp"))
	# ana dosya bozulursa yedekten açılır
	var f := FileAccess.open("user://kayit.cfg", FileAccess.WRITE)
	f.store_string("[k\nbozuk")
	f.close()
	g._load()
	print("bozuk sonrası yüklenen: ", g.saved.get("name"), " sv ", g.saved.get("level"))
	g.playing = false
	g._ask_new()
	await _w(0.3)
	await _shot("yeni_onay")
	print("onay penceresi: ", g.new_confirm != null)
	get_tree().quit()
func _w(t):
	await get_tree().create_timer(t).timeout
func _shot(n):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
