extends Node
class_name KaraKutu
## Donma kaydedici ("kara kutu"). Oyun her karede nerede olduğunu işaretler; ayrı bir iş
## parçacığı (thread) 4 saniyeden uzun süre işaret gelmezse son adımı, durumu ve son olayları
## user://donma.txt dosyasına yazar. Oyun yeniden açılınca bu kayıt ana menüde gösterilir.

const PATH := "user://donma.txt"
const OLD_PATH := "user://donma_eski.txt"
const STAGES := ["kare başı", "hareket", "hayatta kalma", "hedef bulma", "eylem (topla/vur/besle)",
	"mermiler", "taretler", "hasat robotları", "gece baskını", "otomatik hafifletme",
	"kaynakların yeniden çıkması", "yaratık doğurma / keşif", "kamera", "gökyüzü ve dünya (su, bulut)",
	"bina animasyonları", "arayüz", "kayıt", "ana döngü sonrası", "yaratık", "ekran kartı çizimi (GPU)",
	"kare sonu", "açılış (dünya kuruluyor)", "menü"]

static var inst: KaraKutu

## Başka dosyalardan adım işaretlemek için (ör. yaratıklar).
static func mark(st: int, who := "") -> void:
	if inst != null:
		inst.stage = st
		if who != "":
			inst.who = who
		inst.beat = Time.get_ticks_msec()

static func log_event(t: String) -> void:
	if inst != null:
		inst.note(t)

var stage := 21
var who := ""
var beat := 0
var active := true
var info := ""   # FPS, konum, yaratık sayısı... (ana döngü arada bir günceller)
var _log: PackedStringArray = []
var _mx := Mutex.new()
var _th: Thread
var _quit := false
var _written := false
var _worst := 0


func _ready() -> void:
	inst = self
	beat = Time.get_ticks_msec()
	RenderingServer.frame_pre_draw.connect(_pre)
	RenderingServer.frame_post_draw.connect(_post)
	_th = Thread.new()
	_th.start(_watch)


var paused := false
var _frame_t := 0
var worst_frame := 0   # son birkaç saniyedeki en uzun kare (ms)

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if not paused:
				paused = true
				note("Oyun arka plana alındı / ekran kapandı")
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if paused:
				paused = false
				beat = Time.get_ticks_msec()
				note("Oyuna geri dönüldü")

func _process(_d: float) -> void:
	var now := Time.get_ticks_msec()
	if _frame_t > 0:
		worst_frame = maxi(worst_frame, now - _frame_t)
	_frame_t = now
	if Engine.get_process_frames() % 180 == 0:
		worst_frame = 0

func _pre() -> void:
	mark(19)

func _post() -> void:
	mark(20)

func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_pre):
		RenderingServer.frame_pre_draw.disconnect(_pre)
		RenderingServer.frame_post_draw.disconnect(_post)
	if inst == self:
		inst = null
	_quit = true
	if _th != null and _th.is_started():
		_th.wait_to_finish()


## Son olaylara bir satır ekler (bildirimler, bölge değişimi, baskın...).
func note(t: String) -> void:
	var s := "%.1f sn  %s" % [Time.get_ticks_msec() / 1000.0, t]
	_mx.lock()
	_log.append(s)
	if _log.size() > 10:
		_log.remove_at(0)
	_mx.unlock()


func tick(st: int) -> void:
	stage = st
	beat = Time.get_ticks_msec()


func _watch() -> void:
	while not _quit:
		OS.delay_msec(500)
		var d := Time.get_ticks_msec() - beat
		if paused:
			continue
		if active and d > 4000 and (not _written or d > _worst + 5000):
			_written = true
			_worst = d
			_mx.lock()
			var lines := _log.duplicate()
			_mx.unlock()
			var f := FileAccess.open(PATH, FileAccess.WRITE)
			if f != null:
				f.store_line("Donma: %d sn boyunca oyun ilerlemedi" % int(d / 1000))
				var st: String = STAGES[clampi(stage, 0, STAGES.size() - 1)]
				if stage == 18 and who != "":
					st += " (" + who + ")"
				f.store_line("Takıldığı yer: " + st)
				f.store_line("Durum: " + info)
				f.store_line("Son olaylar:")
				for l in lines:
					f.store_line("  " + l)
				f.close()
		elif d < 1000:
			_written = false
			_worst = 0


## Kayıtlı donma raporu: önce yenisi, yoksa daha önce gösterilmiş olanı ("" hiç yoksa).
static func last_report() -> String:
	if FileAccess.file_exists(PATH):
		return FileAccess.get_file_as_string(PATH)
	if FileAccess.file_exists(OLD_PATH):
		return FileAccess.get_file_as_string(OLD_PATH)
	return ""

## Yeni bir rapor varsa döndürür ve "eski" olarak saklar (bir kez otomatik gösterilsin diye).
static func take_new_report() -> String:
	if not FileAccess.file_exists(PATH):
		return ""
	var t := FileAccess.get_file_as_string(PATH)
	if FileAccess.file_exists(OLD_PATH):
		DirAccess.remove_absolute(OLD_PATH)
	DirAccess.rename_absolute(PATH, OLD_PATH)
	return t
