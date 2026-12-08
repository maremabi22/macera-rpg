extends RefCounted
class_name Quests
## Görevler: sırayla açılan hikaye görevleri ve tekrarlanan av görevleri.
## type: "kill" (yaratık öldür), "collect" (malzeme topla), "boss" (boss yen),
##       "visit" (bölgeye git), "talk" (biriyle konuş)

const NPC_NAMES := {"muhtar": "Muhtar", "avci": "Avcı", "tuccar": "Tüccar", "usta": "Kanat Ustası", "kayikci": "Kayıkçı", "ustabasi": "Ustabaşı"}

const STORY := [
	{"title": "Hoş Geldin", "giver": "muhtar", "lvl": 1, "type": "talk", "target": "tuccar", "count": 1,
		"text": "Köyümüze hoş geldin genç kahraman! Önce tüccarımızla tanış; iksirleri ondan alırsın.",
		"goal": "Köydeki Tüccarla konuş", "reward": {"xp": 10, "gold": 20, "can": 2}},
	{"title": "Sümük Belası", "giver": "muhtar", "lvl": 1, "type": "kill", "target": "sumuk", "count": 8,
		"text": "Sümükler tarlalarımızı yapış yapış etti. Köyün etrafındaki sümüklerden 8 tanesini temizle!",
		"goal": "Sümük öldür", "reward": {"xp": 40, "gold": 40}},
	{"title": "Tavşan Kürkü", "giver": "muhtar", "lvl": 2, "type": "collect", "target": "tavsan", "count": 5, "item": "Tavşan Kürkü",
		"text": "Kış yaklaşıyor. Yabani tavşanlardan 5 kürk getirirsen köylüler için battaniye dikeriz.",
		"goal": "Tavşan Kürkü topla", "reward": {"xp": 70, "gold": 60, "item": 1}},
	{"title": "Mantar Sporları", "giver": "muhtar", "lvl": 4, "type": "collect", "target": "mantar", "count": 5, "item": "Mantar Sporu",
		"text": "Şifacımız ilaç yapmak için Mantar Adamların sporlarına ihtiyaç duyuyor. 5 tane getir.",
		"goal": "Mantar Sporu topla", "reward": {"xp": 120, "gold": 80, "can": 2}},
	{"title": "Mağaranın Sırrı", "giver": "muhtar", "lvl": 5, "type": "boss", "target": "kral_sumuk", "count": 1,
		"text": "Bütün sümükler doğudaki mağaradan geliyor. İçeride bir Sümük Kral varmış! Onu yen ve köyü kurtar.",
		"goal": "Sümük Mağarası'nda Sümük Kral'ı yen", "reward": {"xp": 300, "gold": 200, "item": 2}},
	{"title": "Taş Kabuklar", "giver": "muhtar", "lvl": 7, "type": "kill", "target": "kaplumbaga", "count": 6,
		"text": "Taş Kaplumbağalar köy yollarını kapatıyor. Uzaklardaki çayırda 6 tanesini yen.",
		"goal": "Taş Kaplumbağa öldür", "reward": {"xp": 250, "gold": 150}},
	{"title": "Karanlık Orman", "giver": "muhtar", "lvl": 9, "type": "visit", "target": "orman", "count": 1,
		"text": "Artık çok güçlendin. Kuzeydeki teleport kapısından Karanlık Orman'a geç. Oradaki kampta Avcı seni bekliyor.",
		"goal": "Karanlık Orman'a git", "reward": {"xp": 200, "gold": 100, "parsomen": 1}},
	{"title": "Kurt Sürüsü", "giver": "avci", "lvl": 10, "type": "kill", "target": "kurt", "count": 10,
		"text": "Demek muhtarın bahsettiği kahraman sensin! Kurtlar kampımıza saldırıyor. 10 Gri Kurt avla.",
		"goal": "Gri Kurt öldür", "reward": {"xp": 400, "gold": 180}},
	{"title": "Örümcek İpeği", "giver": "avci", "lvl": 12, "type": "collect", "target": "orumcek", "count": 6, "item": "Örümcek İpeği",
		"text": "Sağlam yaylar için örümcek ipeği lazım. Dev Örümceklerden 6 ipek topla.",
		"goal": "Örümcek İpeği topla", "reward": {"xp": 550, "gold": 220, "item": 2}},
	{"title": "Zehirli Bezeler", "giver": "avci", "lvl": 14, "type": "collect", "target": "zmantar", "count": 5, "item": "Zehir Bezesi",
		"text": "Zehirli Mantarların bezelerinden panzehir yapacağım. 5 tane getirebilir misin?",
		"goal": "Zehir Bezesi topla", "reward": {"xp": 700, "gold": 260, "can": 3}},
	{"title": "Ormanın Güçlüleri", "giver": "avci", "lvl": 15, "type": "kill", "target": "elite", "count": 3,
		"text": "Ormanda normalden büyük, altın renkli elit yaratıklar dolaşıyor. 3 tanesini yen.",
		"goal": "Elit yaratık öldür", "reward": {"xp": 900, "gold": 350, "item": 3}},
	{"title": "Örümcek Kraliçe", "giver": "avci", "lvl": 15, "type": "boss", "target": "kralice", "count": 1,
		"text": "Bütün örümcekler kuzeydoğudaki yuvadan çıkıyor. Yuvanın derinliğinde Örümcek Kraliçe var. Onu yen!",
		"goal": "Örümcek Yuvası'nda Kraliçe'yi yen", "reward": {"xp": 1500, "gold": 600, "item": 3}},
	{"title": "Kahramanın Dönüşü", "giver": "avci", "lvl": 15, "type": "talk", "target": "muhtar", "count": 1,
		"text": "İnanılmaz! Orman artık güvende. Köye dön ve bu haberi Muhtar'a sen ver.",
		"goal": "Köydeki Muhtar'la konuş", "reward": {"xp": 800, "gold": 500, "item": 4}},
]

const STORY_END := "Sen bu toprakların kahramanısın! Şimdilik anlatacak hikayem kalmadı, ama av görevleri her zaman var."


## Bölgeye ve seviyeye göre tekrarlanan av görevi üretir.
static func make_hunt(zone: String, lvl: int) -> Dictionary:
	var kinds: Array
	if zone == "orman":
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
	return ", ".join(parts)
