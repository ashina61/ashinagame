# Ekonomi ve gelişim (0.15.0)

Hedef: Ikariam'daki gibi **ilk saatler hızlı, orta oyun saatler, geç oyun günler** süren bir
ilerleyiş. Sayılar bizimdir; Ikariam'ın tablolarından alınmadı.

## Süreler

`süre = base_seconds × time_growth^(seviye − 1)`, 10. seviyeden sonra `economy.json` → `late` ile çarpılır (0.61)

| Bina türü | Büyüme | Örnek |
| --- | --- | --- |
| 30 seviyeli (Divan, Ambar) | 1,34 | Divan: Sv.10 ≈ 14 dk, Sv.20 ≈ 21 sa, Sv.25 ≈ 5 gün, **Sv.30 ≈ 29 gün** |
| 25 seviyeli tasarruf binaları | 1,36 | Neccarhane Sv.25 ≈ 8-9 gün |
| Diğerleri (0.60'tan beri 25 seviye; Kışla, Tersane, Tophane, Surlar 20) | 1,38 | Saray: Sv.10 ≈ 18 dk, Sv.15 ≈ 3,8 sa, Sv.20 ≈ 1,5 gün, Sv.25 ≈ 10 gün |
| Korsan Kalesi | 1,30 | değişmedi |

İlk 3–4 seviye hâlâ birkaç dakikadır; Vezir'in öğretici görevleri yavaşlamaz.
Uzun süreler Berat'ın 2. ustası ve Tuğra ile hızlandırmayı anlamlı kılar
(15 dakika = 1 Tuğra, 5 dakikanın altı Paşa rütbesinde bedava).

## Maliyet

- Kereste her binada 1. seviyeden ister.
- Mermer artık 6. değil **4. seviyeden** istenir (Ikariam'daki gibi mermer erken
  önem kazanır; mermersiz adalardaki sancaklar ticarete ya da başkente muhtaç kalır).
- Korsan Kalesi'nin 30. seviyesi depo sınırını aşıyordu; artışı 1,26'ya indi.

## Nüfus ve memnuniyet

Divan'ın nüfus sınırı artık eğriyle büyür: `60 + 30 × (seviye − 1)^1,35`
→ Sv.10: 643, Sv.20: 1.657, Sv.30: 2.887.

Memnuniyet her vatandaş için 1 düşer. Bu yüzden büyük şehirde nüfus sınırına
yalnız Kahvehane, Hamam, Cami, kahve ikramı, Saray ve kültür anlaşmalarıyla
ulaşılır — Ikariam'daki "şarap + meyhane" dengesinin karşılığı.
Vergi yalnız boştaki vatandaştan alınır; işçi ve âlim vergi vermez.

## Maaş, fazla işçi, yükleme (0.31.0)

- Âlimler vergi vermez, saatte 3 akçe maaş alır (`scholar_pay_hour`).
- Tımar Defteri araştırılınca ocaklara sınırın %50 fazlası kadar işçi verilebilir;
  sınırı aşanlar %25 verimle çalışır (`overtime_yield`).
- Mal taşınırken önce yükleme yapılır: İskele yoksa dakikada 100 mal, varsa İskele'nin yükleme gücü kadar.
- Hazine 4 saat boş kalır ve gelir eksideyse, her 2 saatte bir en pahalı birliğin
  onda biri firar eder; Serasker haber verir (`desertion`).

Bu dört kural şimdilik yalnız oyunda çalışır; `server/src/rules.ts` içinde yoktur.

## Hızlandırılan ekonomi (0.35.0)

Oyun üç gün boyunca benzetimle oynatıldı: ilk iki saatte usta zamanın yarısından çoğunda mal bekliyordu.
Başlangıç malı arttı (akçe 500, kereste 600, mermer 300), vatandaş saatte 4 akçe vergi verir, işçi 4 kereste,
2,5 mermer ya da 2 lüks mal çıkarır, âlim 3 ilim üretir. Pazarda satış alışın yarısıdır.
Beklenen gidiş: Divan ilk gün sonunda 6, üçüncü gün 10, bir haftada 15.

## Rüşvet: acelenin bedeli (0.35.0)

Uzaklıktan doğan yolsuzluğun yanına her şehrin kendi rüşvet payı geldi (`economy.json` → `graft`):

- **Acele inşaat:** Tuğra ile atlanan süre uzadıkça artar.
- **Toplu asker yazma:** nüfusun onda birine kadarı göze batmaz, fazlası artırır.
- **Büyük harcama:** bir seferde deponun büyük bölümü kadar akçe harcamak artırır.
- Küçük paylar görünmez, üst sınırı vardır, saatler geçtikçe kendiliğinden azalır.
- Divan'daki **Müfettiş** akçe karşılığı bir kısmını hemen temizler; art arda çağrılamaz.
- Artınca halk Divanhane'nin önünde toplanır, danışman sebebini ve çaresini söyler.

## İlk hafta (0.38.0)

Hoş geldin sandıkları 15. dakika, 1, 3, 8, 24 ve 48. saatte Divanhane'nin üstüne gelir. Görev sayısı 28 (0.40'ta Sancak Nizamı görevi eklendi).
Görevleri izleyen yedi günlük benzetim (1 usta, Berat yok):

| | 0.37 | 0.38 |
|---|---|---|
| Ustanın boş kaldığı süre, ilk 2 saat | %44 | %24-28 |
| İlk 4 saat | %38 | %12-22 |
| 48. saatte nüfus | 270 | 426-437 |
| 7. günde araştırma | 27-29 | 38 |

Dönemlik şenlikler küçük bir fayda verir (inşaat %6 kısa, vergi %6 fazla gibi) ve hediyeleri
Divan seviyesiyle büyür: her seviye %20.

## Depo

Ambar: `1.500 + 1.500 × (seviye − 1)^1,4`, 8. seviyeden sonra her seviye bir de `× 1,15` (+ taban 1.500, + Antrepo).
Korunan mal aynı biçimde büyür: `300 + 250 × (seviye − 1)^1,45`, 8'den sonra `× 1,15`.
En pahalı bina bedeli azami depoya sığar.

## Araştırma

1.000 ilmin üstündeki araştırmalar 0.61'de çok pahalılaştı: hepsi birlikte 355 binden 8,4 milyon ilme
çıktı, en pahalısı 1.450.000 ilim. Sıralama değişmedi; ilk haftanın araştırmaları aynı kaldı.

Sunucu kuralları (`server/src/rules.ts`) aynı eğriyi kullanır.

## İlk saat ve savaş dengesi (0.43.0)

- İlk yarım saatte hediye keseleri 2 dakikada bir gelir (sonra 20 dakika). Eskiden "3 kese topla"
  görevi yeni oyuncuyu 4. dakikadan 45. dakikaya kadar bekletiyordu.
- Âlim, ilk araştırma ve Medrese 3 görevleri ilim de verir; İskele, Sur, Şayka, Divan 4 ve Medrese 3
  görevleri Kahvehane'den önce gelir. Benzetimde kereste 18. değil 50. dakikada biter.
- Yeniçeri, sipahi, deli, topçu, baştarda, kalyon ve mavna güçlendi, humbaracı ve tüfekçi biraz indi:
  aynı malla kurulan küçük ordularda azap ve kadırga hâlâ iyidir (kalabalık), büyük ordularda
  (yaklaşık 40 bin mal ve üstü) yeniçeri, baştarda ve kalyon daha az kayıp verir ve yerini tutar.
- `ai.late`: 10. seviyenin üstündeki her seviye şehrin askerine %5, ganimetine %9 ekler;
  büyük şehirlerde topçu, tüfekçi, baştarda ve kalyon da vardır.
- Sefer sayfasında Serasker'in tahmini: eşkıyada hep, şehirde hafiye garnizonu saydıysa.

## Akçenin yeri, sancak merdiveni ve uzun oyun (0.60.0)

Sorun: akçe birikip harcanacak yer bulamıyordu (ordu besleyen oyuncuda 30. günde 571 bin) ve tek şehirde
40. günden sonra yapılacak iş azalıyordu.

- **Usta yevmiyesi** (`economy.json` → `wage`): 7. seviyeden başlayarak her yükseltme akçe de ister:
  `580 × 1,25^(seviye − 7)`. Sv.10 ≈ 1.140, Sv.15 ≈ 3.460, Sv.20 ≈ 10.550, Sv.25 ≈ 32.200. Yıkımda geri dönmez.
- **Bedesten fiyatı oynar** (`market`): bir maldan ilk "en çok" kadarı liste fiyatıyla gider; sonra her tam yük
  alışı %50 pahalılaştırır (en çok 4 kat), satışı %30 ucuzlatır (en az 0,4 kat). Tüccar 8 saatte bir yükü unutur.
- **Sancaklar** (`colony`): başkent dışında en çok 5. Saray 1, 8, 14, 19 ve 23. seviyede birer sancak tutar.
  Akçe: 3.000, 25.000, 250.000, 3 milyon, 10 milyon; kereste 1.000, 4.000, 12.000, 40.000, 100.000.
  Bütün şehirlerini birden büyüten, günde beş kez giren oyuncunun benzetiminde kuruluş günleri:
  1.; 2.-5.; 13.-22.; 49.-72.; beşinci, gelirinin %90'ını saklayana yaklaşık 160., %60'ını saklayana 190. gün
  (yağma ve Berat bunu kısaltır). Ara sıra giren oyuncu daha geç varır.
  Bu sınırdan önce daha çok şehir kurmuş kayıtlar şehirlerini korur, yenisini kuramaz.
- Çoğu binanın sınırı 20'den 25'e çıktı; Berat'sız sıraya artık 3 iş girer (Berat'la 5).
- Bir dalın bütün ilmi bitince o dalın **Kemal** basamağı Medrese sayfasında da görünür (sonu yoktur).
- Akında topçu, şahi topu, tüfekçi, humbaracı, cerrah ve aşçı güçlendi, deli biraz indi. Aynı bedelli orduda
  dörtte bir şahi: 12. seviye şehirde yıkım %40 → %78, 16. seviyede %62 → %79.

- **Geç seviyeler günler sürer** (`late`): 12. seviyeden 18.'ye kadar her basamak süreyi ayrıca 1,17 ile çarpar
  (18'den sonra toplam 2,6 kat). Saray: Sv.15 ≈ 2,4 sa, Sv.18 ≈ 10 sa, Sv.20 ≈ 20 sa, Sv.25 ≈ 4 gün; Divan 30 ≈ 9 gün.
  Aynı benzetimde başkent Divan'ı: 30. gün 17-18, 60. gün 21-23, 120. gün 25.

Aşağıdaki ölçüm yalnız yevmiye ve Bedesten değişikliğinindir (geç seviyeler uzamadan, tek şehirle).
30 günlük benzetimde eldeki akçe: ordulu 571 bin → 47 bin, ordusuz 360 bin → 299 bin (akçe ikinci örnekte
sancaklara kalır). Divan 30. günde yine 21-22.

Sunucu şimdilik şehir sayısını 20 ile sınırlar (`keep_cities`); sunucu hazırlığında 6'ya indirilecek.

## Aylar süren oyun (0.61.0)

Oyuncunun bir ayda her şeyi bitirmemesi için:

- **Bina süreleri** (`late`): 10. seviyeden 18.'ye kadar her basamak süreyi ayrıca 1,2 ile, 18'den sonra 1,06 ile çarpar.
  Saray 25 ≈ 10 gün, Divan 25 ≈ 5 gün, **Divan 30 ≈ 29 gün**, Ambar 30 ≈ 22 gün.
- **Araştırma**: 1.000 ilmin üstündekiler pahalılaştı (toplam 8,4 milyon ilim). Bir dal bitince açılan Kemal basamağı
  200.000 ilimden başlar ve her seferinde 1,35 kat artar.
- Bütün şehirlerini büyüten, günde beş kez giren oyuncunun 300 günlük benzetimi (yağma, Berat ve Tuğra yok):
  sancak kuruluşları 1.; 2.-5.; 12.-18.; 56.-65.; 174.-179. gün.
- **Fişekhane** artık barutla vuran birliklerin (tüfekçi, humbaracı, topçu, şahi, ateş kayığı, baştarda, mavna, kalyon)
  vuruşunu da artırır: seviye başına %1,5 (25. seviyede %38). Bütün devlet için en yüksek Fişekhane geçerlidir.

## Paşalar, ulu eserler, olaylar ve fetih (0.61.0 – 0.63.0)

- **Paşa** (0.73) parayla gelmez: önce gönlü kazanılır (iki iş, `data/pasalar.json` `deeds`), sonra karşılama töreni ödenir: 2.500, 20.000, 120.000, 600.000, 2,5 milyon akçe; saatlik ulufe 6 + 4 × seviye. Dört paşa Divanhane 5'te, dördü 10'da, dördü 15'te görüşür. Sadakat 0-100: zafer +4, yenilgi −7, şehirde günde +1,5 (en çok 80), boşta günde −1,5 (45'e kadar), boş hazinede günde −8 (26'ya kadar), kaftan +12 (iki günde bir, 900 + 450 × seviye akçe). 50 altı hünerin %80'i, 25 altı küskün (sefere çıkmaz, 7 günde gider), 85 üstü %115. Tuğra ile hiçbiri hızlanmaz, satılmaz.
- **Esirler** (0.73): vali şehri önünde ordusunun yarısından çoğunu yitiren paşa %35 esir düşer (fidye 2.500 + 1.100 × seviye, 5 günde kaçar). 6. seviye ve üstü şehir alındıkça karşı paşayı yakalama ihtimali artar (her zaferde +%4); fidyesi 4.000 + 900 × şehir seviyesi.
- **Ulu eserler**: ilk eser toplam 660 bin kereste, 775 bin mermer ve 45 gün usta işi ister; sonrakiler 1,35 – 1,8 – 2,4 – 3,2 kat
  pahalı. Beş şehirli geç oyunda günlük mermer yaklaşık 120 bin; beş eserin beşi 7-10 ay sürer.
- **Şehir olayları** iki günde bir gelir; en büyüğü bile deponun %5'i kadardır.
- **Fetih seferi**: hedefler arası keşif süresi 2, 6, 14, 26, 40 saat (beş diyarda), asıl engel ordunun gücüdür. Ödüller hilâl başına bir
  kez verilir. Haraç: seviye × 5 akçe/saat (üç hilâlde), kese 16 saatte dolar; kırk hedefin hepsinde yaklaşık 3.500 akçe/saat.
  İsyan bastırmak ilk ödülün yarısını verir, 3-5 günde bir olur.

## Bol kaynak (0.71.0)

Sorun: 25. seviye Ambar 300 bin mal alıyordu, üretim de geç oyunda neredeyse hiç artmıyordu.

- Binaların `effects` satırındaki dördüncü sayı geç oyun çarpanıdır (`GameData.effect`): 8. seviyeden sonra her
  seviyede bir kez daha çarpar. Depo, korunan mal, yükleme ve şayka yükü bunu kullanır.
- Koru ve ocaklar 16 seviyedir (`site_levels`); 9. seviyeden sonra işçi başına üretim de artar (`yield`, en çok %96).
- **Şaykanın asker yeri** (0.74) da İskele ile büyür (`troop_load`): 1. seviyede 50, 5'te 92, 10'da 162, 15'te 278, 25'te 643
  (araştırma bonusu ayrıca eklenir); önceden hep 25 idi ve kalabalık ordu yola çıkamıyordu. Fiyat 10. şaykaya kadar %35,
  sonrasında %12 artar (`price_calm`): 17. şayka 36.500 yerine 11.910 akçe. Yağmada askerin sığdığından fazla şayka ganimet
  için boş gider (`loot_places_per_ship`); oyuncu sayısını sefer sayfasında ayarlar.
- Şaykanın yükü İskele ile büyür (`ship_load`), Bedesten'in bir seferlik sınırı `market.late` ile.
- Geç binaların bedeli de büyür (`late` içindeki `cost*`): kereste tam, taş yarıdan fazla, diğer mallar az.
- Bilgisayar şehirlerinin deposu ve ganimeti de aynı ölçüde büyür (`_ai_base`).

60 günlük benzetim (ordulu oyuncu): 20. gün Divan 13, depo 172 bin, saatte +2.927 kereste; 30. gün Divan 15, 221 bin,
+3.573; 45. gün Divan 16, 281 bin, +4.399. İlerleme hızı eskisiyle aynı, eldeki mal ve üretim yaklaşık iki katı.

## Deniz (0.72.0)

- **Deniz devriyesi**: 8 saatte bir üç filo, biri seçilir. Seviye = 3 + kök(puan) × 1,5 + (−2 / +1 / +5). Ganimet o seviyedeki
  şehrin ambarının %18 / %34 / %62'si; puan 1 / 2 / 4. Rütbeler 6, 25, 70, 160, 320, 600 puanda ve bir kez gemi armağan eder.
- Deniz savaşında kazanan, kaybettiği gemilerin %35'ini yedekte çekip kurtarır (`salvage`); ateş kayıkları hariç.
- Deniz kulelerinin topları: iki top, 4,5 saniyede bir, sur aşaması başına gelen donanmanın %0,36'sı.
