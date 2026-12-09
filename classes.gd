extends RefCounted
class_name Classes
## Karakter sınıfları: başlangıç statları, saldırı tarzı ve yetenekler.

const LIST := ["savasci", "buyucu", "suikastci", "destek"]
const ATTRS := ["guc", "cev", "zeka", "day"]
const ATTR_NAMES := {"guc": "Güç", "cev": "Çeviklik", "zeka": "Zeka", "day": "Dayanıklılık"}
const ATTR_INFO := {
	"guc": "Savaşçının saldırısı, biraz savunma",
	"cev": "Suikastçının saldırısı, kritik, hız",
	"zeka": "Büyücü ve Destek saldırısı, mana",
	"day": "Can ve savunma",
}
const POINTS_PER_LEVEL := 3

const DATA := {
	"savasci": {
		"name": "Savaşçı", "col": Color("#e0574a"),
		"desc": "Kılıçla yakından dövüşür. Canı ve savunması yüksek.",
		"main": "guc", "base": {"guc": 8, "cev": 4, "zeka": 2, "day": 8}, "grow": {"guc": 1.5, "day": 1},
		"ranged": false, "atk_cd": 0.55, "swing": 0.35, "hit_mult": 1.0, "reach": 2.2,
		"skills": [
			{"id": "spin", "name": "Dönen Kılıç", "lvl": 3, "mana": 20.0, "cd": 5.0},
			{"id": "dash", "name": "Atılma", "lvl": 6, "mana": 15.0, "cd": 6.0},
			{"id": "slam", "name": "Yer Sarsıntısı", "lvl": 10, "mana": 35.0, "cd": 12.0},
		],
	},
	"buyucu": {
		"name": "Büyücü", "col": Color("#8a6cff"),
		"desc": "Asasıyla uzaktan büyü atar. Güçlü ama canı az.",
		"main": "zeka", "base": {"guc": 2, "cev": 3, "zeka": 10, "day": 4}, "grow": {"zeka": 1.5},
		"ranged": true, "atk_cd": 0.75, "swing": 0.35, "hit_mult": 1.3, "reach": 10.0,
		"bolt": Color("#7fd0ff"),
		"skills": [
			{"id": "fire", "name": "Ateş Topu", "lvl": 3, "mana": 18.0, "cd": 3.0},
			{"id": "ice", "name": "Buz Halkası", "lvl": 6, "mana": 25.0, "cd": 9.0},
			{"id": "meteor", "name": "Meteor Yağmuru", "lvl": 10, "mana": 45.0, "cd": 14.0},
		],
	},
	"suikastci": {
		"name": "Suikastçı", "col": Color("#4fd1a0"),
		"desc": "İki hançerle çok hızlı vurur. Kritik vuruşları güçlü.",
		"main": "cev", "base": {"guc": 5, "cev": 10, "zeka": 2, "day": 4}, "grow": {"cev": 1.5},
		"ranged": false, "atk_cd": 0.36, "swing": 0.24, "hit_mult": 0.65, "reach": 1.9,
		"skills": [
			{"id": "shadow", "name": "Gölge Adımı", "lvl": 3, "mana": 15.0, "cd": 5.0},
			{"id": "knives", "name": "Bıçak Yelpazesi", "lvl": 6, "mana": 18.0, "cd": 6.0},
			{"id": "stealth", "name": "Gölge Pelerini", "lvl": 10, "mana": 30.0, "cd": 15.0},
		],
	},
	"destek": {
		"name": "Destek", "col": Color("#ffd35a"),
		"desc": "Uzaktan ışık atar, vurdukça kendini iyileştirir. Kalkan ve şifa büyüleri var.",
		"main": "zeka", "base": {"guc": 3, "cev": 4, "zeka": 7, "day": 7}, "grow": {"zeka": 1, "day": 1},
		"ranged": true, "atk_cd": 0.7, "swing": 0.35, "hit_mult": 0.95, "reach": 9.0,
		"bolt": Color("#ffe28a"), "hit_heal": 0.02,
		"skills": [
			{"id": "heal", "name": "Şifa Işığı", "lvl": 3, "mana": 25.0, "cd": 8.0},
			{"id": "shield", "name": "Kutsal Kalkan", "lvl": 6, "mana": 30.0, "cd": 15.0},
			{"id": "holy", "name": "Kutsal Patlama", "lvl": 10, "mana": 40.0, "cd": 12.0},
		],
	},
}

## Suikastçı'nın ikinci yolu: Okçu (yay ile uzaktan vurur). Skill sayfasından seçilir.
const PATHS := {"suikastci": [["", "Gölge Yolu", "İki hançerle yakın dövüş"], ["okcu", "Okçu Yolu", "Yayla uzaktan atış"]]}
const OKCU := {
	"name": "Okçu", "col": Color("#7fd36a"),
	"desc": "Suikastçı'nın okçu yolu: yayla uzaktan hızlı ok atar.",
	"main": "cev", "base": {"guc": 5, "cev": 10, "zeka": 2, "day": 4}, "grow": {"cev": 1.5},
	"ranged": true, "arrow": true, "atk_cd": 0.55, "swing": 0.3, "hit_mult": 0.85, "reach": 11.0,
	"bolt": Color("#e8f0ff"),
	"skills": [
		{"id": "pierce", "name": "Delici Ok", "lvl": 3, "mana": 15.0, "cd": 4.0},
		{"id": "leap", "name": "Geri Sıçrama", "lvl": 6, "mana": 18.0, "cd": 8.0},
		{"id": "rain", "name": "Ok Yağmuru", "lvl": 10, "mana": 35.0, "cd": 13.0},
	],
}
const SKILL_INFO := {
	"spin": "Etrafındaki herkese dönerek vurur.", "dash": "İleri atılır, yolundakilere vurur.",
	"slam": "Zıplayıp yere vurur: çevreye hasar ve sersemletme.", "fire": "Hedefe uçan, çarpınca patlayan ateş topu.",
	"ice": "Etrafındakileri vurur ve dondurur.", "meteor": "Hedef bölgeye 5 meteor düşürür.",
	"shadow": "Hedefin arkasına ışınlanır, kritik vurur.", "knives": "Önüne yelpaze gibi 5 bıçak fırlatır.",
	"stealth": "Görünmez olur; sonraki vuruşu 3 kat.", "heal": "Canının bir kısmını doldurur.",
	"shield": "Bir süre aldığın hasarı azaltır.", "holy": "Çevreye ışık patlaması: hasar, sersemletme, şifa.",
	"pierce": "Önündeki sıradaki bütün canavarları delip geçen ok.", "leap": "Geriye sıçrar, eski yerine patlayan tuzak bırakır.",
	"rain": "Hedef bölgeye 2 saniye boyunca gökten ok yağdırır.",
}
const SKILL_MAX := 10        # bir yeteneğe en fazla puan
const SKILL_PWR := 0.08      # puan başına güç artışı
const SKILL_CDR := 0.03      # puan başına bekleme azalması

# silah isimleri: Sv. 1-3, 4-6, 7+ ve efsanevi
const WEAPON_NAMES := {
	"savasci": ["Tahta Kılıç", "Demir Kılıç", "Çelik Kılıç", "Güneş Kılıcı"],
	"buyucu": ["Tahta Asa", "Kristal Asa", "Yıldız Asası", "Ejder Asası"],
	"suikastci": ["Paslı Hançerler", "Çelik Hançerler", "Gölge Hançerleri", "Gece Hançerleri"],
	"destek": ["Söğüt Değnek", "Gümüş Değnek", "Işık Değneği", "Anka Değneği"],
	"okcu": ["Avcı Yayı", "Gürgen Yayı", "Ay Yayı", "Kartal Kanadı"],
}


static func get_data(cls: String, path := "") -> Dictionary:
	if cls == "suikastci" and path == "okcu":
		return OKCU
	return DATA.get(cls, DATA["savasci"])
