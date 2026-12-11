extends RefCounted
# Oyunun bütün sabit bilgileri: çağlar, eşyalar, kaynaklar, yaratıklar, silahlar, tarifler.

const ERAS = [
	{"name": "Taş Çağı", "goal": "ocak", "color": Color(0.78, 0.72, 0.6)},
	{"name": "Tunç Çağı", "goal": "demirhane", "color": Color(0.9, 0.62, 0.3)},
	{"name": "Demir Çağı", "goal": "fabrika", "color": Color(0.65, 0.68, 0.72)},
	{"name": "Sanayi Çağı", "goal": "jenerator", "color": Color(0.75, 0.45, 0.35)},
	{"name": "Elektrik Çağı", "goal": "laboratuvar", "color": Color(1.0, 0.9, 0.3)},
	{"name": "Bilgi Çağı", "goal": "reaktor", "color": Color(0.4, 0.85, 1.0)},
	{"name": "Uzay Çağı", "goal": "", "color": Color(0.8, 0.6, 1.0)},
]

const TOOLS = ["Çıplak El", "Taş Balta", "Tunç Kazma", "Demir Kazma", "Çelik Matkap", "Elektrikli Matkap", "Lazer Kesici"]
# her alet seviyesinin kırabildikleri (alet rehberi)
const TOOL_GUIDE = [
	"Çakıl, dal, ot, çilek, uyku meyvesi, kil, çakmaktaşı",
	"Ağaç, palmiye, çam, kaya, kum, bakır, kalay",
	"Demir, kömür",
	"Altın",
	"Petrol, kuvars",
	"Titanyum",
	"Uranyum",
]
const CLOTHES = ["Çıplak", "Yaprak Giysi", "Deri Giysi", "İş Tulumu", "Kompozit Zırh", "Enerji Zırhı"]
const ARMOR = [0.0, 0.1, 0.25, 0.4, 0.55, 0.7]
const BOATS = ["Yok", "Sal", "Motorlu Tekne"]

# food: açlık, water: susuzluk, hp: can
const ITEMS = {
	"tas": {"name": "Taş", "color": Color(0.6, 0.6, 0.6)},
	"dal": {"name": "Dal", "color": Color(0.55, 0.4, 0.22)},
	"lif": {"name": "Lif", "color": Color(0.5, 0.75, 0.3)},
	"odun": {"name": "Odun", "color": Color(0.62, 0.42, 0.2)},
	"cakmak": {"name": "Çakmaktaşı", "color": Color(0.3, 0.3, 0.35)},
	"kil": {"name": "Kil", "color": Color(0.75, 0.45, 0.3)},
	"kum": {"name": "Kum", "color": Color(0.93, 0.85, 0.55)},
	"cilek": {"name": "Çilek", "color": Color(0.9, 0.15, 0.2), "food": 8, "water": 3, "hp": 3},
	"uyku": {"name": "Uyku Meyvesi", "color": Color(0.55, 0.25, 0.75)},
	"hindistan": {"name": "Hindistan Cevizi", "color": Color(0.5, 0.35, 0.2), "food": 6, "water": 18, "hp": 4},
	"et": {"name": "Çiğ Et", "color": Color(0.85, 0.3, 0.3), "food": 10, "hp": -5},
	"pismis": {"name": "Pişmiş Et", "color": Color(0.6, 0.3, 0.15), "food": 35, "hp": 12},
	"ozel_yem": {"name": "Özel Yem", "color": Color(0.9, 0.75, 0.3)},
	"ot_yemi": {"name": "Otçul Yemi", "color": Color(0.55, 0.8, 0.3)},
	"et_yemi": {"name": "Etçil Yemi", "color": Color(0.8, 0.35, 0.25)},
	"dev_yemi": {"name": "Dev Yemi", "color": Color(0.95, 0.55, 0.15)},
	"sifa": {"name": "Şifa Merhemi", "color": Color(0.5, 0.95, 0.6), "hp": 45},
	"deri": {"name": "Deri", "color": Color(0.6, 0.45, 0.3)},
	"testi": {"name": "Boş Testi", "color": Color(0.7, 0.45, 0.3)},
	"su": {"name": "Su Testisi", "color": Color(0.3, 0.6, 0.95), "water": 40, "hp": 2, "returns": "testi"},
	"bakir": {"name": "Bakır Cevheri", "color": Color(0.85, 0.5, 0.3)},
	"kalay": {"name": "Kalay Cevheri", "color": Color(0.75, 0.78, 0.8)},
	"altin_cevher": {"name": "Altın Cevheri", "color": Color(0.95, 0.8, 0.3)},
	"altin": {"name": "Altın Külçe", "color": Color(1.0, 0.85, 0.2)},
	"tunc": {"name": "Tunç Külçe", "color": Color(0.85, 0.6, 0.25)},
	"demir_cevher": {"name": "Demir Cevheri", "color": Color(0.55, 0.35, 0.3)},
	"komur": {"name": "Kömür", "color": Color(0.15, 0.15, 0.15)},
	"demir": {"name": "Demir Külçe", "color": Color(0.6, 0.62, 0.66)},
	"cam": {"name": "Cam", "color": Color(0.7, 0.9, 1.0)},
	"celik": {"name": "Çelik", "color": Color(0.78, 0.82, 0.88)},
	"petrol": {"name": "Petrol", "color": Color(0.1, 0.08, 0.1)},
	"plastik": {"name": "Plastik", "color": Color(0.95, 0.95, 0.9)},
	"tel": {"name": "Bakır Tel", "color": Color(0.95, 0.55, 0.25)},
	"kuvars": {"name": "Kuvars", "color": Color(0.9, 0.8, 1.0)},
	"silikon": {"name": "Silikon", "color": Color(0.4, 0.45, 0.6)},
	"devre": {"name": "Devre Kartı", "color": Color(0.2, 0.7, 0.3)},
	"titanyum": {"name": "Titanyum", "color": Color(0.7, 0.75, 0.85)},
	"uranyum": {"name": "Uranyum", "color": Color(0.4, 1.0, 0.3)},
	"plazma": {"name": "Plazma Çekirdeği", "color": Color(0.75, 0.4, 1.0)},
	"alfa_dis": {"name": "Alfa Dişi", "color": Color(1.0, 0.3, 0.25)},
	# cephane
	"ok": {"name": "Ok", "color": Color(0.7, 0.55, 0.35)},
	"narko_ok": {"name": "Narkotik Ok", "color": Color(0.6, 0.3, 0.8)},
	"mermi": {"name": "Mermi", "color": Color(0.85, 0.7, 0.3)},
	"dart": {"name": "Bayıltıcı Dart", "color": Color(0.5, 0.3, 0.9)},
	"pil": {"name": "Enerji Hücresi", "color": Color(0.3, 0.9, 1.0)},
}

# Toplanabilir kaynaklar. tier: kırmak için gereken alet seviyesi.
const RES = {
	"cakil": {"name": "Çakıl Taşları", "tier": 0, "hp": 1, "drops": {"tas": [1, 2]}, "respawn": 45},
	"dal": {"name": "Kuru Dallar", "tier": 0, "hp": 1, "drops": {"dal": [1, 3], "lif": [0, 1]}, "respawn": 45},
	"ot": {"name": "Uzun Otlar", "tier": 0, "hp": 1, "drops": {"lif": [3, 5]}, "respawn": 30},
	"cali": {"name": "Çilek Çalısı", "tier": 0, "hp": 1, "drops": {"cilek": [2, 3], "lif": [1, 2]}, "respawn": 60},
	"uyku_cali": {"name": "Uyku Meyvesi Çalısı", "tier": 0, "hp": 1, "drops": {"uyku": [2, 4], "cilek": [0, 1]}, "respawn": 60},
	"kil": {"name": "Kil Yatağı", "tier": 0, "hp": 2, "drops": {"kil": [2, 3]}, "respawn": 50},
	"cakmak": {"name": "Çakmaktaşı", "tier": 0, "hp": 2, "drops": {"cakmak": [1, 1], "tas": [0, 1]}, "respawn": 60},
	"agac": {"name": "Ağaç", "tier": 1, "hp": 4, "drops": {"odun": [2, 4], "dal": [0, 1]}, "respawn": 100},
	"palmiye": {"name": "Palmiye", "tier": 1, "hp": 3, "drops": {"odun": [1, 3], "hindistan": [1, 2], "lif": [1, 2]}, "respawn": 100},
	"kaya": {"name": "Kaya", "tier": 1, "hp": 5, "drops": {"tas": [3, 5], "cakmak": [0, 1]}, "respawn": 100},
	"kum": {"name": "Kum Tepeciği", "tier": 1, "hp": 2, "drops": {"kum": [2, 3]}, "respawn": 60},
	"bakir": {"name": "Bakır Damarı", "tier": 1, "hp": 5, "drops": {"bakir": [1, 2]}, "respawn": 80},
	"kalay": {"name": "Kalay Damarı", "tier": 1, "hp": 5, "drops": {"kalay": [1, 2]}, "respawn": 80},
	"demir": {"name": "Demir Damarı", "tier": 2, "hp": 6, "drops": {"demir_cevher": [1, 2]}, "respawn": 90},
	"komur": {"name": "Kömür Damarı", "tier": 2, "hp": 5, "drops": {"komur": [1, 3]}, "respawn": 90},
	"altin": {"name": "Altın Damarı", "tier": 3, "hp": 7, "drops": {"altin_cevher": [1, 2]}, "respawn": 110},
	"kuru_agac": {"name": "Kuru Ağaç", "tier": 1, "hp": 3, "drops": {"odun": [2, 3]}, "respawn": 100},
	"cam_agaci": {"name": "Çam Ağacı", "tier": 1, "hp": 5, "drops": {"odun": [3, 5], "dal": [0, 1]}, "respawn": 110},
	"petrol": {"name": "Petrol Sızıntısı", "tier": 4, "hp": 4, "drops": {"petrol": [1, 2]}, "respawn": 90},
	"kuvars": {"name": "Kuvars Kristali", "tier": 4, "hp": 6, "drops": {"kuvars": [1, 2]}, "respawn": 100},
	"titanyum": {"name": "Titanyum Damarı", "tier": 5, "hp": 7, "drops": {"titanyum": [1, 2]}, "respawn": 110},
	"uranyum": {"name": "Uranyum Kristali", "tier": 6, "hp": 8, "drops": {"uranyum": [1, 1]}, "respawn": 120},
}

# Yaratıklar.
# mood: kac (kaçar), sakin (vurulunca saldırır), vahsi (görünce saldırır)
# torpor: bayılma dayanıklılığı · tame: evcilleşmek için gereken yem puanı · eats: sevdiği yemekler (ilki en sevdiği)
# ride: binilir · fly: uçar · sea: denizde yaşar · pack: sürü · gather: binekken topladığı kaynaklar (çarpan)
const ANIMALS = {
	"dodo": {"name": "Dodo", "passive": true, "hp": 30, "dmg": 2, "speed": 2.6, "mood": "kac", "size": 0.7, "yem": "ot_yemi",
		"drops": {"et": [1, 2], "lif": [1, 2]}, "xp": 8, "torpor": 25, "tame": 6, "eats": ["cilek", "hindistan"]},
	"tavsan": {"name": "Tavşan", "hp": 12, "dmg": 0, "speed": 5.5, "mood": "kac", "size": 0.5,
		"drops": {"et": [1, 1], "deri": [0, 1]}, "xp": 5},
	"yengec": {"name": "Dev Yengeç", "hp": 25, "dmg": 4, "speed": 2.5, "mood": "sakin", "size": 0.6,
		"drops": {"et": [1, 2]}, "xp": 6},
	"domuz": {"name": "Yaban Domuzu", "passive": true, "hp": 50, "dmg": 7, "speed": 5.0, "mood": "sakin", "size": 0.9, "yem": "ot_yemi",
		"drops": {"et": [2, 3], "deri": [1, 2]}, "xp": 15, "torpor": 40, "tame": 8, "eats": ["cilek", "hindistan"], "ride": true, "saddle": 0.6},
	"kompi": {"name": "Kompsognatus", "hp": 20, "dmg": 4, "speed": 6.5, "mood": "vahsi", "size": 0.45, "yem": "et_yemi",
		"drops": {"et": [1, 1]}, "xp": 8, "torpor": 15, "tame": 4, "eats": ["et", "pismis"], "pack": [3, 5]},
	"parasaur": {"name": "Parasaurolofus", "hp": 150, "dmg": 8, "speed": 7.5, "mood": "kac", "size": 1.6, "yem": "ot_yemi",
		"drops": {"et": [3, 5], "deri": [2, 4]}, "xp": 40, "torpor": 110, "tame": 14, "eats": ["cilek", "hindistan"], "ride": true, "saddle": 2.0,
		"gather": {"ot": 2, "cali": 2, "uyku_cali": 2}},
	"trike": {"name": "Triceratops", "hp": 260, "dmg": 20, "speed": 4.8, "mood": "sakin", "size": 2.0, "yem": "ot_yemi",
		"drops": {"et": [5, 8], "deri": [4, 6]}, "xp": 70, "torpor": 190, "tame": 20, "eats": ["cilek", "hindistan"], "ride": true, "saddle": 2.2,
		"gather": {"cali": 4, "uyku_cali": 4, "ot": 3}},
	"stego": {"name": "Stegosaurus", "hp": 330, "dmg": 22, "speed": 4.2, "mood": "sakin", "size": 2.3, "yem": "ot_yemi",
		"drops": {"et": [6, 9], "deri": [5, 7]}, "xp": 85, "torpor": 250, "tame": 24, "eats": ["cilek", "hindistan"], "ride": true, "saddle": 2.7,
		"gather": {"agac": 3, "palmiye": 3, "cam_agaci": 3, "ot": 3, "cali": 3, "uyku_cali": 3}},
	"ankylo": {"name": "Ankylosaurus", "hp": 320, "dmg": 18, "speed": 4.0, "mood": "sakin", "size": 2.0, "yem": "ot_yemi",
		"drops": {"et": [6, 8], "deri": [5, 7]}, "xp": 80, "torpor": 240, "tame": 22, "eats": ["cilek", "hindistan"], "ride": true, "saddle": 1.8,
		"gather": {"kaya": 3, "cakil": 3, "cakmak": 3, "bakir": 3, "kalay": 3, "demir": 3, "komur": 3, "altin": 2}},
	"mamut": {"name": "Mamut", "hp": 380, "dmg": 26, "speed": 4.6, "mood": "sakin", "size": 2.4, "yem": "ot_yemi",
		"drops": {"et": [7, 10], "deri": [8, 12]}, "xp": 90, "torpor": 280, "tame": 26, "eats": ["cilek", "hindistan"], "ride": true, "saddle": 3.0,
		"gather": {"agac": 4, "palmiye": 4, "cam_agaci": 4, "kuru_agac": 4}},
	"bronto": {"name": "Brontozor", "hp": 900, "dmg": 40, "speed": 3.4, "mood": "sakin", "size": 3.5, "yem": "dev_yemi",
		"drops": {"et": [15, 22], "deri": [12, 18]}, "xp": 220, "torpor": 650, "tame": 45, "eats": ["cilek", "hindistan"], "ride": true, "saddle": 5.6,
		"gather": {"agac": 5, "palmiye": 5, "cam_agaci": 5, "cali": 5, "ot": 5}},
	"raptor": {"name": "Raptor", "hp": 120, "dmg": 13, "speed": 7.8, "mood": "vahsi", "size": 1.0, "yem": "et_yemi",
		"drops": {"et": [2, 4], "deri": [2, 3]}, "xp": 35, "torpor": 90, "tame": 12, "eats": ["et", "pismis"], "ride": true, "saddle": 1.3, "pack": [2, 3]},
	"dilo": {"name": "Dilofozor", "hp": 90, "dmg": 9, "speed": 5.5, "mood": "vahsi", "size": 0.9, "yem": "et_yemi",
		"drops": {"et": [2, 3], "deri": [1, 2]}, "xp": 25, "torpor": 70, "tame": 10, "eats": ["et", "pismis"], "spit": 8.0},
	"kaplan": {"name": "Kılıç Dişli Kaplan", "hp": 220, "dmg": 22, "speed": 8.2, "mood": "vahsi", "size": 1.4, "yem": "et_yemi",
		"drops": {"et": [4, 6], "deri": [5, 8]}, "xp": 70, "torpor": 170, "tame": 18, "eats": ["et", "pismis"], "ride": true, "saddle": 1.4},
	"spino": {"name": "Spinozor", "hp": 600, "dmg": 40, "speed": 6.0, "mood": "vahsi", "size": 3.0, "yem": "dev_yemi",
		"drops": {"et": [10, 15], "deri": [8, 12]}, "xp": 180, "torpor": 430, "tame": 36, "eats": ["et", "pismis"], "ride": true, "saddle": 3.6},
	"trex": {"name": "T-Rex", "hp": 1100, "dmg": 60, "speed": 6.2, "mood": "vahsi", "size": 3.4, "yem": "dev_yemi",
		"drops": {"et": [18, 25], "deri": [12, 18]}, "xp": 320, "torpor": 750, "tame": 50, "eats": ["et", "pismis"], "ride": true, "saddle": 4.3},
	"ptera": {"name": "Pteranodon", "hp": 140, "dmg": 10, "speed": 6.0, "mood": "kac", "size": 1.4, "yem": "et_yemi",
		"drops": {"et": [2, 4], "deri": [1, 3]}, "xp": 40, "torpor": 100, "tame": 14, "eats": ["et", "pismis"], "ride": true, "fly": true, "saddle": 0.9, "ride_speed": 15.0},
	"kuetzal": {"name": "Kuetzalkoatlus", "hp": 500, "dmg": 25, "speed": 5.0, "mood": "sakin", "size": 3.0, "yem": "dev_yemi",
		"drops": {"et": [10, 14], "deri": [8, 12]}, "xp": 160, "torpor": 380, "tame": 34, "eats": ["et", "pismis"], "ride": true, "fly": true, "saddle": 1.6, "ride_speed": 12.0},
	"megalodon": {"name": "Megalodon", "hp": 400, "dmg": 30, "speed": 7.5, "mood": "vahsi", "size": 2.4, "yem": "dev_yemi",
		"drops": {"et": [8, 12], "deri": [4, 6]}, "xp": 120, "torpor": 300, "tame": 30, "eats": ["et", "pismis"], "ride": true, "sea": true, "saddle": 0.5, "ride_speed": 16.0},
}

# Silahlar. el: elindeki aletle vurursun. ranged: uzaktan, cephane harcar.
const WEAPONS = {
	"el": {"name": "Alet / Yumruk", "dmg": 0, "torpor": 0},
	"sopa": {"name": "Sopa", "dmg": 5, "torpor": 16},
	"sapan": {"name": "Sapan", "dmg": 4, "torpor": 12, "range": 14.0, "ammo": "tas"},
	"yay": {"name": "Yay", "dmg": 18, "torpor": 0, "range": 20.0, "ammo": "ok"},
	"yay_narko": {"name": "Yay (Narkotik)", "dmg": 5, "torpor": 45, "range": 20.0, "ammo": "narko_ok", "needs": "yay"},
	"tufek": {"name": "Tüfek", "dmg": 55, "torpor": 0, "range": 28.0, "ammo": "mermi"},
	"dart_tufek": {"name": "Bayıltıcı Tüfek", "dmg": 10, "torpor": 150, "range": 28.0, "ammo": "dart"},
	"lazer_tufek": {"name": "Lazer Tüfeği", "dmg": 110, "torpor": 0, "range": 32.0, "ammo": "pil"},
	"plazma_tufek": {"name": "Plazma Topu", "dmg": 240, "torpor": 0, "range": 34.0, "ammo": "pil", "ammo_use": 3},
}
const WEAPON_ORDER = ["el", "sopa", "sapan", "yay", "yay_narko", "tufek", "dart_tufek", "lazer_tufek", "plazma_tufek"]

# Oyuncu stat puanları (her seviyede 1 puan)
const STATS = {
	"can": {"name": "Can", "desc": "+10 en yüksek can"},
	"enerji": {"name": "Enerji", "desc": "+10 en yüksek enerji"},
	"guc": {"name": "Güç", "desc": "+%6 hasar"},
	"hiz": {"name": "Hız", "desc": "+%2 yürüme hızı"},
	"dayanik": {"name": "Metabolizma", "desc": "%3 daha yavaş acıkma ve susama"},
}

# kind: tool / cloth / boat / build / item / weapon / gadget
# station: yakınında olunması gereken bina
const RECIPES = [
	# --- Taş Çağı ---
	{"id": "tas_balta", "kind": "tool", "level": 1, "era": 0, "needs": {"tas": 3, "dal": 2, "lif": 2}, "desc": "Ağaç keser, kaya kırar."},
	{"id": "yaprak_giysi", "kind": "cloth", "level": 1, "era": 0, "needs": {"lif": 8}, "desc": "Çıplaklıktan kurtarır, gece daha az üşürsün."},
	{"id": "sopa", "kind": "weapon", "era": 0, "needs": {"dal": 5, "lif": 3}, "desc": "Az hasar, çok bayıltır. Yaratık evcilleştirmenin ilk adımı."},
	{"id": "sapan", "kind": "weapon", "era": 0, "needs": {"lif": 8, "dal": 2, "deri": 1}, "desc": "Taş fırlatır, uzaktan bayıltır."},
	{"id": "ates", "kind": "build", "name": "Kamp Ateşi", "era": 0, "needs": {"dal": 5, "tas": 4, "cakmak": 1}, "desc": "Isıtır, et pişirir, gece aydınlatır."},
	{"id": "pismis", "kind": "item", "era": 0, "station": "ates", "needs": {"et": 1}, "gives": {"pismis": 1}, "desc": "Ateşte pişir: çok daha doyurucu."},
	{"id": "ozel_yem", "kind": "item", "era": 0, "station": "ates", "needs": {"pismis": 1, "cilek": 3, "hindistan": 1}, "gives": {"ozel_yem": 2}, "desc": "Bütün yaratıkların bayıldığı yem: çok hızlı evcilleştirir."},
	{"id": "ot_yemi", "kind": "item", "era": 0, "station": "ates", "needs": {"cilek": 4, "lif": 2, "hindistan": 1}, "gives": {"ot_yemi": 2}, "desc": "Otçullar bayılır: Dodo, Domuz, Triceratops, Stegosaurus, Ankylosaurus, Mamut..."},
	{"id": "et_yemi", "kind": "item", "era": 0, "station": "ates", "needs": {"pismis": 2, "uyku": 1}, "gives": {"et_yemi": 2}, "desc": "Etçiller bayılır: Raptor, Kaplan, Dilofozor, Pteranodon, Kompsognatus."},
	{"id": "dev_yemi", "kind": "item", "era": 1, "station": "ocak", "needs": {"pismis": 3, "cilek": 3, "deri": 1, "uyku": 2}, "gives": {"dev_yemi": 2}, "desc": "Devler için: T-Rex, Spinozor, Brontozor, Kuetzalkoatlus, Megalodon."},
	{"id": "testi", "kind": "item", "era": 0, "station": "ates", "needs": {"kil": 2}, "gives": {"testi": 1}, "desc": "Göl suyunu doldurup yanında taşı."},
	{"id": "sal", "kind": "boat", "level": 1, "era": 0, "needs": {"odun": 10, "lif": 8}, "desc": "Denize açılıp küçük adalara gidebilirsin."},
	{"id": "kulube", "kind": "build", "name": "Kulübe", "era": 0, "needs": {"odun": 16, "lif": 10, "tas": 6}, "desc": "Uyuyup geceyi atlatırsın. Bayılınca burada uyanırsın."},
	{"id": "ocak", "kind": "build", "name": "Ergitme Ocağı", "era": 0, "needs": {"tas": 14, "kil": 8, "odun": 6}, "desc": "Maden eritir. ÇAĞ HEDEFİ: Tunç Çağı'na geçirir."},
	# --- Tunç Çağı ---
	{"id": "tunc", "kind": "item", "era": 1, "station": "ocak", "needs": {"bakir": 2, "kalay": 1, "odun": 1}, "gives": {"tunc": 1}, "desc": "Bakır ve kalayı erit."},
	{"id": "tunc_kazma", "kind": "tool", "level": 2, "era": 1, "needs": {"tunc": 3, "odun": 2, "deri": 1}, "desc": "Demir ve kömür kazar."},
	{"id": "deri_giysi", "kind": "cloth", "level": 2, "era": 1, "needs": {"deri": 5, "lif": 4}, "desc": "Geceleri hiç üşümezsin, hasar azalır."},
	{"id": "yay", "kind": "weapon", "era": 1, "needs": {"dal": 6, "lif": 12, "tunc": 1}, "desc": "Uzaktan ok atar."},
	{"id": "ok", "kind": "item", "era": 1, "needs": {"dal": 2, "tas": 1, "lif": 1}, "gives": {"ok": 4}, "desc": "Yay için ok."},
	{"id": "narko_ok", "kind": "item", "era": 1, "needs": {"ok": 2, "uyku": 3}, "gives": {"narko_ok": 2}, "desc": "Uyku meyvesine batırılmış ok: yaratıkları hızla bayıltır."},
	{"id": "duvar", "kind": "build", "name": "Ahşap Çit", "era": 1, "needs": {"odun": 6}, "desc": "Üssünü yaratıklardan koru."},
	{"id": "demirhane", "kind": "build", "name": "Demirhane", "era": 1, "needs": {"tunc": 6, "tas": 16, "kil": 10, "odun": 8}, "desc": "Güçlü aletler döver. ÇAĞ HEDEFİ: Demir Çağı."},
	# --- Demir Çağı ---
	{"id": "demir", "kind": "item", "era": 2, "station": "ocak", "needs": {"demir_cevher": 2, "komur": 1}, "gives": {"demir": 1}, "desc": "Demir cevherini erit."},
	{"id": "altin", "kind": "item", "era": 2, "station": "ocak", "needs": {"altin_cevher": 2, "komur": 1}, "gives": {"altin": 1}, "desc": "Altın cevherini erit. Elektronik için şart."},
	{"id": "cam", "kind": "item", "era": 2, "station": "ocak", "needs": {"kum": 3, "komur": 1}, "gives": {"cam": 1}, "desc": "Kumu eritip cam yap."},
	{"id": "demir_kazma", "kind": "tool", "level": 3, "era": 2, "station": "demirhane", "needs": {"demir": 4, "odun": 2, "tunc": 1}, "desc": "Daha hızlı kazar, daha sert vurur."},
	{"id": "tas_duvar", "kind": "build", "name": "Taş Duvar", "era": 2, "needs": {"tas": 12, "demir": 1}, "desc": "Sağlam duvar."},
	{"id": "fabrika", "kind": "build", "name": "Buhar Fabrikası", "era": 2, "needs": {"demir": 12, "tas": 15, "cam": 4, "komur": 6, "odun": 10}, "desc": "Buhar gücüyle üretim. ÇAĞ HEDEFİ: Sanayi Çağı."},
	# --- Sanayi Çağı ---
	{"id": "celik", "kind": "item", "era": 3, "station": "fabrika", "needs": {"demir": 2, "komur": 2}, "gives": {"celik": 1}, "desc": "Demiri kömürle çeliğe çevir."},
	{"id": "celik_matkap", "kind": "tool", "level": 4, "era": 3, "station": "demirhane", "needs": {"celik": 5, "tunc": 2, "odun": 2}, "desc": "Petrol ve kuvars çıkarır."},
	{"id": "tufek", "kind": "weapon", "era": 3, "station": "demirhane", "needs": {"celik": 6, "odun": 3}, "desc": "Güçlü ateşli silah."},
	{"id": "mermi", "kind": "item", "era": 3, "station": "fabrika", "needs": {"demir": 1, "komur": 2}, "gives": {"mermi": 6}, "desc": "Tüfek mermisi."},
	{"id": "motorlu_tekne", "kind": "boat", "level": 2, "era": 3, "station": "fabrika", "needs": {"celik": 6, "odun": 8, "komur": 4}, "desc": "Denizde çok daha hızlı gidersin."},
	{"id": "is_tulumu", "kind": "cloth", "level": 3, "era": 3, "station": "fabrika", "needs": {"deri": 4, "lif": 10, "celik": 1}, "desc": "Sağlam iş kıyafeti, hasarı azaltır."},
	{"id": "taret", "kind": "build", "name": "Makineli Taret", "era": 3, "needs": {"celik": 8, "demir": 6, "mermi": 20}, "desc": "Üssüne yaklaşan vahşi yaratıklara ateş eder."},
	{"id": "jenerator", "kind": "build", "name": "Jeneratör", "era": 3, "needs": {"celik": 8, "bakir": 6, "komur": 6, "petrol": 4}, "desc": "Elektrik üretir. ÇAĞ HEDEFİ: Elektrik Çağı."},
	# --- Elektrik Çağı ---
	{"id": "tel", "kind": "item", "era": 4, "station": "fabrika", "needs": {"bakir": 2}, "gives": {"tel": 3}, "desc": "Bakırı tel yap."},
	{"id": "plastik", "kind": "item", "era": 4, "station": "fabrika", "needs": {"petrol": 2}, "gives": {"plastik": 2}, "desc": "Petrolden plastik."},
	{"id": "silikon", "kind": "item", "era": 4, "station": "jenerator", "needs": {"kuvars": 2, "komur": 1}, "gives": {"silikon": 1}, "desc": "Elektrik fırınında kuvarsı arıt."},
	{"id": "elektrikli_matkap", "kind": "tool", "level": 5, "era": 4, "station": "fabrika", "needs": {"celik": 4, "tel": 6, "plastik": 3}, "desc": "Titanyum deler."},
	{"id": "dart_tufek", "kind": "weapon", "era": 4, "station": "fabrika", "needs": {"celik": 5, "tel": 3, "plastik": 2}, "desc": "Bayıltıcı dart atar: büyük dinozorları bile uyutur."},
	{"id": "dart", "kind": "item", "era": 4, "station": "fabrika", "needs": {"uyku": 4, "cam": 1, "celik": 1}, "gives": {"dart": 4}, "desc": "Bayıltıcı tüfek dartı."},
	{"id": "lamba", "kind": "build", "name": "Sokak Lambası", "era": 4, "needs": {"celik": 2, "tel": 2, "cam": 1}, "desc": "Üssünü geceleri aydınlatır."},
	{"id": "laboratuvar", "kind": "build", "name": "Laboratuvar", "era": 4, "needs": {"cam": 8, "tel": 8, "plastik": 6, "celik": 8}, "desc": "Bilim ve bilgisayar. ÇAĞ HEDEFİ: Bilgi Çağı."},
	# --- Bilgi Çağı ---
	{"id": "devre", "kind": "item", "era": 5, "station": "laboratuvar", "needs": {"silikon": 2, "tel": 2, "plastik": 1, "altin": 1}, "gives": {"devre": 1}, "desc": "Bilgisayar çipi."},
	{"id": "lazer", "kind": "tool", "level": 6, "era": 5, "station": "laboratuvar", "needs": {"devre": 3, "titanyum": 4, "cam": 2}, "desc": "Uranyum keser, her şeyi eritir."},
	{"id": "kompozit", "kind": "cloth", "level": 4, "era": 5, "station": "laboratuvar", "needs": {"plastik": 4, "titanyum": 3, "devre": 1, "deri": 4}, "desc": "Titanyum plakalı zırh."},
	{"id": "lazer_tufek", "kind": "weapon", "era": 5, "station": "laboratuvar", "needs": {"titanyum": 4, "devre": 3, "cam": 2}, "desc": "Enerji hücresiyle çalışan lazer."},
	{"id": "pil", "kind": "item", "era": 5, "station": "laboratuvar", "needs": {"tel": 2, "plastik": 1, "silikon": 1}, "gives": {"pil": 10}, "desc": "Lazer silahları için enerji hücresi."},
	{"id": "reaktor", "kind": "build", "name": "Füzyon Reaktörü", "era": 5, "needs": {"celik": 20, "titanyum": 10, "devre": 6, "uranyum": 4, "altin": 6}, "desc": "Sınırsız enerji. ÇAĞ HEDEFİ: Uzay Çağı (ileri teknoloji)."},
	# --- Uzay Çağı: ileri teknoloji ---
	{"id": "plazma", "kind": "item", "era": 6, "station": "reaktor", "needs": {"uranyum": 2, "kuvars": 2, "titanyum": 1}, "gives": {"plazma": 1}, "desc": "İleri teknolojinin kalbi."},
	{"id": "enerji_zirhi", "kind": "cloth", "level": 5, "era": 6, "station": "reaktor", "needs": {"plazma": 3, "titanyum": 6, "devre": 3, "alfa_dis": 2}, "desc": "Parlayan enerji zırhı: hasarın çoğunu emer."},
	{"id": "plazma_tufek", "kind": "weapon", "era": 6, "station": "reaktor", "needs": {"plazma": 4, "titanyum": 4, "devre": 3, "alfa_dis": 2}, "desc": "Bir T-Rex'i birkaç atışta yere serer."},
	{"id": "jetpak", "kind": "gadget", "era": 6, "station": "reaktor", "needs": {"plazma": 3, "titanyum": 5, "devre": 2}, "desc": "Uçarak denizleri aş. (Uç düğmesi)"},
	{"id": "lazer_taret", "kind": "build", "name": "Lazer Tareti", "era": 6, "needs": {"plazma": 2, "titanyum": 4, "devre": 2}, "desc": "Çok güçlü, uzun menzilli üs savunması."},
	{"id": "kalkan", "kind": "build", "name": "Kalkan Kubbesi", "era": 6, "needs": {"plazma": 4, "titanyum": 6, "devre": 4}, "desc": "İçine vahşi yaratık giremez, içinde can yenilenir."},
	{"id": "isinlanma", "kind": "build", "name": "Işınlanma Kapısı", "era": 6, "needs": {"plazma": 2, "titanyum": 3, "devre": 2}, "desc": "Bir kapıdan girip diğerinden çık. Her adaya kur!"},
	{"id": "hasat", "kind": "build", "name": "Hasat Robotu", "era": 6, "needs": {"plazma": 2, "celik": 6, "devre": 3}, "desc": "Yakındaki kaynakları kendi kendine toplar, sana getirir."},
]

static func recipe(id: String) -> Dictionary:
	for r in RECIPES:
		if r["id"] == id:
			return r
	return {}

static func recipe_name(r: Dictionary) -> String:
	if r.has("name"):
		return r["name"]
	match r["kind"]:
		"tool":
			return TOOLS[r["level"]]
		"cloth":
			return CLOTHES[r["level"]]
		"boat":
			return BOATS[r["level"]]
		"weapon":
			return WEAPONS[r["id"]]["name"]
		"gadget":
			return "Jet Paketi"
	var g: Dictionary = r.get("gives", {})
	if g.size() > 0:
		return ITEMS[g.keys()[0]]["name"]
	return r["id"]

static func item_name(id: String) -> String:
	if ITEMS.has(id):
		return ITEMS[id]["name"]
	return id

static func building_name(id: String) -> String:
	var r := recipe(id)
	return r.get("name", id)

# yaratığın yediği yemler, en iyiden başlayarak
static func foods_for(kind: String) -> Array:
	var a := []
	var info: Dictionary = ANIMALS[kind]
	if info.has("yem"):
		a.append(info["yem"])
	a.append("ozel_yem")
	for f in info.get("eats", []):
		a.append(f)
	return a

# yaratığın sevdiği yem için puan
static func food_value(kind: String, food: String) -> int:
	if food == ANIMALS[kind].get("yem", ""):
		return 6
	if food == "ozel_yem":
		return 4
	var eats: Array = ANIMALS[kind].get("eats", [])
	if eats.is_empty() or not eats.has(food):
		return 0
	return 2 if eats[0] == food else 1

# Takas yapan NPC'ler. offers: ver -> al. era: o çağdan itibaren görünür.
const TRADERS = [
	{"id": "tuccar", "name": "Gezgin Tüccar Kerem", "pos": Vector2(-12, 92), "look": [Color(0.55, 0.25, 0.2), Color(0.85, 0.7, 0.3)],
		"hello": "Selam yabancı! Adada ne bulursan getir, işine yarayacak bir şeyle değiştireyim.",
		"offers": [
			{"give": {"lif": 10}, "get": {"deri": 2}, "era": 0},
			{"give": {"deri": 3}, "get": {"ozel_yem": 1}, "era": 0},
			{"give": {"odun": 10}, "get": {"testi": 1}, "era": 0},
			{"give": {"hindistan": 4}, "get": {"su": 2}, "era": 0},
			{"give": {"tas": 15}, "get": {"cakmak": 3}, "era": 0},
			{"give": {"cilek": 10}, "get": {"pismis": 3}, "era": 0},
			{"give": {"kum": 10}, "get": {"cam": 2}, "era": 2},
			{"give": {"plastik": 4}, "get": {"tel": 6}, "era": 4},
		]},
	{"id": "demirci", "name": "Demirci Usta Halil", "pos": Vector2(-44, -10), "look": [Color(0.3, 0.3, 0.32), Color(0.5, 0.3, 0.15)],
		"hello": "Dağlardan cevher getir evlat, ocağım hep sıcak.",
		"offers": [
			{"give": {"tas": 20}, "get": {"bakir": 2}, "era": 0},
			{"give": {"bakir": 4}, "get": {"kalay": 2}, "era": 1},
			{"give": {"tunc": 2}, "get": {"demir_cevher": 3}, "era": 1},
			{"give": {"komur": 6}, "get": {"demir": 2}, "era": 2},
			{"give": {"demir": 4}, "get": {"altin_cevher": 2}, "era": 2},
			{"give": {"demir": 3, "komur": 3}, "get": {"celik": 2}, "era": 3},
			{"give": {"celik": 2}, "get": {"mermi": 15}, "era": 3},
			{"give": {"altin": 2}, "get": {"titanyum": 1}, "era": 4},
		]},
	{"id": "sifaci", "name": "Şifacı Nene", "pos": Vector2(46, 46), "look": [Color(0.4, 0.55, 0.35), Color(0.9, 0.9, 0.85)],
		"hello": "Yaralısın yavrum. Otlarımdan merhem yaparım, sen de bana meyve getir.",
		"offers": [
			{"give": {"cilek": 6, "lif": 4}, "get": {"sifa": 1}, "era": 0},
			{"give": {"uyku": 6}, "get": {"sifa": 1}, "era": 0},
			{"give": {"et": 4}, "get": {"pismis": 4}, "era": 0},
			{"give": {"kil": 4}, "get": {"testi": 2}, "era": 0},
			{"give": {"deri": 4}, "get": {"sifa": 2}, "era": 1},
		]},
	{"id": "bakici", "name": "Hayvan Bakıcısı Elif", "pos": Vector2(18, -40), "look": [Color(0.3, 0.45, 0.25), Color(0.6, 0.4, 0.2)],
		"hello": "Dinozorlar korkunç değil, sadece aç! Evcilleştirmek için ne lazımsa bende.",
		"offers": [
			{"give": {"cilek": 8}, "get": {"ot_yemi": 2}, "era": 0},
			{"give": {"et": 6}, "get": {"et_yemi": 2}, "era": 0},
			{"give": {"deri": 6}, "get": {"uyku": 8}, "era": 0},
			{"give": {"deri": 10, "et": 10}, "get": {"dev_yemi": 2}, "era": 1},
			{"give": {"ok": 6, "uyku": 4}, "get": {"narko_ok": 6}, "era": 1},
			{"give": {"celik": 1, "uyku": 6}, "get": {"dart": 6}, "era": 4},
		]},
	{"id": "mucit", "name": "Mucit Tesla Ayşe", "pos": Vector2(172, 182), "look": [Color(0.85, 0.85, 0.9), Color(0.3, 0.6, 0.9)],
		"hello": "Bu adaya teknoloji için geldim. Alfa dişi getirene harikalar veririm!",
		"offers": [
			{"give": {"kuvars": 4}, "get": {"silikon": 2}, "era": 4},
			{"give": {"alfa_dis": 1}, "get": {"devre": 2}, "era": 4},
			{"give": {"alfa_dis": 2}, "get": {"plazma": 1}, "era": 6},
			{"give": {"uranyum": 3}, "get": {"pil": 30}, "era": 5},
			{"give": {"titanyum": 3}, "get": {"altin": 2}, "era": 5},
		]},
]
