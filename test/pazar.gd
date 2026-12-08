extends Node
# Pazar testi (sahte Supabase sunucusuyla: 127.0.0.1:8765).
var g
func _ready():
	Online.base_url = "http://127.0.0.1:8765"
	Online.api_key = "test"
	Online.logout()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://kayit.cfg"))
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await _wait(0.8)
	g.name_edit.text = "Ada"
	g._start_new()
	await _wait(0.4)
	await _acc("satici1", true)
	g.hero.bag.clear()
	g.hero.bag.append(Items.make("silah", 40, 3))
	g.hero.bag.append(Items.make("kolye", 25, 2))
	g.hero.gold = 100
	g.open_market()
	await _wait(0.5)
	g.market_ui._show_tab("sell")
	g.market_ui._on_slot(g.market_ui.sell_slots[0])
	g.market_ui.price_edit.text = "500"
	g.market_ui._list_selected()
	await _wait(1.0)
	print("1) ilan: mesaj=", g.market_ui.msg_lbl.text, " çanta=", g.hero.bag.size())
	g.market_ui._on_slot(g.market_ui.sell_slots[0])
	await _shot("pz_sat")
	g.market_ui._show_tab("mine")
	await _wait(1.0)
	await _shot("pz_ilanlarim")
	g.close_market()
	# alıcı
	Online.logout()
	await _acc("alici1", true)
	g.hero.bag.clear()
	g.hero.gold = 2000
	g.open_market()
	await _wait(1.2)
	await _shot("pz_satinal")
	var lst = await Online.market_open()
	print("2) açık ilan: ", lst.size(), " ", lst[0]["item"]["name"], " ", lst[0]["price"], " satıcı ", lst[0]["seller"])
	g.market_ui._buy(lst[0])
	await _wait(1.2)
	print("   aldı: mesaj=", g.market_ui.msg_lbl.text, " altın=", g.hero.gold, " çanta=", g.hero.bag.size())
	g.market_ui._buy(lst[0])
	await _wait(1.2)
	print("   tekrar: mesaj=", g.market_ui.msg_lbl.text, " altın=", g.hero.gold, " çanta=", g.hero.bag.size())
	g.close_market()
	# satıcı geri gelir: altını alır
	Online.logout()
	await _acc("satici1", false)
	g.hero.gold = 100
	g.open_market()
	await _wait(1.5)
	print("3) satıcı: mesaj=", g.market_ui.msg_lbl.text, " altın=", g.hero.gold)
	g.market_ui._show_tab("mine")
	await _wait(1.0)
	await _shot("pz_satildi")
	var c: int = await Online.market_claim()
	print("   ikinci kez alma: ", c)
	get_tree().quit()

func _acc(n: String, new: bool) -> void:
	var done := [false]
	var cb := func(ok, msg = ""): done[0] = true
	if new:
		Online.register(n, "gizli123", cb)
	else:
		Online.login(n, "gizli123", cb)
	while not done[0]:
		await _wait(0.1)
	print("hesap ", n, " giriş=", Online.logged_in())

func _wait(t):
	await get_tree().create_timer(t).timeout

func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/%s.png" % n)
	print("SHOT ", n)
