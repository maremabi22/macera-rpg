extends Node
class_name Island
## Oyuncunun kendi adası: odun/taş toplama, arsalara yapı inşa etme, tarlada ürün yetiştirme,
## ürünleri tüccara satma ve Ustabaşı'nın kolay görevleri.
## Ürünler gerçek zamanla büyür (oyun kapalıyken de).

var game
var st := {}                 # kayıtlı durum (bkz. fresh())

const R := 34.0              # adanın yarıçapı (metre)
const BASE_CAP := 40         # ambarsız depo
const BARN_CAP := 200        # ambarla depo
const MILL_SPEED := 0.75     # değirmen varsa büyüme süresi çarpanı

## Ürünler: ad, büyüme süresi (sn), tohum fiyatı, hasatta kaç tane, 1 tanesinin satış fiyatı, renkler
const CROPS := {
	"patates": {"name": "Patates", "time": 120, "seed": 4, "yield": 3, "price": 8, "col": Color("#c9a063"), "leaf": Color("#4f9a3a"), "shape": "low"},
	"havuc": {"name": "Havuç", "time": 240, "seed": 8, "yield": 3, "price": 14, "col": Color("#f08a24"), "leaf": Color("#5fb83f"), "shape": "low"},
	"bugday": {"name": "Buğday", "time": 360, "seed": 10, "yield": 4, "price": 13, "col": Color("#e9c45a"), "leaf": Color("#c9b04a"), "shape": "tall"},
	"domates": {"name": "Domates", "time": 600, "seed": 20, "yield": 4, "price": 25, "col": Color("#e0402e"), "leaf": Color("#3f8f35"), "shape": "bush"},
	"misir": {"name": "Mısır", "time": 900, "seed": 25, "yield": 5, "price": 28, "col": Color("#f4d23a"), "leaf": Color("#6fae3a"), "shape": "tall"},
	"kabak": {"name": "Kabak", "time": 1500, "seed": 50, "yield": 2, "price": 120, "col": Color("#ef8a1e"), "leaf": Color("#3f8a33"), "shape": "big"},
	"cilek": {"name": "Çilek", "time": 2400, "seed": 70, "yield": 6, "price": 55, "col": Color("#ff3d5a"), "leaf": Color("#3f9a3a"), "shape": "bush"},
}
const CROP_LIST := ["patates", "havuc", "bugday", "domates", "misir", "kabak", "cilek"]

## Arsalar: ad, yer (x, z), yön, bedel, açıklama
const PLOTS := {
	"tarla1": {"name": "Tarla 1", "pos": Vector2(-13, 3), "rot": 0.0, "cost": {"odun": 5, "gold": 20}, "kind": "field",
		"desc": "Ürün ekebileceğin ilk tarlan."},
	"ev": {"name": "Ev", "pos": Vector2(0, -15), "rot": 0.0, "cost": {"odun": 15, "tas": 10, "gold": 150}, "kind": "ev",
		"desc": "Adandaki kendi evin. İçine girebilirsin; içinde eşya sandığın var."},
	"tarla2": {"name": "Tarla 2", "pos": Vector2(-13, 12), "rot": 0.0, "cost": {"odun": 10, "tas": 2, "gold": 60}, "kind": "field",
		"desc": "İkinci tarla: aynı anda iki ürün yetiştir."},
	"bahce": {"name": "Çiçek Bahçesi", "pos": Vector2(-8, -9), "rot": 0.0, "cost": {"odun": 10, "tas": 6, "gold": 120}, "kind": "bahce",
		"desc": "Çiçekler, çitler, fenerler ve bir bank."},
	"ambar": {"name": "Ambar", "pos": Vector2(17, -12), "rot": -0.5, "cost": {"odun": 25, "tas": 15, "gold": 400}, "kind": "ambar",
		"desc": "Depon 40 üründen 200 ürüne çıkar."},
	"tarla3": {"name": "Tarla 3", "pos": Vector2(13, 3), "rot": 0.0, "cost": {"odun": 15, "tas": 5, "gold": 150}, "kind": "field",
		"desc": "Üçüncü tarla."},
	"degirmen": {"name": "Yel Değirmeni", "pos": Vector2(-19, -12), "rot": 0.6, "cost": {"odun": 30, "tas": 25, "gold": 600}, "kind": "degirmen",
		"desc": "Bütün ürünler %25 daha hızlı büyür."},
	"tarla4": {"name": "Tarla 4", "pos": Vector2(13, 12), "rot": 0.0, "cost": {"odun": 20, "tas": 8, "gold": 250}, "kind": "field",
		"desc": "Dördüncü tarla."},
	"pazar": {"name": "İskele ve Pazar Tezgâhı", "pos": Vector2(10, 25), "rot": PI, "cost": {"odun": 20, "tas": 15, "gold": 500}, "kind": "pazar",
		"desc": "Adanda kendi tezgâhın: ürünlerini köye gitmeden satarsın."},
}
const PLOT_ORDER := ["tarla1", "ev", "tarla2", "bahce", "ambar", "tarla3", "degirmen", "tarla4", "pazar"]

## Ustabaşı'nın görevleri (sırayla). type: gather / build / plant / harvest / sell / earn
const QUESTS := [
	{"title": "Adana hoş geldin", "text": "Burası artık senin adan! İşe ağaç keserek başlayalım. Ağaçlara Saldır düğmesiyle vurursan odun düşer.",
		"type": "gather", "target": "odun", "count": 5, "goal": "Odun topla", "reward": {"gold": 30, "plots": ["tarla1"]}},
	{"title": "İlk tarlan", "text": "Güzel! Şimdi işaretli arsaya git ve ilk tarlanı inşa et.",
		"type": "build", "target": "tarla1", "count": 1, "goal": "Tarla 1'i inşa et", "reward": {"gold": 20, "crops": ["patates"]}},
	{"title": "Patates zamanı", "text": "Tarlaya git ve patates ek. Tohumu ucuz, 2 dakikada yetişir!",
		"type": "plant", "target": "patates", "count": 1, "goal": "Patates ek", "reward": {"gold": 20}},
	{"title": "İlk hasat", "text": "Patatesler yetişince tarlaya gidip hasat et.",
		"type": "harvest", "target": "patates", "count": 3, "goal": "Patates hasat et", "reward": {"gold": 30}},
	{"title": "Pazara git", "text": "Ürünleri satarak para kazanırsın. Köydeki Tüccar'a git, Dükkân'da \"Ürünler\" bölümünden patates sat.",
		"type": "sell", "target": "patates", "count": 3, "goal": "Tüccar'a patates sat", "reward": {"gold": 50, "plots": ["ev"]}},
	{"title": "Taş ocağı", "text": "Ev için taş lazım. Adadaki kayalara vurarak taş topla.",
		"type": "gather", "target": "tas", "count": 10, "goal": "Taş topla", "reward": {"gold": 40}},
	{"title": "Evini kur", "text": "Malzemeler hazırsa evini inşa et. Artık adanın sahibisin!",
		"type": "build", "target": "ev", "count": 1, "goal": "Evini inşa et", "reward": {"gold": 160, "plots": ["tarla2", "bahce"], "crops": ["havuc", "bugday"]}},
	{"title": "Bereketli toprak", "text": "Havuç ve buğday da ekebilirsin. Biraz çiftçilik yap!",
		"type": "harvest", "target": "any", "count": 15, "goal": "Ürün hasat et", "reward": {"gold": 120, "plots": ["ambar"], "crops": ["domates", "misir"]}},
	{"title": "Güzel bir bahçe", "text": "Evinin yanına bir çiçek bahçesi yap.",
		"type": "build", "target": "bahce", "count": 1, "goal": "Bahçeyi inşa et", "reward": {"gold": 80}},
	{"title": "Büyük ambar", "text": "Ürünlerin depoya sığmıyor mu? Bir ambar kur, çok daha fazla ürün saklarsın.",
		"type": "build", "target": "ambar", "count": 1, "goal": "Ambar inşa et", "reward": {"gold": 150, "plots": ["tarla3", "degirmen"]}},
	{"title": "Rüzgârın gücü", "text": "Bir yel değirmeni ürünlerin daha hızlı büyümesini sağlar.",
		"type": "build", "target": "degirmen", "count": 1, "goal": "Yel değirmeni inşa et", "reward": {"gold": 200, "plots": ["tarla4", "pazar"]}},
	{"title": "Kendi pazarın", "text": "Adanın kıyısına bir iskele ve pazar tezgâhı kur. Köye gitmeden satış yaparsın!",
		"type": "build", "target": "pazar", "count": 1, "goal": "Pazar tezgâhını inşa et", "reward": {"gold": 250, "crops": ["kabak", "cilek"]}},
	{"title": "Usta çiftçi", "text": "Son görev: ürün satarak toplam 2000 altın kazan. Kabak ve çilek çok değerli!",
		"type": "earn", "target": "any", "count": 2000, "goal": "Ürün satarak altın kazan", "reward": {"gold": 1000}},
]
const RES_NAMES := {"odun": "Odun", "tas": "Taş", "gold": "Altın"}

# çalışırken
var plot_nodes := {}         # arsa → kurulmuş düğüm ya da arsa işareti
var crop_nodes := {}         # tarla → bitkiler düğümü
var field_lbls := {}         # tarla → üstündeki yazı
var resources: Array = []    # {"node", "stump", "pos", "kind", "hits", "regrow"}
var _t := 0.0


static func fresh() -> Dictionary:
	return {"res": {"odun": 0, "tas": 0}, "built": [], "unlocked": [], "crops": [], "fields": {}, "store": {},
		"q": 0, "qa": false, "qp": 0, "earned": 0, "visited": false, "stash": [], "chests": 1, "v2": true}

## Evdeki sandık: her sandık 20 eşya alır; fazlası Tüccar'dan alınır.
const CHEST_SLOTS := 20
const CHEST_MAX := 5
const CHEST_PRICE := 3000
# ev: içine girilebilen kulübe (yerel ölçüler: genişlik x, derinlik z; kapı +z yüzünde)
const HOUSE_W := 9.0
const HOUSE_D := 7.0
var house_roof: Node3D = null
var house_front: Node3D = null
var chest_nodes: Array = []


func load_state(d: Dictionary) -> void:
	st = fresh()
	var old_v2 := d.has("v2")
	for k in d:
		st[k] = d[k]
	if not old_v2:   # eski kayıt: kuyu ve "Su lazım" görevi kaldırıldı
		var q := int(st["q"])
		if q > 7:
			st["q"] = q - 1
		elif q == 7:
			st["qp"] = 0
		if q >= 7 and not ("bahce" in st["unlocked"]):
			st["unlocked"].append("bahce")
		st["built"].erase("kuyu")
		st["unlocked"].erase("kuyu")
		st["v2"] = true
	st["stash"] = Array(st.get("stash", []))
	st["chests"] = clampi(int(st.get("chests", 1)), 1, CHEST_MAX)


func stash_cap() -> int:
	return CHEST_SLOTS * int(st["chests"])


static func now() -> float:
	return Time.get_unix_time_from_system()


# ---------------- Durum soruları ----------------
func built(id: String) -> bool:
	return id in st["built"]

func unlocked(id: String) -> bool:
	return id in st["unlocked"] or built(id)

func cap() -> int:
	return BARN_CAP if built("ambar") else BASE_CAP

func stored() -> int:
	var n := 0
	for k in st["store"]:
		n += int(st["store"][k])
	return n

func grow_time(crop: String) -> float:
	return float(CROPS[crop]["time"]) * (MILL_SPEED if built("degirmen") else 1.0)

## Tarlanın durumu: [ürün, ilerleme 0–1] (boşsa ["", 0])
func field_state(id: String) -> Array:
	var f = st["fields"].get(id)
	if f == null or str(f.get("c", "")) == "":
		return ["", 0.0]
	var c := str(f["c"])
	return [c, clampf((now() - float(f["t"])) / grow_time(c), 0.0, 1.0)]

func quest() -> Dictionary:
	return QUESTS[int(st["q"])] if int(st["q"]) < QUESTS.size() else {}


static func fmt_time(s: float) -> String:
	var t := maxi(0, ceili(s))
	if t >= 3600:
		return "%d sa %d dk" % [t / 3600, (t % 3600) / 60]
	return "%d:%02d" % [t / 60, t % 60]

static func cost_text(cost: Dictionary, have: Dictionary) -> String:
	var parts: Array = []
	for k in ["odun", "tas", "gold"]:
		if cost.has(k):
			var ok := int(have.get(k, 0)) >= int(cost[k])
			parts.append("[color=%s]%d %s[/color]" % ["#9dff8a" if ok else "#ff8a8a", int(cost[k]), RES_NAMES[k]])
	return "  ·  ".join(parts)


func _have() -> Dictionary:
	return {"odun": int(st["res"]["odun"]), "tas": int(st["res"]["tas"]), "gold": game.hero.gold}

func can_pay(cost: Dictionary) -> bool:
	var h := _have()
	for k in cost:
		if int(h.get(k, 0)) < int(cost[k]):
			return false
	return true


# ---------------- Dünyayı kurma ----------------
func build_world(world: Node3D) -> void:
	house_roof = null
	house_front = null
	chest_nodes.clear()
	plot_nodes.clear()
	crop_nodes.clear()
	field_lbls.clear()
	resources.clear()
	st["visited"] = true
	var z: Dictionary = game.ZONES["ada"]
	# deniz
	var sea := PlaneMesh.new()
	sea.size = Vector2(700, 700)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color("#2f86c4")
	sm.roughness = 0.15
	sm.metallic = 0.2
	var sea_i := MeshInstance3D.new()
	sea_i.mesh = sea
	sea_i.material_override = sm
	sea_i.position.y = -0.55
	sea_i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(sea_i)
	# kumsal
	var beach := CylinderMesh.new()
	beach.top_radius = R + 3.0
	beach.bottom_radius = R + 6.0
	beach.height = 1.0
	beach.radial_segments = 64
	game._inst(beach, Color("#cdb47a"), Vector3(0, -0.62, 0), world).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# çimenli ada (zemin shader'ı: yollar ve meydan)
	var segs: Array = [[Vector2(0, 33), Vector2(0, -12), 1.6], [Vector2(-13, 7.5), Vector2(13, 7.5), 1.3],
		[Vector2(0, 2), Vector2(-19, -12), 1.2], [Vector2(0, 2), Vector2(17, -12), 1.2], [Vector2(3, 26), Vector2(10, 25), 1.2]]
	var top := CylinderMesh.new()
	top.top_radius = R
	top.bottom_radius = R + 2.5
	top.height = 1.2
	top.radial_segments = 64
	var ti := MeshInstance3D.new()
	ti.mesh = top
	ti.material_override = Decor.ground_mat(z, segs, [[Vector2(0, 2), 5.0]], 0.0, 0)
	ti.position.y = -0.6
	ti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(ti)
	# yürünebilir alan: ada + iskele
	game.walk.append(["c", Vector2.ZERO, R - 1.2])
	game.walk.append(["s", Vector2(0, R - 3.0), Vector2(0, 41.5), 1.1])
	_dock(world, Vector3(0, 0, R - 1.5), 9.0, 0.0)
	_boat(world, Vector3(2.4, -0.25, 40.5), 0.1)
	game._npc("kayikci", Vector3(-2.3, 0, 30.5), 0.3)
	game._npc("ustabasi", Vector3(3.6, 0, 27.0), -0.4)
	# ağaçlar ve kayalar (kesilebilir, sonra yeniden çıkar)
	var tree_spots := [0.55, 0.85, 1.25, 1.6, 2.0, 2.35, 3.0, 3.4, 3.9, 4.35, 4.75, 5.3, 5.7]
	for i in tree_spots.size():
		var a: float = tree_spots[i]
		var r := 27.5 + (i % 3) * 1.6
		_add_resource(world, "odun", Vector2(sin(a), cos(a)) * r, i)
	var rock_spots := [[Vector2(-24, 14), 0], [Vector2(24, 15), 1], [Vector2(-6, -27), 2], [Vector2(8, -26), 3], [Vector2(-27, -2), 4], [Vector2(27, -1), 0]]
	for rs in rock_spots:
		_add_resource(world, "tas", rs[0], rs[1])
	# arsalar
	for id in PLOT_ORDER:
		_refresh_plot(id)
	# süs: fenerler ve çiçekler
	for p in [Vector3(-2.2, 0, 22), Vector3(2.2, 0, 15), Vector3(-2.2, 0, 8)]:
		Decor.place(world, "post_lantern", p, PI / 2, 1.0)
		game._add_obstacle(Vector2(p.x, p.z), 0.3)


func _dock(world: Node3D, start: Vector3, length: float, rot: float) -> void:
	var g := Node3D.new()
	g.position = start
	g.rotation.y = rot
	world.add_child(g)
	var wood := Color("#9a6a3a")
	var n := int(length / 0.6)
	for i in n:
		var p: MeshInstance3D = game._inst(game._box(Vector3(2.3, 0.12, 0.5)), wood if i % 2 == 0 else wood.darkened(0.1), Vector3(0, 0.05, i * 0.6), g)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(0, n, 3):
		for sx in [-1.05, 1.05]:
			var post := CylinderMesh.new()
			post.top_radius = 0.09
			post.bottom_radius = 0.1
			post.height = 1.6
			game._inst(post, wood.darkened(0.3), Vector3(sx, -0.3, i * 0.6), g)


func _boat(world: Node3D, pos: Vector3, rot: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = rot
	world.add_child(g)
	var wood := Color("#7a4a26")
	game._inst(game._box(Vector3(1.3, 0.35, 3.2)), wood, Vector3(0, 0.15, 0), g)
	for sx in [-0.62, 0.62]:
		game._inst(game._box(Vector3(0.1, 0.4, 3.3)), wood.lightened(0.15), Vector3(sx, 0.4, 0), g)
	for sz in [-1.6, 1.6]:
		var tip: MeshInstance3D = game._inst(game._box(Vector3(1.25, 0.4, 0.1)), wood.lightened(0.15), Vector3(0, 0.4, sz), g)
		tip.scale.x = 0.8
	game._inst(game._box(Vector3(1.2, 0.08, 0.35)), wood.lightened(0.25), Vector3(0, 0.45, 0.4), g)
	var oar: MeshInstance3D = game._inst(game._box(Vector3(0.06, 0.06, 2.0)), Color("#c9a06a"), Vector3(0.5, 0.55, -0.3), g)
	oar.rotation.y = 0.4


func _add_resource(world: Node3D, kind: String, p: Vector2, v: int) -> void:
	var node: Node3D
	var stump: Node3D
	if kind == "odun":
		node = Decor.place(world, ["tree_single_A", "tree_single_B"][v % 2], Vector3(p.x, 0, p.y), randf() * TAU, 5.2 + (v % 3) * 0.4)
		var cm := CylinderMesh.new()
		cm.top_radius = 0.32
		cm.bottom_radius = 0.38
		cm.height = 0.35
		stump = game._inst(cm, Color("#7a5230"), Vector3(p.x, 0.17, p.y), world)
	else:
		node = Decor.place(world, game.ROCKS[v % game.ROCKS.size()], Vector3(p.x, 0, p.y), randf() * TAU, 3.6)
		var sp := SphereMesh.new()
		sp.radius = 0.35
		sp.height = 0.35
		stump = game._inst(sp, Color("#8a8a90"), Vector3(p.x, 0.05, p.y), world)
	stump.visible = false
	game._add_obstacle(p, 0.75)
	resources.append({"node": node, "stump": stump, "pos": p, "kind": kind, "hits": 0, "regrow": 0.0})


# ---------------- Arsalar ve yapılar ----------------
func _plot_pos(id: String) -> Vector3:
	var p: Vector2 = PLOTS[id]["pos"]
	return Vector3(p.x, 0, p.y)


func _refresh_plot(id: String) -> void:
	if plot_nodes.has(id) and is_instance_valid(plot_nodes[id]):
		plot_nodes[id].queue_free()
	plot_nodes.erase(id)
	if built(id):
		plot_nodes[id] = _build_structure(id)
	elif unlocked(id):
		plot_nodes[id] = _plot_marker(id)


## İnşa edilebilir arsa: kazıklar, ip ve tabela.
func _plot_marker(id: String) -> Node3D:
	var g := Node3D.new()
	g.position = _plot_pos(id)
	game.world.add_child(g)
	var half := 3.0 if PLOTS[id]["kind"] == "field" else 2.4
	var rope := Color("#f2d36b")
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		game._inst(game._box(Vector3(0.12, 0.7, 0.12)), Color("#8a5a2b"), Vector3(c.x * half, 0.35, c.y * half), g)
	for s in [-1.0, 1.0]:
		game._inst(game._box(Vector3(half * 2, 0.04, 0.04)), rope, Vector3(0, 0.6, s * half), g)
		game._inst(game._box(Vector3(0.04, 0.04, half * 2)), rope, Vector3(s * half, 0.6, 0), g)
	var glow := MeshInstance3D.new()
	glow.mesh = game._disc(half * 0.9)
	glow.material_override = game._glow_mat(Color(1.0, 0.85, 0.3, 0.18))
	glow.position.y = 0.03
	g.add_child(glow)
	var lbl := _label("Arsa: %s\n[İnşa et]" % PLOTS[id]["name"], Color("#ffe27a"))
	lbl.position = Vector3(0, 1.8, 0)
	g.add_child(lbl)
	return g


func _label(t: String, col: Color) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = t
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 50
	lbl.outline_size = 12
	lbl.pixel_size = 0.0075
	lbl.modulate = col
	lbl.no_depth_test = false
	return lbl


func _build_structure(id: String) -> Node3D:
	var d: Dictionary = PLOTS[id]
	var pos := _plot_pos(id)
	var rot: float = d["rot"]
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = rot
	game.world.add_child(g)
	var p2 := Vector2(pos.x, pos.z)
	match str(d["kind"]):
		"field":
			_field(g, id)
		"ev":
			_cabin(g)
		"bahce":
			_garden(g)
		"ambar":
			game._house(pos, rot, "building_home_B_blue")
			Decor.place(g, "wheelbarrow", Vector3(3.2, 0, 1.0), 0.6, 4.5)
			Decor.place(g, "resource_lumber", Vector3(-3.4, 0, 1.5), 0.2, 4.0)
			game._add_obstacle(p2 + Vector2(-3.4, 1.5).rotated(-rot), 0.8)
			game._add_obstacle(p2 + Vector2(3.2, 1.0).rotated(-rot), 0.6)
		"degirmen":
			var wm := Decor.place(g, "building_windmill_blue", Vector3.ZERO, 0.0, 6.0)
			var fan := wm.find_child("building_windmill_top_fan_blue", true, false) as Node3D
			if fan != null:
				game.spinners.append([fan, Vector3(0, 0, 1), 0.8])
			game._add_obstacle(p2, 3.0)
			game.map_houses.append(p2)
		"pazar":
			_dock(game.world, Vector3(pos.x + 4.5, 0, R - 2.0), 6.0, 0.0)
			game._merchant(pos, rot)
	return g


## İçine girilebilen ev: taş temel, ahşap zemin, sıvalı duvarlar, kapı boşluğu, mavi çatı.
## İçeride yatak, masa, halı, fener ve sandıklar. Oyuncu içerideyken çatı ve ön duvar gizlenir.
func _cabin(g: Node3D) -> void:
	var W := HOUSE_W
	var D := HOUSE_D
	var H := 2.8
	var T := 0.3
	var wall := Color("#ecdfc3")
	var wood := Color("#6b4423")
	var floor_c := Color("#a8743f")
	var B := func(size: Vector3, col: Color, pos: Vector3, par: Node3D = g) -> MeshInstance3D:
		return game._inst(game._box(size), col, pos, par)
	B.call(Vector3(W + 0.4, 0.3, D + 0.4), Color("#8d877b"), Vector3(0, 0.05, 0))     # taş temel
	B.call(Vector3(W - 0.1, 0.06, D - 0.1), floor_c, Vector3(0, 0.22, 0))           # ahşap zemin
	for i in 7:   # tahta aralıkları
		B.call(Vector3(W - 0.2, 0.065, 0.03), Color("#7e5430"), Vector3(0, 0.225, -D / 2 + 0.5 + i * 1.0))
	# duvarlar (arka, sol, sağ)
	B.call(Vector3(W, H, T), wall, Vector3(0, H / 2 + 0.2, -D / 2))
	for sx in [-1.0, 1.0]:
		B.call(Vector3(T, H, D), wall, Vector3(sx * W / 2, H / 2 + 0.2, 0))
		# yan pencere
		B.call(Vector3(T + 0.06, 0.9, 1.3), Color("#2c4f7a"), Vector3(sx * W / 2, 1.7, -0.6))
		B.call(Vector3(T + 0.1, 0.12, 1.5), wood, Vector3(sx * W / 2, 1.2, -0.6))
		B.call(Vector3(T + 0.1, 0.12, 1.5), wood, Vector3(sx * W / 2, 2.2, -0.6))
	# ön duvar (kapı boşluğu ortada) — içerideyken gizlenir
	house_front = Node3D.new()
	g.add_child(house_front)
	var gap := 1.3
	var side_w := W / 2 - gap
	for sx in [-1.0, 1.0]:
		B.call(Vector3(side_w, H, T), wall, Vector3(sx * (gap + side_w / 2), H / 2 + 0.2, D / 2), house_front)
		B.call(Vector3(1.1, 0.8, T + 0.06), Color("#2c4f7a"), Vector3(sx * (gap + side_w / 2), 1.7, D / 2), house_front)
		B.call(Vector3(0.14, H, T + 0.08), wood, Vector3(sx * gap, H / 2 + 0.2, D / 2), house_front)   # kapı kasası
	B.call(Vector3(W, 0.7, T), wall, Vector3(0, H - 0.15, D / 2), house_front)                       # kapı üstü
	B.call(Vector3(gap * 2 + 0.2, 0.14, T + 0.08), wood, Vector3(0, H - 0.5, D / 2), house_front)
	# açık kapı kanadı (dışa açık, yolu kapatmaz)
	var door: MeshInstance3D = B.call(Vector3(1.2, 2.1, 0.1), Color("#8a5a2b"), Vector3(-gap - 0.05, 1.25, D / 2 + 0.65))
	door.rotation.y = PI / 2
	# köşe direkleri ve üst kiriş
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		B.call(Vector3(0.36, H + 0.1, 0.36), wood, Vector3(c.x * W / 2, H / 2 + 0.25, c.y * D / 2))
	# çatı — içerideyken gizlenir
	house_roof = Node3D.new()
	g.add_child(house_roof)
	var rise := 2.0
	var run := D / 2 + 0.5
	var slope := sqrt(run * run + rise * rise)
	var ang := atan2(rise, run)
	for sz in [-1.0, 1.0]:
		var r: MeshInstance3D = B.call(Vector3(W + 0.8, 0.2, slope), Color("#3b6fb0"), Vector3(0, H + 0.2 + rise / 2, sz * run / 2), house_roof)
		r.rotation.x = sz * ang
	for sx in [-1.0, 1.0]:   # üçgen alınlıklar
		var pm := PrismMesh.new()
		pm.size = Vector3(D, rise, 0.28)
		var gi: MeshInstance3D = game._inst(pm, wall, Vector3(sx * W / 2, H + 0.2 + rise / 2, 0), house_roof)
		gi.rotation.y = PI / 2
	B.call(Vector3(W + 0.9, 0.22, 0.3), Color("#2c5590"), Vector3(0, H + 0.25 + rise, 0), house_roof)   # mahya
	B.call(Vector3(0.6, 1.4, 0.6), Color("#8d877b"), Vector3(W / 2 - 1.5, H + rise, -1.0), house_roof)  # baca
	# --- iç eşyalar ---
	var y0 := 0.25
	B.call(Vector3(3.2, 0.03, 2.2), Color("#9b2f3a"), Vector3(0, y0 + 0.01, 0.6))      # halı
	B.call(Vector3(2.8, 0.035, 1.8), Color("#d8a84a"), Vector3(0, y0 + 0.015, 0.6))
	# yatak (sol arka)
	var bx := -W / 2 + 1.3
	var bz := -D / 2 + 1.6
	B.call(Vector3(1.6, 0.45, 2.6), wood, Vector3(bx, y0 + 0.22, bz))
	B.call(Vector3(1.45, 0.2, 2.45), Color("#f2efe8"), Vector3(bx, y0 + 0.55, bz))
	B.call(Vector3(1.5, 0.22, 1.5), Color("#3b6fb0"), Vector3(bx, y0 + 0.6, bz + 0.45))
	B.call(Vector3(1.0, 0.2, 0.45), Color("#ffffff"), Vector3(bx, y0 + 0.7, bz - 0.9))
	B.call(Vector3(1.6, 1.0, 0.14), wood, Vector3(bx, y0 + 0.5, bz - 1.3))
	game._add_obstacle(_w2(g, Vector3(bx, 0, bz - 0.5)), 0.85)
	game._add_obstacle(_w2(g, Vector3(bx, 0, bz + 0.6)), 0.85)
	# masa ve tabureler (sağ ön)
	var tx := W / 2 - 1.6
	var tz := 1.3
	B.call(Vector3(1.5, 0.1, 1.0), Color("#8a5a2b"), Vector3(tx, y0 + 0.85, tz))
	for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		B.call(Vector3(0.1, 0.85, 0.1), wood, Vector3(tx + c.x * 0.6, y0 + 0.42, tz + c.y * 0.38))
	B.call(Vector3(0.2, 0.25, 0.2), Color("#e8e0d0"), Vector3(tx - 0.3, y0 + 1.02, tz))    # kupa
	B.call(Vector3(0.45, 0.06, 0.3), Color("#c9a66b"), Vector3(tx + 0.3, y0 + 0.93, tz))   # kitap
	for sz in [-1.0, 1.0]:
		B.call(Vector3(0.45, 0.45, 0.45), Color("#7e5430"), Vector3(tx, y0 + 0.22, tz + sz * 0.95))
	game._add_obstacle(_w2(g, Vector3(tx, 0, tz)), 0.8)
	# raf (sağ duvar)
	for k in 3:
		B.call(Vector3(0.35, 0.06, 1.6), wood, Vector3(W / 2 - 0.35, y0 + 0.9 + k * 0.5, -1.9))
	for k in 4:
		var jar: MeshInstance3D = game._inst(game._cyl(0.09, 0.1, 0.25), [Color("#4cc26b"), Color("#5aa8ff"), Color("#ff6b6b"), Color("#ffd23f")][k], Vector3(W / 2 - 0.35, y0 + 1.06 + (k % 2) * 0.5, -2.4 + k * 0.32), g)
		jar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# sıcak fener ışığı
	var lt := OmniLight3D.new()
	lt.light_color = Color("#ffcf8a")
	lt.light_energy = 1.2
	lt.omni_range = 7.0
	lt.position = Vector3(0, 2.4, 0)
	g.add_child(lt)
	B.call(Vector3(0.25, 0.35, 0.25), Color("#ffd98a"), Vector3(0, H - 0.1, 0)).material_override = game._glow_mat(Color("#ffd98a"))
	# duvar çarpışması: kapı boşluğu hariç duvar boyunca küçük engeller
	var pts: Array[Vector3] = []
	var x := -W / 2
	while x <= W / 2 + 0.01:
		pts.append(Vector3(x, 0, -D / 2))
		if absf(x) >= gap + 0.05:
			pts.append(Vector3(x, 0, D / 2))
		x += 0.5
	var z := -D / 2
	while z <= D / 2 + 0.01:
		pts.append(Vector3(-W / 2, 0, z))
		pts.append(Vector3(W / 2, 0, z))
		z += 0.5
	for p in pts:
		game._add_obstacle(_w2(g, p), 0.32)
	game.map_houses.append(Vector2(g.position.x, g.position.z))
	place_chests(g)


## Sandıkları arka duvar boyunca dizer (sahip olunan sandık sayısı kadar).
func place_chests(g: Node3D = null) -> void:
	if g == null:
		if chest_nodes.is_empty() or not is_instance_valid(chest_nodes[0]):
			return
		g = (chest_nodes[0] as Node3D).get_parent()
	for c in chest_nodes:
		if is_instance_valid(c):
			c.queue_free()
	chest_nodes.clear()
	for i in int(st["chests"]):
		var lp := Vector3(-0.6 + i * 1.1, 0.25, -HOUSE_D / 2 + 0.65)
		var c := _chest(g, lp)
		chest_nodes.append(c)
		game._add_obstacle(_w2(g, lp), 0.42)


func _chest(g: Node3D, lp: Vector3) -> Node3D:
	var c := Node3D.new()
	c.position = lp
	g.add_child(c)
	var B := func(size: Vector3, col: Color, pos: Vector3) -> MeshInstance3D:
		return game._inst(game._box(size), col, pos, c)
	B.call(Vector3(0.9, 0.5, 0.6), Color("#7a4a22"), Vector3(0, 0.25, 0))
	B.call(Vector3(0.94, 0.22, 0.64), Color("#8a5a2b"), Vector3(0, 0.61, 0))
	for sx in [-0.3, 0.3]:   # demir kuşaklar
		B.call(Vector3(0.08, 0.74, 0.66), Color("#3a3a42"), Vector3(sx, 0.37, 0))
	B.call(Vector3(0.96, 0.05, 0.66), Color("#3a3a42"), Vector3(0, 0.5, 0))
	var lock: MeshInstance3D = B.call(Vector3(0.14, 0.18, 0.06), Color("#ffc94a"), Vector3(0, 0.48, 0.33))
	lock.material_override = game._glow_mat(Color("#ffc94a"))
	return c


func _w2(g: Node3D, lp: Vector3) -> Vector2:
	var wp := g.transform * lp
	return Vector2(wp.x, wp.z)


func _field(g: Node3D, id: String) -> void:
	var soil := Color("#6b4a2b")
	game._inst(game._box(Vector3(6.0, 0.14, 6.0)), soil, Vector3(0, 0.07, 0), g).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 3:
		var row: MeshInstance3D = game._inst(game._box(Vector3(5.4, 0.06, 0.9)), soil.darkened(0.18), Vector3(0, 0.16, -2.0 + i * 2.0), g)
		row.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# alçak çit
	for s in [-1.0, 1.0]:
		game._inst(game._box(Vector3(6.4, 0.08, 0.08)), Color("#a8763f"), Vector3(0, 0.45, s * 3.2), g)
		game._inst(game._box(Vector3(0.08, 0.08, 6.4)), Color("#a8763f"), Vector3(s * 3.2, 0.45, 0), g)
	for cx in [-1.0, 0.0, 1.0]:
		for cz in [-1.0, 1.0]:
			game._inst(game._box(Vector3(0.12, 0.65, 0.12)), Color("#8a5a2b"), Vector3(cx * 3.2, 0.32, cz * 3.2), g)
			game._inst(game._box(Vector3(0.12, 0.65, 0.12)), Color("#8a5a2b"), Vector3(cz * 3.2, 0.32, cx * 3.2), g)
	var crops := Node3D.new()
	g.add_child(crops)
	crop_nodes[id] = crops
	var lbl := _label("", Color.WHITE)
	lbl.position = Vector3(0, 2.2, 0)
	g.add_child(lbl)
	field_lbls[id] = lbl
	_draw_crops(id)


## Tarladaki bitkileri ilerlemeye göre çizer (3×3 bitki).
func _draw_crops(id: String) -> void:
	var holder: Node3D = crop_nodes.get(id)
	if holder == null:
		return
	for c in holder.get_children():
		c.queue_free()
	var fs := field_state(id)
	var crop: String = fs[0]
	if crop == "":
		return
	var d: Dictionary = CROPS[crop]
	var k: float = fs[1]
	var ripe := k >= 1.0
	var s := 0.3 + 0.7 * k
	for ix in 3:
		for iz in 3:
			var p := Vector3(-2.0 + ix * 2.0, 0.16, -2.0 + iz * 2.0)
			var plant := Node3D.new()
			plant.position = p
			plant.rotation.y = (ix * 3 + iz) * 1.3
			holder.add_child(plant)
			match str(d["shape"]):
				"tall":
					for j in 5:
						var cy := CylinderMesh.new()
						cy.top_radius = 0.03
						cy.bottom_radius = 0.05
						cy.height = 1.3 * s
						var st_i: MeshInstance3D = game._inst(cy, d["leaf"] if not ripe else d["col"], Vector3(cos(j * 1.26) * 0.25, cy.height / 2.0, sin(j * 1.26) * 0.25), plant)
						st_i.rotation.z = 0.12 * cos(j)
						if ripe:
							var ear := CylinderMesh.new()
							ear.top_radius = 0.02
							ear.bottom_radius = 0.09
							ear.height = 0.32
							game._inst(ear, d["col"].lightened(0.1), Vector3(cos(j * 1.26) * 0.25, cy.height + 0.1, sin(j * 1.26) * 0.25), plant)
				_:
					var leaf := SphereMesh.new()
					var big := str(d["shape"]) == "big"
					leaf.radius = (0.42 if big else 0.32) * s
					leaf.height = leaf.radius * (0.9 if str(d["shape"]) == "bush" else 0.6) * 2.0
					game._inst(leaf, d["leaf"], Vector3(0, leaf.radius * 0.6, 0), plant)
					if ripe:
						var n := 1 if big else (3 if str(d["shape"]) == "bush" else 2)
						for j in n:
							var fr := SphereMesh.new()
							fr.radius = 0.38 if big else 0.13
							fr.height = fr.radius * (1.6 if big else 2.0)
							var off := Vector3(0.0, 0.2, 0.45) if big else Vector3(cos(j * 2.1) * 0.3, 0.38, sin(j * 2.1) * 0.3)
							game._inst(fr, d["col"], off, plant)


func _garden(g: Node3D) -> void:
	var cols := [Color("#ff6b8a"), Color("#ffd23f"), Color("#b07bff"), Color("#ffffff"), Color("#ff9a2e")]
	for ix in 7:
		for iz in 3:
			var stem: MeshInstance3D = game._inst(game._box(Vector3(0.05, 0.4, 0.05)), Color("#3f8f35"), Vector3(-2.4 + ix * 0.8, 0.2, -0.8 + iz * 0.8), g)
			stem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var f := SphereMesh.new()
			f.radius = 0.16
			f.height = 0.22
			game._inst(f, cols[(ix + iz * 2) % cols.size()], Vector3(-2.4 + ix * 0.8, 0.45, -0.8 + iz * 0.8), g)
	for s in [-1.0, 1.0]:
		Decor.place(g, "fence_wood_straight", Vector3(s * 1.6, 0, -1.6), 0.0, 3.0)
		Decor.place(g, "lantern_standing", Vector3(s * 3.4, 0, 1.4), 0.0, 1.7)
	# bank
	game._inst(game._box(Vector3(1.8, 0.1, 0.5)), Color("#a8763f"), Vector3(0, 0.45, 1.9), g)
	for sx in [-0.75, 0.75]:
		game._inst(game._box(Vector3(0.1, 0.45, 0.45)), Color("#7a5230"), Vector3(sx, 0.22, 1.9), g)
	game._inst(game._box(Vector3(1.8, 0.45, 0.08)), Color("#a8763f"), Vector3(0, 0.75, 2.12), g)


# ---------------- Her kare ----------------
func tick(dt: float) -> void:
	_t += dt
	if house_roof != null and is_instance_valid(house_roof):
		var lp: Vector3 = (house_roof.get_parent() as Node3D).to_local(game.hero.position)
		var inside := absf(lp.x) < HOUSE_W * 0.5 + 0.3 and absf(lp.z) < HOUSE_D * 0.5 + 0.3
		house_roof.visible = not inside
		house_front.visible = not inside
	for r in resources:
		if float(r["regrow"]) > 0.0:
			r["regrow"] = float(r["regrow"]) - dt
			if float(r["regrow"]) <= 0.0:
				r["hits"] = 0
				(r["node"] as Node3D).visible = true
				r["stump"].visible = false
				var nd: Node3D = r["node"]
				var full: float = r.get("full", 5.0)
				nd.scale = Vector3.ONE * full * 0.2
				var tw := nd.create_tween()
				tw.tween_property(nd, "scale", Vector3.ONE * full, 0.8).set_trans(Tween.TRANS_BACK)
	if _t >= 0.5:
		_t = 0.0
		for id in field_lbls:
			var fs := field_state(id)
			var lbl: Label3D = field_lbls[id]
			var c: String = fs[0]
			if c == "":
				lbl.text = "%s\nBoş · Ekmek için yaklaş" % PLOTS[id]["name"]
				lbl.modulate = Color("#e8f5d0")
			elif fs[1] >= 1.0:
				lbl.text = "%s\nHasada hazır!" % CROPS[c]["name"]
				lbl.modulate = Color("#ffe27a")
			else:
				var left: float = grow_time(c) * (1.0 - fs[1])
				lbl.text = "%s\n%s" % [CROPS[c]["name"], fmt_time(left)]
				lbl.modulate = Color("#c8f08a")
			# büyüme aşaması değiştiyse bitkileri yeniden çiz
			var stage := -1 if c == "" else int(fs[1] * 4.0)
			if int(lbl.get_meta("stage", -2)) != stage:
				lbl.set_meta("stage", stage)
				_draw_crops(id)


# ---------------- Toplama (ağaç kesme, taş kırma) ----------------
## Kahramanın önündeki ağaç ya da kaya (yoksa {}).
func nearest_resource(p: Vector3, rng := 2.8) -> Dictionary:
	var best := {}
	var bd := rng
	for r in resources:
		if float(r["regrow"]) > 0.0:
			continue
		var d := Vector2(p.x, p.z).distance_to(r["pos"])
		if d < bd:
			bd = d
			best = r
	return best


## Saldırı vuruşu adada: yakındaki ağaca / kayaya vurur. Bir şeye vurduysa true.
func hit(p: Vector3) -> bool:
	var r := nearest_resource(p)
	if r.is_empty():
		return false
	var kind: String = r["kind"]
	var nd: Node3D = r["node"]
	if not r.has("full"):
		r["full"] = nd.scale.x
	var gain := 1 + (1 if randf() < 0.25 else 0)
	st["res"][kind] = int(st["res"][kind]) + gain
	game.overlay.pop_text(Vector3(r["pos"].x, 2.2, r["pos"].y), "+%d %s" % [gain, RES_NAMES[kind]], Color("#c8f08a") if kind == "odun" else Color("#d0d4e0"), false)
	Ses.play("hit", -3.0, 0.15)
	game._burst(Vector3(r["pos"].x, 1.0, r["pos"].y), Color("#a8763f") if kind == "odun" else Color("#9a9aa2"), 8)
	# sallanma
	var tw := nd.create_tween()
	tw.tween_property(nd, "rotation:z", 0.08, 0.06)
	tw.tween_property(nd, "rotation:z", -0.05, 0.08)
	tw.tween_property(nd, "rotation:z", 0.0, 0.08)
	r["hits"] = int(r["hits"]) + 1
	if int(r["hits"]) >= (4 if kind == "odun" else 5):
		nd.visible = false
		r["stump"].visible = true
		r["regrow"] = 45.0
		game._burst(Vector3(r["pos"].x, 1.2, r["pos"].y), Color("#6fae3a") if kind == "odun" else Color("#b8bcc4"), 20)
	event("gather", kind, gain)
	return true


# ---------------- Yakındaki iş (alttaki düğme) ----------------
## [düğme yazısı, arsa/tarla kimliği] ya da [] (yakında bir şey yoksa)
func action(p: Vector3) -> Array:
	if built("ev"):
		for c in chest_nodes:
			var cp: Vector3 = (c as Node3D).global_position
			if Vector2(p.x, p.z).distance_to(Vector2(cp.x, cp.z)) < 1.9:
				return ["Sandık", "sandik"]
	var best: Array = []
	var bd := 4.2
	for id in PLOT_ORDER:
		if not unlocked(id):
			continue
		var kind: String = PLOTS[id]["kind"]
		if built(id) and kind != "field":
			continue
		var d := Vector2(p.x, p.z).distance_to(PLOTS[id]["pos"])
		if d < bd:
			bd = d
			if not built(id):
				best = ["İnşa et", id]
			else:
				var fs := field_state(id)
				if fs[0] == "":
					best = ["Ek", id]
				elif fs[1] >= 1.0:
					best = ["Hasat et", id]
				else:
					best = ["Tarla", id]
	return best


func do_action(p: Vector3) -> void:
	var a := action(p)
	if a.is_empty():
		return
	var id: String = a[1]
	if id == "sandik":
		game.open_stash()
		return
	if not built(id):
		_show_build(id)
		return
	var fs := field_state(id)
	if fs[0] == "":
		_show_plant(id)
	elif fs[1] >= 1.0:
		harvest(id)
	else:
		var left: float = grow_time(fs[0]) * (1.0 - fs[1])
		_popup(PLOTS[id]["name"], "[b]%s[/b] büyüyor.\nHasada kalan süre: [color=#ffe27a]%s[/color]\n\n[color=#9aa3ad]Oyun kapalıyken de büyümeye devam eder.[/color]" % [CROPS[fs[0]]["name"], fmt_time(left)],
			[["Tamam", Color("#3a4152"), close]], 1)


# ---------------- Pencereler ----------------
func _popup(title: String, text: String, btns: Array, cols := 2) -> void:
	if not game.farm_ui.visible:
		game.ui_open = true
		game._freeze_input()
		game.bag_btn.hide()
	game.farm_ui.set_content(title, text, btns, cols)
	game.farm_ui.show()


func close() -> void:
	game.farm_ui.hide()
	game.ui_open = false
	game.bag_btn.show()
	game._update_npc_marks()


func _show_build(id: String) -> void:
	var d: Dictionary = PLOTS[id]
	var t := "%s\n\n[b]Gerekenler:[/b]  %s\n[color=#9aa3ad]Sende: %d odun · %d taş · %d altın[/color]" % [d["desc"], cost_text(d["cost"], _have()),
		int(st["res"]["odun"]), int(st["res"]["tas"]), game.hero.gold]
	var ok := can_pay(d["cost"])
	_popup(d["name"], t, [["İnşa et", Color("#4cc26b"), build.bind(id), ok], ["Kapat", Color("#3a4152"), close]])


func build(id: String) -> void:
	var cost: Dictionary = PLOTS[id]["cost"]
	if built(id) or not can_pay(cost):
		return
	for k in cost:
		if k == "gold":
			game.hero.gold -= int(cost[k])
		else:
			st["res"][k] = int(st["res"][k]) - int(cost[k])
	st["built"].append(id)
	close()
	_refresh_plot(id)
	var c := _plot_pos(id)
	game._burst(c + Vector3(0, 1.5, 0), Color("#ffe27a"), 40)
	game._ring(c, 5.0, Color("#ffe27a"), 0.7)
	Ses.play("levelup", -4.0, 0.0)
	game.overlay.notify("%s inşa edildi!" % PLOTS[id]["name"], Color("#c8f08a"))
	event("build", id, 1)
	game._save()


func _show_plant(id: String) -> void:
	var btns: Array = []
	for c in CROP_LIST:
		if not (c in st["crops"]):
			continue
		var d: Dictionary = CROPS[c]
		btns.append(["%s  ·  %d altın  ·  %s" % [d["name"], int(d["seed"]), fmt_time(grow_time(c))], Color("#5a8f2f"), plant.bind(id, c), game.hero.gold >= int(d["seed"])])
	var t := "Ne ekmek istersin? Tohum altınla alınır.\n[color=#9aa3ad]Hasatta her ürün %d–%d tane verir; Tüccar'a satabilirsin.[/color]" % [2, 6]
	if btns.is_empty():
		t = "Henüz tohumun yok. Ustabaşı'nın görevlerini yap."
	btns.append(["Kapat", Color("#3a4152"), close])
	_popup(PLOTS[id]["name"] + " · Ekim", t, btns, 1 if btns.size() <= 3 else 2)


func plant(id: String, c: String) -> void:
	var price := int(CROPS[c]["seed"])
	if game.hero.gold < price:
		return
	game.hero.gold -= price
	st["fields"][id] = {"c": c, "t": now()}
	close()
	if field_lbls.has(id):
		field_lbls[id].set_meta("stage", -2)
	_t = 1.0
	game._burst(_plot_pos(id) + Vector3(0, 0.6, 0), Color("#8fcf5a"), 20)
	Ses.play("coin", -4.0)
	event("plant", c, 1)
	game._save()


func harvest(id: String) -> void:
	var fs := field_state(id)
	var c: String = fs[0]
	if c == "" or fs[1] < 1.0:
		return
	var n := int(CROPS[c]["yield"])
	if stored() + n > cap():
		_popup("Depo dolu", "Depon dolu (%d/%d). Önce Tüccar'a ürün sat%s." % [stored(), cap(), "" if built("ambar") else " ya da ambar inşa et"],
			[["Tamam", Color("#3a4152"), close]], 1)
		return
	st["store"][c] = int(st["store"].get(c, 0)) + n
	st["fields"][id] = {"c": "", "t": 0.0}
	if field_lbls.has(id):
		field_lbls[id].set_meta("stage", -2)
	_t = 1.0
	var pos := _plot_pos(id)
	game.overlay.pop_text(pos + Vector3(0, 2.0, 0), "+%d %s" % [n, CROPS[c]["name"]], Color("#ffe27a"), true)
	game._burst(pos + Vector3(0, 0.8, 0), CROPS[c]["col"], 26)
	Ses.play("coin", -2.0)
	event("harvest", c, n)
	game._save()


## Ürün satış penceresi (köydeki Tüccar ya da adadaki pazar tezgâhı).
func open_market() -> void:
	var t := "[b]Deponda:[/b] %d / %d ürün\n" % [stored(), cap()]
	var btns: Array = []
	var total := 0
	for c in CROP_LIST:
		var n := int(st["store"].get(c, 0))
		if n <= 0:
			continue
		var d: Dictionary = CROPS[c]
		total += n * int(d["price"])
		t += "%s: %d  ·  tanesi [color=#ffd23f]%d altın[/color]\n" % [d["name"], n, int(d["price"])]
		btns.append(["%s sat (%d altın)" % [d["name"], n * int(d["price"])], Color("#c99a1c"), sell.bind(c, n)])
	if btns.is_empty():
		t += "\n[color=#9aa3ad]Satacak ürünün yok. Adandaki tarlalarda ürün yetiştir![/color]"
	else:
		btns.append(["Hepsini sat (%d altın)" % total, Color("#e8a91c"), sell_all])
	btns.append(["Kapat", Color("#3a4152"), close])
	_popup("Ürün Pazarı", t, btns, 2)


func sell(c: String, n: int) -> void:
	n = mini(n, int(st["store"].get(c, 0)))
	if n <= 0:
		return
	var g := n * int(CROPS[c]["price"])
	st["store"][c] = int(st["store"][c]) - n
	game.hero.gold += g
	st["earned"] = int(st["earned"]) + g
	Ses.play("coin", 0.0)
	game.overlay.notify("+%d altın (%d %s)" % [g, n, CROPS[c]["name"]], Color("#ffd23f"))
	event("sell", c, n)
	event("earn", "any", g)
	game._save()
	if game.farm_ui.visible:
		open_market()


func sell_all() -> void:
	for c in CROP_LIST:
		if int(st["store"].get(c, 0)) > 0:
			sell(c, int(st["store"][c]))


# ---------------- Kayıkçı ----------------
func boat_talk() -> void:
	if game.zone == "ada":
		_popup("Kayıkçı", "Köye dönmek ister misin?", [["Köye dön", Color("#3a8ee6"), _sail.bind("cayir")], ["Kapat", Color("#3a4152"), close]])
	else:
		var t := "Merhaba! Seni kendi adana götürebilirim.\nAdanda ev kurabilir, tarla açıp ürün yetiştirebilirsin." if not st["visited"] else "Adana mı gidiyoruz?"
		_popup("Kayıkçı", t, [["Adama git", Color("#4cc26b"), _sail.bind("ada")], ["Kapat", Color("#3a4152"), close]])


func _sail(to: String) -> void:
	game.farm_ui.hide()
	game.bag_btn.show()
	game._travel(to)


# ---------------- Ustabaşı ve görevler ----------------
func npc_mark(id: String) -> String:
	if id == "kayikci":
		return "!" if not st["visited"] else ""
	var q := quest()
	if q.is_empty():
		return ""
	return "?" if st["qa"] else "!"


func talk() -> void:
	var q := quest()
	if q.is_empty():
		_popup("Ustabaşı", "Adan harika oldu! Sen artık gerçek bir usta çiftçisin.\n\n[color=#9aa3ad]Tarlalarında ürün yetiştirip satmaya devam edebilirsin.[/color]", [["Kapat", Color("#3a4152"), close]], 1)
		return
	var t := "[b]%s[/b]\n%s\n\n" % [q["title"], q["text"]]
	if st["qa"]:
		t += "[color=#c8f08a]%s[/color]\n[color=#9aa3ad]Bitirince ödülün hemen verilir.[/color]" % goal_text()
		_popup("Ustabaşı", t, [["Tamam", Color("#3a4152"), close]], 1)
	else:
		t += "[color=#ffd23f]Ödül: %s[/color]" % reward_text(q["reward"])
		_popup("Ustabaşı", t, [["Görevi kabul et", Color("#4cc26b"), _accept], ["Kapat", Color("#3a4152"), close]])


func _accept() -> void:
	st["qa"] = true
	st["qp"] = 0
	var q := quest()
	# bazı görevler zaten yapılmış olabilir
	if q["type"] == "build" and built(q["target"]):
		st["qp"] = 1
	close()
	Ses.play("coin", -4.0)
	_check_done()
	game._save()


func goal_text() -> String:
	var q := quest()
	if q.is_empty():
		return ""
	return "%s  %d/%d" % [q["goal"], mini(int(st["qp"]), int(q["count"])), int(q["count"])]


func reward_text(r: Dictionary) -> String:
	var parts: Array = []
	if r.has("gold"):
		parts.append("%d altın" % int(r["gold"]))
	for p in r.get("plots", []):
		parts.append("yeni arsa: %s" % PLOTS[p]["name"])
	for c in r.get("crops", []):
		parts.append("%s tohumu" % CROPS[c]["name"])
	return ", ".join(parts)


## Görev ilerlemesi: gather/build/plant/harvest/sell/earn
func event(kind: String, target: String, n: int) -> void:
	var q := quest()
	if q.is_empty() or not st["qa"] or q["type"] != kind:
		return
	if q["target"] != "any" and q["target"] != target:
		return
	st["qp"] = int(st["qp"]) + n
	_check_done()


func _check_done() -> void:
	var q := quest()
	if q.is_empty() or int(st["qp"]) < int(q["count"]):
		return
	var r: Dictionary = q["reward"]
	game.hero.gold += int(r.get("gold", 0))
	for p in r.get("plots", []):
		if not (p in st["unlocked"]):
			st["unlocked"].append(p)
		if game.zone == "ada":
			_refresh_plot(p)
	for c in r.get("crops", []):
		if not (c in st["crops"]):
			st["crops"].append(c)
	st["q"] = int(st["q"]) + 1
	st["qp"] = 0
	game.overlay.notify("Ada görevi tamam: %s" % q["title"], Color("#c8f08a"))
	game.overlay.notify("Ödül: %s" % reward_text(r), Color("#ffd23f"))
	Ses.play("levelup", -2.0, 0.0)
	# sıradaki görev kendiliğinden başlar (Ustabaşı'na geri dönmek gerekmez)
	var nq := quest()
	if not nq.is_empty():
		st["qa"] = true
		game.overlay.notify("Yeni ada görevi: %s" % nq["goal"], Color("#c8f08a"))
		if nq["type"] == "build" and built(nq["target"]):
			st["qp"] = 1
			_check_done()
			return
	game._update_npc_marks()
	game._save()


## Ekrandaki takip yazıları
func lines() -> Array:
	var out: Array = []
	var q := quest()
	if not q.is_empty():
		if st["qa"]:
			out.append(["⌂ " + goal_text(), Color("#c8f08a")])
		elif st["visited"]:
			out.append(["⌂ Yeni ada görevi: Ustabaşı", Color(0.78, 0.94, 0.54, 0.85)])
	if game.zone == "ada":
		out.append(["   Odun %d · Taş %d · Depo %d/%d" % [int(st["res"]["odun"]), int(st["res"]["tas"]), stored(), cap()], Color("#e8f5d0")])
	elif not st["visited"]:
		out.append(["⌂ Kayıkçı seni adana götürebilir", Color(0.78, 0.94, 0.54, 0.85)])
	return out


## Mini haritadaki ok için hedef (yoksa null)
func target():
	if game.zone != "ada":
		if not st["visited"] and game.zone == "cayir":
			return game.dock_pos
		return null
	var q := quest()
	if q.is_empty():
		return null
	if not st["qa"]:
		return Vector2(3.6, 27.0)
	match str(q["type"]):
		"build":
			return PLOTS[q["target"]]["pos"]
		"gather":
			var r := nearest_resource(game.hero.position, 999.0)
			for rr in resources:
				if rr["kind"] == q["target"] and float(rr["regrow"]) <= 0.0:
					if r.is_empty() or r["kind"] != q["target"] or game.hero.position.distance_to(Vector3(rr["pos"].x, 0, rr["pos"].y)) < game.hero.position.distance_to(Vector3(r["pos"].x, 0, r["pos"].y)):
						r = rr
			return null if r.is_empty() else r["pos"]
		"plant", "harvest":
			for id in PLOT_ORDER:
				if built(id) and PLOTS[id]["kind"] == "field":
					var fs := field_state(id)
					if (q["type"] == "plant" and fs[0] == "") or (q["type"] == "harvest" and fs[1] >= 1.0):
						return PLOTS[id]["pos"]
	return null
