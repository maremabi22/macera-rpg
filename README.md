# Macera RPG

Android için yapılmış, yukarıdan çapraz kameralı bir 3D aksiyon RPG oyunu. Godot 4.3 ile yazıldı.

## 1. adımda olanlar
- Erkek veya kız karakter seçimi ve isim
- Yeşil Çayır bölgesi: köy, ağaçlar, yollar
- Sol tarafta joystick, sağda Saldır tuşu
- Yaratıklar: Sümük, Yabani Tavşan, Mantar Adam, Taş Kaplumbağa (Sv. 1–10) ve nadir Elit yaratıklar
- EXP ve seviye sistemi, kritik vuruşlar
- Otomatik kayıt

## Dosyalar
- `main.gd`: dünya, kamera, menü, savaş kuralları, kayıt
- `hero.gd`: oyuncu karakteri
- `monster.gd`: yaratıklar
- `overlay.gd`: ekrandaki barlar, yazılar, joystick, saldırı ve yetenek tuşları
- `items.gd`: eşya üretme ve nadirlik
- `item_slot.gd`: çantadaki tek kutucuk
- `bag.gd`: çanta ekranı
- `fade.gdshader`: karakterin önündeki ağaçları şeffaflaştırır
- `test/shot.gd`: otomatik ekran görüntüsü testi

## 2. adımda olanlar
- 7 eşya bölmesi, 5 nadirlik (Sıradan, Sağlam, Nadir, Destansı, Efsanevi)
- Yaratıklar eşya düşürür; çanta ekranında giy, çıkar, at
- Giyilen eşyalar karakterin üstünde görünür

## Yetenekler ve mana
- Dönen Kılıç (Sv. 3), Atılma (Sv. 6), Yer Sarsıntısı (Sv. 10)
- Kız ve erkek aynı yeteneklere sahip; yetenekler mana harcar

## Sıradaki adımlar
3. Yeni bölgeler, zindanlar, boss'lar
4. Altın ve dükkân, evcil hayvan, görevler
