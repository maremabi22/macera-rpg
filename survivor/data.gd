extends RefCounted
# Oyunun bütün sabit bilgileri: çağlar, eşyalar, kaynaklar, yaratıklar, tarifler.

const ERAS = [
	{"name": "Taş Çağı", "goal": "ocak", "color": Color(0.78, 0.72, 0.6)},
	{"name": "Tunç Çağı", "goal": "demirhane", "color": Color(0.9, 0.62, 0.3)},
	{"name": "Demir Çağı", "goal": "fabrika", "color": Color(0.65, 0.68, 0.72)},
	{"name": "Sanayi Çağı", "goal": "jenerator", "color": Color(0.75, 0.45, 0.35)},
	{"name": "Elektrik Çağı", "goal": "laboratuvar", "color": Color(1.0, 0.9, 0.3)},
	{"name": "Bilgi Çağı", "goal": "rampa", "color": Color(0.4, 0.85, 1.0)},
	{"name": "Uzay Çağı", "goal": "roket", "color": Color(0.8, 0.6, 1.0)},
]

const TOOLS = ["Çıplak El", "Taş Balta", "Tunç Kazma", "Demir Kazma", "Çelik Matkap", "Elektrikli Matkap", "Lazer Kesici"]
const CLOTHES = ["Çıplak", "Yaprak Giysi", "Deri Giysi", "İş Tulumu", "Uzay Giysisi"]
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
	"cilek": {"name": "Çilek", "color": Color(0.9, 0.15, 0.2), "food": 8, "water": 3},
	"hindistan": {"name": "Hindistan Cevizi", "color": Color(0.5, 0.35, 0.2), "food": 6, "water": 18},
	"et": {"name": "Çiğ Et", "color": Color(0.85, 0.3, 0.3), "food": 10, "hp": -5},
	"pismis": {"name": "Pişmiş Et", "color": Color(0.6, 0.3, 0.15), "food": 35, "hp": 5},
	"deri": {"name": "Deri", "color": Color(0.6, 0.45, 0.3)},
	"testi": {"name": "Boş Testi", "color": Color(0.7, 0.45, 0.3)},
	"su": {"name": "Su Testisi", "color": Color(0.3, 0.6, 0.95), "water": 40, "returns": "testi"},
	"bakir": {"name": "Bakır Cevheri", "color": Color(0.85, 0.5, 0.3)},
	"kalay": {"name": "Kalay Cevheri", "color": Color(0.75, 0.78, 0.8)},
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
	"yakit": {"name": "Roket Yakıtı", "color": Color(1.0, 0.5, 0.1)},
}

# Toplanabilir kaynaklar. tier: kırmak için gereken alet seviyesi.
const RES = {
	"cakil": {"name": "Çakıl Taşları", "tier": 0, "hp": 1, "drops": {"tas": [1, 2]}, "respawn": 45},
	"dal": {"name": "Kuru Dallar", "tier": 0, "hp": 1, "drops": {"dal": [1, 3]}, "respawn": 45},
	"ot": {"name": "Uzun Otlar", "tier": 0, "hp": 1, "drops": {"lif": [2, 3]}, "respawn": 40},
	"cali": {"name": "Çilek Çalısı", "tier": 0, "hp": 1, "drops": {"cilek": [2, 3]}, "respawn": 70},
	"kil": {"name": "Kil Yatağı", "tier": 0, "hp": 2, "drops": {"kil": [2, 3]}, "respawn": 50},
	"cakmak": {"name": "Çakmaktaşı", "tier": 0, "hp": 2, "drops": {"cakmak": [1, 1], "tas": [0, 1]}, "respawn": 60},
	"agac": {"name": "Ağaç", "tier": 1, "hp": 4, "drops": {"odun": [2, 4], "dal": [0, 1]}, "respawn": 100},
	"palmiye": {"name": "Palmiye", "tier": 1, "hp": 3, "drops": {"odun": [1, 3], "hindistan": [1, 2]}, "respawn": 100},
	"kaya": {"name": "Kaya", "tier": 1, "hp": 5, "drops": {"tas": [3, 5], "cakmak": [0, 1]}, "respawn": 100},
	"kum": {"name": "Kum Tepeciği", "tier": 1, "hp": 2, "drops": {"kum": [2, 3]}, "respawn": 60},
	"bakir": {"name": "Bakır Damarı", "tier": 1, "hp": 5, "drops": {"bakir": [1, 2]}, "respawn": 80},
	"kalay": {"name": "Kalay Damarı", "tier": 1, "hp": 5, "drops": {"kalay": [1, 2]}, "respawn": 80},
	"demir": {"name": "Demir Damarı", "tier": 2, "hp": 6, "drops": {"demir_cevher": [1, 2]}, "respawn": 90},
	"komur": {"name": "Kömür Damarı", "tier": 2, "hp": 5, "drops": {"komur": [1, 3]}, "respawn": 90},
	"petrol": {"name": "Petrol Sızıntısı", "tier": 4, "hp": 4, "drops": {"petrol": [1, 2]}, "respawn": 90},
	"kuvars": {"name": "Kuvars Kristali", "tier": 4, "hp": 6, "drops": {"kuvars": [1, 2]}, "respawn": 100},
	"titanyum": {"name": "Titanyum Damarı", "tier": 5, "hp": 7, "drops": {"titanyum": [1, 2]}, "respawn": 110},
	"uranyum": {"name": "Uranyum Kristali", "tier": 6, "hp": 8, "drops": {"uranyum": [1, 1]}, "respawn": 120},
}

# Yaratıklar. mood: kac (kaçar), sakin (vurulunca saldırır), vahsi (görünce saldırır)
# tame: evcilleştirmek için kaç kez beslenmeli ve ne yer
const ANIMALS = {
	"tavsan": {"name": "Tavşan", "hp": 12, "dmg": 0, "speed": 5.5, "mood": "kac", "size": 0.5,
		"drops": {"et": [1, 1], "deri": [0, 1]}, "xp": 6},
	"yengec": {"name": "Yengeç", "hp": 10, "dmg": 3, "speed": 2.5, "mood": "sakin", "size": 0.5,
		"drops": {"et": [1, 1]}, "xp": 5},
	"domuz": {"name": "Yaban Domuzu", "hp": 35, "dmg": 7, "speed": 4.5, "mood": "sakin", "size": 0.9,
		"drops": {"et": [2, 3], "deri": [1, 2]}, "xp": 18, "tame": 4, "eats": "cilek"},
	"dodo": {"name": "Tombul Kuş", "hp": 20, "dmg": 0, "speed": 2.8, "mood": "kac", "size": 0.7,
		"drops": {"et": [1, 2], "lif": [1, 2]}, "xp": 8, "tame": 2, "eats": "cilek"},
	"otcul": {"name": "Uzun Boyunlu Otçul", "hp": 120, "dmg": 14, "speed": 3.5, "mood": "sakin", "size": 2.2,
		"drops": {"et": [4, 6], "deri": [3, 5]}, "xp": 60, "tame": 6, "eats": "cilek"},
	"yirtici": {"name": "Yırtıcı Kertenkele", "hp": 55, "dmg": 11, "speed": 6.8, "mood": "vahsi", "size": 1.0,
		"drops": {"et": [2, 3], "deri": [2, 3]}, "xp": 35, "tame": 5, "eats": "pismis"},
	"dev": {"name": "Dev Kral Kertenkele", "hp": 400, "dmg": 30, "speed": 5.0, "mood": "vahsi", "size": 3.2,
		"drops": {"et": [10, 14], "deri": [8, 10]}, "xp": 300, "tame": 10, "eats": "pismis"},
}

# kind: tool / cloth / boat / build / item
# station: yakınında olunması gereken bina
const RECIPES = [
	# --- Taş Çağı ---
	{"id": "tas_balta", "kind": "tool", "level": 1, "era": 0, "needs": {"tas": 3, "dal": 2, "lif": 2}, "desc": "Ağaç keser, kaya kırar."},
	{"id": "yaprak_giysi", "kind": "cloth", "level": 1, "era": 0, "needs": {"lif": 8}, "desc": "Çıplaklıktan kurtarır, gece daha az üşürsün."},
	{"id": "ates", "kind": "build", "name": "Kamp Ateşi", "era": 0, "needs": {"dal": 5, "tas": 4, "cakmak": 1}, "desc": "Isıtır, et pişirir, gece aydınlatır."},
	{"id": "pismis", "kind": "item", "era": 0, "station": "ates", "needs": {"et": 1}, "gives": {"pismis": 1}, "desc": "Ateşte pişir: çok daha doyurucu."},
	{"id": "testi", "kind": "item", "era": 0, "station": "ates", "needs": {"kil": 2}, "gives": {"testi": 1}, "desc": "Göl suyunu doldurup yanında taşı."},
	{"id": "sal", "kind": "boat", "level": 1, "era": 0, "needs": {"odun": 10, "lif": 8}, "desc": "Denize açılıp küçük adalara gidebilirsin."},
	{"id": "kulube", "kind": "build", "name": "Kulübe", "era": 0, "needs": {"odun": 16, "lif": 10, "tas": 6}, "desc": "Uyuyup geceyi atlatırsın. Bayılınca burada uyanırsın."},
	{"id": "ocak", "kind": "build", "name": "Ergitme Ocağı", "era": 0, "needs": {"tas": 14, "kil": 8, "odun": 6}, "desc": "Maden eritir. ÇAĞ HEDEFİ: Tunç Çağı'na geçirir."},
	# --- Tunç Çağı ---
	{"id": "tunc", "kind": "item", "era": 1, "station": "ocak", "needs": {"bakir": 2, "kalay": 1, "odun": 1}, "gives": {"tunc": 1}, "desc": "Bakır ve kalayı erit."},
	{"id": "tunc_kazma", "kind": "tool", "level": 2, "era": 1, "needs": {"tunc": 3, "odun": 2, "deri": 1}, "desc": "Demir ve kömür kazar."},
	{"id": "deri_giysi", "kind": "cloth", "level": 2, "era": 1, "needs": {"deri": 5, "lif": 4}, "desc": "Geceleri hiç üşümezsin, hasar azalır."},
	{"id": "duvar", "kind": "build", "name": "Ahşap Çit", "era": 1, "needs": {"odun": 6}, "desc": "Üssünü yaratıklardan koru."},
	{"id": "demirhane", "kind": "build", "name": "Demirhane", "era": 1, "needs": {"tunc": 6, "tas": 16, "kil": 10, "odun": 8}, "desc": "Güçlü aletler döver. ÇAĞ HEDEFİ: Demir Çağı."},
	# --- Demir Çağı ---
	{"id": "demir", "kind": "item", "era": 2, "station": "ocak", "needs": {"demir_cevher": 2, "komur": 1}, "gives": {"demir": 1}, "desc": "Demir cevherini erit."},
	{"id": "cam", "kind": "item", "era": 2, "station": "ocak", "needs": {"kum": 3, "komur": 1}, "gives": {"cam": 1}, "desc": "Kumu eritip cam yap."},
	{"id": "demir_kazma", "kind": "tool", "level": 3, "era": 2, "station": "demirhane", "needs": {"demir": 4, "odun": 2, "tunc": 1}, "desc": "Daha hızlı kazar, daha sert vurur."},
	{"id": "fabrika", "kind": "build", "name": "Buhar Fabrikası", "era": 2, "needs": {"demir": 12, "tas": 15, "cam": 4, "komur": 6, "odun": 10}, "desc": "Buhar gücüyle üretim. ÇAĞ HEDEFİ: Sanayi Çağı."},
	# --- Sanayi Çağı ---
	{"id": "celik", "kind": "item", "era": 3, "station": "fabrika", "needs": {"demir": 2, "komur": 2}, "gives": {"celik": 1}, "desc": "Demiri kömürle çeliğe çevir."},
	{"id": "celik_matkap", "kind": "tool", "level": 4, "era": 3, "station": "demirhane", "needs": {"celik": 5, "tunc": 2, "odun": 2}, "desc": "Petrol ve kuvars çıkarır."},
	{"id": "motorlu_tekne", "kind": "boat", "level": 2, "era": 3, "station": "fabrika", "needs": {"celik": 6, "odun": 8, "komur": 4}, "desc": "Denizde çok daha hızlı gidersin."},
	{"id": "is_tulumu", "kind": "cloth", "level": 3, "era": 3, "station": "fabrika", "needs": {"deri": 4, "lif": 10, "celik": 1}, "desc": "Sağlam iş kıyafeti, hasarı azaltır."},
	{"id": "jenerator", "kind": "build", "name": "Jeneratör", "era": 3, "needs": {"celik": 8, "bakir": 6, "komur": 6, "petrol": 4}, "desc": "Elektrik üretir. ÇAĞ HEDEFİ: Elektrik Çağı."},
	# --- Elektrik Çağı ---
	{"id": "tel", "kind": "item", "era": 4, "station": "fabrika", "needs": {"bakir": 2}, "gives": {"tel": 3}, "desc": "Bakırı tel yap."},
	{"id": "plastik", "kind": "item", "era": 4, "station": "fabrika", "needs": {"petrol": 2}, "gives": {"plastik": 2}, "desc": "Petrolden plastik."},
	{"id": "silikon", "kind": "item", "era": 4, "station": "jenerator", "needs": {"kuvars": 2, "komur": 1}, "gives": {"silikon": 1}, "desc": "Elektrik fırınında kuvarsı arıt."},
	{"id": "elektrikli_matkap", "kind": "tool", "level": 5, "era": 4, "station": "fabrika", "needs": {"celik": 4, "tel": 6, "plastik": 3}, "desc": "Titanyum deler."},
	{"id": "lamba", "kind": "build", "name": "Sokak Lambası", "era": 4, "needs": {"celik": 2, "tel": 2, "cam": 1}, "desc": "Üssünü geceleri aydınlatır."},
	{"id": "laboratuvar", "kind": "build", "name": "Laboratuvar", "era": 4, "needs": {"cam": 8, "tel": 8, "plastik": 6, "celik": 8}, "desc": "Bilim ve bilgisayar. ÇAĞ HEDEFİ: Bilgi Çağı."},
	# --- Bilgi Çağı ---
	{"id": "devre", "kind": "item", "era": 5, "station": "laboratuvar", "needs": {"silikon": 2, "tel": 2, "plastik": 1}, "gives": {"devre": 1}, "desc": "Bilgisayar çipi."},
	{"id": "lazer", "kind": "tool", "level": 6, "era": 5, "station": "laboratuvar", "needs": {"devre": 3, "titanyum": 4, "cam": 2}, "desc": "Uranyum keser, her şeyi eritir."},
	{"id": "uzay_giysisi", "kind": "cloth", "level": 4, "era": 5, "station": "laboratuvar", "needs": {"plastik": 4, "titanyum": 3, "devre": 2, "cam": 2}, "desc": "Uzaya çıkmak için şart."},
	{"id": "rampa", "kind": "build", "name": "Fırlatma Rampası", "era": 5, "needs": {"celik": 20, "titanyum": 8, "devre": 6, "tas": 20}, "desc": "Roketin yeri. ÇAĞ HEDEFİ: Uzay Çağı."},
	# --- Uzay Çağı ---
	{"id": "yakit", "kind": "item", "era": 6, "station": "laboratuvar", "needs": {"uranyum": 2, "petrol": 2}, "gives": {"yakit": 1}, "desc": "Nükleer roket yakıtı."},
	{"id": "roket", "kind": "build", "name": "Roket", "era": 6, "station": "rampa", "needs": {"titanyum": 12, "devre": 8, "yakit": 5, "celik": 10}, "desc": "SON HEDEF: Adadan uzaya fırla!"},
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
