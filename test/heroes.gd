extends Node3D
## Karakter görünüşlerini test eder: argüman "classes" ya da bir sınıf adı (nadirlik sırası)
var hs := []
func _ready():
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "classes"
	var cam := Camera3D.new(); add_child(cam)
	cam.position = Vector3(0, 6.5, 11); cam.look_at(Vector3(0, 1.0, 0)); cam.fov = 50
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.9, 0.6, 0); l.shadow_enabled = true; add_child(l)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#4d6b3c"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.55; env.environment = e; add_child(env)
	var i := 0
	if mode == "classes":
		for c in Classes.LIST:
			for g in ["erkek", "kiz"]:
				var h := Hero.new(); h.setup(g, "", c)
				add_child(h)
				h.position = Vector3(-7.0 + i * 2.0, 0, 0)
				h.facing = 0.3
				if g == "kiz":
					for s in ["silah", "kask", "zirh"]:
						h.gear[s] = {"slot": s, "rarity": 4 if c != "buyucu" else 3, "stats": {}}
					h.apply_gear()
				hs.append(h); i += 1
	else:
		for r in 5:
			var h := Hero.new(); h.setup("erkek" if r % 2 == 0 else "kiz", "", mode)
			add_child(h)
			h.position = Vector3(-6.0 + r * 3.0, 0, 0)
			h.facing = 0.4
			h.gear["silah"] = {"slot": "silah", "rarity": r, "stats": {}}
			if r >= 2: h.gear["zirh"] = {"slot": "zirh", "rarity": r, "stats": {}}
			if r >= 3: h.gear["kask"] = {"slot": "kask", "rarity": r, "stats": {}}
			h.apply_gear()
			hs.append(h)
	await get_tree().create_timer(1.0).timeout
	print("idle ", hs[0].ap.current_animation, " ", hs[0].ap.current_animation_position, " playing=", hs[0].ap.is_playing())
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/627132053287/scratchpad/h_%s.png" % mode)
	if mode == "classes":
		for h in hs: h.attack_t = h.swing_time
		for k in 4:
			await get_tree().process_frame
		print(hs[0].ap.current_animation, " ", hs[0].ap.current_animation_position, " ", hs[0].act, " ", hs[0].act_t)
		await get_tree().create_timer(0.1).timeout
		print(hs[0].ap.current_animation, " ", hs[0].ap.current_animation_position, " ", hs[0].act, " ", hs[0].act_t)
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/627132053287/scratchpad/h_attack.png")
	get_tree().quit()
