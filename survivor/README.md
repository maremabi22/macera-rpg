# Ada: Taştan Uzaya

Tek kişilik, internetsiz, sonu olmayan bir hayatta kalma oyunu (Godot 4.3, Android yatay ekran).
Issız bir adaya çıplak düşüyorsun. Taş topla, alet yap, dinozorları evcilleştir, Taş Çağı'ndan
Uzay Çağı'nın ileri teknolojisine kadar ilerle.

## Açmak
Godot 4.3 ile `survivor/project.godot` dosyasını aç ve oynat (F5).
Android'e aktarmak için: Proje > Dışa Aktar > Android.

## Kontroller
| Telefon | Klavye | İş |
|---|---|---|
| Sol alt joystick | WASD / ok tuşları | Yürü |
| Büyük yeşil düğme | E / Boşluk | Topla, kes, kaz, vur, besle, takas |
| Koş | Shift | Koş (enerji harcar) |
| Ye / İç | F | En uygun yiyecek/içeceği kullan |
| Üret / Çanta | C | Üretim, çanta, statlar, alet rehberi |
| Silah | Q | Silah değiştir |
| Uç | J | Jet paketiyle havalan / in |
| İn | R | Binekten in |
| Dostlar | P | Evcil yaratıklar ve ansiklopedi |
| Sol küçük düğmeler | – | Yakındaki dosta: Takip Et / Bekle, Bin, Serbest Bırak (iki kez dokun) |
| Küçük harita | M | Büyük harita |

## Harita
- **Ana Ada** (çok büyük, bütün kaynaklar burada): Başlangıç Kumsalı, Büyük Çayır, Berrak Göl ve nehir,
  Sık Orman, Karlı Sıradağlar, Ateş Dağı (volkan), Kızıl Kanyon, Kavruk Çöl, Kristal Vadisi.
- **6 küçük ada** (zengin yataklar ve güçlü yaratıklar): Bakır, Palmiye, Petrol, Kristal, Titanyum, Volkan adası.
  Sal, tekne, uçan ya da yüzen binek veya jet paketiyle gidilir.

## Alet sırası (hangi alet neyi kırar)
| Alet | Kırabildiği |
|---|---|
| Çıplak El | Çakıl, dal, ot, çilek, uyku meyvesi, kil, çakmaktaşı |
| Taş Balta | Ağaç, palmiye, çam, kaya, kum, bakır, kalay |
| Tunç Kazma | Demir, kömür |
| Demir Kazma | Altın |
| Çelik Matkap | Petrol, kuvars |
| Elektrikli Matkap | Titanyum |
| Lazer Kesici | Uranyum |

## Çağlar
Taş → Tunç → Demir → Sanayi → Elektrik → Bilgi → **Uzay Çağı** (ileri teknoloji: reaktör, plazma silahları,
enerji zırhı, jet paketi, lazer taretler, enerji kalkanı, ışınlanma kapıları, hasat robotları).
Her çağın bir hedef binası var; kurunca sonraki çağ açılır. Uzay Çağı'nda oyun bitmez.

## Evcilleştirme
- **Uysal yaratıklar** (Dodo, Yaban Domuzu): Yumruk seçiliyken sevdiği yemle elden besle.
- **Diğerleri**: Sopa, sapan, narkotik ok ya da bayıltıcı dart ile bayılt (mor bar). Sonra yanına gidip sevdiği yemle besle.
  Uyanmak üzereyse uyku meyvesi ver.
- **Yem tarifleri**: Otçul Yemi ve Etçil Yemi (Kamp Ateşi), Dev Yemi (Ergitme Ocağı), Özel Yem (her yaratık sever).
- Telefonda birden çok parmak çalışır: sol elle yürürken sağ elle ye, vur, ateş et.
- Evcil yaratıklar seni takip eder, savaşır, seviye atlar. Büyükleri binilir; Pteranodon ve Kuetzal uçar,
  Megalodon yüzer, bazıları kaynak toplar (ör. Ankylosaurus taş/metal, Mamut odun).
- 18 tür, %5 ihtimalle güçlü **Alfa** versiyonları (Alfa Dişi düşürür).

## NPC tüccarlar
Kerem (kumsal), Usta Halil (çayır), Şifacı Nene (göl), Bakıcı Elif (orman), Mucit Ayşe (Kristal Adası).
Kaynakları sen toplarsın; onlarla sadece takas yaparsın. Bazı teklifler ileri çağlarda açılır.

## Diğer
- Açlık, susuzluk, gece soğuğu, deniz suyu tuzludur (göl ve nehir tatlı).
- Seviye atladıkça stat puanı: Can, Enerji, Güç, Hız, Metabolizma.
- Üssün 3+ binaya ulaşınca gece baskınları başlar; taretler ve kalkan korur.
- Oyun her 30 saniyede otomatik kaydedilir. Menüde grafik kalitesi (Düşük/Orta/Yüksek) seçilebilir.
- Denge ayarları (tarifler, yaratıklar, takaslar): `data.gd`.

## Test
`godot --path . res://test/shot.tscn` oyunu baştan sona otomatik oynatır ve `test/` içine ekran görüntüleri kaydeder.
