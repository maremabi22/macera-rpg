extends Node
class_name KaraKutu
## Donma kaydedici ("kara kutu"). Ana döngü her karede nerede olduğunu işaretler; ayrı bir iş
## parçacığı (thread) 4 saniyeden uzun süre işaret gelmezse son adımı ve son yapılanları
## user://donma.txt dosyasına yazar. Oyun yeniden açılınca bu kayıt ekranda gösterilir.

const PATH := "user://donma.txt"
const STAGES := ["ses", "oyuncu", "yerdeki eşyalar", "kapılar", "ortam", "saldırı uyarıları", "NPC'ler",
	"istasyonlar", "ada", "mermiler", "meteor", "okçu tuzak/yağmur", "canavarlar", "evcil hayvan",
	"kamera", "kayıt", "ana döngü sonrası (animasyon/efekt/parçacık)", "karakter (hero)", "arayüz (overlay)",
	"ekran kartı çizimi (GPU)", "kare sonu"]

static var inst: KaraKutu

## Başka dosyalardan adım işaretlemek için.
static func mark(st: int) -> void:
	if inst != null:
		inst.stage = st
		inst.beat = Time.get_ticks_msec()

var stage := 0
var beat := 0
var active := false
var zone := ""
var info := ""   # sınıf, canavar ve düğüm sayısı (ana döngü arada bir günceller)
var _log: PackedStringArray = []
var _mx := Mutex.new()
var _th: Thread
var _quit := false
var _written := false


func _ready() -> void:
	inst = self
	beat = Time.get_ticks_msec()
	RenderingServer.frame_pre_draw.connect(func(): mark(19))
	RenderingServer.frame_post_draw.connect(func(): mark(20))
	_th = Thread.new()
	_th.start(_watch)


func _exit_tree() -> void:
	_quit = true
	if _th != null and _th.is_started():
		_th.wait_to_finish()


## Son yapılanlara bir satır ekler (skill, bölge değişimi, pencere açma...).
func note(t: String) -> void:
	var s := "%.1f sn  %s" % [Time.get_ticks_msec() / 1000.0, t]
	_mx.lock()
	_log.append(s)
	if _log.size() > 8:
		_log.remove_at(0)
	_mx.unlock()


func tick(st: int) -> void:
	stage = st
	beat = Time.get_ticks_msec()


func _watch() -> void:
	while not _quit:
		OS.delay_msec(500)
		var d := Time.get_ticks_msec() - beat
		if active and d > 4000 and not _written:
			_written = true
			_mx.lock()
			var lines := _log.duplicate()
			_mx.unlock()
			var f := FileAccess.open(PATH, FileAccess.WRITE)
			if f != null:
				f.store_line("Donma: %d sn işlem yok" % int(d / 1000))
				f.store_line("Takıldığı yer: %s" % STAGES[clampi(stage, 0, STAGES.size() - 1)])
				f.store_line("Bölge: %s   %s" % [zone, info])
				f.store_line("Son yapılanlar:")
				for l in lines:
					f.store_line("  " + l)
				f.close()
		elif d < 1000:
			_written = false


## Önceki oturumdan kalan donma kaydı ("" yoksa). Okunduktan sonra silinmez; /donma ile tekrar bakılır.
static func last_report() -> String:
	if not FileAccess.file_exists(PATH):
		return ""
	return FileAccess.get_file_as_string(PATH)
