extends RefCounted
class_name Items
## Eşya sistemi: eşya üretme, nadirlik, isimler ve simgeler.

const SLOTS := ["silah", "kask", "zirh", "eldiven", "ayakkabi", "kolye", "yuzuk"]
const SLOT_NAMES := {"silah": "Silah", "kask": "Kask", "zirh": "Zırh", "eldiven": "Eldiven", "ayakkabi": "Ayakkabı", "kolye": "Kolye", "yuzuk": "Yüzük"}
const RARITY_NAMES := ["Sıradan", "Sağlam", "Nadir", "Destansı", "Efsanevi"]
const RARITY_COLORS := [Color("#b8bcc4"), Color("#5fd35f"), Color("#4aa3ff"), Color("#c46bff"), Color("#ff9a2e")]
const RARITY_MULT := [1.0, 1.35, 1.8, 2.5, 3.5]
const STAT_ORDER := ["atk", "def", "hp", "crit", "spd"]
const STAT_NAMES := {"atk": "Saldırı", "def": "Savunma", "hp": "Can", "crit": "Kritik %", "spd": "Hız %"}

# Seviye 1-3, 4-6, 7+ için temel isimler
const BASE_NAMES := {
	"silah": ["Tahta Kılıç", "Demir Kılıç", "Çelik Kılıç"],
	"kask": ["Deri Başlık", "Demir Miğfer", "Çelik Miğfer"],
	"zirh": ["Kumaş Yelek", "Zincir Zırh", "Plaka Zırh"],
	"eldiven": ["Deri Eldiven", "Perçinli Eldiven", "Çelik Eldiven"],
	"ayakkabi": ["Deri Çizme", "Gezgin Çizmesi", "Rüzgar Çizmesi"],
	"kolye": ["Bakır Kolye", "Gümüş Kolye", "Altın Kolye"],
	"yuzuk": ["Bakır Yüzük", "Gümüş Yüzük", "Altın Yüzük"],
}
const LEGEND_NAMES := {
	"silah": "Güneş Kılıcı", "kask": "Ejder Miğferi", "zirh": "Yıldız Zırhı", "eldiven": "Dev Yumruğu",
	"ayakkabi": "Şimşek Çizmesi", "kolye": "Anka Kolyesi", "yuzuk": "Zaman Yüzüğü",
}


## Oyuncunun sınıfı: düşen silahların ismi buna göre (Kılıç, Asa, Hançer, Değnek).
static var weapon_cls := "savasci"


static func rarity_color(r: int) -> Color:
	return RARITY_COLORS[clampi(r, 0, 4)]


## Yaratık öldüğünde rastgele bir eşya üretir.
static func roll(lvl: int, elite: bool) -> Dictionary:
	var w: Array = [0.0, 45.0, 35.0, 15.0, 5.0] if elite else [62.0, 26.0, 9.0, 2.6, 0.4]
	var total := 0.0
	for x in w:
		total += x
	var pick := randf() * total
	var r := 0
	for i in w.size():
		pick -= w[i]
		if pick <= 0.0:
			r = i
			break
	var it := make(SLOTS.pick_random(), lvl, r)
	set_plus(it, 1 + rand_plus([40, 28, 18, 9, 5]))   # yaratıktan +1..+5
	return it


const RARITY_VALUE := [1.0, 2.5, 6.0, 15.0, 40.0]

## Eşyanın dükkâna satış fiyatı.
static func sell_price(it: Dictionary) -> int:
	var pl := int(it.get("plus", 0))
	return int((4.0 + float(it["lvl"]) * 2.0) * RARITY_VALUE[clampi(int(it["rarity"]), 0, 4)] * (1.0 + 0.25 * pl + 0.1 * pl * pl))


# ---------- Artı basma (yükseltme) ----------
const PLUS_MAX := 9
## +N olmak için başarı şansı (%). +4'e kadar kesin; sonrası büyülü küreye kalmış.
const PLUS_CHANCE := {1: 100, 2: 100, 3: 100, 4: 100, 5: 70, 6: 50, 7: 20, 8: 10, 9: 5}
const PLUS_STEP := 0.10   # her artı özellikleri %10 yükseltir
## Kağıt fiyatları (eşya kalitesine göre): Sıradan, Sağlam, Nadir, Destansı, Efsanevi
const SCROLL_PRICE := [100, 400, 1200, 3000, 8000]
const SCROLL_NAMES := ["Sıradan Artı Kağıdı", "Sağlam Artı Kağıdı", "Nadir Artı Kağıdı", "Destansı Artı Kağıdı", "Efsanevi Artı Kağıdı"]

## Şans Taşı: kağıdın yanına konur, +5 ve sonrası basmalarda başarıyı artırır.
const LUCK_KEY := "sans_tasi"
const LUCK_BONUS := 10      # yüzde puanı (ör. %50 → %60)
const LUCK_PRICE := 2000

static func scroll_key(r: int) -> String:
	return "kagit_%d" % clampi(r, 0, 4)

## Eşyanın artısını ayarlar: özellikleri ve adı buna göre yeniden hesaplanır.
static func set_plus(it: Dictionary, p: int) -> void:
	p = clampi(p, 0, PLUS_MAX)
	if not it.has("base"):
		it["base"] = (it["stats"] as Dictionary).duplicate()
	if not it.has("bname"):
		it["bname"] = str(it["name"])
	var st := {}
	for k in it["base"]:
		st[k] = maxi(1, roundi(float(it["base"][k]) * (1.0 + PLUS_STEP * p)))
	it["stats"] = st
	it["plus"] = p
	it["name"] = ("+%d " % p if p > 0 else "") + str(it["bname"])

## Ağırlıklı rastgele artı (ağırlıklar 0'dan başlar).
static func rand_plus(w: Array) -> int:
	var total := 0.0
	for x in w:
		total += float(x)
	var pick := randf() * total
	for i in w.size():
		pick -= float(w[i])
		if pick <= 0.0:
			return i
	return 0

## Dükkândan alış fiyatı (satışın 4 katı).
static func buy_price(it: Dictionary) -> int:
	return sell_price(it) * 4

## Dükkân için eşya: çoğu Sıradan/Sağlam, bazen Nadir. Seviye her zaman düşük (1-10).
static func roll_shop(lvl: int) -> Dictionary:
	var x := randf() * 100.0
	var r := 0 if x < 50.0 else (1 if x < 85.0 else 2)   # Sıradan, Sağlam, bazen Nadir
	var it := make(SLOTS.pick_random(), lvl, r)
	set_plus(it, rand_plus([35, 25, 18, 12, 7, 3]))   # tüccarda en fazla +5
	return it


## Boss ödülü: en az Nadir.
static func roll_boss(lvl: int) -> Dictionary:
	var x := randf() * 100.0
	var r := 2 if x < 45.0 else (3 if x < 85.0 else 4)
	var it := make(SLOTS.pick_random(), lvl, r)
	set_plus(it, 1 + rand_plus([30, 28, 20, 14, 8]))
	return it


static func make(slot: String, lvl: int, r: int) -> Dictionary:
	var L := float(lvl)
	var m: float = RARITY_MULT[r]
	var st := {}
	match slot:
		"silah":
			st["atk"] = 3.0 + L * 2.0
		"kask":
			st["def"] = 1.0 + L * 0.8
			st["hp"] = 5.0 + L * 4.0
		"zirh":
			st["def"] = 2.0 + L * 1.4
			st["hp"] = 8.0 + L * 6.0
		"eldiven":
			st["def"] = 0.5 + L * 0.5
			st["crit"] = 2.0
		"ayakkabi":
			st["def"] = 0.5 + L * 0.5
			st["spd"] = 4.0
		"kolye":
			st["hp"] = 10.0 + L * 8.0
		"yuzuk":
			st["atk"] = 1.0 + L * 1.0
			st["crit"] = 2.0
	for k in st.keys():
		var km := pow(m, 0.6) if (k == "crit" or k == "spd") else m
		st[k] = float(st[k]) * km * randf_range(0.9, 1.1)
	# nadir ve üstü eşyalara ek özellikler
	for i in maxi(0, r - 1):
		var k: String = STAT_ORDER.pick_random()
		var base: float = {"atk": 1.0 + L * 0.6, "def": 1.0 + L * 0.5, "hp": 5.0 + L * 3.0, "crit": 2.0, "spd": 3.0}[k]
		st[k] = float(st.get(k, 0.0)) + base * m * 0.5
	for k in st.keys():
		st[k] = maxi(1, roundi(st[k]))
	var tier := 0 if lvl <= 3 else (1 if lvl <= 6 else 2)
	var nm: String = LEGEND_NAMES[slot] if r == 4 else BASE_NAMES[slot][tier]
	if slot == "silah" and Classes.WEAPON_NAMES.has(weapon_cls):
		nm = Classes.WEAPON_NAMES[weapon_cls][3 if r == 4 else tier]
	return {"slot": slot, "name": nm, "rarity": r, "lvl": lvl, "stats": st}


## Bir bölmenin simgesini çizer (ItemSlot'un _draw'ı içinden çağrılır).
static func draw_icon(ci: CanvasItem, slot: String, c: Vector2, s: float, col: Color) -> void:
	match slot:
		"silah":
			ci.draw_line(c + Vector2(-0.55, 0.55) * s, c + Vector2(0.9, -0.9) * s, col, s * 0.24)
			ci.draw_line(c + Vector2(-0.8, 0.1) * s, c + Vector2(-0.1, 0.8) * s, col, s * 0.2)
			ci.draw_line(c + Vector2(-0.55, 0.55) * s, c + Vector2(-0.9, 0.9) * s, col.darkened(0.35), s * 0.22)
		"kask":
			var pts := PackedVector2Array()
			for i in 13:
				var a := PI + float(i) / 12.0 * PI
				pts.append(c + Vector2(cos(a), sin(a) * 1.05) * s + Vector2(0, s * 0.35))
			ci.draw_colored_polygon(pts, col)
			ci.draw_rect(Rect2(c + Vector2(-1.1, 0.3) * s, Vector2(2.2, 0.3) * s), col.darkened(0.25))
		"zirh":
			var p := [Vector2(-0.7, -0.85), Vector2(-0.28, -0.85), Vector2(0, -0.6), Vector2(0.28, -0.85), Vector2(0.7, -0.85),
				Vector2(1.0, -0.3), Vector2(0.62, -0.15), Vector2(0.62, 0.9), Vector2(-0.62, 0.9), Vector2(-0.62, -0.15), Vector2(-1.0, -0.3)]
			var pts := PackedVector2Array()
			for v in p:
				pts.append(c + v * s)
			ci.draw_colored_polygon(pts, col)
		"eldiven":
			ci.draw_rect(Rect2(c + Vector2(-0.5, -0.45) * s, Vector2(1.0, 1.35) * s), col)
			ci.draw_circle(c + Vector2(-0.62, 0.15) * s, s * 0.26, col)
			for i in 4:
				ci.draw_line(c + Vector2(-0.38 + i * 0.25, -0.4) * s, c + Vector2(-0.38 + i * 0.25, -0.95) * s, col, s * 0.2)
		"ayakkabi":
			var p := [Vector2(-0.45, -0.9), Vector2(0.15, -0.9), Vector2(0.15, 0.25), Vector2(0.95, 0.4), Vector2(0.95, 0.9), Vector2(-0.45, 0.9)]
			var pts := PackedVector2Array()
			for v in p:
				pts.append(c + v * s)
			ci.draw_colored_polygon(pts, col)
		"kolye":
			ci.draw_arc(c + Vector2(0, -0.45) * s, s * 0.75, 0.0, PI, 18, col, s * 0.14, true)
			ci.draw_circle(c + Vector2(0, 0.5) * s, s * 0.3, col)
		"yuzuk":
			ci.draw_arc(c + Vector2(0, 0.2) * s, s * 0.6, 0.0, TAU, 28, col, s * 0.2, true)
			ci.draw_circle(c + Vector2(0, -0.55) * s, s * 0.26, col)
