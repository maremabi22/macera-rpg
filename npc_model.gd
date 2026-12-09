extends Node3D
class_name NpcModel
## NPC görünümü: KayKit karakter modeli + NPC'ye özel renkli doku, elinde işine uygun eşya,
## başında şapka/sarık. Boşta durma animasyonu oynar, yakındaki oyuncuya döner.

const SCALE := 0.95
const SPEC := {
	"muhtar": {"base": "Mage", "tex": "npc_muhtar", "show": ["2H_Staff", "Mage_Cape"], "extra": "beard"},
	"usta": {"base": "Mage", "tex": "cleric", "show": ["Spellbook_open", "Mage_Cape"], "extra": "wings"},
	"tuccar": {"base": "Barbarian", "tex": "npc_tuccar", "show": ["Mug"], "extra": "merchant_hat"},
	"avci": {"base": "Rogue_Hooded", "tex": "npc_avci", "show": ["1H_Crossbow", "Rogue_Cape"], "extra": ""},
	"kayikci": {"base": "Barbarian", "tex": "npc_kayikci", "show": [], "extra": "straw_hat"},
	"ustabasi": {"base": "Barbarian", "tex": "npc_ustabasi", "show": ["1H_Axe"], "extra": "hard_hat"},
	"pazarci": {"base": "Rogue", "tex": "npc_pazarci", "show": ["Rogue_Cape"], "extra": "turban"},
	"runcu": {"base": "Mage", "tex": "npc_runcu", "show": ["Mage_Hat", "1H_Wand", "Mage_Cape"], "extra": ""},
	"rehber": {"base": "Barbarian", "tex": "npc_rehber", "show": ["1H_Axe"], "extra": "fur_hat"},
}

var rig: Node3D
var sk: Skeleton3D
var ap: AnimationPlayer
var base_rot := 0.0   # oyuncu yokken baktığı yön
var turns := true     # oyuncuya döner mi (tezgâh arkasındaki tüccar dönmez)


static func has(id: String) -> bool:
	return SPEC.has(id)


func setup(id: String, rot: float) -> void:
	var sp: Dictionary = SPEC[id]
	base_rot = rot
	rig = load("res://models/chars/%s.glb" % sp["base"]).instantiate()
	rig.scale = Vector3.ONE * SCALE
	add_child(rig)
	sk = rig.find_child("Skeleton3D", true, false)
	ap = rig.find_child("AnimationPlayer", true, false)
	for ch in sk.get_children():
		if ch is BoneAttachment3D:
			ch.visible = (sp["show"] as Array).has(str(ch.name))
	_retexture(rig, load("res://models/chars/%s_texture.png" % sp["tex"]))
	match str(sp["extra"]):
		"beard":
			_beard()
		"wings":
			var w := Wings.build(2)
			var at := _bone("chest")
			w.position = Vector3(0, 0.15, -0.35)
			w.scale = Vector3.ONE * 0.9
			at.add_child(w)
			Wings.flap(w, 0.0, 0.0)
		"merchant_hat":
			_hat_on("Barbarian_Hat", "merchant")
		"straw_hat":
			_hat_on("Barbarian_Hat", "straw")
		"hard_hat":
			_hat_on("Barbarian_Hat", "hard")
		"fur_hat":
			_hat_on("Barbarian_Hat", "fur")
		"turban":
			_turban()
	var a := ap.get_animation("Idle")
	a.loop_mode = Animation.LOOP_LINEAR
	ap.play("Idle")
	ap.seek(randf() * a.length, true)
	ap.speed_scale = randf_range(0.85, 1.05)
	add_child(Hero.blob_shadow(0.45))


## Oyuncu yakınsa ona döner, uzaklaşınca eski yönüne döner.
func tick(dt: float, hero_pos: Vector3) -> void:
	if not turns:
		return
	var gp := global_position
	var d := Vector2(hero_pos.x - gp.x, hero_pos.z - gp.z)
	var want := 0.0
	if d.length() < 6.0:
		want = wrapf(atan2(d.x, d.y) - get_parent().global_rotation.y, -PI, PI)
		want = clampf(want, -1.9, 1.9)   # arkasını tamamen dönmez
	rotation.y = lerp_angle(rotation.y, want, minf(1.0, dt * 5.0))


func _retexture(n: Node, tex: Texture2D) -> void:
	if n is MeshInstance3D and n.mesh != null:
		for i in n.mesh.get_surface_count():
			var m0 = n.get_surface_override_material(i)
			if m0 == null:
				m0 = n.mesh.surface_get_material(i)
			if m0 is StandardMaterial3D and m0.albedo_texture != null and str(m0.albedo_texture.resource_path).contains("models/chars/"):
				var m: StandardMaterial3D = m0.duplicate()
				m.albedo_texture = tex
				n.set_surface_override_material(i, m)
	for ch in n.get_children():
		_retexture(ch, tex)


func _bone(bone: String) -> Node3D:
	var at := BoneAttachment3D.new()
	at.bone_name = bone
	sk.add_child(at)
	return at


static func _m(c: Color) -> StandardMaterial3D:
	return Hero.mat(c)


func _mi(mesh: Mesh, c: Color, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _m(c)
	mi.position = pos
	parent.add_child(mi)
	return mi


## Modelin kendi şapka yerine kendi şapkamızı koyar (asıl şapka gizlenir).
func _hat_on(slot: String, kind: String) -> void:
	var at: BoneAttachment3D = sk.get_node(slot)
	at.visible = true
	for ch in at.get_children():
		ch.visible = false
	var h := Node3D.new()
	at.add_child(h)
	match kind:
		"fur":  # kürk kalpak ve ponpon
			var fc := CylinderMesh.new()
			fc.top_radius = 0.4
			fc.bottom_radius = 0.46
			fc.height = 0.42
			_mi(fc, Color("#7a5a3e"), Vector3(0, 0.66, 0), h)
			var rim := CylinderMesh.new()
			rim.top_radius = 0.5
			rim.bottom_radius = 0.5
			rim.height = 0.16
			_mi(rim, Color("#f2f0ea"), Vector3(0, 0.5, 0), h)
			var pom := SphereMesh.new()
			pom.radius = 0.14
			pom.height = 0.28
			_mi(pom, Color("#f2f0ea"), Vector3(0, 0.92, 0), h)
		"straw":  # geniş hasır şapka
			var brim := CylinderMesh.new()
			brim.top_radius = 0.72
			brim.bottom_radius = 0.76
			brim.height = 0.05
			_mi(brim, Color("#e6c46a"), Vector3(0, 0.57, 0), h)
			var cr := CylinderMesh.new()
			cr.top_radius = 0.32
			cr.bottom_radius = 0.4
			cr.height = 0.3
			_mi(cr, Color("#d9b552"), Vector3(0, 0.72, 0), h)
			var band := CylinderMesh.new()
			band.top_radius = 0.405
			band.bottom_radius = 0.405
			band.height = 0.08
			_mi(band, Color("#c0392b"), Vector3(0, 0.62, 0), h)
		"hard":  # sarı baret
			var dome := SphereMesh.new()
			dome.radius = 0.5
			dome.height = 0.62
			dome.is_hemisphere = true
			_mi(dome, Color("#f2c21b"), Vector3(0, 0.54, 0), h)
			var brim2 := CylinderMesh.new()
			brim2.top_radius = 0.58
			brim2.bottom_radius = 0.6
			brim2.height = 0.04
			_mi(brim2, Color("#e0b010"), Vector3(0, 0.54, 0.05), h)
			_mi(_box(Vector3(0.1, 0.06, 0.9)), Color("#e0b010"), Vector3(0, 0.82, 0), h)
		"merchant":  # kenarlı keçe şapka ve tüy
			var b3 := CylinderMesh.new()
			b3.top_radius = 0.6
			b3.bottom_radius = 0.62
			b3.height = 0.05
			_mi(b3, Color("#6b3f22"), Vector3(0, 0.57, 0), h)
			var c3 := CylinderMesh.new()
			c3.top_radius = 0.36
			c3.bottom_radius = 0.42
			c3.height = 0.34
			_mi(c3, Color("#7a4a2a"), Vector3(0, 0.75, 0), h)
			var band3 := CylinderMesh.new()
			band3.top_radius = 0.425
			band3.bottom_radius = 0.425
			band3.height = 0.08
			_mi(band3, Color("#e8a91c"), Vector3(0, 0.62, 0), h)
			var fe := _mi(_box(Vector3(0.06, 0.5, 0.12)), Color("#e0574a"), Vector3(0.38, 0.87, -0.1), h)
			fe.rotation.z = -0.5


func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _beard() -> void:
	var at := _bone("head")
	var bd := SphereMesh.new()
	bd.radius = 0.3
	bd.height = 0.62
	var b := _mi(bd, Color("#eeeeee"), Vector3(0, -0.02, 0.48), at)
	b.scale = Vector3(0.9, 1.15, 0.45)
	b.rotation.x = 0.3
	# kırmızı fes
	var fez := CylinderMesh.new()
	fez.top_radius = 0.38
	fez.bottom_radius = 0.48
	fez.height = 0.42
	_mi(fez, Color("#9a2a2a"), Vector3(0, 0.9, 0), at)
	var tas := _mi(_box(Vector3(0.05, 0.3, 0.05)), Color("#ffd35a"), Vector3(0.36, 0.92, -0.1), at)
	tas.rotation.z = -0.3
	for sx in [-1.0, 1.0]:
		var mu := _mi(_box(Vector3(0.26, 0.08, 0.1)), Color("#f6f6f6"), Vector3(0.12 * sx, 0.3, 0.6), at)
		mu.rotation.z = -0.25 * sx


func _turban() -> void:
	var at := _bone("head")
	var t := TorusMesh.new()
	t.inner_radius = 0.38
	t.outer_radius = 0.62
	t.rings = 20
	t.ring_segments = 10
	var r := _mi(t, Color("#3a7cc4"), Vector3(0, 1.05, 0), at)
	r.scale = Vector3(0.82, 1.1, 0.82)
	var top := SphereMesh.new()
	top.radius = 0.36
	top.height = 0.42
	_mi(top, Color("#4a8ad4"), Vector3(0, 1.2, 0), at)
	var gem := SphereMesh.new()
	gem.radius = 0.08
	gem.height = 0.16
	var g := _mi(gem, Color("#ffd35a"), Vector3(0, 1.06, 0.5), at)
	g.material_override = Fx.add_mat(Color("#ffc23a"), 1.3)
