# VIP: Tuğra, Hünkâr Beratı, fermanlar ve rütbe

Kurallar `scripts/core/game_state.gd` içindeki VIP bölümünde (`SHOP`, `BERAT_BONUS`, `FERMANS`,
`VIP_RANKS`); satın almalar `Vip` autoload'undan (`scripts/net/vip.gd`) geçer. Sayfa:
`scripts/ui/vip_page.gd` (sol üstteki Tuğra çipine dokununca açılır).

## Tuğra nasıl kazanılır

| Yol | Miktar |
| --- | --- |
| Başlangıç hediyesi | 20 |
| Her yeni seviye | 5 |
| Günün sandığı (üç görev) | 2 · Berat ile 4 · Vezir rütbesinde +2 |
| Tuğra keseleri (gerçek para) | Google Play bağlanınca: 60 / 200 / 650 |

## Ne satılır

| Ürün | Fiyat | Süre | Ne verir |
| --- | --- | --- | --- |
| Hünkâr Beratı | 40 | 7 gün | 2. usta (aynı anda 2 inşaat), inşaat %10 hızlı, ocaklarda +%10, vergide +%10, depo koruması +%25, Divan Defteri, sandıkta 2 kat Tuğra, 5 dk altı inşaat bedava biter, sancağa kendi resmini koyma |
| Hünkâr Beratı | 140 | 30 gün | Aynısı (günü 4,7 Tuğra) |
| Divan Defteri | 20 | 7 gün | Bütün şehirlerin üretimi ve dolan depolar tek ekranda |
| Orman / Taşçı / Kervan / Hazine Fermanı | 10 | 7 gün | Kereste / mermer / lüks mallar / vergi +%25 |
| Deniz Feneri | 40 | 14 gün | Bulunduğun adadaki bütün ocaklarının üretimi +%10 (Abide sayfası) |
| Sarraf takası | 5 | bir takas | Bir malı başka mala bire bir çevirir, miktar sınırı ambar (Menü > Sarraf) |
| Hızlandırma | süren her 15 dakikaya 1 | — | İnşaat hemen biter |

Süreli ürünler üst üste eklenir (süre bitmeden alınırsa kalan süreye eklenir).
Satın almalar iki dokunuş ister: ilki "Onayla · N Tuğra" der.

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
# Sunucu cüzdanı (yerel Postgres): stub, bütün migrations, seed, sonra tests/sql/wallet_test.sql
```
