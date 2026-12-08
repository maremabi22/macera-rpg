extends Control
class_name SoundUI
## Ayarlar penceresi: müzik ve efekt sesi, kamera uzaklığı ve açısı, grafik kalitesi, ekran sarsıntısı.

var game
var vals := {}   # ayar adı → değeri gösteren yazı / düğme


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cc)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.1, 0.14, 0.95)
	sb.border_color = Color("#5b8cff")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(20)
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(640, 0)
	cc.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	vb.add_child(game._lbl("Ayarlar", 32, Color("#ffd23f")))
	vb.add_child(_head("Ses"))
	_vol_row(vb, "muzik", "Müzik")
	_vol_row(vb, "efekt", "Efektler")
	vb.add_child(_head("Kamera ve görüntü"))
	_choice_row(vb, "kamera", "Kamera uzaklığı")
	_choice_row(vb, "aci", "Kamera açısı")
	_choice_row(vb, "kalite", "Grafik")
	_choice_row(vb, "sarsinti", "Ekran sarsıntısı")
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	vb.add_child(hb)
	var acc: Button = game._btn("☁ Online kayıt", Color("#2f6f8f"))
	acc.custom_minimum_size = Vector2(0, 58)
	acc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acc.pressed.connect(game.open_account.bind(true))
	hb.add_child(acc)
	var close: Button = game._btn("Kapat", Color("#3a4152"))
	close.custom_minimum_size = Vector2(0, 58)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(game.close_sound)
	hb.add_child(close)
	refresh()


func _head(t: String) -> Label:
	var l: Label = game._lbl(t, 20, Color(0.7, 0.78, 1.0))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


func _title(hb: HBoxContainer, t: String) -> void:
	var l: Label = game._lbl(t, 23)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(210, 0)
	hb.add_child(l)


func _small_btn(t: String, col: Color, w: float) -> Button:
	var b: Button = game._btn(t, col)
	b.custom_minimum_size = Vector2(w, 54)
	return b


## Ses satırı: ad, [−], yüzde, [+], [Sessiz/Aç]
func _vol_row(vb: VBoxContainer, key: String, title: String) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	_title(hb, title)
	var minus := _small_btn("−", Color("#3a4152"), 64)
	minus.pressed.connect(_change.bind(key, -0.1))
	hb.add_child(minus)
	var v: Label = game._lbl("", 23)
	v.custom_minimum_size = Vector2(100, 0)
	hb.add_child(v)
	vals[key] = v
	var plus := _small_btn("+", Color("#3a8ee6"), 64)
	plus.pressed.connect(_change.bind(key, 0.1))
	hb.add_child(plus)
	var mute := _small_btn("Sessiz", Color("#8a3a3a"), 110)
	mute.pressed.connect(_toggle.bind(key))
	hb.add_child(mute)
	vals[key + "_btn"] = mute


## Seçenek satırı: ad, [◀], seçili değer, [▶]
func _choice_row(vb: VBoxContainer, key: String, title: String) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	vb.add_child(hb)
	_title(hb, title)
	var prev := _small_btn("◀", Color("#3a4152"), 64)
	prev.pressed.connect(_step.bind(key, -1))
	hb.add_child(prev)
	var v: Label = game._lbl("", 23, Color("#ffd23f"))
	v.custom_minimum_size = Vector2(184, 0)
	hb.add_child(v)
	vals[key] = v
	var nxt := _small_btn("▶", Color("#3a8ee6"), 64)
	nxt.pressed.connect(_step.bind(key, 1))
	hb.add_child(nxt)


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


func _step(key: String, d: int) -> void:
	match key:
		"kamera":
			Ses.cam_dist = clampi(Ses.cam_dist + d, 0, Ses.CAM_DISTS.size() - 1)
		"aci":
			Ses.cam_angle = clampi(Ses.cam_angle + d, 0, Ses.CAM_ANGLES.size() - 1)
		"kalite":
			Ses.quality = 1 - Ses.quality
		"sarsinti":
			Ses.shake_on = not Ses.shake_on
	game.apply_settings()
	refresh()


func refresh() -> void:
	for key in ["muzik", "efekt"]:
		var v := vol_of(key)
		var l: Label = vals[key]
		l.text = "Kapalı" if v <= 0.001 else "%%%d" % roundi(v * 100.0)
		var b: Button = vals[key + "_btn"]
		b.text = "Aç" if v <= 0.001 else "Sessiz"
		game._paint_btn(b, Color("#4cc26b") if v <= 0.001 else Color("#8a3a3a"))
	(vals["kamera"] as Label).text = Ses.CAM_DIST_NAMES[Ses.cam_dist]
	(vals["aci"] as Label).text = Ses.CAM_ANGLE_NAMES[Ses.cam_angle]
	(vals["kalite"] as Label).text = "Yüksek" if Ses.quality == 1 else "Düşük (hızlı)"
	(vals["sarsinti"] as Label).text = "Açık" if Ses.shake_on else "Kapalı"
