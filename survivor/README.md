# Ada: Taştan Uzaya

Tek kişilik, internetsiz bir hayatta kalma oyunu. Issız bir adaya çıplak düşüyorsun;
taş toplayarak başlayıp çağdan çağa ilerliyor, sonunda roketle uzaya kaçıyorsun.
Godot 4.3 ile yazıldı, Android'e de uygun (dokunmatik joystick ve düğmeler var).

Bu klasör ayrı bir Godot projesidir; Macera RPG'den bağımsızdır. Godot'ta açmak için
`survivor/project.godot` dosyasını seç.

## Kontroller
- Telefonda: sol altta joystick, sağ altta büyük eylem düğmesi (Topla / Kes / Kaz / Vur / Besle / Bin / Su İç…),
  Koş, Ye/İç, Üret/Çanta, binekten İn. Sağ üstteki haritaya dokununca büyük harita açılır; + / − yakınlaştırır.
- Klavyede: WASD yürü · Shift koş · E veya Boşluk eylem · C üretim menüsü · F ye/iç · M harita · R binekten in · fare tekerleği yakınlaştır

## Hayatta kalma
- **Can, Enerji, Açlık, Su, Deneyim** barları.
- Açlık ya da su biterse can azalır. Çilek, hindistan cevizi, et (ateşte pişir!) ye.
- Tatlı su yalnızca ana adanın doğusundaki **gölde**. Deniz suyu tuzlu. Kil Testi yapıp gölde doldurursan yanında su taşırsın.
- Geceleri çıplakken üşürsün. Yaprak Giysi az, Deri Giysi tamamen korur. Ateşin ya da kulübenin yanı da ısıtır.
- Kulübede gece uyuyup sabaha geçebilirsin. Bayılırsan kulübende (yoksa kumsalda) uyanırsın; eşyaların gitmez.
- Toplamak, avlamak ve üretmek deneyim verir; seviye atlayınca can ve enerji artar.

## Çağlar
Her çağın bir **hedef binası** var (üst ortada yazar). Onu kurunca sonraki çağ açılır.

| Çağ | Hedef | Önemli şeyler |
|---|---|---|
| Taş Çağı | Ergitme Ocağı | Taş Balta, Yaprak Giysi, Kamp Ateşi, Sal, Kulübe |
| Tunç Çağı | Demirhane | Bakır + kalay (Bakır Adası) → Tunç, Tunç Kazma, Deri Giysi, Ahşap Çit |
| Demir Çağı | Buhar Fabrikası | Demir + kömür (dağda), Cam, Demir Kazma |
| Sanayi Çağı | Jeneratör | Çelik, Çelik Matkap, Motorlu Tekne, İş Tulumu, petrol (Petrol Adası) |
| Elektrik Çağı | Laboratuvar | Bakır Tel, Plastik, Silikon (kuvars: Kristal Adası), Elektrikli Matkap, Sokak Lambası |
| Bilgi Çağı | Fırlatma Rampası | Devre Kartı, Lazer Kesici, Uzay Giysisi, titanyum (Titanyum Adası) |
| Uzay Çağı | Roket | Uranyum (Volkan Adası) → Roket Yakıtı, Roket → **Fırlat!** |

Kaynaklar alet seviyesine bağlı: ağaç ve kaya için Taş Balta, demir/kömür için Tunç Kazma,
petrol/kuvars için Çelik Matkap, titanyum için Elektrikli Matkap, uranyum için Lazer Kesici gerekir.

## Adalar
- **Ana Ada**: kumsal, orman, göl (kil ve tatlı su), dağ (demir, kömür — yırtıcılar var)
- **Bakır Adası** (kuzey): bakır, kalay
- **Palmiye Adası** (kuzeydoğu): palmiye, çilek
- **Petrol Adası** (doğu): petrol, kum
- **Kristal Adası** (güneydoğu): kuvars
- **Titanyum Adası** (batı): titanyum
- **Volkan Adası** (güneybatı): uranyum, kömür — Dev Kral Kertenkele burada yaşar

Derin denize Sal ya da Motorlu Tekne olmadan giremezsin. Teknen varsa denize yürümen yeterli.

## Yaratıklar ve evcilleştirme
Tavşan, Yengeç, Yaban Domuzu, Tombul Kuş, Uzun Boyunlu Otçul, Yırtıcı Kertenkele, Dev Kral Kertenkele.
- Evcilleştirilebilen bir yaratığın canını %30'un altına indirince **bayılır**.
- Bayılmışken yanına gidip sevdiği yemekle **besle** (otçullar çilek, etçiller pişmiş et sever).
- Evcil yaratık seni takip eder ve sana saldıranlarla savaşır. Büyük olanlara **binebilirsin**.

## Dosyalar
- `main.gd`: dünya, kurallar, hayatta kalma, üretim, çağlar, kayıt, roket
- `data.gd`: çağlar, eşyalar, kaynaklar, yaratıklar, tarifler (oyunu dengelemek için buraya bak)
- `terrain.gd`: adaların şekli, arazi modeli, harita resmi
- `player.gd`: karakter (giysi, alet, tekne görünüşü)
- `animal.gd`: yaratıklar (davranış, bayılma, evcilleşme, binek)
- `builds.gd`: bina ve kaynak modelleri
- `hud.gd`: ekrandaki her şey (barlar, joystick, menüler, harita)
- `test/shot.gd`: otomatik test; oyunu baştan sona oynatıp ekran görüntüsü alır

Kayıt otomatik (30 saniyede bir ve önemli olaylarda), telefonun içinde saklanır. İnternet izni kapalı.
