extends Control
class_name MapUI
## Büyük harita ekranı: bütün bölgeyi, kapıları, yaratıkları ve seni gösterir.

var game
var font: Font


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font = ThemeDB.fallback_font
	var close: Button = game._btn("Kapat", Color("#3a4152"))
	close.anchor_left = 1.0
	close.anchor_right = 1.0
	close.offset_left = -190
	close.offset_right = -36
	close.offset_top = 22
	close.offset_bottom = 84
	close.pressed.connect(func(): game.close_map())
	add_child(close)


func _process(_dt: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.08, 0.92))
	if game == null or game.hero == null:
		return
	var z: Dictionary = game.ZONES[game.zone]
	var c := Vector2(size.x / 2.0, size.y / 2.0 + 20.0)
	var r := minf(size.x, size.y) / 2.0 - 70.0
	var scale: float = r / game.map_extent()
	MapDraw.draw(self, game, c, scale, game.map_center(), false)
	_text(Vector2(40, 60), z["name"], 36, Color.WHITE)
	_text(Vector2(40, 92), z["sub"], 20, Color(1, 1, 1, 0.7))
	# açıklama
	var items := [
		[Color("#ffd23f"), "Sen"],
		[Color("#f2f2f2"), "Yaratık"],
		[Color("#ff5a5a"), "Senden çok güçlü"],
		[Color("#ffd23f"), "Elit (büyük nokta)"],
		[MapDraw.GATE_COL, "Geçit kapısı"],
		[Color("#c2563f"), "Ev"],
		[Color("#ff9a2e"), "Boss"],
		[Color("#ffd23f"), "Tüccar (dükkân)"],
		[Color("#5b8cff"), "Görev veren (! = yeni görev)"],
	]
	var y := size.y - 40.0 - items.size() * 30.0
	for it in items:
		draw_circle(Vector2(52, y - 6), 7, it[0])
		_text(Vector2(68, y), it[1], 18, Color(1, 1, 1, 0.85))
		y += 30.0


func _text(pos: Vector2, t: String, fs: int, col: Color) -> void:
	draw_string_outline(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.7))
	draw_string(font, pos, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
