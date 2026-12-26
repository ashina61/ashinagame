# Payitaht: projeye sade bir bakış

Payitaht, Osmanlı temalı, adalarda geçen, çok oyunculu bir şehir kurma ve
strateji oyunu. Türü ve oynanışı Ikariam gibi oyunlarla aynı: şehrini kurarsın,
adadaki ocaklarda işçi çalıştırırsın, araştırma yaparsın, gemiyle başka adalara
yerleşirsin, ordu kurup komşularını yağmalarsın, ittifak kurarsın.

**Önemli bir kural:** Oynanış aynı olabilir, ama Ikariam'ın adını, çizimlerini,
yazılarını, ses ve müziklerini, birebir sayılarını kullanmıyoruz. Bunlar
Gameforge'a ait; kopyalarsak Play Store ve App Store oyunu kaldırır, dava
riski doğar. Bu yüzden bütün isimler bize ait (Divan, Medrese, akçe, kereste,
şayka, Yeniçeri...), bütün görseller senin ürettiklerin olacak.

## Verdiğim kararlar

| Konu | Karar | Neden |
| --- | --- | --- |
| Ekran | **Dikey** (0.29'dan beri) | Mağazadaki strateji oyunları gibi tek elle oynanır; yatay düzen testlerde yaşamaya devam ediyor |
| Oyun motoru | **Godot 4.7** | Ücretsiz, Android ve iOS'a tek koddan çıkar, 2D'de çok güçlü |
| Sunucu | **Nakama** (TypeScript) + PostgreSQL | Hazır hesap sistemi, sohbet, ittifak (grup), sıralama, bildirim. Hile olmasın diye kurallar sunucuda çalışır |
| Görünüm | 2:1 izometrik, sıcak renkler | `docs/gorsel-standart.md` |
| İlk platform | Android, sonra iOS | |

## Oyunu telefonuna kurmak

Her kod değişikliğinde GitHub oyunu kendisi derler ve APK üretir:

1. GitHub'da depoyu aç, üstte **Actions** sekmesine gir.
2. En üstteki yeşil tikli "Android APK" çalıştırmasına tıkla.
3. Sayfanın altında **Artifacts** bölümündeki `Payitaht-apk` dosyasını indir
   (zip olarak iner, içinden `Payitaht.apk` çıkar).
4. APK'yı telefona at, aç, "bilinmeyen kaynaklara izin ver" de, kur.

Şu an oyun telefonda **tek başına** (internetsiz) çalışır; komşu şehirleri
yapay zekâ yönetir. Sunucuya bağlanınca gerçek oyuncular gelecek.

## Klasörler

| Klasör | İçerik |
| --- | --- |
| `scenes/`, `scripts/` | Telefondaki oyun (Godot) |
| `data/` | Bütün denge tabloları: binalar, birlikler, araştırma, dünya. Hem oyun hem sunucu buradan okur |
| `assets/` | Görseller ve yazı tipleri |
| `server/` | Çok oyunculu sunucu |
| `tests/` | Oyun testleri; `server/test/` sunucu testleri |
| `.github/workflows/` | Otomatik test + APK üretimi |

## Yol haritası

İşaretliler bitti. Her aşama bitince APK güncellenir.

### 1. Tek oyunculu çekirdek (bitti)
- [x] Şehir: 24 arsa, 13 bina, inşaat kuyruğu, kapalıyken geçen süre
- [x] Ekonomi: akçe (vergi), kereste, mermer, kahve, çini, güherçile; depo; nüfus ve memnuniyet
- [x] Ada: ortak ocaklar (Koru, Taş Ocağı...), bağışla ocak seviyesi, ada abidesi
- [x] Araştırma: 4 dal (İktisat, İlim, Denizcilik, Harp)
- [x] Dünya haritası, şayka (ticaret gemisi), kaynak taşıma, yeni şehir (sancak) kurma
- [x] Bedesten (pazar), Kervansaray (kültür anlaşmaları), Hafiyehane (casus)
- [x] Ordu: 8 kara birliği, 4 savaş gemisi; savaş motoru, yağma, savaş raporu, öç seferi
- [x] Vezir'in tavsiyeleri (öğretici görevler)
- [x] Otomatik APK

### 2. Sunucu (başladı)
- [x] Sunucu kuralları: ekonomi, inşaat, işçi, bağış, araştırma (eski kurallarla birebir aynı sonuç verdiği test edildi)
- [x] Yeni oyuncuya dünyada yer açma
- [ ] Sunucuyu internete kurmak (ayda ~10-20 $'lık bir sunucu yeter)
- [ ] Telefon oyununun sunucuya bağlanması: misafir girişi, Google ile giriş
- [ ] Seferler, ordu, savaş ve casusluğun sunucuya taşınması
- [ ] Gerçek oyuncuları yağmalama, savunma, uyarı bildirimi (sunucu kuralları hazır, kilitli)

### 3. Toplum
- [x] İttifak kurma, ittifak sohbeti, ittifak içi rütbeler (Kervansaray; çevrimdışı örnek ittifaklar, Supabase kuralları hazır — docs/cevrimici.md)
- [x] Genel sohbet (0.69): Dünya, ada ve ittifak odaları, alt çubuğun üstünde son sözü gösteren şerit, isimden mektup / ada / engelleme / şikâyet, küfür-telefon-bağlantı süzgeci; sunucu açılana dek bilgisayar valileri konuşur
- [x] Profil ve ayarlar (0.70): Profil (seviye yolu, puanlar), Sancak, Tuğra (Divan Defteri) ve Ayarlar resimli sekmelerde; açma kapamalar madalyon, sıfırlama kendi sayfasında sorulur
- [x] Her şey yerli yerinde (0.71): menü üç kapıya indi (Seferler, Çarşı, Devlet; içleri resimli sekmeli), özel mesajlar Sohbet › Özel'de, Serdar ve rütbeliler sohbette unvanlı, ulu eserlerin yeri şehirde kazıklı, gelen saldırı kart ve şeritle haber verilir, Taht Adası / hisar / karakollar canlı (ittifak bayrağı, talim yapan bölükler, dolanan kadırgalar), kaynaklar bollaştı
- [x] Paşaların gönlü (0.73): paşa parayla alınmaz, istediği iki iş yapılınca gelir; sadakat, kaftan, küsüp gitme, esir düşme ve kurtarma, karşı paşayı yakalama; kemerli divan sayfası
- [x] Ulak, sancak ve vali konağı (0.74): raporlar, mektuplar ve özel mesajlar tam ekran Ulak sayfasında; alt çubuk kabartma, sohbet yüzen düğmede; sancağa basınca açılan pencerede 60 arma ve 20 renk; vali sayfası tek sahne (vali, öfke ibresi, haraç sandığı, resimli emirler); yenilen ordunun mehteri çalgısını bırakıp kaçar
- [x] Yükselen şehir (0.75): her binanın kendi yarım hâli, damlara binmeyen kule meydanları, sahne gibi ittifak ve menü sayfaları, Muhtesip (şikâyet, uyarı, susturma, yasak), denk deniz cengi, 0.73 dış incelemesinin düzeltmeleri
- [x] Oyuncunun keşfi (0.76): Divanhane'nin yolu (hangi seviye ne açar, veriden okunur), görev beklerken tek öneri, kese yeri ve süresi, danışman haberinden sayfaya "Göster"
- [x] 0.76 incelemesi (0.77): kayıt parmak izi ve katı okuma, onayların kapsamı (Tuğra, yıkma, Ulak), yola çıkabilen filoya göre öneri, kısa Medrese ve Tophane, rıhtım binalarının resmi, deniz cenginde geç kalma uyarısı
- [x] Sunucu açıldı (0.78): Supabase projesi (Frankfurt), misafir girişi, ortak harita, bulut kaydı, oyuncu adı ve ittifak canlı; sosyal özellikler oyunda hazır, sunucudan kilitli
- [x] Denizler (0.72): deniz savaşı oyuncunun kendi limanının ve surlarının önünde (ya da adacıklı açık denizde), dolanan ve rampa eden gemiler, deniz kulelerinin topları, amiral sancağı, kaydırılan/yaklaşan kamera; Deniz Devriyesi: harami filoları, ganimet, kaptanlık rütbesi
- [ ] Gerçek oyuncular arası mektup ve sohbet (altyapı hazır, kilitli: docs/TOPLUM.md)
- [ ] Sıralamalar: toplam puan, inşaat, ordu, ilim, şehir (altyapı hazır, kilitli)
- [ ] Oyuncular arası pazar (Bedesten'de teklif ver/al) (altyapı hazır, kilitli)
- [ ] Ada sohbeti ve adadaki oyuncuların ocağa ortak bağışı (altyapı hazır, kilitli)
- [x] Haftalık ittifak görevleri: her hafta 3 ortak hedef (hazine + 2 değişen), kişisel pay şartı, ödüller, haftanın sandığı, katkı sıralaması (`data/alliance_tasks.json`, sunucu `supabase/migrations/0006_alliance_tasks.sql`)
- [ ] İttifaklar arası anlaşmalar (altyapı hazır, kilitli)

### 4. Eksik kalan tür özellikleri
- [x] Üretim artıran binalar: Baltacı Ocağı, Taşçıbaşı, Kahve Değirmeni, Çinihane, Baruthane (her seviye %2)
- [x] Maliyet düşüren binalar: Neccarhane (kereste), Mimar Odası (mermer), her seviye %1
- [x] Antrepo (büyük depo, Ambar 6 ister)
- [x] Sancakbeyi Konağı ve yolsuzluk: sancak sayısına yetmeyen Saray/Konak üretimi ve vergiyi düşürür
- [x] Cami: memnuniyet, nüfus artışı ve imamlar
- [x] Tophane: her birliğe 3 aşama saldırı (+%10) ve zırh (+1) geliştirmesi, bütün şehirlere işler
- [x] Lüks kaynak ekonomisi: Kahvehane kahve ikramı (basamaklı, saatlik harcama, biterse durur), Kilerhane, Medrese'de çiniyle tecrübe, güherçile asker ve gemi maliyetlerinde, Saray, Sancakbeyi Konağı, Cami, Medrese ve Tophane maliyetlerinde lüks kaynaklar, Nakkaşhane (çini) ve Fişekhane (güherçile) indirim binaları, üst çubukta lüks kaynaklar
- [x] Hafiye görevleri: hafiye şehre sızıp orada kalır; ambar, garnizon, donanma ve valinin niyeti görevleri, yakalanma riski, geri çağırma
- [x] Konuşlandırma: kendi şehirlerin arasında asker (şaykayla) ve savaş gemisi gönderme
- [x] Derin savaş: şehir büyüklüğüne göre savaş alanı genişliği (3–7 saf), saflara sığmayanlar yedekte bekler; okçu, humbaracı ve topçuda cephane (bitince yakın dövüş); moral (kayıp ve sur düşüşüyle düşer, sıfırda kaçış ya da teslim)
- [x] Kuşatma turlarla sürer: karaya çıkınca ilk tur, sonra her 10 dakikada bir tur (en çok 12); eşkıyalarla tur 15 saniye, yol kendi adanda 1 dakikadır (0.40); Seferler ekranında tur, moral ve "Geri çekil"
- [x] Eşkıya Yatağı: her adada bir tane, uzak adalarda daha güçlü; her yenilgide bir seviye büyür, öç almaz, malının hepsi yağmalanabilir
- [x] İşgal: kazanınca askerler şehirde kalır, vali öç alamaz, şehir toparlanamaz, saatlik haraç toplanır; "Geri çağır" ile haraçla döner
- [x] Liman ablukası: savaş gemileri limanı kapatır; şehir yarı hızla toparlanır, yeni donanma kuramaz, öç ordusu çıkaramaz, yağmada deniz savaşı olmaz
- [ ] Gerçek oyuncu şehirlerine işgal ve abluka (sunucu gelince)
- [x] Araştırma ağacı 87 adım (İktisat 23, İlim 21, Denizcilik 20, Harp 23): bina ve asker ucuzlatma, lüks kaynak, şayka yükü, ganimet, haraç, hafiye şansı, saldırı/zırh, moral, sur yıkma; Medrese'de dal sekmeleri
- [x] Yeni birlikler: Aşçı (moral), Mancınık, Deli, Tüfekçi, Şahi Topu; Çektiri, Levazım Gemisi (gemi onarır), Mavna
- [x] Hamle: her şehir aynı anda 2 sefer gönderir, Divan'ın her 4 seviyesi ve iki araştırma birer hamle ekler
- [x] Dört danışman (Kethüda, Serasker, Müderris, Reisülküttap): haber akışı, anlık uyarılar, sağ üstte parlayan ve sayı gösteren portreler, "Git" düğmeleri
- [x] Üst bar: her kaynağa dokununca döküm penceresi (üretim, araştırma payı, yolsuzluk, harcama, dolma/bitme süresi, bütün şehirler), depo doluluk çubuğu, Seferler düğmesinde hamle
- [x] Profil ve ayarlar: oyuncu adı, şehir adı, sancak rengi (haritalarda), ses, bildirim seçimleri, puan, gizlilik notu, sürüm, oyunu sıfırlama
- [x] Genel bakış: bütün şehirlerin kaynakları, binaları (seviye ve inşaat) ve ordusu tek pencerede
- [x] Yardım ve ansiklopedi: oyun rehberi, her binanın seviye tablosu, her birliğin kartı; seçili binada "?" düğmesi
- [x] Üst bar ve şehir paneli (0.15): her kaynak ayrı çipte, miktar üstte, saatlik değişim altta; sol üstte arma madalyonu, şehir adı "(1/3) ▾", oyuncu ve seviye, nüfus/sınır ile memnuniyet yüzü ve Hamle
- [x] Ikariam temposunda ekonomi (0.15): orta oyunda saatler, sonda günler süren inşaatlar, 4. seviyeden mermer, eğriyle büyüyen nüfus ve depo, pahalılaşan geç araştırmalar (docs/EKONOMI.md)
- [ ] Arayüz çerçeveleri ve danışman portreleri için asıl görseller (docs/VARLIKLAR.md 6b ve 6c)
- [x] Şehir büyüdükçe zemin değişir (Divan 1/5/10/16): az ev ve toprak yol → taş sokak ve rıhtım → kuleli sur → bayraklı sur, servili çeşme meydanı; boş yerlerde bostanlar
- [x] Binalar seviyeyle görünür büyür: 6. seviyede taş avlu ve sancaklar, 13. seviyede yaldızlı kenar, lale tarhları, çatal sancaklar ve fenerler; her binanın önünde seviye madalyonu
- [x] Telefon rahatlığı: kısa ekranlarda arayüz 1,2 kat büyür (yazı ~15 dp), pencereler şehrin iki yanını açık bırakır, Kapat hep ekranda; dar ekranda "+40" üretim yazıları gizlenir
- [x] Köşe düzeni (yatay oyun): ortası şehre kalır; sol üstte oyuncu levhası ve ayarlar, sağ üstte yalnız şehirde olan kaynaklar (lüks kaynak eline geçince belirir), haberi olan danışmanlar, sol altta Vezir ve yol gösteren eli, sağ altta Seferler / Raporlar / Ada (adada Dünya da çıkar); şehir açılışta bütün olarak görünür
- [x] Binaya dokununca: altın hale, binanın üstünde ad kurdelesi, altında yuvarlak Yükselt / Araştır (binaya göre) / Bilgi / Kapat ve simgeli bedel; kenardaki bina ortaya kayar
- [x] Bina penceresi yatay: solda büyük resim ve "Sv. 6 ➜ 7", sağda kazanç, simgeli bedel ve tek büyük düğme; boş arsaya dokununca alttan resimli, yana kayan inşa kartları açılır
- [x] İznik görünümü: lacivert pencereler, turkuaz-mercan çini bordür, köşelerde lale, başlık arkasında sivri kemer; boş arsalarda kazık ve altın "+" işareti
- [x] Arayüz cilası: gölgeli pencere, yaldızlı iç çerçeve ve köşe elmasları, başlık altı süslü çizgi, kabartmalı (basınca çöken) düğmeler
- [x] İttifak (Kervansaray üzerinden; sunucu kuralları `supabase/migrations/0002_alliances.sql`)
- [x] Ada abideleri: 8 çeşit abide, kereste bağışıyla 5 seviye, Cami'den çağrılan süreli bereket, imamlarla kısalan dinlenme
- [x] Korsanlık: Korsan Kalesi (Korsan Ocağı araştırmasıyla), 7 korsan seferi, korsan puanı, tayfa yetiştirme, rakip reislere baskın, reislerin kaleye saldırısı, haftalık sezon ve sıralama ödülü
- [x] Ada haritası SVG: kıyı, iskeleli şehir yerleri, yollar, koru, her kaynağa özel ocak alanı, 8 abide çizimi, büyüklüğüne göre kasabalar
- [x] Dünya (deniz) haritası SVG: deniz haritası ızgarası, pusula, kayalıklar, her adanın küçük çizimi, rüzgârlı yelkenli gemiler
- [ ] Korsanlığın gerçek oyuncularla oynanması (sunucu gelince)
- [x] Şehir düzeni: Divan ortada, eşit arsalar, sur kapısı, 3 liman yeri, korsan burnu (şimdilik SVG çizimler)
- [x] Şehirde canlı görünüm: sokaklarda yürüyen halk (nüfusla artar), iskelede boştaki şaykalar, açıkta geçen tüccar gemileri
- [x] SVG binalar PNG binaların tarzına getirildi: kalın kaide, taş sıraları, kemerli pencereler, kiremit çizgileri, kurşun kubbe ve alem
- [x] Ses sistemi: 15 efekt, liman ortam sesi, müzik klasörü, Ayarlar'dan aç/kapat (şimdilik geçici sesler; liste docs/SESLER.md)
- [x] Devlet (0.26): 8 nizam (yönetim biçimi), dal bitince süren Kemal seviyeleri, valiler sıralaması, notlar, İnziva (tatil modu)
- [x] İnşaat sırası (0.26): beklemede 2, Berat'la 5 iş; kaynak yetince oyun kapalıyken de başlar. Bina taşıma ve bir seviye yıkma, şehri terk etme
- [x] Düzenli seferler, Karaborsa (paralı asker, asker satma), terhis, Vakıf Dairesi (6 hayır işi), Haritahane, savaş provası (0.26)
- [x] Dikey sayfaların yeni görünümü (0.27): krem sayfa ve beyaz kartlar, tek yeşil ana düğme, her bina sayfasında seviye kartı; Kışla, Bedesten, Tophane, İskele, Kahvehane, Korsan Kalesi, Ocak, Genel bakış, Günlük ödül baştan çizildi
- [x] Premium görünüm (0.31): boyalı üst ve alt bar, parlak simgeler, kapak resimli giriş ekranı; büyük OYNA düğmesi ve (mağazada yayınlanınca çalışacak) Google Play girişi
- [x] Kaydırma (0.31): harita parmağı takip eder, bırakınca süzülür, kenarda esner; listeler parmak düğmenin üstündeyken de kayar
- [x] Ekonomide türün kalan kuralları (0.31): âlim maaşı, ocaklarda fazla işçi, limanda yükleme süresi, maaşsız kalan askerin firarı
- [x] Surlu şehir (0.32): şehrin etrafı surla çevrili (köyde ahşap çit → moloz duvar → kuleli taş sur); başta bomboş, Divan'ın her seviyesinde evler, ağaçlar, çeşmeler eklenir, kulübeler konağa döner; bina avlularının kenarı zemine karışır
- [x] Halk (0.32): boyalı şehirliler, eşekli satıcılar, çocuklar sokaklarda yürür; yolsuzluk artınca ya da huzur kalmayınca halk pankartlarla Divan'ın önünde toplanır ve sebebini söyler. Baca dumanı, martılar, bulut gölgeleri, kule sancakları
- [x] İsim levhaları (0.32): her binanın önünde seviyesi ve adı yazar; yükseltilebilen binanın seviyesi yeşil yanar
- [x] Barlar (0.32): portre, şehir, akçe, Tuğra ve beş mal tek düz başlıkta; altta kemerli orta sekmeli bar (`scripts/ui/bars.gd`, `assets/ui/bar/`)
- [x] Barlar (0.35): üst bar iki sıra (şehir, nüfus, akçe, Tuğra / beş mal); alt bar oymalı, 3D çizilmiş simgeli (`tools/gorsel/sehir3d/simge.py`)
- [x] Sancak: oyuncunun rengi ve arması binalarda, surlarda, adada ve dünyada dalgalanır; işgal edilen şehirde işgalcininki (`scripts/sancak.gd`, `GameState.city_banner`)
- [x] Diplomasi sayfası: iki sancak karşı karşıya, mektup, hediye, anlaşma, hafiye, sefer (`scripts/ui/envoy_page.gd`). Asker, sur ve donanma ancak hafiyeyle görünür
- [x] Mektup: valiler cevap yazar; oyunculara mektup sunucu açılınca (`Social.mail_send`)
- [x] Dikey ada ve dünya haritası (0.32): adada 16 şehir yeri kıyı boyunca, ocaklar, abide ve eşkıya ortada; dünyada adalar şehrin çevresinde sıra sıra, her adanın altında yol süresi
- [x] 3D şehir (0.34): bütün şehir ve 31 bina tek güneş altında 3D kuruldu; ekrana sığmayan geniş ve düzenli şehir, eşit arsalar, düz rıhtım, avlulu saray gibi Divanhane, moloz ve tuğladan surlar, üstünde toplar ve yeniçeri devriyesi. Kır, bağ ve sürülerle başlar, Divan'ın her seviyesinde (24'e kadar) birkaç ev, sokak ve sur parçası eklenir (`tools/gorsel/sehir3d/`)
- [x] Büyük deniz (0.35): 80×80 koordinatlı dünyada 974 ada, her adada 16 şehir yeri; koordinat düğmesi, bütün denizi gösteren küçük harita, koordinat yazıp gitme, "Şehrime dön"
- [x] 3D ada ve dünya haritası (0.35): dört çeşit ada şehirle aynı güneş ve kamerayla çizildi; dalgalı deniz, bayraklar, ocak dumanı, gemiler, bulut gölgeleri
- [x] Yabancı şehir paneli (0.35): yağma, işgal, liman ablukası, hafiye, hediye, kültür anlaşması tek sayfada; yapılamayanın sebebi üstünde yazar
- [x] Rüşvet (0.35): acele inşaat, toplu asker yazma ve büyük harcama yolsuzluğu artırır; zamanla ya da Müfettiş'le azalır (docs/EKONOMI.md)
- [x] İnşaat sahnesi (0.35): önce temel, sonra yükselen duvarlar, sonra iskele içindeki yeni bina; çekiç vuran, kalas ve taş taşıyan, kum küreyen işçiler; bitince toz ve altın ışıltı
- [x] Hendek ve sur (0.35): sur yokken şehrin etrafında kazıklı hendek, Surlar 1. seviyede alçak ama kesintisiz sur, 6'da kuleli, 13'te toplu sur (`scripts/city_wall.gd`)
- [x] Yeni giriş (0.35): 3D şehirden gün batımı kapağı, altın logo, yaklaşan kamera, dalgalar ve martılar; haritalar arası geçişte açılan bulutlar
- [x] İşgal ve abluka (0.36): işgal edilen şehirde düşman ordugâhı, devriyeler ve sancağı; ablukada limanı kapatan kadırgalar; Kuşatma sayfasından ayaklanma, donanmayla yarma, fidye (`scripts/core/siege.gd`, `scripts/city_siege.gd`)
- [x] Öğretici (0.36): vezir 16 kısa adımda ilk işçiyi, ilk ödülü ve ilk binayı yaptırır (`scripts/ui/tutor.gd`); ilk görevlerde saldırı yok, baskın en sonda
- [x] Sultan'ın himayesi (0.36): Divan 8'e (0.63.2'ye kadar 5), ikinci şehre ya da ilk saldırıya kadar kimse saldıramaz (`GameState.shielded`); himayeyi bitirecek seviyeden önce Vezir sorar, bitince haber verir (`scripts/ui/shield_card.gd`)
- [x] 28 arma, 12 sancak rengi (0.36); Hünkâr Beratı sahibi telefondan kendi resmini yükler (`scripts/own_arma.gd`)
- [x] On hâlli binalar (0.39): 1, 2, 4, 6, 8, 10, 12, 14, 17 ve 20. seviyede bina gözle görülür büyür (kanat, ek ev, avlu, kule, teras, taç kapı); aradaki her seviye kapısına bir ziyaretçi daha getirir. Yeni görünüm eski ve yeni resimle kutlanır, bina sayfası sıradakinin seviyesini söyler
- [x] Esnaf loncaları (0.37): günlük görev, şenlik ve başarılar himmet kazandırır; himmet verilen lonca bütün şehirlere yarar, bir hafta uğranmazsa bağ soğur (`Realm.give_guild`, `data/realm.json` "guilds")
- [x] Deniz feneri, sarraf takası ve başarıyla kazanılan unvanlar (0.37)
- [x] Gece ve gündüz (0.37): ışık telefonun saatine göre değişir, akşam pencereler ve kandiller yanar, arada yağmur yağar; Ayarlar'dan kapatılır. Divan yükselince havai fişek atılır, deniz feneri yanınca adada ışığı döner, bina yeni hâline geçerken eski görüntü erir, önemli anlarda telefon titrer (`scripts/day_light.gd`, `scripts/city_night.gd`)
- [x] Toplanan sayfalar (0.37): bina, abide, yük, sefer, konuşlandırma, sancak kurma, savaş raporu, kuşatma ve rehber sayfaları tek kart düzeninde (`scripts/ui/orderly_pages.gd`)
- [x] Sancak kurma (0.40): Sancak Nizamı araştırması, yer seçme sayfası, eksikleri gösteren hazırlık sayfası, yanlarına mal verme, ad koyma, adada çadırlar ve varış süresi, kuruluş kutlaması, başkent taşıma (`scripts/core/settle.gd`, `scripts/ui/settle_page.gd`)
- [x] Genel kontrol (0.41): büyük zeminler ekran kartında sıkıştırılmış durur, bina sayfası küçük görünüm sayfasını kullanır (doku belleği uzun oyunda 473 MB yerine 153 MB); telefonun geri tuşu sayfa sayfa geri gider, şehirde iki kez basınca çıkar (`tests/back_smoke.gd`)
- [x] Sesler ve üç beste (0.38): kanun, ud, ney ve kudüm `tools/audio` ile hesaplanır, telifi oyunundur (docs/SESLER.md)

### 5. Yayın
- [x] Profil plakası (sol üst): arma, seviye ve ilerleme çubuğu; profil sayfasında 28 arma ve bayrak rengi seçimi
- [x] Divan penceresi resimli kutucuklar ve +/- düğmeli işçi satırları; inşa şeridi ekranın üçte birinden az
- [x] Şehir zemini: kırma çatılı evler, mescitler, çeşmeler, servi bahçeleri
- [x] Bina kartı sağdan açılır, şehir görünür kalır; büyük pencereler solda konuşan karakterli tam ekran sayfa (Divan sekmeli, Medrese araştırma kartlı)
- [x] Hareket: pencere yaylanarak açılır, düğmeler basınca ezilir, kazanılan kaynak sayaca uçar, inşaatta iskele ve toz, bitince bina zıplar
- [ ] Sayfa karakterlerinin asıl çizimleri (docs/GORSEL_YERLERI.md; Gemini komutları docs/GEMINI_KOMUTLARI.md)
- [x] Açılış: yükleme ekranı (liman silueti, ipuçları), yeni oyunda vezirin karşılaması ve isim seçimi
- [x] Hediye keseleri: 20 dakikada bir bir binanın üstünde kese çıkar (en çok 3, oyun kapalıyken de birikir), dokununca toplanır
- [x] Kutlamalar: bina bitince şerit, seviye atlayınca ışınlı ve konfetili tam ekran
- [x] Görevler sayfası: günün 3 görevi ve sandığı, 11 başarı ve ödülleri; alt menüde rozetli Görevler düğmesi
- [x] VIP: Hünkâr Beratı, fermanlar, rütbeler, Tuğra cüzdanı (docs/VIP.md)
- [ ] Mağazadan gerçek para ile Tuğra satın alma (Play Billing), reklamsız
- [x] Günlük ödül: 7 günlük seri, kaçırılan gün seriyi sıfırlar, Divan büyüdükçe ödül artar
- [ ] Telefon bildirimleri (inşaat bitti, saldırı geliyor): Android eklentisi gerekir, yayın hazırlığında
- [x] Dönemlik şenlikler (0.38): bayramlar, Nevruz, Hıdırellez, Deniz Şenliği, Bağ Bozumu ve Kış Panayırı gerçek takvimle gelir; her gün bir hediye, yeterince gelene ödül, küçük bir fayda ve şehirde kar, çiçek, yaprak, fener ya da havai fişek (`data/seasons.json`, `scripts/core/season.gd`). Bayram günleri yalnız 2027 için yazılı; her yıl Diyanet takviminden eklenir
- [x] İlk hafta (0.38): iki gün boyunca altı hoş geldin sandığı, huzur düşmeden uyarı, Medrese, Bedesten, Hamam ve Cami görevleri, Divan'la açılan menü
- [x] Pil tasarrufu ayarı, fotoğraf izni olmadan resim seçme, telefon saati geri alınınca donmayan kayıt, Google yedeği (0.38)
- [x] Mağaza evrakı (0.38): gizlilik politikası (oyunda da okunur), tanıtım, veri güvenliği, yaş cevapları, simge ve görseller (docs/magaza)
- [x] Mağaza paketi (0.42): `Google Play` dışa aktarma ayarı, `tools/magaza/aab.sh`, GitHub'da imzalı AAB (`docs/APK.md`)
- [x] Geliştirici incelemesi (0.43): ilk saat akışı, birlik dengesi, büyük şehirler, Serasker tahmini, parmak boyu düğmeler (`docs/EKONOMI.md`)
- [x] Hareketli savaşlar (0.44): meydan, kuşatma ve deniz savaşı raporla birebir oynar (`scripts/ui/battle_film.gd`); süren kuşatma Seferler sayfasından izlenir
- [x] Sunuculu oyun gibi giriş (0.45): kahramanlı canlı kapak, gerçek yükleme çubuğu, sunucu seçimi, duyurular, hesap; yeni oyuncu kuşatma filmiyle karşılanır, adını ve sancağını seçer (`scripts/boot.gd`, `scripts/ui/opening.gd`, `scripts/ui/prologue.gd`, `data/servers.json`, `data/news.json`)
- [x] Yönetici paneli (0.46): deneme sürümünde her şeyi hızlıca denemek için; mağaza paketinde yoktur (`scripts/admin/`)
- [x] Uzun savaş filmleri (0.47): tüfek, ok ve top ateşi, geniş ve toplu surlar, borda ateşi, yangın ve batış; surda atlı yok (`scripts/ui/battle_film.gd`)
- [x] Sefer hazırlığı (0.47): kara ve deniz bölümleri açılıp kapanır, asker sayısı kaydırarak ya da +10 / +100 / hepsi ile seçilir; Berat sahibinin Kışla ve Tersane sırası; raporları ve mektupları toplu silme; bina sayfasında sonraki seviyenin açtıkları
- [x] Şehir (0.47): yangınlar, geniş surlar, karda belirgin binalar, araştırmayla açılan 25. arsa
- [x] Valiler (0.47): işgal edilen şehre vali, vergi, yönetim biçimi, huzursuzluk ve isyan; şehri gezme; abluka gümrüğü; şehir ve liman birlikte tutulur (`scripts/core/vali.gd`, `data/vali.json`)
- [x] İşgal ve abluka ada ve dünya haritasında görünür; üç ağır yağmadan sonra uzak adaya göç hakkı (0.47)
- [x] İttifakta yardımlaşma (0.47): sancak seçme, vekil yetkileri, destek askeri, mal, takas, asker isteme, yardım çağrısı (`scripts/core/allies.gd`, `data/yardim.json`, sunucu `0013`)
- [x] Ada meydanı (0.47): konular ve cevaplar; çevrimdışı valiler konuşur, oyuncularla olanı sunucuda kilitli (`scripts/core/meydan.gd`, `data/meydan.json`, sunucu `0014`)
- [x] Akın, 1. adım (0.48): Eşkıya Yatağı baskınını oyuncu yönetir; asker bırakma, üç emir, hilaller, yıkılan kadar ganimet, raporda yeniden izleme (`scripts/core/akin.gd`, `scripts/ui/akin_page.gd`, `data/akin.json`)
- [x] Akın, 2. adım (0.49): vali şehirlerine akın; şehrin kendi zemini, surları ve binaları savaş alanıdır, sur seviyesine göre hendek, duvar, ok atan ve top atan burçlar (`data/akin.json` `town`)
- [x] Akın canlandırmaları (0.50): çöken binalar, alev, savrulan taş, kaçan halk, kayıklar, ağır çekim, açılış kamerası, zafer şenliği
- [x] Mahalle evleri ve dükkânlar akında yanar, yıkılır; halk evlerden fırlayıp kaçar; bütün insan figürleri yeni bedenle, 6 adımlı yürüyüşle çizildi (0.51)
- [x] Akında askerler binaların çevresinden, sokaklardan yürür; figürler şehrin ölçüsünde, kamera daha yakın, surların dışında asker koymak için geniş kır var (0.52)
- [x] Şehir savunması (0.53): gelen düşman surların önünde 10 dakika bekler, oyuncu garnizonunu dizip savaşı kendi şehrinde yönetir; kayıpsız tatbikat; gece baskını, meşale, yağmur, şimşek, sis; merdivenle sur aşma, “Sancak dik” ve “Halkı çağır” emirleri, mehter (`scripts/core/akin.gd`, `scripts/ui/akin_sky.gd`)
- [x] Ordugâh ve sur üstü vuruşma (0.54): akından önce otağ, çadırlar, metris, tabya, saf tutan ordu ve görünen mehter takımı; genişleyen surların üstünde çarpışma, burç alma, kapıyı içeriden açma; şehrin çevresindeki kır bir kat daha geniş (`scripts/core/akin.gd`, `scripts/ui/akin_camp.gd`)
- [x] Genel kontrol 2 (0.55): kalabalık savaşta çizim yükü yarıya indi, savunmada "Garnizonu diz", bekleme süresi biterken geri sayım ve kendiliğinden başlama, tekrar izlemenin sınırdaki farkı, müttefik kayıplarının doğru paylaşımı, taşan bina pencereleri
- [x] İç savunma ve savaş düzenleri (0.56): surla gelen karakollar ve sokak tabyaları (akında, kendi şehrinde ve Surlar sayfasında), dört savaş düzeni, hedefin çevresine dağılan asker, hedefe dönen toplar, kalabalıkta takılmayan savaş, akın açılırken yükleme perdesi
- [x] Hendek ve kapalı liman (0.57): 10. seviyede kazıklı kuru, 16. seviyede sulu hendek; denize inen surlar, deniz burçları, limanın ağzında zincir; keskin ve daha gerçekçi yeni şehir çizimi, kıpırdayan deniz, rüzgârda ağaçlar, sokakta yeniçeri kolu ve atlı devriye; surların iç yüzünde askerin inip çıktığı taş merdivenler
- [x] Adil oyun ve sağlam kayıt (0.57): iptal edilen iş ödül saymaz, Berat ve ferman oyun kapalıyken de son saniyesine kadar işler, saat oynamak kazandırmaz, iki nesil yedek, okunamayan bulut kaydının üstüne yazılmaz, kendiliğinden yeniden bağlanma
- [x] İlk oturum (0.58): isteğe bağlı talim akını (ödünç asker, adım adım yol gösteren Serasker, bir kerelik hediye), Savaş provası menüsü Divanhane 2'de açılır, 3-6. seviye şehirlerde daha dirençli muhafızlar (`scripts/ui/akin_coach.gd`, `scripts/ui/practice_card.gd`, `data/akin.json` → `zeal`)
- [x] Etkinlik süsleri (0.59): Kış Panayırı'nda "Kış Şehri", yeni Fetih Şenliği'nde "Altın Otağ"; Tuğra ile bir kez alınır, almadan şehirde denenir; kilitli Bayram Sandığı; bedava Tuğra azaldı (docs/VIP.md)
- [x] Denge ve sade sayfalar (0.60): usta yevmiyesi, oynayan Bedesten fiyatı, en çok 5 sancak ve katlanan bedel, 25 seviye, güçlenen toplar; derli toplu menü, kısa bina sayfası, "Hepsini al", kendiliğinden toplanan bina adları (docs/EKONOMI.md)
- [x] Aylar süren oyun (0.61): uzun inşaat ve araştırma süreleri, barutluların vuruşunu artıran Fişekhane, ittifakta makamlar, davet, "şehrine git", ittifak görevleri, pazarda satış (gerçek oyuncu satışı sunucu gelince)
- [x] Canlı deniz cengi (0.61): gemileri rüzgâra göre sürme, borda ateşi, rampa, gemi ele geçirme; Savaş provası'nda deniz talimi
- [x] Paşalar (0.61): hizmete alınan, savaştıkça seviye atlayan, hüner öğrenen, orduya ya da şehre komuta eden 12 paşa
- [ ] Ulu eserler (0.62; 0.74'te rafa kalktı, yerleri yeniden düşünülecek: `data/eserler.json` `shelved`): surların dışında aylar süren, aşama aşama yükselen beş büyük yapı; her aşama bütün devlete kalıcı fayda
- [x] Şehir olayları (0.62): iki günde bir gelen, karar isteyen 18 küçük hikâye
- [x] Fetih seferi (0.63): 5 diyar, 40 hedef; akın ve deniz cengiyle alınır, haraç öder, arada ayaklanır
- [x] Yeni dünya düzeni ve göç (0.64): ortada Taht Adası (1), sarı halkada Büyük Hisar (8, bölge başına bir), yeşil halkada karakol (16) ve oyuncuların başladığı adalar; bir ittifak üyesi şehrini müttefiklerinin yanına taşır (ilki bedava, sonrakiler kat kat akçe, 14 gün ara, 12–24 saat yol; Tuğra ile satılmaz)
- [x] İttifak yurdu, külliye ve ortak kasa (0.65): en az 3 üyenin yaşadığı ada yurt ilan edilir, boş yerleri üyelere kalır; ortasında dört yapılı külliye (Kaptan Köşkü, Ortak Medrese, Ortak Kışla, Kervansaray) haftalar içinde yükselir, fayda yurda yakın şehre tam, uzağa yarım; bağışlar gerçek kasada birikir, lider ve Kethüda harcar, herkes defteri görür; savaş hazırlığı, onarım yardımı, haftanın payı; adada yalnız üyeler yaşarsa Tam Yurt (taş yollar, sancaklar, ek bereket)
- [x] Hisar savaşları ve boğaz vergisi (0.66): karakollar çarşamba, Büyük Hisarlar cumartesi, Taht ayda bir pazar akşamı (18:00-23:00) savaşa açılır; ordusunu yollayan akını kendisi yönetir, en çok yıkan ittifak sancağını diker, üç gün kimse saldıramaz. Alınan yerin faydası bütün üyelere işler, bakımı her pazartesi ortak kasadan ödenir, üyeler içine muhafız bırakır. Büyük Hisar önünden geçen yük gemisi vergi verir, dolaşır ya da gece sızar; savaş gemisi yavaşlar ve haber verilir. Vergi gece yarısı ortak kasaya gider
- [x] Taht ve 12 haftalık sezon (0.67): tutulan her hisar gece yarısı, alınan her hisar o anda ittifaka şan yazar; on iki hafta sonunda Taht'ı tutan kazanır, Taht boşsa en şanlı olan. Kazananın lideri Cihan Serdarı olur, üyelerin şehrine satılmayan Zafer Meydanı kurulur, ilk üç kasaya akçe girer; sonra bütün hisarlar boşalır, şehirlere dokunulmaz. Hisardaki muhafızlar oradan Taht'a yürüyebilir. Kale adalarının kıyısı top tabyası, yeniçeri safı, çadır ve kadırga doldu; cami, medrese, hamam, bedesten ve Divanhane dışındaki binalardan kubbe ve hilal kalktı
- [x] Cihan Serdarı'nın fermanları (0.68): altı kişiye rütbe (inşaat, talim, yol, vergi, ilim, ocak), üç rakibe ceza (haraç, usta yasağı, yol kesme). Rütbe başka ittifaktan birine de verilebilir. Hiçbiri parayla satılmaz.
- [x] Savunma kulelerini oyuncu kurar (0.68): sur içinde hiçbir binaya değmeyen 18 yer; surun seviyesi kaç kule olacağını, oyuncu türünü ve yerini belirler. Her kule öncekinin 1,75 katı mal, 1,9 katı süre ister; tuğrayla hızlanmaz.
- [x] Gezinme akıcılığı (0.68): dünya haritası parça parça kurulur, ekranda olmayan kıpırdamaz, tam sayfanın ve savaşın arkasındaki harita çizilmez, şehir zemini 17 yerine 1-3 resim okur.
- [ ] Ramazan/Kurban, Nevruz/Hıdırellez, Deniz Şenliği ve Bağ Bozumu süsleri
- [ ] Akın, 3. adım: gerçek oyunculara akın; sonucu sunucu emirlerden yeniden oynatıp doğrular
- [ ] Müttefik yardımının gerçek oyuncularla oynanması (sunucu gelince)
- [ ] Play Console kaydı, imza anahtarı
- [ ] Kapalı test → açık test → yayın; ardından iOS

## Senden istediklerim

Görsel listesi: [`docs/VARLIKLAR.md`](VARLIKLAR.md).
