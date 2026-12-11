extends Control
class_name GMKonsol
## GM komut kutusu: "/komut" yazılır, sonuç altta görünür. "/yardim" bütün komutları listeler.

const D = preload("res://data.gd")

var g            # main.gd
var hud          # hud.gd
var edit: LineEdit
var log_lbl: RichTextLabel
var lines: Array[String] = []
var history: Array[String] = []

const HELP := [
	["/baris", "yaratıkların saldırganlığını aç/kapat (barış modu)"],
	["/olumsuz", "ölümsüzlük aç/kapat"],
	["/can", "can, enerji, açlık ve suyu doldur"],
	["/hiz [çarpan]", "yürüme hızı (ör. /hiz 3, /hiz 1)"],
	["/ucus", "uçma modu aç/kapat (jet paketi gerekmez; 'Uç' düğmesi / J ile havalan)"],
	["/kos", "koşma modu aç/kapat (hep koşarsın, enerji bitmez)"],
	["/tp <yer>", "ışınlan: kumsal, cayir, gol, orman, dag, volkan, kanyon, col, kristal, bakir_adasi, palmiye_adasi, petrol_adasi, kristal_adasi, titanyum_adasi, volkan_adasi"],
	["/tp <x> <z>", "koordinata ışınlan"],
	["/nerede", "bulunduğun yeri yaz"],
	["/seviye <n>", "seviyeni n yap"],
	["/puan <n>", "n stat puanı ver"],
	["/ver <eşya> [adet]", "eşya ver (ör. /ver lif 50). /esyalar ile listele"],
	["/esyalar", "eşya kodlarını listele"],
	["/hepsi [adet]", "her eşyadan ver (varsayılan 99)"],
	["/cag <0-6>", "çağı değiştir"],
	["/alet <0-6>", "aleti değiştir"],
	["/cagir <tür> [adet] [seviye]", "yaratık çağır (ör. /cagir raptor 2 20). /turler ile listele"],
	["/turler", "yaratık kodlarını listele"],
	["/evcil", "en yakın yaratığı hemen evcilleştir"],
	["/temizle [mesafe]", "yakındaki vahşi yaratıkları sil (varsayılan 40 m)"],
	["/gun  /gece", "saati değiştir"],
	["/baskin", "hemen gece baskını başlat"],
	["/kalite <0-2>", "grafik kalitesi (oyunu yeniden yükler)"],
	["/fps", "kare hızı ve sahne bilgisi"],
	["/kaydet", "oyunu hemen kaydet"],
	["/donma", "son donma kaydını göster"],
	["/temizekran", "bu kutuyu temizle"],
]

const PLACES := {
	"kumsal": Vector2(5, 128), "baslangic": Vector2(5, 128), "cayir": Vector2(-10, 40), "gol": Vector2(25, 15),
	"orman": Vector2(55, -18), "dag": Vector2(-58, -86), "daglar": Vector2(-58, -86), "volkan": Vector2(70, -55),
	"ates_dagi": Vector2(70, -55), "kanyon": Vector2(-98, 42), "col": Vector2(-55, 102), "kristal": Vector2(108, 42),
}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.06, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	# telefon klavyesi ekranın altını kapattığı için kutu üstte durur
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.03, 0.11, 0.96)
	sb.border_color = Color("#b07bff")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -560
	panel.offset_right = 560
	panel.offset_top = 12
	add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	vb.add_child(top)
	var t: Label = hud._label("GM Komutları", 24, Color("#d9b8ff"))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	for q in [["Barış", "/baris"], ["Ölümsüz", "/olumsuz"], ["Uçuş", "/ucus"], ["Koşu", "/kos"], ["Can", "/can"], ["Donma", "/donma"], ["Yardım", "/yardim"]]:
		var qb := _b(q[0], Color("#3a4152"), 96)
		var cmd: String = q[1]
		qb.pressed.connect(func(): run(cmd))
		top.add_child(qb)
	var cb := _b("Kapat", Color("#8a3a3a"), 96)
	cb.pressed.connect(close)
	top.add_child(cb)
	log_lbl = RichTextLabel.new()
	log_lbl.bbcode_enabled = true
	log_lbl.scroll_following = true
	log_lbl.custom_minimum_size = Vector2(1090, 250)
	log_lbl.add_theme_font_size_override("normal_font_size", 18)
	vb.add_child(log_lbl)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	edit = LineEdit.new()
	edit.placeholder_text = "/komut yaz… (ör. /tp orman)"
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size = Vector2(0, 58)
	edit.add_theme_font_size_override("font_size", 24)
	edit.text_submitted.connect(func(_t): _send())
	row.add_child(edit)
	var up := _b("↑", Color("#3a4152"), 64)
	up.pressed.connect(_last)
	row.add_child(up)
	var send := _b("Gönder", Color("#7b3fe4"), 150)
	send.pressed.connect(_send)
	row.add_child(send)
	_out("[color=#b8a2ff]Komut yaz ve Gönder'e bas. Bütün komutlar için /yardim[/color]")
	_out("Barış modu: %s" % ("Açık (yaratıklar saldırmaz)" if g.peace else "Kapalı"))


func _b(t: String, col: Color, w: float) -> Button:
	var b: Button = hud._button(t, 18, col)
	b.custom_minimum_size = Vector2(w, 54)
	return b


func open() -> void:
	show()
	edit.text = ""
	edit.grab_focus()


func close() -> void:
	hide()
	edit.release_focus()
	DisplayServer.virtual_keyboard_hide()


func _last() -> void:
	if not history.is_empty():
		edit.text = history[-1]
		edit.caret_column = edit.text.length()
		edit.grab_focus()


func _send() -> void:
	var line := edit.text.strip_edges()
	edit.text = ""
	if line == "":
		return
	history.append(line)
	run(line)
	if visible:
		edit.grab_focus()


func _out(t: String) -> void:
	lines.append(t)
	if lines.size() > 80:
		lines.remove_at(0)
	log_lbl.text = "\n".join(lines)

func _ok(t: String) -> void:
	_out("[color=#8dff9e]" + t + "[/color]")

func _bad(t: String) -> void:
	_out("[color=#ff9a9a]" + t + "[/color]")


## Türkçe harfleri sadeleştirir: "Çöl" -> "col"
static func norm(s: String) -> String:
	s = s.strip_edges().to_lower()
	var m := {"ç": "c", "ğ": "g", "ı": "i", "İ": "i", "ö": "o", "ş": "s", "ü": "u", "â": "a", " ": "_", "-": "_"}
	for k in m:
		s = s.replace(k, m[k])
	return s


func _int(args: Array, i: int, def: int) -> int:
	return int(args[i]) if args.size() > i and str(args[i]).is_valid_int() else def


## Bir komutu çalıştırır.
func run(line: String) -> void:
	_out("[color=#ffd23f]> " + line.replace("[", "(") + "[/color]")
	var parts := line.strip_edges().trim_prefix("/").split(" ", false)
	if parts.is_empty():
		return
	var cmd := norm(parts[0])
	var args: Array = []
	for i in range(1, parts.size()):
		args.append(parts[i])
	if not g.is_loaded or g.paused_world:
		if not cmd in ["yardim", "help", "donma", "temizekran", "baris", "fps"]:
			_bad("Önce oyunu başlat (Devam Et / Yeni Oyun).")
			return
	match cmd:
		"yardim", "help", "komutlar":
			for e in HELP:
				_out("[color=#d9b8ff]%s[/color]  —  %s" % [e[0], e[1]])
		"baris", "barış":
			g.peace = not g.peace
			g.save_settings()
			if g.peace:
				for a in g.animals:
					if not a.tamed and a.state in ["saldir", "baskin"]:
						a.state = "gez"
						a.raid = false
						a.prey = null
			_ok("Barış modu: %s" % ("Açık — yaratıklar saldırmaz, vurunca kaçar, baskın olmaz" if g.peace else "Kapalı — yaratıklar yine saldırgan"))
		"olumsuz", "olumsuzluk", "god":
			g.god = not g.god
			_ok("Ölümsüzlük: %s" % ("Açık" if g.god else "Kapalı"))
		"can", "doldur":
			g.hp = g.maxhp
			g.stamina = g.maxst
			g.food = 100.0
			g.water = 100.0
			_ok("Can, enerji, açlık ve su dolduruldu.")
		"hiz":
			g.gm_speed = clampf(float(args[0]), 0.5, 10.0) if args.size() > 0 and str(args[0]).is_valid_float() else (1.0 if g.gm_speed > 1.0 else 3.0)
			_ok("Yürüme hızı: x%.1f" % g.gm_speed)
		"ucus", "uc", "ucma":
			g.gm_fly = not g.gm_fly
			if g.gm_fly:
				if not g.flying:
					g.toggle_fly()
				_ok("Uçma modu: Açık — havadasın. İnmek/kalkmak için 'Uç/İn' düğmesi ya da J.")
			else:
				if g.flying and not g.jetpak:
					g.flying = false
					g.player.flying = false
					var p: Vector2 = g._safe_land_near(g.player_flat())
					g.player.position = Vector3(p.x, g.ground_y(p.x, p.y), p.y)
				_ok("Uçma modu: Kapalı")
		"kos", "kosu", "kosma":
			g.gm_run = not g.gm_run
			_ok("Koşma modu: %s" % ("Açık — hep koşarsın, enerji bitmez" if g.gm_run else "Kapalı"))
		"tp", "isinlan":
			_tp(args)
		"nerede", "konum":
			var p: Vector2 = g.player_flat()
			_ok("%s  ·  x %d  z %d  ·  yükseklik %.1f" % [g.terrain.region_name(p.x, p.y), int(p.x), int(p.y), g.terrain.height(p.x, p.y)])
		"seviye", "lv":
			var n := clampi(_int(args, 0, g.level), 1, 150)
			while g.level < n:
				g.gain_xp(g.xp_need() - g.xp)
			_ok("Seviyen: %d  (stat puanı: %d)" % [g.level, g.stat_pts])
		"puan":
			g.stat_pts += clampi(_int(args, 0, 10), 1, 500)
			_ok("Stat puanı: %d (Üret/Çanta > Statlar)" % g.stat_pts)
		"ver":
			if args.is_empty():
				_bad("Kullanım: /ver <eşya> [adet]  —  kodlar için /esyalar")
				return
			var id := _item_id(str(args[0]))
			if id == "":
				_bad("Böyle bir eşya yok: %s  —  /esyalar yaz." % args[0])
				return
			var n := clampi(_int(args, 1, 10), 1, 9999)
			g.add_item(id, n)
			_ok("+%d %s" % [n, D.item_name(id)])
		"esyalar", "esya":
			var ks := []
			for k in D.ITEMS:
				ks.append("%s (%s)" % [k, D.ITEMS[k]["name"]])
			_out(", ".join(ks))
		"hepsi":
			var n := clampi(_int(args, 0, 99), 1, 9999)
			for k in D.ITEMS:
				g.add_item(k, n)
			_ok("Her eşyadan %d tane verildi." % n)
		"cag":
			g.era = clampi(_int(args, 0, g.era), 0, D.ERAS.size() - 1)
			hud.show_banner(D.ERAS[g.era]["name"].to_upper())
			_ok("Çağ: " + D.ERAS[g.era]["name"])
		"alet":
			g.tool = clampi(_int(args, 0, g.tool), 0, D.TOOLS.size() - 1)
			g.player.set_tool(g.tool)
			_ok("Alet: %s — kırabildiği: %s" % [D.TOOLS[g.tool], D.TOOL_GUIDE[g.tool]])
		"cagir":
			_summon(args)
		"turler", "tur":
			var ks := []
			for k in D.ANIMALS:
				ks.append("%s (%s)" % [k, D.ANIMALS[k]["name"]])
			_out(", ".join(ks))
		"evcil":
			var best = null
			var bd := 1e9
			for a in g.animals:
				if a.tamed:
					continue
				var d: float = a.flat_pos().distance_to(g.player_flat())
				if d < bd:
					bd = d
					best = a
			if best == null:
				_bad("Yakında yaratık yok.")
				return
			best.tame_pts = best.tame_need
			best.state = "bayil"
			best._become_pet()
			g._tamed(best)
			_ok("%s evcilleşti: %s" % [best.info["name"], best.pet_name])
		"temizle":
			var r := float(_int(args, 0, 40))
			var n := 0
			for a in g.animals.duplicate():
				if not a.tamed and a.flat_pos().distance_to(g.player_flat()) < r:
					g.animals.erase(a)
					a.queue_free()
					n += 1
			_ok("%d yaratık silindi (%d m içinde). Zamanla yeniden doğarlar." % [n, int(r)])
		"gun", "gündüz":
			g.day_t = 0.15
			_ok("Saat: sabah.")
		"gece":
			g.day_t = 0.6
			_ok("Saat: gece.")
		"baskin":
			g._start_raid()
			_ok("Baskın başladı%s." % (" (barış modunda saldırmazlar)" if g.peace else ""))
		"kalite":
			var q := clampi(_int(args, 0, g.quality), 0, 2)
			_ok("Kalite %d — oyun yeniden yükleniyor..." % q)
			g.save_game()
			g.set_quality(q)
		"fps":
			_ok("%d FPS · çizim komutu %d · nesne %d · yaratık %d · kalite %d · hafifletme %d" % [Engine.get_frames_per_second(),
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
				g.animals.size(), g.quality, g.lighten_level])
		"kaydet":
			g.save_game()
			_ok("Kaydedildi.")
		"donma":
			var t := KaraKutu.last_report()
			_ok(t.strip_edges() if t != "" else "Donma kaydı yok.")
		"temizekran", "cls":
			lines.clear()
			log_lbl.text = ""
		_:
			_bad("Bilinmeyen komut: %s  —  /yardim yaz." % cmd)


func _item_id(s: String) -> String:
	var k := norm(s)
	if D.ITEMS.has(k):
		return k
	for id in D.ITEMS:
		if norm(D.ITEMS[id]["name"]) == k or norm(D.ITEMS[id]["name"]).begins_with(k):
			return id
	return ""


func _tp(args: Array) -> void:
	if args.size() >= 2 and str(args[0]).is_valid_float() and str(args[1]).is_valid_float():
		_go(Vector2(float(args[0]), float(args[1])))
		return
	if args.is_empty():
		_bad("Kullanım: /tp <yer>  ya da  /tp <x> <z>  —  yerler için /yardim")
		return
	var k := norm(" ".join(PackedStringArray(args)))
	if PLACES.has(k):
		_go(PLACES[k])
		return
	for isl in g.terrain.islands:
		var nm := norm(isl["name"])
		if nm == k or nm.begins_with(k) or (isl.get("id", "") + "_adasi") == k or isl.get("id", "") == k.trim_suffix("_adasi"):
			_go(isl["c"])
			return
	for n in g.npcs:
		if norm(n["data"]["name"]).contains(k):
			_go(n["pos"] + Vector2(2, 2))
			return
	_bad("Böyle bir yer yok: %s" % k)


func _go(p: Vector2) -> void:
	p = g._safe_land_near(p)
	if g.riding != null:
		g.dismount()
	g.on_boat = false
	g.flying = false
	g.player.flying = false
	g.player.show_boat(false)
	g.player.position = Vector3(p.x, g.ground_y(p.x, p.y), p.y)
	for a in g.animals:
		if a.tamed and a.mode == "takip":
			a.position = g.player.position + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3))
	g._update_cam(1.0)
	_ok("Işınlandın: %s (x %d, z %d)" % [g.terrain.region_name(p.x, p.y), int(p.x), int(p.y)])


func _summon(args: Array) -> void:
	if args.is_empty():
		_bad("Kullanım: /cagir <tür> [adet] [seviye]  —  türler için /turler")
		return
	var k := norm(str(args[0]))
	if not D.ANIMALS.has(k):
		for id in D.ANIMALS:
			if norm(D.ANIMALS[id]["name"]).begins_with(k):
				k = id
				break
	if not D.ANIMALS.has(k):
		_bad("Böyle bir tür yok: %s  —  /turler yaz." % k)
		return
	var n := clampi(_int(args, 1, 1), 1, 10)
	var lv := clampi(_int(args, 2, 10), 1, 150)
	var fwd := Vector2(sin(g.player.rotation.y), cos(g.player.rotation.y))
	for i in n:
		var p: Vector2 = g.player_flat() + fwd * (6.0 + i * 2.0) + Vector2(randf_range(-2, 2), randf_range(-2, 2))
		g._add_animal(k, p, lv)
	_ok("%d × %s (Sv.%d) çağrıldı." % [n, D.ANIMALS[k]["name"], lv])
