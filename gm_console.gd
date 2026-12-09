extends Control
class_name GMConsole
## GM komut kutusu: "/komut" yazılır, sonuç altta görünür. "/yardim" bütün komutları listeler.

var game
var edit: LineEdit
var log_lbl: RichTextLabel
var lines: Array[String] = []
var history: Array[String] = []

const ZONE_ALIAS := {"ada": "ada", "adam": "ada", "cayir": "cayir", "yesil_cayir": "cayir", "orman": "orman", "karanlik_orman": "orman", "dag": "dag", "karli_daglar": "dag", "buzmagara": "buzmagara", "buz_magarasi": "buzmagara",
	"magara": "magara", "sumuk_magarasi": "magara", "magma_magarasi": "magara", "yuva": "yuva", "orumcek_yuvasi": "yuva", "kemik_yuvasi": "yuva"}
const MOB_ALIAS := {"sumuk": "sumuk", "tavsan": "tavsan", "mantar": "mantar", "kaplumbaga": "kaplumbaga",
	"kurt": "kurt", "orumcek": "orumcek", "zmantar": "zmantar", "zehirli_mantar": "zmantar", "zehir": "zmantar",
	"kral_sumuk": "kral_sumuk", "sumuk_kral": "kral_sumuk", "kral": "kral_sumuk", "kralice": "kralice",
	"orumcek_kralice": "kralice",
	"lav": "sumuk", "balcik": "sumuk", "tilki": "tavsan", "golem": "mantar", "run": "kaplumbaga",
	"golge": "kurt", "iskelet": "orumcek", "savasci": "orumcek", "buyucu": "zmantar", "titan": "kral_sumuk",
	"magma": "kral_sumuk", "kemik": "kralice", "kemik_kralice": "kralice"}
const MULTI := ["mute", "unmute", "sustur", "git", "goto", "cek", "bring", "kick", "at"]

const HELP := [
	["/tp <bölge>", "bölgeye ışınlan: cayir, orman, magara, yuva, ada"],
	["/tp <x> <z>", "bu bölgede bir noktaya ışınlan"],
	["/nerede", "bulunduğun yeri yaz"],
	["/seviye <n>", "seviyeni n yap"],
	["/altin <n>", "n altın ekle"],
	["/esya [0-4]", "her bölmeye eşya (4 = efsanevi)"],
	["/iksir", "iksirleri doldur"],
	["/can", "can ve manayı doldur"],
	["/olumsuz  /tekvurus  /hiz  /ucus", "gücü aç/kapat"],
	["/cagir <canavar> [adet]", "canavar çağır (ör. /cagir kralice 2)"],
	["/temizle", "bölgedeki canavarları sil"],
	["/oyuncular", "kayıtlı oyuncuları listele"],
	["/ban <ad> [sebep]", "oyuncuyu yasakla"],
	["/unban <ad>", "yasağı kaldır"],
	["/banlist", "banlı oyuncuları listele"],
	["/mute  /git  /cek  /kick", "çok oyunculu mod gelince çalışacak"],
	["/donma", "son donma kaydını göster"],
	["/temizekran", "bu kutuyu temizle"],
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.06, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	# klavye ekranın altını kapattığı için kutu üstte durur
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
	var t: Label = game._lbl("GM Komutları", 24, Color("#d9b8ff"))
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top.add_child(t)
	var hb := _b("Yardım", Color("#3a4152"), 120)
	hb.pressed.connect(func(): run("/yardim"))
	top.add_child(hb)
	var cb := _b("Kapat", Color("#8a3a3a"), 120)
	cb.pressed.connect(game.close_console)
	top.add_child(cb)
	log_lbl = RichTextLabel.new()
	log_lbl.bbcode_enabled = true
	log_lbl.scroll_following = true
	log_lbl.custom_minimum_size = Vector2(1090, 250)
	log_lbl.add_theme_font_size_override("normal_font_size", 19)
	log_lbl.add_theme_font_size_override("bold_font_size", 19)
	vb.add_child(log_lbl)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)
	edit = LineEdit.new()
	edit.placeholder_text = "/komut yaz… (ör. /tp orman)"
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size = Vector2(0, 58)
	edit.add_theme_font_size_override("font_size", 24)
	edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	edit.text_submitted.connect(func(_t): _send())
	row.add_child(edit)
	var up := _b("↑", Color("#3a4152"), 64)
	up.pressed.connect(_last)
	row.add_child(up)
	var send := _b("Gönder", Color("#7b3fe4"), 150)
	send.pressed.connect(_send)
	row.add_child(send)
	_out("[color=#b8a2ff]Komut yaz ve Gönder'e bas. Bütün komutlar için /yardim[/color]")


func _b(t: String, col: Color, w: float) -> Button:
	var b: Button = game._btn(t, col)
	b.custom_minimum_size = Vector2(w, 54)
	b.add_theme_font_size_override("font_size", 20)
	return b


func open() -> void:
	show()
	edit.text = ""
	edit.grab_focus()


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
	await run(line)
	if visible:
		edit.grab_focus()


func _out(t: String) -> void:
	lines.append(t)
	if lines.size() > 60:
		lines.remove_at(0)
	log_lbl.text = "\n".join(lines)

func _ok(t: String) -> void:
	_out("[color=#8dff9e]" + t + "[/color]")

func _bad(t: String) -> void:
	_out("[color=#ff9a9a]" + t + "[/color]")


static func _norm(s: String) -> String:
	return Online.clean_name(s)


## Bir komutu çalıştırır.
func run(line: String) -> void:
	_out("[color=#ffd23f]> " + line.replace("[", "(") + "[/color]")
	var parts := line.strip_edges().trim_prefix("/").split(" ", false)
	if parts.is_empty():
		return
	var cmd := _norm(parts[0])
	var args: Array = []
	for i in range(1, parts.size()):
		args.append(parts[i])
	var h: Hero = game.hero
	match cmd:
		"yardim", "help", "komutlar":
			for e in HELP:
				_out("[color=#d9b8ff]%s[/color]  —  %s" % [e[0], e[1]])
		"tp", "isinlan":
			_tp(args)
		"donma":
			var t := KaraKutu.last_report()
			if t == "" and FileAccess.file_exists("user://donma_eski.txt"):
				t = FileAccess.get_file_as_string("user://donma_eski.txt")
			_ok(t if t != "" else "Donma kaydı yok.")
		"nerede", "konum", "pos":
			_ok("%s  ·  x %.0f  z %.0f" % [game.ZONES[game.zone]["name"], h.position.x, h.position.z])
		"seviye", "level", "lv":
			if args.is_empty() or not str(args[0]).is_valid_int():
				_bad("Kullanım: /seviye <sayı>")
				return
			var n := clampi(int(args[0]), 1, 99)
			if n < h.level:
				_bad("Seviye düşürülemez (şu an Sv. %d)." % h.level)
				return
			if n > h.level:
				game.gm_level(n - h.level)
			_ok("Seviyen artık %d." % h.level)
		"altin", "gold", "para":
			var n := int(args[0]) if not args.is_empty() and str(args[0]).is_valid_int() else 10000
			h.gold = maxi(0, h.gold + n)
			_ok("%+d altın. Toplam: %d" % [n, h.gold])
		"esya", "item":
			var r := clampi(int(args[0]), 0, 4) if not args.is_empty() and str(args[0]).is_valid_int() else 4
			var n: int = game.gm_items(r)
			if n > 0:
				_ok("%d %s eşya çantana kondu." % [n, Items.RARITY_NAMES[r]])
			else:
				_bad("Çantan dolu!")
		"iksir":
			game.gm_refill()
			_ok("İksirler dolduruldu.")
		"can", "heal", "iyiles":
			h.hp = h.max_hp()
			h.mana = h.max_mana()
			_ok("Can ve mana dolu.")
		"olumsuz", "god":
			_flip("gm_god", "Ölümsüzlük")
		"tekvurus", "tek_vurus", "onehit":
			_flip("gm_oneshot", "Tek vuruş")
		"hiz", "speed", "hizli":
			_flip("gm_fast", "Hızlı koşu")
		"ucus", "uc", "fly":
			_flip("fly", "Uçuş")
		"cagir", "spawn", "summon":
			_summon(args)
		"temizle", "clear":
			_ok("%d canavar silindi." % game.gm_clear())
		"oyuncular", "players", "liste":
			_out("Oyuncular alınıyor…")
			var res = await Online.players()
			if res is String:
				_bad(res)
			elif res.is_empty():
				_ok("Henüz kayıtlı oyuncu yok.")
			else:
				for p in res:
					_out("• [b]%s[/b]  [color=#9aa4c0](son kayıt %s)[/color]" % [p[0], p[1]])
		"ban", "yasakla":
			if args.is_empty():
				_bad("Kullanım: /ban <kullanıcı adı> [sebep]")
				return
			var reason := " ".join(PackedStringArray(args.slice(1)))
			_out("Banlanıyor…")
			var res: Array = await Online.ban(str(args[0]), reason)
			if res[0]:
				_ok(res[1])
			else:
				_bad(res[1])
		"unban", "yasak_kaldir":
			if args.is_empty():
				_bad("Kullanım: /unban <kullanıcı adı>")
				return
			var res: Array = await Online.unban(str(args[0]))
			if res[0]:
				_ok(res[1])
			else:
				_bad(res[1])
		"banlist", "banlilar", "banlar":
			var res = await Online.ban_list()
			if res is String:
				_bad(res)
			elif res.is_empty():
				_ok("Banlı oyuncu yok.")
			else:
				for p in res:
					_out("• [b]%s[/b]%s" % [p[0], ("  —  " + p[1]) if p[1] != "" else ""])
		"temizekran", "cls":
			lines.clear()
			log_lbl.text = ""
		_:
			if cmd in MULTI:
				_bad("Bu komut çok oyunculu mod gelince çalışacak (şu an oyunda başka oyuncu yok).")
			else:
				_bad("Bilinmeyen komut: %s  —  /yardim yaz." % cmd)


func _flip(key: String, nm: String) -> void:
	var h: Hero = game.hero
	h.set(key, not bool(h.get(key)))
	_ok("%s: %s" % [nm, "Açık" if h.get(key) else "Kapalı"])


func _tp(args: Array) -> void:
	if args.size() >= 2 and str(args[0]).is_valid_float() and str(args[1]).is_valid_float():
		var p := Vector3(float(args[0]), 0, float(args[1]))
		game.gm_teleport_point(p)
		_ok("Işınlandın: x %.0f  z %.0f" % [game.hero.position.x, game.hero.position.z])
		return
	if args.is_empty():
		_bad("Kullanım: /tp <cayir|orman|magara|yuva|ada>  ya da  /tp <x> <z>")
		return
	var z := _norm(" ".join(PackedStringArray(args)))
	if not ZONE_ALIAS.has(z):
		_bad("Böyle bir bölge yok: %s" % z)
		return
	var to: String = ZONE_ALIAS[z]
	if to == game.zone:
		game.gm_teleport_point(game.zone_spawn())
		_ok("Bölgenin başlangıcına ışınlandın.")
		return
	game.close_console()
	game._travel(to)


func _summon(args: Array) -> void:
	if args.is_empty():
		_bad("Kullanım: /cagir <canavar> [adet]  —  sumuk, tavsan, mantar, kaplumbaga, kurt, orumcek, zmantar, kral_sumuk, kralice")
		return
	var k := _norm(str(args[0]))
	if not MOB_ALIAS.has(k):
		_bad("Böyle bir canavar yok: %s" % k)
		return
	var n := clampi(int(args[1]), 1, 10) if args.size() > 1 and str(args[1]).is_valid_int() else 1
	for i in n:
		game.gm_summon(MOB_ALIAS[k], i)
	_ok("%d × %s çağrıldı." % [n, Monster.NAMES[MOB_ALIAS[k]]])
