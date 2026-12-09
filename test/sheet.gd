extends Node
# Eşya simgesi tablosu: satırlar nadirlik, sütunlar yuva.
func _ready():
	var cls: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "savasci"
	Items.weapon_cls = cls
	var icons := ItemIcons.new()
	add_child(icons)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.07, 0.12)
	bg.size = Vector2(1280, 720)
	add_child(bg)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.position = Vector2(150, 20)
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	add_child(grid)
	for r in 5:
		for s in Items.SLOTS:
			var sl := ItemSlot.new(128.0)
			var it: Dictionary = Items.make(s, 20, r)
			sl.set_item(it)
			grid.add_child(sl)
	for i in 240:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://test/sheet_%s.png" % cls)
	get_tree().quit()
