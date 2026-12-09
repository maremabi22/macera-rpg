extends Node
## Ses yöneticisi (her yerden "Ses.play(...)" diye çağrılır):
## bölgeye göre müzik, efektler, ortam sesleri ve ses ayarları.

const AYAR_PATH := "user://ayar.cfg"

## Bir efektin kaç çeşidi var (rastgele biri çalınır): swing → swing_1..3
const VARIANTS := {"swing": 3, "dagger": 3, "hit": 3, "mob_hurt": 2, "slime": 2, "coin": 3, "step": 4}

## Bölgelere göre müzik listesi (biri bitince sıradaki çalar)
const MUSIC := {
	"menu": ["menu"],
	"cayir": ["koy", "cayir"],
	"orman": ["orman"],
	"dag": ["orman"],
	"zindan": ["zindan"],
	"boss": ["boss"],
}

var music_vol := 0.7
var sfx_vol := 0.9
# oyun ayarları (Ayarlar penceresi)
const CAM_DISTS := [0.85, 1.0, 1.2, 1.4, 1.65]
const CAM_DIST_NAMES := ["Çok yakın", "Yakın", "Normal", "Uzak", "Çok uzak"]
const CAM_ANGLES := [36.0, 43.0, 52.0, 62.0]
const CAM_ANGLE_NAMES := ["Alçak", "Normal", "Yüksek", "Tepeden"]
var cam_dist := 2
var cam_angle := 1
var quality := 1        # 0: düşük, 1: yüksek
var shake_on := true

var history: Array = []   # son çalınan sesler (test için)
var _cache := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _last := {}          # aynı ses üst üste binmesin
var _mus: AudioStreamPlayer
var _mus_key := ""
var _mus_i := 0
var _amb: AudioStreamPlayer
var _amb_key := ""
var _bird_t := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus in ["Muzik", "Efekt"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Efekt"
		add_child(p)
		_pool.append(p)
	_mus = AudioStreamPlayer.new()
	_mus.bus = "Muzik"
	_mus.finished.connect(_music_next)
	add_child(_mus)
	_amb = AudioStreamPlayer.new()
	_amb.bus = "Efekt"
	_amb.finished.connect(func(): if _amb_key in ["orman", "dag", "zindan"]: _amb.play())
	add_child(_amb)
	_load_settings()


func _stream(path: String) -> AudioStream:
	if not _cache.has(path):
		_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _cache[path]


## Efekt çalar. vol: desibel (0 = normal), pitch: rastgele ton farkı.
func play(name: String, vol := 0.0, pitch := 0.07, min_gap := 0.05) -> void:
	if sfx_vol <= 0.001:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last.get(name, -10.0)) < min_gap:
		return
	_last[name] = now
	history.append(name)
	if history.size() > 60:
		history.pop_front()
	var file := name
	if VARIANTS.has(name):
		file = "%s_%d" % [name, randi_range(1, VARIANTS[name])]
	var s := _stream("res://sounds/%s.ogg" % file)
	if s == null:
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = s
	p.volume_db = vol
	p.pitch_scale = randf_range(1.0 - pitch, 1.0 + pitch)
	p.play()


## Bölge müziği: "menu", "cayir", "orman", "zindan", "boss"
func music(key: String) -> void:
	if key == _mus_key:
		return
	_mus_key = key
	_mus_i = 0
	var tw := create_tween()
	if _mus.playing:
		tw.tween_property(_mus, "volume_db", -30.0, 0.6)
	tw.tween_callback(_music_start)

func _music_start() -> void:
	var list: Array = MUSIC.get(_mus_key, [])
	if list.is_empty():
		_mus.stop()
		return
	var s := _stream("res://music/%s.ogg" % list[_mus_i % list.size()])
	if s == null:
		return
	if s is AudioStreamOggVorbis:
		s.loop = false
	_mus.stream = s
	_mus.volume_db = -20.0
	_mus.play()
	create_tween().tween_property(_mus, "volume_db", 0.0, 1.0)

func _music_next() -> void:
	_mus_i += 1
	_music_start()


## Ortam sesi: "cayir" (kuşlar), "orman" (rüzgar), "zindan" (mağara)
func ambience(key: String) -> void:
	if key == _amb_key:
		return
	_amb_key = key
	_amb.stop()
	_bird_t = 2.0
	var f := ""
	match key:
		"orman", "dag":
			f = "amb_wind"
		"zindan":
			f = "amb_cave"
	if f != "":
		var s := _stream("res://sounds/%s.ogg" % f)
		if s is AudioStreamOggVorbis:
			s.loop = false
		_amb.stream = s
		_amb.volume_db = -4.0
		_amb.play()


func _process(dt: float) -> void:
	# çayırda arada bir kuş cıvıltısı
	if _amb_key == "cayir" and not get_tree().paused:
		_bird_t -= dt
		if _bird_t <= 0.0:
			_bird_t = randf_range(6.0, 14.0)
			play("amb_birds", randf_range(-14.0, -8.0), 0.12)


# ---------------- Ayarlar ----------------
func set_music_vol(v: float) -> void:
	music_vol = clampf(v, 0.0, 1.0)
	_apply()

func set_sfx_vol(v: float) -> void:
	sfx_vol = clampf(v, 0.0, 1.0)
	_apply()

func _apply() -> void:
	var mi := AudioServer.get_bus_index("Muzik")
	var ei := AudioServer.get_bus_index("Efekt")
	AudioServer.set_bus_volume_db(mi, linear_to_db(maxf(music_vol, 0.0001)))
	AudioServer.set_bus_mute(mi, music_vol <= 0.001)
	AudioServer.set_bus_volume_db(ei, linear_to_db(maxf(sfx_vol, 0.0001)))
	AudioServer.set_bus_mute(ei, sfx_vol <= 0.001)

func save_settings() -> void:
	var cf := ConfigFile.new()
	cf.set_value("ses", "muzik", music_vol)
	cf.set_value("ses", "efekt", sfx_vol)
	cf.set_value("oyun", "kamera", cam_dist)
	cf.set_value("oyun", "aci", cam_angle)
	cf.set_value("oyun", "kalite", quality)
	cf.set_value("oyun", "sarsinti", shake_on)
	cf.save(AYAR_PATH)

func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(AYAR_PATH) == OK:
		music_vol = float(cf.get_value("ses", "muzik", music_vol))
		sfx_vol = float(cf.get_value("ses", "efekt", sfx_vol))
		cam_dist = clampi(int(cf.get_value("oyun", "kamera", cam_dist)), 0, CAM_DISTS.size() - 1)
		cam_angle = clampi(int(cf.get_value("oyun", "aci", cam_angle)), 0, CAM_ANGLES.size() - 1)
		quality = clampi(int(cf.get_value("oyun", "kalite", quality)), 0, 1)
		shake_on = bool(cf.get_value("oyun", "sarsinti", shake_on))
	_apply()
