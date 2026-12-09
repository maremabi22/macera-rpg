extends Node3D
class_name Hero
## Oyuncunun karakteri: görünüş, istatistikler ve hareket animasyonları.

const BAG_SIZE := 20

var gender := "erkek"
var cls := "savasci"          # sınıf: savasci, buyucu, suikastci, destek
var path := ""                # sınıfın yolu: Suikastçı için "okcu" = Okçu
var skill_pts := {}           # yetenek puanları: {yetenek: puan}
var leap_back := false        # Geri Sıçrama animasyonu
var points := {}              # oyuncunun dağıttığı stat puanları
var gold := 0
var potions := {"can": 2, "mana": 1, "parsomen": 0}  # iksir ve parşömen sayıları
var pets := {}      # sahip olunan evcil hayvanlar: {tür: {"lvl": 1, "xp": 0}}
var pet := ""       # yanındaki evcil hayvan
var swing_time := 0.35        # saldırı animasyonu süresi (saniye)
var stealth_t := 0.0          # Gölge Pelerini (görünmezlik)
var shield_t := 0.0           # Kutsal Kalkan
var cast_t := 0.0             # büyü yapma animasyonu
const CAST_TIME := 0.4
var ghost := false
var bubble: MeshInstance3D
var hero_name := "Kahraman"
var level := 1
var xp := 0
var hp := 100.0
var facing := 0.0
var moving := false
var attack_t := 0.0
var hurt_t := 0.0
var regen_wait := 0.0
var alive := true
var hop := 0.0
var mana := 50.0
# yetenek animasyon süreleri
var spin_t := 0.0
var dash_t := 0.0
var slam_t := 0.0
const SPIN_TIME := 0.5
const SLAM_TIME := 0.45

var model: Node3D
var mats: Array[StandardMaterial3D] = []
var flashing := false

# eşyalar
var bag: Array = []
var gear: Dictionary = {}
var glow: Array = []  # [materyal, parlaklık, renk]

# --- hazır 3D model (KayKit, CC0) ---
var rig: Node3D            # karakter modeli
var sk: Skeleton3D         # iskelet (kemikler)
var ap: AnimationPlayer    # animasyon oynatıcı
var body_mats: Array[StandardMaterial3D] = []
var wpn_mats: Array[StandardMaterial3D] = []
var weapons: Array = []    # ele takılı silah/kalkan düğümleri
var wpn_light: OmniLight3D
var props := {}            # kask, pelerin, şapka düğümleri
var gear_nodes: Array = [] # giyilen eşyaların görünen parçaları (bileklik, çizme, omuzluk, bant, kolye)
var heads := {}            # "normal" ve "kapşonlu" kafa
var act_t := 0.0           # bir hareket animasyonu oynuyor
var act := ""
var _prev := {}
var two_hand := false
var wing := 0              # kanat aşaması (0 = yok)
var footsteps := false     # adım sesi (sadece oyuncunun karakterinde)
var _step_t := 0.0
var wing_node: Node3D
var wing_t := 0.0
var aura := -1             # aura kademesi
var aura_node: Node3D
var aura_ring: MeshInstance3D
var aura_parts: CPUParticles3D
# Game Master
var gm := false            # GM mi (kozmik görünüş + güçler)
var gm_god := true         # ölümsüzlük
var gm_oneshot := false     # tek vuruş
var gm_fast := false       # hızlı koşu
var fly := false           # uçma (engellerin üstünden geçer)
var gm_node: Node3D        # taç ve dönen küreler
var gm_orbs: Node3D
var gm_prev_cls := ""
var fly_h := 0.0
var combo := 0

const MODEL_SCALE := 0.95
const CHARS := {"savasci": "Knight", "buyucu": "Mage", "suikastci": "Rogue", "destek": "Mage"}
## Nadirliğe göre silah şekli: [sağ el, sol el]
const WEAPON_SHAPES := {
	"savasci": [["sword_1handed", ""], ["sword_1handed", "shield_round"], ["axe_1handed", "shield_square"],
		["sword_1handed", "shield_badge_color"], ["sword_2handed_color", ""]],
	"buyucu": [["wand", ""], ["wand", "spellbook_closed"], ["staff", ""], ["staff", "spellbook_open"], ["staff", "spellbook_open"]],
	"suikastci": [["dagger", "dagger"], ["dagger", "dagger"], ["dagger", "dagger"], ["dagger", "dagger"], ["dagger", "dagger"]],
	"destek": [["wand", ""], ["wand", "shield_round_color"], ["staff", ""], ["staff", "shield_badge_color"], ["staff", "shield_spikes_color"]],
}
## Eşyanın elde nasıl durduğunu hangi kemikten öğreneceğiz: [model, kemik]
const ITEM_BONE := {
	"sword_1handed": ["Knight", "1H_Sword"], "axe_1handed": ["Knight", "1H_Sword"],
	"sword_2handed_color": ["Knight", "2H_Sword"], "sword_2handed": ["Knight", "2H_Sword"],
	"wand": ["Mage", "1H_Wand"], "staff": ["Mage", "2H_Staff"],
	"spellbook_open": ["Mage", "Spellbook_open"], "spellbook_closed": ["Mage", "Spellbook"],
	"shield_round": ["Knight", "Round_Shield"], "shield_round_color": ["Knight", "Round_Shield"],
	"shield_square": ["Knight", "Rectangle_Shield"], "shield_square_color": ["Knight", "Rectangle_Shield"],
	"shield_badge_color": ["Knight", "Badge_Shield"], "shield_spikes_color": ["Knight", "Spike_Shield"],
	"dagger": ["Rogue", "Knife"], "dagger_l": ["Rogue", "Knife_Offhand"],
}
const DAGGER_SCALE := [0.9, 1.0, 1.12, 1.25, 1.4]

static var _donors := {}
static var _tex := {}


static func mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func gear_sum(stat: String) -> float:
	var t := 0.0
	for k in gear:
		t += float(gear[k]["stats"].get(stat, 0))
	return t

func cdata() -> Dictionary:
	return Classes.get_data(cls, "" if gm else path)

func is_archer() -> bool:
	return cls == "suikastci" and path == "okcu" and not gm

## Silah adları ve simgeleri için sınıf anahtarı (Okçu yolu ayrı).
func wcls() -> String:
	return "okcu" if is_archer() else cls

## Eşya simgeleri ve adları için oyuncunun asıl sınıfı (GM görünümü açıkken de değişmez).
func real_wcls() -> String:
	var c := gm_prev_cls if gm and gm_prev_cls != "" else cls
	return "okcu" if c == "suikastci" and path == "okcu" else c

# --- yetenek puanları (skill sayfası) ---
func skill_points_total() -> int:
	return maxi(0, level - 2)

func skill_points_free() -> int:
	var t := 0
	for k in skill_pts:
		t += int(skill_pts[k])
	return skill_points_total() - t

func skill_rank(id: String) -> int:
	return int(skill_pts.get(id, 0))

## Bir statın toplam değeri: sınıf başlangıcı + seviyeyle gelen + dağıtılan puan.
func attr(a: String) -> int:
	var d := cdata()
	return int(d["base"].get(a, 0) + float(d["grow"].get(a, 0)) * (level - 1)) + int(points.get(a, 0))

func spent_points() -> int:
	var t := 0
	for a in points:
		t += int(points[a])
	return t

func free_points() -> int:
	return maxi(0, (level - 1) * Classes.POINTS_PER_LEVEL - spent_points())

func add_point(a: String) -> bool:
	if free_points() <= 0:
		return false
	points[a] = int(points.get(a, 0)) + 1
	return true

func max_hp() -> float:
	return 50.0 + level * 14.0 + attr("day") * 6.0 + gear_sum("hp")

func atk() -> float:
	return 3.0 + level * 1.5 + attr(str(cdata()["main"])) * 0.8 + gear_sum("atk")

func defense() -> float:
	return 1.0 + level * 1.0 + attr("day") * 0.4 + attr("guc") * 0.2 + gear_sum("def")

func max_mana() -> float:
	return 30.0 + level * 4.0 + attr("zeka") * 4.0

## Yaratıklar seni görebiliyor mu? (Gölge Pelerini açıkken göremez)
func targetable() -> bool:
	return alive and stealth_t <= 0.0

## Bir yetenek ya da atılma sürüyorsa true.
func busy() -> bool:
	return spin_t > 0.0 or dash_t > 0.0 or slam_t > 0.0

func crit_chance() -> float:
	return minf(0.75, 0.05 + attr("cev") * 0.006 + gear_sum("crit") / 100.0)

func move_speed() -> float:
	if gm and (gm_fast or fly):
		return 5.5 * (2.6 if gm_fast else 1.6)
	return 5.5 * (1.0 + gear_sum("spd") / 100.0 + attr("cev") * 0.003 + wing_bonus("spd") / 100.0)

## Kanadın verdiği bonus: "spd" (yürüme hızı %) ya da "dash" (atılma %)
func wing_bonus(k: String) -> float:
	if gm:
		return 60.0 if k == "dash" else 0.0
	return float(Wings.STAGES[wing].get(k, 0)) if wing > 0 and wing < Wings.STAGES.size() else 0.0


## Eşyayı giymek için gereken seviye: eşyanın kendi seviyesi (GM'de şart yok).
func can_wear(it: Dictionary) -> bool:
	return gm or level >= int(it.get("lvl", 1))

## Çantadaki eşyayı giyer; o bölmede eşya varsa çantaya geri koyar.
func equip(i: int) -> void:
	var it: Dictionary = bag[i]
	if not can_wear(it):
		return
	var old = gear.get(it["slot"])
	gear[it["slot"]] = it
	bag.remove_at(i)
	if old != null:
		bag.insert(i, old)
	_after_gear_change()

## Giyilen eşyayı çantaya koyar. Çanta doluysa false döner.
func unequip(slot: String) -> bool:
	if bag.size() >= BAG_SIZE:
		return false
	bag.append(gear[slot])
	gear.erase(slot)
	_after_gear_change()
	return true

func _after_gear_change() -> void:
	hp = minf(hp, max_hp())
	apply_gear()

const MAX_LEVEL := 100

## Seviye atlamak için gereken EXP. Üç dilim var:
##   1-58: normal yükselir, 59-71: 3 kat yavaş, 72-100: 8 kat yavaş.
## (Kabaca: kendi seviyendeki bir canavar barın şu kadarını doldurur → Sv.1 ≈ %8, Sv.30 ≈ %3,
##  Sv.60 ≈ %0.7, Sv.80 ≈ %0.2)
static func xp_for(lv: int) -> int:
	var L := float(lv)
	var kills := 12.0 + L * 0.8
	if lv >= 72:
		kills *= 8.0
	elif lv >= 59:
		kills *= 3.0
	return int(kills * (6.0 + L * 4.0))

func xp_need() -> int:
	return xp_for(level)


func setup(g: String, nm: String, c := "savasci") -> void:
	gender = g
	hero_name = nm
	cls = c if Classes.DATA.has(c) else "savasci"
	swing_time = float(cdata()["swing"])
	_build_model()
	# Kutsal Kalkan baloncuğu
	_build_extras()


## Karakter modelini (iskelet, kafa, kask, pelerin) kurar. GM ise dev Barbar olur.
func _build_model() -> void:
	model = Node3D.new()
	add_child(model)
	var base: String = "Barbarian" if gm else CHARS[cls]
	if gm:
		model.scale = Vector3.ONE * GM.SCALE
	props.clear()
	heads.clear()
	rig = load("res://models/chars/%s.glb" % base).instantiate()
	rig.scale = Vector3.ONE * MODEL_SCALE
	model.add_child(rig)
	sk = rig.find_child("Skeleton3D", true, false)
	ap = rig.find_child("AnimationPlayer", true, false)
	for a in ["Idle", "Running_A", "Walking_A", "2H_Melee_Attack_Spinning", "Spellcasting"]:
		ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	# modelin içindeki hazır silah ve kalkanları gizle; kask/pelerin/şapkayı sakla
	for ch in sk.get_children():
		if ch is BoneAttachment3D:
			ch.visible = false
			props[str(ch.name)] = ch
	if gm:
		props["kask"] = props["Barbarian_Hat"]
		props["pelerin"] = props["Barbarian_Cape"]
	else:
		_build_head()
	body_mats = []
	_collect(rig, body_mats)
	mats = body_mats.duplicate()
	wpn_light = OmniLight3D.new()
	wpn_light.omni_range = 2.0
	wpn_light.light_energy = 0.9
	wpn_light.position = Vector3(0, 0.35, 0.3)
	wpn_light.visible = false
	model.add_child(wpn_light)
	ap.play("Idle")


## Kafa, kask, pelerin ve şapka (normal sınıflar).
func _build_head() -> void:
	# kafa: kızlar için kız kafası, erkekler için erkek kafası
	var girl := gender == "kiz"
	var head_name := ""
	for ch in sk.get_children():
		if ch is MeshInstance3D and str(ch.name).contains("_Head"):
			head_name = str(ch.name)
	var want := "Rogue_Head" if girl else ("Mage_Head" if cls == "suikastci" else head_name)
	if want != head_name:
		sk.get_node(head_name).free()
		heads["normal"] = _borrow_skinned("Rogue" if girl else "Mage", want)
	else:
		heads["normal"] = sk.get_node(head_name)
	if cls == "suikastci" and girl:   # kapüşonlu kafa kız yüzlü: erkekte kullanılmaz
		heads["hood"] = _borrow_skinned("Rogue_Hooded", "Rogue_Head_Hooded")
		heads["hood"].visible = false
	# sınıfın kaskı, pelerini ve şapkası
	match cls:
		"savasci":
			props["kask"] = props["Knight_Helmet"]
			props["pelerin"] = props["Knight_Cape"]
		"buyucu":
			props["sapka"] = props["Mage_Hat"]
			props["pelerin"] = props["Mage_Cape"]
			props["sapka"].visible = true
		"suikastci":
			props["pelerin"] = props["Rogue_Cape"]
		"destek":
			props["pelerin"] = props["Mage_Cape"]
			props["kask"] = _borrow_prop("Knight", "Knight_Helmet")


func _build_extras() -> void:
	var bs := SphereMesh.new()
	bs.radius = 1.0
	bs.height = 2.0
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(1.0, 0.85, 0.35, 0.22)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bubble = MeshInstance3D.new()
	bubble.mesh = bs
	bubble.material_override = bm
	bubble.position.y = 1.0
	bubble.scale = Vector3(0.9, 1.1, 0.9)
	bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bubble.visible = false
	add_child(bubble)
	# yerdeki yuvarlak gölge
	add_child(blob_shadow(0.45))
	apply_gear()
	_update_aura()


# --- model parçası ödünç alma ---
static func _donor(nm: String) -> Node3D:
	if not _donors.has(nm):
		_donors[nm] = load("res://models/chars/%s.glb" % nm).instantiate()
	return _donors[nm]

## Başka bir modelin kemiğe bağlı parçasının (silah, kask) yerini bulur: [ana kemik, konum].
static func _bone_rel(donor: String, bone: String) -> Array:
	var dsk: Skeleton3D = _donor(donor).find_child("Skeleton3D", true, false)
	var b := dsk.find_bone(bone)
	var p := dsk.get_bone_parent(b)
	return [dsk.get_bone_name(p), dsk.get_bone_global_rest(p).affine_inverse() * dsk.get_bone_global_rest(b)]

func _attach(bone_rel: Array) -> Node3D:
	var att := BoneAttachment3D.new()
	att.bone_name = bone_rel[0]
	sk.add_child(att)
	var holder := Node3D.new()
	holder.transform = bone_rel[1]
	att.add_child(holder)
	return holder

## Başka modelin derisine bağlı (iskeletle oynayan) bir parçasını, ör. kafasını, alır.
func _borrow_skinned(donor: String, part: String) -> MeshInstance3D:
	var src: MeshInstance3D = _donor(donor).find_child(part, true, false)
	var mi: MeshInstance3D = src.duplicate()
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	return mi

## Başka modelin kemiğe takılı bir parçasını (kask) alır.
func _borrow_prop(donor: String, part: String) -> Node3D:
	var src: Node = _donor(donor).find_child("Skeleton3D", true, false).get_node(part)
	var holder := _attach(_bone_rel(donor, part))
	holder.add_child(src.get_child(0).duplicate())
	holder.get_parent().visible = false
	return holder.get_parent()

## Materyalleri kopyalar (kızarma, saydamlık ve parlama için) ve sınıf renklerini uygular.
func _collect(n: Node, out: Array) -> void:
	if n is MeshInstance3D and n.mesh != null:
		for i in n.mesh.get_surface_count():
			var m0 = n.get_surface_override_material(i)
			if m0 == null:
				m0 = n.mesh.surface_get_material(i)
			if not (m0 is StandardMaterial3D):
				continue
			var m: StandardMaterial3D = m0.duplicate()
			var tex: Texture2D = m.albedo_texture
			if tex != null:
				var p := tex.resource_path
				if cls == "destek" and p.contains("mage_texture"):
					m.albedo_texture = _class_tex("cleric")
				elif gm and p.contains("barbarian_texture"):
					m.albedo_texture = _class_tex("gm")
				elif cls == "suikastci" and p.contains("rogue_texture"):
					m.albedo_texture = _class_tex("shadow")
			n.set_surface_override_material(i, m)
			out.append(m)
	for ch in n.get_children():
		_collect(ch, out)

static func _class_tex(nm: String) -> Texture2D:
	if not _tex.has(nm):
		_tex[nm] = load("res://models/chars/%s_texture.png" % nm)
	return _tex[nm]


## Nadirliğe göre elindeki silahı ve kalkanı/kitabı değiştirir.
func _build_weapons(r: int) -> void:
	for w in weapons:
		w.get_parent().queue_free()
	weapons.clear()
	wpn_mats.clear()
	if is_archer():
		_build_bow(r)
		return
	var shape: Array = ["sword_2handed", ""] if gm else WEAPON_SHAPES[cls][clampi(r, 0, 4)]
	two_hand = str(shape[0]).begins_with("sword_2") or (cls == "buyucu" and shape[0] == "staff" and shape[1] == "")
	for i in 2:
		var it: String = shape[i]
		if it == "":
			continue
		var key := "dagger_l" if (it == "dagger" and i == 1) else it
		var holder := _attach(_bone_rel(ITEM_BONE[key][0], ITEM_BONE[key][1]))
		var node: Node3D = load("res://models/items/%s.gltf" % it).instantiate()
		holder.add_child(node)
		if it == "dagger":
			node.scale = Vector3.ONE * DAGGER_SCALE[clampi(r, 0, 4)]
		if gm:
			node.scale = Vector3.ONE * 1.25
			_set_override(node, GM.cosmic_mat(2.0, 26.0))
		weapons.append(holder)
		_collect(node, wpn_mats)
	mats = body_mats.duplicate()
	mats.append_array(wpn_mats)


## Okçu: sağ elde yay, sırtta ok kılıfı.
func _build_bow(r: int) -> void:
	two_hand = false
	var lvl := int(gear["silah"]["lvl"]) if gear.has("silah") else 1
	var holder := _attach(_bone_rel("Rogue", "1H_Crossbow"))
	var b := Bow.build(r, lvl)
	b.rotation = BOW_ROT
	b.position = BOW_POS
	b.scale = Vector3.ONE * 1.3
	holder.add_child(b)
	weapons.append(holder)
	var at := BoneAttachment3D.new()
	at.bone_name = "chest"
	sk.add_child(at)
	var q := Bow.quiver(r)
	q.position = Vector3(0.15, 0.35, -0.42)
	q.rotation = Vector3(0.25, 0, -0.45)
	at.add_child(q)
	weapons.append(q)
	_collect(b, wpn_mats)
	_collect(q, wpn_mats)
	mats = body_mats.duplicate()
	mats.append_array(wpn_mats)
const BOW_ROT := Vector3(PI / 2.0, 0, 0)   # yay dik durur, kirişi vücuda dönük
const BOW_POS := Vector3(0, 0, 0)


## Görünmezken yarı saydam olur.
func set_ghost(on: bool) -> void:
	if on == ghost:
		return
	ghost = on
	if wing_node != null:
		wing_node.visible = not on
	if aura_node != null:
		aura_node.visible = not on and aura > 0
	if gm_node != null:
		gm_node.visible = not on
	if gm_orbs != null:
		gm_orbs.visible = not on
	for m in mats:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if on else BaseMaterial3D.TRANSPARENCY_DISABLED
		m.albedo_color.a = 0.28 if on else 1.0
	if gm:
		# görünmezken kozmik pelerin de saydamlaşsın: kendi materyallerine döner
		if on:
			for key in ["pelerin", "kask", "sapka"]:
				if props.has(key):
					_clear_override(props[key])
		else:
			apply_gear()


static func blob_shadow(r: float) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.01
	cm.radial_segments = 20
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, 0.28)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = sm
	mi.position.y = 0.03
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# --- animasyonlar ---
func _act(anim: String, dur: float, blend := 0.08) -> void:
	var a := ap.get_animation(anim)
	if a == null:
		return
	act = anim
	act_t = dur
	ap.play(anim, blend, a.length / maxf(0.05, dur))
	if not a.loop_mode:
		ap.seek(0.0, true)

## Bir sayaç yeniden kurulduysa (yeni saldırı/yetenek başladıysa) true.
func _started(key: String, v: float) -> bool:
	var p: float = _prev.get(key, 0.0)
	_prev[key] = v
	return v > p + 0.001

func _attack_anim() -> String:
	combo += 1
	if is_archer():
		return "1H_Ranged_Shoot"
	if cdata()["ranged"]:
		return "Spellcast_Shoot" if combo % 2 == 0 or cls == "buyucu" else "1H_Melee_Attack_Chop"
	if cls == "suikastci":
		return ["Dualwield_Melee_Attack_Slice", "Dualwield_Melee_Attack_Chop"][combo % 2]
	if two_hand:
		return ["2H_Melee_Attack_Slice", "2H_Melee_Attack_Chop"][combo % 2]
	return ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Chop", "1H_Melee_Attack_Slice_Horizontal"][combo % 3]


func _process(dt: float) -> void:
	KaraKutu.mark(17)
	if model == null:
		return
	rotation.y = lerp_angle(rotation.y, facing, minf(1.0, dt * 14.0))
	attack_t = maxf(0.0, attack_t - dt)
	hurt_t = maxf(0.0, hurt_t - dt)
	_flash(hurt_t > 0.0)
	if not alive:
		if act != "Death_A":
			_act("Death_A", 0.8, 0.1)
			act_t = 9999.0
		return
	if act == "Death_A":
		act_t = 0.0
		act = ""
	act_t = maxf(0.0, act_t - dt)
	spin_t = maxf(0.0, spin_t - dt)
	dash_t = maxf(0.0, dash_t - dt)
	slam_t = maxf(0.0, slam_t - dt)
	cast_t = maxf(0.0, cast_t - dt)
	hop = maxf(0.0, hop - dt)
	# yeni bir hareket başladı mı?
	if _started("spin", spin_t):
		_act("2H_Melee_Attack_Spinning", SPIN_TIME / 2.0)
		act_t = SPIN_TIME
	elif _started("slam", slam_t):
		_act("2H_Melee_Attack_Chop", SLAM_TIME + 0.15)
	elif _started("dash", dash_t):
		_act("Dodge_Backward" if leap_back else "Dodge_Forward", maxf(0.3, dash_t))
	elif _started("cast", cast_t):
		_act("Spellcast_Raise", 0.6)
	elif _started("attack", attack_t):
		var cd := float(cdata()["atk_cd"])
		_act(_attack_anim(), clampf(cd * 0.95, 0.3, 0.7))
	elif _started("hop", hop):
		_act("Cheer", 1.0)
	else:
		pass
	if act_t <= 0.0:
		var want := "Running_A" if moving else "Idle"
		if act != want:
			act = want
			ap.play(want, 0.15)
	stealth_t = maxf(0.0, stealth_t - dt)
	set_ghost(stealth_t > 0.0)
	shield_t = maxf(0.0, shield_t - dt)
	bubble.visible = shield_t > 0.0
	if bubble.visible:
		bubble.rotation.y += dt
	var y := 0.0
	if slam_t > 0.0:
		y = sin((1.0 - slam_t / SLAM_TIME) * PI) * 0.9
	fly_h = lerpf(fly_h, (1.2 + sin(Time.get_ticks_msec() * 0.003) * 0.12) if (gm and fly) else 0.0, minf(1.0, dt * 4.0))
	model.position.y = y + fly_h
	if gm_orbs != null:
		gm_orbs.rotation.y += dt * 1.4
		gm_orbs.position.y = fly_h
	if spin_t > 0.0:
		model.rotation.y = (1.0 - spin_t / SPIN_TIME) * TAU * 2.0
	else:
		model.rotation.y = 0.0
	if footsteps and moving and act_t <= 0.0:
		_step_t -= dt
		if _step_t <= 0.0:
			_step_t = 0.3
			Ses.play("step", -2.0, 0.1)
	if wing_node != null:
		var flying := fly_h > 0.3
		wing_t += dt * (11.0 if flying else (9.0 if moving else 2.2))
		Wings.flap(wing_node, wing_t, 0.45 if flying else (0.35 if moving else 0.12))
	if aura != _aura_want():
		_update_aura()
	if aura_ring != null and aura_ring.visible:
		aura_ring.rotation.y += dt * 0.6
	if gm and aura_node != null:
		aura_node.rotation.y = -rotation.y   # "GM" yazısı hep kameraya düz dursun
	if wpn_light.visible:
		wpn_light.light_energy = 0.8 + sin(Time.get_ticks_msec() * 0.006) * 0.25


func revive() -> void:
	alive = true
	stealth_t = 0.0
	shield_t = 0.0
	hp = max_hp()
	mana = max_mana()
	model.rotation = Vector3.ZERO
	model.position.y = 0.0
	act_t = 0.0
	act = ""


func _flash(on: bool) -> void:
	if on == flashing:
		return
	flashing = on
	for m in mats:
		m.emission_enabled = on
		m.emission = Color(1, 0.25, 0.2)
		m.emission_energy_multiplier = 0.8
	if not on:
		_apply_glow()


func _rar(slot: String) -> int:
	return int(gear[slot]["rarity"]) if gear.has(slot) else -1

## Eşyanın nadirlik rengine boyar; destansı ve efsanevi eşyalar parlar.
func _tint(node: Node, r: int, amount: float) -> void:
	var list: Array = []
	_find_mats(node, list)
	if r < 0:
		for m in list:
			m.albedo_color = Color.WHITE
		return
	var c := Items.rarity_color(r)
	for m in list:
		m.albedo_color = Color(1.0, 0.86, 0.38) if r == 4 else Color.WHITE.lerp(c, amount if r > 0 else 0.0)
		if r >= 3:
			glow.append([m, 0.12 if r == 3 else 0.22, c])

func _find_mats(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		for i in n.mesh.get_surface_count():
			var m = n.get_surface_override_material(i)
			if m is StandardMaterial3D:
				out.append(m)
	for ch in n.get_children():
		_find_mats(ch, out)

## Giyilen eşyaları karakterin üstünde gösterir.
func apply_gear() -> void:
	if model == null:
		return
	glow.clear()
	var wr := maxi(0, _rar("silah"))
	_build_weapons(wr)
	if not gm:
		if not is_archer():   # yayın kendi renkleri var
			for w in weapons:
				_tint(w, wr, 0.3)
	wpn_light.visible = wr == 4 or gm
	wpn_light.light_color = GM.C3 if gm else Items.rarity_color(4)
	wpn_light.light_energy = 0.35 if gm else 0.9
	# kask
	var kr := _rar("kask")
	if props.has("kask"):
		props["kask"].visible = kr >= 0
		_tint(props["kask"], kr, 0.3)
	if props.has("sapka"):
		_tint(props["sapka"], kr, 0.12)
	if heads.has("hood"):
		heads["hood"].visible = kr >= 0
		heads["normal"].visible = kr < 0
	# zırh: pelerin
	var zr := _rar("zirh")
	if props.has("pelerin"):
		props["pelerin"].visible = zr >= 0
		_tint(props["pelerin"], zr, 0.7)
	_build_gear_parts()
	if gm:
		_gm_style()
	_apply_glow()

## Giyilen eşyaları karakterin üstünde gösterir: eldiven → bileklik, ayakkabı → çizme koncu,
## zırh → omuzluk, kask (kendi kaskı olmayan sınıflarda) → alın bandı, kolye → göğüste taş.
## Renk eşyanın kalitesine göre; Destansı ve Efsanevi parlar.
func _build_gear_parts() -> void:
	for n in gear_nodes:
		if is_instance_valid(n):
			n.queue_free()
	gear_nodes.clear()
	if gm or sk == null:
		return
	var parts := {
		"eldiven": [["wrist.l", "wrist.r"], "bracer"],
		"ayakkabi": [["lowerleg.l", "lowerleg.r"], "boot"],
		"zirh": [["upperarm.l", "upperarm.r"], "pauldron"],
		"kolye": [["chest"], "amulet"],
	}
	if not props.has("kask") and not heads.has("hood") and not props.has("sapka"):
		parts["kask"] = [["head"], "band"]
	for slot in parts:
		var r := _rar(slot)
		if r < 0:
			continue
		for bone in parts[slot][0]:
			var at := BoneAttachment3D.new()
			at.bone_name = bone
			sk.add_child(at)
			gear_nodes.append(at)
			_gear_piece(at, str(parts[slot][1]), r, bone.ends_with(".l"))


func _gear_piece(at: Node3D, kind: String, r: int, left: bool) -> void:
	var c := Items.rarity_color(r)
	var base := Color("#6b4a2f") if r == 0 else Color("#8a8f99").lerp(c, 0.55)
	if r == 4:
		base = Color("#e8b84a")
	var m := mat(base)
	m.metallic = 0.0 if r == 0 else 0.5
	m.roughness = 0.8 if r == 0 else 0.45
	var tm := mat(c.lerp(Color.WHITE, 0.2))
	if r >= 3:
		tm.emission_enabled = true
		tm.emission = c
		tm.emission_energy_multiplier = 0.8 if r == 3 else 1.3
	var sd := -1.0 if left else 1.0
	match kind:
		"bracer":
			_gp_cyl(at, 0.13, 0.115, 0.2, Vector3(0, -0.02, 0), m)
			_gp_cyl(at, 0.14, 0.14, 0.04, Vector3(0, 0.07, 0), tm)
		"boot":
			_gp_cyl(at, 0.17, 0.15, 0.16, Vector3(0, 0.12, 0), m)
			_gp_cyl(at, 0.18, 0.18, 0.04, Vector3(0, 0.2, 0), tm)
		"pauldron":
			var sm := SphereMesh.new()
			sm.radius = 0.2
			sm.height = 0.24
			sm.is_hemisphere = true
			var mi := MeshInstance3D.new()
			mi.mesh = sm
			mi.material_override = m
			mi.position = Vector3(0, 0.04, 0)
			mi.rotation = Vector3(0, 0, sd * 0.35)
			at.add_child(mi)
			_gp_cyl(at, 0.2, 0.2, 0.035, Vector3(0, 0.02, 0), tm)
		"band":
			var tor := TorusMesh.new()
			tor.inner_radius = 0.46
			tor.outer_radius = 0.52
			var b := MeshInstance3D.new()
			b.mesh = tor
			b.material_override = m
			b.position = Vector3(0, 0.55, 0)
			b.scale = Vector3(1, 1.6, 1.05)
			at.add_child(b)
			var gem := MeshInstance3D.new()
			var gs := SphereMesh.new()
			gs.radius = 0.06
			gs.height = 0.12
			gem.mesh = gs
			gem.material_override = tm
			gem.position = Vector3(0, 0.56, 0.5)
			at.add_child(gem)
		"amulet":
			var gem2 := MeshInstance3D.new()
			var gs2 := SphereMesh.new()
			gs2.radius = 0.06
			gs2.height = 0.12
			gem2.mesh = gs2
			gem2.material_override = tm
			gem2.position = Vector3(0, 0.25, 0.33)
			at.add_child(gem2)


func _gp_cyl(at: Node3D, top: float, bot: float, h: float, pos: Vector3, m: Material) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = bot
	cm.height = h
	cm.radial_segments = 14
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	at.add_child(mi)


func _apply_glow() -> void:
	for m in mats:
		m.emission_enabled = false
	for g in glow:
		var m: StandardMaterial3D = g[0]
		m.emission_enabled = true
		m.emission = g[2]
		m.emission_energy_multiplier = g[1]


# ---------------- Kanat ve aura ----------------
## Kanadı takar (0 = çıkar).
func set_wing(stage: int) -> void:
	wing = stage
	if wing_node != null:
		wing_node.get_parent().queue_free()
		wing_node = null
	if (stage <= 0 and not gm) or sk == null:
		return
	var holder := Node3D.new()   # sırtta, modelle birlikte döner
	model.add_child(holder)
	if gm:
		wing_node = GM.wings()
		wing_node.position = Vector3(0, 1.3, -0.3)
		wing_node.rotation.x = -0.2
		wing_node.scale = Vector3.ONE * 1.15
		holder.add_child(wing_node)
		var gp := _sparkles(GM.C3, 22, 0.6)
		gp.position = Vector3(0, 0.4, -0.2)
		wing_node.add_child(gp)
		return
	wing_node = Wings.build(stage)
	wing_node.position = Vector3(0, 1.3, -0.3)
	wing_node.rotation.x = -0.2
	wing_node.scale = Vector3.ONE * (1.0 + stage * 0.12)
	holder.add_child(wing_node)
	if stage == 4:
		var p := _sparkles(Color("#fff3a0"), 14, 0.5)
		p.position = Vector3(0, 0.5, -0.2)
		wing_node.add_child(p)


const AURA_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec4 col : source_color;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float ring = smoothstep(0.07, 0.0, abs(r - 0.85));
	float inner = smoothstep(0.035, 0.0, abs(r - 0.62)) * 0.8;
	float runes = step(0.55, fract(a / 6.2831 * 16.0)) * smoothstep(0.05, 0.0, abs(r - 0.735));
	float glow = (1.0 - smoothstep(0.0, 0.95, r)) * 0.35;
	float pulse = 0.75 + 0.25 * sin(TIME * 3.0);
	ALBEDO = col.rgb * (ring + inner + runes * 0.8 + glow) * pulse * 1.6;
	ALPHA = 1.0;
}
"""
static var _aura_shader: Shader

func _aura_want() -> int:
	return 99 if gm else Wings.aura_tier(level)

func _update_aura() -> void:
	aura = _aura_want()
	if aura_node != null:
		aura_node.queue_free()
		aura_node = null
		aura_ring = null
	if gm:
		var parts := _sparkles(GM.C3, 40, 1.1)
		var res := GM.aura(parts)
		aura_node = res[0]
		aura_ring = res[1]
		add_child(aura_node)
		aura_node.visible = not ghost
		return
	if aura <= 0:
		return
	var c: Color = Wings.AURAS[aura - 1][2]
	aura_node = Node3D.new()
	add_child(aura_node)
	if _aura_shader == null:
		_aura_shader = Shader.new()
		_aura_shader.code = AURA_SHADER
	var sm := ShaderMaterial.new()
	sm.shader = _aura_shader
	sm.set_shader_parameter("col", c)
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.6, 2.6) * (1.0 + aura * 0.08)
	aura_ring = MeshInstance3D.new()
	aura_ring.mesh = pm
	aura_ring.material_override = sm
	aura_ring.position.y = 0.05
	aura_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aura_node.add_child(aura_ring)
	aura_parts = _sparkles(c, 10 + aura * 6, 0.75)
	aura_node.add_child(aura_parts)
	aura_node.visible = not ghost


## Yukarı süzülen ışık parçacıkları.
func _sparkles(c: Color, amount: int, radius: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 1.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_radius = radius
	p.emission_ring_inner_radius = radius * 0.6
	p.emission_ring_height = 0.1
	p.emission_ring_axis = Vector3.UP
	p.direction = Vector3.UP
	p.spread = 10.0
	p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 0.9
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.albedo_color = c.lightened(0.3)
	q.material = m
	p.mesh = q
	return p


# ---------------- Game Master ----------------
## GM görünüşünü açar/kapatır: kozmik kanat, pelerin, taç, küreler ve "GM" aurası.
func set_gm(on: bool) -> void:
	if on == gm or model == null:
		return
	gm = on
	if gm_node != null:
		gm_node.queue_free()
		gm_node = null
	if gm_orbs != null:
		gm_orbs.queue_free()
		gm_orbs = null
	# GM her zaman savaşçıdır; GM kapanınca eski sınıfına döner
	if on:
		gm_prev_cls = cls
		cls = "savasci"
	elif gm_prev_cls != "":
		cls = gm_prev_cls
	swing_time = float(cdata()["swing"])
	Items.weapon_cls = real_wcls()
	# modeli baştan kur (GM: dev Barbar)
	wing_node = null
	weapons.clear()
	model.free()
	_prev.clear()
	act = ""
	act_t = 0.0
	_build_model()
	if not on:
		fly = false
	else:
		gm_node = GM.crown()
		gm_node.position = Vector3(0, GM.CROWN_Y, 0)
		model.add_child(gm_node)
		gm_orbs = GM.orbs()
		add_child(gm_orbs)
	set_wing(wing)
	apply_gear()
	_update_aura()


## GM kıyafeti: vücut mora boyanır, pelerin ve başlık kozmik desenli olur.
func _gm_style() -> void:
	if props.has("kask"):
		props["kask"].visible = false   # GM'nin başında başlık yok
	if props.has("pelerin"):
		props["pelerin"].visible = true
		_set_override(props["pelerin"], GM.cosmic_mat(1.0, 10.0))
	if props.has("kask"):
		_clear_override(props["kask"])
		_tint(props["kask"], -1, 0.0)


func _set_override(n: Node, m: Material) -> void:
	if n is MeshInstance3D:
		n.material_override = m
	for ch in n.get_children():
		_set_override(ch, m)

func _clear_override(n: Node) -> void:
	if n is MeshInstance3D:
		n.material_override = null
	for ch in n.get_children():
		_clear_override(ch)
