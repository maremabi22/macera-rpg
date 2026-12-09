extends Node3D
## Ana oyun: dünyayı kurar, girdileri okur, savaşı ve seviye sistemini yönetir.

const SAVE_PATH := "user://kayit.cfg"
const WORLD_R := 120.0
var CAM_OFF := Vector3(0, 8.5, 9.0)   # kamera kahramana göre nerede (Ayarlar'dan değişir)
const CAM_BASE_DIST := 12.38
const GOLD := Color("#ffd23f")

var hero: Hero
var preview := {}
var sel_gender := "erkek"
var sel_class := "savasci"
var monsters: Array[Monster] = []
var grid := {}
var cam: Camera3D
var overlay: Overlay
var playing := false
var dead := false
var saved := {}
var fade_mats: Array[ShaderMaterial] = []
var loots: Array = []
var bag_ui: BagUI
var bag_btn: Button
var skill_btn: Button
var skill_ui: SkillUI
var ui_open := false
var full_msg_t := 0.0

# yetenekler: her sınıfın kendi 3 yeteneği var (classes.gd)
var skill_cd := [0.0, 0.0, 0.0]
var hit_fx := ""
var leap := false       # Geri Sıçrama sürüyor (çarpma hasarı yok)
var traps: Array = []   # Okçu tuzakları
var rains: Array = []   # Ok Yağmuru bölgeleri  # şu an vuran yeteneğin kimliği: vuruşta efekt çıkar
var projectiles: Array = []  # uçan büyüler ve bıçaklar
var strikes: Array = []      # gökten düşen meteorlar
# altın, dükkân ve iksirler
const POTION_KEYS := ["can", "mana", "parsomen"]
var potion_cd := 0.0
var merchants: Array = []    # tüccarların yerleri (Vector3)
var markets: Array = []      # pazar tezgâhlarının yerleri (Vector3)
var npc_models: Array = []   # NPC modelleri (oyuncuya dönerler)
var market_ui: MarketUI
var upgrade_ui: UpgradeUI
var stash_ui: StashUI
var orbs: Array = []         # büyülü kürelerin yerleri (Vector3)
var runcus: Array = []       # Rün Ustası (kağıt satıcısı) yerleri
var orb_nodes: Array = []
var shop_ui: ShopUI
var shop_btn: Button
var stock: Array = []
var stock_lvl := -1
# görevler
var qs := {"story": 0, "active": false, "prog": 0, "rep": {}, "rep_prog": 0, "wing": 0, "wactive": false, "wstep": 0, "wprog": 0}
var npcs: Array = []         # {"id", "pos", "mark"}
var talk_btn: Button
var quest_ui: QuestUI
var pending_hunt := {}
var pet_node: Pet
var dash_t := 0.0
var dash_dir := Vector3.FORWARD
var dash_hit: Array = []
var slam_t := 0.0
var shake := 0.0
const FADE_SHADER := preload("res://fade.gdshader")

# girdi
var joy_index := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO
var atk_touch := -1
var atk_held := false
var atk_cd := 0.0
var pending_hit := -1.0
var save_t := 0.0

# arayüz
var menu: Control
var name_edit: LineEdit
var btn_m: Button
var btn_f: Button
var class_btns := {}
var class_desc: Label
var btn_cont: Button
var acc_btn: Button
var death_ui: Control
var confirm_ui: Control
var confirm_lbl: Label
var fade_rect: ColorRect
var map_ui: MapUI


var kk: KaraKutu   # donma kaydedici

func _ready() -> void:
	randomize()
	kk = KaraKutu.new()
	add_child(kk)
	_build_env()
	add_child(ItemIcons.new())   # eşya simgelerini 3D modelden çizen yardımcı
	island = Island.new()
	island.game = self
	island.st = Island.fresh()
	add_child(island)
	_load_zone("cayir")
	cam = Camera3D.new()
	cam.fov = 45.0
	cam.far = 260.0
	add_child(cam)
	cam.position = Vector3(1.6, 1.9, 7.4)
	cam.look_at(Vector3(1.6, 1.0, 2.0))
	# kenarları hafifçe karartan sinematik çerçeve (arayüzün altında kalır)
	var vl := CanvasLayer.new()
	vl.layer = 0
	add_child(vl)
	var vig := ColorRect.new()
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := Shader.new()
	vs.code = "shader_type canvas_item;\nvoid fragment() { vec2 p = UV - 0.5; float v = smoothstep(0.35, 0.85, length(p * vec2(1.25, 1.0))); COLOR = vec4(0.02, 0.01, 0.03, v * 0.55); }"
	var vm := ShaderMaterial.new()
	vm.shader = vs
	vig.material = vm
	vl.add_child(vig)
	var ui := CanvasLayer.new()
	add_child(ui)
	overlay = Overlay.new()
	overlay.game = self
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(overlay)
	_load()
	sel_class = str(saved.get("cls", "savasci"))
	_make_previews()
	_build_menu(ui)
	_build_death(ui)
	bag_btn = _btn("Çanta", Color("#8a5a2b"))
	bag_btn.anchor_left = 1.0
	bag_btn.anchor_right = 1.0
	bag_btn.offset_left = -250
	bag_btn.offset_right = -36
	bag_btn.offset_top = 18
	bag_btn.offset_bottom = 82
	bag_btn.pressed.connect(open_bag)
	ui.add_child(bag_btn)
	bag_btn.hide()
	# Yetenek butonu çanta butonunun çocuğu: onunla birlikte görünür/gizlenir (haritanın altında)
	skill_btn = _btn("Yetenekler", Color("#6a4aa8"))
	skill_btn.position = Vector2(34, 270)
	skill_btn.size = Vector2(180, 56)
	skill_btn.add_theme_font_size_override("font_size", 22)
	skill_btn.pressed.connect(open_skills)
	bag_btn.add_child(skill_btn)
	skill_ui = SkillUI.new()
	skill_ui.game = self
	ui.add_child(skill_ui)
	skill_ui.hide()
	bag_ui = BagUI.new()
	bag_ui.game = self
	ui.add_child(bag_ui)
	bag_ui.hide()
	shop_ui = ShopUI.new()
	shop_ui.game = self
	ui.add_child(shop_ui)
	shop_ui.hide()
	market_ui = MarketUI.new()
	market_ui.game = self
	ui.add_child(market_ui)
	market_ui.hide()
	upgrade_ui = UpgradeUI.new()
	upgrade_ui.game = self
	ui.add_child(upgrade_ui)
	upgrade_ui.hide()
	stash_ui = StashUI.new()
	stash_ui.game = self
	ui.add_child(stash_ui)
	stash_ui.hide()
	shop_btn = _btn("Dükkân", Color("#e8a91c"))
	shop_btn.anchor_left = 0.5
	shop_btn.anchor_right = 0.5
	shop_btn.anchor_top = 1.0
	shop_btn.anchor_bottom = 1.0
	shop_btn.offset_left = -110
	shop_btn.offset_right = 110
	shop_btn.offset_top = -190
	shop_btn.offset_bottom = -120
	shop_btn.add_theme_font_size_override("font_size", 28)
	shop_btn.pressed.connect(_station_pressed)
	ui.add_child(shop_btn)
	shop_btn.hide()
	sound_btn = _btn("⚙", Color("#3a4f7a"))
	sound_btn.add_theme_font_size_override("font_size", 34)
	sound_btn.pressed.connect(open_sound)
	ui.add_child(sound_btn)
	sound_ui = SoundUI.new()
	sound_ui.game = self
	ui.add_child(sound_ui)
	sound_ui.hide()
	var gcf := ConfigFile.new()
	if gcf.load("user://gm.cfg") == OK:
		gm_look = bool(gcf.get_value("gm", "look", true))
	gm_btn = _btn("GM", Color("#7b3fe4"))
	gm_btn.add_theme_font_size_override("font_size", 28)
	gm_btn.pressed.connect(open_gm)
	ui.add_child(gm_btn)
	gm_btn.hide()
	cmd_btn = _btn("/", Color("#5a2fb0"))
	cmd_btn.add_theme_font_size_override("font_size", 30)
	cmd_btn.pressed.connect(open_console)
	ui.add_child(cmd_btn)
	cmd_btn.hide()
	console = GMConsole.new()
	console.game = self
	ui.add_child(console)
	console.hide()
	gm_ui = GMUI.new()
	gm_ui.game = self
	ui.add_child(gm_ui)
	gm_ui.hide()
	Online.changed.connect(update_gm)
	account_ui = AccountUI.new()
	account_ui.game = self
	ui.add_child(account_ui)
	account_ui.hide()
	quest_ui = QuestUI.new()
	quest_ui.game = self
	ui.add_child(quest_ui)
	quest_ui.hide()
	talk_btn = _btn("Konuş", Color("#c9a24a"))
	talk_btn.anchor_left = 0.5
	talk_btn.anchor_right = 0.5
	talk_btn.anchor_top = 1.0
	talk_btn.anchor_bottom = 1.0
	talk_btn.offset_left = -110
	talk_btn.offset_right = 110
	talk_btn.offset_top = -190
	talk_btn.offset_bottom = -120
	talk_btn.add_theme_font_size_override("font_size", 28)
	talk_btn.pressed.connect(open_talk)
	ui.add_child(talk_btn)
	talk_btn.hide()
	farm_ui = FarmUI.new()
	farm_ui.game = self
	ui.add_child(farm_ui)
	farm_ui.hide()
	act_btn = _btn("İnşa et", Color("#5a9a2f"))
	act_btn.anchor_left = 0.5
	act_btn.anchor_right = 0.5
	act_btn.anchor_top = 1.0
	act_btn.anchor_bottom = 1.0
	act_btn.offset_left = -110
	act_btn.offset_right = 110
	act_btn.offset_top = -190
	act_btn.offset_bottom = -120
	act_btn.add_theme_font_size_override("font_size", 28)
	act_btn.pressed.connect(func(): if not ui_open and not dead: island.do_action(hero.position))
	ui.add_child(act_btn)
	act_btn.hide()
	map_ui = MapUI.new()
	map_ui.game = self
	ui.add_child(map_ui)
	map_ui.hide()
	_build_confirm(ui)
	ui.move_child(death_ui, -1)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0, 0, 0, 0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(fade_rect)
	_select_class(sel_class)
	_select_gender(str(saved.get("gender", "erkek")))


## Menüdeki iki karakteri (erkek ve kız) seçili sınıfa göre oluşturur.
func _make_previews() -> void:
	for k in preview:
		preview[k].queue_free()
	preview.clear()
	for g in ["erkek", "kiz"]:
		var h := Hero.new()
		h.setup(g, "", sel_class)
		add_child(h)
		h.position = Vector3(-1.2 if g == "erkek" else 1.2, 0, 2)
		preview[g] = h


func skills() -> Array:
	return hero.cdata()["skills"] if hero != null else Classes.DATA["savasci"]["skills"]


# ---------------- Bölgeler (haritalar) ----------------
const ZONES := {
	"cayir": {
		"name": "Yeşil Çayır", "sub": "Seviye 1–10 bölgesi", "min_lvl": 1,
		"ground": "#4c8434", "patch": "#2a5a22", "dirt": "#9a7448", "plaza": "#7a6f62", "speck": "#f2e6a0", "fog": 0.0035, "fog_col": "#c9bfa8",
		"ambient": "#7083a6", "sun": 1.0, "sun_col": "#ffdcb0", "sky_top": "#3f78b8", "sky_hor": "#e6d4b4",
	},
	"orman": {
		"name": "Karanlık Orman", "sub": "Seviye 10–20 bölgesi", "min_lvl": 10,
		"ground": "#2c5233", "patch": "#17321e", "dirt": "#54422e", "speck": "#7dffd0", "fog": 0.011, "fog_col": "#34444f",
		"ambient": "#4f5c80", "sun": 0.6, "sun_col": "#c8d8ff", "sky_top": "#16283f", "sky_hor": "#5a6e7a",
	},
	"ada": {
		"name": "Senin Adan", "sub": "Huzurlu ada  ·  Ev kur, ürün yetiştir", "min_lvl": 1, "island": true,
		"ground": "#54923a", "patch": "#2a5a22", "dirt": "#9a7448", "plaza": "#857a6c", "speck": "#f2e6a0", "fog": 0.004, "fog_col": "#d2c6ae",
		"ambient": "#7a8eb0", "sun": 0.95, "sun_col": "#ffe4c0", "sky_top": "#4482c4", "sky_hor": "#ecdcc0",
	},
	"magara": {
		"name": "Magma Mağarası", "sub": "Zindan  ·  Seviye 5–8", "min_lvl": 5, "dungeon": true, "parent": "cayir",
		"ground": "#1a191f", "patch": "#0e0d12", "dirt": "#6a6672", "wall": "#4b4854", "fog": 0.012,
		"ambient": "#4a4560", "sun": 0.12, "sky_top": "#050508", "sky_hor": "#0c0c12",
		"mobs": ["sumuk", "sumuk", "mantar"], "lv": [5, 7], "boss": "kral_sumuk", "boss_lv": 8, "deco": "#ff7a2e",
	},
	"dag": {
		"name": "Karlı Dağlar", "sub": "Seviye 20–30 bölgesi", "min_lvl": 20,
		"ground": "#aebfd2", "patch": "#8ea4bc", "dirt": "#7a8696", "speck": "#ffffff", "fog": 0.0045, "fog_col": "#b8c8dc",
		"ambient": "#6f84ac", "sun": 0.78, "sun_col": "#e6eeff", "sky_top": "#4a76b4", "sky_hor": "#d0dcea",
	},
	"buzmagara": {
		"name": "Buz Mağarası", "sub": "Zindan  ·  Seviye 25–28", "min_lvl": 25, "dungeon": true, "parent": "dag",
		"ground": "#1b2432", "patch": "#0e1520", "dirt": "#6a8098", "wall": "#4d6480", "fog": 0.012,
		"ambient": "#4d6488", "sun": 0.15, "sky_top": "#04070c", "sky_hor": "#0a1018",
		"mobs": ["buzruh", "buzruh", "buzkurt", "trol"], "lv": [25, 27], "boss": "buzdevi", "boss_lv": 28, "deco": "#7fe0ff",
	},
	"yuva": {
		"name": "Kemik Yuvası", "sub": "Zindan  ·  Seviye 15–18", "min_lvl": 15, "dungeon": true, "parent": "orman",
		"ground": "#17121b", "patch": "#0b080e", "dirt": "#5c5068", "wall": "#3d3346", "fog": 0.012,
		"ambient": "#4a3a5c", "sun": 0.12, "sky_top": "#050308", "sky_hor": "#0c0810",
		"mobs": ["orumcek", "orumcek", "zmantar", "kurt"], "lv": [15, 17], "boss": "kralice", "boss_lv": 18, "deco": "#e8e0f0",
	},
}

var zone := "cayir"
var world: Node3D
var gates: Array = []
var paths: Array = []        # [açı, başlangıç, bitiş] (merkezden metre)
var clear_r := 18.0          # merkezdeki açıklık (köy meydanı / kamp)
var map_houses: Array = []   # haritada gösterilecek evler
var keep_clear: Array = []   # ağaç dikilmeyecek alanlar: [merkez, yarıçap]
var camps: Array = []        # canavar avlanma alanları: {c, r, lv, kinds, n, name}
var ambient: Ambient         # kelebekler, kuşlar, ateş böcekleri, yarasalar
var grass_nodes: Array = []  # çimen tutamları (düşük grafikte gizlenir)
var spinners: Array = []     # dönen parçalar (yel değirmeni): [düğüm, eksen, hız]
var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var gate_cd := 0.0
var pending_gate = null
# zindan
var walk: Array = []        # yürünebilir alan: ["c", merkez, yarıçap] ya da ["s", a, b, yarı genişlik]
var telegraphs: Array = []  # boss saldırı uyarı daireleri
var boss: Monster
var hero_light: OmniLight3D
# ada
var island: Island
var farm_ui: FarmUI
var act_btn: Button
var dock_pos := Vector2.ZERO   # köydeki iskele (adadan dönünce buraya çıkılır)

func is_dungeon() -> bool:
	return ZONES[zone].get("dungeon", false)


func _build_env() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.5
	# sinematik görünüm: film tonu, biraz daha kontrast, daha az şeker renk
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 0.95
	env.adjustment_brightness = 1.0
	# parlayan şeyler (lav, rün, büyü) çevresine hafif ışık saçar
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.9
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -35, 0)   # alçak güneş: uzun gölgeler
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.55          # gölgeler simsiyah değil, yarı saydam
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


func _apply_env(z: Dictionary) -> void:
	sky_mat.sky_top_color = Color(z["sky_top"])
	sky_mat.sky_horizon_color = Color(z["sky_hor"])
	sky_mat.ground_bottom_color = Color(z["patch"])
	sky_mat.ground_horizon_color = Color(z["sky_hor"])
	env.ambient_light_color = Color(z["ambient"])
	env.ambient_light_energy = 0.6 if z.get("dungeon", false) else 0.85   # gölgede kalan yerler de görünsün
	sun.light_energy = z["sun"]
	sun.light_color = Color(z.get("sun_col", "#ffffff"))
	# uzaklar hafif sisli: dağlar derinlik kazanır
	env.fog_enabled = float(z.get("fog", 0.0)) > 0.0
	env.fog_density = float(z.get("fog", 0.0))
	env.fog_light_color = Color(z.get("fog_col", z["sky_hor"])) if not z.get("dungeon", false) else Color("#07060a")
	env.fog_sky_affect = 0.0


## Bir bölgeyi sıfırdan kurar (eski bölge silinir).
## Karakterin etrafında soluk menzil halkası: skill/saldırı menzilini gösterir.
var range_ring: MeshInstance3D = null
var range_r := -1.0

func ring_radius() -> float:
	var cd: Dictionary = hero.cdata()
	if bool(cd.get("ranged", false)):
		return float(cd["reach"])
	return 9.0 if hero.cls == "suikastci" else 5.0   # Gölge Adımı / Yer Sarsıntısı menzili


func _update_range_ring() -> void:
	var show := playing and not dead and hero != null and zone != "ada"
	if range_ring == null:
		if not show:
			return
		range_ring = MeshInstance3D.new()
		range_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.vertex_color_use_as_albedo = true
		m.no_depth_test = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.render_priority = -10
		range_ring.material_override = m
		add_child(range_ring)
	range_ring.visible = show
	if not show:
		return
	var r := ring_radius()
	if not is_equal_approx(r, range_r):
		range_r = r
		range_ring.mesh = _ring_mesh(r)
	range_ring.position = Vector3(hero.position.x, hero.position.y + 0.08, hero.position.z)


## İnce halka + içinde çok soluk bir bant (kenara doğru kaybolur).
func _ring_mesh(r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 112
	var bands := [[r - 0.05, r + 0.05, Color(1, 1, 1, 0.26), Color(1, 1, 1, 0.26)],
		[r - 0.6, r - 0.05, Color(0.7, 0.85, 1.0, 0.0), Color(0.7, 0.85, 1.0, 0.07)]]
	for b in bands:
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var d0 := Vector3(sin(a0), 0, cos(a0))
			var d1 := Vector3(sin(a1), 0, cos(a1))
			var ri: float = b[0]
			var ro: float = b[1]
			var ci: Color = b[2]
			var co: Color = b[3]
			for v in [[d0 * ri, ci], [d0 * ro, co], [d1 * ro, co], [d0 * ri, ci], [d1 * ro, co], [d1 * ri, ci]]:
				st.set_color(v[1])
				st.add_vertex(v[0])
	return st.commit()


func _load_zone(z: String) -> void:
	kk.zone = z
	kk.note("bölge yükleniyor: " + z)
	if world != null:
		world.free()
	monsters.clear()
	for L in loots:
		L["node"].queue_free()   # yerdeki eşyalar bölgeyle birlikte kaybolur
	loots.clear()
	grid.clear()
	fade_mats.clear()
	gates.clear()
	map_houses.clear()
	keep_clear.clear()
	camps.clear()
	spinners.clear()
	grass_nodes.clear()
	merchants.clear()
	markets.clear()
	orbs.clear()
	runcus.clear()
	orb_nodes.clear()
	npc_models.clear()
	npcs.clear()
	walk.clear()
	telegraphs.clear()    # düğümleri world ile birlikte silindi
	projectiles.clear()
	strikes.clear()
	traps.clear()
	rains.clear()
	boss = null
	ambient = null
	zone = z
	castle_on = false
	roads.clear()
	terrain_amp = 0.0
	flats.clear()
	world = Node3D.new()
	add_child(world)
	_apply_env(ZONES[z])
	if ZONES[z].get("dungeon", false):
		_build_dungeon(ZONES[z])
	elif z == "orman":
		_build_orman()
		_spawn_monsters()
	elif z == "dag":
		_build_dag()
		_spawn_monsters()
	elif z == "ada":
		clear_r = 0.0
		paths = []
		island.build_world(world)
	else:
		_build_cayir()
		_spawn_monsters()
	_drape(world)
	ambient = Ambient.new()
	world.add_child(ambient)
	ambient.setup("cayir" if z == "ada" else z, hero.position if hero != null else zone_spawn())
	_update_hero_light()
	_update_npc_marks()


## Zindanda kahramanın etrafını aydınlatan ışık.
func _update_hero_light() -> void:
	if hero == null:
		return
	if hero_light == null:
		hero_light = OmniLight3D.new()
		hero_light.light_color = Color("#ffd9a8")
		hero_light.light_energy = 1.4
		hero_light.omni_range = 10.0
		hero_light.position = Vector3(0, 3.0, 0)
		hero.add_child(hero_light)
	hero_light.visible = is_dungeon()


## Bölgede doğulan / uyanılan yer.
func zone_spawn() -> Vector3:
	if zone == "ada":
		return Vector3(0, 0, 29)
	if zone == "orman":
		return Vector3(-100, 0, 3)
	if zone == "dag":
		return Vector3(0, 0, -96)
	if is_dungeon():
		return Vector3.ZERO
	return Vector3.ZERO


func _inst(mesh: Mesh, col: Color, pos: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Hero.mat(col)
	mi.position = pos
	(parent if parent else world).add_child(mi)
	return mi

func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _disc(r: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = 0.04
	c.radial_segments = 40
	return c

func _glow_mat(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if col.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


var roads: Array = []        # kıvrımlı yollar: her biri nokta listesi (Vector2)
var terrain_amp := 0.0       # tepelerin yüksekliği (metre); 0 = düz bölge
var flats: Array = []        # düz kalan yerler: [merkez Vector2, yarıçap]

## Zeminin (x, z) noktasındaki yüksekliği. ground.gdshader'daki hills() ile aynı formül.
func ground_h(x: float, z: float) -> float:
	if terrain_amp <= 0.0:
		return 0.0
	var n := 0.55 * sin(x * 0.041 + 1.3) * cos(z * 0.047 - 0.7) \
		+ 0.3 * sin(x * 0.083 + z * 0.061 + 2.0) \
		+ 0.15 * cos(z * 0.12 - x * 0.07 + 0.5)
	var h := maxf(n, -0.3) + 0.3
	var m := 1.0
	for f in flats:
		var d := Vector2(x, z).distance_to(f[0])
		m = minf(m, smoothstep(float(f[1]), float(f[1]) + 12.0, d))
	return terrain_amp * h * m

func gh(p: Vector3) -> float:
	return ground_h(p.x, p.z)


## Bölge kurulduktan sonra: dünyadaki her şeyi zeminin yüksekliğine oturtur
## (evler, ağaçlar, çimenler, kayalar, NPC'ler…). Hareket edenler her karede ayrıca oturtulur.
func _drape(n: Node3D) -> void:
	if terrain_amp <= 0.0:
		return
	for c in n.get_children():
		if c.has_meta("no_drape"):
			continue
		if c is MultiMeshInstance3D:
			var mm: MultiMesh = c.multimesh
			for i in mm.instance_count:
				var t := mm.get_instance_transform(i)
				t.origin.y += ground_h(t.origin.x, t.origin.z)
				mm.set_instance_transform(i, t)
		elif c is Node3D:
			c.position.y += ground_h(c.position.x, c.position.z)

## Yolun "along" metre ilerisindeki noktası: kaleden/kamptan düz çıkar, sonra kıvrılır, kapıya düz varır.
func road_at(pa: Array, along: float) -> Vector2:
	var a: float = pa[0]
	var s0: float = pa[1]
	var e: float = float(pa[2]) + 3.0
	var d := Vector2(sin(a), cos(a))
	var side := Vector2(d.y, -d.x)
	var w0 := (CASTLE_S + 3.0) if castle_on else s0 + 4.0
	var env := smoothstep(w0, w0 + 12.0, along) * (1.0 - smoothstep(e - 22.0, e - 4.0, along))
	var ph := a * 3.7
	var off := (5.5 * sin((along - w0) / maxf(20.0, e - w0) * TAU * 1.0 + ph) + 1.6 * sin(along * 0.23 + ph * 2.0)) * env
	return d * along + side * off

func _road_pts(pa: Array) -> Array:
	var out: Array = []
	var s0: float = pa[1]
	var e: float = float(pa[2]) + 3.0
	var n := maxi(2, int((e - s0) / 7.0))
	for i in n + 1:
		out.append(road_at(pa, lerpf(s0, e, float(i) / n)))
	return out


## Zemin: tek bir büyük düzlem; çimen, yollar ve meydan zemin shader'ında çizilir.
## circles: [[merkez, yarıçap]] toprak açıklıklar.
func _build_ground(z: Dictionary, circles: Array = [], plaza_r := 0.0, plaza_style := 0) -> void:
	var segs: Array = []
	roads.clear()
	for pa in paths:
		var pts := _road_pts(pa)
		roads.append(pts)
		for i in pts.size() - 1:
			segs.append([pts[i], pts[i + 1], 1.7])
	var pm := PlaneMesh.new()
	pm.size = Vector2(460, 460)
	if terrain_amp > 0.0:
		pm.subdivide_width = 190
		pm.subdivide_depth = 190
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	var gm: ShaderMaterial = Decor.ground_mat(z, segs, circles, plaza_r, plaza_style)
	gm.set_shader_parameter("terrain_amp", terrain_amp)
	var fv: Array = []
	for f in flats.slice(0, 10):
		fv.append(Vector4(f[0].x, f[0].y, float(f[1]), 0))
	while fv.size() < 10:
		fv.append(Vector4.ZERO)
	gm.set_shader_parameter("flats", PackedVector4Array(fv))
	gm.set_shader_parameter("flat_n", mini(flats.size(), 10))
	mi.material_override = gm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_drape", true)
	world.add_child(mi)


const CASTLE_S := 20.0       # kalenin yarı genişliği (duvardan merkeze, metre)
const CASTLE_ROT := 0.3      # kale yolların yönüne göre döndürülmüş
var castle_on := false

func _build_cayir() -> void:
	clear_r = CASTLE_S * 1.45   # kale ve çevresinde ağaç yok
	castle_on = true
	var north := 0.3 + PI
	var east := 0.3 + PI / 2
	paths = [[0.3, 8.0, 54.0], [east, 8.0, 58.0], [north, 8.0, 112.0], [0.3 + PI * 1.5, 8.0, 54.0]]
	var z: Dictionary = ZONES["cayir"]
	# köyün dışında yel değirmeni ve buğday tarlaları
	var mill_a := 0.3 + PI * 0.75
	var mdir := Vector2(sin(mill_a), cos(mill_a))
	var mside := Vector2(mdir.y, -mdir.x)
	var mill := mdir * 44.0
	var pond_a := 0.3 + PI * 0.25
	var pond := Vector2(sin(pond_a), cos(pond_a)) * 44.0
	terrain_amp = 4.2
	flats = [[Vector2.ZERO, CASTLE_S * 1.5], [pond, 11.0], [mill, 17.0],
		[Vector2(sin(east), cos(east)) * 58.0, 6.0], [Vector2(sin(north), cos(north)) * 112.0, 6.0]]
	_plan_camps(CAMPS_CAYIR, [[mill, 13.0], [pond, 11.0]])
	_build_ground(z, [[mill, 4.5], [pond, 9.0]] + _camp_circles(), 12.5, 1)
	_pond(pond)
	_castle()   # kale içinde ev yok: NPC'ler kendi tezgâhlarının arkasında durur
	var wm := Decor.place(world, "building_windmill_blue", Vector3(mill.x, 0, mill.y), mill_a + PI, 6.5)
	var fan := wm.find_child("building_windmill_top_fan_blue", true, false) as Node3D
	if fan != null:
		spinners.append([fan, Vector3(0, 0, 1), 0.8])
	_add_obstacle(mill, 3.2)
	map_houses.append(mill)
	keep_clear.append([mill, 7.0])
	for s in [-1.0, 1.0]:
		var fp: Vector2 = mill + mside * 11.0 * s + mdir * 2.0
		Decor.place(world, "building_grain", Vector3(fp.x, 0, fp.y), mill_a + PI / 2, 4.2, false)
		keep_clear.append([fp, 6.5])
	# meydan girişlerinde fener direkleri
	for i in 4:
		for s in [-1.0, 1.0]:
			var a: float = 0.3 + i * PI / 2 + 0.3 * s
			var lp := Vector3(sin(a), 0, cos(a)) * 12.8
			Decor.place(world, "post_lantern", lp, a + PI / 2 * s, 1.0)
			_add_obstacle(Vector2(lp.x, lp.z), 0.3)
	_merchant(Vector3(-5.0, 0, -4.5), 0.5)
	_npc("pazarci", Vector3(-6.5, 0, 4.5), atan2(6.5, -4.5))
	markets.append(Vector3(-6.5, 0, 4.5))
	_npc("muhtar", Vector3(4.5, 0, -8.0), -0.5)
	_npc("usta", Vector3(7.5, 0, 2.0), -1.9)
	_magic_orb(Vector3(6.2, 0, 6.4))
	_npc("runcu", Vector3(3.9, 0, 8.4), atan2(-3.9, -8.4))
	runcus.append(Vector3(3.9, 0, 8.4))
	_gate(Vector3(sin(north), 0, cos(north)) * 112.0, north, "orman")
	_gate(Vector3(sin(east), 0, cos(east)) * 58.0, east, "magara", "cave")
	_build_nature()


func _build_orman() -> void:
	clear_r = 9.0
	paths = [[-PI / 2, 0.0, 112.0], [0.0, 8.0, 112.0], [PI * 0.75, 8.0, 62.0]]
	var z: Dictionary = ZONES["orman"]
	var grave := Vector2(sin(1.1), cos(1.1)) * 36.0
	terrain_amp = 3.6
	flats = [[Vector2.ZERO, 10.0], [Vector2(-101, -2), 13.0], [grave, 10.0], [Vector2(-112, 0), 6.0],
		[Vector2(sin(PI * 0.75), cos(PI * 0.75)) * 62.0, 6.0], [Vector2(0, 112), 6.0]]
	_plan_camps(CAMPS_ORMAN, [[grave, 9.0], [Vector2(-101, -2), 14.0], [Vector2.ZERO, 8.0]])
	_build_ground(z, [[Vector2(-101, -2), 7.5], [grave, 7.0]] + _camp_circles(), 8.0, 0)
	# orman ortasında eski taş halka ve parlayan rün dairesi
	for i in 8:
		var a := i * TAU / 8.0
		var p := Vector3(sin(a), 0, cos(a)) * 6.5
		if i % 3 == 2:
			Decor.place(world, "dungeon/column.gltf.glb", p, a, 1.3)
		else:
			var pl := Decor.place(world, "pillar", p, a, 0.55)
			pl.scale.y = 0.45 + (i % 2) * 0.2
		_add_obstacle(Vector2(p.x, p.z), 0.6)
	var rc := Decor.rune_circle(5.6, Color("#3dffb0"), 0.55, 0.15)
	rc.position.y = 0.03
	world.add_child(rc)
	_gate(Vector3(-112.0, 0, 0), -PI / 2, "cayir")
	_gate(Vector3(sin(PI * 0.75), 0, cos(PI * 0.75)) * 62.0, PI * 0.75, "yuva", "cave")
	_gate(Vector3(0, 0, 112.0), 0.0, "dag")
	# avcı kampı
	_campfire(Vector3(-101, 0, -3.5))
	_merchant(Vector3(-96.5, 0, -5.5), -0.4)
	_npc("avci", Vector3(-105.0, 0, -5.0), 0.55)
	Decor.place(world, "tent", Vector3(-108.5, 0, -7.0), 1.1, 5.5)
	_add_obstacle(Vector2(-108.5, -7.0), 1.5)
	Decor.place(world, "resource_lumber", Vector3(-98.5, 0, 0.8), 0.3, 4.5)
	Decor.place(world, "crate_A_big", Vector3(-94.0, 0, -4.0), 0.6, 4.5)
	Decor.place(world, "barrel", Vector3(-94.2, 0, -2.8), 0.0, 4.5)
	# çayıra giden yolda fenerler
	var k := 0
	for x in range(-22, -96, -15):
		var s := 1.0 if k % 2 == 0 else -1.0
		var rp := road_at(paths[0], float(-x))
		var lp := Vector3(rp.x, 0, rp.y + 2.6 * s)
		Decor.place(world, "post_lantern", lp, PI / 2 * s, 1.0)
		_add_obstacle(Vector2(lp.x, lp.z), 0.3)
		_lamp(lp + Vector3(0, 2.6, -0.8 * s), Color("#ffb860"), 1.3, 7.0)
		k += 1
	_graveyard(grave)
	_build_forest()


## Karlı Dağlar: ortada Dağ Rehberi'nin kampı, doğuda donmuş göl, kuzeydoğuda Buz Mağarası.
func _build_dag() -> void:
	clear_r = 10.0
	var cave_a := 0.65
	var lake_a := PI * 1.45
	var lake := Vector2(sin(lake_a), cos(lake_a)) * 46.0
	paths = [[PI, 0.0, 112.0], [cave_a, 8.0, 66.0], [lake_a, 8.0, 34.0]]
	var z: Dictionary = ZONES["dag"]
	terrain_amp = 5.2
	flats = [[Vector2.ZERO, 12.0], [lake, 13.0], [Vector2(0, -112), 6.0], [Vector2(sin(cave_a), cos(cave_a)) * 66.0, 6.0]]
	_plan_camps(CAMPS_DAG, [[lake, 13.0], [Vector2.ZERO, 10.0]])
	_build_ground(z, [[Vector2.ZERO, 7.5]] + _camp_circles(), 9.0, 0)
	_frozen_lake(lake)
	_gate(Vector3(0, 0, -112.0), PI, "orman")
	_gate(Vector3(sin(cave_a), 0, cos(cave_a)) * 66.0, cave_a, "buzmagara", "cave")
	# Dağ Rehberi'nin kampı
	_campfire(Vector3(0, 0, 0))
	_npc("rehber", Vector3(3.6, 0, -2.8), -0.9)
	_merchant(Vector3(-4.5, 0, 3.5), 2.3)
	Decor.place(world, "tent", Vector3(-4.0, 0, -5.5), 0.6, 5.5)
	_add_obstacle(Vector2(-4.0, -5.5), 1.5)
	Decor.place(world, "crate_A_big", Vector3(5.5, 0, 3.0), 0.4, 4.5)
	_add_obstacle(Vector2(5.5, 3.0), 0.5)
	Decor.place(world, "barrel", Vector3(6.3, 0, 2.0), 0.0, 4.5)
	_add_obstacle(Vector2(6.3, 2.0), 0.45)
	# orman kapısına giden yolda fenerler
	var k := 0
	for d in range(20, 104, 16):
		var s := 1.0 if k % 2 == 0 else -1.0
		var lp := Vector3(2.6 * s, 0, -float(d))
		Decor.place(world, "post_lantern", lp, PI / 2 * s, 1.0)
		_add_obstacle(Vector2(lp.x, lp.z), 0.3)
		_lamp(lp + Vector3(-0.8 * s, 2.6, 0), Color("#9fd8ff"), 1.2, 7.0)
		k += 1
	# yer yer parlayan buz kristali kümeleri
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	for i in 14:
		var a := rng.randf() * TAU
		var p := Vector2(sin(a), cos(a)) * rng.randf_range(16.0, 112.0)
		if _near_path(p, 4.0) or _in_camp(p, 0.5) or p.distance_to(lake) < 12.0:
			continue
		_ice_cluster(p, rng)
	_plant_trees(SNOW_TREES, 200, 13.0, Color.WHITE, Color("#dfe8f2"))
	_build_border(Color("#e2ecf6"), Color("#eef4fa"))
	_rocks(70, Color("#c9d4e2"))
	_dots(320, [Color("#ffffff"), Color("#bff4ff")], 0.07, 0.05, true)
	_grass(1800, Color("#6f8578"), Color("#e4f0ee"))


const SNOW_TREES := [["mt_kar_cam", 0.72, 0.9, 1.4, 0.4, 0.001], ["mt_buz", 0.86, 0.85, 1.2, 0.4, 0.0015],
	["tree_dead_medium", 1.0, 1.0, 1.3, 0.35, 0.0]]


## Donmuş göl: parlak buz yüzeyi, kenarlarında kar yığınları ve kırık buz parçaları.
func _frozen_lake(c: Vector2) -> void:
	var ice := MeshInstance3D.new()
	ice.mesh = _disc(9.0)
	var im := StandardMaterial3D.new()
	im.albedo_color = Color("#9fd2ee")
	im.roughness = 0.05
	im.metallic = 0.3
	im.emission_enabled = true
	im.emission = Color("#5fb8e8")
	im.emission_energy_multiplier = 0.15
	ice.material_override = im
	ice.position = Vector3(c.x, 0.05, c.y)
	ice.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(ice)
	for i in 6:   # buz çatlakları
		var a := i * TAU / 6.0 + 0.3
		var cr := _inst(_box(Vector3(0.06, 0.02, 5.0 + (i % 3))), Color("#e8f8ff"), Vector3(c.x, 0.07, c.y) + Vector3(sin(a), 0, cos(a)) * 2.6)
		cr.rotation.y = a
	for i in 16:   # kenarda kar yığınları
		var a := i * TAU / 16.0
		var p := Vector3(c.x, 0, c.y) + Vector3(sin(a), 0, cos(a)) * 9.4
		_inst(_disc(0.9 + (i % 3) * 0.3), Color("#f4f8fc"), p + Vector3(0, 0.12, 0)).scale = Vector3(1, 1, 1)
	keep_clear.append([c, 12.0])
	var sgn := Label3D.new()
	sgn.text = "Donmuş Göl"
	sgn.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sgn.font_size = 48
	sgn.outline_size = 12
	sgn.pixel_size = 0.0085
	sgn.modulate = Color("#cfefff")
	sgn.position = Vector3(c.x, 2.6, c.y)
	world.add_child(sgn)


func _ice_cluster(p: Vector2, rng: RandomNumberGenerator) -> void:
	var g := Node3D.new()
	g.position = Vector3(p.x, 0, p.y)
	world.add_child(g)
	var col := Color("#8fe6ff")
	for i in 5:
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = rng.randf_range(0.18, 0.32)
		c.height = rng.randf_range(0.9, 2.0)
		c.radial_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = _glow_mat(col.lerp(Color.WHITE, rng.randf() * 0.4))
		mi.position = Vector3(rng.randf_range(-0.5, 0.5), c.height * 0.4, rng.randf_range(-0.5, 0.5))
		mi.rotation = Vector3(rng.randf_range(-0.4, 0.4), 0, rng.randf_range(-0.4, 0.4))
		g.add_child(mi)
	_add_obstacle(p, 0.8)


## Ormanda eski mezarlık: mezar taşları, mumlu sunak ve kırık çitler.
func _graveyard(c: Vector2) -> void:
	keep_clear.append([c, 8.5])
	var face := atan2(-c.x, -c.y)
	var g := Node3D.new()
	g.position = Vector3(c.x, 0, c.y)
	g.rotation.y = face
	world.add_child(g)
	for row in 2:
		for col in 3:
			var lp := Vector3((col - 1) * 2.6 + randf_range(-0.3, 0.3), 0, -1.0 + row * 2.8)
			Decor.place(g, "gravestone" if (row + col) % 2 == 0 else "grave_A", lp, randf_range(-0.25, 0.25), 0.8)
			var wp := g.transform * lp
			_add_obstacle(Vector2(wp.x, wp.z), 0.6)
	Decor.place(g, "shrine_candles", Vector3(0, 0, 4.6), PI, 1.3)
	var sp := g.transform * Vector3(0, 0, 4.6)
	_add_obstacle(Vector2(sp.x, sp.z), 0.9)
	_lamp(g.transform * Vector3(0, 1.8, 3.6), Color("#ffa040"), 1.6, 8.0)
	for i in 7:
		var a := PI * 0.25 + i * (PI * 1.5) / 6.0
		var fp := Vector3(sin(a), 0, cos(a)) * 7.2
		Decor.place(g, "fence_broken" if i % 2 == 0 else "fence", fp, a + PI / 2, 0.7)
	for d in [["skull", Vector3(2.8, 0, -3.0), 0.45], ["bone_A", Vector3(-2.5, 0.05, -3.4), 0.7], ["ribcage", Vector3(-3.6, 0.2, 2.2), 0.6]]:
		Decor.place(g, d[0], d[1], randf() * TAU, d[2])


## Bir ışık noktası (fener, mum).
func _lamp(pos: Vector3, col: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.position = pos
	world.add_child(l)


const HOUSE_FIT := {"building_tavern_blue": [4.9, 3.1], "building_home_A_blue": [5.6, 2.4],
	"building_blacksmith_blue": [4.6, 2.9], "building_home_B_blue": [5.3, 2.6]}

## Köyü çevreleyen kale: dört yanda kapılı sur, köşelerde kuleler, bir köşede kale burcu.
## Sur ve kuleler karakterin önünü kapatınca şeffaflaşır (ağaçlar gibi).
func _castle() -> void:
	var S := CASTLE_S
	var walls: Array = []
	var gates_x: Array = []
	var towers: Array = []
	for i in 4:
		var a := CASTLE_ROT + i * PI / 2
		var dir := Vector2(sin(a), cos(a))
		var tan := Vector2(dir.y, -dir.x)
		var c := dir * S
		for k in [-2, -1, 0, 1, 2]:
			var p: Vector2 = c + tan * (k * 8.0)
			var xf := Decor.xform(Vector3(p.x, 0, p.y), a, 4.0)
			if k == 0:
				gates_x.append(xf)
			else:
				walls.append(xf)
		# duvar boyunca engeller (kapı açıklığı hariç)
		var u := -S
		while u <= S:
			if absf(u) > 2.6:
				_add_obstacle(c + tan * u, 1.8)
			u += 2.0
		var corner := c + tan * S
		towers.append(Decor.xform(Vector3(corner.x, 0, corner.y), a, 4.4))
		_add_obstacle(corner, 2.6)
		# kapının iki yanında küçük kuleler
		for sd in [-1.0, 1.0]:
			var tp: Vector2 = c + tan * 4.4 * sd + dir * 0.4
			towers.append(Decor.xform(Vector3(tp.x, 0, tp.y), a, 3.0))
			_add_obstacle(tp, 1.6)
	Decor.multi(world, "wall_straight", walls, [], fade_mats)
	Decor.multi(world, "wall_straight_gate", gates_x, [], fade_mats)
	var big: Array = []
	var small: Array = []
	for t in towers:
		(big if (t as Transform3D).basis.get_scale().x > 4.0 else small).append(t)
	Decor.multi(world, "building_tower_A_blue", big, [], fade_mats)
	Decor.multi(world, "building_tower_base_blue", small, [], fade_mats)
	# kale burcu (eskiden 4. evin yeri)
	var ka := 0.3 + PI / 4 + 3 * PI / 2
	var kp := Vector2(sin(ka), cos(ka)) * 14.5
	Decor.multi(world, "building_castle_blue", [Decor.xform(Vector3(kp.x, 0, kp.y), ka + PI, 3.3)], [], fade_mats)
	_add_obstacle(kp, 3.6)
	map_houses.append(kp)


func _house(pos: Vector3, rot: float, model := "building_home_A_blue") -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation.y = rot
	world.add_child(h)
	var fit: Array = HOUSE_FIT.get(model, [5.0, 2.6])
	Decor.place(h, model, Vector3.ZERO, 0.0, fit[0])
	for pr in [["barrel", Vector3(fit[1] + 0.4, 0, 1.4), 4.5], ["crate_A_big", Vector3(-fit[1] - 0.3, 0, 1.2), 4.5],
			["crate_B_small", Vector3(-fit[1] - 0.2, 0.95, 1.2), 4.0], ["sack", Vector3(-fit[1] + 0.5, 0, 2.0), 6.0]]:
		Decor.place(h, pr[0], pr[1], randf() * TAU, pr[2])
		var wp := h.transform * (pr[1] as Vector3)
		_add_obstacle(Vector2(wp.x, wp.z), 0.45)
	if model == "building_blacksmith_blue":
		Decor.place(h, "weaponrack", Vector3(fit[1] + 0.2, 0, -1.2), PI / 2, 5.0)
	_add_obstacle(Vector2(pos.x, pos.z), fit[1])
	map_houses.append(Vector2(pos.x, pos.z))


## Kapı renkleri: [girdap koyu, girdap açık, ışık]
const GATE_COLS := {"orman": ["#0f9a5a", "#c8ffe0", "#4dffa8"], "cayir": ["#d08a10", "#fff4c0", "#ffd070"],
	"magara": ["#2aa52a", "#e0ffb0", "#7aff5a"], "yuva": ["#8a20c8", "#f4d0ff", "#c070ff"],
	"dag": ["#2a7ad0", "#e8f6ff", "#8fd8ff"], "buzmagara": ["#1aa0d8", "#e0fbff", "#7fe8ff"]}

## Bölgeler arası geçit kapısı. style: "arch" (taş kemer), "cave" (mağara ağzı), "pad" (zindandan çıkış)
func _gate(pos: Vector3, rot: float, to: String, style := "arch") -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = rot
	world.add_child(g)
	var tz: Dictionary = ZONES[to]
	var gc: Array = GATE_COLS.get(to, GATE_COLS["cayir"])
	var ca := Color(gc[0])
	var cb := Color(gc[1])
	var cl := Color(gc[2])
	var swirl: Node3D
	var label_y := 7.6
	if style == "cave":
		swirl = _gate_cave(g, to, ca, cb, cl)
		label_y = 6.4
	else:
		swirl = _gate_arch(g, ca, cb, cl, style == "pad")
		if style == "pad":
			label_y = 6.2
	g.add_child(_gate_label(tz, label_y))
	gates.append({"pos": pos, "to": to, "swirl": swirl})


## Taş kemerli büyü kapısı: basamaklı platform, rün dairesi, dönen girdap, iki yanda meşale.
func _gate_arch(g: Node3D, ca: Color, cb: Color, cl: Color, small: bool) -> Node3D:
	var k := 1.0 if small else 1.3
	var stone := Color("#6a6d78")
	var c1 := CylinderMesh.new()
	c1.top_radius = 3.5 * k
	c1.bottom_radius = 3.7 * k
	c1.height = 0.1
	c1.radial_segments = 48
	_inst(c1, stone.darkened(0.3), Vector3(0, 0.05, 0), g).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var c2 := CylinderMesh.new()
	c2.top_radius = 2.8 * k
	c2.bottom_radius = 2.9 * k
	c2.height = 0.08
	c2.radial_segments = 48
	_inst(c2, stone.darkened(0.12), Vector3(0, 0.12, 0), g).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rc := Decor.rune_circle(3.4 * k, cl, 1.0, 0.35)
	rc.position.y = 0.17
	g.add_child(rc)
	Decor.place(g, "arch", Vector3(0, 0.16, 0), 0.0, k)
	var v := Decor.vortex(3.0 * k, 3.65 * k, ca, cb, true)
	v.position = Vector3(0, 0.16 + 1.83 * k, 0)
	g.add_child(v)
	for s in [-1.0, 1.0]:
		var pw := g.transform * Vector3(1.78 * k * s, 0, 0)
		_add_obstacle(Vector2(pw.x, pw.z), 0.45 * k)
		_brazier(g, Vector3(3.3 * k * s, 0, 0.9), cl)
	# kemerin üstünde dönen kristal
	var cr := SphereMesh.new()
	cr.radius = 0.32
	cr.height = 1.1
	cr.radial_segments = 4
	cr.rings = 2
	var crystal := MeshInstance3D.new()
	crystal.mesh = cr
	crystal.material_override = _glow_mat(cb)
	crystal.position = Vector3(0, 0.16 + 4.41 * k + 0.75, 0)
	g.add_child(crystal)
	var sp := Decor.sparkles(cb, Vector3(1.3 * k, 1.4 * k, 0.25), 34, 0.7)
	sp.position = Vector3(0, 1.6 * k, 0)
	g.add_child(sp)
	var light := OmniLight3D.new()
	light.light_color = cl
	light.light_energy = 2.4
	light.omni_range = 9.0 * k
	light.position = Vector3(0, 2.4 * k, 1.0)
	g.add_child(light)
	return crystal


## Taş kaide üstünde yanan ateş çanağı.
func _brazier(parent: Node3D, pos: Vector3, glow: Color) -> void:
	var base := CylinderMesh.new()
	base.top_radius = 0.22
	base.bottom_radius = 0.32
	base.height = 1.1
	base.radial_segments = 8
	_inst(base, Color("#6f727b"), pos + Vector3(0, 0.55, 0), parent)
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.42
	bowl.bottom_radius = 0.2
	bowl.height = 0.3
	bowl.radial_segments = 10
	_inst(bowl, Color("#3c3c44"), pos + Vector3(0, 1.22, 0), parent)
	var f := Decor.fire(1.3, glow.lerp(Color("#ff8a2a"), 0.5))
	f.position = pos + Vector3(0, 1.4, 0)
	parent.add_child(f)
	var core := SphereMesh.new()
	core.radius = 0.2
	core.height = 0.35
	var cm := MeshInstance3D.new()
	cm.mesh = core
	cm.material_override = _glow_mat(Color("#ffd080"))
	cm.position = pos + Vector3(0, 1.38, 0)
	parent.add_child(cm)
	var pw := parent.transform * pos
	_add_obstacle(Vector2(pw.x, pw.z), 0.4)


## Kayalık tepenin içine açılan mağara girişi.
func _gate_cave(g: Node3D, to: String, ca: Color, cb: Color, cl: Color) -> Node3D:
	var rock := Color("#8f8b96") if to == "magara" else Color("#7a6f86")
	Decor.multi(g, "mountain_B", [Decor.xform(Vector3(0, -0.4, 7.6), PI / 6, 6.0)], [], null, 0.0, rock)
	var mw := g.transform * Vector3(0, 0, 7.4)
	_add_obstacle(Vector2(mw.x, mw.z), 5.6)
	for s in [-1.0, 1.0]:
		Decor.multi(g, "rock_single_E", [Decor.xform(Vector3(2.9 * s, 0, 2.3), 0.6 * s, 9.0, 2.6)], [], null, 0.0, rock)
		Decor.multi(g, "rock_single_C", [Decor.xform(Vector3(4.4 * s, 0, 3.6), 1.2 * s, 8.0, 1.8)], [], null, 0.0, rock.darkened(0.1))
		var pw := g.transform * Vector3(2.9 * s, 0, 2.3)
		_add_obstacle(Vector2(pw.x, pw.z), 1.6)
		_brazier(g, Vector3(2.6 * s, 0, -0.2), cl)
	# karanlık ağız ve içinde dönen girdap
	var mouth := SphereMesh.new()
	mouth.radius = 1.0
	mouth.height = 2.0
	var mm := MeshInstance3D.new()
	mm.mesh = mouth
	mm.material_override = _glow_mat(Color("#050507"))
	mm.position = Vector3(0, 0.9, 3.0)
	mm.scale = Vector3(2.0, 2.4, 1.0)
	g.add_child(mm)
	var v := Decor.vortex(3.4, 3.6, ca, cb, true, 0.8)
	v.position = Vector3(0, 1.75, 2.0)
	g.add_child(v)
	var rc := Decor.rune_circle(2.4, cl, 0.9, -0.3)
	rc.position = Vector3(0, 0.04, 0)
	g.add_child(rc)
	var sp := Decor.sparkles(cb, Vector3(1.4, 0.4, 1.0), 24, 1.0, 0.06)
	sp.position = Vector3(0, 0.3, 0.8)
	g.add_child(sp)
	if to == "yuva":
		Decor.place(g, "skull", Vector3(-1.7, 0, 0.9), 0.5, 0.45)
		Decor.place(g, "ribcage", Vector3(1.8, 0.25, 1.1), -0.6, 0.55)
		Decor.place(g, "bone_A", Vector3(1.0, 0.05, -0.8), 1.3, 0.6)
	else:
		for p in [Vector3(-1.6, 0.03, 0.6), Vector3(1.4, 0.03, 1.2), Vector3(0.6, 0.03, -1.4)]:
			var d := _inst(_disc(randf_range(0.4, 0.7)), Color.WHITE, p, g)
			d.material_override = _glow_mat(Color(0.45, 1.0, 0.35, 0.45))
			d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.light_color = cl
	light.light_energy = 2.0
	light.omni_range = 8.0
	light.position = Vector3(0, 1.8, 1.0)
	g.add_child(light)
	return rc


func _gate_label(tz: Dictionary, y: float) -> Label3D:
	var lbl := Label3D.new()
	var lv := "" if int(tz["min_lvl"]) <= 1 else "\nSv. %d+" % int(tz["min_lvl"])
	if tz.get("dungeon", false):
		lv = "\nZindan  ·  Sv. %d+" % int(tz["min_lvl"])
	lbl.text = str(tz["name"]) + lv
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 64
	lbl.outline_size = 16
	lbl.pixel_size = 0.0075
	lbl.modulate = Color("#e6d6ff")
	lbl.position = Vector3(0, y, 0)
	return lbl


func _campfire(pos: Vector3) -> void:
	for i in 7:
		var a := i * TAU / 7.0
		Decor.place(world, "rock_single_B", pos + Vector3(sin(a), 0, cos(a)) * 0.75, a, 2.4)
	for a in [0.4, -0.4, PI / 2]:
		var lg := CylinderMesh.new()
		lg.top_radius = 0.11
		lg.bottom_radius = 0.11
		lg.height = 1.1
		var mi := _inst(lg, Color("#5a3a22"), pos + Vector3(0, 0.12, 0))
		mi.rotation = Vector3(PI / 2, a, 0)
	var f := Decor.fire(2.0)
	f.position = pos + Vector3(0, 0.3, 0)
	world.add_child(f)
	var core := SphereMesh.new()
	core.radius = 0.3
	core.height = 0.5
	var fm := MeshInstance3D.new()
	fm.mesh = core
	fm.material_override = _glow_mat(Color("#ffb040"))
	fm.position = pos + Vector3(0, 0.3, 0)
	world.add_child(fm)
	var light := OmniLight3D.new()
	light.light_color = Color("#ff9a40")
	light.light_energy = 2.4
	light.omni_range = 10.0
	light.position = pos + Vector3(0, 1.2, 0)
	world.add_child(light)
	_add_obstacle(Vector2(pos.x, pos.z), 0.9)


## Tüccar: tezgâh, tente ve satıcı.
func _merchant(pos: Vector3, rot: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = rot
	world.add_child(g)
	var wood := Color("#8a5a2b")
	# tezgâh
	_inst(_box(Vector3(2.8, 0.9, 0.9)), wood, Vector3(0, 0.45, 0.6), g)
	_inst(_box(Vector3(3.0, 0.08, 1.05)), wood.lightened(0.15), Vector3(0, 0.93, 0.6), g)
	for sx in [-1.35, 1.35]:
		for sz in [0.2, -0.9]:
			_inst(_box(Vector3(0.12, 2.6, 0.12)), wood.darkened(0.2), Vector3(sx, 1.3, sz), g)
	# çizgili tente
	for i in 6:
		var col := Color("#e0574a") if i % 2 == 0 else Color("#f4ead2")
		var t := _inst(_box(Vector3(0.5, 0.06, 1.6)), col, Vector3(-1.25 + i * 0.5, 2.7, -0.3), g)
		t.rotation.x = -0.25
	# tezgâhtaki iksirler ve altın kesesi
	for i in 3:
		var b := SphereMesh.new()
		b.radius = 0.13
		b.height = 0.26
		_inst(b, [Color("#e8443a"), Color("#3a7cf0"), Color("#e8443a")][i], Vector3(-0.9 + i * 0.35, 1.1, 0.6), g)
	var bag := SphereMesh.new()
	bag.radius = 0.22
	bag.height = 0.38
	_inst(bag, Color("#e8a91c"), Vector3(0.8, 1.15, 0.6), g)
	# fıçılar
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.32
	barrel.bottom_radius = 0.32
	barrel.height = 0.8
	_inst(barrel, wood.darkened(0.1), Vector3(1.9, 0.4, 0.3), g)
	_inst(barrel, wood.darkened(0.25), Vector3(2.1, 0.4, -0.5), g)
	# satıcı (tezgâhın arkasında)
	var seller := NpcModel.new()
	seller.position = Vector3(0, 0, -0.45)
	g.add_child(seller)
	seller.setup("tuccar", 0.0)
	npc_models.append(seller)
	var lbl := Label3D.new()
	lbl.text = "Tüccar"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 56
	lbl.outline_size = 14
	lbl.pixel_size = 0.0075
	lbl.modulate = Color("#ffd23f")
	lbl.position = Vector3(0, 3.3, 0)
	g.add_child(lbl)
	var w := g.transform * Vector3(0, 0, 0.1)
	_add_obstacle(Vector2(w.x, w.z), 1.4)
	for sx in [-1.0, 1.0]:
		var ww := g.transform * Vector3(sx * 1.1, 0, 0.3)
		_add_obstacle(Vector2(ww.x, ww.z), 0.8)
	merchants.append(g.transform * Vector3(0, 0, 1.6))



## Görev veren kişi (Muhtar ya da Avcı).
func _npc(id: String, pos: Vector3, rot: float) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = rot
	world.add_child(g)
	var top := 2.6
	if NpcModel.has(id):
		var nm := NpcModel.new()
		g.add_child(nm)
		nm.setup(id, rot)
		npc_models.append(nm)
		top = 2.95
		if id == "kayikci":   # yanında duran kürek
			var oar := _inst(_box(Vector3(0.07, 2.2, 0.07)), Color("#a8763f"), Vector3(0.85, 1.1, 0.2), g)
			oar.rotation.z = -0.08
			_inst(_box(Vector3(0.26, 0.55, 0.05)), Color("#a8763f"), Vector3(0.8, 0.28, 0.2), g)
	else:
		_npc_prims(id, g)
	var lbl := Label3D.new()
	lbl.text = Quests.NPC_NAMES[id]
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 56
	lbl.outline_size = 14
	lbl.pixel_size = 0.0075
	lbl.modulate = Color("#ffe9a8")
	lbl.position = Vector3(0, top, 0)
	g.add_child(lbl)
	var mark := Label3D.new()
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.font_size = 150
	mark.outline_size = 24
	mark.pixel_size = 0.0075
	mark.position = Vector3(0, top + 0.75, 0)
	g.add_child(mark)
	_add_obstacle(Vector2(pos.x, pos.z), 0.6)
	npcs.append({"id": id, "pos": pos, "mark": mark})


## Eski basit NPC gövdesi (modeli olmayan NPC'ler için yedek).
func _npc_prims(id: String, g: Node3D) -> void:
	var robe := Color("#3b5ba8") if id == "muhtar" else Color("#4f6b35")
	if id == "usta":
		robe = Color("#e9e4f5")
	elif id == "kayikci":
		robe = Color("#2f6f8f")
	elif id == "ustabasi":
		robe = Color("#b5652a")
	elif id == "pazarci":
		robe = Color("#2f5f9f")
	var legs := CylinderMesh.new()
	legs.top_radius = 0.26
	legs.bottom_radius = 0.36
	legs.height = 1.0
	_inst(legs, robe.darkened(0.2), Vector3(0, 0.5, 0), g)
	_inst(_box(Vector3(0.52, 0.62, 0.32)), robe, Vector3(0, 1.3, 0), g)
	_inst(_box(Vector3(0.55, 0.08, 0.34)), Color("#6b4423"), Vector3(0, 1.02, 0), g)
	for sx in [-1.0, 1.0]:
		var arm := _inst(_box(Vector3(0.15, 0.55, 0.15)), robe, Vector3(0.34 * sx, 1.28, 0), g)
		arm.rotation.z = 0.12 * sx
	var head := SphereMesh.new()
	head.radius = 0.24
	head.height = 0.48
	_inst(head, Color("#f2c79b"), Vector3(0, 1.86, 0), g)
	for sx in [-0.08, 0.08]:
		var e := SphereMesh.new()
		e.radius = 0.035
		e.height = 0.07
		_inst(e, Color("#1a1a1a"), Vector3(sx, 1.9, 0.22), g)
	if id == "muhtar":
		# beyaz sakal, şapka, baston
		var beard := SphereMesh.new()
		beard.radius = 0.2
		beard.height = 0.4
		_inst(beard, Color("#ececec"), Vector3(0, 1.7, 0.12), g).scale = Vector3(1, 1.2, 0.7)
		var hat := CylinderMesh.new()
		hat.top_radius = 0.2
		hat.bottom_radius = 0.22
		hat.height = 0.22
		_inst(hat, Color("#7a2a2a"), Vector3(0, 2.1, 0), g)
		var cane := CylinderMesh.new()
		cane.top_radius = 0.04
		cane.bottom_radius = 0.04
		cane.height = 1.5
		_inst(cane, Color("#6b4423"), Vector3(0.5, 0.75, 0.15), g)
	elif id == "usta":
		# Kanat Ustası: gümüş saç, sırtında melek kanadı
		var hair := SphereMesh.new()
		hair.radius = 0.26
		hair.height = 0.4
		_inst(hair, Color("#d8dde6"), Vector3(0, 1.97, -0.04), g)
		var w := Wings.build(2)
		w.position = Vector3(0, 1.45, -0.2)
		w.scale = Vector3.ONE * 0.85
		g.add_child(w)
		Wings.flap(w, 0.0, 0.0)
	elif id == "kayikci":
		# hasır şapka ve kürek
		var brim := CylinderMesh.new()
		brim.top_radius = 0.42
		brim.bottom_radius = 0.42
		brim.height = 0.04
		_inst(brim, Color("#e6c46a"), Vector3(0, 2.06, 0), g)
		var crown := CylinderMesh.new()
		crown.top_radius = 0.16
		crown.bottom_radius = 0.22
		crown.height = 0.18
		_inst(crown, Color("#d9b552"), Vector3(0, 2.15, 0), g)
		var oar := _inst(_box(Vector3(0.07, 2.0, 0.07)), Color("#a8763f"), Vector3(0.48, 1.0, 0.1), g)
		oar.rotation.z = -0.12
		_inst(_box(Vector3(0.24, 0.5, 0.05)), Color("#a8763f"), Vector3(0.38, 0.15, 0.1), g)
	elif id == "pazarci":
		# mavi sarık, omzunda altın kesesi
		var tb := SphereMesh.new()
		tb.radius = 0.27
		tb.height = 0.3
		_inst(tb, Color("#3a7cc4"), Vector3(0, 2.04, 0), g).scale = Vector3(1, 1, 1.05)
		_inst(_box(Vector3(0.24, 0.05, 0.05)), Color("#4a2e1a"), Vector3(0, 1.78, 0.22), g)
		var pouch := SphereMesh.new()
		pouch.radius = 0.16
		pouch.height = 0.3
		_inst(pouch, Color("#e8a91c"), Vector3(0.38, 1.0, 0.12), g)
	elif id == "ustabasi":
		# sarı baret, bıyık ve çekiç
		var helm := SphereMesh.new()
		helm.radius = 0.27
		helm.height = 0.3
		_inst(helm, Color("#f2c21b"), Vector3(0, 2.02, 0), g)
		_inst(_box(Vector3(0.62, 0.03, 0.6)), Color("#f2c21b"), Vector3(0, 1.98, 0.04), g)
		_inst(_box(Vector3(0.24, 0.05, 0.05)), Color("#4a2e1a"), Vector3(0, 1.78, 0.22), g)
		var handle := _inst(_box(Vector3(0.06, 0.7, 0.06)), Color("#7a5230"), Vector3(0.5, 1.0, 0.15), g)
		handle.rotation.z = 0.2
		_inst(_box(Vector3(0.28, 0.14, 0.14)), Color("#8a8a90"), Vector3(0.57, 1.35, 0.15), g)
	else:
		# kapüşon ve sırtta yay
		var hood := SphereMesh.new()
		hood.radius = 0.27
		hood.height = 0.54
		_inst(hood, robe.darkened(0.25), Vector3(0, 1.93, -0.07), g).scale = Vector3(1, 0.9, 1)
		var bow := TorusMesh.new()
		bow.inner_radius = 0.5
		bow.outer_radius = 0.56
		var b := _inst(bow, Color("#8a5a2b"), Vector3(0, 1.3, -0.25), g)
		b.rotation = Vector3(0, 0, PI / 2)
		b.scale = Vector3(1, 1, 0.5)


func near_npc() -> String:
	for n in npcs:
		if n["id"] == "pazarci" or n["id"] == "runcu":
			continue   # Pazarcı'ya "Pazar" butonuyla gidilir
		var p: Vector3 = n["pos"]
		if Vector2(hero.position.x - p.x, hero.position.z - p.z).length() < 3.0:
			return n["id"]
	return ""


func story_quest() -> Dictionary:
	return Quests.STORY[int(qs["story"])] if int(qs["story"]) < Quests.STORY.size() else {}


## NPC'nin üstündeki işaret: sarı "!" yeni görev, gri "?" görev sürüyor.
func npc_mark(id: String) -> String:
	if id == "usta":
		return wing_mark()
	if id == "kayikci" or id == "ustabasi":
		return island.npc_mark(id)
	var st := story_quest()
	if st.is_empty():
		return ""
	if qs["active"]:
		if st["type"] == "talk" and st["target"] == id:
			return "?!"
		return "?" if st["giver"] == id else ""
	if st["giver"] == id:
		return "!" if hero == null or hero.level >= int(st["lvl"]) else "!-"
	return ""


func _update_npc_marks() -> void:
	for n in npcs:
		var m := npc_mark(n["id"])
		var lb: Label3D = n["mark"]
		lb.visible = m != ""
		lb.text = "?" if m.begins_with("?") else "!"
		lb.modulate = Color("#ffd23f") if m == "!" or m == "?!" else Color("#b8bcc4")


func open_talk() -> void:
	var id := near_npc()
	if id == "" or dead or ui_open:
		return
	ui_open = true
	_freeze_input()
	bag_btn.hide()
	talk_btn.hide()
	if id == "usta":
		_show_wing_talk()
		return
	if id == "kayikci":
		talk_btn.hide()
		ui_open = false
		island.boat_talk()
		return
	if id == "ustabasi":
		ui_open = false
		island.talk()
		return
	# "biriyle konuş" görevi
	var st := story_quest()
	if qs["active"] and st["type"] == "talk" and st["target"] == id:
		_complete_story()
	_show_talk(id)


func _show_talk(id: String) -> void:
	var st := story_quest()
	var t := ""
	var btns: Array = []
	if not st.is_empty() and st["giver"] == id:
		if qs["active"]:
			t += "[b]%s[/b]\n%s\n[color=#9aa3ad]Bitirince ödülün hemen verilir.[/color]" % [st["title"], Quests.goal_text(st, int(qs["prog"]))]
		elif hero.level >= int(st["lvl"]):
			t += "[b]%s[/b]\n%s\n\n[color=#ffd23f]Ödül: %s[/color]" % [st["title"], st["text"], Quests.reward_text(st["reward"])]
			btns.append(["Görevi kabul et", Color("#4cc26b"), _accept_story])
		else:
			t += "Sana bir görevim var ama önce biraz güçlenmelisin.\n[color=#ff9a2e]Gerekli seviye: %d[/color]" % int(st["lvl"])
	elif st.is_empty():
		t += Quests.STORY_END
	else:
		t += {"muhtar": "Köyümüz senin sayende daha güvenli.", "rehber": "Dağlarda soğuğa dikkat et, kahraman."}.get(id, "Ormanda dikkatli ol, kahraman.")
	# av görevi
	t += "\n\n"
	var hz: String = {"muhtar": "cayir", "avci": "orman", "rehber": "dag"}.get(id, "orman")
	if qs["rep"].is_empty():
		pending_hunt = Quests.make_hunt(hz, hero.level)
		t += "[b]Av görevi:[/b] %d %s  ·  [color=#ffd23f]%s[/color]" % [int(pending_hunt["count"]), Monster.NAMES[pending_hunt["target"]], Quests.reward_text(pending_hunt["reward"])]
		btns.append(["Av görevini al", Color("#3a8ee6"), _accept_hunt])
	else:
		t += "[b]Av görevin:[/b] %s" % Quests.goal_text(qs["rep"], int(qs["rep_prog"]))
		btns.append(["Avı bırak", Color("#8a3a3a"), _drop_hunt.bind(id)])
	btns.append(["Kapat", Color("#3a4152"), close_talk])
	quest_ui.set_content(Quests.NPC_NAMES[id], t, btns)
	quest_ui.show()


func close_talk() -> void:
	quest_ui.hide()
	ui_open = false
	bag_btn.show()
	_save()


func _accept_story() -> void:
	var st := story_quest()
	qs["active"] = true
	qs["prog"] = 0
	overlay.notify("Yeni görev: %s" % st["title"], GOLD)
	close_talk()
	_update_npc_marks()


func _accept_hunt() -> void:
	qs["rep"] = pending_hunt
	qs["rep_prog"] = 0
	overlay.notify("Av görevi: %s" % pending_hunt["goal"], Color("#7cc4ff"))
	close_talk()


func _drop_hunt(id: String) -> void:
	qs["rep"] = {}
	qs["rep_prog"] = 0
	_show_talk(id)


## Bir olay görevleri ilerletir: kill (yaratık), visit (bölge), talk (kişi).
func quest_event(kind: String, m: Monster = null, target := "") -> void:
	if kind == "kill" and m != null:
		_wing_event(m)
	var st := story_quest()
	if qs["active"] and not st.is_empty():
		var t: String = st["type"]
		var done := false
		if kind == "kill" and m != null:
			if t == "kill" and (st["target"] == m.kind or (st["target"] == "elite" and m.elite)):
				qs["prog"] += 1
				done = true
			elif t == "boss" and st["target"] == m.kind:
				qs["prog"] = 1
				done = true
			elif t == "collect" and st["target"] == m.kind and randf() < 0.55:
				qs["prog"] += 1
				overlay.pop_text(m.position + Vector3(0, m.top_h() + 1.6, 0), "+1 %s" % st["item"], Color("#7dff9a"), false)
				done = true
		elif (kind == "visit" or kind == "talk") and t == kind and st["target"] == target:
			qs["prog"] = 1
			done = true
		if done:
			if int(qs["prog"]) >= int(st["count"]):
				_complete_story()
			elif t != "boss":
				overlay.notify(Quests.goal_text(st, int(qs["prog"])), Color(1, 1, 1, 0.85))
	if kind == "kill" and m != null and not qs["rep"].is_empty() and qs["rep"]["target"] == m.kind:
		qs["rep_prog"] += 1
		if int(qs["rep_prog"]) >= int(qs["rep"]["count"]):
			var r: Dictionary = qs["rep"]["reward"]
			overlay.banner("AV TAMAMLANDI!", "%s  ·  %s" % [qs["rep"]["title"], Quests.reward_text(r)], Color("#7cc4ff"))
			Ses.play("quest", 0.0, 0.0)
			qs["rep"] = {}
			qs["rep_prog"] = 0
			_give_reward(r)


func _complete_story() -> void:
	var st := story_quest()
	qs["story"] = int(qs["story"]) + 1
	qs["active"] = false
	qs["prog"] = 0
	overlay.banner("GÖREV TAMAMLANDI!", "%s  ·  %s" % [st["title"], Quests.reward_text(st["reward"])], GOLD)
	Ses.play("quest", 0.0, 0.0)
	_burst(hero.position + Vector3(0, 1.2, 0), GOLD, 40)
	_give_reward(st["reward"])
	var nx := story_quest()
	if not nx.is_empty():
		overlay.notify("Sıradaki görev: %s seni bekliyor" % Quests.NPC_NAMES[nx["giver"]], GOLD)
	_update_npc_marks()
	_save()


func _give_reward(r: Dictionary) -> void:
	hero.gold += int(r.get("gold", 0))
	for p in ["can", "mana", "parsomen"]:
		if r.has(p):
			hero.potions[p] = int(hero.potions.get(p, 0)) + int(r[p])
	if r.has("special"):   # bölgeye özel efsanevi ödül
		var sp := Items.make("kolye", 30, 4)
		for k in sp["stats"]:
			sp["stats"][k] = float(sp["stats"][k]) * 1.25
		sp["stats"]["def"] = float(sp["stats"].get("def", 0.0)) + 20.0
		sp["name"] = "Buz Devi'nin Kalbi"
		if hero.bag.size() < Hero.BAG_SIZE:
			hero.bag.append(sp)
			_announce_item(sp, hero.position)
		else:
			_spawn_loot(resolve(hero.position + Vector3(1.2, 0, 0), 0.3), sp)
	if r.has("item"):
		var it := Items.make(Items.SLOTS.pick_random(), hero.level, int(r["item"]))
		if hero.bag.size() < Hero.BAG_SIZE:
			hero.bag.append(it)
			_announce_item(it, hero.position)
		else:
			_spawn_loot(resolve(hero.position + Vector3(1.2, 0, 0), 0.3), it)
		update_bag_btn()
	add_xp(int(r.get("xp", 0)))


# ---------------- Görev hedefi (haritadaki oklar) ----------------
const MOB_ZONE := {"sumuk": "cayir", "tavsan": "cayir", "mantar": "cayir", "kaplumbaga": "cayir",
	"kurt": "orman", "orumcek": "orman", "zmantar": "orman", "kral_sumuk": "magara", "kralice": "yuva",
	"buzkurt": "dag", "trol": "dag", "buzruh": "dag", "yeti": "dag", "buzdevi": "buzmagara"}
const NPC_ZONE := {"muhtar": "cayir", "tuccar": "cayir", "usta": "cayir", "avci": "orman", "rehber": "dag"}

## Haritada gösterilecek görev hedefleri: [[dünya noktası (x, z), renk], ...]
func quest_targets() -> Array:
	var out: Array = []
	if hero == null:
		return out
	var st := story_quest()
	if qs["active"] and not st.is_empty():
		var p = _goal_pos(st)
		if p != null:
			out.append([p, GOLD])
	if not qs["rep"].is_empty():
		var p = _goal_pos(qs["rep"])
		if p != null:
			out.append([p, Color("#7cc4ff")])
	var ws := wing_step()
	if not ws.is_empty():
		var p = _goal_pos(ws)
		if p != null:
			out.append([p, Color("#e0b3ff")])
	var ip = island.target()
	if ip != null:
		out.append([ip, Color("#9dff6a")])
	return out


## Bir görev adımının bu bölgedeki hedef noktası; hedef başka bölgedeyse oraya giden kapı.
func _goal_pos(q: Dictionary):
	var t: String = q["type"]
	if t == "talk" or t == "pay":
		var id: String = "usta" if t == "pay" else str(q["target"])
		for n in npcs:
			if n["id"] == id:
				var np: Vector3 = n["pos"]
				return Vector2(np.x, np.z)
		if id == "tuccar" and zone == "cayir" and not merchants.is_empty():
			return Vector2(merchants[0].x, merchants[0].z)
		return _gate_toward(NPC_ZONE.get(id, "cayir"))
	if t == "visit":
		return _gate_toward(str(q["target"]))
	# kill / collect / boss: en yakın uygun yaratık
	var k: String = q["target"]
	var best: Monster = null
	var bd := INF
	for m in monsters:
		if not m.is_alive():
			continue
		var ok := m.kind == k or (k == "elite" and m.elite) or (k == "any" and m.level >= hero.level - 6)
		if ok:
			var d := m.position.distance_squared_to(hero.position)
			if d < bd:
				bd = d
				best = m
	if best != null:
		return Vector2(best.position.x, best.position.z)
	if MOB_ZONE.has(k):
		return _gate_toward(MOB_ZONE[k])
	if k == "elite" or k == "any":
		return _gate_toward("orman") if hero.level >= 10 else null
	return null


## Hedef bölgeye götüren kapının yeri (aynı bölgedeysek null).
func _gate_toward(tz: String):
	if tz == zone:
		return null
	for g in gates:
		if g["to"] == tz:
			return Vector2(g["pos"].x, g["pos"].z)
	if is_dungeon() and not gates.is_empty():
		return Vector2(gates[0]["pos"].x, gates[0]["pos"].z)
	if ZONES[tz].get("dungeon", false):
		return _gate_toward(str(ZONES[tz]["parent"]))
	# açık bölgeler zinciri: çayır → orman → dağ
	var chain := ["cayir", "orman", "dag"]
	if zone in chain and tz in chain:
		var step: String = chain[chain.find(zone) + (1 if chain.find(tz) > chain.find(zone) else -1)]
		return _gate_toward(step)
	return null


## Ekrandaki görev takip yazıları: [yazı, renk]
func quest_lines() -> Array:
	var out: Array = []
	var st := story_quest()
	if qs["active"] and not st.is_empty():
		out.append(["★ " + str(st["title"]), GOLD])
		out.append(["   " + Quests.goal_text(st, int(qs["prog"])), Color.WHITE])
	elif not st.is_empty() and hero.level >= int(st["lvl"]):
		out.append(["★ Yeni görev: %s" % Quests.NPC_NAMES[st["giver"]], Color(1, 0.82, 0.25, 0.8)])
	if not qs["rep"].is_empty():
		out.append(["⟳ " + Quests.goal_text(qs["rep"], int(qs["rep_prog"])), Color("#7cc4ff")])
	var ws := wing_step()
	if not ws.is_empty():
		out.append(["✦ " + Wings.step_text(ws, int(qs["wprog"])), Color("#e0b3ff")])
	out.append_array(island.lines())
	return out


func open_skills() -> void:
	if dead or not playing or ui_open:
		return
	ui_open = true
	_freeze_input()
	bag_btn.hide()
	shop_btn.hide()
	talk_btn.hide()
	skill_ui.open()


func close_skills() -> void:
	ui_open = false
	skill_ui.hide()
	bag_btn.show()
	update_bag_btn()
	_save()


## Sınıfın yolunu değiştirir (Suikastçı: "" Gölge, "okcu" Okçu). Yetenek puanları geri verilir.
func set_path(p: String) -> void:
	hero.path = p
	hero.skill_pts.clear()
	hero.swing_time = float(hero.cdata()["swing"])
	Items.weapon_cls = hero.real_wcls()
	hero.apply_gear()
	for i in 3:
		skill_cd[i] = 0.0
	_save()


func near_market() -> bool:
	for mp in markets:
		if Vector2(hero.position.x - mp.x, hero.position.z - mp.z).length() < 3.2:
			return true
	return false


func open_market() -> void:
	if dead or not playing or ui_open:
		return
	ui_open = true
	_freeze_input()
	bag_btn.hide()
	shop_btn.hide()
	market_ui.open()


func close_market() -> void:
	ui_open = false
	market_ui.hide()
	bag_btn.show()
	update_bag_btn()
	_save()


const STATIONS := {"pazar": ["Pazar", Color("#3a7cc4")], "kure": ["Artı Bas", Color("#8a4cff")],
	"runcu": ["Kağıt Al", Color("#2f8f8a")], "dukkan": ["Dükkân", Color("#e8a91c")]}

func _near_any(arr: Array, r: float) -> bool:
	for mp in arr:
		if Vector2(hero.position.x - mp.x, hero.position.z - mp.z).length() < r:
			return true
	return false


## Yakındaki etkileşim noktası: pazar, büyülü küre, rün ustası ya da dükkân.
func near_station() -> String:
	if near_market():
		return "pazar"
	if _near_any(orbs, 3.0):
		return "kure"
	if _near_any(runcus, 3.0):
		return "runcu"
	if near_merchant():
		return "dukkan"
	return ""


func _station_pressed() -> void:
	match near_station():
		"pazar":
			open_market()
		"kure":
			open_upgrade("up")
		"runcu":
			open_upgrade("buy")
		"dukkan":
			open_shop()


func open_upgrade(tab: String) -> void:
	if dead or not playing or ui_open:
		return
	ui_open = true
	_freeze_input()
	bag_btn.hide()
	shop_btn.hide()
	upgrade_ui.open(tab)


func open_stash() -> void:
	if dead or not playing or ui_open:
		return
	ui_open = true
	_freeze_input()
	bag_btn.hide()
	act_btn.hide()
	Ses.play("ui_open", -4.0, 0.0)
	stash_ui.open()


func close_stash() -> void:
	ui_open = false
	stash_ui.hide()
	bag_btn.show()
	update_bag_btn()
	Ses.play("ui_close", -4.0, 0.0)
	_save()


func close_upgrade() -> void:
	ui_open = false
	upgrade_ui.hide()
	bag_btn.show()
	update_bag_btn()
	_save()


func _cyl(top: float, bot: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bot
	c.height = h
	c.radial_segments = 24
	return c


## Büyülü küre: taş sehpa üstünde parlayan, etrafında halkalar dönen mor küre.
func _magic_orb(pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	world.add_child(g)
	var stone := Color("#5a5068")
	_inst(_cyl(0.75, 0.9, 0.25), stone, Vector3(0, 0.125, 0), g)
	_inst(_cyl(0.32, 0.42, 0.9), stone, Vector3(0, 0.7, 0), g)
	_inst(_cyl(0.6, 0.38, 0.22), stone, Vector3(0, 1.25, 0), g)
	var sph := SphereMesh.new()
	sph.radius = 0.55
	sph.height = 1.1
	var om := StandardMaterial3D.new()
	om.albedo_color = Color(0.45, 0.25, 0.95, 0.85)
	om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	om.emission_enabled = true
	om.emission = Color(0.6, 0.35, 1.0)
	om.emission_energy_multiplier = 1.6
	om.roughness = 0.1
	var ball := MeshInstance3D.new()
	ball.mesh = sph
	ball.material_override = om
	ball.position = Vector3(0, 1.95, 0)
	g.add_child(ball)
	var spin := Node3D.new()
	spin.position = ball.position
	g.add_child(spin)
	orb_nodes.append(spin)
	for j in 2:
		var tor := TorusMesh.new()
		tor.inner_radius = 0.78 + j * 0.16
		tor.outer_radius = 0.83 + j * 0.16
		var ring := MeshInstance3D.new()
		ring.mesh = tor
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color("#ffd98a")
		rm.emission_enabled = true
		rm.emission = Color("#ffcf6a")
		rm.emission_energy_multiplier = 1.2
		ring.material_override = rm
		ring.rotation = Vector3(0.5 + j * 0.9, 0, 0.3 - j * 0.6)
		spin.add_child(ring)
	var lt := OmniLight3D.new()
	lt.light_color = Color(0.65, 0.45, 1.0)
	lt.light_energy = 1.6
	lt.omni_range = 6.0
	lt.position = Vector3(0, 2.0, 0)
	g.add_child(lt)
	var lbl := Label3D.new()
	lbl.text = "Büyülü Küre"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 56
	lbl.outline_size = 14
	lbl.pixel_size = 0.0075
	lbl.modulate = Color("#c9a6ff")
	lbl.position = Vector3(0, 3.1, 0)
	g.add_child(lbl)
	_add_obstacle(Vector2(pos.x, pos.z), 0.9)
	orbs.append(pos)


func near_merchant() -> bool:
	for mp in merchants:
		if Vector2(hero.position.x - mp.x, hero.position.z - mp.z).length() < 3.2:
			return true
	return false


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(0.0001, ab.length_squared()), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func _near_path(p: Vector2, w: float) -> bool:
	if p.length() < clear_r:
		return true
	for pts in roads:
		for i in pts.size() - 1:
			if _seg_dist(p, pts[i], pts[i + 1]) < w:
				return true
	for g in gates:
		if p.distance_to(Vector2(g["pos"].x, g["pos"].z)) < 12.0:
			return true
	for kc in keep_clear:
		if p.distance_to(kc[0]) < float(kc[1]):
			return true
	return false


## Haritanın kenarı: sık ağaç kuşağı, ağaçlı tepeler ve en dışta sisli dağlar.
func _build_border(tree_tint: Color, rock_tint: Color) -> void:
	var tk := ["trees_A_large", "trees_B_large", "trees_A_medium", "trees_B_medium"]
	var txf := {}
	for k in tk:
		txf[k] = []
	for i in 150:
		var a := float(i) / 150.0 * TAU + randf() * 0.03
		var r := randf_range(124, 136)
		txf[tk.pick_random()].append(Decor.xform(Vector3(sin(a) * r, 0, cos(a) * r), randf() * TAU, randf_range(5.5, 7.5)))
	for k in tk:
		Decor.multi(world, k, txf[k], [], null, 0.015, tree_tint)
	var hk := ["hills_A_trees", "hills_B_trees"]
	var hxf := {"hills_A_trees": [], "hills_B_trees": []}
	for i in 46:
		var a := float(i) / 46.0 * TAU + randf() * 0.05
		var r := randf_range(139, 147)
		hxf[hk.pick_random()].append(Decor.xform(Vector3(sin(a) * r, -0.5, cos(a) * r), randf() * TAU, randf_range(9.0, 12.0)))
	for k in hk:
		Decor.multi(world, k, hxf[k], [], null, 0.0, tree_tint.lerp(rock_tint, 0.3), false)
	var mk := ["mountain_A", "mountain_B", "mountain_C"]
	var mxf := {"mountain_A": [], "mountain_B": [], "mountain_C": []}
	for i in 34:
		var a := float(i) / 34.0 * TAU + randf() * 0.08
		var r := randf_range(156, 168)
		mxf[mk.pick_random()].append(Decor.xform(Vector3(sin(a) * r, -1.0, cos(a) * r), randf() * TAU, randf_range(17.0, 24.0), randf_range(0.9, 1.4)))
	for k in mk:
		Decor.multi(world, k, mxf[k], [], null, 0.0, rock_tint, false)


const ROCKS := ["rock_single_A", "rock_single_B", "rock_single_C", "rock_single_D", "rock_single_E"]

func _rocks(n: int, tint: Color) -> void:
	var xf := {}
	for k in ROCKS:
		xf[k] = []
	for i in n:
		var a := randf() * TAU
		var p := Vector2(sin(a), cos(a)) * randf_range(14, 115)
		if _near_path(p, 3.0) or _in_camp(p, 0.4):
			continue
		var s := randf_range(4.5, 9.0) if randf() < 0.85 else randf_range(10.0, 14.0)
		xf[ROCKS.pick_random()].append(Decor.xform(Vector3(p.x, -0.05, p.y), randf() * TAU, s, randf_range(1.0, 1.6)))
		_add_obstacle(p, 0.15 * s)
	for k in ROCKS:
		Decor.multi(world, k, xf[k], [], null, 0.0, tint)


## Çimen tutamı: dipten açılan 5 ince yaprak.
func _tuft_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var a := i * TAU / 5.0 + randf() * 0.5
		var d := Vector3(sin(a), 0, cos(a))
		var side := Vector3(cos(a), 0, -sin(a)) * 0.055
		var h := randf_range(0.32, 0.55)
		var base := d * 0.04
		for v in [[base - side, 0.0], [base + side, 0.0], [base + d * randf_range(0.1, 0.2) + Vector3(0, h, 0), 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0, v[1]))
			st.add_vertex(v[0])
	return st.commit()


func _grass(n: int, root: Color, tip: Color) -> void:
	var xf: Array = []
	var cl: Array = []
	var center := Vector2.ZERO
	for i in n:
		if i % 12 == 0:
			var a := randf() * TAU
			center = Vector2(sin(a), cos(a)) * randf_range(11, 126)
		var p := center + Vector2(randf_range(-1.8, 1.8), randf_range(-1.8, 1.8))
		if _near_path(p, 1.4) and randf() < 0.85:
			continue
		var s := randf_range(0.8, 1.6)
		xf.append(Decor.xform(Vector3(p.x, 0, p.y), randf() * TAU, s))
		cl.append(Color.WHITE.darkened(randf() * 0.25).lerp(Color("#e8ff9a"), randf() * 0.25))
	var mesh := _tuft_mesh()
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://grass.gdshader")
	sm.set_shader_parameter("root", root)
	sm.set_shader_parameter("tip", tip)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cl[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = sm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visible = Ses.quality == 1
	world.add_child(mmi)
	grass_nodes.append(mmi)


func _dots(n: int, cols: Array, r: float, y: float, glow: bool) -> void:
	var xf: Array = []
	var cl: Array = []
	for i in n:
		var a := randf() * TAU
		var p := Vector2(sin(a), cos(a)) * randf_range(12, 120)
		if _near_path(p, 1.2):
			continue
		xf.append(Transform3D(Basis(), Vector3(p.x, y, p.y)))
		cl.append(cols.pick_random())
	var fl := SphereMesh.new()
	fl.radius = r
	fl.height = r * 1.6
	fl.radial_segments = 6
	fl.rings = 3
	_multi(fl, Color.WHITE, xf, cl, false, false, glow)


## Ağaç türleri: [model, olasılık eşiği, en küçük ölçek, en büyük ölçek, engel yarıçapı (ölçek başına), sallanma]
# [tür, birikimli olasılık, en küçük ölçek, en büyük ölçek, engel yarıçapı (ölçek başına), sallanma]
# "mt_" ile başlayanlar kodla yapılan masalsı ağaçlar (magic_trees.gd), diğerleri hazır modeller.
const MEADOW_TREES := [["mt_mese", 0.3, 0.85, 1.25, 0.45, 0.004], ["mt_sakura", 0.46, 0.85, 1.2, 0.45, 0.004],
	["mt_altin", 0.6, 0.85, 1.2, 0.45, 0.004], ["mt_fener", 0.74, 0.9, 1.2, 0.45, 0.004],
	["mt_spiral", 1.0, 0.8, 1.35, 0.3, 0.003]]
const FOREST_TREES := [["mt_ruh_mor", 0.3, 0.9, 1.35, 0.45, 0.003], ["mt_ruh_mavi", 0.52, 0.9, 1.35, 0.45, 0.003],
	["mt_spiral_koyu", 0.68, 0.85, 1.4, 0.3, 0.003], ["mt_mantar", 0.8, 0.85, 1.3, 0.75, 0.0015],
	["tree_dead_large", 0.88, 0.9, 1.25, 0.45, 0.0], ["tree_dead_large_decorated", 0.94, 0.9, 1.1, 0.45, 0.0],
	["tree_dead_medium", 1.0, 1.0, 1.3, 0.35, 0.0]]

func _plant_trees(types: Array, n: int, rmin: float, tint: Color, dead_tint: Color) -> void:
	var xf := {}
	var cl := {}
	for t in types:
		xf[t[0]] = []
		cl[t[0]] = []
	var placed := 0
	while placed < n:
		var a := randf() * TAU
		var p := Vector2(sin(a), cos(a)) * randf_range(rmin, 117)
		if _near_path(p, 3.5) or _in_camp(p, 0.45):
			continue
		var roll := randf()
		for t in types:
			if roll <= float(t[1]):
				var s := randf_range(t[2], t[3])
				xf[t[0]].append(Decor.xform(Vector3(p.x, 0, p.y), randf() * TAU, s))
				cl[t[0]].append(Color(randf_range(0.85, 1.05), randf_range(0.9, 1.05), randf_range(0.85, 1.0)))
				_add_obstacle(p, float(t[4]) * s)
				break
		placed += 1
	for t in types:
		var nm: String = t[0]
		if nm.begins_with("mt_"):
			_magic_multi(nm, xf[nm], cl[nm], float(t[5]))
			continue
		var dead := nm.begins_with("tree_dead")
		Decor.multi(world, nm, xf[nm], cl[nm], fade_mats, t[5], dead_tint if dead else tint)


## Masalsı ağaçları tek seferde çizer (MultiMesh: aynı modelden yüzlerce kopya, telefonu yormaz).
func _magic_multi(kind: String, xf: Array, cols: Array, sway: float) -> void:
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = MagicTrees.mesh(kind)
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		mm.set_instance_color(i, cols[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = MagicTrees.material(fade_mats, sway)
	world.add_child(mmi)


func _build_nature() -> void:
	_plant_trees(MEADOW_TREES, 150, 20.0, Color("#d0f0b0"), Color.WHITE)
	_build_border(Color("#b8e0a0"), Color("#a8acb8"))
	_rocks(60, Color("#c8c8c0"))
	_dots(900, [Color("#ff5d5d"), Color("#ffe14d"), Color.WHITE, Color("#c77dff"), Color("#ff9ad5")], 0.12, 0.2, false)
	_grass(6000, Color("#2f6a20"), Color("#86c850"))


func _build_forest() -> void:
	_plant_trees(FOREST_TREES, 220, 12.0, Color("#6f9a86"), Color("#9a90a8"))
	_build_border(Color("#5f8576"), Color("#6c7288"))
	_rocks(70, Color("#8a8c98"))
	_dots(260, [Color("#7dffd0"), Color("#b98bff"), Color("#6fd0ff")], 0.14, 0.12, true)
	_grass(4000, Color("#173a20"), Color("#3f7a45"))


func _multi(mesh: PrimitiveMesh, col: Color, xf: Array, cols: Array, shadows := true, fade := false, glow := false) -> void:
	if fade:
		var sm := ShaderMaterial.new()
		sm.shader = FADE_SHADER
		sm.set_shader_parameter("base_color", col)
		sm.set_shader_parameter("use_instance_color", cols.size() > 0)
		sm.set_shader_parameter("hero_pos", Vector3(0, -100, 0))
		sm.set_shader_parameter("cam_pos", Vector3(0, -100, 1))
		fade_mats.append(sm)
		mesh.material = sm
	else:
		var m := _glow_mat(col) if glow else Hero.mat(col)
		if cols.size() > 0:
			m.vertex_color_use_as_albedo = true
		mesh.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = cols.size() > 0
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		if mm.use_colors:
			mm.set_instance_color(i, cols[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	if not shadows:
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mmi)


func _add_obstacle(c: Vector2, r: float) -> void:
	var key := Vector2i(floori(c.x / 6.0), floori(c.y / 6.0))
	if not grid.has(key):
		grid[key] = []
	grid[key].append([c, r])


## Bir noktayı dünya sınırına ve engellere (ağaç, ev, kaya) göre düzeltir.
func resolve(p: Vector3, r: float) -> Vector3:
	var q := Vector2(p.x, p.z)
	if not walk.is_empty():
		q = _clamp_walk(q, r)
	elif q.length() > WORLD_R:
		q = q.normalized() * WORLD_R
	var cx := floori(q.x / 6.0)
	var cy := floori(q.y / 6.0)
	for gx in range(cx - 1, cx + 2):
		for gy in range(cy - 1, cy + 2):
			var cell = grid.get(Vector2i(gx, gy))
			if cell == null:
				continue
			for o in cell:
				var c: Vector2 = o[0]
				var rr: float = o[1] + r
				var d := q - c
				if d.length_squared() < rr * rr:
					var l := d.length()
					q = c + (d / l * rr if l > 0.001 else Vector2(rr, 0))
	return Vector3(q.x, p.y, q.y)


## Zindanda bir noktayı odaların ve koridorların içinde tutar.
func _clamp_walk(q: Vector2, r: float) -> Vector2:
	var best := q
	var bd := INF
	for w in walk:
		var cand: Vector2
		if w[0] == "c":
			var c: Vector2 = w[1]
			var lim: float = w[2] - r
			var d := q - c
			if d.length() <= lim:
				return q
			cand = c + d.normalized() * lim
		else:
			var a: Vector2 = w[1]
			var b: Vector2 = w[2]
			var lim: float = w[3] - r
			var ab := b - a
			var cp := a + ab * clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var v := q - cp
			if v.length() <= lim:
				return q
			cand = cp + v.normalized() * lim
		if q.distance_to(cand) < bd:
			bd = q.distance_to(cand)
			best = cand
	return best


func _in_walk(q: Vector2, margin: float) -> bool:
	for w in walk:
		if w[0] == "c":
			if q.distance_to(w[1]) < float(w[2]) + margin:
				return true
		else:
			var a: Vector2 = w[1]
			var ab: Vector2 = w[2] - a
			var cp := a + ab * clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			if q.distance_to(cp) < float(w[3]) + margin:
				return true
	return false


## Zindan: giriş odası, iki yaratık odası ve boss odası.
func _build_dungeon(z: Dictionary) -> void:
	paths = []
	clear_r = 0.0
	var rooms := [[Vector2(0, 0), 8.0], [Vector2(0, -34), 10.0], [Vector2(18, -62), 10.0], [Vector2(18, -100), 15.0]]
	var halls := [[Vector2(0, -6), Vector2(0, -26), 2.6], [Vector2(0, -42), Vector2(14, -55), 2.6], [Vector2(18, -70), Vector2(18, -87), 3.0]]
	for rm in rooms:
		walk.append(["c", rm[0], rm[1]])
	for h in halls:
		walk.append(["s", h[0], h[1], h[2]])
	# zemin: oda ve koridorlarda taş karo, dışı koyu kaya
	var segs: Array = []
	for h in halls:
		segs.append([h[0], h[1], float(h[2]) + 0.6])
	var circles: Array = []
	for rm in rooms:
		circles.append([rm[0], float(rm[1]) + 0.7])
	var pm := PlaneMesh.new()
	pm.size = Vector2(300, 300)
	var ground := MeshInstance3D.new()
	ground.mesh = pm
	ground.material_override = Decor.ground_mat(z, segs, circles, 0.0, 0, 1)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(ground)
	# duvarlar: odaların ve koridorların kenarına kaya bloklar (geçitler açık kalır)
	var wall_pts: Array = []
	for rm in rooms:
		var c: Vector2 = rm[0]
		var rr: float = rm[1] + 0.9
		var n := int(TAU * rr / 1.5)
		for i in n:
			var a := i * TAU / n
			wall_pts.append(c + Vector2(sin(a), cos(a)) * rr)
	for h in halls:
		var a: Vector2 = h[0]
		var b: Vector2 = h[1]
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		var n := int(a.distance_to(b) / 1.5) + 1
		for i in n + 1:
			var p := a.lerp(b, float(i) / n)
			for s in [-1.0, 1.0]:
				wall_pts.append(p + side * s * (h[2] + 0.9))
	var wall := Color(z["wall"])
	var wxf := {"rock_single_C": [], "rock_single_E": [], "rock_single_D": []}
	var wcl := {"rock_single_C": [], "rock_single_E": [], "rock_single_D": []}
	for p in wall_pts:
		if _in_walk(p, 0.4):
			continue
		var k: String = wxf.keys().pick_random()
		var s := randf_range(6.5, 8.5)
		wxf[k].append(Transform3D(Basis.from_euler(Vector3(0, randf() * TAU, 0)).scaled(Vector3(s, randf_range(15.0, 22.0), s)), Vector3(p.x, -0.1, p.y)))
		wcl[k].append(Color.WHITE.darkened(randf() * 0.3))
	for k in wxf:
		Decor.multi(world, k, wxf[k], wcl[k], fade_mats, 0.0, wall.lightened(0.25))
	# meşaleler
	var torch_i := 0
	for rm in rooms:
		var c: Vector2 = rm[0]
		for k in (4 if rm[1] > 12.0 else 2):
			var a := k * TAU / (4 if rm[1] > 12.0 else 2) + 0.7 + torch_i
			var tp: Vector2 = c + Vector2(sin(a), cos(a)) * (float(rm[1]) - 0.6)
			_torch(Vector3(tp.x, 0, tp.y))
		torch_i += 1
	# süs: yerdeki lekeler / ağlar
	var deco := Color(z["deco"])
	for rm in rooms:
		for k in 5:
			var a := randf() * TAU
			var pp: Vector2 = rm[0] + Vector2(sin(a), cos(a)) * randf_range(2.0, rm[1] - 2.0)
			var dd := _inst(_disc(randf_range(0.5, 1.2)), Color(deco, 0.35), Vector3(pp.x, 0.035, pp.y))
			dd.material_override = _glow_mat(Color(deco, 0.3))
	_dungeon_props(rooms, halls, z)
	# giriş odasında dışarı çıkış kapısı (odanın ortasına bakar)
	_gate(Vector3(-4.5, 0, 2.5), atan2(4.5, -2.5), str(z["parent"]), "pad")
	# yaratıklar
	var mobs: Array = z["mobs"]
	var lv: Array = z["lv"]
	for ri in [1, 2]:
		var c: Vector2 = rooms[ri][0]
		for k in (6 if ri == 1 else 7):
			var a := randf() * TAU
			var pp := c + Vector2(sin(a), cos(a)) * randf_range(1.5, rooms[ri][1] - 2.0)
			_add_dungeon_mob(mobs.pick_random(), randi_range(int(lv[0]) + ri - 1, int(lv[1]) - 2 + ri), Vector3(pp.x, 0, pp.y), k == 0 and ri == 2)
	for h in halls:
		var mid: Vector2 = (h[0] + h[1]) / 2.0
		_add_dungeon_mob(mobs.pick_random(), int(lv[0]), Vector3(mid.x, 0, mid.y), false)
	var bc: Vector2 = rooms[3][0]
	var bl := OmniLight3D.new()
	bl.light_color = Color(z["deco"]).lerp(Color.WHITE, 0.5)
	bl.light_energy = 1.6
	bl.omni_range = 20.0
	bl.position = Vector3(bc.x, 7.0, bc.y)
	world.add_child(bl)
	boss = _add_dungeon_mob(str(z["boss"]), int(z["boss_lv"]), Vector3(bc.x, 0, bc.y - 3.0), false)


func _add_dungeon_mob(kind: String, lv: int, pos: Vector3, elite: bool) -> Monster:
	var m := Monster.new()
	m.setup(kind, lv, elite)
	m.no_respawn = true
	m.home = resolve(pos, m.radius)
	m.position = m.home
	m.target = m.home
	m.rotation.y = PI
	world.add_child(m)
	monsters.append(m)
	return m


## Boss'un çağırdığı yardımcı yaratık.
func summon(kind: String, lv: int, pos: Vector3) -> void:
	var m := _add_dungeon_mob(kind, lv, pos, false)
	m.state = "chase"
	_burst(m.position + Vector3(0, 0.5, 0), Color("#b98bff"), 14)


func _torch(pos: Vector3) -> void:
	var post := CylinderMesh.new()
	post.top_radius = 0.07
	post.bottom_radius = 0.11
	post.height = 1.8
	post.radial_segments = 6
	_inst(post, Color("#4a3222"), pos + Vector3(0, 0.9, 0))
	var cup := CylinderMesh.new()
	cup.top_radius = 0.26
	cup.bottom_radius = 0.12
	cup.height = 0.25
	cup.radial_segments = 8
	_inst(cup, Color("#3a3a42"), pos + Vector3(0, 1.85, 0))
	var f := Decor.fire(1.1)
	f.position = pos + Vector3(0, 2.0, 0)
	world.add_child(f)
	var fm := MeshInstance3D.new()
	var core := SphereMesh.new()
	core.radius = 0.16
	core.height = 0.3
	fm.mesh = core
	fm.material_override = _glow_mat(Color("#ffc060"))
	fm.position = pos + Vector3(0, 2.0, 0)
	world.add_child(fm)
	var light := OmniLight3D.new()
	light.light_color = Color("#ff9a40")
	light.light_energy = 1.8
	light.omni_range = 9.0
	light.position = pos + Vector3(0, 2.3, 0)
	world.add_child(light)
	_add_obstacle(Vector2(pos.x, pos.z), 0.3)


## Zindan eşyaları: duvar diplerinde fıçı / sandık, boss odasında sütunlar ve hazine.
func _dungeon_props(rooms: Array, halls: Array, z: Dictionary) -> void:
	var props := [["dungeon/barrel_large.gltf.glb", 1.0, 0.9], ["dungeon/barrel_small_stack.gltf.glb", 1.0, 0.9],
		["dungeon/crates_stacked.gltf.glb", 0.8, 0.9], ["dungeon/box_stacked.gltf.glb", 0.55, 0.95],
		["dungeon/chest.glb", 1.0, 0.8], ["dungeon/candle_triple.gltf.glb", 1.4, 0.3]]
	for ri in 3:
		var c: Vector2 = rooms[ri][0]
		var r: float = rooms[ri][1]
		var tries := 0
		var n := 0
		while n < 4 and tries < 40:
			tries += 1
			var a := randf() * TAU
			var pp := c + Vector2(sin(a), cos(a)) * (r - 1.3)
			var near_hall := false
			for h in halls:
				if pp.distance_to(h[0]) < 4.5 or pp.distance_to(h[1]) < 4.5:
					near_hall = true
			if near_hall or pp.distance_to(Vector2(-4.5, 2.5)) < 4.0:
				continue
			var pr: Array = props.pick_random()
			Decor.place(world, pr[0], Vector3(pp.x, 0, pp.y), atan2(c.x - pp.x, c.y - pp.y) + randf_range(-0.4, 0.4), pr[1])
			_add_obstacle(pp, pr[2])
			n += 1
	# boss odası: süslü sütun halkası, mumlar ve hazine
	var bc: Vector2 = rooms[3][0]
	var br: float = rooms[3][1]
	for i in 6:
		var a := PI / 6.0 + i * TAU / 6.0
		var pp := bc + Vector2(sin(a), cos(a)) * (br - 3.0)
		if pp.distance_to(halls[2][1]) < 5.0:
			continue
		Decor.place(world, "dungeon/pillar_decorated.gltf.glb", Vector3(pp.x, 0, pp.y), atan2(bc.x - pp.x, bc.y - pp.y), 1.1)
		_add_obstacle(pp, 0.9)
		Decor.place(world, "dungeon/candle_lit.gltf.glb", Vector3(pp.x, 0, pp.y) + Vector3(bc.x - pp.x, 0, bc.y - pp.y).normalized() * 1.3, 0.0, 1.3)
	var tp := Vector3(bc.x, 0, bc.y - br + 2.4)
	Decor.place(world, "dungeon/chest_gold.glb", tp, 0.0, 1.2)
	Decor.place(world, "dungeon/coin_stack_large.gltf.glb", tp + Vector3(1.8, 0, 0.3), 0.6, 0.9)
	Decor.place(world, "dungeon/coin_stack_large.gltf.glb", tp + Vector3(-1.8, 0, 0.2), -0.4, 0.8)
	_add_obstacle(Vector2(tp.x, tp.z), 1.6)
	var rc := Decor.rune_circle(br - 4.0, Color(z["deco"]).lerp(Color("#ff3050"), 0.5), 0.45, 0.12)
	rc.position = Vector3(bc.x, 0.04, bc.y)
	world.add_child(rc)
	if z.get("boss", "") == "kralice":
		for i in 5:
			var a := randf() * TAU
			var pp := bc + Vector2(sin(a), cos(a)) * randf_range(4.0, br - 3.0)
			Decor.place(world, ["skull", "bone_A", "ribcage"][i % 3], Vector3(pp.x, 0.05, pp.y), randf() * TAU, 0.45)


# ---------------- Boss saldırı uyarıları ----------------
## Yerde bir uyarı dairesi açar; süre dolunca içindeysen hasar alırsın.
func telegraph(pos: Vector3, r: float, delay: float, dmg: float, col: Color) -> void:
	var nd := Node3D.new()
	nd.position = Vector3(pos.x, 0.06 + ground_h(pos.x, pos.z), pos.z)
	world.add_child(nd)
	var outer := MeshInstance3D.new()
	outer.mesh = _disc(1.0)
	outer.material_override = _glow_mat(Color(col, 0.28))
	outer.material_override.no_depth_test = terrain_amp > 0.0   # tepede de görünsün
	outer.scale = Vector3(r, 1, r)
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nd.add_child(outer)
	var inner := MeshInstance3D.new()
	inner.mesh = _disc(1.0)
	inner.material_override = _glow_mat(Color(col, 0.45))
	inner.material_override.no_depth_test = terrain_amp > 0.0
	inner.position.y = 0.01
	inner.scale = Vector3(0.05, 1, 0.05)
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nd.add_child(inner)
	telegraphs.append({"node": nd, "inner": inner, "pos": pos, "r": r, "t": delay, "max": delay, "dmg": dmg, "col": col})


func _update_telegraphs(dt: float) -> void:
	for i in range(telegraphs.size() - 1, -1, -1):
		var t: Dictionary = telegraphs[i]
		t["t"] -= dt
		var k := 1.0 - float(t["t"]) / float(t["max"])
		var inner: Node3D = t["inner"]
		inner.scale = Vector3(t["r"] * k, 1, t["r"] * k)
		if float(t["t"]) <= 0.0:
			var pos: Vector3 = t["pos"]
			_burst(pos + Vector3(0, 0.3, 0), t["col"], 20)
			if Vector2(hero.position.x - pos.x, hero.position.z - pos.z).length() < float(t["r"]) + 0.3:
				damage_hero(float(t["dmg"]) * randf_range(0.9, 1.1))
			t["node"].queue_free()
			telegraphs.remove_at(i)


# ---------------- Canavar avlanma alanları ----------------
# Her alan: [başlangıç noktasına uzaklık, en düşük sv, en yüksek sv, türler, sayı, ad]
const CAMPS_CAYIR := [
	[46.0, 1, 2, ["sumuk"], 8, "Lav Çukuru"],
	[52.0, 2, 3, ["sumuk", "tavsan"], 8, "Lav Çukuru"],
	[60.0, 3, 4, ["tavsan", "sumuk"], 8, "Kristal Bayırı"],
	[68.0, 4, 5, ["tavsan"], 7, "Kristal Bayırı"],
	[76.0, 5, 6, ["mantar", "tavsan"], 8, "Kök Korusu"],
	[84.0, 6, 7, ["mantar"], 7, "Kök Korusu"],
	[92.0, 7, 8, ["kaplumbaga", "mantar"], 7, "Rün Kıyısı"],
	[104.0, 9, 10, ["kaplumbaga", "mantar"], 7, "Rün Kıyısı"],
]
const CAMPS_ORMAN := [
	[34.0, 10, 11, ["kurt"], 7, "Gölge İni"],
	[50.0, 11, 12, ["orumcek", "kurt"], 7, "Kemik Mezarlığı"],
	[66.0, 12, 14, ["kurt", "orumcek"], 7, "Gölge İni"],
	[84.0, 14, 15, ["zmantar", "orumcek"], 7, "Büyücü Sunağı"],
	[102.0, 15, 17, ["orumcek", "zmantar"], 7, "Kemik Mezarlığı"],
	[124.0, 17, 18, ["zmantar", "kurt"], 7, "Büyücü Sunağı"],
	[150.0, 19, 20, ["orumcek", "zmantar", "kurt"], 8, "Karanlık Koru"],
]
const CAMPS_DAG := [
	[34.0, 20, 21, ["buzkurt"], 7, "Kurt Geçidi"],
	[52.0, 21, 23, ["buzkurt", "trol"], 7, "Trol Kayalıkları"],
	[70.0, 23, 24, ["trol", "buzruh"], 7, "Donmuş Tepe"],
	[90.0, 24, 26, ["buzruh", "buzkurt"], 7, "Kristal Vadisi"],
	[110.0, 26, 27, ["yeti", "trol"], 7, "Yeti Yuvası"],
	[132.0, 27, 29, ["yeti", "buzruh"], 7, "Fırtına Zirvesi"],
	[156.0, 29, 30, ["yeti", "trol", "buzkurt"], 8, "Ebedi Buzul"],
]
const CAMP_R := 24.0


## Avlanma alanlarının yerini seçer (yollardan, kapılardan ve diğer alanlardan uzak).
## Hep aynı tohumla seçilir: alanlar her girişte aynı yerde olur.
func _plan_camps(specs: Array, avoid: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(zone + "_kamp")
	var ref := Vector2(zone_spawn().x, zone_spawn().z)
	for sp in specs:
		var best := Vector2.ZERO
		var best_err := 1e9
		for t in 600:
			var a := rng.randf() * TAU
			var p := Vector2(sin(a), cos(a)) * rng.randf_range(20.0, 116.0 - CAMP_R)
			var err := absf(p.distance_to(ref) - float(sp[0]))
			if err > 16.0 or err >= best_err or not _camp_ok(p, avoid):
				continue
			best = p
			best_err = err
		if best_err > 1e8:
			continue
		camps.append({"c": best, "r": CAMP_R, "lv": [int(sp[1]), int(sp[2])], "kinds": sp[3], "n": int(sp[4]), "name": str(sp[5])})


func _camp_ok(p: Vector2, avoid: Array) -> bool:
	var R := CAMP_R
	if p.length() < clear_r + R * 0.6 + 2.0:
		return false
	for pa in paths:
		var pts := _road_pts(pa)
		for i in pts.size() - 1:
			if _seg_dist(p, pts[i], pts[i + 1]) < R * 0.75 + 2.5:
				return false
	for av in avoid:
		if p.distance_to(av[0]) < float(av[1]) + R:
			return false
	for cp in camps:
		if p.distance_to(cp["c"]) < R * 2.0 + 2.0:
			return false
	return true


func _camp_circles() -> Array:
	var out: Array = []
	return out


func _in_camp(p: Vector2, k: float) -> bool:
	for cp in camps:
		if p.distance_to(cp["c"]) < float(cp["r"]) * k:
			return true
	return false


## Alanın tabelası (sınır yerde görünmez; alan sadece haritada çizilir).
func _camp_marker(cp: Dictionary) -> void:
	_camp_label(cp, cp["c"])


func _camp_label(cp: Dictionary, c: Vector2) -> void:
	var lb := Label3D.new()
	lb.text = "%s\nSv.%d-%d" % [cp["name"], cp["lv"][0], cp["lv"][1]]
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.pixel_size = 0.012
	lb.font_size = 48
	lb.outline_size = 12
	lb.modulate = Color("#ffd9a0")
	lb.position = Vector3(c.x, 3.6, c.y)
	world.add_child(lb)


func _spawn_monsters() -> void:
	for cp in camps:
		_camp_marker(cp)
		var c: Vector2 = cp["c"]
		for i in int(cp["n"]):
			var a := randf() * TAU
			var p := c + Vector2(sin(a), cos(a)) * sqrt(randf()) * (float(cp["r"]) - 1.2)
			var m := Monster.new()
			m.setup((cp["kinds"] as Array).pick_random(), randi_range(cp["lv"][0], cp["lv"][1]), randf() < 0.07)
			m.camp_c = Vector3(c.x, 0, c.y)
			m.camp_r = float(cp["r"])
			m.home = resolve(Vector3(p.x, 0, p.y), m.radius)
			m.position = m.home
			m.target = m.home
			world.add_child(m)
			monsters.append(m)


# ---------------- Geçit kapıları ----------------
func _update_gates(dt: float) -> void:
	gate_cd -= dt
	for sp in spinners:
		(sp[0] as Node3D).rotate_object_local(sp[1], dt * float(sp[2]))
	for g in gates:
		var sw: Node3D = g["swirl"]
		sw.rotate_object_local(Vector3.UP, dt * 2.5)
		if gate_cd > 0.0 or dead:
			continue
		var gp: Vector3 = g["pos"]
		if Vector2(hero.position.x - gp.x, hero.position.z - gp.z).length() < 1.6:
			_try_gate(g)
			return


func _try_gate(g: Dictionary) -> void:
	var tz: Dictionary = ZONES[g["to"]]
	if hero.level >= int(tz["min_lvl"]):
		_travel(g["to"])
		return
	pending_gate = g
	confirm_lbl.text = "%s tehlikeli! Buradaki yaratıklar %s.\nSen Sv. %d'sin. Yine de girmek istiyor musun?" % [tz["name"], str(tz["sub"]).replace(" bölgesi", ""), hero.level]
	_freeze_input()
	ui_open = true
	confirm_ui.show()


func _confirm_gate(yes: bool) -> void:
	confirm_ui.hide()
	ui_open = false
	if yes and pending_gate != null:
		_travel(pending_gate["to"])
	else:
		# kapıdan biraz geri çekil
		var gp: Vector3 = pending_gate["pos"]
		hero.position = resolve(hero.position + (Vector3(-gp.x, 0, -gp.z).normalized()) * 2.5, 0.45)
		gate_cd = 1.5
	pending_gate = null


## Bölgeye göre müzik ve ortam sesi; boss yakınsa boss müziği.
var _boss_music := false
var sound_btn: Button
var sound_ui: SoundUI
var _sound_was_open := false

func open_sound() -> void:
	if sound_ui.visible:
		return
	_sound_was_open = ui_open
	if playing:
		ui_open = true
		_freeze_input()
	sound_ui.refresh()
	sound_ui.show()

func close_sound() -> void:
	sound_ui.hide()
	Ses.save_settings()
	if playing:
		ui_open = _sound_was_open

## Ayarları uygular: kamera uzaklığı ve açısı, grafik kalitesi (gölge, çimen).
func apply_settings() -> void:
	var d: float = CAM_BASE_DIST * float(Ses.CAM_DISTS[Ses.cam_dist])
	var a := deg_to_rad(float(Ses.CAM_ANGLES[Ses.cam_angle]))
	CAM_OFF = Vector3(0, sin(a) * d, cos(a) * d)
	var high := Ses.quality == 1
	sun.shadow_enabled = high
	env.glow_enabled = high
	sun.directional_shadow_max_distance = 45.0 * float(Ses.CAM_DISTS[Ses.cam_dist])
	for gn in grass_nodes:
		(gn as Node3D).visible = high
	if playing and cam != null and hero != null:
		cam.position = hero.position + CAM_OFF
		cam.rotation = Vector3(-a, 0, 0)
		for fm in fade_mats:
			fm.set_shader_parameter("cam_pos", cam.position)


func _update_audio() -> void:
	# ses düğmesi: menüde sol üstte, oyunda çantanın solunda
	var in_game := playing
	sound_btn.anchor_left = 1.0 if in_game else 0.0
	sound_btn.anchor_right = sound_btn.anchor_left
	sound_btn.offset_left = -330.0 if in_game else 18.0
	sound_btn.offset_right = sound_btn.offset_left + 68.0
	sound_btn.offset_top = 18.0
	sound_btn.offset_bottom = 82.0
	sound_btn.visible = not sound_ui.visible and not account_ui.visible and not (in_game and (ui_open or dead))
	gm_btn.offset_left = sound_btn.offset_left - 84.0
	gm_btn.offset_right = gm_btn.offset_left + 76.0
	gm_btn.anchor_left = 1.0
	gm_btn.anchor_right = 1.0
	gm_btn.offset_top = 18.0
	gm_btn.offset_bottom = 82.0
	gm_btn.visible = in_game and hero != null and Online.is_gm() and not ui_open and not dead
	cmd_btn.anchor_left = 1.0
	cmd_btn.anchor_right = 1.0
	cmd_btn.offset_left = gm_btn.offset_left - 76.0
	cmd_btn.offset_right = cmd_btn.offset_left + 68.0
	cmd_btn.offset_top = 18.0
	cmd_btn.offset_bottom = 82.0
	cmd_btn.visible = gm_btn.visible
	if not playing:
		Ses.music("menu")
		Ses.ambience("")
		return
	var key := "zindan" if is_dungeon() else ("cayir" if zone == "ada" else zone)
	var b_on := false
	if boss != null and is_instance_valid(boss) and boss.is_alive() and hero != null and not dead:
		b_on = Vector2(boss.position.x - hero.position.x, boss.position.z - hero.position.z).length() < 20.0
	if b_on and not _boss_music:
		Ses.play("boss_roar", 0.0, 0.0)
	_boss_music = b_on
	Ses.music("boss" if b_on else key)
	Ses.ambience(key)


func _travel(to: String) -> void:
	var from := zone
	Ses.play("teleport")
	_freeze_input()
	ui_open = true
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.35)
	await tw.finished
	_load_zone(to)
	# hedef bölgede, geldiğimiz yere açılan kapının önüne çık
	hero.position = zone_spawn()
	for g in gates:
		if g["to"] == from:
			var gp: Vector3 = g["pos"]
			hero.position = resolve(gp - gp.normalized() * 4.5, 0.45)
	hero.facing = atan2(-hero.position.x, -hero.position.z)
	if from == "ada" and to == "cayir":
		hero.position = resolve(Vector3(dock_pos.x, 0, dock_pos.y), 0.45)
		hero.facing = atan2(-dock_pos.x, -dock_pos.y)
	elif to == "ada":
		hero.facing = PI
	cam.position = hero.position + CAM_OFF
	gate_cd = 2.0
	if pet_node != null:
		pet_node.position = hero.position + Vector3(-1.3, 0, 1.0)
	overlay.show_region(ZONES[to]["name"], ZONES[to]["sub"])
	quest_event("visit", null, to)
	_save()
	var tw2 := create_tween()
	tw2.tween_property(fade_rect, "color:a", 0.0, 0.45)
	ui_open = false


func _freeze_input() -> void:
	joy_index = -1
	joy_vec = Vector2.ZERO
	atk_held = false
	atk_touch = -1
	if hero != null:
		hero.moving = false


# ---------------- Oyun döngüsü ----------------
func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	kk.active = playing
	kk.tick(0)
	_update_audio()
	if not playing or ui_open:
		kk.tick(16)
		return
	kk.tick(1)
	_player_update(dt)
	hero.position.y = gh(hero.position)   # tepelerde zemine basar
	kk.tick(2)
	_update_loot(dt)
	kk.tick(3)
	_update_gates(dt)
	kk.tick(4)
	if ambient != null:
		ambient.tick(dt, hero.position)
	kk.tick(5)
	_update_telegraphs(dt)
	potion_cd = maxf(0.0, potion_cd - dt)
	kk.tick(6)
	for npm in npc_models:
		npm.tick(dt, hero.position)
	for o in orb_nodes:
		o.rotation.y += dt * 0.8
	kk.tick(7)
	var st := near_station()
	shop_btn.visible = not dead and st != ""
	if shop_btn.visible and shop_btn.text != STATIONS[st][0]:
		shop_btn.text = STATIONS[st][0]
		_paint_btn(shop_btn, STATIONS[st][1])
	talk_btn.visible = not dead and not shop_btn.visible and near_npc() != ""
	var act: Array = island.action(hero.position) if zone == "ada" and not dead and not shop_btn.visible and not talk_btn.visible else []
	act_btn.visible = not act.is_empty()
	if not act.is_empty() and act_btn.text != act[0]:
		act_btn.text = act[0]
	kk.tick(8)
	if zone == "ada":
		island.tick(dt)
	kk.tick(9)
	_update_projectiles(dt)
	kk.tick(10)
	_update_strikes(dt)
	kk.tick(11)
	_update_archer(dt)
	kk.tick(12)
	for m in monsters:
		m.tick(dt, hero, self)
	kk.tick(13)
	if pet_node != null and not dead:
		pet_node.tick(dt, self)
	kk.tick(14)
	cam.position = cam.position.lerp(hero.position + CAM_OFF, minf(1.0, dt * 6.0))
	if shake > 0.0:
		shake -= dt
		if Ses.shake_on:
			cam.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.6
	for fm in fade_mats:
		fm.set_shader_parameter("hero_pos", hero.position)
		fm.set_shader_parameter("cam_pos", cam.position)
	_update_range_ring()
	kk.tick(15)
	if Engine.get_process_frames() % 30 == 0:
		kk.info = "%s · canavar %d · mermi %d · düğüm %d · fps %d" % [hero.wcls(), monsters.size(), projectiles.size(),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Engine.get_frames_per_second())]
	save_t += dt
	if save_t > 10.0:
		save_t = 0.0
		_save()
	kk.tick(16)


func _player_update(dt: float) -> void:
	if dead:
		return
	var mv := joy_vec
	var kx := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var ky := float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	if kx != 0.0 or ky != 0.0:
		mv = Vector2(kx, ky).normalized()
	for i in 3:
		skill_cd[i] = maxf(0.0, skill_cd[i] - dt)
	hero.mana = minf(hero.max_mana(), hero.mana + hero.max_mana() * 0.06 * dt)
	if dash_t > 0.0:
		_dash_update(dt)
		return
	if slam_t > 0.0:
		slam_t -= dt
		hero.moving = false
		if slam_t <= 0.0:
			_slam_impact()
		return
	hero.moving = mv.length() > 0.15
	if hero.moving:
		var v := Vector3(mv.x, 0, mv.y) * hero.move_speed() * minf(1.0, mv.length())
		if hero.attack_t > 0.0:
			v *= 0.4
		hero.position = _fly_clamp(hero.position + v * dt) if hero.fly else resolve(hero.position + v * dt, 0.45)
		if hero.attack_t <= 0.0:
			hero.facing = atan2(mv.x, mv.y)
	atk_cd -= dt
	if (atk_held or Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_J)) and atk_cd <= 0.0:
		try_attack()
	if pending_hit > 0.0:
		pending_hit -= dt
		if pending_hit <= 0.0:
			_do_hit()
	hero.regen_wait -= dt
	if hero.regen_wait <= 0.0 and hero.hp < hero.max_hp():
		hero.hp = minf(hero.max_hp(), hero.hp + hero.max_hp() * 0.03 * dt)


func attack_center() -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	return Vector2(vs.x - 150, vs.y - 150)


func try_attack() -> void:
	if dead or hero.attack_t > 0.0 or hero.busy():
		return
	var best: Monster = null
	var bd := 4.0
	for m in monsters:
		if not m.is_alive():
			continue
		var d := Vector2(m.position.x - hero.position.x, m.position.z - hero.position.z).length()
		if d < bd:
			bd = d
			best = m
	var cd := hero.cdata()
	if cd["ranged"]:
		best = nearest_monster(float(cd["reach"]))
	if zone == "ada":
		var r := island.nearest_resource(hero.position, 3.2)
		if not r.is_empty():
			hero.facing = atan2(r["pos"].x - hero.position.x, r["pos"].y - hero.position.z)
	if best != null:
		var dv := best.position - hero.position
		hero.facing = atan2(dv.x, dv.z)
	hero.attack_t = hero.swing_time
	atk_cd = float(cd["atk_cd"])
	_attack_sound()
	pending_hit = hero.swing_time * 0.45
	atk_target = best


var atk_target: Monster


func nearest_monster(rng: float) -> Monster:
	var best: Monster = null
	var bd := rng
	for m in monsters:
		if not m.is_alive():
			continue
		var d := Vector2(m.position.x - hero.position.x, m.position.z - hero.position.z).length()
		if d < bd:
			bd = d
			best = m
	return best


func _do_hit() -> void:
	if zone == "ada" and island.hit(hero.position):
		return
	var cd := hero.cdata()
	var fwd := Vector3(sin(hero.facing), 0, cos(hero.facing))
	if cd["ranged"]:
		# büyücü ve destek: uzaktan ışık topu
		var t: Monster = atk_target if is_instance_valid(atk_target) and atk_target.is_alive() else null
		_shoot(hero.position + fwd * 0.6 + Vector3(0, 1.3, 0), fwd, t, 24.0 if cd.get("arrow", false) else 18.0, float(cd["reach"]) + 2.0, float(cd["hit_mult"]), cd["bolt"], 0.0, float(cd.get("hit_heal", 0.0)), 0.2, 0.0, "", cd.get("arrow", false))
		return
	var reach: float = cd["reach"]
	for m in monsters:
		if not m.is_alive():
			continue
		var dv := m.position - hero.position
		dv.y = 0.0
		var d := dv.length()
		if d > reach + m.radius:
			continue
		if d > 0.6 and fwd.dot(dv / d) < 0.25:
			continue
		_hit_monster(m, float(cd["hit_mult"]))


## Bir yaratığa kahramanın gücüyle vurur. mult: hasar çarpanı.
func _hit_monster(m: Monster, mult: float, force_crit := false) -> void:
	var crit := force_crit or randf() < hero.crit_chance()
	var fx_id := hit_fx
	if fx_id != "":   # yetenek puanı: her puan %8 daha güçlü
		mult *= 1.0 + Classes.SKILL_PWR * hero.skill_rank(str({"trap": "leap"}.get(fx_id, fx_id)))
	if hero.stealth_t > 0.0:
		fx_id = "ambush"
		# gölgeden saldırı: 3 kat hasar, kesin kritik
		mult *= 3.0
		crit = true
		hero.stealth_t = 0.0
	var dmg := hero.atk() * mult * randf_range(0.85, 1.15)
	if crit:
		dmg *= 1.8
	if hero.gm_oneshot and Online.is_gm():
		dmg = maxf(dmg, m.hp + 1.0)
		crit = true
	overlay.pop_text(m.position + Vector3(0, m.top_h(), 0), str(int(dmg)) + ("!" if crit else ""), GOLD if crit else Color.WHITE, crit)
	Ses.play("crit" if crit else ("hit_magic" if hero.cdata()["ranged"] else "hit"), -2.0 if crit else 0.0)
	Ses.play("slime" if m.kind.contains("sumuk") else "mob_hurt", -6.0, 0.12, 0.18)
	if fx_id != "":
		Fx.impact(self, m.position + Vector3(0, m.top_h() * 0.5, 0), fx_id, m.size_k)
	if m.take_damage(dmg, hero.position):
		_monster_killed(m)


# ---------------- Yetenekler ----------------
func skill_center(i: int) -> Vector2:
	var a: float = [PI, PI * 1.25, PI * 1.5][i]
	return attack_center() + Vector2(cos(a), sin(a)) * 150.0


func use_skill(i: int) -> void:
	if dead or ui_open or not playing:
		return
	var sk: Dictionary = skills()[i]
	kk.note("skill: %s" % sk.get("id", sk["name"]))
	if hero.level < int(sk["lvl"]):
		overlay.notify("%s, Sv. %d'de açılır" % [sk["name"], sk["lvl"]], Color(1, 1, 1, 0.8))
		return
	if skill_cd[i] > 0.0 or hero.busy() or hero.attack_t > 0.0:
		return
	if hero.mana < float(sk["mana"]):
		overlay.notify("Mana yetersiz!", Color("#5b8cff"))
		return
	var sid := str(sk["id"])
	var tgt: Monster = null
	if sid == "shadow":
		tgt = nearest_monster(9.0)
		if tgt == null:
			overlay.notify("Yakında hedef yok", Color(1, 1, 1, 0.8))
			return
	hero.mana -= float(sk["mana"])
	skill_cd[i] = float(sk["cd"]) * (1.0 - Classes.SKILL_CDR * hero.skill_rank(sid))
	Ses.play(SKILL_SOUNDS.get(sid, "cast"))
	match sid:
		"spin":
			hero.spin_t = Hero.SPIN_TIME
			_ring(hero.position, 3.4, Color("#9fe0ff"), 0.4)
			Fx.blade_arc(hero, Color("#bfeaff"), 3.2, Hero.SPIN_TIME)
			Fx.sparks(self, hero.position + Vector3(0, 1, 0), Color("#9fe0ff"), 26, 9.0, 0.25, 0.5, -2.0, 90.0)
			Fx.flash(self, hero.position, Color("#9fe0ff"), 2.0, 6.0, 0.35)
			_area_damage(hero.position, 3.4, 1.4, 0.0, "spin")
		"dash":
			var mv := joy_vec
			if mv.length() > 0.2:
				dash_dir = Vector3(mv.x, 0, mv.y).normalized()
			else:
				dash_dir = Vector3(sin(hero.facing), 0, cos(hero.facing))
			hero.facing = atan2(dash_dir.x, dash_dir.z)
			dash_t = 0.25
			hero.dash_t = 0.25
			_ring(hero.position, 1.8, Color("#cfe8ff"), 0.25)
			Fx.smoke(self, hero.position + Vector3(0, 0.4, 0), Color("#c9d6e6"), 10, 0.5)
			dash_hit.clear()
		"slam":
			slam_t = Hero.SLAM_TIME
			hero.slam_t = Hero.SLAM_TIME
		_:
			_class_skill(sid, tgt)


const SKILL_SOUNDS := {"spin": "spin", "dash": "dash", "slam": "swing_heavy", "fire": "fire", "ice": "ice",
	"meteor": "fire", "shadow": "shadow", "knives": "dagger", "stealth": "stealth", "heal": "heal",
	"shield": "shield", "holy": "holy", "pierce": "dagger", "leap": "dash", "rain": "cast"}

## Saldırı düğmesine basınca sınıfa göre ses: kılıç, hançer ya da büyü.
func _attack_sound() -> void:
	match hero.cls:
		"suikastci":
			Ses.play("dagger", -2.0)
		"buyucu", "destek":
			Ses.play("cast", -4.0, 0.12)
		_:
			Ses.play("swing_heavy" if hero.two_hand else "swing", -1.0, 0.1)


## Hedefe dön; hedef yoksa baktığın yöne.
func _aim(t: Monster) -> Vector3:
	if t != null:
		var dv := t.position - hero.position
		dv.y = 0.0
		hero.facing = atan2(dv.x, dv.z)
	return Vector3(sin(hero.facing), 0, cos(hero.facing))


## Büyücü, Suikastçı ve Destek yetenekleri.
func _class_skill(sid: String, tgt: Monster) -> void:
	var hp := hero.position
	match sid:
		"fire":  # Ateş Topu: hedefe uçar, patlar
			var t := nearest_monster(12.0)
			var f := _aim(t)
			hero.cast_t = Hero.CAST_TIME
			_shoot(hp + f * 0.6 + Vector3(0, 1.3, 0), f, t, 15.0, 14.0, 2.2, Color("#ff7a2a"), 2.6, 0.0, 0.42, 0.0, "fire")
		"ice":  # Buz Halkası: etrafındakileri dondurur
			hero.cast_t = Hero.CAST_TIME
			_ring(hp, 4.8, Color("#9fe8ff"), 0.45)
			_burst(hp + Vector3(0, 0.4, 0), Color("#d8f6ff"), 40)
			Fx.ice_spikes(self, hp, 4.8, ground_h)
			Fx.dome(self, hp, Color("#9fe8ff"), 4.6, 0.5)
			Fx.flash(self, hp, Color("#9fe8ff"), 3.0, 9.0, 0.6)
			_area_damage(hp, 4.8, 1.0, 2.5, "ice")
		"meteor":  # Meteor Yağmuru: hedef bölgeye 5 meteor
			var t := nearest_monster(12.0)
			var f := _aim(t)
			var c := t.position if t != null else hp + f * 6.0
			hero.cast_t = Hero.CAST_TIME
			for k in 5:
				var off := Vector3.ZERO if k == 0 else Vector3(randf_range(-2.6, 2.6), 0, randf_range(-2.6, 2.6))
				_meteor(c + off, 0.6 + k * 0.25)
		"shadow":  # Gölge Adımı: hedefin arkasına ışınlan ve vur
			_burst(hp + Vector3(0, 1, 0), Color("#8a5cd0"), 20)
			Fx.smoke(self, hp + Vector3(0, 0.8, 0), Color("#2a1a40"), 20, 0.6)
			var away := tgt.position - hp
			away.y = 0.0
			away = away.normalized() if away.length() > 0.01 else Vector3.FORWARD
			hero.position = resolve(tgt.position + away * (tgt.radius + 0.9), 0.45)
			_aim(tgt)
			cam.position = cam.position.lerp(hero.position + CAM_OFF, 0.5)
			_burst(hero.position + Vector3(0, 1, 0), Color("#8a5cd0"), 20)
			Fx.smoke(self, hero.position + Vector3(0, 0.8, 0), Color("#2a1a40"), 20, 0.6)
			Fx.flash(self, hero.position, Color("#8a6cff"), 2.5, 6.0, 0.4)
			hero.attack_t = hero.swing_time
			hit_fx = "shadow"
			_hit_monster(tgt, 2.2, true)
			hit_fx = ""
		"knives":  # Bıçak Yelpazesi: 5 bıçak
			var f := _aim(nearest_monster(8.0))
			hero.attack_t = hero.swing_time
			for k in 5:
				var d := f.rotated(Vector3.UP, (k - 2) * 0.24)
				_shoot(hp + d * 0.5 + Vector3(0, 1.1, 0), d, null, 22.0, 10.0, 1.0, Color("#d8e0ea"), 0.0, 0.0, 0.14, 0.0, "knives")
		"stealth":  # Gölge Pelerini: 5 sn görünmez, sonraki vuruş 3 kat
			hero.stealth_t = 5.0 * (1.0 + 0.05 * hero.skill_rank("stealth"))
			_burst(hp + Vector3(0, 1, 0), Color("#7a5cc0"), 24)
			Fx.smoke(self, hp + Vector3(0, 0.8, 0), Color("#241634"), 30, 0.9)
			overlay.notify("Görünmezsin! Sonraki vuruşun 3 kat", Color("#b9a6ff"))
		"heal":  # Şifa Işığı
			hero.cast_t = Hero.CAST_TIME
			_heal(hero.max_hp() * 0.35 * (1.0 + Classes.SKILL_PWR * hero.skill_rank("heal")))
			_ring(hp, 2.5, Color("#7dff9a"), 0.5)
			Fx.pillar(self, hp, Color("#7dff9a"), 1.1, 9.0, 1.0)
			Fx.rise(self, hp + Vector3(0, 0.2, 0), Color("#a8ffb8"), 40, 1.2, 1.3)
			Fx.flash(self, hp, Color("#7dff9a"), 2.5, 7.0, 0.8)
		"shield":  # Kutsal Kalkan: 6 sn az hasar
			hero.cast_t = Hero.CAST_TIME
			hero.shield_t = 6.0 * (1.0 + 0.05 * hero.skill_rank("shield"))
			_burst(hp + Vector3(0, 1, 0), Color("#ffe28a"), 24)
			Fx.dome(self, hp, Color("#ffe28a"), 2.2, 0.55)
			Fx.rise(self, hp + Vector3(0, 0.2, 0), Color("#ffe28a"), 26, 1.0, 1.0)
			Fx.flash(self, hp, Color("#ffe28a"), 2.5, 7.0, 0.6)
			overlay.notify("Kalkan: 6 sn boyunca %60 az hasar", Color("#ffe28a"))
		"pierce":  # Delici Ok: sıradaki herkesi deler
			var f := _aim(nearest_monster(14.0))
			hero.attack_t = hero.swing_time
			_shoot(hp + f * 0.6 + Vector3(0, 1.3, 0), f, null, 30.0, 18.0, 1.9, Color("#7fe0ff"), 0.0, 0.0, 0.2, 0.0, "pierce", true, true)
			Fx.flash(self, hp, Color("#7fe0ff"), 2.0, 5.0, 0.3)
		"leap":  # Geri Sıçrama: geriye zıpla, eski yere tuzak
			var f := Vector3(sin(hero.facing), 0, cos(hero.facing))
			var t := nearest_monster(9.0)
			if t != null:
				f = _aim(t)
			_trap(hp)
			dash_dir = -f
			dash_t = 0.22
			dash_hit.clear()
			leap = true
			hero.leap_back = true
			hero.dash_t = 0.22
			Fx.smoke(self, hp + Vector3(0, 0.4, 0), Color("#a8c890"), 10, 0.5)
		"rain":  # Ok Yağmuru: bölgeye 2 sn ok yağar
			var t := nearest_monster(13.0)
			var f := _aim(t)
			var c := t.position if t != null else hp + f * 7.0
			hero.cast_t = Hero.CAST_TIME
			rains.append({"pos": Vector3(c.x, ground_h(c.x, c.z), c.z), "t": 2.0, "tick": 0.25, "mark": _rain_mark(c)})
		"holy":  # Kutsal Patlama: hasar + sersemletme + şifa
			hero.cast_t = Hero.CAST_TIME
			_ring(hp, 5.2, Color("#ffe28a"), 0.5)
			_burst(hp + Vector3(0, 0.6, 0), Color("#fff1b0"), 44)
			Fx.pillar(self, hp, Color(1.0, 0.75, 0.3, 0.6), 1.3, 12.0, 0.8)
			Fx.cracks(self, hp, 5.0, Color("#ffe28a"), ground_h, 12)
			Fx.flash(self, hp, Color("#fff1b0"), 4.0, 11.0, 0.7)
			shake = 0.25
			_area_damage(hp, 5.2, 1.6, 1.0, "holy")
			_heal(hero.max_hp() * 0.15 * (1.0 + Classes.SKILL_PWR * hero.skill_rank("holy")))


func _heal(v: float) -> void:
	var before := hero.hp
	hero.hp = minf(hero.max_hp(), hero.hp + v)
	var got := int(hero.hp - before)
	if got > 0:
		overlay.pop_text(hero.position + Vector3(0, 2.2, 0), "+%d" % got, Color("#6dff8a"), false)


# ---------------- Uçan büyüler ----------------
## aoe > 0 ise çarpınca o yarıçapta patlar. heal: vuruşta canın yüzde kaçı iyileşir. target: takip edilen yaratık.
func _shoot(from: Vector3, dir: Vector3, target: Monster, spd: float, rng: float, mult: float, col: Color, aoe := 0.0, heal := 0.0, sz := 0.2, pet_dmg := 0.0, fx := "", arrow := false, pierce := false) -> void:
	if arrow:   # Okçu: gerçek ok
		var ar := Bow.arrow(col, 1.6 if pierce else 1.0)
		ar.position = from
		world.add_child(ar)
		ar.look_at(from + dir, Vector3.UP)
		Fx.trail(ar, col, 0.32 if pierce else 0.18, 26 if pierce else 12, 0.35 if pierce else 0.18)
		projectiles.append({"node": ar, "dir": dir.normalized(), "t": target, "spd": spd, "left": rng, "mult": mult, "col": col, "aoe": 0.0, "heal": heal, "pet": pet_dmg, "fx": fx, "arrow": true, "pierce": pierce, "hits": []})
		return
	var sm := SphereMesh.new()
	sm.radius = sz
	sm.height = sz * 2.0
	sm.radial_segments = 10
	sm.rings = 5
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = Fx.add_mat(col.lerp(Color.WHITE, 0.3), 1.3)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = from
	world.add_child(mi)
	Fx.trail(mi, col, sz * (2.2 if aoe > 0.0 else 1.8), 24 if aoe > 0.0 else 14, 0.4 if aoe > 0.0 else 0.22)
	var lt := OmniLight3D.new()
	lt.light_color = col
	lt.light_energy = 0.8
	lt.omni_range = 3.0
	mi.add_child(lt)
	projectiles.append({"node": mi, "dir": dir.normalized(), "t": target, "spd": spd, "left": rng, "mult": mult, "col": col, "aoe": aoe, "heal": heal, "pet": pet_dmg, "fx": fx})


func _update_projectiles(dt: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		var nd: Node3D = p["node"]
		var t = p["t"]
		if t != null and is_instance_valid(t) and t.is_alive():
			var to: Vector3 = t.position + Vector3(0, 0.6 * t.size_k, 0) - nd.position
			if to.length() > 0.01:
				p["dir"] = to.normalized()
		var step: float = float(p["spd"]) * dt
		nd.position += p["dir"] * step
		p["left"] = float(p["left"]) - step
		if p.get("arrow", false):
			nd.look_at(nd.position + p["dir"], Vector3.UP)
		var hit: Monster = null
		for m in monsters:
			if not m.is_alive() or (p.get("pierce", false) and (p["hits"] as Array).has(m)):
				continue
			if Vector2(m.position.x - nd.position.x, m.position.z - nd.position.z).length() < m.radius + 0.35:
				hit = m
				break
		if p.get("pierce", false) and hit != null:
			# Delici Ok: vurur ve yoluna devam eder
			p["hits"].append(hit)
			hit_fx = str(p["fx"])
			_hit_monster(hit, p["mult"])
			hit_fx = ""
			continue
		if hit == null and float(p["left"]) > 0.0:
			continue
		if float(p["aoe"]) > 0.0:
			var c := Vector3(nd.position.x, 0, nd.position.z)
			_ring(c, p["aoe"], p["col"], 0.35)
			_burst(nd.position, p["col"], 30)
			Fx.smoke(self, nd.position, Color("#3a2a22"), 14, 0.6)
			Fx.flash(self, nd.position, p["col"], 3.0, 8.0, 0.45)
			if float(p["pet"]) > 0.0:
				for m in monsters.duplicate():
					if m.is_alive() and Vector2(m.position.x - c.x, m.position.z - c.z).length() < float(p["aoe"]) + m.radius:
						pet_hit(m, p["pet"])
			else:
				_area_damage(c, p["aoe"], p["mult"], 0.0, str(p["fx"]))
		elif hit != null:
			_burst(nd.position, p["col"], 8)
			hit_fx = str(p["fx"])
			_hit_monster(hit, p["mult"])
			hit_fx = ""
			if float(p["heal"]) > 0.0:
				_heal(hero.max_hp() * float(p["heal"]))
		nd.queue_free()
		projectiles.remove_at(i)


## Gökten düşen meteor: delay saniye sonra yere çarpar.
func _meteor(pos: Vector3, delay: float) -> void:
	var sm := SphereMesh.new()
	sm.radius = 0.45
	sm.height = 0.9
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = Fx.add_mat(Color("#ffa050"), 1.4)
	mi.position = pos + Vector3(2.0, 14.0, 0)
	world.add_child(mi)
	Fx.trail(mi, Color("#ff6a1a"), 0.7, 26, 0.45)
	var mark := MeshInstance3D.new()
	mark.mesh = _disc(2.4)
	mark.material_override = _glow_mat(Color(1.0, 0.5, 0.15, 0.25))
	mark.material_override.no_depth_test = terrain_amp > 0.0
	mark.position = Vector3(pos.x, 0.06 + ground_h(pos.x, pos.z), pos.z)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mark)
	strikes.append({"node": mi, "mark": mark, "pos": Vector3(pos.x, ground_h(pos.x, pos.z), pos.z), "t": delay, "max": delay})


func _update_strikes(dt: float) -> void:
	for i in range(strikes.size() - 1, -1, -1):
		var s: Dictionary = strikes[i]
		s["t"] = float(s["t"]) - dt
		var k := 1.0 - maxf(0.0, float(s["t"])) / float(s["max"])
		var nd: Node3D = s["node"]
		nd.position = (s["pos"] as Vector3) + Vector3(2.0, 14.0, 0).lerp(Vector3(0, 0.3, 0), k)
		if float(s["t"]) <= 0.0:
			_ring(s["pos"], 2.4, Color("#ff9a3a"), 0.35)
			var gp := Vector3(s["pos"].x, ground_h(s["pos"].x, s["pos"].z), s["pos"].z)
			_burst(gp + Vector3(0, 0.3, 0), Color("#ffb060"), 26)
			Fx.cracks(self, gp, 2.4, Color("#ff6a1a"), ground_h, 6)
			Fx.nova(self, gp + Vector3(0, 0.5, 0), Color("#ff6a1a"), 2.6, 0.5)
			Fx.smoke(self, gp + Vector3(0, 0.4, 0), Color("#3a2a22"), 14, 0.7)
			Fx.flash(self, gp, Color("#ff8a3a"), 3.0, 8.0, 0.45)
			shake = maxf(shake, 0.15)
			_area_damage(s["pos"], 2.4, 1.3, 0.5, "meteor")
			nd.queue_free()
			s["mark"].queue_free()
			strikes.remove_at(i)


# ---------------- Okçu: tuzak ve ok yağmuru ----------------
func _trap(pos: Vector3) -> void:
	var g := Node3D.new()
	world.add_child(g)
	g.position = Vector3(pos.x, ground_h(pos.x, pos.z) + 0.05, pos.z)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 0.6
	cm.height = 0.08
	_inst(cm, Color("#5a4a3a"), Vector3.ZERO, g)
	for k in 8:   # dişler
		var a := k * TAU / 8.0
		var tm := CylinderMesh.new()
		tm.top_radius = 0.0
		tm.bottom_radius = 0.07
		tm.height = 0.25
		_inst(tm, Color("#c9ced6"), Vector3(cos(a) * 0.42, 0.14, sin(a) * 0.42), g)
	var core := _inst(_disc(0.25), Color("#7fd36a"), Vector3(0, 0.06, 0), g)
	core.material_override = Fx.add_mat(Color("#7fd36a"), 1.6)
	traps.append({"node": g, "pos": g.position, "t": 8.0, "arm": 0.35})


func _rain_mark(c: Vector3) -> Node3D:
	var mark := MeshInstance3D.new()
	mark.mesh = _disc(3.2)
	mark.material_override = Fx.add_mat(Color(0.5, 0.9, 0.5, 0.18), 1.0)
	mark.position = Vector3(c.x, ground_h(c.x, c.z) + 0.06, c.z)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mark)
	return mark


func _update_archer(dt: float) -> void:
	for i in range(traps.size() - 1, -1, -1):
		var tr: Dictionary = traps[i]
		tr["t"] = float(tr["t"]) - dt
		tr["arm"] = float(tr["arm"]) - dt
		var fire := float(tr["t"]) <= 0.0
		if float(tr["arm"]) <= 0.0 and not fire:
			for m in monsters:
				if m.is_alive() and Vector2(m.position.x - tr["pos"].x, m.position.z - tr["pos"].z).length() < 1.6 + m.radius:
					fire = true
					break
		if fire:
			var p: Vector3 = tr["pos"]
			_ring(p, 2.8, Color("#9fe07f"), 0.35)
			Fx.sparks(self, p + Vector3(0, 0.4, 0), Color("#b8f08a"), 26, 7.0, 0.28, 0.6, -9.0, 70.0)
			Fx.flash(self, p, Color("#9fe07f"), 2.5, 7.0, 0.4)
			shake = maxf(shake, 0.12)
			_area_damage(p, 2.8, 1.7, 2.0, "trap")
			tr["node"].queue_free()
			traps.remove_at(i)
	for i in range(rains.size() - 1, -1, -1):
		var rn: Dictionary = rains[i]
		rn["t"] = float(rn["t"]) - dt
		rn["tick"] = float(rn["tick"]) - dt
		if float(rn["tick"]) <= 0.0:
			rn["tick"] = 0.4
			var c: Vector3 = rn["pos"]
			for k in 6:   # gökten düşen oklar
				var off := Vector3(randf_range(-2.8, 2.8), 0, randf_range(-2.8, 2.8))
				var ar := Bow.arrow(Color("#9fe07f"), 1.1)
				world.add_child(ar)
				var land := c + off
				land.y = ground_h(land.x, land.z)
				ar.position = land + Vector3(-1.2, 9.0, 0)
				ar.look_at(land, Vector3.UP)
				var tw := ar.create_tween()
				tw.tween_property(ar, "position", land + Vector3(0, 0.3, 0), 0.22 + k * 0.03).set_ease(Tween.EASE_IN)
				tw.tween_interval(0.5)
				tw.tween_callback(ar.queue_free)
			Fx.sparks(self, c + Vector3(0, 0.3, 0), Color("#c8f0a0"), 10, 4.0, 0.2, 0.4, -8.0, 80.0)
			_area_damage(c, 3.2, 0.6, 0.0, "rain")
		if float(rn["t"]) <= 0.0:
			rn["mark"].queue_free()
			rains.remove_at(i)


func _area_damage(center: Vector3, r: float, mult: float, stun: float, fx := "") -> void:
	hit_fx = fx
	for m in monsters:
		if not m.is_alive():
			continue
		var d := Vector2(m.position.x - center.x, m.position.z - center.z).length()
		if d > r + m.radius:
			continue
		if stun > 0.0 and not m.is_boss:
			m.stun_t = stun
		_hit_monster(m, mult)
	hit_fx = ""


func _dash_update(dt: float) -> void:
	dash_t -= dt
	hero.moving = false
	hero.position = resolve(hero.position + dash_dir * 28.0 * (1.0 + hero.wing_bonus("dash") / 100.0) * dt, 0.45)
	Fx.sparks(self, hero.position + Vector3(0, 0.9, 0), Color("#cfe8ff"), 4, 1.5, 0.45, 0.35, 0.0, 180.0)
	if leap:
		if dash_t <= 0.0:
			leap = false
			hero.leap_back = false
		return
	for m in monsters:
		if not m.is_alive() or dash_hit.has(m):
			continue
		var d := Vector2(m.position.x - hero.position.x, m.position.z - hero.position.z).length()
		if d < 1.4 + m.radius:
			dash_hit.append(m)
			hit_fx = "dash"
			_hit_monster(m, 1.2)
			hit_fx = ""


func _slam_impact() -> void:
	_ring(hero.position, 5.0, Color("#ffb347"), 0.5)
	_burst(hero.position + Vector3(0, 0.2, 0), Color("#ffb347"), 30)
	Fx.cracks(self, hero.position, 4.6, Color("#ff8a2a"), ground_h)
	Fx.smoke(self, hero.position + Vector3(0, 0.3, 0), Color("#a0846a"), 24, 1.6)
	Fx.flash(self, hero.position, Color("#ffb347"), 3.5, 9.0, 0.5)
	shake = 0.35
	_area_damage(hero.position, 5.0, 1.8, 2.0, "slam")


func _ring(pos: Vector3, r: float, col: Color, dur: float) -> void:
	var p := Vector3(pos.x, ground_h(pos.x, pos.z), pos.z)
	Fx.shockwave(self, p, r, col, dur + 0.1)


func _monster_killed(m: Monster) -> void:
	var gain := m.xp_val
	var diff := hero.level - m.level
	if diff >= 5:
		gain = maxi(1, int(gain * 0.2))
	elif diff >= 3:
		gain = int(gain * 0.6)
	overlay.pop_text(m.position + Vector3(0, m.top_h() + 0.6, 0), "+%d EXP" % gain, Color("#7cc4ff"), false)
	Ses.play("boss_die" if m.is_boss else ("slime" if m.kind.contains("sumuk") else "mob_die"), 0.0 if m.is_boss else -3.0)
	Ses.play("coin", -4.0, 0.1)
	_burst(m.position + Vector3(0, 0.5, 0), GOLD if m.elite else Color("#e8f5c8"), 18)
	_roll_drops(m)
	var gold := int((2.0 + m.level * 1.5) * randf_range(0.8, 1.2))
	if m.elite:
		gold *= 4
	if m.is_boss:
		gold = 150 if m.level < 12 else 600
	if diff >= 5:
		gold = maxi(1, gold / 3)
	hero.gold += gold
	overlay.pop_text(m.position + Vector3(0, m.top_h() + 1.1, 0), "+%d altın" % gold, GOLD, false)
	if m.is_boss:
		overlay.banner("BOSS YENİLDİ!", "%s yenildi  ·  çıkış kapısı açıldı" % m.display_name, Color("#ff9a2e"))
		shake = 0.5
		if is_dungeon():
			_gate(Vector3(m.home.x, 0, m.home.z + 6.0), 0.0, str(ZONES[zone]["parent"]), "pad")
	add_xp(gain)
	pet_gain(gain)
	quest_event("kill", m)


func add_xp(gain: int) -> void:
	if hero.level >= Hero.MAX_LEVEL:
		return
	hero.xp += gain
	var up := false
	while hero.xp >= hero.xp_need() and hero.level < Hero.MAX_LEVEL:
		hero.xp -= hero.xp_need()
		hero.level += 1
		up = true
	if up:
		hero.hp = hero.max_hp()
		hero.mana = hero.max_mana()
		overlay.level_up(hero.level)
		Ses.play("levelup", 0.0, 0.0)
		overlay.notify("+%d stat puanı! Çantadan dağıtabilirsin" % Classes.POINTS_PER_LEVEL, Color("#7cc4ff"))
		for sk in skills():
			if int(sk["lvl"]) == hero.level:
				overlay.notify("Yeni yetenek açıldı: %s" % sk["name"], GOLD)
		update_bag_btn()
		_update_npc_marks()
		_burst(hero.position + Vector3(0, 1, 0), GOLD, 50)
		_save()


# ---------------- Eşya düşürme ve toplama ----------------
func _roll_drops(m: Monster) -> void:
	if m.is_boss:
		for i in 2:
			var a := i * TAU / 2.0
			_spawn_loot(resolve(m.position + Vector3(sin(a), 0, cos(a)) * 1.8, 0.3), Items.roll_boss(m.level))
		return
	var n := 0
	# eşya düşme şansı: sıradan canavar %3, elit %35
	if randf() < (0.35 if m.elite else 0.03):
		n = 1
	for i in n:
		var p := m.position + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8))
		_spawn_loot(resolve(p, 0.3), Items.roll(m.level, m.elite))


func _spawn_loot(pos: Vector3, it: Dictionary) -> void:
	var col := Items.rarity_color(int(it["rarity"]))
	var nd := Node3D.new()
	nd.position = Vector3(pos.x, ground_h(pos.x, pos.z), pos.z)
	add_child(nd)
	var sack := SphereMesh.new()
	sack.radius = 0.26
	sack.height = 0.46
	var sm := _inst(sack, Color("#9a6a3a"), Vector3(0, 0.3, 0), nd)
	var tie := SphereMesh.new()
	tie.radius = 0.1
	tie.height = 0.2
	var tm := _inst(tie, col, Vector3(0, 0.26, 0), sm)
	tm.material_override.emission_enabled = true
	tm.material_override.emission = col
	var beam := CylinderMesh.new()
	beam.top_radius = 0.05
	beam.bottom_radius = 0.12
	beam.height = 3.0 + int(it["rarity"]) * 0.8
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(col, 0.45)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var bi := MeshInstance3D.new()
	bi.mesh = beam
	bi.material_override = bm
	bi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bi.position.y = beam.height / 2.0
	nd.add_child(bi)
	loots.append({"node": nd, "sack": sm, "item": it, "t": randf() * 3.0})


func _update_loot(dt: float) -> void:
	full_msg_t -= dt
	for i in range(loots.size() - 1, -1, -1):
		var L: Dictionary = loots[i]
		L["t"] += dt
		var nd: Node3D = L["node"]
		var sk: Node3D = L["sack"]
		sk.position.y = 0.3 + sin(float(L["t"]) * 3.0) * 0.08
		sk.rotation.y += dt
		if float(L["t"]) > 120.0:
			nd.queue_free()
			loots.remove_at(i)
			continue
		var dv := nd.position - hero.position
		dv.y = 0.0
		if dead or dv.length() > 1.3:
			continue
		pick_loot(L)


## Yerdeki eşyayı çantaya koyar (kahraman ya da baykuş toplar).
func pick_loot(L: Dictionary) -> void:
	if not loots.has(L):
		return
	if hero.bag.size() >= Hero.BAG_SIZE:
		if full_msg_t <= 0.0:
			overlay.notify("Çanta dolu! Bir eşya giy ya da at.", Color("#ff6b6b"))
			Ses.play("ui_error")
			full_msg_t = 3.0
		return
	var nd: Node3D = L["node"]
	hero.bag.append(L["item"])
	Ses.play("loot_rare" if int(L["item"]["rarity"]) >= 3 else "loot")
	_announce_item(L["item"], nd.position)
	nd.queue_free()
	loots.erase(L)
	update_bag_btn()


# ---------------- Evcil hayvan ----------------
## Yanındaki evcil hayvanı oluşturur (ya da kaldırır).
func spawn_pet() -> void:
	if pet_node != null:
		pet_node.queue_free()
		pet_node = null
	if hero == null or hero.pet == "" or not hero.pets.has(hero.pet):
		return
	pet_node = Pet.new()
	pet_node.setup(hero.pet, int(hero.pets[hero.pet]["lvl"]))
	add_child(pet_node)
	pet_node.position = hero.position + Vector3(-1.3, 0, 1.0)


func buy_pet(k: String) -> bool:
	var d: Dictionary = Pet.DATA[k]
	if hero.pets.has(k) or hero.gold < int(d["price"]) or hero.level < int(d["lvl"]):
		return false
	hero.gold -= int(d["price"])
	hero.pets[k] = {"lvl": 1, "xp": 0}
	set_pet(k)
	return true


func set_pet(k: String) -> void:
	hero.pet = k
	spawn_pet()
	if k != "":
		_burst(pet_node.position + Vector3(0, 1, 0), Pet.DATA[k]["col"], 24)
	_save()


## Evcil hayvan yaratığa vurur (kendi gücüyle).
func pet_hit(m: Monster, base: float) -> void:
	if not is_instance_valid(m) or not m.is_alive():
		return
	var dmg := base * randf_range(0.85, 1.15)
	overlay.pop_text(m.position + Vector3(0, m.top_h(), 0), str(int(dmg)), Color("#9fe0ff"), false)
	if m.take_damage(dmg, pet_node.position if pet_node != null else hero.position):
		_monster_killed(m)


func pet_fireball(from: Vector3, t: Monster, dmg: float) -> void:
	var d := (t.position - from)
	d.y = 0.0
	_shoot(from, d.normalized(), t, 13.0, 12.0, 0.0, Color("#ff7a2a"), 1.8, 0.0, 0.26, dmg)


func pet_heal(v: float, from: Vector3) -> void:
	_heal(v)
	_burst(hero.position + Vector3(0, 1.2, 0), Color("#ff9ae0"), 12)


## Evcil hayvan da kahramanla birlikte EXP kazanır (en fazla kahramanın seviyesi kadar).
func pet_gain(gain: int) -> void:
	if pet_node == null or not hero.pets.has(hero.pet):
		return
	var pd: Dictionary = hero.pets[hero.pet]
	if int(pd["lvl"]) >= hero.level:
		return
	pd["xp"] = int(pd["xp"]) + gain
	while int(pd["xp"]) >= Pet.xp_need(int(pd["lvl"])) and int(pd["lvl"]) < hero.level:
		pd["xp"] = int(pd["xp"]) - Pet.xp_need(int(pd["lvl"]))
		pd["lvl"] = int(pd["lvl"]) + 1
		pet_node.level = int(pd["lvl"])
		pet_node.update_label()
		overlay.notify("%s seviye atladı! (Sv. %d)" % [Pet.DATA[hero.pet]["name"], int(pd["lvl"])], Color("#9fe0ff"))
		_burst(pet_node.position + Vector3(0, 1, 0), Color("#9fe0ff"), 20)


func _announce_item(it: Dictionary, pos: Vector3) -> void:
	var r := int(it["rarity"])
	var col := Items.rarity_color(r)
	overlay.notify("%s  ·  %s" % [Items.RARITY_NAMES[r], it["name"]], col)
	if r >= 3:
		_burst(pos + Vector3(0, 0.6, 0), col, 30 if r == 4 else 18)
	if r == 4:
		overlay.banner("EFSANEVİ EŞYA!", it["name"], col)


func map_center() -> Vector2:
	return Vector2(9, -50) if is_dungeon() else Vector2.ZERO

func map_extent() -> float:
	if zone == "ada":
		return 50.0
	return 68.0 if is_dungeon() else WORLD_R + 20.0


func update_bag_btn() -> void:
	if hero != null:
		var sp := hero.skill_points_free()
		skill_btn.text = "Yetenekler ★%d" % sp if sp > 0 else "Yetenekler"
		_paint_btn(skill_btn, Color("#8a5ad8") if sp > 0 else Color("#6a4aa8"))
		bag_btn.text = "Çanta %d/%d" % [hero.bag.size(), Hero.BAG_SIZE]
		var fp := hero.free_points()
		if fp > 0:
			bag_btn.text += "  ★%d" % fp
		_paint_btn(bag_btn, Color("#b07a1f") if fp > 0 else Color("#8a5a2b"))


func open_bag() -> void:
	if dead or not playing or ui_open:
		return
	ui_open = true
	joy_index = -1
	joy_vec = Vector2.ZERO
	atk_held = false
	atk_touch = -1
	hero.moving = false
	bag_btn.hide()
	shop_btn.hide()
	talk_btn.hide()
	bag_ui.open()


func open_shop() -> void:
	if dead or not playing or ui_open:
		return
	ui_open = true
	_freeze_input()
	bag_btn.hide()
	shop_btn.hide()
	if zone == "cayir":
		quest_event("talk", null, "tuccar")
	shop_ui.open()


func close_shop() -> void:
	ui_open = false
	shop_ui.hide()
	bag_btn.show()
	update_bag_btn()
	_save()


## Dükkândaki eşyalar; seviye atlayınca yenilenir.
func shop_stock() -> Array:
	if stock_lvl != hero.level:
		stock_lvl = hero.level
		stock.clear()
		for i in 6:
			stock.append(Items.roll_shop(randi_range(1, 10)))  # tüccar hep düşük seviye satar
	return stock


func potion_info(p: String) -> Dictionary:
	var L := hero.level if hero != null else 1
	match p:
		"can":
			return {"name": "Can İksiri", "desc": "Canının %40'ını hemen doldurur", "price": 10 + L * 3}
		"mana":
			return {"name": "Mana İksiri", "desc": "Manının %50'sini hemen doldurur", "price": 8 + L * 2}
	return {"name": "Işınlanma Parşömeni", "desc": "Nerede olursan ol köye ışınlar", "price": 40}


func potion_center(i: int) -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	return Vector2(76 + i * 84, vs.y - 300)


func use_potion(i: int) -> void:
	if dead or ui_open or not playing:
		return
	var p: String = POTION_KEYS[i]
	var info := potion_info(p)
	if int(hero.potions.get(p, 0)) <= 0:
		overlay.notify("%s kalmadı. Tüccardan alabilirsin" % info["name"], Color(1, 1, 1, 0.8))
		return
	if p == "parsomen":
		hero.potions[p] -= 1
		Ses.play("teleport")
		_burst(hero.position + Vector3(0, 1, 0), Color("#b98bff"), 30)
		_recall()
		return
	if potion_cd > 0.0:
		return
	if p == "can" and hero.hp >= hero.max_hp():
		overlay.notify("Canın zaten dolu", Color(1, 1, 1, 0.8))
		return
	if p == "mana" and hero.mana >= hero.max_mana():
		overlay.notify("Manan zaten dolu", Color(1, 1, 1, 0.8))
		return
	hero.potions[p] -= 1
	potion_cd = 1.0
	Ses.play("potion")
	if p == "can":
		_heal(hero.max_hp() * 0.4)
		_burst(hero.position + Vector3(0, 1, 0), Color("#ff6b6b"), 16)
	else:
		hero.mana = minf(hero.max_mana(), hero.mana + hero.max_mana() * 0.5)
		_burst(hero.position + Vector3(0, 1, 0), Color("#6b9bff"), 16)


## Işınlanma parşömeni: köy meydanına dön.
func _recall() -> void:
	_freeze_input()
	ui_open = true
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.4)
	await tw.finished
	if zone != "cayir":
		_load_zone("cayir")
	hero.position = zone_spawn()
	hero.facing = 0.0
	cam.position = hero.position + CAM_OFF
	gate_cd = 2.0
	overlay.show_region(ZONES["cayir"]["name"], ZONES["cayir"]["sub"])
	_save()
	var tw2 := create_tween()
	tw2.tween_property(fade_rect, "color:a", 0.0, 0.4)
	await tw2.finished
	ui_open = false


func open_map() -> void:
	if dead or not playing or ui_open:
		return
	ui_open = true
	_freeze_input()
	map_ui.show()


func close_map() -> void:
	map_ui.hide()
	ui_open = false


func close_bag() -> void:
	ui_open = false
	bag_ui.hide()
	bag_btn.show()
	_save()


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode >= KEY_1 and ev.keycode <= KEY_3:
		use_skill(ev.keycode - KEY_1)
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_Q, KEY_E, KEY_R]:
		use_potion([KEY_Q, KEY_E, KEY_R].find(ev.keycode))
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_M:
		if map_ui.visible:
			close_map()
		else:
			open_map()
		return
	if ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_B or ev.keycode == KEY_I):
		if ui_open:
			close_bag()
		else:
			open_bag()


func monster_hits(m: Monster) -> void:
	damage_hero(maxf(1.0, m.atk - hero.defense() * 0.5) * randf_range(0.85, 1.15))


func damage_hero(dmg: float) -> void:
	if dead or dash_t > 0.0:
		return
	if hero.gm_god and Online.is_gm():
		overlay.pop_text(hero.position + Vector3(0, 2.1, 0), "0", Color("#c98bff"), false)
		return
	if hero.shield_t > 0.0:
		dmg *= 0.4
	hero.hp -= dmg
	hero.regen_wait = 4.0
	hero.hurt_t = 0.15
	Ses.play("hero_hurt", -3.0, 0.1, 0.2)
	overlay.pop_text(hero.position + Vector3(0, 2.1, 0), str(int(dmg)), Color("#ff5a5a"), false)
	if hero.hp <= 0.0:
		_die()


func _die() -> void:
	kk.note("öldü")
	dead = true
	Ses.play("hero_die")
	dash_t = 0.0
	slam_t = 0.0
	hero.hp = 0.0
	hero.alive = false
	hero.moving = false
	joy_index = -1
	joy_vec = Vector2.ZERO
	atk_held = false
	death_ui.show()


func _revive() -> void:
	hero.xp = int(hero.xp * 0.9)
	hero.position = zone_spawn()
	hero.revive()
	dead = false
	death_ui.hide()
	cam.position = hero.position + CAM_OFF
	_save()


func _burst(pos: Vector3, col: Color, n: int) -> void:
	Fx.sparks(self, pos, col, n, 6.0, 0.3, 0.8, -7.0, 70.0)


# ---------------- Dokunma ve klavye ----------------
func _input(ev: InputEvent) -> void:
	if not playing or dead or ui_open:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if overlay.minimap_rect().has_point(ev.position):
				open_map()
				return
			for i in 3:
				if ev.position.distance_to(skill_center(i)) < 54.0:
					use_skill(i)
					return
			for i in 3:
				if ev.position.distance_to(potion_center(i)) < 38.0:
					use_potion(i)
					return
			if ev.position.distance_to(attack_center()) < 95.0:
				atk_touch = ev.index
				atk_held = true
				try_attack()
			elif ev.position.x < get_viewport().get_visible_rect().size.x * 0.5 and joy_index == -1:
				joy_index = ev.index
				joy_origin = ev.position
				joy_vec = Vector2.ZERO
		else:
			if ev.index == joy_index:
				joy_index = -1
				joy_vec = Vector2.ZERO
			if ev.index == atk_touch:
				atk_touch = -1
				atk_held = false
	elif ev is InputEventScreenDrag and ev.index == joy_index:
		var d: Vector2 = ev.position - joy_origin
		joy_vec = d.limit_length(78.0) / 78.0


# ---------------- Menü ----------------
func _style(col: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(10)
	return sb

func _lbl(t: String, fs: int, col := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _btn(t: String, col := GOLD) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 62)
	b.add_theme_font_size_override("font_size", 24)
	_paint_btn(b, col)
	b.pressed.connect(func(): Ses.play("ui_click", -4.0, 0.03))
	return b

func _paint_btn(b: Button, col: Color) -> void:
	b.add_theme_stylebox_override("normal", _style(col))
	b.add_theme_stylebox_override("hover", _style(col.lightened(0.12)))
	b.add_theme_stylebox_override("pressed", _style(col.darkened(0.15)))
	var fc := Color("#1b1400") if col.get_luminance() > 0.5 else Color.WHITE
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, fc)


func _build_menu(ui: CanvasLayer) -> void:
	menu = Control.new()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(menu)
	var panel := PanelContainer.new()
	var sb := _style(Color(0.07, 0.09, 0.14, 0.88))
	sb.set_corner_radius_all(22)
	sb.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", sb)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -490
	panel.offset_right = -36
	panel.offset_top = -340
	panel.offset_bottom = 340
	sb.set_content_margin_all(20)
	menu.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	vb.add_child(_lbl("Karakterini seç", 34, GOLD))
	# sınıf seçimi
	var cg := GridContainer.new()
	cg.columns = 2
	cg.add_theme_constant_override("h_separation", 10)
	cg.add_theme_constant_override("v_separation", 10)
	vb.add_child(cg)
	for c in Classes.LIST:
		var b := _btn(Classes.DATA[c]["name"])
		b.custom_minimum_size = Vector2(0, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_select_class.bind(c))
		cg.add_child(b)
		class_btns[c] = b
	class_desc = _lbl("", 17, Color(1, 1, 1, 0.85))
	class_desc.custom_minimum_size = Vector2(0, 48)
	vb.add_child(class_desc)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	btn_m = _btn("Erkek")
	btn_f = _btn("Kız")
	for b in [btn_m, btn_f]:
		b.custom_minimum_size = Vector2(0, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(b)
	btn_m.pressed.connect(_select_gender.bind("erkek"))
	btn_f.pressed.connect(_select_gender.bind("kiz"))
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Kahramanının adı"
	name_edit.max_length = 14
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.custom_minimum_size = Vector2(0, 54)
	name_edit.add_theme_font_size_override("font_size", 24)
	name_edit.add_theme_stylebox_override("normal", _style(Color("#1c2333")))
	name_edit.add_theme_stylebox_override("focus", _style(Color("#263049")))
	vb.add_child(name_edit)
	var start := _btn("Maceraya başla", Color("#4cc26b"))
	start.pressed.connect(_ask_new)
	vb.add_child(start)
	btn_cont = _btn("Devam et", Color("#3a8ee6"))
	btn_cont.pressed.connect(_continue)
	vb.add_child(btn_cont)
	# önceki oturumda donma olduysa kaydı göster (ekran görüntüsü alınıp gönderilebilir)
	var rep := KaraKutu.last_report()
	if rep != "":
		var rp := PanelContainer.new()
		var rsb := _style(Color(0.25, 0.05, 0.05, 0.85))
		rsb.set_content_margin_all(14)
		rp.add_theme_stylebox_override("panel", rsb)
		rp.position = Vector2(24, 300)
		rp.custom_minimum_size = Vector2(560, 0)
		menu.add_child(rp)
		var rl := _lbl("⚠ Son donma kaydı (ekran görüntüsü alıp gönder):\n" + rep.strip_edges(), 15, Color("#ffd0d0"))
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rp.add_child(rl)
		DirAccess.rename_absolute(KaraKutu.PATH, "user://donma_eski.txt")
	acc_btn = _btn("☁ Online kayıt", Color("#2f6f8f"))
	acc_btn.add_theme_font_size_override("font_size", 20)
	acc_btn.custom_minimum_size = Vector2(0, 48)
	acc_btn.pressed.connect(open_account)
	vb.add_child(acc_btn)
	_refresh_continue()


func _build_death(ui: CanvasLayer) -> void:
	death_ui = Control.new()
	death_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(death_ui)
	var dim := ColorRect.new()
	dim.color = Color(0.25, 0.02, 0.02, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_ui.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	death_ui.add_child(cc)
	var panel := PanelContainer.new()
	var sb := _style(Color(0.07, 0.09, 0.14, 0.92))
	sb.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(420, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)
	vb.add_child(_lbl("Bayıldın!", 48, Color("#ff6b6b")))
	vb.add_child(_lbl("Güvenli yerde uyanacaksın ama EXP'nin biraz azalacak.", 20))
	var b := _btn("Uyan")
	b.pressed.connect(_revive)
	vb.add_child(b)
	death_ui.hide()


func _build_confirm(ui: CanvasLayer) -> void:
	confirm_ui = Control.new()
	confirm_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(confirm_ui)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.0, 0.12, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm_ui.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	confirm_ui.add_child(cc)
	var panel := PanelContainer.new()
	var sb := _style(Color(0.08, 0.07, 0.15, 0.95))
	sb.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(520, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)
	vb.add_child(_lbl("Geçit Kapısı", 40, Color("#c9a6ff")))
	confirm_lbl = _lbl("", 21)
	vb.add_child(confirm_lbl)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var yes := _btn("Gir", Color("#8a5cf0"))
	var no := _btn("Vazgeç", Color("#3a4152"))
	for b in [yes, no]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(b)
	yes.pressed.connect(_confirm_gate.bind(true))
	no.pressed.connect(_confirm_gate.bind(false))
	confirm_ui.hide()


func _select_class(c: String) -> void:
	if not Classes.DATA.has(c):
		c = "savasci"
	var changed := c != sel_class or preview.is_empty()
	sel_class = c
	for k in class_btns:
		_paint_btn(class_btns[k], Classes.DATA[k]["col"] if k == c else Color("#3a4152"))
	var d: Dictionary = Classes.DATA[c]
	class_desc.text = str(d["desc"])
	if changed:
		_make_previews()
		_select_gender(sel_gender)


func _select_gender(g: String) -> void:
	sel_gender = g
	_paint_btn(btn_m, GOLD if g == "erkek" else Color("#3a4152"))
	_paint_btn(btn_f, GOLD if g == "kiz" else Color("#3a4152"))
	if preview.has(g):
		preview[g].hop = 0.5
	# seçilen öne çıkar, diğeri geri çekilir
	for k in preview:
		var sel: bool = k == g
		var side := -1.0 if k == "erkek" else 1.0
		var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(preview[k], "position", Vector3(side * (1.0 if sel else 1.5), 0, 2.5 if sel else 1.4), 0.35)
		tw.parallel().tween_property(preview[k], "scale", Vector3.ONE * (1.0 if sel else 0.88), 0.35)


var new_confirm: Control

## Kayıtlı karakter varsa yeni karakterden önce sor: tek kayıt yeri var, eskisi silinir.
func _ask_new() -> void:
	if str(saved.get("name", "")) == "":
		_start_new()
		return
	if new_confirm != null:
		new_confirm.queue_free()
	new_confirm = ColorRect.new()
	(new_confirm as ColorRect).color = Color(0, 0, 0, 0.6)
	new_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(new_confirm)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	new_confirm.add_child(cc)
	var panel := PanelContainer.new()
	var sb := _style(Color(0.09, 0.1, 0.15, 0.98))
	sb.set_corner_radius_all(20)
	sb.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)
	vb.add_child(_lbl("Yeni karakter?", 30, Color("#ffd23f")))
	var t := _lbl("Kayıtlı karakterin silinecek:\n%s (%s, Sv. %d)\n\nEski karakterle oynamak için \"Devam et\"e bas." % [saved["name"],
		Classes.get_data(str(saved.get("cls", "savasci")))["name"], int(saved.get("level", 1))], 22, Color.WHITE)
	vb.add_child(t)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var yes := _btn("Evet, yeni başla", Color("#c0392b"))
	yes.custom_minimum_size = Vector2(250, 58)
	yes.pressed.connect(func():
		new_confirm.queue_free()
		new_confirm = null
		_start_new())
	hb.add_child(yes)
	var no := _btn("Vazgeç", Color("#3a8ee6"))
	no.custom_minimum_size = Vector2(250, 58)
	no.pressed.connect(func():
		new_confirm.queue_free()
		new_confirm = null)
	hb.add_child(no)


func _start_new() -> void:
	var nm := name_edit.text.strip_edges()
	if nm == "":
		nm = "Kahraman"
	Items.weapon_cls = sel_class
	island.load_state({})
	qs = {"story": 0, "active": false, "prog": 0, "rep": {}, "rep_prog": 0, "wing": 0, "wactive": false, "wstep": 0, "wprog": 0}
	_begin(sel_gender, nm, 1, 0, [], {"silah": Items.make("silah", 1, 0)}, "cayir", {})


func _continue() -> void:
	# kayıttaki sınıfla menüdeki karakterleri yeniden kur
	sel_class = str(saved.get("cls", "savasci"))
	_make_previews()
	island.load_state(saved.get("island", {}))
	_begin(str(saved.get("gender", "erkek")), str(saved["name"]), int(saved["level"]), int(saved["xp"]),
		saved.get("bag", []), saved.get("gear", {}), str(saved.get("zone", "cayir")), saved.get("points", {}))
	hero.gold = int(saved.get("gold", 0))
	if str(saved.get("path", "")) != "":
		set_path(str(saved.get("path", "")))
	hero.skill_pts = saved.get("skills", {}).duplicate()
	hero.potions = saved.get("potions", hero.potions).duplicate()
	var sq: Dictionary = saved.get("quests", {})
	for k in sq:
		qs[k] = sq[k]
	hero.set_wing(int(qs["wing"]))
	hero.pets = saved.get("pets", {}).duplicate(true)
	hero.pet = str(saved.get("pet", ""))
	spawn_pet()
	_update_npc_marks()
	_save()


func _begin(g: String, nm: String, lv: int, x: int, bag: Array, gear: Dictionary, z: String, pts: Dictionary) -> void:
	if not ZONES.has(z):
		z = "cayir"
	if ZONES[z].get("dungeon", false):
		z = str(ZONES[z]["parent"])
	if z != zone:
		_load_zone(z)
	for k in preview:
		if k != g:
			preview[k].queue_free()
	hero = preview[g]
	preview.clear()
	hero.hero_name = nm
	hero.level = lv
	hero.xp = x
	hero.points = pts.duplicate()
	Items.weapon_cls = hero.real_wcls()
	for i in 3:
		skill_cd[i] = 0.0
	hero.bag = bag
	hero.gear = gear
	hero.apply_gear()
	hero.hp = hero.max_hp()
	hero.mana = hero.max_mana()
	hero.position = zone_spawn()
	hero.facing = 0.0 if zone == "cayir" else PI
	hero.footsteps = true
	_update_hero_light()
	menu.hide()
	name_edit.release_focus()
	DisplayServer.virtual_keyboard_hide()
	apply_settings()
	cam.position = hero.position + CAM_OFF
	cam.rotation = Vector3(-atan2(CAM_OFF.y, CAM_OFF.z), 0, 0)
	playing = true
	bag_btn.show()
	update_bag_btn()
	overlay.show_region(ZONES[zone]["name"], ZONES[zone]["sub"])
	_update_npc_marks()
	update_gm()
	_save()


# ---------------- Kayıt ----------------
## Kaydı güvenli yazar: önce geçici dosyaya, sonra eskisini yedekleyip yerine koyar.
## Oyun yazma sırasında kapanırsa (donma, pil) kayıt bozulmaz; en kötü yedek kalır.
func _write_save(cf: ConfigFile) -> void:
	var tmp := SAVE_PATH + ".tmp"
	if cf.save(tmp) != OK:
		return
	var chk := ConfigFile.new()
	if chk.load(tmp) != OK:
		return
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH + ".bak")
		DirAccess.rename_absolute(SAVE_PATH, SAVE_PATH + ".bak")
	DirAccess.rename_absolute(tmp, SAVE_PATH)


## Kayıt dosyasını açar; bozuksa ya da yoksa yedeğe bakar.
func _open_save(cf: ConfigFile) -> bool:
	for p in [SAVE_PATH, SAVE_PATH + ".tmp", SAVE_PATH + ".bak"]:
		if FileAccess.file_exists(p) and cf.load(p) == OK and str(cf.get_value("k", "name", "")) != "":
			return true
	return false


func _load() -> void:
	var cf := ConfigFile.new()
	if _open_save(cf):
		saved = {
			"name": cf.get_value("k", "name", ""),
			"gender": cf.get_value("k", "gender", "erkek"),
			"level": cf.get_value("k", "level", 1),
			"xp": cf.get_value("k", "xp", 0),
			"bag": cf.get_value("k", "bag", []),
			"gear": cf.get_value("k", "gear", {}),
			"zone": cf.get_value("k", "zone", "cayir"),
			"cls": cf.get_value("k", "cls", "savasci"),  # eski kayıtlar Savaşçı olur
			"points": cf.get_value("k", "points", {}),
			"path": cf.get_value("k", "path", ""),
			"skills": cf.get_value("k", "skills", {}),
			"gold": cf.get_value("k", "gold", 0),
			"quests": cf.get_value("k", "quests", {}),
			"pets": cf.get_value("k", "pets", {}),
			"pet": cf.get_value("k", "pet", ""),
			"potions": cf.get_value("k", "potions", {"can": 2, "mana": 1, "parsomen": 0}),
			"island": cf.get_value("k", "island", {}),
		}


func _save(force := false) -> void:
	if hero == null or not playing:
		return
	var cf := ConfigFile.new()
	cf.set_value("k", "name", hero.hero_name)
	cf.set_value("k", "gender", hero.gender)
	cf.set_value("k", "level", hero.level)
	cf.set_value("k", "xp", hero.xp)
	cf.set_value("k", "bag", hero.bag)
	cf.set_value("k", "gear", hero.gear)
	cf.set_value("k", "zone", zone)
	# GM görünümündeyken sınıf geçici olarak savaşçıdır; asıl sınıf kaydedilir
	cf.set_value("k", "cls", hero.gm_prev_cls if hero.gm and hero.gm_prev_cls != "" else hero.cls)
	cf.set_value("k", "points", hero.points)
	cf.set_value("k", "path", hero.path)
	cf.set_value("k", "skills", hero.skill_pts)
	cf.set_value("k", "gold", hero.gold)
	cf.set_value("k", "quests", qs)
	cf.set_value("k", "pets", hero.pets)
	cf.set_value("k", "pet", hero.pet)
	cf.set_value("k", "potions", hero.potions)
	cf.set_value("k", "island", island.st)
	cf.set_value("k", "saved_at", Time.get_unix_time_from_system())
	_write_save(cf)
	Online.push(cf.encode_to_text(), force)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save(true)


# ---------------- Online kayıt ----------------
var account_ui: AccountUI
var _account_from_settings := false

## Telefondaki kayıt dosyasının metni (yoksa "").
func local_save_text() -> String:
	var cf := ConfigFile.new()
	if not _open_save(cf):
		return ""
	return cf.encode_to_text()


## Bir kaydın kısa özeti: ad, sınıf, seviye, zaman.
func save_summary(text: String) -> Dictionary:
	var cf := ConfigFile.new()
	if cf.parse(text) != OK:
		return {"name": "?", "cls": "", "level": 0, "at": 0.0, "text": "okunamadı"}
	var nm := str(cf.get_value("k", "name", "?"))
	var cls := str(cf.get_value("k", "cls", "savasci"))
	var lv := int(cf.get_value("k", "level", 1))
	var at := float(cf.get_value("k", "saved_at", 0.0))
	var t := "%s (%s, Sv. %d)" % [nm, Classes.get_data(cls)["name"], lv]
	if at > 0.0:
		var d := Time.get_datetime_dict_from_unix_time(int(at + Time.get_time_zone_from_system()["bias"] * 60))
		t += "  ·  %02d.%02d %02d:%02d" % [d["day"], d["month"], d["hour"], d["minute"]]
	return {"name": nm, "cls": cls, "level": lv, "at": at, "text": t}


## Telefondaki kaydı buluta gönderir (oyundaysa önce güncel hali kaydeder).
func push_save(force := false) -> void:
	if playing:
		_save(force)
	else:
		var t := local_save_text()
		if t != "":
			Online.push(t, force)


## Buluttan gelen kaydı telefona yazar ve yükler.
func apply_cloud_save(text: String) -> void:
	var cf := ConfigFile.new()
	if cf.parse(text) != OK:
		return
	_write_save(cf)
	if playing:
		# oyun sürerken: oyunu baştan aç, menüden "Devam et" ile buluttaki karakterle devam edilir
		playing = false
		get_tree().reload_current_scene()
		return
	_load()
	_refresh_continue()


func _refresh_continue() -> void:
	if str(saved.get("name", "")) != "":
		btn_cont.text = "Devam et: %s (%s, Sv. %d)" % [saved["name"], Classes.get_data(str(saved["cls"]))["name"], int(saved["level"])]
		btn_cont.show()
	else:
		btn_cont.hide()
	if acc_btn != null:
		acc_btn.text = "☁ Online kayıt: " + (Online.username if Online.logged_in() else "giriş yapılmadı")


func open_account(from_settings := false) -> void:
	_account_from_settings = from_settings
	if from_settings:
		sound_ui.hide()
	elif playing:
		ui_open = true
		_freeze_input()
	account_ui.open()


func close_account() -> void:
	account_ui.hide()
	_refresh_continue()
	if _account_from_settings:
		sound_ui.refresh()
		sound_ui.show()
	elif playing:
		ui_open = false



# ---------------- Kanat görevleri (Kanat Ustası) ----------------
## Şu an yapılan kanat görevi adımı (yoksa boş).
func wing_step() -> Dictionary:
	if not qs["wactive"]:
		return {}
	var q: Dictionary = Wings.QUESTS[int(qs["wing"]) + 1]
	return q["steps"][int(qs["wstep"])]


func wing_mark() -> String:
	var nx := int(qs["wing"]) + 1
	if nx >= Wings.QUESTS.size():
		return ""
	if qs["wactive"]:
		var ws := wing_step()
		return "?!" if ws["type"] == "pay" and hero != null and hero.gold >= int(ws["count"]) else "?"
	return "!" if hero != null and hero.level >= int(Wings.QUESTS[nx]["lvl"]) else ""


func _show_wing_talk() -> void:
	var nx := int(qs["wing"]) + 1
	var t := ""
	var btns: Array = []
	if int(qs["wing"]) > 0:
		t += "[color=#e0b3ff]Kanadın: [b]%s[/b][/color]\n\n" % Wings.STAGES[int(qs["wing"])]["name"]
	if nx >= Wings.QUESTS.size():
		t += "Sende artık Efsanevi Kanat var. Yapabileceğim en güzel kanat bu, gerçek bir efsanesin!"
	else:
		var q: Dictionary = Wings.QUESTS[nx]
		var stg: Dictionary = Wings.STAGES[nx]
		var rew := "[color=#ffd23f]Ödül: %s  (yürüme hızı +%%%d, atılma +%%%d)[/color]" % [stg["name"], stg["spd"], stg["dash"]]
		if qs["wactive"]:
			t += "[b]%s[/b]\n" % stg["name"]
			var steps: Array = q["steps"]
			for i in steps.size():
				var stp: Dictionary = steps[i]
				if i < int(qs["wstep"]):
					t += "[color=#7dff9a]✓ %s[/color]\n" % stp["goal"]
				elif i == int(qs["wstep"]):
					t += "[color=#ffffff]▶ %s[/color]\n" % Wings.step_text(stp, int(qs["wprog"]))
				else:
					t += "[color=#7a808c]•  %s[/color]\n" % stp["goal"]
			t += "\n" + rew
			var ws := wing_step()
			if ws["type"] == "pay":
				if hero.gold >= int(ws["count"]):
					btns.append(["%d altın öde" % int(ws["count"]), GOLD, _wing_pay])
				else:
					t += "\n[color=#ff6a5a]Altının yetmiyor: %d / %d[/color]" % [hero.gold, int(ws["count"])]
			btns.append(["Görevi bırak", Color("#8a3a3a"), _wing_drop])
		elif hero.level >= int(q["lvl"]):
			t += "[b]%s[/b]\n%s\n\n" % [stg["name"], q["text"]]
			for stp in q["steps"]:
				t += "•  %s%s\n" % [stp["goal"], "" if stp["type"] == "pay" else " (%d)" % int(stp["count"])]
			t += "\n" + rew
			btns.append(["Görevi kabul et", Color("#4cc26b"), _wing_accept])
		else:
			t += "Ben Kanat Ustasıyım. Kanatlarım seni rüzgar gibi hızlandırır, ama onları sadece gerçek kahramanlar hak eder.\n\n"
			t += "[b]%s[/b]\n[color=#ff9a2e]Gerekli seviye: %d[/color]\n\n%s" % [stg["name"], int(q["lvl"]), rew]
	btns.append(["Kapat", Color("#3a4152"), close_talk])
	quest_ui.set_content(Quests.NPC_NAMES["usta"], t, btns)
	quest_ui.show()


func _wing_accept() -> void:
	qs["wactive"] = true
	qs["wstep"] = 0
	qs["wprog"] = 0
	overlay.notify("Kanat görevi: %s" % Wings.STAGES[int(qs["wing"]) + 1]["name"], Color("#e0b3ff"))
	close_talk()
	_update_npc_marks()


func _wing_drop() -> void:
	qs["wactive"] = false
	qs["wstep"] = 0
	qs["wprog"] = 0
	_update_npc_marks()
	_show_wing_talk()


func _wing_pay() -> void:
	var ws := wing_step()
	if ws.is_empty() or ws["type"] != "pay" or hero.gold < int(ws["count"]):
		return
	hero.gold -= int(ws["count"])
	Ses.play("buy")
	_wing_advance()
	if qs["wactive"]:
		_show_wing_talk()


## Bir sonraki adıma geçer; son adımsa kanadı verir.
func _wing_advance() -> void:
	var q: Dictionary = Wings.QUESTS[int(qs["wing"]) + 1]
	qs["wstep"] = int(qs["wstep"]) + 1
	qs["wprog"] = 0
	if int(qs["wstep"]) >= q["steps"].size():
		qs["wing"] = int(qs["wing"]) + 1
		qs["wactive"] = false
		qs["wstep"] = 0
		var stg: Dictionary = Wings.STAGES[int(qs["wing"])]
		hero.set_wing(int(qs["wing"]))
		Ses.play("wing", 0.0, 0.0)
		overlay.banner("YENİ KANAT!", "%s  ·  yürüme hızı +%%%d, atılma +%%%d" % [stg["name"], stg["spd"], stg["dash"]], Color("#e0b3ff"))
		_burst(hero.position + Vector3(0, 1.4, 0), stg["col"], 60)
		shake = 0.3
		if quest_ui.visible:
			_show_wing_talk()
	else:
		overlay.notify("Sıradaki: " + Wings.step_text(wing_step(), 0), Color("#e0b3ff"))
	_update_npc_marks()
	_save()


func _wing_event(m: Monster) -> void:
	var ws := wing_step()
	if ws.is_empty():
		return
	var ok := false
	match str(ws["type"]):
		"kill":
			if ws["target"] == "any":
				ok = m.level >= hero.level - 6
			elif ws["target"] == "elite":
				ok = m.elite
			else:
				ok = ws["target"] == m.kind
		"boss":
			ok = m.is_boss and ws["target"] == m.kind
		"collect":
			if ws["target"] == m.kind and randf() < float(ws.get("chance", 0.3)):
				ok = true
				overlay.pop_text(m.position + Vector3(0, m.top_h() + 2.1, 0), "+1 %s" % ws["item"], Color("#e0b3ff"), false)
	if not ok:
		return
	qs["wprog"] = int(qs["wprog"]) + 1
	if int(qs["wprog"]) >= int(ws["count"]):
		_wing_advance()
	elif ws["type"] != "kill" or ws["target"] != "any" or int(qs["wprog"]) % 10 == 0:
		overlay.notify(Wings.step_text(ws, int(qs["wprog"])), Color("#e0b3ff"))


# ---------------- Game Master ----------------
var gm_btn: Button
var gm_ui: GMUI
var cmd_btn: Button
var console: GMConsole

var gm_look := true   # GM görünümü (dev savaşçı); kapalıyken kendi karakterinle oynarsın

## "gamemaster1" hesabıyla giriş yapıldıysa ve GM görünümü açıksa karakter GM olur.
## GM paneli ve komutlar görünüm kapalıyken de hesapta kalır.
func update_gm() -> void:
	if hero == null or not playing:
		return
	var on := Online.is_gm() and gm_look
	if on != hero.gm:
		hero.set_gm(on)
		hero.hp = minf(hero.hp, hero.max_hp())
		hero.mana = minf(hero.mana, hero.max_mana())
		if on:
			overlay.notify("Game Master olarak giriş yaptın!", Color("#c98bff"))
			_burst(hero.position + Vector3(0, 1, 0), Color("#c98bff"), 50)
	if not Online.is_gm() and gm_ui.visible:
		close_gm()
	if not Online.is_gm() and console.visible:
		close_console()


func set_gm_look(on: bool) -> void:
	kk.note("GM görünümü: %s" % on)
	gm_look = on
	var cf := ConfigFile.new()
	cf.set_value("gm", "look", on)
	cf.save("user://gm.cfg")
	update_gm()


func open_gm() -> void:
	kk.note("GM paneli")
	if hero == null or not Online.is_gm() or gm_ui.visible:
		return
	ui_open = true
	_freeze_input()
	gm_ui.refresh()
	gm_ui.info.text = ""
	gm_ui.show()


func close_gm() -> void:
	gm_ui.hide()
	ui_open = false
	_save()


## Uçarken engellerin üstünden geçer; sadece dünya sınırında kalır.
func _fly_clamp(p: Vector3) -> Vector3:
	var q := Vector2(p.x, p.z)
	if not walk.is_empty():
		q = _clamp_walk(q, 0.45)
	elif q.length() > WORLD_R:
		q = q.normalized() * WORLD_R
	return Vector3(q.x, p.y, q.y)


func gm_level(n: int) -> void:
	hero.level += n
	hero.xp = 0
	hero.hp = hero.max_hp()
	hero.mana = hero.max_mana()
	overlay.level_up(hero.level)
	Ses.play("levelup", 0.0, 0.0)
	_burst(hero.position + Vector3(0, 1, 0), Color("#c98bff"), 40)
	update_bag_btn()
	_update_npc_marks()
	_save()


func gm_refill() -> void:
	hero.hp = hero.max_hp()
	hero.mana = hero.max_mana()
	for k in POTION_KEYS:
		hero.potions[k] = maxi(int(hero.potions.get(k, 0)), 20)
	_save()


## Her bölme için seviyene uygun efsanevi eşya (çantada yer kaldıkça). Kaç tane verildi?
func gm_items(rarity := 4) -> int:
	var n := 0
	for slot in Items.SLOTS:
		if hero.bag.size() >= Hero.BAG_SIZE:
			break
		hero.bag.append(Items.make(slot, hero.level, rarity))
		n += 1
	update_bag_btn()
	_save()
	return n


func gm_pets() -> void:
	for k in Pet.LIST:
		hero.pets[k] = {"lvl": hero.level, "xp": 0}
	set_pet(hero.pet if hero.pet != "" else "ejderha")


## Seçilen canavarı kahramanın önüne çağırır.
func gm_summon(kind: String, i := 0) -> void:
	var lv := maxi(1, hero.level)
	if kind == "kral_sumuk":
		lv = 8
	elif kind == "kralice":
		lv = 18
	var fwd := Vector3(sin(hero.facing), 0, cos(hero.facing))
	var side := Vector3(fwd.z, 0, -fwd.x) * (float(i % 5) - 2.0) * 1.8 * float(mini(i, 1) if i < 5 else 1)
	var m := _add_dungeon_mob(kind, lv, hero.position + fwd * (4.0 + 2.5 * float(i / 5)) + side, false)
	m.rotation.y = hero.facing + PI
	if m.is_boss and (boss == null or not is_instance_valid(boss) or not boss.is_alive()):
		boss = m
	_burst(m.position + Vector3(0, 0.6, 0), Color("#c98bff"), 24)
	Ses.play("teleport", -4.0)


## Bölgedeki bütün canavarları ödülsüz yok eder. Kaç tane silindi?
func gm_clear() -> int:
	var n := 0
	for m in monsters:
		if not m.is_alive():
			continue
		m.hp = 0.0
		m.state = "dead"
		m.respawn = 1e9
		n += 1
	_ring(hero.position, 14.0, Color("#c98bff"), 0.8)
	Ses.play("teleport", -2.0)
	return n


func open_console() -> void:
	if hero == null or not Online.is_gm() or console.visible:
		return
	ui_open = true
	_freeze_input()
	console.open()


func close_console() -> void:
	console.hide()
	console.edit.release_focus()
	DisplayServer.virtual_keyboard_hide()
	ui_open = false


## Bulunduğun bölgede bir noktaya ışınlanır.
func gm_teleport_point(p: Vector3) -> void:
	_burst(hero.position + Vector3(0, 1, 0), Color("#c98bff"), 20)
	hero.position = _fly_clamp(p) if hero.fly else resolve(p, 0.45)
	cam.position = hero.position + CAM_OFF
	if pet_node != null:
		pet_node.position = hero.position + Vector3(-1.3, 0, 1.0)
	_burst(hero.position + Vector3(0, 1, 0), Color("#c98bff"), 30)
	Ses.play("teleport", -2.0)


# ---------------- Köydeki gölet ve iskele ----------------
## Gölet, iskele, kayık ve Kayıkçı (adaya götürür).
func _pond(c: Vector2) -> void:
	var water := MeshInstance3D.new()
	water.mesh = _disc(7.0)
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("#2f86c4")
	wm.roughness = 0.12
	wm.metallic = 0.2
	water.material_override = wm
	water.position = Vector3(c.x, 0.04, c.y)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(water)
	_add_obstacle(c, 6.6)
	keep_clear.append([c, 12.0])
	# iskele: kıyıdan göletin ortasına doğru
	var inward := -c.normalized()
	var to_c := -inward
	var start := c + inward * 7.5
	var dock := Node3D.new()
	dock.position = Vector3(start.x, 0, start.y)
	dock.rotation.y = atan2(to_c.x, to_c.y)
	world.add_child(dock)
	for i in 9:
		_inst(_box(Vector3(1.8, 0.1, 0.5)), Color("#9a6a3a") if i % 2 == 0 else Color("#8a5d33"), Vector3(0, 0.09, i * 0.6), dock)
	for i in [0, 4, 8]:
		for sx in [-0.8, 0.8]:
			_inst(_box(Vector3(0.14, 0.6, 0.14)), Color("#6b4423"), Vector3(sx, 0.15, i * 0.6), dock)
	# kayık
	var boat := Node3D.new()
	boat.position = Vector3(1.8, 0.05, 3.6)
	dock.add_child(boat)
	_inst(_box(Vector3(1.1, 0.3, 2.6)), Color("#7a4a26"), Vector3(0, 0.12, 0), boat)
	for sx in [-0.52, 0.52]:
		_inst(_box(Vector3(0.08, 0.32, 2.7)), Color("#8f5d33"), Vector3(sx, 0.32, 0), boat)
	var side := Vector2(to_c.y, -to_c.x)
	var kp := c + inward * 9.0 + side * 1.8
	dock_pos = c + inward * 10.5 + side * 0.6
	_npc("kayikci", Vector3(kp.x, 0, kp.y), atan2(-inward.x, -inward.y) + PI)
	var sgn := Label3D.new()
	sgn.text = "İskele · Adana git"
	sgn.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sgn.font_size = 44
	sgn.outline_size = 12
	sgn.pixel_size = 0.0075
	sgn.modulate = Color("#9fe0ff")
	sgn.position = Vector3(start.x, 1.6, start.y) + Vector3(to_c.x, 0, to_c.y) * 2.0
	world.add_child(sgn)
