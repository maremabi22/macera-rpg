extends Node
# GM komut testi (sahte sunucu 127.0.0.1:8765).
var g
func _ready():
	Online.base_url = "http://127.0.0.1:8765"
	Online.api_key = "test"
	Online.logout()
	# oyuncu "ali" hesap açar ve kayıt yapar
	var res = []
	Online.register("ali", "sifre123", func(ok, m): res.append([ok, m]))
	await _wait(0.6)
	Online.push("[k]\nname=\"Ali\"\n", true)
	await _wait(0.6)
	Online.logout()
	# GM
	Online.register("gamemaster1", "gmsifre1", func(ok, m): res.append([ok, m]))
	await _wait(0.6)
	print("kayıtlar: ", res)
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.8)
	g.name_edit.text = "Yonetici"
	g._start_new()
	await _wait(0.5)
	print("gm: ", g.hero.gm)
	g.open_console()
	var c = g.console
	for line in ["/yardim", "/tp 30 -20", "/nerede", "/seviye 20", "/altin 5000", "/cagir kurt 3", "/ucus",
			"/oyuncular", "/ban ali hile yaptı", "/ban gamemaster1", "/banlist", "/mute ali", "/bilmem"]:
		await c.run(line)
		await _wait(0.25)
	await _shot("komut")
	await c.run("/unban ali")
	await c.run("/unban ali")
	await c.run("/ban ali tekrar")
	await _wait(0.3)
	await _shot("komut2")
	print("log: ", "\n".join(c.lines))
	g.close_console()
	# ali giriş yapmayı dener
	Online.logout()
	var r2 = []
	Online.login("ali", "sifre123", func(ok, m): r2.append([ok, m]))
	await _wait(2.5)
	print("ali girişi: ", r2, " logged_in=", Online.logged_in())
	await _shot("komut_btn")
	get_tree().quit()

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
