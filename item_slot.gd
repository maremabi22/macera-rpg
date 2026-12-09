extends Control
class_name ItemSlot
## Çantadaki ya da giyilen eşya bölmesindeki tek bir kutucuk.

signal tapped(slot: ItemSlot)

var item = null
var hint := ""        # boş giyim bölmesinde soluk gösterilecek simge
var slot_key := ""
var idx := -1
var is_equip := false
static var hero_level := 999   # çantada giyilemeyen eşyaları kırmızı göstermek için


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


func _process(_dt: float) -> void:
	# destansı ve efsanevi eşyalar canlı: dönen ışınlar, parıltı, yıldızlar
	if item != null and int(item["rarity"]) >= 3 and is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var c := r.get_center()
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(12)
	var slot := hint
	var icon_col := Color(1, 1, 1, 0.16)
	var rar := -1
	var t := Time.get_ticks_msec() / 1000.0 + idx * 0.37
	if item != null:
		rar = int(item["rarity"])
		var col := Items.rarity_color(rar)
		sb.bg_color = Color(col.r * 0.16, col.g * 0.16, col.b * 0.16 + 0.05, 1.0)
		sb.border_color = col
		sb.set_border_width_all(3)
		if rar >= 3:   # dış parlama
			sb.shadow_color = Color(col.r, col.g, col.b, 0.35 + 0.15 * sin(t * 2.5))
			sb.shadow_size = 6
		slot = item["slot"]
		icon_col = col
	else:
		sb.bg_color = Color(0.11, 0.13, 0.18)
		sb.border_color = Color(1, 1, 1, 0.08)
		sb.set_border_width_all(2)
	draw_style_box(sb, r)
	if item != null:
		var col := icon_col
		# alttan yükselen renk geçişi
		var a := Vector2(4, 4)
		var b := size - Vector2(4, 4)
		draw_polygon(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]),
			PackedColorArray([Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.0),
				Color(col.r, col.g, col.b, 0.38), Color(col.r, col.g, col.b, 0.38)]))
		# dönen ışınlar (nadir ve üstü)
		if rar >= 2:
			var n := 8 if rar >= 3 else 6
			var rr := size.x * (0.62 if rar >= 3 else 0.5)
			var rot := t * (0.5 if rar >= 3 else 0.0)
			for k in n:
				var an := rot + TAU * k / n
				var w := 0.13
				var p1 := c + Vector2(cos(an - w), sin(an - w)) * rr
				var p2 := c + Vector2(cos(an + w), sin(an + w)) * rr
				var ca := Color(col.r, col.g, col.b, 0.22 if rar >= 3 else 0.12)
				draw_polygon(PackedVector2Array([c, p1, p2]), PackedColorArray([ca, Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.0)]))
		# yumuşak ışık halesi
		var halo := size.x * 0.36
		for k in 5:
			var f := 1.0 - k / 5.0
			draw_circle(c - Vector2(0, 3), halo * (0.45 + 0.55 * f), Color(col.r, col.g, col.b, 0.07 + (0.05 if rar >= 3 else 0.0)))
	var tx: Texture2D = ItemIcons.tex(item) if item != null else null
	if tx != null:
		var pad := size.x * 0.07
		var bob := sin(t * 2.0) * 1.5 if rar >= 3 else 0.0
		draw_texture_rect(tx, Rect2(Vector2(pad, pad - 4 + bob), size - Vector2(pad, pad) * 2.0), false)
	elif slot != "":
		Items.draw_icon(self, slot, c - Vector2(0, 4 if item != null else 0), size.x * 0.27, icon_col)
	if item != null:
		var col := icon_col
		var light := col.lerp(Color.WHITE, 0.55)
		# üst kenarda ince ışık çizgisi
		draw_line(Vector2(10, 4), Vector2(size.x - 10, 4), Color(1, 1, 1, 0.22), 1.5)
		# köşe süsleri (sağlam ve üstü)
		if rar >= 1:
			var L := 10.0 + rar * 2.0
			for cr in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
				var o := Vector2(5 + cr.x * (size.x - 10), 5 + cr.y * (size.y - 10))
				var dx := -1.0 if cr.x > 0.5 else 1.0
				var dy := -1.0 if cr.y > 0.5 else 1.0
				draw_line(o, o + Vector2(L * dx, 0), light, 2.0)
				draw_line(o, o + Vector2(0, L * dy), light, 2.0)
				if rar >= 4:   # efsanevi: köşelerde altın taş
					var g := o + Vector2(3 * dx, 3 * dy)
					draw_colored_polygon(PackedVector2Array([g + Vector2(0, -4), g + Vector2(4, 0), g + Vector2(0, 4), g + Vector2(-4, 0)]), Color("#ffe27a"))
		# çapraz parıltı süpürmesi (destansı ve üstü)
		if rar >= 3:
			var ph := fmod(t * 0.45, 1.6) - 0.3
			var x0 := ph * (size.x + size.y) - size.y
			var pts := PackedVector2Array()
			var band := 14.0
			for v in [Vector2(x0, size.y), Vector2(x0 + band, size.y), Vector2(x0 + band + size.y, 0), Vector2(x0 + size.y, 0)]:
				pts.append(Vector2(clampf(v.x, 4, size.x - 4), clampf(v.y, 4, size.y - 4)))
			draw_colored_polygon(pts, Color(1, 1, 1, 0.13))
		# efsanevi: yanıp sönen yıldızlar
		if rar >= 4:
			for k in 4:
				var sp := Vector2(fmod(17.0 + k * 23.0, size.x - 16) + 8, fmod(11.0 + k * 31.0, size.y - 24) + 8)
				var tw := maxf(0.0, sin(t * 3.0 + k * 1.7))
				_star(sp, 2.0 + 4.0 * tw, Color(1, 0.95, 0.7, tw))
		var f := ThemeDB.fallback_font
		var lt := "Sv.%d" % int(item["lvl"])
		var w := f.get_string_size(lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var pill := StyleBoxFlat.new()
		pill.bg_color = Color(0, 0, 0, 0.55)
		pill.set_corner_radius_all(7)
		draw_style_box(pill, Rect2(Vector2(size.x - w - 11, size.y - 21), Vector2(w + 8, 16)))
		var too_high := not is_equip and int(item["lvl"]) > hero_level
		if too_high:
			pill.bg_color = Color(0.55, 0.05, 0.05, 0.85)
			draw_style_box(pill, Rect2(Vector2(size.x - w - 11, size.y - 21), Vector2(w + 8, 16)))
			var ov := StyleBoxFlat.new()
			ov.bg_color = Color(0.6, 0, 0, 0.22)
			ov.border_color = Color(1, 0.25, 0.25, 0.9)
			ov.set_border_width_all(2)
			ov.set_corner_radius_all(12)
			draw_style_box(ov, Rect2(Vector2.ZERO, size))
		draw_string(f, Vector2(size.x - w - 7, size.y - 8), lt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#ffb0b0") if too_high else light)
		var pl := int(item.get("plus", 0))
		if pl > 0:
			var pt := "+%d" % pl
			var pc := Color("#ffd23f") if pl < 7 else Color("#ff7ad9")
			var pw := f.get_string_size(pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
			var pb := StyleBoxFlat.new()
			pb.bg_color = Color(0, 0, 0, 0.6)
			pb.border_color = pc
			pb.set_border_width_all(1)
			pb.set_corner_radius_all(8)
			draw_style_box(pb, Rect2(Vector2(4, 4), Vector2(pw + 8, 20)))
			draw_string(f, Vector2(8, 19), pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, pc)


func _star(p: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.25, -r * 0.25), p + Vector2(r, 0), p + Vector2(r * 0.25, r * 0.25),
		p + Vector2(0, r), p + Vector2(-r * 0.25, r * 0.25), p + Vector2(-r, 0), p + Vector2(-r * 0.25, -r * 0.25)]), col)
