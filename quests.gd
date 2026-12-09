extends RefCounted
class_name Quests
## Görevler: sırayla açılan hikaye görevleri ve tekrarlanan av görevleri.
## type: "kill" (yaratık öldür), "collect" (malzeme topla), "boss" (boss yen),
##       "visit" (bölgeye git), "talk" (biriyle konuş)

const NPC_NAMES := {"muhtar": "Muhtar", "avci": "Avcı", "tuccar": "Tüccar", "usta": "Kanat Ustası", "kayikci": "Kayıkçı", "ustabasi": "Ustabaşı", "pazarci": "Pazarcı", "runcu": "Rün Ustası", "rehber": "Dağ Rehberi"}

const STORY := [
	{"title": "Hoş Geldin", "giver": "muhtar", "lvl": 1, "type": "talk", "target": "tuccar", "count": 1,
		"text": "Köyümüze hoş geldin genç kahraman! Önce tüccarımızla tanış; iksirleri ondan alırsın.",
		"goal": "Köydeki Tüccarla konuş", "reward": {"xp": 10, "gold": 20, "can": 2}},
	{"title": "Lav Belası", "giver": "muhtar", "lvl": 1, "type": "kill", "target": "sumuk", "count": 8,
		"text": "Lav Balçıkları tarlalarımızı yakıyor! Köyün etrafındaki balçıklardan 8 tanesini söndür!",
		"goal": "Lav Balçığı yen", "reward": {"xp": 40, "gold": 40}},
	{"title": "Buz Kristali", "giver": "muhtar", "lvl": 2, "type": "collect", "target": "tavsan", "count": 5, "item": "Buz Kristali",
		"text": "Lav ateşine karşı serinlik lazım. Kristal Tilkilerin sırtındaki buz kristallerinden 5 tane getir.",
		"goal": "Buz Kristali topla", "reward": {"xp": 70, "gold": 60, "item": 1}},
	{"title": "Kadim Kökler", "giver": "muhtar", "lvl": 4, "type": "collect", "target": "mantar", "count": 5, "item": "Rünlü Kök",
		"text": "Şifacımız ilaç yapmak için Kök Golemlerinin rünlü köklerine ihtiyaç duyuyor. 5 tane getir.",
		"goal": "Rünlü Kök topla", "reward": {"xp": 120, "gold": 80, "can": 2}},
	{"title": "Mağaranın Sırrı", "giver": "muhtar", "lvl": 5, "type": "boss", "target": "kral_sumuk", "count": 1,
		"text": "Bütün lav doğudaki mağaradan taşıyor. İçeride bir Magma Titanı uyanmış! Onu yen ve köyü kurtar.",
		"goal": "Magma Mağarası'nda Magma Titanı'nı yen", "reward": {"xp": 300, "gold": 200, "item": 2}},
	{"title": "Rünlü Kabuklar", "giver": "muhtar", "lvl": 7, "type": "kill", "target": "kaplumbaga", "count": 6,
		"text": "Rün Kaplumbağaları köy yollarını kapatıyor. Uzaklardaki çayırda 6 tanesini yen.",
		"goal": "Rün Kaplumbağası yen", "reward": {"xp": 250, "gold": 150}},
	{"title": "Karanlık Orman", "giver": "muhtar", "lvl": 9, "type": "visit", "target": "orman", "count": 1,
		"text": "Artık çok güçlendin. Kuzeydeki teleport kapısından Karanlık Orman'a geç. Oradaki kampta Avcı seni bekliyor.",
		"goal": "Karanlık Orman'a git", "reward": {"xp": 200, "gold": 100, "parsomen": 1}},
	{"title": "Gölge Sürüsü", "giver": "avci", "lvl": 10, "type": "kill", "target": "kurt", "count": 10,
		"text": "Demek muhtarın bahsettiği kahraman sensin! Gölge Kurtları kampımıza saldırıyor. 10 tanesini avla.",
		"goal": "Gölge Kurdu yen", "reward": {"xp": 400, "gold": 180}},
	{"title": "Kemik Tozu", "giver": "avci", "lvl": 12, "type": "collect", "target": "orumcek", "count": 6, "item": "Kemik Tozu",
		"text": "Mezarlıktan iskeletler kalkıyor! Kutsal ok uçları için İskelet Savaşçılardan 6 kemik tozu topla.",
		"goal": "Kemik Tozu topla", "reward": {"xp": 550, "gold": 220, "item": 2}},
	{"title": "Ruh Taşları", "giver": "avci", "lvl": 14, "type": "collect", "target": "zmantar", "count": 5, "item": "Ruh Taşı",
		"text": "İskelet Büyücüler ruh taşlarıyla ölüleri uyandırıyor. 5 tane getir, onları yok edeceğim.",
		"goal": "Ruh Taşı topla", "reward": {"xp": 700, "gold": 260, "can": 3}},
	{"title": "Ormanın Güçlüleri", "giver": "avci", "lvl": 15, "type": "kill", "target": "elite", "count": 3,
		"text": "Ormanda normalden büyük, altın renkli elit yaratıklar dolaşıyor. 3 tanesini yen.",
		"goal": "Elit yaratık öldür", "reward": {"xp": 900, "gold": 350, "item": 3}},
	{"title": "Kemik Kraliçe", "giver": "avci", "lvl": 15, "type": "boss", "target": "kralice", "count": 1,
		"text": "Bütün iskeletler kuzeydoğudaki yuvadan çıkıyor. Yuvanın derinliğinde Kemik Kraliçe var. Onu yen!",
		"goal": "Kemik Yuvası'nda Kraliçe'yi yen", "reward": {"xp": 1500, "gold": 600, "item": 3}},
	{"title": "Kahramanın Dönüşü", "giver": "avci", "lvl": 15, "type": "talk", "target": "muhtar", "count": 1,
		"text": "İnanılmaz! Orman artık güvende. Köye dön ve bu haberi Muhtar'a sen ver.",
		"goal": "Köydeki Muhtar'la konuş", "reward": {"xp": 800, "gold": 500, "item": 4}},
	# ---- Karlı Dağlar ----
	{"title": "Dağlardan Gelen Soğuk", "giver": "muhtar", "lvl": 19, "type": "visit", "target": "dag", "count": 1,
		"text": "Kuzeyden dondurucu bir rüzgâr esiyor, kuyular bile buz tuttu. Karanlık Orman'ın güneyindeki kapıdan Karlı Dağlar'a geç. Oradaki kampta Dağ Rehberi seni bekliyor.",
		"goal": "Karlı Dağlar'a git", "reward": {"xp": 1000, "gold": 400, "parsomen": 1}},
	{"title": "Kurt Geçidi", "giver": "rehber", "lvl": 20, "type": "kill", "target": "buzkurt", "count": 10,
		"text": "Hoş geldin! Ben bu dağları avucumun içi gibi bilirim, ama artık yollar güvenli değil. Buz Kurtları geçidi tuttu. 10 tanesini avla.",
		"goal": "Buz Kurdu yen", "reward": {"xp": 1600, "gold": 450}},
	{"title": "Trol Dişleri", "giver": "rehber", "lvl": 22, "type": "collect", "target": "trol", "count": 6, "item": "Trol Dişi",
		"text": "Kar Trolleri kayalıklardan inip kampımızı yağmalıyor. Dişlerinden yaptığım tılsımlar onları uzak tutar. 6 Trol Dişi getir.",
		"goal": "Trol Dişi topla", "reward": {"xp": 2100, "gold": 550, "can": 3}},
	{"title": "Donmuş Kalpler", "giver": "rehber", "lvl": 24, "type": "collect", "target": "buzruh", "count": 5, "item": "Buz Çekirdeği",
		"text": "Tepelerde süzülen Buz Ruhları aslında dağın donmuş kalbinden kopan parçalar. Çekirdeklerini toplarsak soğuğun nereden geldiğini anlarız. 5 tane getir.",
		"goal": "Buz Çekirdeği topla", "reward": {"xp": 2700, "gold": 650, "item": 3}},
	{"title": "Yeti Avı", "giver": "rehber", "lvl": 26, "type": "kill", "target": "yeti", "count": 5,
		"text": "Çekirdekler hep aynı yeri gösteriyor: kuzeydoğudaki Buz Mağarası. Ama yolu Yetiler tutuyor. 5 Yeti'yi yen ve yolu aç.",
		"goal": "Yeti yen", "reward": {"xp": 3400, "gold": 800}},
	{"title": "Buz Devi", "giver": "rehber", "lvl": 27, "type": "boss", "target": "buzdevi", "count": 1,
		"text": "Mağaranın derinliğinde binlerce yıldır uyuyan Buz Devi uyanmış. Bütün bu soğuk onun nefesi! Mağaraya gir ve onu yen.",
		"goal": "Buz Mağarası'nda Buz Devi'ni yen", "reward": {"xp": 6000, "gold": 1500, "item": 3}},
	{"title": "Zirvenin Kahramanı", "giver": "rehber", "lvl": 27, "type": "talk", "target": "muhtar", "count": 1,
		"text": "Başardın! Rüzgâr bile ılındı. Al, Buz Devi'nin kalbinden bu kolyeyi yaptım; seni soğuktan korur. Köye dön ve Muhtar'a müjdeyi ver.",
		"goal": "Köydeki Muhtar'la konuş", "reward": {"xp": 3000, "gold": 1000, "special": "buz_kalbi"}},
]

const STORY_END := "Sen bu toprakların kahramanısın! Şimdilik anlatacak hikayem kalmadı, ama av görevleri her zaman var."


## Bölgeye ve seviyeye göre tekrarlanan av görevi üretir.
static func make_hunt(zone: String, lvl: int) -> Dictionary:
	var kinds: Array
	if zone == "dag":
		kinds = ["buzkurt", "trol"] if lvl < 24 else (["buzkurt", "trol", "buzruh"] if lvl < 26 else ["trol", "buzruh", "yeti"])
	elif zone == "orman":
		kinds = ["kurt", "orumcek"] if lvl < 14 else ["kurt", "orumcek", "zmantar"]
	elif lvl <= 3:
		kinds = ["sumuk", "tavsan"]
	elif lvl <= 6:
		kinds = ["tavsan", "mantar", "sumuk"]
	else:
		kinds = ["mantar", "kaplumbaga"]
	var k: String = kinds.pick_random()
	var n := randi_range(6, 10)
	return {"title": "Av: " + str(Monster.NAMES[k]), "type": "kill", "target": k, "count": n,
		"goal": "%s öldür" % Monster.NAMES[k],
		"reward": {"xp": int(n * (6.0 + lvl * 5.0)), "gold": (8 + lvl * 3) * n / 2}}


## Görev hedefinin kısa adı (takip yazısında).
static func goal_text(q: Dictionary, prog: int) -> String:
	if int(q["count"]) > 1:
		return "%s  %d/%d" % [q["goal"], mini(prog, int(q["count"])), int(q["count"])]
	return str(q["goal"])


## Ödülün yazıyla anlatımı.
static func reward_text(r: Dictionary) -> String:
	var parts: Array = []
	if r.has("xp"):
		parts.append("%d EXP" % int(r["xp"]))
	if r.has("gold"):
		parts.append("%d altın" % int(r["gold"]))
	if r.has("can"):
		parts.append("%d Can İksiri" % int(r["can"]))
	if r.has("parsomen"):
		parts.append("%d Işınlanma Parşömeni" % int(r["parsomen"]))
	if r.has("item"):
		parts.append("%s eşya" % Items.RARITY_NAMES[int(r["item"])])
	if r.has("special"):
		parts.append("Efsanevi kolye: Buz Devi'nin Kalbi")
	return ", ".join(parts)
