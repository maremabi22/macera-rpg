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
- `classes.gd`: sınıflar, statlar ve yetenek listeleri
- `shop.gd`: dükkân ekranı
- `quests.gd`: görev listesi
- `quest_ui.gd`: görev verenle konuşma penceresi
- `pet.gd`: evcil hayvanlar
- `item_slot.gd`: çantadaki tek kutucuk
- `bag.gd`: çanta ekranı
- `map_draw.gd`: harita çizimi (mini ve büyük harita)
- `map.gd`: büyük harita ekranı
- `fade.gdshader`: karakterin önündeki ağaçları şeffaflaştırır
- `test/shot.gd`: otomatik ekran görüntüsü testi

## 2. adımda olanlar
- 7 eşya bölmesi, 5 nadirlik (Sıradan, Sağlam, Nadir, Destansı, Efsanevi)
- Yaratıklar eşya düşürür; çanta ekranında giy, çıkar, at
- Giyilen eşyalar karakterin üstünde görünür

## Yetenekler ve mana
- Dönen Kılıç (Sv. 3), Atılma (Sv. 6), Yer Sarsıntısı (Sv. 10)
- Kız ve erkek aynı yeteneklere sahip; yetenekler mana harcar

## Haritalar
- İki bölge: Yeşil Çayır (Sv. 1–10) ve Karanlık Orman (Sv. 10–20)
- Bölgeler arasında teleport kapısı; erken girişte uyarı
- Ormanda yeni yaratıklar: Gri Kurt, Dev Örümcek, Zehirli Mantar
- Sağ üstte mini harita; dokununca (ya da M tuşu) büyük harita açılır

## Zindanlar ve boss'lar
- Sümük Mağarası (Sv. 5–8): girişi Yeşil Çayır'da köyün doğu yolunun sonunda. Boss: Sümük Kral
- Örümcek Yuvası (Sv. 15–18): girişi Karanlık Orman'da kuzeydoğu yolunun sonunda. Boss: Örümcek Kraliçe
- Zindanda 4 oda var. Yaratıklar ölünce geri gelmez. Son odada boss bekler
- Boss'lar yere kırmızı/yeşil uyarı dairesi açar; daire dolmadan dışına çık
- Boss canı yarıya ve çeyreğe inince yardımcı yaratık çağırır
- Boss yenilince en az Nadir 3 eşya düşer ve çıkış kapısı açılır

## Sınıflar ve statlar
- 4 sınıf: Savaşçı (kılıç), Büyücü (asa, uzaktan), Suikastçı (iki hançer, hızlı), Destek (değnek, uzaktan, iyileştirir)
- Her sınıfın 3 yeteneği var (Sv. 3, 6, 10):
  - Savaşçı: Dönen Kılıç, Atılma, Yer Sarsıntısı
  - Büyücü: Ateş Topu, Buz Halkası, Meteor Yağmuru
  - Suikastçı: Gölge Adımı, Bıçak Yelpazesi, Gölge Pelerini
  - Destek: Şifa Işığı, Kutsal Kalkan, Kutsal Patlama
- 4 stat: Güç, Çeviklik, Zeka, Dayanıklılık. Her seviyede 3 puan; çantadaki Statlar bölümünden dağıtılır
- Eski kayıtlar Savaşçı olarak açılır

## Altın ve dükkân
- Yaratıklar ölünce altın verir (elit 4 kat, boss çok)
- Köy meydanında ve ormandaki kampta Tüccar var; yanına gidince "Dükkân" tuşu çıkar
- Satın al: Can İksiri, Mana İksiri, Işınlanma Parşömeni ve seviye atladıkça yenilenen 6 eşya
- Sat: çantadaki eşyalar; "Sıradanların hepsini sat" tuşu
- Sol tarafta iksir ve parşömen tuşları (klavyede Q, E, R)

## Görevler
- Köyde Muhtar, ormandaki kampta Avcı görev verir; yeni görev varsa üstünde sarı "!" çıkar
- 13 görevlik hikaye: tüccarla tanış, sümük avı, tavşan kürkü, mantar sporu, Sümük Kral,
  taş kaplumbağalar, ormana yolculuk, kurtlar, örümcek ipeği, zehir bezesi, elitler, Örümcek Kraliçe, köye dönüş
- Görev türleri: yaratık avlama, malzeme toplama, boss yenme, bölgeye gitme, biriyle konuşma
- Muhtar ve Avcı ayrıca her zaman tekrarlanabilen av görevleri verir
- Aktif görevler sol üstte, can kutusunun altında görünür

## Evcil hayvanlar
- Tüccarın "Evcil Hayvan" sekmesinden alınır; bir tanesi yanında gezer
- Kedi (250 altın): hızlı saldırır
- Baykuş (400 altın): yerdeki eşyaları toplar, arada gagalar
- Peri (1000 altın, Sv. 5): birkaç saniyede bir canını doldurur
- Ejderha Yavrusu (2500 altın, Sv. 10): patlayan ateş topu atar
- Evcil hayvan sen yaratık yendikçe seviye atlar (en fazla senin seviyen kadar)

## Sıradaki adımlar
- Ses ve müzik

## Karakter görünüşleri (v2.0)
- Karakterler artık hazır 3D modeller: **KayKit Adventurers** (Kay Lousberg, CC0 — ücretsiz, izin gerekmez). Lisans: `models/KAYKIT_LICENSE.txt`.
- Savaşçı = şövalye, Büyücü = sivri şapkalı büyücü, Suikastçı = koyu-kızıl haydut, Destek = beyaz-altın cüppeli rahip.
- Kız karakterler kız kafasıyla, erkekler erkek kafasıyla gelir.
- **Nadirliğe göre silah şekli:** silahın nadirliği arttıkça elindeki eşya değişir (ör. Savaşçı: kılıç → kılıç+kalkan → balta+kalkan → arma kalkanı → iki elli efsanevi kılıç).
- Kask giyince kask (Suikastçıda kapüşon), zırh giyince pelerin görünür; nadirlik rengine boyanır, efsanevi eşyalar altın renginde parlar.
- Gerçek animasyonlar: koşma, sınıfa göre saldırı, dönme, atılma, büyü, ölüm, sevinç.

## Kanatlar ve aura (v2.1)
- **Kanat Ustası** köyde, kuyunun doğusunda durur. Kanatlar zor kazanılır: seviye şartı + uzun bir görev zinciri + pahalı ödeme.

| Kanat | Seviye | Görevler | Ücret | Bonus |
|---|---|---|---|---|
| Tüy Kanat | 10 | 15 Büyülü Yele (kurt, %30 düşer), 3 elit | 2.500 | hız +%5, atılma +%10 |
| Melek Kanadı | 13 | 20 Işık İpeği (örümcek, %25), 6 elit, 2× Sümük Kral | 7.000 | hız +%9, atılma +%20 |
| Ejderha Kanadı | 16 | 3× Örümcek Kraliçe, 15 Ejder Zehri (zehirli mantar, %25), 10 elit | 15.000 | hız +%13, atılma +%30 |
| Efsanevi Kanat | 20 | 150 yaratık (seviyene yakın), 15 elit, 5× Örümcek Kraliçe | 30.000 | hız +%18, atılma +%45 |

- **Aura** seviyeyle gelir: Sv.10 mavi, Sv.15 mor, Sv.20 altın, Sv.30 kızıl. Ayağın altında dönen ışık halkası ve yükselen ışık parçacıkları.
- Kanat ve aura çantadaki istatistik bölümünde de görünür.

## Ses ve müzik (v2.2)
- Bölgeye göre müzik: menü, çayır/köy (iki parça sırayla), orman, zindan; boss'a yaklaşınca boss müziği ve kükreme.
- Savaş sesleri (kılıç, hançer, büyü, vuruş, kritik, yaratık acısı ve ölümü, kahraman hasarı), yetenek sesleri, ödül sesleri (altın, eşya, seviye, görev, kanat), arayüz sesleri, adım sesi.
- Ortam sesleri: çayırda kuşlar, ormanda rüzgar, zindanda mağara uğultusu.
- **♪** düğmesi: müzik ve efekt sesi ayrı ayrı ayarlanır/kapatılır, ayar kaydedilir.
- Bütün sesler CC0; kaynaklar: `sounds/CREDITS.md`.

## Epik çevre (v2.3)
- **Zemin**: tek parça zemin shader'ı (ekran kartında çalışan boyama programı). Çimen tonları gürültüyle (noise) desenlenir; yollar yumuşak kenarlı ve çakıllı; köy meydanı arnavut kaldırımı; zindanda taş karo zemin.
- **Ağaçlar ve kayalar**: hazır 3D modeller (**KayKit Medieval Hexagon**, **KayKit Halloween Bits**, **KayKit Dungeon Remastered** — Kay Lousberg, CC0). Rüzgârda hafifçe sallanırlar, karakterin önüne gelince şeffaflaşırlar. Çimen tutamları dalgalanır.
- **Harita kenarı**: sık ağaç kuşağı, ağaçlı tepeler ve en dışta sisli dağlar.
- **Köy**: han, demirci, iki ev, kuyu, meydan fenerleri, fıçı/sandık süsleri; köyün dışında dönen yel değirmeni ve buğday tarlaları.
- **Karanlık Orman**: koyu çam ve kurumuş ağaçlar, çayıra giden yolda yanan fenerler, eski mezarlık ve mumlu sunak, taş halkanın ortasında parlayan rün dairesi, avcı kampında çadır.
- **Geçit kapıları**: taş kemer, içinde dönen girdap, yerde dönen rün dairesi, iki yanda ateş çanakları, üstte dönen kristal ve parıltılar. Her hedefin kendi rengi var (orman yeşil, çayır altın, mağara yeşil, yuva mor). Zindan kapıları kayalık tepenin içindeki mağara ağzında.
- **Zindan**: kaya duvarlar, fıçılar, sandıklar, boss odasında süslü sütunlar, mumlar ve altın hazine.
- **Ortam canlıları**: çayırda kelebekler, yerde gagalayıp yaklaşınca kaçan kuşlar ve gökten geçen kuş sürüsü; ormanda ateş böcekleri; zindanda toz zerreleri ve yarasalar.
- **Yaratıklar** daha detaylı: parlak sümükler, pembe kulaklı tavşanlar, kollu mantarlar, yeleli ve parlak gözlü kurtlar, eklemli bacaklı örümcekler, plakalı kaplumbağalar.
- Yeni dosyalar: `decor.gd` (model yerleştirme), `ambient.gd` (ortam canlıları), `ground.gdshader`, `fade_tex.gdshader`, `grass.gdshader`, `portal.gdshader`, `runes.gdshader`. Modeller: `models/world/` (lisanslar aynı klasörde).

## Ayarlar, görev okları, dükkân kaydırma (v2.4)
- **Ayarlar** (⚙ düğmesi; menüde sol üstte, oyunda çantanın solunda): müzik ve efekt sesi, **kamera uzaklığı** (Çok yakın → Çok uzak), **kamera açısı** (Alçak → Tepeden), **grafik** (Yüksek / Düşük: düşükte gölgeler ve çimenler kapanır, telefon daha az yorulur), **ekran sarsıntısı** (Açık / Kapalı). Ayarlar telefonda saklanır. Kamera varsayılan olarak eskisinden biraz daha uzakta.
- **Görev okları**: mini haritada (ve büyük haritada) aldığın görevin nerede tamamlanacağını küçük zıplayan bir ok gösterir. Hikaye görevi altın, av görevi mavi, kanat görevi mor. Hedef mini haritanın dışındaysa ok kenarda o yönü gösterir; hedef başka bölgedeyse oraya giden kapıyı gösterir.
- **Dükkân**: "Satın al" ve "Evcil Hayvan" listeleri artık parmakla yukarı aşağı kaydırılıyor. Kaydırırken yanlışlıkla satın alma olmaz.

## Online kayıt (v2.5)
- Kullanıcı adı + şifreyle hesap (e-posta gerekmez). Karakter kaydı otomatik olarak buluta (Supabase) gönderilir: oyun kaydedildikçe en sık 45 saniyede bir, oyundan çıkarken hemen.
- Yeni telefonda aynı hesapla giriş yapınca buluttaki karakter yüklenir. Telefonda başka bir karakter varsa hangisinin kalacağı sorulur.
- Menüde ve Ayarlar'da "☁ Online kayıt" düğmesi: giriş yap, hesap aç, şimdi kaydet, çıkış yap, hesabı sil.
- Kurulum: Supabase'de proje aç → `supabase.sql` dosyasını SQL Editor'de çalıştır → Authentication → Sign In / Providers → Email → "Confirm email" kapat → proje adresi ve "anon public" anahtarı `online.gd` içindeki `SUPABASE_URL` ve `ANON_KEY` satırlarına yazılır.
- Dosyalar: `online.gd` (sunucuyla konuşma), `account_ui.gd` (hesap penceresi), `supabase.sql` (tablo ve güvenlik kuralları), `test/online.gd` (sahte sunucuyla test).

## Denge ve gerçek eşya simgeleri (v3.1)
- **Avlanma alanları**: canavarlar artık haritaya rastgele dağılmıyor; her bölgede adı ve seviyesi yazan alanlar var (ör. "Sümük Çayırı Sv.1-2", "Kurt İni Sv.10-11"). Yerde ve mini haritada çember görünmez (sadece tabelası ve büyük haritada adı var). Alanlar geniştir (yarıçap 24 m), canavarlar dip dibe durmaz. Canavarlar alanın içinde doğar, dolaşır ve kovalarken alanın dışına çıkmaz.
- **Canavarlar daha dayanıklı**: can seviyeye göre ~1.85×–2.8× arttı, saldırı %15 arttı. Boss'lar %35 daha fazla cana ve %10 daha güçlü saldırıya sahip.
- **Can barları** yakındaki her canavarda görünür ve "can / en yüksek can" sayısını yazar; elitlerin barı daha geniştir.
- **Seviye atlama yavaşladı** (en yüksek seviye 100). Üç dilim: 1–58 normal, 59–71 üç kat, 72–100 sekiz kat daha fazla EXP ister. EXP barı yüzde olarak gösterilir (ör. EXP %12.45).
- **Eşya düşmesi azaldı**: sıradan canavar %3 (eskiden %10), elit %35 (eskiden her zaman), boss 2 eşya (eskiden 3).
- **GM tek vuruş** varsayılan olarak kapalı (GM panelinden açılır).
- **Gerçek eşya simgeleri**: çantada ve tüccarda eşyalar artık düz çizim değil, karakterin elindeki/üstündeki modelin aynısı (kılıç, asa, hançer, kask, şapka, pelerin, bot, eldiven, kolye, yüzük). Renkleri nadirliğe göre değişir, destansı ve efsanevi eşyalar parlar. Dosya: `item_icons.gd`.

## Kadim Uyanış: yeni yaratıklar ve altın GM kanatları (v3.2)
- Yaratıkların görünümü ve adı değişti; can, saldırı, seviye ve alanları aynı kaldı:
  - Yeşil Çayır: **Lav Balçığı** (çatlak kaya kabuk, içi lav), **Kristal Tilki** (sırtında ve kuyruğunda buz kristalleri), **Kök Golemi** (yosunlu kütük, yeşil rünler), **Rün Kaplumbağası** (kabuğunda mavi rünler ve kristaller).
  - Karanlık Orman: **Gölge Kurdu** (mor alevden yele), **İskelet Savaşçı** (kılıç + kalkan) ve **İskelet Büyücü** (asa, mor büyü ışığı). İskeletler animasyonlu: yürür, koşar, saldırır, vurulunca sarsılır, ölünce yere yığılır, yerden çıkarak yeniden doğar.
  - Boss'lar: **Magma Titanı** (Magma Mağarası) ve **Kemik Kraliçe** (Kemik Yuvası; altın taçlı, mor lanet çemberleri atar).
- Görev metinleri, alan adları (Lav Çukuru, Kristal Bayırı, Kök Korusu, Rün Kıyısı, Gölge İni, Kemik Mezarlığı, Büyücü Sunağı, Karanlık Koru) ve zindan adları yeni yaratıklara göre yenilendi. Kodda iç adlar (sumuk, tavsan…) aynı kaldı, eski kayıtlar ve görevler bozulmaz.
- GM komutlarında yeni adlar da çalışır: `/cagir iskelet`, `/cagir titan`, `/cagir kemik`, `/tp magma_magarasi` …
- **GM kanatları** artık altın: üzerinden kayan ışık şeridi, yanıp sönen yıldızlar ve kanatlardan dökülen altın kıvılcımlar.
- İskelet modelleri: KayKit Character Pack: Skeletons (CC0, `models/skeletons/`).

## Sinematik grafik havası (v3.3)
- "io oyunu" görünümünden daha ciddi bir RPG havasına geçildi (modeller aynı, ışık ve renk değişti):
  - Film tonu (ACES), biraz daha kontrast, daha az şeker renk.
  - Alçak ve sıcak güneş: uzun gölgeler, altın saat ışığı. Ormanda soğuk mavi ay ışığı.
  - Daha derin sis: uzaklar puslu, ormanda koyu ve gizemli.
  - Parlayan şeyler (lav, rün, büyü, GM kanadı) çevresine hafif ışık saçar. Ayarlar'da grafik "Düşük" seçilirse bu parlama kapanır (telefon daha az yorulur).
  - Ekran kenarları hafifçe kararır (sinematik çerçeve).
  - Magma Mağarası'ndaki ışıklar lav turuncusu.

## Kale, kıvrımlı yollar, tepeler, masalsı ağaçlar (v3.4)
- **Kale**: Yeşil Çayır'daki köy artık surlarla çevrili bir kale. Dört yanda kapı (yollar bu kapılardan çıkar), köşelerde kuleler, kapıların iki yanında küçük kuleler, bir köşede kale burcu. Tüccar, Muhtar, Usta ve Kanat Ustası kalenin içinde. Kayıkçı kayığının başında, kalenin dışındaki gölette bekler. Sur ve kuleler karakterin önünü kapatınca şeffaflaşır.
- Gölet ve yel değirmeni kale dışına taşındı.
- **Kıvrımlı yollar**: Yollar kale kapısından düz çıkar, sonra doğal biçimde kıvrılarak geçit kapılarına varır (Karanlık Orman, Magma Mağarası). Ormandaki yol ve fenerleri de kıvrımlı.
- **Tepeler**: Çayır ve ormanda hafif tepeler var. Kale içi, gölet, değirmen, avcı kampı, mezarlık ve kapı önleri düz kalır. Karakter, yaratıklar, evcil hayvanlar, ağaçlar ve yere düşen eşyalar zemine oturur. Boss uyarı halkaları tepede de görünür.
- **Masalsı ağaçlar** (kodla yapılan modeller, rüzgârda sallanır):
  - Çayır: pamuk gibi yapraklı yeşil meşe, pembe çiçekli ağaç, altın yapraklı ağaç, parlayan fener meyveli ağaç, spiral çam.
  - Orman: mor ve mavi Ruh Ağaçları (ışıltılı benekler, sarkan ışık sarmaşıkları), dev ışıklı mantar ağacı, koyu spiral çam ve kuru ağaçlar.
- **Kristal Tilki** artık zıplamıyor, bacaklarıyla tırıs yürüyor.
- Yeni dosyalar: `magic_trees.gd`, `magic_tree.gdshader`. Kale modelleri: KayKit Medieval Hexagon Pack (CC0).

## v3.5 – Skill bar ve efektler
- Skill butonlarında hazırken dönen aura, dolan bekleme halkası, son 3 saniyede ondalıklı sayaç, hazır olunca parlama.
- 12 skill simgesi yeniden çizildi.
- Skill efektleri: parlayan kıvılcımlar, şok dalgaları, ışık sütunları, buz dikenleri, yer çatlakları, duman (fx.gd).
- Skill'ler canavara değince vuruş efekti; meteor çarpınca nova.
- Canavar EXP'si %35 azaltıldı (seviye atlamak daha yavaş).

## v3.6 – Pazar, tüccar ve tezgâhlar
- Tüccar artık sadece Sv. 1-10 eşya satar (Sıradan / Sağlam / bazen Nadir). Güçlü eşyalar canavarlardan ve Pazar'dan.
- Pazar: oyuncular arası alım-satım (market_ui.gd). Satın al / Sat / İlanlarım; en fazla 10 ilan; satılan eşyanın altını Pazar açılınca gelir.
- Sunucu kurulumu: Supabase → SQL Editor'de `supabase_pazar.sql` dosyasını bir kez çalıştır.
- Kale içindeki evler kaldırıldı. Pazar'a mavi sarıklı Pazarcı NPC'sinin yanından girilir.
- NPC'ler KayKit karakter modelleriyle (npc_model.gd): her birine özel renk, şapka ve eşya; yakına gelen oyuncuya döner.
- Gölgeler yumuşatıldı (yarı saydam gölge, daha güçlü ortam ışığı).

## v3.7 – Okçu yolu ve skill sayfası
- Suikastçı'nın ikinci yolu Okçu: koddan çizilen yay (kaliteyle süslenir, Destansı/Efsanevi parlar, eşya seviyesi yükseldikçe parlama artar), sırtta ok kılıfı, gerçek oklar.
- Okçu yetenekleri: Delici Ok (Sv.3), Geri Sıçrama + tuzak (Sv.6), Ok Yağmuru (Sv.10).
- Skill sayfası (skill_ui.gd): Sv.3'ten itibaren her seviye 1 yetenek puanı; her puan %8 güç, %3 kısa bekleme (en fazla 10). Suikastçı yolunu burada seçer; yol değişince puanlar geri verilir.

## v3.6 – Artı basma (eşya yükseltme)
- Kalede Büyülü Küre (taş sehpa üstünde) ve yanında kağıt satan Rün Ustası.
- Eşyalar +0..+9; her artı özellikleri %10 artırır. Yaratıktan düşen eşyalar +1..+5, tüccarınkiler +0..+5.
- Başarı: +1..+4 %100, +5 %70, +6 %50, +7 %20, +8 %10, +9 %5. Tutmazsa eşya yanar.
- Kağıt eşyanın kalitesine göre: Sıradan 100, Sağlam 400, Nadir 1200, Destansı 3000, Efsanevi 8000 altın.
- Şans Taşı (Rün Ustası, 2000 altın): +5 ve sonrası basmalarda başarıya +%10 ekler (ör. %50 → %60).
- GM panelinde "GM görünümü" düğmesi: kapatınca GM hesabıyla kendi karakterinle oynarsın; panel ve komutlar kalır.
- Kayıt güvenli yazılır (önce geçici dosya, eskisi .bak yedek); bozulursa yedekten açılır.
- "Maceraya başla" kayıtlı karakter varsa onay ister (tek kayıt yeri var).
- GM görünümündeyken asıl sınıf kaydedilir.
- Erkek Suikastçı kask takınca kız yüzlü kapüşon çıkmıyor; menüde seçilen karakter öne çıkıyor.
- Kara kutu (blackbox.gd): oyun 4 sn'den uzun donarsa nerede takıldığını user://donma.txt'ye yazar; menüde ve GM /donma komutunda gösterilir. Efekt ışıkları aynı anda en fazla 2.
- Giyilen eşyalar karakterde görünür: eldiven → bileklik, ayakkabı → çizme koncu, zırh → omuzluk, kask (kaskı olmayanda) → alın bandı, kolye → göğüs taşı. Yay sapından tutulur. Çantadaki karakter okçuysa yay tutar.
- Efsanevi yay (Kartal Kanadı) yeniden çizildi: bronz gövde, kolların dışında neon pembe-kırmızı zar kanatlar, sapta parlayan göz taşı.
- Suikastçı normal saldırısı yavaşladı (0.36 sn → 0.6 sn), vuruş başına hasar arttı (toplam hasar aynı).
- Suikastçı skill vuruş efektleri ayrıldı: Gölge Adımı mor X + koyu dalga, Bıçak Yelpazesi gümüş çoklu kesik + metal kıvılcım, Gölge Pelerini pusu vuruşu kızıl çift kesik + kırmızı şok dalgası.
- Kuyular kaldırıldı (köy meydanı ve ada). Adadaki "Su lazım" görevi çıkarıldı; eski kayıtlar otomatik düzeltilir.
- Ada evi baştan yapıldı: içine girilebilir (kapı boşluğu, duvar çarpışması), içeride yatak, masa, raf, halı ve fener; içerideyken çatı ve ön duvar gizlenir.
- Sandık: ev içinde arka duvar boyunca durur, her biri 20 eşya alır. Dokununca eşya çantadan sandığa / sandıktan çantaya taşınır. Ek sandık Tüccar'dan 500 altın (en fazla 5). Sandıklar sadece evin içinde.
- Karakterin etrafında soluk menzil halkası (uzak sınıflarda saldırı menzili, Savaşçı 5 m, Suikastçı 9 m); adada gizli.
- Eşya simgeleri GM görünümünden etkilenmez (asıl sınıf kullanılır); okçunun silah simgesi artık yay.
- Çanta kutucukları yenilendi: nadirlik renginde geçiş ve hale, nadirden itibaren ışınlar, köşe süsleri; destansı ve efsanevide dönen ışın, parıltı süpürmesi, dış parlama; efsanevide altın köşe taşları ve yanıp sönen yıldızlar.
- Eşya simgeleri baştan çizildi (icon_models.gd): kask (şövalye miğferi / büyücü şapkası / kapüşon), zırh (plaka zırh / cübbe / deri yelek), eldiven, çizme, kolye ve yüzük ayrıntılı modeller. Her nadirliğin kendi renk takımı var; nadirlik arttıkça süs, taş, sorguç, kanat, diken ve ışıltı eklenir. Simgeler daha büyük çözünürlükte, arkadan nadirlik renginde ışıkla çizilir.

## Karlı Dağlar (Sv.20–30)
- Karanlık Orman'ın kuzey kapısından girilir. Kar yağışı, karlı çamlar, buz ağaçları, donmuş göl.
- Yaratıklar: Buz Kurdu, Kar Trolü, Buz Ruhu, Yeti. 7 kamp.
- Buz Mağarası (Sv.25+, zindan): sonunda Buz Devi boss'u (buz çemberleri ve yer sarsıntısı).
- Dağ Rehberi NPC'si: 7 görevlik hikâye zinciri; ödül Buz Devi'nin Kalbi (efsanevi kolye).
- Eşyalara seviye şartı: eşya ancak kendi seviyesine gelince giyilir (GM hariç). Çantada giyilemeyen eşya kırmızı çerçeveli.
