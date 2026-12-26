# Çevrimiçi oyun (Supabase)

Oyun yerelde çalışmaya devam eder; `Online` autoload'u (`scripts/net/online.gd`) durumu
Supabase'e aynalar. `data/online.json` içinde adres yoksa oyun tamamen çevrimdışıdır.

## Kurulum

1. supabase.com'da bir proje aç (bölge: Frankfurt).
2. Authentication → Sign In / Providers → **Allow anonymous sign-ins** açık olsun.
   Oyuncu e-postasız başlar; hesap bağlama ileride eklenecek.
3. SQL Editor'de sırayla çalıştır:
   - `supabase/migrations/0001_payitaht_online.sql`
   - `supabase/migrations/0002_alliances.sql` (ittifaklar)
   - `supabase/migrations/0003_wallet.sql` (Tuğra cüzdanı ve VIP; ayrıntı `docs/VIP.md`)
   - `supabase/migrations/0004_social.sql` (mektup, sohbet, sıralama, pazar, ada, anlaşma, bildirim,
     oyunculara sefer; **hepsi kilitli**, ayrıntı `docs/TOPLUM.md`)
   - `supabase/migrations/0005_diplomacy.sql`, `0006_alliance_tasks.sql` (diplomasi puanı, ittifak görevleri)
   - `supabase/migrations/0007_banners.sql` (oyuncuların sancağı; işgal edilen şehirde işgalcinin sancağı)
   - `supabase/migrations/0008_blockades.sql` (kazanılan abluka limanı 8 saat kapatır)
   - `supabase/migrations/0009_shield_and_armas.sql` (Sultan'ın himayesi, yeni armalar ve renkler, Berat sahibinin kendi sancak resmi)
   - `supabase/migrations/0010_lighthouse_and_swap.sql` (Deniz feneri ve sarraf takasının Tuğra fiyatı)
   - `supabase/migrations/0011_delete_account.sql` (oyuncu hesabını ve sunucudaki her şeyini oyundan siler; mağaza şartı)
   - `supabase/migrations/0012_sancaks.sql` (terk edilen, bağlantısız kurulan sancaklar ve taşınan başkent haritaya işlenir)
   - `supabase/migrations/0013_alliance_banner.sql` (ittifak sancağı ve vekillerin yetkileri)
   - `supabase/migrations/0014_island_square.sql` (ada meydanı; kilitli gelir)
   - `supabase/migrations/0015_ornaments.sql` (etkinlik süsleri, Bayram Sandığı, etkinlik ödülü; seviye başına 2 Tuğra, Berat sandığı katlamaz)
   - `supabase/migrations/0016_alliance_invites.sql` (ittifaka davet, makamlar)
   - `supabase/migrations/0017_market_prices.sql` (oyuncu pazarında fiyat sınırları)
   - `supabase/migrations/0018_shield_level.sql` (Sultan'ın himayesi Divan 8'e kadar)
   - `supabase/seed_world.sql` (dünya değişirse `python3 tools/make_world_seed.py` ile yeniden üret)
4. Project Settings → API'den **Project URL** ve **anon public** anahtarını `data/online.json`
   dosyasına yaz. Anon anahtar herkese açık olacak şekilde tasarlanmıştır; güvenliği satır
   düzeyi kuralları (RLS) sağlar. **service_role anahtarı asla depoya ya da oyuna girmez.**

## Ne yapıyor

- Anonim giriş; yenileme belirteci `user://payitaht_online.json` içinde.
- `join_world`: oyuncuya boş bir yer verir; yeni oyuncular aynı adada buluşsun diye en kalabalık
  ve hâlâ yeri olan ada seçilir. Başkent bu yere taşınır (`GameState.relocate_capital`).
- Kayıt her dakika ve uygulama arka plana geçince `saves` tablosuna yüklenir. Yeni telefonda
  aynı hesapla açılınca buluttaki oyun yüklenir (`game_id` ile aynı oyun mu anlaşılır).
- Buluttaki kayıt okunamadıysa (hata, kopan bağlantı, tanınmayan içerik) hiçbir şey yüklenmez; oyun 20 saniyeden
  başlayıp en çok 5 dakikada bir kendiliğinden yeniden dener. Her yükleme kayda bir `mark` yazar: buluttaki işaret bu
  telefonunki değilse başka telefonda oynanmıştır, daha çok ilerlemiş oyun sürer, öbürü telefonda `.eski` olarak kalır.
- Şehirlerin adı ve Divan seviyesi `report_cities` ile haritaya yazılır; ada görünümü diğer
  oyuncuların şehirlerini 30 saniyede bir çeker ve yeşil bayrakla gösterir.
- Sancak kurmadan önce yer `claim_spot` ile sunucuda ayrılır; başkası aldıysa sefer çıkmaz.
- `keep_cities`: oyun her bağlanışta ve kayıtta şehirlerinin listesini yollar. Terk edilen sancağın yeri boşalır,
  bağlantı yokken kurulanın yeri (hâlâ boşsa) alınır, taşınan başkent işaretlenir. Kuşatılan ya da üstüne sefer
  gelen şehir listeden düşse de silinmez.

## İttifaklar

`Alliance` autoload'u (`scripts/net/alliance.gd`) iki dünyada aynı çağrılarla çalışır:

- **Çevrimdışı:** adaların valilerinden oluşan 5 örnek ittifak (her oyunda farklı dağılır,
  ekranda "örnek" yazar). Açık ittifaka katılınır, kapalısına başvurulur (90 sn sonra
  mektupla cevap gelir), kendi ittifakını kurunca valiler başvurur, sohbette cevap verirler.
  Durum `GameState.alliance` içinde kayıtla birlikte saklanır.
- **Çevrimiçi:** aynı işler `alliance_*` SQL fonksiyonlarıyla yapılır; rütbeleri sunucu denetler.

Kurallar: ittifak işleri Kervansaray'dan yürür (en az 1. seviye). En fazla 50 üye, oyuncu başına
tek ittifak, aynı anda en fazla 3 başvuru. Rütbeler:

| Rütbe | Yetki |
| --- | --- |
| Lider | Her şey: vekil atar, liderliği devreder, ittifakı dağıtır |
| Vekil | Başvuruları kabul/ret, üye çıkarır, duyuru, tanıtım, kapı (açık/başvuruyla) |
| Üye | Sohbet, ayrılma |

Lider, başka üye varken ayrılamaz: önce liderliği devreder. Sohbeti yalnız üyeler, başvuruları
yalnız başvuran ve vekiller görür (RLS). Sohbet iki saniyede bir mesajla sınırlı, son 200 satır tutulur.

## Güvenlik ve sınırlar

- Her tabloda RLS var: harita herkese açık, kayıt yalnız sahibine. Şehir satırları yalnız
  güvenli fonksiyonlarla değişir.
- Gelecekten gelen ya da geriye giden kayıtlar reddedilir (saat hilesine karşı basit önlem).
- Ekonomi hâlâ telefonda hesaplanıyor; tam hile koruması için hesapların sunucuya taşınması
  gerekir. Oyuncular arası ticaret ve savaş sonraki adımdır.

## Testler

```sh
godot --headless --path . -s tests/online_smoke.gd   # sahte sunucuyla iki oyuncu
# SQL kuralları, yerel Postgres ile:
psql -d test -f tests/sql/supabase_stub.sql -f supabase/migrations/0001_payitaht_online.sql \
     -f supabase/migrations/0002_alliances.sql -f supabase/seed_world.sql -f tests/sql/online_test.sql
# İttifak yetkileri (boş bir veritabanında, aynı dosyalardan sonra):
#   ... -f tests/sql/alliance_test.sql
godot --headless --path . -s tests/alliance_smoke.gd # çevrimdışı ittifak ve sayfası
```
