# Çevrimiçi oyun (Supabase)

Oyun yerelde çalışmaya devam eder; `Online` autoload'u (`scripts/net/online.gd`) durumu
Supabase'e aynalar. `data/online.json` içinde adres yoksa oyun tamamen çevrimdışıdır.

## Kurulum

1. supabase.com'da bir proje aç (bölge: Frankfurt).
2. Authentication → Sign In / Providers → **Allow anonymous sign-ins** açık olsun.
   Oyuncu e-postasız başlar; hesap bağlama ileride eklenecek.
3. SQL Editor'de sırayla çalıştır:
   - `supabase/migrations/0001_payitaht_online.sql`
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
- Şehirlerin adı ve Divan seviyesi `report_cities` ile haritaya yazılır; ada görünümü diğer
  oyuncuların şehirlerini 30 saniyede bir çeker ve yeşil bayrakla gösterir.
- Sancak kurmadan önce yer `claim_spot` ile sunucuda ayrılır; başkası aldıysa sefer çıkmaz.

## Güvenlik ve sınırlar

- Her tabloda RLS var: harita herkese açık, kayıt yalnız sahibine. Şehir satırları yalnız
  güvenli fonksiyonlarla değişir.
- Gelecekten gelen ya da geriye giden kayıtlar reddedilir (saat hilesine karşı basit önlem).
- Ekonomi hâlâ telefonda hesaplanıyor; tam hile koruması için hesapların sunucuya taşınması
  gerekir. Oyuncular arası ticaret, savaş ve mesajlaşma sonraki adımdır.

## Testler

```sh
godot --headless --path . -s tests/online_smoke.gd   # sahte sunucuyla iki oyuncu
# SQL kuralları, yerel Postgres ile:
psql -d test -f tests/sql/supabase_stub.sql -f supabase/migrations/0001_payitaht_online.sql \
     -f supabase/seed_world.sql -f tests/sql/online_test.sql
```
