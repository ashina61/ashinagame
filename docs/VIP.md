# VIP: Tuğra, Hünkâr Beratı, fermanlar ve rütbe

Kurallar `scripts/core/game_state.gd` içindeki VIP bölümünde (`SHOP`, `BERAT_BONUS`, `FERMANS`,
`VIP_RANKS`); satın almalar `Vip` autoload'undan (`scripts/net/vip.gd`) geçer. Sayfa:
`scripts/ui/vip_page.gd` (sol üstteki Tuğra çipine dokununca açılır).

## Tuğra nasıl kazanılır

| Yol | Miktar |
| --- | --- |
| Başlangıç hediyesi | 20 |
| Her yeni seviye | 2 |
| Günün sandığı (üç görev) | 2 · Vezir rütbesinde +2 |
| Dönemlik etkinliğin ödülü | 4-6 |
| Tuğra keseleri (gerçek para) | Google Play bağlanınca: 60 / 200 / 650 |

Düzenli oynayan biri ilk ay 150, sonraki aylarda 60-90 Tuğra biriktirir: arada bir Berat ya da bir süs
alır, sürekli Berat için kese gerekir. (0.59'a kadar seviye başına 5 Tuğra vardı ve Berat sandığı ikiye
katlıyordu; Berat kendi parasını çıkarıyordu.)

## Ne satılır

| Ürün | Fiyat | Süre | Ne verir |
| --- | --- | --- | --- |
| Hünkâr Beratı | 40 | 7 gün | 2. usta (aynı anda 2 inşaat), inşaat %10 hızlı, ocaklarda +%10, vergide +%10, depo koruması +%25, Divan Defteri, 5 dk altı inşaat bedava biter, sancağa kendi resmini koyma |
| Hünkâr Beratı | 140 | 30 gün | Aynısı (günü 4,7 Tuğra) |
| Divan Defteri | 20 | 7 gün | Bütün şehirlerin üretimi ve dolan depolar tek ekranda |
| Orman / Taşçı / Kervan / Hazine Fermanı | 10 | 7 gün | Kereste / mermer / lüks mallar / vergi +%25 |
| Deniz Feneri | 40 | 14 gün | Bulunduğun adadaki bütün ocaklarının üretimi +%10 (Abide sayfası) |
| Sarraf takası | 5 | bir takas | Bir malı başka mala bire bir çevirir, miktar sınırı ambar (Menü > Sarraf) |
| Hızlandırma | süren her 15 dakikaya 1 | — | İnşaat hemen biter |
| Şehir süsü (Kış Şehri, Altın Otağ) | 80 | kalıcı | Yalnız görünüş; kendi etkinliği sürerken satılır. Zafer Meydanı satılmaz, Hisar sezonunu kazananlara verilir |

Süreli ürünler üst üste eklenir (süre bitmeden alınırsa kalan süreye eklenir).
Satın almalar iki dokunuş ister: ilki "Onayla · N Tuğra" der.

## Etkinlik satışı

Her etkinlikte düzen aynıdır: her gün bir hediye ve yeterince gelene ödül herkese bedava; altında etkinliğin
süsü ve Bayram Sandığı. Sayfa Görevler › Şenlik (`scripts/ui/feast_shop.gd`), veriler `data/ornaments.json`,
şehirdeki sahne `scripts/city_ornament.gd`.

- **Süs** bir kez alınır, hep oyuncunundur, istediğinde takar çıkarır (aynı anda bir süs). Almadan önce
  "Şehrimde göster" ile kendi şehrinde görür. Etkinlik her yıl geldiğinde yine satılır.
- **Bayram Sandığı** (gerçek para, etkinlikte bir kez): 100 Tuğra, 3 gün Berat ve süs; süsü olana süs yerine
  80 Tuğra daha. `billing` açılana kadar "Yakında". Sunucuda `grant_feast_chest`, keseler gibi yalnız
  doğrulanmış makbuzla çalışır.
- Kurallar: savaş gücü satılmaz, şans kutusu yoktur (içindekiler üstünde yazar), bitiş tarihi gerçektir,
  kendiliğinden açılan satış ekranı yoktur.

Yeni süs eklemek: `ornaments.json` listesine satır, `SHOP` ve yeni bir göçte `sus_<ad>`, `city_ornament.gd`
içindeki `SCENES`, `assets/ui/etkinlik/<ad>.webp`; `tests/ornament_smoke.gd` eksik kalanı söyler.

## Sadakat rütbesi

Harcanan her Tuğra bir puan; rütbe hiç düşmez.

| Rütbe | Puan | Kalıcı ayrıcalık |
| --- | --- | --- |
| Halk | 0 | — |
| Ağa | 20 | Şehir başına 1 hediye kesesi daha birikir |
| Bey | 80 | Depo koruması +%10 |
| Paşa | 200 | 5 dakikadan kısa inşaatlar bedava biter |
| Vezir | 450 | Günün sandığından 2 Tuğra fazla |
| Sadrazam | 900 | Divan Defteri kalıcı |

## Çevrimdışı ve çevrimiçi

- **Çevrimdışı:** cüzdan kayıtla birlikte telefonda; ekranda "Deneme bakiyesi" yazar.
- **Çevrimiçi:** cüzdan sunucuda (`supabase/migrations/0003_wallet.sql`). Telefon yalnız ürünün adını
  gönderir, fiyatı sunucu kendi tablosundan alır; bakiye eksiye düşemez, seviye ödülü her seviye için bir,
  sandık günde bir kez ödenir. Bağlanınca sunucudaki cüzdan telefondakinin yerine geçer.
- **Gerçek para:** keseler "Yakında". Ödeme bağlanınca akış şöyle olacak: telefon Google Play'den satın
  alır → makbuz bir Supabase Edge Function'a gider → fonksiyon makbuzu Google'a doğrulatır →
  `grant_purchase` (yalnız service_role çağırabilir) Tuğrayı bir kez yükler; aynı makbuz ikinci kez sayılmaz.
- Fiyatlar iki yerde durur (oyun ve SQL); `tests/vip_smoke.gd` ikisinin aynı olduğunu denetler.

## Testler

```sh
godot --headless --path . -s tests/vip_smoke.gd
godot --headless --path . -s tests/ornament_smoke.gd
# Sunucu cüzdanı (yerel Postgres): stub, bütün migrations, seed, sonra tests/sql/wallet_test.sql
```
