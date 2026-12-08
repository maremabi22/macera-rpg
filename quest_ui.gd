extends Control
class_name QuestUI
## Görev veren kişiyle konuşma penceresi.

var game
var title_lbl: Label
var body: RichTextLabel
var btn_row: HBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.1, 0.08, 0.97)
	sb.border_color = Color("#c9a24a")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(20)
	sb.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(700, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)
	title_lbl = Label.new()
	title_lbl.add_theme_font_size_override("font_size", 32)
	title_lbl.add_theme_color_override("font_color", Color("#ffd23f"))
	vb.add_child(title_lbl)
	body = RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.custom_minimum_size = Vector2(640, 0)
	body.add_theme_font_size_override("normal_font_size", 21)
	body.add_theme_font_size_override("bold_font_size", 21)
	body.add_theme_constant_override("line_separation", 6)
	vb.add_child(body)
	btn_row = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)


## buttons: [[yazı, renk, çağrılacak fonksiyon], ...]
func set_content(title: String, text: String, buttons: Array) -> void:
	title_lbl.text = title
	body.text = text
	for c in btn_row.get_children():
		c.queue_free()
	for b in buttons:
		var bt: Button = game._btn(b[0], b[1])
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bt.pressed.connect(b[2])
		btn_row.add_child(bt)
