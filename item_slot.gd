extends Control
class_name ItemSlot
## Çantadaki ya da giyilen eşya bölmesindeki tek bir kutucuk.

signal tapped(slot: ItemSlot)

var item = null
var hint := ""        # boş giyim bölmesinde soluk gösterilecek simge
var slot_key := ""
var idx := -1
var is_equip := false


func _init(sz: float = 76.0) -> void:
	custom_minimum_size = Vector2(sz, sz)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	if ItemIcons.inst != null:
		ItemIcons.inst.updated.connect(_on_icons)


func _on_icons() -> void:
	if item != null:
		queue_redraw()


func set_item(it) -> void:
	item = it
	queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		tapped.emit(self)
		accept_event()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(10)
	var slot := hint
	var icon_col := Color(1, 1, 1, 0.16)
	if item != null:
		var col := Items.rarity_color(int(item["rarity"]))
		sb.bg_color = Color(col.r * 0.22, col.g * 0.22, col.b * 0.22 + 0.04, 1.0)
		sb.border_color = col
		sb.set_border_width_all(3)
		slot = item["slot"]
		icon_col = col
	else:
		sb.bg_color = Color(0.13, 0.15, 0.21)
		sb.border_color = Color(1, 1, 1, 0.08)
		sb.set_border_width_all(2)
	draw_style_box(sb, r)
	var tx: Texture2D = ItemIcons.tex(item) if item != null else null
	if tx != null:
		# eşyanın gerçek 3D görüntüsü (karakterin üstündekiyle aynı model ve renk)
		var hl := Color(icon_col.r, icon_col.g, icon_col.b, 0.22)
		draw_circle(r.get_center() - Vector2(0, 3), size.x * 0.34, hl)
		var pad := size.x * 0.08
		draw_texture_rect(tx, Rect2(Vector2(pad, pad - 3), size - Vector2(pad, pad) * 2.0), false)
	elif slot != "":
		Items.draw_icon(self, slot, r.get_center() - Vector2(0, 4 if item != null else 0), size.x * 0.27, icon_col)
	if item != null:
		var f := ThemeDB.fallback_font
		var t := "Sv.%d" % int(item["lvl"])
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(f, Vector2(size.x - w - 6, size.y - 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.85))
		var pl := int(item.get("plus", 0))
		if pl > 0:
			var pt := "+%d" % pl
			var pc := Color("#ffd23f") if pl < 7 else Color("#ff7ad9")
			draw_string(f, Vector2(6, 19), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0, 0, 0, 0.8))
			draw_string(f, Vector2(5, 18), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, pc)
