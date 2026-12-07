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
	if slot != "":
		Items.draw_icon(self, slot, r.get_center() - Vector2(0, 4 if item != null else 0), size.x * 0.27, icon_col)
	if item != null:
		var f := ThemeDB.fallback_font
		var t := "Sv.%d" % int(item["lvl"])
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(f, Vector2(size.x - w - 6, size.y - 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.85))
