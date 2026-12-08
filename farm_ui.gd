extends Control
class_name FarmUI
## Ada pencereleri (Ustabaşı, inşa, ekim, pazar) için genel pencere: başlık, yazı ve düğme ızgarası.

var game
var title_lbl: Label
var body: RichTextLabel
var grid: GridContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.03, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.07, 0.97)
	sb.border_color = Color("#8fcf5a")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(20)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(760, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)
	title_lbl = Label.new()
	title_lbl.add_theme_font_size_override("font_size", 30)
	title_lbl.add_theme_color_override("font_color", Color("#c8f08a"))
	vb.add_child(title_lbl)
	body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.custom_minimum_size = Vector2(716, 0)
	body.add_theme_font_size_override("normal_font_size", 21)
	body.add_theme_font_size_override("bold_font_size", 21)
	body.add_theme_constant_override("line_separation", 5)
	vb.add_child(body)
	grid = GridContainer.new()
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)


## buttons: [[yazı, renk, işlev], ...]; cols: bir satırdaki düğme sayısı
func set_content(title: String, text: String, buttons: Array, cols := 2) -> void:
	title_lbl.text = title
	body.text = text
	body.visible = text != ""
	for c in grid.get_children():
		c.queue_free()
	grid.columns = cols
	var w := (716.0 - 10.0 * (cols - 1)) / cols
	for b in buttons:
		var bt: Button = game._btn(b[0], b[1])
		bt.custom_minimum_size = Vector2(w, 56)
		bt.add_theme_font_size_override("font_size", 20 if cols < 3 else 18)
		bt.clip_text = true
		if b.size() > 3 and b[3] == false:
			bt.disabled = true
			bt.modulate = Color(1, 1, 1, 0.45)
		bt.pressed.connect(b[2])
		grid.add_child(bt)
