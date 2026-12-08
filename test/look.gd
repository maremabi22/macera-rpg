extends Node
# Görünüş testi: efsanevi eşyalarla oyun ve çanta ekranı.
var g
func _ready():
	var args := OS.get_cmdline_user_args()
	var cls: String = args[0] if args.size() > 0 else "savasci"
	var gen: String = args[1] if args.size() > 1 else "erkek"
	var r: int = int(args[2]) if args.size() > 2 else 4
	g = load("res://main.tscn").instantiate()
	add_child(g)
	await get_tree().create_timer(1.0).timeout
	g._select_class(cls)
	g._select_gender(gen)
	g.name_edit.text = "Ada"
	g._start_new()
	await get_tree().create_timer(0.5).timeout
	g.hero.level = 20
	for s in ["silah", "kask", "zirh", "eldiven", "ayakkabi", "kolye"]:
		g.hero.gear[s] = Items.make(s, 20, r)
	g.hero.apply_gear()
	g.hero.hp = g.hero.max_hp()
	g.hero.facing = 0.5
	await get_tree().create_timer(0.8).timeout
	_shot("look_%s_%s_%d" % [cls, gen, r])
	g.open_bag()
	await get_tree().create_timer(0.8).timeout
	_shot("lookbag_%s_%s_%d" % [cls, gen, r])
	get_tree().quit()
func _shot(n: String):
	get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/627132053287/scratchpad/%s.png" % n)
