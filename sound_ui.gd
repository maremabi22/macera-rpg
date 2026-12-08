extends Control
class_name SoundUI
## Ses ayarları penceresi: müzik ve efekt sesi ayrı ayrı.

var game
var vals := {}   # "muzik"/"efekt" → yüzde yazısı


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
	sb.bg_color = Color(0.09, 0.1, 0.14, 0.97)
	sb.border_color = Color("#5b8cff")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(20)
	sb.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(560, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)
	vb.add_child(game._lbl("Ses Ayarları", 32, Color("#ffd23f")))
	_row(vb, "muzik", "Müzik")
	_row(vb, "efekt", "Efektler")
	var close: Button = game._btn("Kapat", Color("#3a4152"))
	close.pressed.connect(game.close_sound)
	vb.add_child(close)
	refresh()


## Bir satır: ad, [−], yüzde, [+], [Kapalı/Açık]
func _row(vb: VBoxContainer, key: String, title: String) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var l: Label = game._lbl(title, 26)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(150, 0)
	hb.add_child(l)
	var minus: Button = game._btn("−", Color("#3a4152"))
	minus.custom_minimum_size = Vector2(72, 62)
	minus.pressed.connect(_change.bind(key, -0.1))
	hb.add_child(minus)
	var v: Label = game._lbl("", 26)
	v.custom_minimum_size = Vector2(110, 0)
	hb.add_child(v)
	vals[key] = v
	var plus: Button = game._btn("+", Color("#3a8ee6"))
	plus.custom_minimum_size = Vector2(72, 62)
	plus.pressed.connect(_change.bind(key, 0.1))
	hb.add_child(plus)
	var mute: Button = game._btn("Sessiz", Color("#8a3a3a"))
	mute.custom_minimum_size = Vector2(110, 62)
	mute.pressed.connect(_toggle.bind(key))
	hb.add_child(mute)
	vals[key + "_btn"] = mute


func vol_of(key: String) -> float:
	return Ses.music_vol if key == "muzik" else Ses.sfx_vol

func _set_v(key: String, v: float) -> void:
	v = snappedf(clampf(v, 0.0, 1.0), 0.1)
	if key == "muzik":
		Ses.set_music_vol(v)
	else:
		Ses.set_sfx_vol(v)
		Ses.play("coin", -4.0)
	refresh()

func _change(key: String, d: float) -> void:
	_set_v(key, vol_of(key) + d)

func _toggle(key: String) -> void:
	_set_v(key, 0.0 if vol_of(key) > 0.0 else 0.7)


func refresh() -> void:
	for key in ["muzik", "efekt"]:
		var v := vol_of(key)
		var l: Label = vals[key]
		l.text = "Kapalı" if v <= 0.001 else "%%%d" % roundi(v * 100.0)
		var b: Button = vals[key + "_btn"]
		b.text = "Aç" if v <= 0.001 else "Sessiz"
		game._paint_btn(b, Color("#4cc26b") if v <= 0.001 else Color("#8a3a3a"))
