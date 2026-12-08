extends RefCounted
class_name Wings
## Kanatlar: kanat aşamaları, görev zinciri ve kodla çizilen kanat modelleri.

## 0 = kanat yok. Her aşama: ad, yürüme hızı bonusu (%), atılma bonusu (%)
const STAGES := [
	{},
	{"name": "Tüy Kanat", "spd": 5, "dash": 10, "col": Color("#c8a27a")},
	{"name": "Melek Kanadı", "spd": 9, "dash": 20, "col": Color("#e8f4ff")},
	{"name": "Ejderha Kanadı", "spd": 13, "dash": 30, "col": Color("#c0392b")},
	{"name": "Efsanevi Kanat", "spd": 18, "dash": 45, "col": Color("#ffd23f")},
]

## Her kanat aşaması için Kanat Ustası'nın görev adımları.
## type: kill / collect / boss / pay (altın öde). "any" = herhangi bir yaratık.
const QUESTS := [
	{},
	{"lvl": 10, "text": "Kanat mı istiyorsun? Kolay değil! Önce bana Karanlık Orman'ın kurtlarından büyülü yeleler getir, sonra işçiliğimin bedelini öde.",
		"steps": [
			{"type": "collect", "target": "kurt", "count": 15, "item": "Büyülü Yele", "goal": "Büyülü Yele topla", "chance": 0.3},
			{"type": "kill", "target": "elite", "count": 3, "goal": "Elit yaratık yen"},
			{"type": "pay", "count": 2500, "goal": "Kanat Ustası'na 2500 altın öde"},
		]},
	{"lvl": 13, "text": "Melek Kanadı için en ince ipek ve en güçlü yaratıkların ruhu gerekir. Bu iş seni zorlayacak!",
		"steps": [
			{"type": "collect", "target": "orumcek", "count": 20, "item": "Işık İpeği", "goal": "Işık İpeği topla", "chance": 0.25},
			{"type": "kill", "target": "elite", "count": 6, "goal": "Elit yaratık yen"},
			{"type": "boss", "target": "kral_sumuk", "count": 2, "goal": "Sümük Kral'ı yen"},
			{"type": "pay", "count": 7000, "goal": "Kanat Ustası'na 7000 altın öde"},
		]},
	{"lvl": 16, "text": "Ejderha Kanadı... Bunun için Örümcek Kraliçe'nin zırhı ve yüzlerce yaratığın gücü lazım. Hazır mısın?",
		"steps": [
			{"type": "boss", "target": "kralice", "count": 3, "goal": "Örümcek Kraliçe'yi yen"},
			{"type": "collect", "target": "zmantar", "count": 15, "item": "Ejder Zehri", "goal": "Ejder Zehri topla", "chance": 0.25},
			{"type": "kill", "target": "elite", "count": 10, "goal": "Elit yaratık yen"},
			{"type": "pay", "count": 15000, "goal": "Kanat Ustası'na 15000 altın öde"},
		]},
	{"lvl": 20, "text": "Efsanevi Kanat! Yüz yılda bir kişiye yaparım. Ancak gerçek bir efsane bunu hak eder.",
		"steps": [
			{"type": "kill", "target": "any", "count": 150, "goal": "Herhangi bir yaratık yen"},
			{"type": "kill", "target": "elite", "count": 15, "goal": "Elit yaratık yen"},
			{"type": "boss", "target": "kralice", "count": 5, "goal": "Örümcek Kraliçe'yi yen"},
			{"type": "pay", "count": 30000, "goal": "Kanat Ustası'na 30000 altın öde"},
		]},
]

## Seviyeye göre aura: [seviye, ad, renk]
const AURAS := [
	[10, "Mavi Aura", Color("#3aa0ff")],
	[15, "Mor Aura", Color("#b04dff")],
	[20, "Altın Aura", Color("#ffc83a")],
	[30, "Kızıl Aura", Color("#ff3a2e")],
]

static func aura_tier(level: int) -> int:
	var t := 0
	for i in AURAS.size():
		if level >= int(AURAS[i][0]):
			t = i + 1
	return t


static func step_text(st: Dictionary, prog: int) -> String:
	if st["type"] == "pay":
		return str(st["goal"])
	return "%s  %d/%d" % [st["goal"], mini(prog, int(st["count"])), int(st["count"])]


# ---------------- Kanat modelleri ----------------
static var _mat_cache := {}

static func _mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var key := "%s_%.2f" % [c.to_html(), glow]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	_mat_cache[key] = m
	return m


## Yaprak biçimli tek bir tüy (Y yönünde uzanır).
static func _feather(length: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 8
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	for i in range(1, n + 1):
		var f := float(i) / n
		var w := width * pow(sin(PI * minf(f * 0.9 + 0.05, 1.0)), 0.7) * 0.5
		if i == n:
			w = 0.0
		var l := Vector3(-w, f * length, 0)
		var r := Vector3(w, f * length, 0)
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(prev_l)
		st.add_vertex(l)
		st.add_vertex(r)
		if i > 1:
			st.add_vertex(prev_l)
			st.add_vertex(r)
			st.add_vertex(prev_r)
		prev_l = l
		prev_r = r
	return st.commit()


## Kanat modeli: iki kanat ("L" ve "R" adlı dönme noktaları).
static func build(stage: int) -> Node3D:
	var root := Node3D.new()
	if stage <= 0:
		return root
	for side in [1.0, -1.0]:
		var piv := Node3D.new()
		piv.name = "R" if side > 0 else "L"
		piv.position = Vector3(0.1 * side, 0, 0)
		root.add_child(piv)
		var wing := Node3D.new()
		wing.scale = Vector3(side, 1, 1)  # sol kanat aynalanır
		piv.add_child(wing)
		match stage:
			1:
				_feather_wing(wing, 6, 0.55, 0.16, Color("#b98a5e"), Color("#efe2cc"), 0.0)
			2:
				_feather_wing(wing, 9, 0.95, 0.2, Color("#f4f8ff"), Color("#cfe6ff"), 0.15)
			3:
				_dragon_wing(wing)
			_:
				_feather_wing(wing, 11, 1.25, 0.22, Color("#ffd23f"), Color("#7ff3ff"), 0.9)
	return root


static func _feather_wing(wing: Node3D, n: int, length: float, width: float, c1: Color, c2: Color, glow: float) -> void:
	# uzun ana tüyler, önlerinde kısa örtü tüyleri
	for layer in 2:
		var cnt := n if layer == 0 else n - 2
		for k in cnt:
			var f := float(k) / maxf(1.0, cnt - 1)
			var mi := MeshInstance3D.new()
			var ln := length * (0.55 + 0.45 * sin(PI * (0.25 + f * 0.75))) * (1.0 if layer == 0 else 0.55)
			mi.mesh = _feather(ln, width * (1.0 if layer == 0 else 0.9))
			var c := c1 if layer == 0 else c2
			if layer == 0 and k % 2 == 1:
				c = c1.darkened(0.08)
			mi.material_override = _mat(c, glow if layer == 0 else glow * 0.6)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# yukarıdan dışarıya doğru yelpaze
			mi.rotation.z = -deg_to_rad(15.0 + f * 95.0)
			mi.position = Vector3(f * length * 0.18, length * 0.05, 0.02 + layer * 0.03)
			wing.add_child(mi)


static func _dragon_wing(wing: Node3D) -> void:
	var bone := _mat(Color("#2a1a1a"))
	var skin := _mat(Color("#9b2335"), 0.08)
	var tips: Array = []
	var angs := [20.0, 48.0, 76.0, 104.0]
	var lens := [1.05, 1.2, 1.05, 0.8]
	for i in 4:
		var a := deg_to_rad(angs[i])
		tips.append(Vector3(sin(a), cos(a), 0) * lens[i])
		var cy := CylinderMesh.new()
		cy.top_radius = 0.012
		cy.bottom_radius = 0.035
		cy.height = lens[i]
		var mi := MeshInstance3D.new()
		mi.mesh = cy
		mi.material_override = bone
		mi.rotation.z = -a
		mi.position = tips[i] * 0.5 + Vector3(0, 0, 0.01)
		wing.add_child(mi)
	# pençe
	var claw := CylinderMesh.new()
	claw.top_radius = 0.0
	claw.bottom_radius = 0.04
	claw.height = 0.16
	var cm := MeshInstance3D.new()
	cm.mesh = claw
	cm.material_override = bone
	cm.position = tips[0] + Vector3(0, 0.06, 0)
	wing.add_child(cm)
	# zar (perde): uçlar arasında içe kıvrık üçgenler
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a: Vector3 = tips[i]
		var b: Vector3 = tips[i + 1]
		var s := (a + b) * 0.5 * 0.72
		for v in [Vector3.ZERO, a, s, Vector3.ZERO, s, b]:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(v)
	var mem := MeshInstance3D.new()
	mem.mesh = st.commit()
	mem.material_override = skin
	wing.add_child(mem)


## Kanat çırpma: t zaman, amp genlik.
static func flap(root: Node3D, t: float, amp: float) -> void:
	for side in ["R", "L"]:
		var p := root.get_node_or_null(side)
		if p == null:
			continue
		var s := 1.0 if side == "R" else -1.0
		p.rotation.y = s * (0.22 + sin(t) * amp)
